import 'package:logging/logging.dart';

import '../auth/auth_provider.dart';
import '../platform/environment.dart';
import 'environment_host.dart';

/// Retry policy configuration.
class RetryPolicy {
  /// Maximum number of retry attempts.
  final int maxRetries;

  /// Initial delay before first retry.
  final Duration initialDelay;

  /// Maximum delay for exponential backoff.
  ///
  /// Visible server hints can extend this to twice the limit. Longer 429 hints
  /// stop automatic retries so callers can reschedule.
  final Duration maxDelay;

  /// Jitter factor (0.0 - 1.0).
  final double jitter;

  /// Creates a [RetryPolicy].
  const RetryPolicy({
    this.maxRetries = 3,
    this.initialDelay = const Duration(seconds: 1),
    this.maxDelay = const Duration(seconds: 60),
    this.jitter = 0.1,
  });

  /// Default retry policy (3 retries, 1s initial delay).
  static const defaultPolicy = RetryPolicy();
}

/// Configuration for the Ollama client.
class OllamaConfig {
  /// Base URL for the Ollama API.
  ///
  /// Defaults to `http://localhost:11434` for local Ollama instances.
  final String baseUrl;

  /// Authentication provider for dynamic credential retrieval.
  ///
  /// For local Ollama instances, this can be left as null or set to
  /// [NoAuthProvider]. For remote instances with authentication,
  /// use [BearerTokenProvider].
  ///
  /// Example:
  /// ```dart
  /// final config = OllamaConfig(
  ///   authProvider: BearerTokenProvider('YOUR_TOKEN'),
  /// );
  /// ```
  final AuthProvider? authProvider;

  /// Default headers to include in all requests.
  final Map<String, String> defaultHeaders;

  /// Default query parameters to include in all requests.
  final Map<String, String> defaultQueryParams;

  /// Timeout for credential lookup and each buffered transport attempt.
  /// Streams apply it to startup and idle intervals between received bytes.
  final Duration timeout;

  /// Retry policy.
  final RetryPolicy retryPolicy;

  /// Log level.
  final Level logLevel;

  /// Fields to redact in logs (case-insensitive).
  final List<String> redactionList;

  /// Whether to send the `X-Request-ID` header on outgoing requests.
  ///
  /// Defaults to `false`. A request ID is always generated internally for
  /// logging and error correlation; this flag only controls whether that ID is
  /// added to the outgoing HTTP request.
  ///
  /// It defaults to `false` because Ollama's CORS allow-list does not include
  /// `X-Request-ID`, so sending it triggers a failed preflight in browser
  /// targets (Flutter Web / dart2wasm). Enable it only when talking to an
  /// intermediary (e.g. a reverse proxy) that you've configured to accept it.
  ///
  /// An `X-Request-ID` set explicitly by the caller (e.g. via [defaultHeaders])
  /// is always sent, regardless of this flag.
  final bool sendRequestIdHeader;

  /// Creates an [OllamaConfig].
  const OllamaConfig({
    this.baseUrl = 'http://localhost:11434',
    this.authProvider,
    this.defaultHeaders = const {},
    this.defaultQueryParams = const {},
    this.timeout = const Duration(minutes: 5),
    this.retryPolicy = RetryPolicy.defaultPolicy,
    this.logLevel = Level.INFO,
    this.redactionList = const [
      'authorization',
      'token',
      'password',
      'secret',
      'bearer',
    ],
    this.sendRequestIdHeader = false,
  });

  /// Creates an [OllamaConfig] using runtime environment variables.
  ///
  /// Optionally reads `OLLAMA_HOST` for a custom base URL.
  /// Defaults to `http://localhost:11434` if not set.
  ///
  /// Throws [UnsupportedError] on web platforms.
  factory OllamaConfig.fromEnvironment() {
    final host = getEnvironmentVariable('OLLAMA_HOST');
    return OllamaConfig(baseUrl: environmentHost(host));
  }

  /// Creates a copy with overridden values.
  OllamaConfig copyWith({
    String? baseUrl,
    AuthProvider? authProvider,
    Map<String, String>? defaultHeaders,
    Map<String, String>? defaultQueryParams,
    Duration? timeout,
    RetryPolicy? retryPolicy,
    Level? logLevel,
    List<String>? redactionList,
    bool? sendRequestIdHeader,
  }) {
    return OllamaConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      authProvider: authProvider ?? this.authProvider,
      defaultHeaders: defaultHeaders ?? this.defaultHeaders,
      defaultQueryParams: defaultQueryParams ?? this.defaultQueryParams,
      timeout: timeout ?? this.timeout,
      retryPolicy: retryPolicy ?? this.retryPolicy,
      logLevel: logLevel ?? this.logLevel,
      redactionList: redactionList ?? this.redactionList,
      sendRequestIdHeader: sendRequestIdHeader ?? this.sendRequestIdHeader,
    );
  }
}
