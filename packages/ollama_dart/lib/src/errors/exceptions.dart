/// Metadata about the HTTP request that caused an error.
class RequestMetadata {
  /// HTTP method.
  final String method;

  /// Request URL.
  final Uri url;

  /// Request headers (redacted for security).
  final Map<String, String> headers;

  /// Correlation/request ID.
  final String correlationId;

  /// When the request was sent.
  final DateTime timestamp;

  /// Attempt number (for retried requests).
  final int attemptNumber;

  /// Creates [RequestMetadata].
  const RequestMetadata({
    required this.method,
    required this.url,
    required this.headers,
    required this.correlationId,
    required this.timestamp,
    this.attemptNumber = 0,
  });
}

/// Metadata about the HTTP response that caused an error.
class ResponseMetadata {
  /// HTTP status code.
  final int statusCode;

  /// Response headers.
  final Map<String, String> headers;

  /// Excerpt of response body (first 200 chars, redacted).
  final String bodyExcerpt;

  /// Request latency.
  final Duration latency;

  /// Creates [ResponseMetadata].
  const ResponseMetadata({
    required this.statusCode,
    required this.headers,
    required this.bodyExcerpt,
    required this.latency,
  });
}

/// Base sealed class for all Ollama exceptions.
///
/// Subtypes:
/// - [ApiException] — HTTP/API errors (includes [AuthenticationException],
///   [RateLimitException])
/// - [ValidationException] — Client-side validation errors
/// - [TimeoutException] — Request timeouts
/// - [AbortedException] — Request cancellation
/// - [StreamException] — Errors detected in streaming data
sealed class OllamaException implements Exception {
  /// Creates an [OllamaException].
  const OllamaException();

  /// Human-readable error message.
  String get message;

  /// Optional stack trace.
  StackTrace? get stackTrace;

  /// Original exception that caused this exception (for exception chaining).
  Exception? get cause;

  @override
  String toString() => 'OllamaException: $message';
}

/// Exception for HTTP/API errors.
class ApiException extends OllamaException {
  /// The HTTP status code returned by the API.
  final int statusCode;

  @override
  final String message;

  /// Additional error details from the server.
  final List<Object> details;

  @override
  final StackTrace? stackTrace;

  /// Request metadata (for debugging).
  final RequestMetadata? requestMetadata;

  /// Response metadata (for debugging).
  final ResponseMetadata? responseMetadata;

  @override
  final Exception? cause;

  /// Creates an [ApiException].
  const ApiException({
    required this.statusCode,
    required this.message,
    this.details = const [],
    this.stackTrace,
    this.requestMetadata,
    this.responseMetadata,
    this.cause,
  }) : super();

  @override
  String toString() {
    final buffer = StringBuffer('ApiException($statusCode): $message');
    if (requestMetadata != null) {
      buffer
        ..write(
          '\n  Request: ${requestMetadata!.method} ${requestMetadata!.url}',
        )
        ..write('\n  Request ID: ${requestMetadata!.correlationId}');
    }
    if (responseMetadata != null) {
      buffer.write(
        '\n  Latency: ${responseMetadata!.latency.inMilliseconds}ms',
      );
    }
    if (cause != null) {
      buffer.write('\n  Caused by: $cause');
    }
    return buffer.toString();
  }
}

/// Exception for authentication errors (HTTP 401).
///
/// Thrown when the API returns a 401 status code, typically indicating
/// an invalid or expired API key.
class AuthenticationException extends ApiException {
  /// Sign-in URL supplied by the server, if present. Treat it as untrusted
  /// input and validate the origin before offering it to a user.
  final String? signinUrl;

  /// Creates an [AuthenticationException].
  const AuthenticationException({
    this.signinUrl,
    required super.message,
    super.details,
    super.stackTrace,
    super.requestMetadata,
    super.responseMetadata,
    super.cause,
  }) : super(statusCode: 401);

  @override
  String toString() => 'AuthenticationException: $message';
}

/// Exception for client-side validation errors.
class ValidationException extends OllamaException {
  @override
  final String message;

  /// Field-specific validation errors.
  final Map<String, List<String>> fieldErrors;

  @override
  final StackTrace? stackTrace;

  @override
  final Exception? cause;

  /// Creates a [ValidationException].
  const ValidationException({
    required this.message,
    required this.fieldErrors,
    this.stackTrace,
    this.cause,
  }) : super();

  @override
  String toString() => 'ValidationException: $message\nFields: $fieldErrors';
}

/// Exception for rate limit (429) errors.
class RateLimitException extends ApiException {
  /// Server retry deadline from Retry-After seconds or an HTTP date.
  ///
  /// Cross-origin browsers may hide the header and leave this null.
  /// This can be in the past. The retry policy only bounds automatic waits.
  final DateTime? retryAfter;

  /// Creates a [RateLimitException].
  const RateLimitException({
    required super.statusCode,
    required super.message,
    super.details,
    super.stackTrace,
    super.requestMetadata,
    super.responseMetadata,
    super.cause,
    this.retryAfter,
  });

  @override
  String toString() {
    final buffer = StringBuffer('RateLimitException($statusCode): $message');
    if (retryAfter != null) {
      buffer.write(' (retry after: $retryAfter)');
    }
    if (requestMetadata != null) {
      buffer.write('\n  Request ID: ${requestMetadata!.correlationId}');
    }
    return buffer.toString();
  }
}

/// Exception for request timeouts.
class TimeoutException extends OllamaException {
  @override
  final String message;

  /// Configured timeout duration.
  final Duration timeout;

  /// Elapsed time before timeout.
  final Duration elapsed;

  @override
  final StackTrace? stackTrace;

  @override
  final Exception? cause;

  /// Creates a [TimeoutException].
  const TimeoutException({
    required this.message,
    required this.timeout,
    required this.elapsed,
    this.stackTrace,
    this.cause,
  }) : super();

  @override
  String toString() =>
      'TimeoutException: $message (timeout: $timeout, elapsed: $elapsed)';
}

/// Stage at which request was aborted.
enum AbortionStage {
  /// Aborted before network request was sent.
  beforeRequest,

  /// Aborted during request transmission.
  duringRequest,

  /// Aborted during response reception.
  duringResponse,

  /// Aborted during streaming response consumption.
  duringStream,
}

/// Exception thrown when a request is aborted by user.
class AbortedException extends OllamaException {
  @override
  final String message;

  /// Correlation ID for tracking.
  final String correlationId;

  /// When the request was aborted.
  final DateTime timestamp;

  /// Whether abortion occurred before or during response.
  final AbortionStage stage;

  /// Original abort reason, if provided.
  final Object? reason;

  @override
  final StackTrace? stackTrace;

  @override
  final Exception? cause;

  /// Creates an [AbortedException].
  const AbortedException({
    required this.message,
    required this.correlationId,
    required this.timestamp,
    required this.stage,
    this.reason,
    this.stackTrace,
    this.cause,
  }) : super();

  /// Creates from http RequestAbortedException.
  factory AbortedException.fromHttpException(
    Exception httpException, {
    required String correlationId,
    required AbortionStage stage,
  }) {
    return AbortedException(
      message: httpException.toString(),
      correlationId: correlationId,
      timestamp: DateTime.now(),
      stage: stage,
      reason: httpException,
    );
  }

  @override
  String toString() =>
      'AbortedException($stage): $message [ID: $correlationId]';
}

/// Exception for errors detected in streaming data.
///
/// Thrown when the server sends an error embedded in an HTTP 200 streaming
/// response (e.g., `{"error": "model not found"}`).
class StreamException extends OllamaException {
  @override
  final String message;

  /// Any partial data received before the error occurred.
  final String? partialData;

  @override
  final StackTrace? stackTrace;

  @override
  final Exception? cause;

  /// Creates a [StreamException].
  const StreamException({
    required this.message,
    this.partialData,
    this.stackTrace,
    this.cause,
  }) : super();

  @override
  String toString() => 'StreamException: $message';
}
