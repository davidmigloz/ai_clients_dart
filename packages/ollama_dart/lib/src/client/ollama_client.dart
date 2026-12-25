import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/auth_provider.dart';
import '../interceptors/auth_interceptor.dart';
import '../interceptors/error_interceptor.dart';
import '../interceptors/interceptor.dart';
import '../interceptors/logging_interceptor.dart';
import '../models/account/user_response.dart';
import '../resources/audio_resource.dart';
import '../resources/balance_resource.dart';
import '../resources/blobs_resource.dart';
import '../resources/chat_resource.dart';
import '../resources/completions_resource.dart';
import '../resources/embeddings_resource.dart';
import '../resources/models_resource.dart';
import '../resources/system_one_resource.dart';
import '../resources/usage_resource.dart';
import '../resources/version_resource.dart';
import '../resources/web_resource.dart';
import 'config.dart';
import 'interceptor_chain.dart';
import 'request_builder.dart';
import 'retry_wrapper.dart';

/// Main client for the Ollama API.
///
/// Provides access to all Ollama API resources through a resource-based
/// organization that mirrors the official REST API structure.
///
/// ## Resource Organization
///
/// API methods are grouped into logical resources:
/// - [completions] - Text generation (generate endpoint)
/// - [chat] - Chat message generation (chat endpoint)
/// - [audio] - Speech generation, transcription, and translation
/// - [balance] / [usage] - Read-only cloud account reporting
/// - [embeddings] - Text and multimodal embeddings (embed endpoint)
/// - [models] - Model management (list, show, create, copy, delete, pull, push)
/// - [version] - Server version information
/// - [systemOne] - Local and cloud decision models (choice, probability, score)
/// - [blobs] - Local binary model-file storage
/// - [web] - Hosted web search/fetch, using an authenticated cloud client
///
/// ## Example Usage
///
/// ```dart
/// final client = OllamaClient();
///
/// // Chat completion
/// final response = await client.chat.create(
///   request: ChatRequest(
///     model: 'gpt-oss',
///     messages: [
///       ChatMessage.user('Hello!'),
///     ],
///   ),
/// );
/// print(response.message?.content);
///
/// // Streaming chat
/// await for (final chunk in client.chat.createStream(
///   request: ChatRequest(
///     model: 'gpt-oss',
///     messages: [
///       ChatMessage.user('Tell me a story'),
///     ],
///   ),
/// )) {
///   print(chunk.message?.content);
/// }
///
/// // List models
/// final models = await client.models.list();
/// for (final model in models.models ?? const <ModelSummary>[]) {
///   print(model.name);
/// }
///
/// // Generate embeddings
/// final embeddings = await client.embeddings.create(
///   request: EmbedRequest(
///     model: 'nomic-embed-text',
///     input: EmbedInput.string('Hello, world!'),
///   ),
/// );
///
/// client.close();
/// ```
class OllamaClient {
  /// Configuration.
  final OllamaConfig config;

  /// HTTP client.
  final http.Client _httpClient;

  /// Whether we created the HTTP client internally.
  final bool _ownsHttpClient;

  /// Whether the client has been closed.
  bool _closed = false;

  /// Request builder.
  late final RequestBuilder _requestBuilder;

  /// Interceptor chain.
  late final InterceptorChain _interceptorChain;

  /// Read-only cloud credit balance (or the local server's signed-in account).
  late final BalanceResource balance;

  /// Read-only cloud usage (or the local server's signed-in account).
  late final UsageResource usage;

  /// Resource for speech generation, transcription, and translation.
  late final AudioResource audio;

  /// Resource for text completions (generate endpoint).
  late final CompletionsResource completions;

  /// Resource for chat completions (chat endpoint).
  late final ChatResource chat;

  /// Resource for embeddings (embed endpoint).
  late final EmbeddingsResource embeddings;

  /// Resource for model management (list, show, create, copy, delete, pull, push).
  late final ModelsResource models;

  /// Resource for server version information.
  late final VersionResource version;

  /// Resource for System One decisions on local and cloud models.
  late final SystemOneResource systemOne;

  /// Resource for local model-file blob storage.
  late final BlobsResource blobs;

  /// Hosted web APIs; configure `https://ollama.com` and bearer authentication.
  late final WebResource web;

  /// Creates an [OllamaClient].
  ///
  /// By default connects to `http://localhost:11434`. Pass a custom [config]
  /// to change the base URL, authentication, or other settings.
  ///
  /// Optionally accepts a custom [httpClient] for testing or advanced use cases.
  OllamaClient({OllamaConfig? config, http.Client? httpClient})
    : config = config ?? const OllamaConfig(),
      _httpClient = httpClient ?? http.Client(),
      _ownsHttpClient = httpClient == null {
    _requestBuilder = RequestBuilder(config: this.config);

    // Build interceptor list based on configuration
    final interceptors = <Interceptor>[
      // Auth interceptor only if auth provider is configured
      if (this.config.authProvider != null)
        AuthInterceptor(
          authProvider: this.config.authProvider!,
          timeout: this.config.timeout,
        ),
      // Logging interceptor
      LoggingInterceptor(
        logLevel: this.config.logLevel,
        redactionList: this.config.redactionList,
        sendRequestIdHeader: this.config.sendRequestIdHeader,
      ),
      // Error interceptor
      ErrorInterceptor(redactionList: this.config.redactionList),
    ];

    // Interceptor order is Auth → Logging → Error
    // Retry wraps the transport layer, not in the interceptor chain
    _interceptorChain = InterceptorChain(
      httpClient: _httpClient,
      interceptors: interceptors,
      retryWrapper: RetryWrapper(config: this.config),
      ensureNotClosed: _ensureNotClosed,
    );

    balance = BalanceResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    usage = UsageResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    // Initialize all API resources
    audio = AudioResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );
    completions = CompletionsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    chat = ChatResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    embeddings = EmbeddingsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    models = ModelsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    systemOne = SystemOneResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    blobs = BlobsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    web = WebResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    version = VersionResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );
  }

  /// Creates an [OllamaClient] with a custom base URL.
  ///
  /// This is a convenience factory for common use cases.
  factory OllamaClient.withBaseUrl(String baseUrl) {
    return OllamaClient(config: OllamaConfig(baseUrl: baseUrl));
  }

  /// Creates an [OllamaClient] with the given API key.
  ///
  /// This is a convenience constructor for remote Ollama servers
  /// that require authentication (e.g., behind a reverse proxy).
  /// For Ollama Cloud inference and web APIs, set [baseUrl] to
  /// `https://ollama.com`. The default remains the local server.
  ///
  /// Optionally accepts a [baseUrl] to override the default
  /// `http://localhost:11434`.
  factory OllamaClient.withApiKey(
    String apiKey, {
    String? baseUrl,
    Map<String, String>? defaultHeaders,
    http.Client? httpClient,
  }) {
    return OllamaClient(
      config: OllamaConfig(
        authProvider: BearerTokenProvider(apiKey),
        baseUrl: baseUrl ?? 'http://localhost:11434',
        defaultHeaders: defaultHeaders ?? const {},
      ),
      httpClient: httpClient,
    );
  }

  /// Creates an [OllamaClient] from environment variables.
  ///
  /// Optionally reads `OLLAMA_HOST` for a custom base URL.
  /// Defaults to `http://localhost:11434` if not set.
  ///
  /// Throws [UnsupportedError] on web platforms.
  factory OllamaClient.fromEnvironment({http.Client? httpClient}) {
    return OllamaClient(
      config: OllamaConfig.fromEnvironment(),
      httpClient: httpClient,
    );
  }

  /// Reads the server's signed-in account using an empty POST to /api/me.
  ///
  /// The local daemon selects its own cloud account. A bearer token sent to
  /// that daemon does not select another user. Older servers may return 404.
  Future<UserResponse> whoami({Future<void>? abortTrigger}) async {
    final request = http.Request('POST', _requestBuilder.buildUrl('/api/me'))
      ..headers.addAll(_requestBuilder.buildHeaders());
    final response = await _interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
    );
    return UserResponse.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Checks that the server is responsive using `HEAD /`.
  ///
  /// HTTP and transport errors propagate through the normal client pipeline.
  Future<void> heartbeat({Future<void>? abortTrigger}) async {
    final request = http.Request('HEAD', _requestBuilder.buildUrl('/'))
      ..headers.addAll(_requestBuilder.buildHeaders());
    await _interceptorChain.execute(request, abortTrigger: abortTrigger);
  }

  /// Throws a [StateError] if the client has been closed.
  void _ensureNotClosed() {
    if (_closed) {
      throw StateError('Client has been closed');
    }
  }

  /// Closes the client and releases resources.
  ///
  /// After calling this method, any subsequent requests will throw
  /// [StateError]. This method is idempotent and can be called multiple
  /// times safely.
  ///
  /// If a custom [http.Client] was provided to the constructor,
  /// it will not be closed by this method.
  void close() {
    if (_closed) return;
    _closed = true;
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
