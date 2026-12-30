import 'dart:async' hide TimeoutException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../interceptors/interceptor.dart';
import '../utils/http_diagnostics.dart';
import '../utils/request_id.dart';
import 'retry_wrapper.dart';

/// Builds and executes an interceptor chain.
class InterceptorChain {
  /// List of interceptors to execute in order.
  final List<Interceptor> interceptors;

  /// HTTP client for transport layer.
  final http.Client httpClient;

  /// Retry wrapper for transport execution.
  final RetryWrapper? retryWrapper;

  /// Callback to check if the client has been closed.
  final void Function()? ensureNotClosed;

  /// Creates an [InterceptorChain].
  InterceptorChain({
    required this.interceptors,
    required this.httpClient,
    this.retryWrapper,
    this.ensureNotClosed,
  });

  /// Executes the interceptor chain for a request.
  ///
  /// The optional [abortTrigger] allows canceling the request before completion.
  ///
  /// Returns the HTTP response after all interceptors have processed it.
  Future<http.Response> execute(
    http.BaseRequest request, {
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();

    final context = RequestContext(
      request: request,
      metadata: {},
      abortTrigger: abortTrigger,
    );

    return _buildChain(0)(context);
  }

  /// Builds the interceptor chain recursively.
  InterceptorNext _buildChain(int index) {
    if (index >= interceptors.length) {
      // Terminal: execute the actual HTTP request
      // Per spec, retry wraps the transport execution
      return (context) {
        final originalRequest = context.request;

        // For retries, clone the request since http.BaseRequest can only be
        // finalized once. Capture body bytes before the first finalize().
        List<int>? bodyBytes;
        if (originalRequest is http.Request) {
          bodyBytes = originalRequest.bodyBytes;
        }

        // Creates a fresh request for each attempt (required for retries).
        http.BaseRequest createRequest() {
          if (originalRequest is http.Request) {
            return http.Request(originalRequest.method, originalRequest.url)
              ..headers.addAll(originalRequest.headers)
              ..followRedirects = originalRequest.followRedirects
              ..maxRedirects = originalRequest.maxRedirects
              ..persistentConnection = originalRequest.persistentConnection
              ..bodyBytes = bodyBytes ?? [];
          }
          // Non-cloneable request types (MultipartRequest, etc.) are returned
          // as-is and will not be retried.
          return originalRequest;
        }

        // Transport execution function
        Future<http.Response> executeTransport() {
          ensureNotClosed?.call();
          return _sendAttempt(context, createRequest());
        }

        // Execute with or without retry wrapper
        if (retryWrapper != null && originalRequest is http.Request) {
          // Extract correlation ID for retry wrapper tracing
          final correlationId =
              context.metadata['correlationId'] as String? ??
              context.request.headers['X-Request-ID'] ??
              generateRequestId();

          // Per spec: Retry wraps transport execution
          return retryWrapper!.executeWithRetry(
            originalRequest,
            executeTransport,
            context.abortTrigger,
            correlationId,
          );
        } else {
          return executeTransport();
        }
      };
    }

    // Recursive: call current interceptor with next in chain
    return (context) {
      final interceptor = interceptors[index];
      final next = _buildChain(index + 1);

      return interceptor.intercept(context, next);
    };
  }

  // Bound both headers and body. A custom client may ignore native abort, so
  // also release its subscription locally, including a late response.
  Future<http.Response> _sendAttempt(
    RequestContext context,
    http.BaseRequest request,
  ) async {
    final config = retryWrapper?.config;
    final timeout = config?.timeout ?? const Duration(minutes: 5);
    final elapsed = Stopwatch()..start();
    final result = Completer<http.Response>();
    final signal = Completer<void>();
    var stage = AbortionStage.beforeRequest;
    StreamSubscription<List<int>>? body;
    http.Response? rateLimit;
    request.followRedirects = allowRedirects(
      request,
      config?.redactionList ?? const [],
    );

    void fail(Object error, [StackTrace? trace]) {
      if (result.isCompleted) return;
      final fallback = rateLimit;
      if (fallback != null && error is! AbortedException) {
        result.complete(fallback);
      } else {
        result.completeError(transportError(error), trace);
      }
      signal.complete();
      body?.cancel().ignore();
    }

    void abort([Object? cause]) {
      fail(
        AbortedException(
          message: 'Request aborted by user',
          correlationId:
              context.metadata['correlationId'] as String? ??
              request.headers['X-Request-ID'] ??
              generateRequestId(),
          timestamp: DateTime.now(),
          stage: stage,
          reason: cause == null ? null : transportError(cause),
        ),
      );
    }

    Future<void> send() async {
      try {
        if (result.isCompleted) return;
        ensureNotClosed?.call();
        stage = AbortionStage.duringRequest;
        final response = await httpClient.send(
          _AbortableRequestWrapper(request, signal.future),
        );
        if (result.isCompleted) {
          response.stream.listen(null).cancel().ignore();
          return;
        }
        stage = AbortionStage.duringResponse;
        rateLimit = rateLimitHeaders(response);
        final bytes = BytesBuilder(copy: false);
        body = response.stream.listen(
          bytes.add,
          onError: (Object error, StackTrace trace) {
            if (error is http.RequestAbortedException) {
              abort(error);
            } else {
              fail(error, trace);
            }
          },
          onDone: () {
            if (result.isCompleted) return;
            try {
              result.complete(
                http.Response.bytes(
                  bytes.takeBytes(),
                  response.statusCode,
                  headers: response.headers,
                  request: response.request,
                  isRedirect: response.isRedirect,
                  persistentConnection: response.persistentConnection,
                  reasonPhrase: response.reasonPhrase,
                ),
              );
            } catch (error, trace) {
              fail(error, trace);
            }
          },
        );
      } on http.RequestAbortedException catch (error) {
        abort(error);
      } catch (error, trace) {
        fail(error, trace);
      }
    }

    final timer = Timer(
      timeout,
      () => fail(
        TimeoutException(
          message: 'Timed out waiting for response',
          timeout: timeout,
          elapsed: elapsed.elapsed,
        ),
      ),
    );
    if (context.abortTrigger case final trigger?) {
      unawaited(trigger.then((_) => abort(), onError: abort));
      scheduleMicrotask(send);
    } else {
      unawaited(send());
    }
    try {
      return await result.future;
    } finally {
      timer.cancel();
      elapsed.stop();
    }
  }
}

/// Wrapper to make a BaseRequest abortable by implementing Abortable mixin.
///
/// This allows the http client (IOClient/BrowserClient) to properly cancel
/// the HTTP connection when the abort trigger completes, preventing resource
/// leaks and background network activity.
class _AbortableRequestWrapper extends http.BaseRequest
    implements http.Abortable {
  final http.BaseRequest _inner;

  @override
  final Future<void>? abortTrigger;

  _AbortableRequestWrapper(this._inner, this.abortTrigger)
    : super(_inner.method, _inner.url) {
    headers.addAll(_inner.headers);
    followRedirects = _inner.followRedirects;
    maxRedirects = _inner.maxRedirects;
    persistentConnection = _inner.persistentConnection;
    contentLength = _inner.contentLength;
  }

  @override
  http.ByteStream finalize() {
    super.finalize();
    return _inner.finalize();
  }
}
