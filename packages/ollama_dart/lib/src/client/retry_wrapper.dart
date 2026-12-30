import 'dart:async' as dart_async;
import 'dart:math';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../platform/http_utils.dart';
import 'config.dart';
import 'retry_after.dart';

/// Wraps HTTP transport execution with retry logic.
///
/// This implements exponential backoff with jitter for retrying failed requests.
/// In the Ollama client integration, this wrapper is applied by the interceptor
/// chain only for regular `http.Request` instances. Buffered audio uploads
/// are materialized as regular requests before entering the chain. Live
/// multipart bodies and streaming operations bypass retries.
///
/// ## Retry Conditions
///
/// Retries are attempted for:
/// - Rate limit responses (HTTP 429) - any method within the wait budget
/// - Server errors (HTTP 5xx) - idempotent methods only
/// - Timeout exceptions - idempotent methods only
/// - Connection errors - idempotent methods only
///
/// Retries are NOT attempted for:
/// - Client errors (HTTP 4xx except 429)
/// - Aborted requests
/// - Non-idempotent methods (POST, PATCH) for 5xx, timeout, or connection errors
///
/// Note: HTTP 429 (rate limit) is any method within the wait budget,
/// as the request was not processed due to rate limiting.
///
/// ## Example
///
/// ```dart
/// Future<http.Response> fetchVersion(http.Client httpClient) async {
///   final wrapper = RetryWrapper(config: const OllamaConfig());
///   final request = http.Request(
///     'GET', Uri.parse('http://localhost:11434/api/version'),
///   );
///   return wrapper.executeWithRetry(
///     request,
///     () async {
///       // Each attempt needs a fresh request: a request is finalized once.
///       final attempt = http.Request(request.method, request.url);
///       return http.Response.fromStream(await httpClient.send(attempt));
///     },
///     null,
///     'req_123',
///   );
/// }
/// ```
class RetryWrapper {
  /// Creates a [RetryWrapper] with the given configuration.
  RetryWrapper({required this.config}) : _random = Random();

  /// The configuration containing retry policy settings.
  final OllamaConfig config;

  /// Random number generator for jitter.
  final Random _random;

  /// Server wait limit for 429 responses and delay cap for 5xx responses.
  static const _serverRetryAfterMultiplier = 2;

  // Longer browser timers may fire immediately due to signed 32-bit overflow.
  static const _maxTimerDelay = Duration(milliseconds: 0x7fffffff);

  /// Executes an HTTP request with retry logic.
  ///
  /// The [execute] function performs the actual HTTP transport.
  /// The optional [abortTrigger] allows immediate abort during retry delays.
  /// The [correlationId] is used for request tracing.
  ///
  /// Returns the HTTP response after successful execution.
  /// Throws the last exception if all retries are exhausted.
  Future<http.Response> executeWithRetry(
    http.BaseRequest request,
    Future<http.Response> Function() execute,
    Future<void>? abortTrigger,
    String correlationId,
  ) async {
    var attempt = 0;
    var delay = config.retryPolicy.initialDelay;

    while (attempt <= config.retryPolicy.maxRetries) {
      try {
        final response = await execute();

        // Check for retryable status codes
        if (_shouldRetry(response.statusCode, request.method, attempt)) {
          final now = DateTime.now();
          final hint = parseRetryAfter(response.headers, now: now);
          final retryAfter = hint.deadline?.difference(now);
          final maxServerDelay =
              config.retryPolicy.maxDelay * _serverRetryAfterMultiplier;
          if (response.statusCode == 429 &&
              (hint.overflow ||
                  (retryAfter != null && retryAfter > maxServerDelay))) {
            return response;
          }
          if (retryAfter != null) {
            delay = retryAfter > maxServerDelay ? maxServerDelay : retryAfter;
          }

          // Enforce minimum delay to prevent tight retry loops (e.g., Retry-After: 0)
          final effectiveDelay = delay < config.retryPolicy.initialDelay
              ? config.retryPolicy.initialDelay
              : delay;
          if (effectiveDelay > _maxTimerDelay) return response;
          await _delayWithAbortCheck(
            effectiveDelay,
            abortTrigger,
            correlationId,
          );
          attempt++;
          delay = _exponentialBackoff(delay);
          continue;
        }

        return response;
      } on AbortedException {
        // Don't retry after abort - propagate immediately
        rethrow;
      } on TimeoutException {
        // Retry on package-specific timeout for idempotent methods only
        if (!_isIdempotent(request.method) ||
            attempt >= config.retryPolicy.maxRetries) {
          rethrow;
        }

        await _delayWithAbortCheck(delay, abortTrigger, correlationId);
        attempt++;
        delay = _exponentialBackoff(delay);
      } on dart_async.TimeoutException {
        // Retry on dart:async timeout for idempotent methods only
        if (!_isIdempotent(request.method) ||
            attempt >= config.retryPolicy.maxRetries) {
          rethrow;
        }

        await _delayWithAbortCheck(delay, abortTrigger, correlationId);
        attempt++;
        delay = _exponentialBackoff(delay);
      } on http.ClientException {
        // Retry on HTTP client errors for idempotent methods only.
        // This also handles SocketException on IO platforms (wrapped by http package)
        // and network errors on web platforms.
        if (!_isIdempotent(request.method) ||
            attempt >= config.retryPolicy.maxRetries) {
          rethrow;
        }

        await _delayWithAbortCheck(delay, abortTrigger, correlationId);
        attempt++;
        delay = _exponentialBackoff(delay);
      } catch (e) {
        // Handle SocketException on IO platforms (when not wrapped by http package)
        if (isSocketException(e)) {
          if (!_isIdempotent(request.method) ||
              attempt >= config.retryPolicy.maxRetries) {
            rethrow;
          }

          await _delayWithAbortCheck(delay, abortTrigger, correlationId);
          attempt++;
          delay = _exponentialBackoff(delay);
        } else {
          rethrow;
        }
      }
    }

    // Should never reach here; reaching this point indicates a logic error.
    throw StateError('Unreachable: executeWithRetry fell through retry loop');
  }

  /// Determines if a response should be retried based on status code.
  bool _shouldRetry(int statusCode, String method, int attempt) {
    if (attempt >= config.retryPolicy.maxRetries) {
      return false;
    }

    // Retry rate limits
    if (statusCode == 429) {
      return true;
    }

    // Retry 5xx errors for idempotent methods
    if (statusCode >= 500 && statusCode < 600) {
      return _isIdempotent(method);
    }

    return false;
  }

  /// Checks if an HTTP method is idempotent and safe to retry.
  ///
  /// Idempotent methods: GET, HEAD, OPTIONS, PUT, DELETE
  /// Non-idempotent: POST, PATCH (may create duplicates on retry)
  bool _isIdempotent(String method) {
    const idempotentMethods = {'GET', 'HEAD', 'OPTIONS', 'PUT', 'DELETE'};
    return idempotentMethods.contains(method.toUpperCase());
  }

  /// Applies exponential backoff to the current delay.
  ///
  /// Ensures:
  /// - Minimum delay of [RetryPolicy.initialDelay] to avoid tight retry loops
  ///   when Retry-After is 0 or resolves to a past/now HTTP-date
  /// - Monotonic backoff: once we reach or exceed [RetryPolicy.maxDelay], we
  ///   don't decrease the delay on subsequent attempts
  Duration _exponentialBackoff(Duration currentDelay) {
    // Enforce minimum delay to prevent tight retry loops
    if (currentDelay < config.retryPolicy.initialDelay) {
      return config.retryPolicy.initialDelay;
    }
    // If current delay already meets or exceeds max, keep it (monotonic)
    if (currentDelay >= config.retryPolicy.maxDelay) {
      return currentDelay;
    }
    final nextDelay = currentDelay * 2;
    return nextDelay > config.retryPolicy.maxDelay
        ? config.retryPolicy.maxDelay
        : nextDelay;
  }

  /// Computes a delay with jitter to avoid thundering herd problem.
  ///
  /// Adds random jitter to the base delay based on the configured jitter
  /// factor (defaults to 10%). The jitter amount is bounded so that it never
  /// pushes the effective delay past the configured maximum retry delay. If
  /// the base delay already exceeds the maximum (e.g., from a server-provided
  /// Retry-After header), it is returned unchanged to preserve the server's
  /// requested delay.
  Duration _computeJitteredDelay(Duration delay) {
    final jitterFactor = config.retryPolicy.jitter;
    final baseMs = delay.inMilliseconds;
    final maxMs = min(
      config.retryPolicy.maxDelay.inMilliseconds,
      _maxTimerDelay.inMilliseconds,
    );

    // If the base delay is already at or above the max, don't add jitter.
    // This preserves server-provided Retry-After values that may exceed
    // maxDelay (up to 2x maxDelay per upstream clamping).
    if (baseMs >= maxMs) {
      return delay;
    }

    // Compute jitter bounded by both the factor and available headroom
    final maxJitterFromFactor = (jitterFactor * baseMs).round();
    final headroom = maxMs - baseMs;
    final allowedJitterMs = min(maxJitterFromFactor, headroom);
    final jitterMs = (_random.nextDouble() * allowedJitterMs).round();

    return delay + Duration(milliseconds: jitterMs);
  }

  /// Delays with jitter to avoid thundering herd problem.
  Future<void> _delayWithJitter(Duration delay) async {
    await Future<void>.delayed(_computeJitteredDelay(delay));
  }

  /// Delays with abort check.
  ///
  /// Aborts immediately if the trigger fires during the delay.
  Future<void> _delayWithAbortCheck(
    Duration delay,
    Future<void>? abortTrigger,
    String correlationId,
  ) async {
    if (abortTrigger == null) {
      await _delayWithJitter(delay);
    } else {
      final elapsed = dart_async.Completer<bool>();
      final timer = dart_async.Timer(
        _computeJitteredDelay(delay),
        () => elapsed.complete(false),
      );
      final bool wasAborted;
      try {
        wasAborted = await Future.any([
          elapsed.future,
          abortTrigger.then((_) => true, onError: (_) => true),
        ]);
      } finally {
        timer.cancel();
      }
      if (wasAborted) {
        throw AbortedException(
          message: 'Request aborted during retry delay',
          correlationId: correlationId,
          stage: AbortionStage.beforeRequest,
          timestamp: DateTime.now(),
        );
      }
    }
  }
}
