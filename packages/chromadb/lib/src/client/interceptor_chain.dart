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
  /// When [isIdempotent] is true, POST requests are treated as idempotent
  /// for retry purposes.
  Future<http.Response> execute(
    http.BaseRequest request, {
    Future<void>? abortTrigger,
    bool isIdempotent = false,
  }) {
    ensureNotClosed?.call();

    final context = RequestContext(
      request: request,
      metadata: {'timestamp': DateTime.now()},
      abortTrigger: abortTrigger,
    );

    return _buildChain(0, isIdempotent: isIdempotent)(context);
  }

  /// Builds the interceptor chain recursively.
  InterceptorNext _buildChain(int index, {bool isIdempotent = false}) {
    if (index >= interceptors.length) {
      // Terminal: execute the actual HTTP request
      return (context) {
        final originalRequest = context.request;

        Future<http.Response> executeTransport() {
          ensureNotClosed?.call();
          return sendBuffered(
            httpClient,
            originalRequest,
            timeout: timeout,
            abortTrigger: context.abortTrigger,
          );
        }

        // Execute with or without retry wrapper
        if (retryWrapper != null && originalRequest is http.Request) {
          final correlationId =
              context.metadata['correlationId'] as String? ??
              context.request.headers['X-Request-ID'] ??
              generateRequestId();

          return retryWrapper!.executeWithRetry(
            originalRequest,
            executeTransport,
            context.abortTrigger,
            correlationId,
            isIdempotent: isIdempotent,
          );
        } else {
          return executeTransport();
        }
      };
    }

    // Recursive: call current interceptor with next in chain
    return (context) {
      final interceptor = interceptors[index];
      final next = _buildChain(index + 1, isIdempotent: isIdempotent);

      return interceptor.intercept(context, next);
    };
  }
}
