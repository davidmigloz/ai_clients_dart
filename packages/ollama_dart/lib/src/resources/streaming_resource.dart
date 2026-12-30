import 'dart:async' hide TimeoutException;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';

import '../auth/auth_provider.dart';
import '../client/retry_after.dart';
import '../errors/exceptions.dart';
import '../utils/http_diagnostics.dart';
import '../utils/request_id.dart';
import '../utils/streaming_parser.dart';
import 'base_resource.dart';

/// Mixin providing streaming request capabilities for resources.
///
/// This mixin provides shared infrastructure for streaming HTTP requests,
/// including:
/// - Auth application (bypassing interceptor chain for streaming)
/// - Request ID generation and logging
/// - Error mapping for streaming responses
/// - Stream error logging
///
/// ## Why Streaming Bypasses the Interceptor Chain
///
/// The interceptor chain operates on buffered [http.Response]. Streaming
/// requires unbuffered [http.StreamedResponse] access. Resources with
/// streaming must:
/// 1. Apply auth/logging manually to the request
/// 2. Send via [httpClient.send] to get [http.StreamedResponse]
/// 3. Check status and map errors before consuming stream
///
/// ## Resource implementation
///
/// Delegate NDJSON requests to [streamRequest] so cancellation reaches both
/// pending transport requests and the active body subscription.
mixin StreamingResource on ResourceBase {
  /// Prepares a streaming request by applying auth and logging.
  ///
  /// This applies the same auth and logging that the interceptor chain would
  /// apply, but without buffering the response. Returns the prepared request
  /// together with its request ID (for log/error correlation); the ID is only
  /// added to the request as an `X-Request-ID` header when
  /// [OllamaConfig.sendRequestIdHeader] is enabled.
  Future<(http.Request, String)> prepareStreamingRequest(
    http.Request request,
  ) async {
    var req = request;

    // Apply auth
    final credentials =
        !request.headers.containsKey('Authorization') &&
            config.authProvider != null
        ? await config.authProvider!.getCredentials()
        : null;
    req = _applyAuthToRequest(req, credentials);

    // Apply logging
    return _applyLoggingToRequest(req);
  }

  /// Sends a streaming request with error handling.
  ///
  /// Returns the [http.StreamedResponse] if successful, or throws an
  /// [OllamaException] if the response indicates an error. [requestId] is used
  /// for error-log correlation.
  Future<http.StreamedResponse> sendStreamingRequest(
    http.Request request, {
    required String requestId,
  }) async {
    ensureNotClosed?.call();

    http.StreamedResponse streamedResponse;
    try {
      request.followRedirects = allowRedirects(request, config.redactionList);
      streamedResponse = await httpClient.send(request);

      if (streamedResponse.statusCode >= 300) {
        final fallback = rateLimitHeaders(streamedResponse);
        if (fallback == null) {
          throw mapHttpError(await http.Response.fromStream(streamedResponse));
        }
        final List<int> bytes;
        try {
          bytes = await http.ByteStream(
            streamedResponse.stream.timeout(config.timeout),
          ).toBytes();
        } on http.RequestAbortedException {
          rethrow;
        } on AbortedException {
          rethrow;
        } catch (_) {
          throw mapHttpError(fallback);
        }
        throw mapHttpError(
          http.Response.bytes(
            bytes,
            streamedResponse.statusCode,
            headers: streamedResponse.headers,
            request: streamedResponse.request,
          ),
        );
      }
    } catch (e, trace) {
      _logStreamError(e, requestId);
      Error.throwWithStackTrace(transportError(e), trace);
    }

    return streamedResponse;
  }

  /// Sends and parses an NDJSON request with request-scoped cancellation.
  ///
  /// Cancellation closes the local stream promptly while credentials, headers,
  /// or response data are pending. Native transport cancellation depends on the
  /// supplied client's [http.AbortableRequest] support.
  Stream<T> streamRequest<T>({
    required http.Request Function() createRequest,
    required T Function(Map<String, dynamic>) fromJson,
    Future<void>? abortTrigger,
    bool Function(T)? isTerminal,
    bool waitForEof = false,
  }) => _streamBody(
    createRequest: () {
      final request = createRequest();
      request.headers.putIfAbsent('Accept', () => 'application/x-ndjson');
      return request;
    },
    abortTrigger: abortTrigger,
    terminal: waitForEof ? null : isTerminal,
    transform: (body) {
      var complete = false;
      return bytesToLines(body).transform(
        StreamTransformer<String, T>.fromHandlers(
          handleData: (line, sink) {
            if (line.trim().isEmpty) return;
            // Keep the historical tolerance for non-JSON lines. A broken
            // trailing record invalidates an intermediate create success.
            complete = false;
            final Object? json;
            try {
              json = jsonDecode(line);
            } on FormatException {
              return;
            }
            if (json is! Map<String, dynamic>) return;
            try {
              if (json['error'] != null) throwInlineStreamError(json);
              final event = fromJson(json);
              if (waitForEof) complete = isTerminal?.call(event) ?? false;
              sink.add(event);
            } catch (error, trace) {
              sink
                ..addError(error, trace)
                ..close();
            }
          },
          handleDone: (sink) {
            if (!complete && isTerminal != null) {
              sink.addError(
                const StreamException(
                  message: 'Stream ended without its completion event',
                ),
              );
            }
            sink.close();
          },
        ),
      );
    },
  );

  /// Streams raw response bytes without buffering or decoding binary audio.
  ///
  /// Subscription cancellation and [abortTrigger] cancel the pending request
  /// and active response body. HTTP failures use the normal error hierarchy.
  Stream<List<int>> streamBytes({
    required http.Request Function() createRequest,
    Future<void>? abortTrigger,
  }) => _streamBody(
    createRequest: createRequest,
    abortTrigger: abortTrigger,
    transform: (body) => body,
  );

  Stream<T> _streamBody<T>({
    required http.Request Function() createRequest,
    required Stream<T> Function(Stream<List<int>>) transform,
    bool Function(T)? terminal,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final requestAbort = Completer<void>();
    StreamSubscription<dynamic>? subscription;
    late StreamController<T> controller;
    var stopped = false;
    Timer? timer;
    http.Response? rateLimit;
    final idle = Stopwatch();
    var requestId = generateRequestId();

    void stop({bool abort = true}) {
      if (stopped) return;
      stopped = true;
      timer?.cancel();
      idle.stop();
      if (abort && !requestAbort.isCompleted) requestAbort.complete();
      // The parser uses forwarding transformations, so canceling this
      // subscription reaches the body even when no complete line is available.
      subscription?.cancel().ignore();
    }

    void finish([Object? error, StackTrace? trace]) {
      if (stopped) return;
      if (error != null) controller.addError(transportError(error), trace);
      stop(abort: error != null);
      unawaited(controller.close());
    }

    void transportFailure(Object error, [StackTrace? trace]) {
      final fallback = rateLimit;
      if (fallback != null &&
          error is! http.RequestAbortedException &&
          error is! AbortedException) {
        finish(mapHttpError(fallback), trace);
      } else {
        finish(error, trace);
      }
    }

    void resetTimeout() {
      timer?.cancel();
      if (stopped || controller.isPaused) return;
      idle
        ..reset()
        ..start();
      timer = Timer(config.timeout, () {
        transportFailure(
          TimeoutException(
            message: 'Timed out waiting for stream data',
            timeout: config.timeout,
            elapsed: idle.elapsed,
          ),
        );
      });
    }

    Future<void> run() async {
      resetTimeout();
      try {
        ensureNotClosed?.call();
        final request = createRequest();
        requestId =
            visibleRequestId(request, config.redactionList) ?? requestId;
        final (prepared, correlationId) = await prepareStreamingRequest(
          request,
        );
        if (stopped) return;
        ensureNotClosed?.call();
        requestId = correlationId;
        final abortable =
            http.AbortableRequest(
                prepared.method,
                prepared.url,
                abortTrigger: requestAbort.future,
              )
              ..headers.addAll(prepared.headers)
              ..bodyBytes = prepared.bodyBytes
              ..followRedirects = allowRedirects(prepared, config.redactionList)
              ..maxRedirects = prepared.maxRedirects
              ..persistentConnection = prepared.persistentConnection;
        final response = await httpClient.send(abortable);
        if (stopped) {
          // A custom client may ignore native abort and return a response later.
          response.stream.listen(null).cancel().ignore();
          return;
        }
        resetTimeout();
        final bytes = response.stream.map((chunk) {
          if (chunk.isNotEmpty) resetTimeout();
          return chunk;
        });
        if (response.statusCode >= 300) {
          rateLimit = rateLimitHeaders(response);
          final errorBytes = <int>[];
          subscription = bytes.listen(
            errorBytes.addAll,
            onError: transportFailure,
            onDone: () {
              if (stopped) return;
              try {
                finish(
                  mapHttpError(
                    http.Response.bytes(
                      errorBytes,
                      response.statusCode,
                      headers: response.headers,
                      request: response.request,
                    ),
                  ),
                );
              } catch (error, trace) {
                finish(error, trace);
              }
            },
          );
        } else {
          subscription = transform(bytes).listen(
            (event) {
              if (stopped) return;
              try {
                final done = terminal?.call(event) ?? false;
                controller.add(event);
                // Async subscription cleanup must not delay public completion.
                if (done) finish();
              } catch (error, trace) {
                finish(error, trace);
              }
            },
            onError: finish,
            onDone: finish,
          );
        }
        if (controller.isPaused) subscription?.pause();
      } catch (error, trace) {
        if (!stopped) {
          _logStreamError(error, requestId);
          transportFailure(error, trace);
        }
      }
    }

    controller = StreamController<T>(
      onListen: () {
        if (abortTrigger != null) {
          void abort([Object? cause]) {
            finish(
              AbortedException(
                message: 'Request aborted by user',
                correlationId: requestId,
                timestamp: DateTime.now(),
                stage: AbortionStage.duringStream,
                reason: cause == null ? null : transportError(cause),
              ),
            );
          }

          unawaited(abortTrigger.then((_) => abort(), onError: abort));
        }
        unawaited(run());
      },
      onPause: () {
        timer?.cancel();
        subscription?.pause();
      },
      onResume: () {
        resetTimeout();
        subscription?.resume();
      },
      onCancel: stop,
    );
    return controller.stream;
  }

  /// Applies auth credentials to a request.
  http.Request _applyAuthToRequest(
    http.Request request,
    AuthCredentials? credentials,
  ) {
    if (credentials == null || request.headers.containsKey('Authorization')) {
      return request;
    }

    return switch (credentials) {
      BearerTokenCredentials(:final token) =>
        http.Request(request.method, request.url)
          ..headers.addAll(request.headers)
          ..headers['Authorization'] = 'Bearer $token'
          ..bodyBytes = request.bodyBytes
          ..encoding = request.encoding
          ..followRedirects = request.followRedirects
          ..maxRedirects = request.maxRedirects
          ..persistentConnection = request.persistentConnection,
      NoAuthCredentials() => request,
    };
  }

  /// Derives a request ID for the request and logs it.
  ///
  /// Returns the request together with its ID. The `X-Request-ID` header is
  /// only added to the outgoing request when
  /// [OllamaConfig.sendRequestIdHeader] is enabled and the caller didn't
  /// already supply one; otherwise the ID is used for logging only.
  (http.Request, String) _applyLoggingToRequest(http.Request request) {
    final requestId =
        visibleRequestId(request, config.redactionList) ?? generateRequestId();

    if (config.logLevel.value <= Level.INFO.value) {
      Logger('Ollama.HTTP').info(
        'REQUEST [$requestId] ${request.method} ${diagnosticUrl(request.url)}',
      );
    }

    if (config.sendRequestIdHeader &&
        !request.headers.containsKey('X-Request-ID')) {
      final updatedRequest = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..headers['X-Request-ID'] = requestId
        ..bodyBytes = request.bodyBytes
        ..encoding = request.encoding
        ..followRedirects = request.followRedirects
        ..maxRedirects = request.maxRedirects
        ..persistentConnection = request.persistentConnection;

      return (updatedRequest, requestId);
    }

    return (request, requestId);
  }

  /// Maps an HTTP error response to an [OllamaException].
  OllamaException mapHttpError(http.Response response) {
    final statusCode = response.statusCode;
    final body = errorResponseBody(response);
    var message = 'HTTP $statusCode error';
    final details = <Object>[];

    try {
      final errorDetails = jsonDecode(body);
      if (errorDetails is Map<String, dynamic>) {
        final error = errorDetails['error'];
        if (error is Map<String, dynamic>) {
          details.add({...error}..remove('signin_url'));
        }
        message = switch (error) {
          String() => error,
          Map<String, dynamic>() => error['message']?.toString() ?? message,
          _ => message,
        };
      }
    } catch (_) {
      if (body.isNotEmpty && body.length < 200) {
        message = body;
      }
    }

    if (statusCode == 401) {
      return AuthenticationException(
        message: message,
        details: details,
        signinUrl: signInHint(body),
      );
    }

    if (statusCode == 429) {
      return RateLimitException(
        statusCode: statusCode,
        message: message,
        details: details,
        retryAfter: parseRetryAfter(
          response.headers,
          now: DateTime.now(),
        ).deadline,
      );
    }

    return ApiException(
      statusCode: statusCode,
      message: message,
      details: details,
    );
  }

  /// Logs a streaming error.
  void _logStreamError(Object error, String requestId) {
    if (config.logLevel.value <= Level.SEVERE.value) {
      Logger(
        'Ollama.HTTP',
      ).severe('STREAM ERROR [$requestId] ${error.runtimeType}');
    }
  }

  /// Checks for inline errors in NDJSON stream data and throws
  /// [StreamException] if found.
  ///
  /// Ollama embeds errors in HTTP 200 streaming responses as
  /// `{"error": "message string"}`.
  Never throwInlineStreamError(Map<String, dynamic> json) {
    final error = json['error'];
    final message = switch (error) {
      String() => error,
      {'message': final String detail} => detail,
      _ => 'Unknown stream error',
    };
    throw StreamException(message: message, partialData: jsonEncode(json));
  }
}
