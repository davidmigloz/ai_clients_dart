import 'package:http/http.dart' as http;
import '../interceptors/interceptor.dart';
import '../utils/redactor.dart';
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
  ///
  /// [checkActive] can prevent an attempt from starting after asynchronous
  /// preparation and prevent reading a response that arrived after cancellation.
  ///
  /// [diagnosticRedactor] applies additional redaction to this operation.
  /// [skipResponseBodyDiagnostics] omits the response body from logging.
  /// [statusOnlyResponseDiagnostics] omits response headers, bodies, and
  /// error details while keeping the HTTP status and timing.
  ///
  /// Set [skipAuthentication] when the operation already supplied credentials.
  /// Returns the HTTP response after all interceptors have processed it.
  Future<http.Response> execute(
    http.BaseRequest request, {
    Future<void>? abortTrigger,
    void Function()? checkActive,
    Redactor? diagnosticRedactor,
    bool skipAuthentication = false,
    bool skipResponseBodyDiagnostics = false,
    bool statusOnlyResponseDiagnostics = false,
  }) {
    ensureNotClosed?.call();

    final context = RequestContext(
      request: request,
      metadata: {},
      abortTrigger: abortTrigger,
      diagnosticRedactor: diagnosticRedactor,
      skipAuthentication: skipAuthentication,
      skipResponseBodyDiagnostics: skipResponseBodyDiagnostics,
      statusOnlyResponseDiagnostics: statusOnlyResponseDiagnostics,
    );

    return _buildChain(0, checkActive)(context);
  }

  /// Builds the interceptor chain recursively.
  InterceptorNext _buildChain(int index, void Function()? checkActive) {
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
          checkActive?.call();
          return sendBuffered(
            httpClient,
            originalRequest,
            timeout: timeout,
            abortTrigger: context.abortTrigger,
            correlationId: correlationId,
            checkActive: checkActive,
            redactCause: context.statusOnlyResponseDiagnostics,
          );
        }

        // Execute with or without retry wrapper
        if (retryWrapper != null && originalRequest is http.Request) {
          // Per spec: Retry wraps transport execution
          return retryWrapper!.executeWithRetry(
            originalRequest,
            executeTransport,
            context
                .abortTrigger, // Pass abort trigger for retry delay interruption
            correlationId, // Pass correlation ID for error tracing
          );
        } else {
          return executeTransport();
        }
      };
    }

    // Recursive: call current interceptor with next in chain
    return (context) {
      final interceptor = interceptors[index];
      final next = _buildChain(index + 1, checkActive);

      return interceptor.intercept(context, next);
    };
  }
}
