import 'package:http/http.dart' as http;

import '../interceptors/interceptor.dart';
import '../utils/request_id.dart';
import 'buffered_request.dart';
import 'retry_wrapper.dart';

/// Builds and executes an interceptor chain.
class InterceptorChain {
  /// List of interceptors to execute in order.
  final List<Interceptor> interceptors;

  /// HTTP client for transport layer.
  final http.Client httpClient;

  /// Retry wrapper for transport execution.
  final RetryWrapper? retryWrapper;

  /// Deadline for each transport attempt, including the response body.
  final Duration? timeout;

  /// Callback to check if the client has been closed.
  final void Function()? ensureNotClosed;

  /// Creates an [InterceptorChain].
  InterceptorChain({
    required this.interceptors,
    required this.httpClient,
    this.retryWrapper,
    this.timeout,
    this.ensureNotClosed,
  });

  /// Executes the interceptor chain for a request.
  ///
  /// The optional [abortTrigger] allows canceling the request before completion.
  /// [requestFactory] enables retries for replayable multipart bodies. It must
  /// return a fresh, unfinalized request with the same method, URL, and body on
  /// each call. Headers and connection settings from the intercepted request
  /// are copied onto each attempt.
  ///
  /// [authInApiKeyHeader] selects the x-api-key authentication header.
  /// [redactErrorBody] omits the body from diagnostic errors.
  ///
  /// Returns the HTTP response after all interceptors have processed it.
  Future<http.Response> execute(
    http.BaseRequest request, {
    Future<void>? abortTrigger,
    http.BaseRequest Function()? requestFactory,
    bool authInApiKeyHeader = false,
    bool redactErrorBody = false,
  }) {
    ensureNotClosed?.call();
    final context = RequestContext(
      request: request,
      metadata: {},
      abortTrigger: abortTrigger,
      authInApiKeyHeader: authInApiKeyHeader,
      redactErrorBody: redactErrorBody,
    );

    return _buildChain(0, requestFactory)(context);
  }

  /// Builds the interceptor chain recursively.
  InterceptorNext _buildChain(
    int index,
    http.BaseRequest Function()? requestFactory,
  ) {
    if (index >= interceptors.length) {
      // Terminal: execute the actual HTTP request
      // Per spec, retry wraps the transport execution
      return (context) {
        final originalRequest = context.request;

        final correlationId =
            context.metadata['correlationId'] as String? ??
            context.request.headers['X-Request-ID'] ??
            generateRequestId();

        Future<http.Response> executeTransport() {
          ensureNotClosed?.call();
          final request = requestFactory == null
              ? originalRequest
              : (requestFactory()
                  ..headers.clear()
                  ..headers.addAll(originalRequest.headers)
                  ..followRedirects = originalRequest.followRedirects
                  ..maxRedirects = originalRequest.maxRedirects
                  ..persistentConnection =
                      originalRequest.persistentConnection);
          return sendBuffered(
            httpClient,
            request,
            timeout: timeout,
            abortTrigger: context.abortTrigger,
            correlationId: correlationId,
          );
        }

        // Execute with or without retry wrapper
        if (retryWrapper != null &&
            (originalRequest is http.Request || requestFactory != null)) {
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
      final next = _buildChain(index + 1, requestFactory);

      return interceptor.intercept(context, next);
    };
  }
}
