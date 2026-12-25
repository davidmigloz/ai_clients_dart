import 'dart:convert';

import 'package:http/http.dart' as http;

import '../client/config.dart';
import '../errors/exceptions.dart';
import '../models/common/service_tier.dart';
import '../models/interactions/agent_config.dart';
import '../models/interactions/environments/environments.dart';
import '../models/interactions/events/events.dart';
import '../models/interactions/generation_config.dart';
import '../models/interactions/interaction.dart';
import '../models/interactions/interaction_input.dart';
import '../models/interactions/interaction_status.dart';
import '../models/interactions/list_interactions_response.dart';
import '../models/interactions/response_formats/response_formats.dart';
import '../models/interactions/response_modality.dart';
import '../models/interactions/safety_setting.dart';
import '../models/interactions/steps/steps.dart';
import '../models/interactions/tools/tools.dart';
import '../models/interactions/usage.dart';
import '../models/interactions/webhook_config.dart';
import 'base_resource.dart';
import 'continuation_abort.dart';
import 'genie_resource.dart';
import 'streaming_resource.dart';

part 'interactions_continuation.dart';

/// Resource for the Interactions API.
///
/// The Interactions API supports server-side conversation state, tool calls,
/// background execution, and streaming responses. Select stable Gemini
/// Developer API Interactions with [GoogleAIConfig.interactionsApiVersion].
class InteractionsResource extends ResourceBase with StreamingResource {
  /// Creates an [InteractionsResource].
  InteractionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Creates and connects Genie 4 interactions on Developer API `v1beta`.
  late final GenieResource genie = GenieResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  /// Opens Live 1 and Duplex sessions on the Developer beta transport.
  late final LiveInteractionsResource live = LiveInteractionsResource(genie);

  // Keep the existing revision header on beta requests for gateways that
  // use it to select the steps schema. Stable requests use that schema by
  // default.
  static const _betaApiRevision = '2026-05-20';

  ApiVersion get _apiVersion =>
      config.interactionsApiVersion ?? config.apiVersion;

  Uri _buildUrl(String path, {Map<String, String>? queryParams}) =>
      requestBuilder.buildUrl(
        '/{version}/interactions$path',
        apiVersion: _apiVersion,
        vertexProjectScoped: true,
        queryParams: queryParams,
      );

  Map<String, String> _buildHeaders({bool json = false, bool sse = false}) =>
      requestBuilder.buildHeaders(
        additionalHeaders: {
          if (json) 'Content-Type': 'application/json',
          if (sse) 'Accept': 'text/event-stream',
          if (_apiVersion == ApiVersion.v1beta)
            'Api-Revision': _betaApiRevision,
        },
      );

  /// Creates a new interaction with a Gemini model.
  ///
  /// Use [previousInteractionId] to continue a stored conversation. Set [store]
  /// to false for a stateless request. [background] enables asynchronous
  /// execution on supported models and requires server-side storage.
  ///
  /// To continue a foreground long decode, set [continuationToken] to the
  /// latest token. For a stored interaction, set [previousInteractionId] to
  /// the ID that issued that token and omit [input]. For a stateless
  /// interaction, keep `store: false` and resend the original [input].
  /// Keep the [model], [generationConfig], [tools], and [systemInstruction]
  /// consistent across hops.
  ///
  /// Set [automaticContinuation] to follow foreground decoding tokens and
  /// combine the resulting steps and usage. Each hop is an additional request.
  /// [abortTrigger] stops the active request and any remaining hops.
  ///
  /// The stable Gemini Developer API uses [responseFormat] for output options.
  /// [responseModalities] and [responseMimeType] are legacy beta parameters.
  Future<Interaction> create({
    required String model,
    InteractionInput? input,
    String? systemInstruction,
    List<InteractionTool>? tools,
    InteractionGenerationConfig? generationConfig,
    InteractionCacheControl? cacheControl,
    List<InteractionResponseModality>? responseModalities,
    String? responseMimeType,
    InteractionResponseFormatConfig? responseFormat,
    String? previousInteractionId,
    String? continuationToken,
    bool? background,
    EnvironmentConfigOrId? environment,
    WebhookConfig? webhookConfig,
    bool? store,
    ServiceTier? serviceTier,
    List<InteractionSafetySetting>? safetySettings,
    Map<String, String>? labels,
    bool automaticContinuation = false,
    Future<void>? abortTrigger,
  }) => _sendCreate(
    () => _buildCreateBody(
      model: model,
      input: input,
      systemInstruction: systemInstruction,
      tools: tools,
      generationConfig: generationConfig,
      cacheControl: cacheControl,
      responseModalities: responseModalities,
      responseMimeType: responseMimeType,
      responseFormat: responseFormat,
      previousInteractionId: previousInteractionId,
      continuationToken: continuationToken,
      background: background,
      environment: environment,
      webhookConfig: webhookConfig,
      store: store,
      serviceTier: serviceTier,
      safetySettings: safetySettings,
      labels: labels,
    ),
    automaticContinuation: automaticContinuation && background != true,
    abortTrigger: abortTrigger,
  );

  /// Creates an interaction with an agent.
  ///
  /// [agent] names a supported managed agent, for example
  /// `deep-research-preview-04-2026`. Agent, environment, and webhook
  /// availability depend on the backend and configured API version.
  /// [responseModalities] and [responseMimeType] are legacy beta parameters.
  Future<Interaction> createWithAgent({
    required String agent,
    InteractionInput? input,
    AgentConfig? agentConfig,
    InteractionResponseFormatConfig? responseFormat,
    List<InteractionResponseModality>? responseModalities,
    String? responseMimeType,
    String? previousInteractionId,
    String? continuationToken,
    bool? background,
    EnvironmentConfigOrId? environment,
    WebhookConfig? webhookConfig,
    String? systemInstruction,
    List<InteractionTool>? tools,
    bool? store,
    ServiceTier? serviceTier,
    List<InteractionSafetySetting>? safetySettings,
    Map<String, String>? labels,
  }) => _sendCreate(
    () => _buildCreateBody(
      agent: agent,
      input: input,
      agentConfig: agentConfig,
      responseFormat: responseFormat,
      responseModalities: responseModalities,
      responseMimeType: responseMimeType,
      previousInteractionId: previousInteractionId,
      continuationToken: continuationToken,
      background: background,
      environment: environment,
      webhookConfig: webhookConfig,
      systemInstruction: systemInstruction,
      tools: tools,
      store: store,
      serviceTier: serviceTier,
      safetySettings: safetySettings,
      labels: labels,
    ),
  );

  /// Gets an interaction by ID.
  ///
  /// Pass [includeInput] to control whether to request the original input
  /// explicitly. Omit it to use the server's behavior for the selected API
  /// version.
  Future<Interaction> get(String id, {bool? includeInput}) =>
      _sendInteractionRequest(() {
        final url = _buildUrl(
          '/$id',
          queryParams: {
            if (includeInput != null) 'include_input': '$includeInput',
          },
        );
        return http.Request('GET', url)..headers.addAll(_buildHeaders());
      });

  /// Lists stored interactions in a Vertex AI project and location.
  ///
  /// The server defaults to 10 interactions per page and accepts up to 500.
  /// Use [ListInteractionsResponse.nextPageToken] for the next request.
  Future<ListInteractionsResponse> list({
    int? pageSize,
    String? pageToken,
  }) async {
    if (config.apiMode != ApiMode.vertexAI ||
        config.projectId == null ||
        config.location == null) {
      throw UnsupportedError(
        'Listing interactions requires a Vertex AI project and location.',
      );
    }
    final url = _buildUrl(
      '',
      queryParams: {
        if (pageSize != null) 'page_size': '$pageSize',
        'page_token': ?pageToken,
      },
    );
    final request = http.Request('GET', url)..headers.addAll(_buildHeaders());
    final response = await interceptorChain.execute(request);
    return ListInteractionsResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Cancels an in-progress background interaction.
  ///
  /// Returns the canceled [Interaction].
  Future<Interaction> cancel(String id) => _sendInteractionRequest(
    () =>
        http.Request('POST', _buildUrl('/$id/cancel'))
          ..headers.addAll(_buildHeaders(json: true)),
  );

  /// Deletes an interaction by ID.
  Future<void> delete(String id) async {
    final request = http.Request('DELETE', _buildUrl('/$id'))
      ..headers.addAll(_buildHeaders());
    await interceptorChain.execute(request);
  }

  /// Creates a streaming interaction with a Gemini model.
  ///
  /// Use [abortTrigger] to cancel the local request and response stream. For a
  /// background interaction, use [cancel] to stop server-side execution.
  /// Use [continuationToken] to start the next decoding hop, following the
  /// stored and stateless request rules on [create]. With
  /// [automaticContinuation], each foreground hop produces its own created
  /// and completed events. The earliest of [abortTrigger] or the configured
  /// timeout can stop the entire call.
  /// The stable Gemini Developer API uses [responseFormat] for output options.
  /// [responseModalities] and [responseMimeType] are legacy beta parameters.
  Stream<InteractionEvent> createStream({
    required String model,
    InteractionInput? input,
    String? systemInstruction,
    List<InteractionTool>? tools,
    InteractionGenerationConfig? generationConfig,
    InteractionCacheControl? cacheControl,
    List<InteractionResponseModality>? responseModalities,
    String? responseMimeType,
    InteractionResponseFormatConfig? responseFormat,
    String? previousInteractionId,
    String? continuationToken,
    EnvironmentConfigOrId? environment,
    bool? background,
    WebhookConfig? webhookConfig,
    bool? store,
    ServiceTier? serviceTier,
    List<InteractionSafetySetting>? safetySettings,
    Map<String, String>? labels,
    bool automaticContinuation = false,
    Future<void>? abortTrigger,
  }) => _sendCreateStream(
    () => _buildCreateBody(
      model: model,
      input: input,
      systemInstruction: systemInstruction,
      tools: tools,
      generationConfig: generationConfig,
      cacheControl: cacheControl,
      responseModalities: responseModalities,
      responseMimeType: responseMimeType,
      responseFormat: responseFormat,
      previousInteractionId: previousInteractionId,
      continuationToken: continuationToken,
      environment: environment,
      background: background,
      webhookConfig: webhookConfig,
      store: store,
      serviceTier: serviceTier,
      safetySettings: safetySettings,
      labels: labels,
    ),
    automaticContinuation: automaticContinuation && background != true,
    abortTrigger: abortTrigger,
  );

  /// Creates a streaming interaction with an agent.
  ///
  /// [input] supplies the prompt or content for the agent.
  ///
  /// Deep Research requires [background] to be true. Background execution
  /// can continue after the stream disconnects. Use [resumeStream] with the
  /// interaction ID to attach again. [abortTrigger] cancels the local stream
  /// and [cancel] stops the background interaction on the server.
  /// [responseModalities] and [responseMimeType] are legacy beta parameters.
  Stream<InteractionEvent> createWithAgentStream({
    required String agent,
    required InteractionInput input,
    AgentConfig? agentConfig,
    InteractionResponseFormatConfig? responseFormat,
    List<InteractionResponseModality>? responseModalities,
    String? responseMimeType,
    String? previousInteractionId,
    String? continuationToken,
    bool? background,
    EnvironmentConfigOrId? environment,
    WebhookConfig? webhookConfig,
    String? systemInstruction,
    List<InteractionTool>? tools,
    bool? store,
    ServiceTier? serviceTier,
    List<InteractionSafetySetting>? safetySettings,
    Map<String, String>? labels,
    Future<void>? abortTrigger,
  }) => _sendCreateStream(
    () => _buildCreateBody(
      agent: agent,
      input: input,
      agentConfig: agentConfig,
      responseFormat: responseFormat,
      responseModalities: responseModalities,
      responseMimeType: responseMimeType,
      previousInteractionId: previousInteractionId,
      continuationToken: continuationToken,
      background: background,
      environment: environment,
      webhookConfig: webhookConfig,
      systemInstruction: systemInstruction,
      tools: tools,
      store: store,
      serviceTier: serviceTier,
      safetySettings: safetySettings,
      labels: labels,
    ),
    abortTrigger: abortTrigger,
  );

  /// Resumes a streaming interaction from a specific event.
  ///
  /// [lastEventId] identifies the last event already received. The server
  /// starts with the next event. Use [createStream] with a continuation token
  /// to start the next decoding hop. [abortTrigger] cancels the local stream.
  Stream<InteractionEvent> resumeStream(
    String id, {
    String? lastEventId,
    bool? includeInput,
    Future<void>? abortTrigger,
  }) => streamRequest(
    createRequest: () {
      final url = _buildUrl(
        '/$id',
        queryParams: {
          'stream': 'true',
          if (_apiVersion == ApiVersion.v1beta) 'alt': 'sse',
          'last_event_id': ?lastEventId,
          if (includeInput != null) 'include_input': '$includeInput',
        },
      );
      return http.Request('GET', url)..headers.addAll(_buildHeaders(sse: true));
    },
    abortTrigger: abortTrigger,
    fromJson: _decodeInteractionEvent,
  );

  Map<String, dynamic> _buildCreateBody({
    String? model,
    String? agent,
    InteractionInput? input,
    String? systemInstruction,
    List<InteractionTool>? tools,
    InteractionGenerationConfig? generationConfig,
    InteractionCacheControl? cacheControl,
    AgentConfig? agentConfig,
    List<InteractionResponseModality>? responseModalities,
    String? responseMimeType,
    InteractionResponseFormatConfig? responseFormat,
    String? previousInteractionId,
    String? continuationToken,
    bool? background,
    EnvironmentConfigOrId? environment,
    WebhookConfig? webhookConfig,
    bool? store,
    ServiceTier? serviceTier,
    List<InteractionSafetySetting>? safetySettings,
    Map<String, String>? labels,
  }) => {
    'model': ?model,
    'cache_control': ?cacheControl?.toJson(),
    'agent': ?agent,
    if (input != null) 'input': input.toJson(),
    'system_instruction': ?systemInstruction,
    if (tools != null) 'tools': tools.map((t) => t.toJson()).toList(),
    if (generationConfig != null)
      'generation_config': generationConfig.toJson(),
    if (agentConfig != null) 'agent_config': agentConfig.toJson(),
    if (responseModalities != null)
      'response_modalities': responseModalities
          .map(interactionResponseModalityToString)
          .toList(),
    'response_mime_type': ?responseMimeType,
    if (responseFormat != null) 'response_format': responseFormat.toJson(),
    'previous_interaction_id': ?previousInteractionId,
    'continuation_token': ?continuationToken,
    'background': ?background,
    if (environment != null) 'environment': environment.toJson(),
    if (webhookConfig != null) 'webhook_config': webhookConfig.toJson(),
    'store': ?store,
    if (serviceTier != null && serviceTier != ServiceTier.unspecified)
      'service_tier': serviceTierToString(serviceTier),
    if (safetySettings != null)
      'safety_settings': safetySettings
          .map((setting) => setting.toJson())
          .toList(),
    'labels': ?labels,
  };

  // Validate writes only. A replay may contain a completed function loop
  // before the update or a new one in a later turn.
  void _validateSystemInput(Map<String, dynamic> body, List<dynamic> input) {
    String? type(int index) => index < 0 || index >= input.length
        ? null
        : (input[index] as Map?)?['type'] as String?;
    for (var i = 0; i < input.length; i++) {
      if (type(i) != 'system_input') continue;
      final beta = config.apiMode == ApiMode.googleAI
          ? ApiVersion.v1beta
          : ApiVersion.v1beta1;
      if (_apiVersion != beta ||
          body['model'] == null ||
          body['agent'] != null) {
        throw UnsupportedError(
          'system_input requires a model on Developer v1beta or Cloud v1beta1.',
        );
      }
      if (type(i + 1) != 'user_input' ||
          (i > 0 && type(i - 1) != 'model_output')) {
        throw ArgumentError(
          'Place system_input immediately before a user turn and after any prior model output.',
        );
      }
      final step = input[i] as Map;
      final content = step['content'] as List? ?? const [];
      final tools = [
        ...?step['added_tools'] as List?,
        ...?step['removed_tools'] as List?,
      ];
      if (content.isEmpty && tools.isEmpty ||
          content.any(
            (part) =>
                part is! Map ||
                part['type'] != 'text' ||
                part['text'] is! String ||
                (part['text'] as String).trim().isEmpty,
          ) ||
          tools.any(
            (tool) =>
                tool is! Map ||
                tool['type'] != 'function' ||
                tool['name'] is! String ||
                (tool['name'] as String).trim().isEmpty,
          )) {
        throw ArgumentError(
          'Supply only nonempty text or named function changes in system_input.',
        );
      }
      for (var j = i + 2; j < input.length && type(j) != 'model_output'; j++) {
        if (type(j) == 'function_result' &&
            type(j - 1) != 'function_call' &&
            type(j - 1) != 'function_result') {
          throw ArgumentError(
            'Finish the tool loop before updating system input.',
          );
        }
      }
    }
  }

  http.Request _buildCreateRequest(
    Map<String, dynamic> body, {
    bool stream = false,
  }) {
    if (body['input'] case final List<dynamic> input) {
      _validateSystemInput(body, input);
    }
    if (body['generation_config'] case {
      'stream_function_call_arguments': true,
    }) {
      if (!stream ||
          config.apiMode != ApiMode.googleAI ||
          _apiVersion != ApiVersion.v1beta ||
          body['model'] == null) {
        throw UnsupportedError(
          'Argument streaming requires a Developer v1beta model stream.',
        );
      }
    }
    final format = body['response_format'];
    for (final item in format is List ? format : [format]) {
      if (item is Map &&
          item['type'] == 'image' &&
          item['background'] == 'transparent' &&
          item['mime_type'] == 'image/jpeg') {
        throw ArgumentError('Transparent output requires PNG or no MIME type.');
      }
    }
    if (body['service_tier'] == serviceTierToString(ServiceTier.deferred) &&
        (config.apiMode != ApiMode.vertexAI ||
            config.location != 'global' ||
            _apiVersion != ApiVersion.v1 ||
            stream ||
            body['model'] == null ||
            body['background'] != true ||
            body['store'] != true)) {
      throw ArgumentError(
        'The Deferred tier requires a nonstreaming Vertex AI Interactions '
        'v1 model request in global with '
        'background: true, and store: true.',
      );
    }
    final url = _buildUrl(
      '',
      queryParams: stream && _apiVersion == ApiVersion.v1beta
          ? const {'alt': 'sse'}
          : null,
    );
    return http.Request('POST', url)
      ..headers.addAll(_buildHeaders(json: true, sse: stream))
      ..body = jsonEncode(stream ? {...body, 'stream': true} : body);
  }

  Future<Interaction> _sendInteractionRequest(
    http.Request Function() buildRequest, {
    Future<void>? abortTrigger,
    void Function()? checkActive,
  }) async {
    final response = await interceptorChain.execute(
      buildRequest(),
      abortTrigger: abortTrigger,
      checkActive: checkActive,
    );
    return _decodeInteractionResponse(() {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return Interaction.fromJson(body);
    });
  }

  Future<Interaction> _sendCreate(
    Map<String, dynamic> Function() buildBody, {
    bool automaticContinuation = false,
    Future<void>? abortTrigger,
  }) {
    if (automaticContinuation) {
      return _continueInteraction(
        buildBody,
        (body, abort) => _sendInteractionRequest(
          () => _buildCreateRequest(body),
          abortTrigger: abort.future,
          checkActive: abort.check,
        ),
        timeout: config.timeout,
        abortTrigger: abortTrigger,
      );
    }
    return _sendInteractionRequest(
      () => _buildCreateRequest(buildBody()),
      abortTrigger: abortTrigger,
    );
  }

  Stream<InteractionEvent> _sendCreateStream(
    Map<String, dynamic> Function() buildBody, {
    bool automaticContinuation = false,
    Future<void>? abortTrigger,
  }) {
    if (automaticContinuation) {
      return _continueInteractionStream(
        buildBody,
        (body, abort) => _sendCreateStreamHop(() => body, abortTrigger: abort),
        timeout: config.timeout,
        abortTrigger: abortTrigger,
      );
    }
    return _sendCreateStreamHop(buildBody, abortTrigger: abortTrigger);
  }

  Stream<InteractionEvent> _sendCreateStreamHop(
    Map<String, dynamic> Function() buildBody, {
    Future<void>? abortTrigger,
  }) => streamRequest(
    createRequest: () => _buildCreateRequest(buildBody(), stream: true),
    abortTrigger: abortTrigger,
    fromJson: _decodeInteractionEvent,
  );
}
