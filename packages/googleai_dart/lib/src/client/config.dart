import 'package:logging/logging.dart';
import '../auth/auth_provider.dart';
import '../models/copy_with_sentinel.dart';
import '../platform/environment.dart';
import '../utils/redactor.dart';

/// API version for the GoogleAI and Vertex AI APIs.
/// https://ai.google.dev/gemini-api/docs/api-versions
enum ApiVersion {
  /// Stable version (v1) - Production-ready with guaranteed stability.
  v1('v1'),

  /// Beta version (v1beta) for Gemini Developer API preview features.
  v1beta('v1beta'),

  /// Beta version (v1beta1) for Vertex AI preview features.
  v1beta1('v1beta1');

  /// The version string used in API URLs.
  final String value;

  const ApiVersion(this.value);
}

/// API mode determining which Google AI service to use.
enum ApiMode {
  /// Google AI (Gemini Developer API) - Uses generativelanguage.googleapis.com
  googleAI,

  /// Vertex AI - Uses a GCP project and a location-specific endpoint.
  ///
  /// See [GoogleAIConfig.vertexAIHost] for hostname selection.
  vertexAI,
}

/// Retry policy configuration.
class RetryPolicy {
  /// Maximum number of retry attempts.
  final int maxRetries;

  /// Initial delay before first retry.
  final Duration initialDelay;

  /// Maximum delay between retries.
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

/// Configuration for the GoogleAI client.
class GoogleAIConfig {
  /// Base URL for the API.
  final String baseUrl;

  /// API mode (Google AI or Vertex AI).
  final ApiMode apiMode;

  /// API version for this backend.
  final ApiVersion apiVersion;

  /// API version for Interactions requests. Defaults to [apiVersion] when null.
  ///
  /// Set this to [ApiVersion.v1] to use stable Interactions while retaining
  /// the configured version for other resources.
  final ApiVersion? interactionsApiVersion;

  /// GCP project ID (required for Vertex AI).
  final String? projectId;

  /// GCP location (required for Vertex AI, e.g., 'us-central1', 'us', 'eu',
  /// 'global').
  final String? location;

  /// Authentication provider for dynamic credential retrieval.
  ///
  /// This provider is called on each request attempt (including retries),
  /// allowing OAuth implementations to refresh expired tokens automatically.
  ///
  /// Example with API key:
  /// ```dart
  /// GoogleAIConfig(
  ///   authProvider: ApiKeyProvider('YOUR_API_KEY'),
  /// )
  /// ```
  ///
  /// Example with OAuth:
  /// ```dart
  /// GoogleAIConfig(
  ///   authProvider: MyOAuthProvider(),
  /// )
  /// ```
  final AuthProvider? authProvider;

  /// Default headers to include in all requests.
  final Map<String, String> defaultHeaders;

  /// Default query parameters to include in all requests.
  final Map<String, String> defaultQueryParams;

  /// Timeout for each HTTP attempt, including buffered response bodies.
  ///
  /// Streams have a startup deadline and a fresh idle timeout after successful
  /// headers and each non-empty body chunk. Pausing suspends the idle timer.
  /// Automatic continuation also enforces one overall deadline across hops.
  /// Native cancellation requires an HTTP client supporting `http.Abortable`.
  final Duration timeout;

  /// Retry policy.
  final RetryPolicy retryPolicy;

  /// Log level.
  final Level logLevel;

  /// Fields to redact in logs (case-insensitive).
  final List<String> redactionList;

  /// Creates a [GoogleAIConfig].
  const GoogleAIConfig({
    this.baseUrl = 'https://generativelanguage.googleapis.com',
    this.apiMode = ApiMode.googleAI,
    this.apiVersion = ApiVersion.v1beta,
    this.interactionsApiVersion,
    this.projectId,
    this.location,
    this.authProvider,
    this.defaultHeaders = const {},
    this.defaultQueryParams = const {},
    this.timeout = const Duration(minutes: 2),
    this.retryPolicy = RetryPolicy.defaultPolicy,
    this.logLevel = Level.INFO,
    this.redactionList = const [
      'authorization',
      'api-key',
      'api_key',
      'x-goog-api-key',
      'token',
      ...Redactor.continuationTokenFields,
      'password',
      'secret',
      'bearer',
      'key', // API key query param
      'access_token', // Ephemeral token query param
    ],
  });

  /// Creates a config for Google AI (Gemini Developer API).
  ///
  /// Example:
  /// ```dart
  /// final config = GoogleAIConfig.googleAI(
  ///   apiVersion: ApiVersion.v1, // Stable version
  ///   authProvider: ApiKeyProvider('YOUR_API_KEY'),
  /// );
  /// ```
  const GoogleAIConfig.googleAI({
    ApiVersion apiVersion = ApiVersion.v1beta,
    ApiVersion? interactionsApiVersion,
    required AuthProvider authProvider,
    Map<String, String> defaultHeaders = const {},
    Map<String, String> defaultQueryParams = const {},
    Duration timeout = const Duration(minutes: 2),
    RetryPolicy retryPolicy = RetryPolicy.defaultPolicy,
    Level logLevel = Level.INFO,
    List<String> redactionList = const [
      'authorization',
      'api-key',
      'api_key',
      'x-goog-api-key',
      'token',
      ...Redactor.continuationTokenFields,
      'password',
      'secret',
      'bearer',
      'key', // API key query param
      'access_token', // Ephemeral token query param
    ],
  }) : this(
         baseUrl: 'https://generativelanguage.googleapis.com',
         apiMode: ApiMode.googleAI,
         apiVersion: apiVersion,
         interactionsApiVersion: interactionsApiVersion,
         authProvider: authProvider,
         defaultHeaders: defaultHeaders,
         defaultQueryParams: defaultQueryParams,
         timeout: timeout,
         retryPolicy: retryPolicy,
         logLevel: logLevel,
         redactionList: redactionList,
       );

  /// Creates a config for Vertex AI.
  ///
  /// Requires [projectId] and [location] for GCP integration.
  /// Use an OAuth bearer token for project authentication. Cloud
  /// Interactions also supports a Cloud API key in the `x-goog-api-key`
  /// header. See https://docs.cloud.google.com/gemini-enterprise-agent-platform/models/capabilities/interactions/developer-guide.
  /// Choose [ApiVersion.v1beta1] for Vertex AI preview features that require it.
  ///
  /// The [location] determines the API endpoint:
  /// - `'global'` → `https://aiplatform.googleapis.com`
  /// - Multi-region locations (`'us'`, `'eu'`) →
  ///   `https://aiplatform.{location}.rep.googleapis.com`
  /// - Regional locations (e.g. `'us-central1'`, `'europe-west3'`) →
  ///   `https://{location}-aiplatform.googleapis.com`
  ///
  /// The location is also kept in the request path
  /// (`projects/{project}/locations/{location}/...`). Model and feature
  /// availability depends on the selected location.
  ///
  /// Example:
  /// ```dart
  /// final config = GoogleAIConfig.vertexAI(
  ///   projectId: 'your-project-id',
  ///   location: 'us-central1',
  ///   apiVersion: ApiVersion.v1, // Stable version
  ///   authProvider: MyOAuthProvider(),
  /// );
  /// ```
  GoogleAIConfig.vertexAI({
    required String projectId,
    String location = 'us-central1',
    ApiVersion apiVersion = ApiVersion.v1,
    ApiVersion? interactionsApiVersion,
    required AuthProvider authProvider,
    Map<String, String> defaultHeaders = const {},
    Map<String, String> defaultQueryParams = const {},
    Duration timeout = const Duration(minutes: 2),
    RetryPolicy retryPolicy = RetryPolicy.defaultPolicy,
    Level logLevel = Level.INFO,
    List<String> redactionList = const [
      'authorization',
      'api-key',
      'api_key',
      'x-goog-api-key',
      'token',
      ...Redactor.continuationTokenFields,
      'password',
      'secret',
      'bearer',
      'key', // API key query param
      'access_token', // Ephemeral token query param
    ],
  }) : this(
         baseUrl: vertexAIBaseUrl(location),
         apiMode: ApiMode.vertexAI,
         apiVersion: apiVersion,
         interactionsApiVersion: interactionsApiVersion,
         projectId: projectId,
         location: location,
         authProvider: authProvider,
         defaultHeaders: defaultHeaders,
         defaultQueryParams: defaultQueryParams,
         timeout: timeout,
         retryPolicy: retryPolicy,
         logLevel: logLevel,
         redactionList: redactionList,
       );

  /// Creates a [GoogleAIConfig] using runtime environment variables.
  ///
  /// Reads the environment variable specified by [envVarName] for the API key
  /// (required). Defaults to `GOOGLE_GENAI_API_KEY`.
  ///
  /// Throws [StateError] if the environment variable is not set.
  /// Throws [UnsupportedError] on web platforms.
  factory GoogleAIConfig.fromEnvironment({
    String envVarName = 'GOOGLE_GENAI_API_KEY',
    ApiVersion apiVersion = ApiVersion.v1beta,
    ApiVersion? interactionsApiVersion,
    Duration timeout = const Duration(minutes: 2),
    RetryPolicy retryPolicy = RetryPolicy.defaultPolicy,
  }) {
    final apiKey = getEnvironmentVariable(envVarName);
    if (apiKey == null || apiKey.isEmpty) {
      throw StateError(
        'Environment variable $envVarName is not set. '
        'Set it to your Google AI API key.',
      );
    }
    return GoogleAIConfig(
      authProvider: ApiKeyProvider(apiKey),
      apiVersion: apiVersion,
      interactionsApiVersion: interactionsApiVersion,
      timeout: timeout,
      retryPolicy: retryPolicy,
    );
  }

  /// Returns the Vertex AI hostname for the given [location].
  ///
  /// - `'global'` → `aiplatform.googleapis.com`
  /// - Multi-region locations (`'us'`, `'eu'`) →
  ///   `aiplatform.{location}.rep.googleapis.com`
  /// - Other locations (e.g. `'us-central1'`, `'europe-west3'`) →
  ///   `{location}-aiplatform.googleapis.com`
  ///
  /// Matches the Google Gen AI SDK's endpoint selection. Only `'us'` and
  /// `'eu'` receive the multi-region hostname; other values retain the
  /// location-prefixed hostname without validating location availability.
  static String vertexAIHost(String location) {
    if (location == 'global') {
      return 'aiplatform.googleapis.com';
    }
    if (location == 'us' || location == 'eu') {
      return 'aiplatform.$location.rep.googleapis.com';
    }
    return '$location-aiplatform.googleapis.com';
  }

  /// Returns the Vertex AI base URL for the given [location].
  ///
  /// Uses HTTPS with the hostname returned by [vertexAIHost].
  static String vertexAIBaseUrl(String location) {
    return 'https://${vertexAIHost(location)}';
  }

  /// Creates a copy with overridden values.
  ///
  /// If [location] is changed without an explicit [baseUrl], and the config
  /// uses [ApiMode.vertexAI], the base URL is automatically recalculated
  /// from the new location.
  ///
  /// Pass null to [interactionsApiVersion] to restore inheritance from
  /// [apiVersion].
  GoogleAIConfig copyWith({
    String? baseUrl,
    ApiMode? apiMode,
    ApiVersion? apiVersion,
    Object? interactionsApiVersion = unsetCopyWithValue,
    String? projectId,
    String? location,
    AuthProvider? authProvider,
    Map<String, String>? defaultHeaders,
    Map<String, String>? defaultQueryParams,
    Duration? timeout,
    RetryPolicy? retryPolicy,
    Level? logLevel,
    List<String>? redactionList,
  }) {
    final effectiveMode = apiMode ?? this.apiMode;
    final effectiveLocation = location ?? this.location;
    var effectiveBaseUrl = baseUrl ?? this.baseUrl;
    if (baseUrl == null &&
        location != null &&
        effectiveMode == ApiMode.vertexAI) {
      effectiveBaseUrl = vertexAIBaseUrl(location);
    }
    return GoogleAIConfig(
      baseUrl: effectiveBaseUrl,
      apiMode: effectiveMode,
      apiVersion: apiVersion ?? this.apiVersion,
      interactionsApiVersion: interactionsApiVersion == unsetCopyWithValue
          ? this.interactionsApiVersion
          : interactionsApiVersion as ApiVersion?,
      projectId: projectId ?? this.projectId,
      location: effectiveLocation,
      authProvider: authProvider ?? this.authProvider,
      defaultHeaders: defaultHeaders ?? this.defaultHeaders,
      defaultQueryParams: defaultQueryParams ?? this.defaultQueryParams,
      timeout: timeout ?? this.timeout,
      retryPolicy: retryPolicy ?? this.retryPolicy,
      logLevel: logLevel ?? this.logLevel,
      redactionList: redactionList ?? this.redactionList,
    );
  }
}
