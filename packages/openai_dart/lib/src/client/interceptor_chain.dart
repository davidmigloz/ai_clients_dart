import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../interceptors/interceptor.dart';
import '../platform/http_utils.dart';
import '../providers/vertex_provider.dart';
import '../utils/diagnostic_label.dart';
import '../utils/private_agent_inspection_http.dart';
import '../utils/request_id.dart';
import '../utils/speech_redaction.dart';
import 'incomplete_response.dart';
import 'retry_wrapper.dart';

/// Builds and executes an interceptor chain.
///
/// The interceptor chain provides a pipeline for processing HTTP requests
/// and responses. Interceptors are executed in order, with each one having
/// the opportunity to modify the request, response, or short-circuit the chain.
///
/// ## Architecture
///
/// ```text
/// Request → [Interceptor 1] → [Interceptor 2] → ... → [Transport] → Response
///                                                           ↑
///                                                      (RetryWrapper)
/// ```
///
/// The retry wrapper is applied at the transport layer, meaning retries
/// happen after all interceptors have processed the request but before
/// they process the response.
class InterceptorChain {
  /// Creates an [InterceptorChain].
  InterceptorChain({
    required this.interceptors,
    required this.httpClient,
    this.retryWrapper,
    this.timeout,
    this.ensureNotClosed,
  });

  /// The list of interceptors to execute in order.
  final List<Interceptor> interceptors;

  /// The HTTP client for the transport layer.
  final http.Client httpClient;

  /// Optional retry wrapper for handling transient failures.
  final RetryWrapper? retryWrapper;

  /// Optional timeout for individual requests.
  ///
  /// If set, requests will throw [RequestTimeoutException] if they exceed
  /// this duration.
  final Duration? timeout;

  /// Optional callback to verify the client hasn't been closed.
  ///
  /// When provided, this is called at the start of [execute] to fail fast
  /// if the client has been closed, rather than proceeding with a request
  /// that would fail later.
  final void Function()? ensureNotClosed;

  /// Executes the interceptor chain for a request.
  ///
  /// The optional [abortTrigger] allows canceling the request before completion.
  /// When the abort trigger completes, any in-flight operation will be cancelled.
  ///
  /// Returns the HTTP response after all interceptors have processed it.
  /// When [allowRetries] is false, transport runs once and repeated interceptor
  /// continuations receive that same result or failure. This prevents replay of
  /// sensitive authentication submissions, including by custom retry middleware.
  Future<http.Response> execute(
    http.BaseRequest request, {
    Future<void>? abortTrigger,
    bool allowRetries = true,
    bool redactDiagnostics = false,
  }) {
    ensureNotClosed?.call();

    final context = RequestContext(
      request: request,
      redactDiagnostics: redactDiagnostics,
      metadata: {if (!allowRetries) 'automaticRetriesDisabled': true},
      abortTrigger: abortTrigger,
    );

    Future<http.Response>? firstTransport;
    final InterceptorNext? terminal = allowRetries
        ? null
        : (context) => firstTransport ??= Future<http.Response>.microtask(
            () => _executeTransport(context, allowRetries: false),
          );
    if (!redactDiagnostics) return _buildChain(0, terminal: terminal)(context);
    return _privateResult(() => _buildChain(0, terminal: terminal)(context));
  }

  /// Builds the interceptor chain recursively.
  InterceptorNext _buildChain(int index, {InterceptorNext? terminal}) {
    if (index >= interceptors.length) {
      // Terminal: execute the actual HTTP request
      final transport = terminal ?? _executeTransport;
      return (context) => context.redactDiagnostics
          ? _privateResult(() => transport(context))
          : transport(context);
    }

    // Recursive: call current interceptor with next in chain
    return (context) {
      final interceptor = interceptors[index];
      final next = _buildChain(index + 1, terminal: terminal);
      return context.redactDiagnostics
          ? _privateResult(() => interceptor.intercept(context, next))
          : interceptor.intercept(context, next);
    };
  }

  Future<http.Response> _privateResult(
    Future<http.Response> Function() callback,
  ) async {
    try {
      return await callback();
    } catch (error, stackTrace) {
      if (error is OpenAIException || error is VertexAuthenticationException) {
        if (error is OpenAIException) markPrivateDiagnostics(error);
        Error.throwWithStackTrace(error, stackTrace);
      }
      throw ConnectionException(
        message: 'Private request pipeline failed',
        cause: error,
        redactDiagnostics: true,
      );
    }
  }

  /// Executes the HTTP transport with optional retry wrapper.
  Future<http.Response> _executeTransport(
    RequestContext context, {
    bool allowRetries = true,
  }) {
    final originalRequest = context.request;

    // Extract correlation ID upfront for tracing (used in retries and abort).
    // Priority: metadata > request header > generate new.
    // Always ensure X-Request-ID header is present for server-side tracing.
    // Treat empty/whitespace IDs as missing.
    final rawMetadataCorrelationId =
        context.metadata['correlationId'] as String?;
    final rawHeaderCorrelationId = context.request.headers['X-Request-ID'];
    final metadataCorrelationId =
        (rawMetadataCorrelationId?.trim().isNotEmpty ?? false)
        ? rawMetadataCorrelationId!.trim()
        : null;
    final headerCorrelationId =
        (rawHeaderCorrelationId?.trim().isNotEmpty ?? false)
        ? rawHeaderCorrelationId!.trim()
        : null;
    final correlationId =
        metadataCorrelationId ?? headerCorrelationId ?? generateRequestId();
    // Add/overwrite header if it was missing or blank
    final needsCorrelationIdHeader =
        rawHeaderCorrelationId == null || rawHeaderCorrelationId.trim().isEmpty;

    // Persist to metadata for downstream interceptors and logging
    context.metadata['correlationId'] = correlationId;

    // For retries, we need to clone the request since http.BaseRequest
    // can only be finalized once. Capture body bytes upfront.
    List<int>? bodyBytes;
    if (originalRequest is http.Request) {
      bodyBytes = originalRequest.bodyBytes;
    }

    // Creates a fresh request for each attempt (required for retries)
    http.BaseRequest createRequest(Future<void>? abort) {
      if (originalRequest is http.Request) {
        final request =
            http.AbortableRequest(
                originalRequest.method,
                originalRequest.url,
                abortTrigger: abort,
              )
              ..headers.addAll(originalRequest.headers)
              ..followRedirects = originalRequest.followRedirects
              ..maxRedirects = originalRequest.maxRedirects
              ..persistentConnection = originalRequest.persistentConnection;
        // Add correlation ID header if it was generated (not already present)
        if (needsCorrelationIdHeader) {
          request.headers['X-Request-ID'] = correlationId;
        }
        if (bodyBytes != null && bodyBytes.isNotEmpty) {
          request.bodyBytes = bodyBytes;
        }
        return request;
      }
      // For other request types (MultipartRequest, etc.), add correlation ID
      // header directly since we can't clone them for retries anyway.
      if (needsCorrelationIdHeader) {
        originalRequest.headers['X-Request-ID'] = correlationId;
      }
      if (originalRequest is http.MultipartRequest &&
          originalRequest.runtimeType == http.MultipartRequest) {
        return http.AbortableMultipartRequest(
            originalRequest.method,
            originalRequest.url,
            abortTrigger: abort,
          )
          ..fields.addAll(originalRequest.fields)
          ..files.addAll(originalRequest.files)
          ..headers.addAll(originalRequest.headers)
          ..maxRedirects = originalRequest.maxRedirects
          ..persistentConnection = originalRequest.persistentConnection;
      }
      return originalRequest;
    }

    final retryable =
        retryWrapper != null && originalRequest is http.Request && allowRetries;
    Future<http.Response> executeTransport() async {
      ensureNotClosed?.call();
      final attempt = _BufferedAttempt();
      final caller = context.abortTrigger;
      final signal = caller?.then<void>((_) {}, onError: (Object _) {});
      final deadline = timeout == null ? null : Completer<void>();
      final abort = deadline == null
          ? signal
          : signal == null
          ? deadline.future
          : Future.any<void>([deadline.future, signal]);
      if (caller != null && await _alreadyAborted(caller)) {
        throw AbortedException(
          message: 'Request aborted by user',
          stage: AbortionStage.beforeRequest,
          correlationId: correlationId,
        );
      }
      ensureNotClosed?.call();
      final request = createRequest(abort);
      final sent =
          abort == null ||
              request is http.Request ||
              request is http.AbortableMultipartRequest
          ? request
          : _AbortableRequestWrapper(request, abort);
      final pending = privateAgentInspectionTransport(sent, () async {
        // Do not forward credentials or request bodies to a redirect target.
        sent.followRedirects = false;
        final streamed = await httpClient.send(sent);
        return _bufferPrivateResponse(streamed, sent, attempt);
      }, redactDiagnostics: context.redactDiagnostics);
      // Some injected transports ignore Abortable. End the local read as
      // well, without leaving the reader attached to a long-lived trigger.
      final guard = caller == null
          ? null
          : _ReadGuard(
              caller,
              upload: originalRequest is http.MultipartRequest,
            );
      final result = guard?.watch(pending, attempt, sent.url) ?? pending;
      try {
        if (timeout case final duration?) {
          return await result.timeout(
            duration,
            onTimeout: () {
              deadline?.complete();
              attempt.cancel();
              throw RequestTimeoutException(
                message: 'Request timed out after ${duration.inSeconds}s',
                timeout: duration,
              );
            },
          );
        }
        return await result;
      } on http.RequestAbortedException catch (e) {
        throw AbortedException(
          message: 'Request aborted by user',
          cause: e,
          stage: AbortionStage.duringRequest,
          correlationId: correlationId,
        );
      } catch (error, stack) {
        final response = attempt.response;
        if (retryable &&
            response != null &&
            (error is http.ClientException ||
                error is TimeoutException ||
                error is RequestTimeoutException ||
                isSocketException(error))) {
          throw IncompleteResponse(response, error, stack);
        }
        rethrow;
      } finally {
        guard?.release();
      }
    }

    // Execute with or without retry wrapper
    // Note: Retries are only supported for http.Request types because other
    // request types (MultipartRequest, StreamedRequest) cannot be safely cloned.
    if (retryWrapper case final wrapper?
        when originalRequest is http.Request && allowRetries) {
      return wrapper.executeWithRetry(
        originalRequest,
        executeTransport,
        context.abortTrigger,
        correlationId,
      );
    }

    return executeTransport();
  }
}

Future<bool> _alreadyAborted(Future<void> trigger) async {
  var stopped = false;
  trigger
      .then(
        (_) {
          stopped = true;
        },
        onError: (Object _) {
          stopped = true;
        },
      )
      .ignore();
  await Future<void>.value();
  return stopped;
}

// A long-lived trigger must not retain completed request or response data.
final class _ReadGuard {
  _ReadGuard(Future<void> trigger, {required bool upload}) {
    void stop() {
      if (_cancel == null) return;
      // The native abort is immediate. Give an upload acknowledgement
      // already in the microtask queue a chance to deliver its file ID
      // for cleanup before terminating a non-cooperative local read.
      if (upload) {
        Timer.run(() => _cancel?.call());
      } else {
        _cancel?.call();
      }
    }

    trigger.then((_) => stop(), onError: (Object _) => stop()).ignore();
  }
  void Function()? _cancel;
  void release() {
    _cancel = null;
  }

  Future<http.Response> watch(
    Future<http.Response> pending,
    _BufferedAttempt attempt,
    Uri uri,
  ) {
    final guarded = Completer<http.Response>();
    _cancel = () {
      if (guarded.isCompleted) return;
      guarded.completeError(http.RequestAbortedException(uri));
      attempt.cancel();
    };
    pending
        .then(
          (value) {
            if (!guarded.isCompleted) guarded.complete(value);
          },
          onError: (Object error, StackTrace stack) {
            if (!guarded.isCompleted) guarded.completeError(error, stack);
          },
        )
        .ignore();
    return guarded.future;
  }
}

/// Cancel the read on a deadline, including an error body that never ends
/// or a late response from an injected transport.
final class _BufferedAttempt {
  http.StreamedResponse? response;
  StreamIterator<List<int>>? _reader;
  bool _cancelled = false;
  void cancel() {
    _cancelled = true;
    final reader = _reader;
    if (reader != null) reader.cancel().ignore();
  }

  Future<http.Response> read(
    http.StreamedResponse incoming,
    String method,
  ) async {
    response = incoming;
    final reader = _reader = StreamIterator(incoming.stream);
    if (_cancelled) {
      incoming.stream.listen(null, onError: (Object _) {}).cancel().ignore();
      throw const AbortedException(
        message: 'Late response',
        stage: AbortionStage.duringRequest,
      );
    }
    final bytes = BytesBuilder(copy: false);
    while (await reader.moveNext()) {
      bytes.add(reader.current);
    }
    final length =
        incoming.contentLength ??
        int.tryParse(incoming.headers['content-length'] ?? '');
    final encoding = incoming.headers['content-encoding']?.toLowerCase();
    if (method != 'HEAD' &&
        incoming.statusCode >= 200 &&
        incoming.statusCode != 204 &&
        incoming.statusCode != 304 &&
        (encoding == null || encoding == 'identity') &&
        length != null &&
        bytes.length < length) {
      throw http.ClientException('Incomplete HTTP response');
    }
    return http.Response.bytes(
      bytes.takeBytes(),
      incoming.statusCode,
      request: incoming.request,
      headers: incoming.headers,
      isRedirect: incoming.isRedirect,
      persistentConnection: incoming.persistentConnection,
      reasonPhrase: incoming.reasonPhrase,
    );
  }
}

Future<http.Response> _bufferPrivateResponse(
  http.StreamedResponse streamed,
  http.BaseRequest sentRequest,
  _BufferedAttempt attempt,
) async {
  final response = await attempt.read(streamed, sentRequest.method);
  if (!isAgentSessionSubagentRequest(sentRequest) &&
      !isAgentStoreRequest(sentRequest) &&
      !isImagesRequest(sentRequest) &&
      (response.request != null || !isPrivateAudioRequest(sentRequest))) {
    return response;
  }
  // Some injected transports omit or mislabel request context. Preserve the
  // actual private route and auth/trace headers, including for 1xx/3xx errors.
  return http.Response.bytes(
    response.bodyBytes,
    response.statusCode,
    request: sentRequest,
    headers: response.headers,
    isRedirect: response.isRedirect,
    persistentConnection: response.persistentConnection,
    reasonPhrase: response.reasonPhrase,
  );
}

/// Wrapper to make a BaseRequest abortable.
///
/// This implements the [http.Abortable] mixin, allowing the http client
/// to properly cancel the HTTP connection when the abort trigger completes.
class _AbortableRequestWrapper extends http.BaseRequest
    implements http.Abortable {
  _AbortableRequestWrapper(this._inner, this.abortTrigger)
    : super(_inner.method, _inner.url) {
    headers.addAll(_inner.headers);
    followRedirects = _inner.followRedirects;
    maxRedirects = _inner.maxRedirects;
    persistentConnection = _inner.persistentConnection;
    contentLength = _inner.contentLength;
  }

  final http.BaseRequest _inner;

  @override
  final Future<void>? abortTrigger;

  @override
  http.ByteStream finalize() {
    // Finalize the inner request first so any values it computes during
    // finalize (e.g. multipart Content-Type boundary, content length) are
    // available before we mirror them onto this wrapper.
    final stream = _inner.finalize();

    // Mirror headers and contentLength from the inner request *before*
    // finalizing this wrapper. Once super.finalize() runs, the contentLength
    // setter on http.BaseRequest throws StateError, which previously broke
    // every non-streaming request that supplied an abortTrigger.
    headers
      ..clear()
      ..addAll(_inner.headers);
    contentLength = _inner.contentLength;

    super.finalize();
    return stream;
  }
}
