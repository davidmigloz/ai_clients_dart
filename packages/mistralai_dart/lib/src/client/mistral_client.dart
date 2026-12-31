import 'package:http/http.dart' as http;

import '../auth/auth_provider.dart';
import '../interceptors/auth_interceptor.dart';
import '../interceptors/error_interceptor.dart';
import '../interceptors/interceptor.dart';
import '../interceptors/logging_interceptor.dart';
import '../resources/agents/agents_resource.dart';
import '../resources/api_keys_resource.dart';
import '../resources/audio/audio_resource.dart';
import '../resources/batch/batch_resource.dart';
import '../resources/billing/billing_resource.dart';
import '../resources/chat_resource.dart';
import '../resources/classifications_resource.dart';
import '../resources/connectors/connectors_resource.dart';
import '../resources/conversations/conversations_resource.dart';
import '../resources/embeddings_resource.dart';
import '../resources/files/files_resource.dart';
import '../resources/fim_resource.dart';
import '../resources/fine_tuning/fine_tuning_resource.dart';
import '../resources/libraries/libraries_resource.dart';
import '../resources/managed_search_indexes_resource.dart';
import '../resources/models_resource.dart';
import '../resources/moderations_resource.dart';
import '../resources/observability/observability_resource.dart';
import '../resources/ocr_resource.dart';
import '../resources/prompts/prompts_resource.dart';
import '../resources/rag/rag_resource.dart';
import '../resources/realtime/realtime_resource.dart';
import '../resources/responses_resource.dart';
import '../resources/service_accounts/service_accounts_resource.dart';
import '../resources/skills/skills_resource.dart';
import '../resources/studio_sessions_resource.dart';
import '../resources/triggers/triggers_resource.dart';
import '../resources/users/users_resource.dart';
import '../resources/watermarking_resource.dart';
import '../resources/web_filters_resource.dart';
import '../resources/webhooks/webhooks_resource.dart';
import '../resources/workflows/workflows_resource.dart';
import '../resources/workspace_secrets_resource.dart';
import 'config.dart';
import 'interceptor_chain.dart';
import 'request_builder.dart';
import 'retry_wrapper.dart';

/// Main client for the Mistral AI API.
///
/// Provides access to all Mistral AI API resources through a resource-based
/// organization that mirrors the official REST API structure.
///
/// ## Resource Organization
///
/// API methods are grouped into logical resources:
/// - [chat] - Chat completions with streaming support
/// - [responses] - Stateless Responses, streaming, and token counting
/// - [classifications] - Text classification
/// - [embeddings] - Text embeddings
/// - [files] - File upload and management
/// - [fim] - Fill-in-the-Middle code completions
/// - [fineTuning] - Fine-tuning job management
/// - [batch] - Batch job processing
/// - [ocr] - OCR text extraction
/// - [audio] - Audio transcription, speech synthesis, voices, and WebSockets
/// - [realtime] - Realtime client session tokens
/// - [agents] - AI agents (Beta)
/// - [conversations] - Conversations (Beta)
/// - [connectors] - MCP connectors (Beta)
/// - [libraries] - Document libraries for RAG (Beta)
/// - [observability] - Observability: campaigns, datasets, judges (Beta)
/// - [prompts] - Registered prompt templates (Beta)
/// - [skills] - Registered reusable model instructions (Beta)
/// - [users] - Current authenticated user identity (Beta)
/// - [rag] - RAG ingestion pipelines and legacy index registration (Beta)
/// - [managedSearchIndexes] - Managed Search indexes (Public Preview)
/// - [workflows] - Workflow execution, scheduling, and management
/// - [models] - Model listing and management
/// - [moderations] - Content moderation
///
/// ## Example Usage
///
/// ```dart
/// final client = MistralClient(
///   config: MistralConfig(
///     authProvider: ApiKeyProvider('your-api-key'),
///   ),
/// );
///
/// // Chat completion
/// final response = await client.chat.create(
///   request: ChatCompletionRequest(
///     model: 'mistral-small-latest',
///     messages: [
///       ChatMessage.user('Hello!'),
///     ],
///   ),
/// );
/// print(response.text);
///
/// // Streaming chat
/// await for (final chunk in client.chat.createStream(
///   request: ChatCompletionRequest(
///     model: 'mistral-small-latest',
///     messages: [
///       ChatMessage.user('Tell me a story'),
///     ],
///   ),
/// )) {
///   final content = chunk.text;
///   if (content != null) {
///     stdout.write(content);
///   }
/// }
///
/// // List models
/// final models = await client.models.list();
/// for (final model in models.data) {
///   print('${model.id}: ${model.name}');
/// }
///
/// // Generate embeddings
/// final embeddings = await client.embeddings.create(
///   request: EmbeddingRequest.single(
///     model: 'mistral-embed',
///     input: 'Hello, world!',
///   ),
/// );
///
/// client.close();
/// ```
class MistralClient {
  /// Configuration.
  final MistralConfig config;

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

  /// Resource for chat completions.
  late final ChatResource chat;

  /// Resource for stateless Responses and input token counts.
  late final ResponsesResource responses;

  /// Detection of watermarks and Content Credentials.
  late final WatermarkingResource watermarking;

  /// Resource for embeddings.
  late final EmbeddingsResource embeddings;

  /// Resource for model management.
  late final ModelsResource models;

  /// Resource for Fill-in-the-Middle code completions.
  late final FimResource fim;

  /// Resource for file management.
  late final FilesResource files;

  /// Resource for content moderation.
  late final ModerationsResource moderations;

  /// Resource for text classification.
  late final ClassificationsResource classifications;

  /// Resource for fine-tuning operations.
  late final FineTuningResource fineTuning;

  /// Resource for batch processing.
  late final BatchResource batch;

  /// Resource for OCR text extraction.
  late final OcrResource ocr;

  /// Resource for audio processing.
  late final AudioResource audio;

  /// Server-side credential minting for realtime client sessions.
  late final RealtimeResource realtime;

  /// Resource for AI agents (Beta).
  late final AgentsResource agents;

  /// Resource for conversations (Beta).
  late final ConversationsResource conversations;

  /// Dashboard budget and subscription (beta).
  late final BillingResource billing;

  /// Workspace service accounts and roles (beta).
  late final ServiceAccountsResource serviceAccounts;

  /// Trigger rules and events (beta).
  late final TriggersResource triggers;

  /// Inbound webhook sources for platform triggers (beta).
  late final WebhooksResource webhooks;

  /// Organization web search domain filters.
  late final WebFiltersResource webFilters;

  /// Deployed Studio agent sessions and turn history.
  late final StudioSessionsResource studioSessions;

  /// Workspace secrets for managed deployments.
  late final WorkspaceSecretsResource workspaceSecrets;

  /// Operations on the current workspace API key.
  late final ApiKeysResource apiKeys;

  /// Resource for MCP connectors (Beta).
  late final ConnectorsResource connectors;

  /// Resource for document libraries (Beta).
  late final LibrariesResource libraries;

  /// Resource for observability operations (Beta).
  late final ObservabilityResource observability;

  /// Resource for registered prompt templates (Beta).
  late final PromptsResource prompts;

  /// Resource for registered reusable model instructions (Beta).
  late final SkillsResource skills;

  /// Resource for the current authenticated user identity (Beta).
  late final UsersResource users;

  /// Resource for RAG ingestion pipelines and search indexes (Beta).
  late final RagResource rag;

  /// Managed Search indexes and content operations (Public Preview).
  late final ManagedSearchIndexesResource managedSearchIndexes;

  /// Resource for workflow operations (Beta).
  late final WorkflowsResource workflows;

  /// Creates a [MistralClient].
  ///
  /// By default connects to `https://api.mistral.ai`. Pass a custom [config]
  /// to change the base URL, authentication, or other settings.
  ///
  /// You must provide an API key via [config.authProvider]:
  /// ```dart
  /// final client = MistralClient(
  ///   config: MistralConfig(
  ///     authProvider: ApiKeyProvider('your-api-key'),
  ///   ),
  /// );
  /// ```
  ///
  /// Optionally accepts a custom [httpClient] for testing or advanced use cases.
  MistralClient({MistralConfig? config, http.Client? httpClient})
    : config = config ?? const MistralConfig(),
      _httpClient = httpClient ?? http.Client(),
      _ownsHttpClient = httpClient == null {
    _requestBuilder = RequestBuilder(config: this.config);

    // Build interceptor list based on configuration
    final interceptors = <Interceptor>[
      // Auth interceptor only if auth provider is configured
      if (this.config.authProvider != null)
        AuthInterceptor(authProvider: this.config.authProvider!),
      // Logging interceptor
      LoggingInterceptor(
        logLevel: this.config.logLevel,
        redactionList: this.config.redactionList,
        sendRequestIdHeader: this.config.sendRequestIdHeader,
      ),
      // Error interceptor
      const ErrorInterceptor(),
    ];

    // Interceptor order is Auth → Logging → Error
    // Retry wraps the transport layer, not in the interceptor chain
    _interceptorChain = InterceptorChain(
      timeout: this.config.timeout,
      httpClient: _httpClient,
      interceptors: interceptors,
      retryWrapper: RetryWrapper(config: this.config),
      ensureNotClosed: _ensureNotClosed,
    );

    // Initialize all API resources
    chat = ChatResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    responses = ResponsesResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    watermarking = WatermarkingResource(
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

    fim = FimResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    files = FilesResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    moderations = ModerationsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    classifications = ClassificationsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    fineTuning = FineTuningResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    batch = BatchResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    ocr = OcrResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    audio = AudioResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    realtime = RealtimeResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    agents = AgentsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    conversations = ConversationsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    connectors = ConnectorsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    libraries = LibrariesResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    observability = ObservabilityResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    prompts = PromptsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    skills = SkillsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    webFilters = WebFiltersResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    studioSessions = StudioSessionsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    workspaceSecrets = WorkspaceSecretsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    apiKeys = ApiKeysResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    billing = BillingResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    serviceAccounts = ServiceAccountsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    triggers = TriggersResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    webhooks = WebhooksResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    users = UsersResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    managedSearchIndexes = ManagedSearchIndexesResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );
    rag = RagResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );

    workflows = WorkflowsResource(
      config: this.config,
      httpClient: _httpClient,
      interceptorChain: _interceptorChain,
      requestBuilder: _requestBuilder,
      ensureNotClosed: _ensureNotClosed,
    );
  }

  /// Creates a [MistralClient] with an API key.
  ///
  /// This is a convenience factory for the common use case.
  ///
  /// ```dart
  /// final client = MistralClient.withApiKey('your-api-key');
  /// ```
  factory MistralClient.withApiKey(
    String apiKey, {
    String? baseUrl,
    Map<String, String>? defaultHeaders,
    http.Client? httpClient,
  }) {
    return MistralClient(
      config: MistralConfig(
        authProvider: ApiKeyProvider(apiKey),
        baseUrl: baseUrl ?? 'https://api.mistral.ai',
        defaultHeaders: defaultHeaders ?? const {},
      ),
      httpClient: httpClient,
    );
  }

  /// Creates a [MistralClient] with a custom base URL.
  ///
  /// This is useful for proxies or self-hosted endpoints.
  ///
  /// **Deprecated:** Use [MistralClient.withApiKey] with the [baseUrl]
  /// parameter instead.
  ///
  /// ```dart
  /// final client = MistralClient.withApiKey(
  ///   'your-api-key',
  ///   baseUrl: 'https://my-proxy.com',
  /// );
  /// ```
  @Deprecated('Use MistralClient.withApiKey with the baseUrl parameter instead')
  factory MistralClient.withBaseUrl({
    required String apiKey,
    required String baseUrl,
  }) {
    return MistralClient(
      config: MistralConfig(
        baseUrl: baseUrl,
        authProvider: ApiKeyProvider(apiKey),
      ),
    );
  }

  /// Creates a [MistralClient] from environment variables.
  ///
  /// Reads `MISTRAL_API_KEY` for the API key (required).
  /// Optionally reads `MISTRAL_BASE_URL` for custom API endpoints.
  ///
  /// Throws [StateError] if `MISTRAL_API_KEY` is not set.
  /// Throws [UnsupportedError] on web platforms.
  factory MistralClient.fromEnvironment({http.Client? httpClient}) {
    return MistralClient(
      config: MistralConfig.fromEnvironment(),
      httpClient: httpClient,
    );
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

  /// Throws [StateError] if the client has been closed.
  void _ensureNotClosed() {
    if (_closed) {
      throw StateError('Client has been closed');
    }
  }
}
