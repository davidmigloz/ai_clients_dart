import 'package:meta/meta.dart';

import '../chat/chat_completion_request.dart' show StreamOptions;
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import '../moderations/completion_moderation.dart';
import 'config/config.dart';
import 'items/item.dart';
import 'multi_agent/multi_agent_config.dart';
import 'response_conversation.dart';
import 'response_input.dart';
import 'tools/tools.dart';

/// Request to create a response.
///
/// The Responses API is OpenAI's next-generation interface that unifies
/// chat completions, reasoning, and tool use into a single API.
///
/// ## Example
///
/// ```dart
/// // Simple text request
/// final request = CreateResponseRequest(
///   model: 'gpt-4o',
///   input: ResponseInput.text('Hello, how are you?'),
/// );
///
/// // Multi-turn conversation with items
/// final request = CreateResponseRequest(
///   model: 'gpt-4o',
///   input: ResponseInput.items([
///     MessageItem.userText('What is 2+2?'),
///     MessageItem.assistantText('4'),
///     MessageItem.userText('What is 3+3?'),
///   ]),
/// );
/// ```
@immutable
class CreateResponseRequest {
  /// The model to use for generating the response.
  final String model;

  /// The input to the model.
  ///
  /// Can be a [ResponseInputText] for simple text or [ResponseInputItems]
  /// for multi-turn conversations with [Item] objects.
  final ResponseInput input;

  /// System instructions for the model.
  ///
  /// This is equivalent to a system message at the start of the conversation.
  final String? instructions;

  /// The tools available to the model.
  final List<ResponseTool>? tools;

  /// How the model should select tools.
  final ResponseToolChoice? toolChoice;

  /// The ID of a previous response to continue from.
  ///
  /// Use this for multi-turn conversations where you want to continue
  /// from a previous response without re-sending the entire conversation
  /// history.
  final String? previousResponseId;

  /// An existing conversation. Mutually exclusive with [previousResponseId].
  final ConversationParam? conversation;

  /// Maximum number of output tokens.
  ///
  /// The value must be at least 16. Values below this minimum will result
  /// in a [BadRequestException].
  final int? maxOutputTokens;

  /// Sampling temperature (0-2).
  final double? temperature;

  /// Nucleus sampling parameter.
  final double? topP;

  /// Presence penalty (-2 to 2).
  final double? presencePenalty;

  /// Frequency penalty (-2 to 2).
  final double? frequencyPenalty;

  /// Whether to stream the response.
  final bool? stream;

  /// Options for streaming responses.
  final StreamOptions? streamOptions;

  /// Configuration for reasoning models.
  final ReasoningConfig? reasoning;

  /// Configuration for text output.
  final TextConfig? text;

  /// Truncation strategy for long inputs.
  final Truncation? truncation;

  /// Context management configuration for long-running conversations.
  final List<ContextManagement>? contextManagement;

  /// Whether to allow parallel tool calls.
  final bool? parallelToolCalls;

  /// The service tier for request processing.
  final ServiceTier? serviceTier;

  /// Request-level image context options.
  final ImageOptions? image;

  /// Custom metadata for the request.
  ///
  /// Values can be of any type and will be automatically converted to strings
  /// when serialized to JSON, as the API requires string values. Null values
  /// are omitted. After a JSON round-trip (`toJson()` then `fromJson()`), all
  /// metadata values will be strings.
  final Map<String, dynamic>? metadata;

  /// Additional data to include in the response.
  final List<Include>? include;

  /// Whether to store the response for later retrieval.
  final bool? store;

  /// Whether to run the request in the background.
  ///
  /// Background requests return immediately with a response ID that can be
  /// used to poll for completion.
  final bool? background;

  /// HTTP-only background scheduling options.
  final BackgroundOptions? backgroundOptions;

  /// Maximum number of tool calls to allow.
  final int? maxToolCalls;

  /// Safety identifier for content moderation.
  final String? safetyIdentifier;

  /// Configuration for running moderation on the input and generated output.
  ///
  /// When set, the response includes `moderation` results
  /// ([Response.moderation]) for both the input and the generated output.
  final ModerationConfig? moderation;

  /// Prompt cache key for caching.
  final String? promptCacheKey;

  /// Options for prompt caching.
  ///
  /// Supported for `gpt-5.6` and later models. Lets you disable the implicit
  /// cache breakpoint, control its minimum TTL, compare a previous response,
  /// or prewarm the cache. See [ResponsePromptCacheOptionsParam] for details.
  final ResponsePromptCacheOptionsParam? promptCacheOptions;

  /// Legacy maximum prompt cache retention policy.
  ///
  /// The API deprecates this control. Prefer [promptCacheOptions] for modern
  /// cache configuration. Retention and the options' minimum TTL are independent.
  final PromptCacheRetention? promptCacheRetention;

  /// Number of top log probabilities to return.
  final int? topLogprobs;

  /// Configuration for server-hosted multi-agent execution.
  ///
  /// This belongs to the beta multi-agent protocol and requires passing
  /// `beta: true` (which sends `OpenAI-Beta: responses_multi_agent=v1`) when
  /// calling the resource method.
  final MultiAgentConfig? multiAgent;

  /// Optional access-program selection for this request.
  ///
  /// Omission or an empty selection lets the server choose according to model
  /// eligibility and organization or project authorization. Explicit selection
  /// does not grant access. Absent values are omitted from JSON; a supplied
  /// JSON value must be an object, not `null`.
  final AccessProgramsParam? accessPrograms;

  /// Optional customer-hosted storage routing.
  final ResponsesStorageRouting? storageRouting;

  /// Creates a [CreateResponseRequest].
  const CreateResponseRequest({
    required this.model,
    required this.input,
    this.instructions,
    this.tools,
    this.toolChoice,
    this.previousResponseId,
    this.conversation,
    this.maxOutputTokens,
    this.temperature,
    this.topP,
    this.presencePenalty,
    this.frequencyPenalty,
    this.stream,
    this.streamOptions,
    this.reasoning,
    this.text,
    this.truncation,
    this.contextManagement,
    this.parallelToolCalls,
    this.serviceTier,
    this.image,
    this.metadata,
    this.include,
    this.store,
    this.background,
    this.backgroundOptions,
    this.maxToolCalls,
    this.safetyIdentifier,
    this.moderation,
    this.promptCacheKey,
    this.promptCacheOptions,
    this.promptCacheRetention,
    this.topLogprobs,
    this.multiAgent,
    this.accessPrograms,
    this.storageRouting,
  });

  /// Creates a simple text request.
  factory CreateResponseRequest.text({
    required String model,
    required String text,
    String? instructions,
  }) {
    return CreateResponseRequest(
      model: model,
      input: ResponseInput.text(text),
      instructions: instructions,
    );
  }

  /// Creates a [CreateResponseRequest] from JSON.
  factory CreateResponseRequest.fromJson(Map<String, dynamic> json) {
    if (json['conversation'] != null && json['previous_response_id'] != null) {
      throw const FormatException(
        'Choose conversation or previous_response_id',
      );
    }
    AccessProgramsParam? accessPrograms;
    if (json.containsKey('access_programs')) {
      try {
        accessPrograms = AccessProgramsParam.fromJson(
          requireJsonObject(
            json['access_programs'],
            'CreateResponseRequest.access_programs',
          ),
        );
      } on FormatException catch (error) {
        throw FormatException(
          'CreateResponseRequest.access_programs: ${error.message}',
        );
      }
    }
    ResponsePromptCacheOptionsParam? options;
    if (json.containsKey('prompt_cache_options')) {
      try {
        options = ResponsePromptCacheOptionsParam.fromJson(
          requireJsonObject(
            json['prompt_cache_options'],
            'CreateResponseRequest.prompt_cache_options',
          ),
        );
      } on FormatException catch (error) {
        throw FormatException(
          'CreateResponseRequest.prompt_cache_options: ${error.message}',
        );
      }
    }
    final retention = json['prompt_cache_retention'];
    if (retention != null && retention is! String) {
      throw const FormatException(
        'CreateResponseRequest.prompt_cache_retention: expected a string or null',
      );
    }
    return CreateResponseRequest(
      model: json['model'] as String,
      input: ResponseInput.fromJson(json['input']),
      instructions: json['instructions'] as String?,
      tools: (json['tools'] as List?)
          ?.map((e) => ResponseTool.fromJson(e as Map<String, dynamic>))
          .toList(),
      toolChoice: json['tool_choice'] != null
          ? ResponseToolChoice.fromJson(json['tool_choice'])
          : null,
      previousResponseId: json['previous_response_id'] as String?,
      conversation: json['conversation'] == null
          ? null
          : ConversationParam.fromJson(json['conversation']),
      maxOutputTokens: json['max_output_tokens'] as int?,
      temperature: (json['temperature'] as num?)?.toDouble(),
      topP: (json['top_p'] as num?)?.toDouble(),
      presencePenalty: (json['presence_penalty'] as num?)?.toDouble(),
      frequencyPenalty: (json['frequency_penalty'] as num?)?.toDouble(),
      stream: json['stream'] as bool?,
      streamOptions: json['stream_options'] != null
          ? StreamOptions.fromJson(
              json['stream_options'] as Map<String, dynamic>,
            )
          : null,
      reasoning: json['reasoning'] != null
          ? ReasoningConfig.fromJson(json['reasoning'] as Map<String, dynamic>)
          : null,
      text: json['text'] != null
          ? TextConfig.fromJson(json['text'] as Map<String, dynamic>)
          : null,
      truncation: json['truncation'] != null
          ? Truncation.fromJson(json['truncation'] as String)
          : null,
      contextManagement: (json['context_management'] as List?)
          ?.map((e) => ContextManagement.fromJson(e as Map<String, dynamic>))
          .toList(),
      parallelToolCalls: json['parallel_tool_calls'] as bool?,
      serviceTier: json['service_tier'] != null
          ? ServiceTier.fromJson(json['service_tier'] as String)
          : null,
      image: json['image'] == null
          ? null
          : ImageOptions.fromJson(
              requireJsonObject(json['image'], 'CreateResponseRequest.image'),
            ),
      metadata: (json['metadata'] as Map?)?.cast<String, dynamic>(),
      include: (json['include'] as List?)
          ?.map((e) => Include.fromJson(e as String))
          .toList(),
      store: json['store'] as bool?,
      background: json['background'] as bool?,
      backgroundOptions: json.containsKey('background_options')
          ? BackgroundOptions.fromJson(
              requireJsonObject(
                json['background_options'],
                'CreateResponseRequest.background_options',
              ),
            )
          : null,
      maxToolCalls: json['max_tool_calls'] as int?,
      safetyIdentifier: json['safety_identifier'] as String?,
      moderation: json['moderation'] != null
          ? ModerationConfig.fromJson(
              json['moderation'] as Map<String, dynamic>,
            )
          : null,
      promptCacheKey: json['prompt_cache_key'] as String?,
      promptCacheOptions: options,
      promptCacheRetention: retention != null
          ? PromptCacheRetention.fromJson(retention as String)
          : null,
      topLogprobs: json['top_logprobs'] as int?,
      multiAgent: json['multi_agent'] != null
          ? MultiAgentConfig.fromJson(
              json['multi_agent'] as Map<String, dynamic>,
            )
          : null,
      accessPrograms: accessPrograms,
      storageRouting: json['storage_routing'] == null
          ? null
          : ResponsesStorageRouting.fromJson(
              requireJsonObject(
                json['storage_routing'],
                'CreateResponseRequest.storage_routing',
              ),
            ),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if (conversation != null && previousResponseId != null) {
      throw ArgumentError('Choose conversation or previousResponseId');
    }
    return {
      'model': model,
      'input': input.toJson(),
      if (instructions != null) 'instructions': instructions,
      if (tools != null) 'tools': tools!.map((e) => e.toRequestJson()).toList(),
      if (toolChoice != null) 'tool_choice': toolChoice!.toJson(),
      if (previousResponseId != null)
        'previous_response_id': previousResponseId,
      'conversation': ?conversation?.toJson(),
      if (maxOutputTokens != null) 'max_output_tokens': maxOutputTokens,
      if (temperature != null) 'temperature': temperature,
      if (topP != null) 'top_p': topP,
      if (presencePenalty != null) 'presence_penalty': presencePenalty,
      if (frequencyPenalty != null) 'frequency_penalty': frequencyPenalty,
      if (stream != null) 'stream': stream,
      if (streamOptions != null) 'stream_options': streamOptions!.toJson(),
      if (reasoning != null) 'reasoning': reasoning!.toJson(),
      if (text != null) 'text': text!.toJson(),
      if (truncation != null) 'truncation': truncation!.toJson(),
      if (contextManagement != null)
        'context_management': contextManagement!
            .map((e) => e.toJson())
            .toList(),
      if (parallelToolCalls != null) 'parallel_tool_calls': parallelToolCalls,
      if (serviceTier != null) 'service_tier': serviceTier!.toJson(),
      if (image != null) 'image': image!.toJson(),
      if (metadata case final metadata?
          when metadata.values.any((v) => v != null))
        'metadata': {
          for (final MapEntry(:key, :value) in metadata.entries)
            if (value != null) key: value.toString(),
        },
      if (include != null) 'include': include!.map((e) => e.toJson()).toList(),
      if (store != null) 'store': store,
      if (background != null) 'background': background,
      if (backgroundOptions != null)
        'background_options': backgroundOptions!.toJson(),
      if (maxToolCalls != null) 'max_tool_calls': maxToolCalls,
      if (safetyIdentifier != null) 'safety_identifier': safetyIdentifier,
      if (moderation != null) 'moderation': moderation!.toJson(),
      if (promptCacheKey != null) 'prompt_cache_key': promptCacheKey,
      if (promptCacheOptions != null)
        'prompt_cache_options': promptCacheOptions!.toJson(),
      if (promptCacheRetention != null)
        'prompt_cache_retention': promptCacheRetention!.toJson(),
      if (topLogprobs != null) 'top_logprobs': topLogprobs,
      if (multiAgent != null) 'multi_agent': multiAgent!.toJson(),
      if (accessPrograms != null) 'access_programs': accessPrograms!.toJson(),
      if (storageRouting != null) 'storage_routing': storageRouting!.toJson(),
    };
  }

  /// Creates a copy with replaced values.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them.
  /// Omitted fields retain their current values.
  CreateResponseRequest copyWith({
    String? model,
    ResponseInput? input,
    Object? instructions = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
    Object? toolChoice = unsetCopyWithValue,
    Object? previousResponseId = unsetCopyWithValue,
    Object? conversation = unsetCopyWithValue,
    Object? maxOutputTokens = unsetCopyWithValue,
    Object? temperature = unsetCopyWithValue,
    Object? topP = unsetCopyWithValue,
    Object? presencePenalty = unsetCopyWithValue,
    Object? frequencyPenalty = unsetCopyWithValue,
    Object? stream = unsetCopyWithValue,
    Object? streamOptions = unsetCopyWithValue,
    Object? reasoning = unsetCopyWithValue,
    Object? text = unsetCopyWithValue,
    Object? truncation = unsetCopyWithValue,
    Object? contextManagement = unsetCopyWithValue,
    Object? parallelToolCalls = unsetCopyWithValue,
    Object? serviceTier = unsetCopyWithValue,
    Object? image = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
    Object? include = unsetCopyWithValue,
    Object? store = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? backgroundOptions = unsetCopyWithValue,
    Object? maxToolCalls = unsetCopyWithValue,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? moderation = unsetCopyWithValue,
    Object? promptCacheKey = unsetCopyWithValue,
    Object? promptCacheOptions = unsetCopyWithValue,
    Object? promptCacheRetention = unsetCopyWithValue,
    Object? topLogprobs = unsetCopyWithValue,
    Object? multiAgent = unsetCopyWithValue,
    Object? accessPrograms = unsetCopyWithValue,
    Object? storageRouting = unsetCopyWithValue,
  }) {
    return CreateResponseRequest(
      model: model ?? this.model,
      input: input ?? this.input,
      instructions: instructions == unsetCopyWithValue
          ? this.instructions
          : instructions as String?,
      tools: tools == unsetCopyWithValue
          ? this.tools
          : tools as List<ResponseTool>?,
      toolChoice: toolChoice == unsetCopyWithValue
          ? this.toolChoice
          : toolChoice as ResponseToolChoice?,
      previousResponseId: previousResponseId == unsetCopyWithValue
          ? this.previousResponseId
          : previousResponseId as String?,
      conversation: identical(conversation, unsetCopyWithValue)
          ? this.conversation
          : conversation as ConversationParam?,
      maxOutputTokens: maxOutputTokens == unsetCopyWithValue
          ? this.maxOutputTokens
          : maxOutputTokens as int?,
      temperature: temperature == unsetCopyWithValue
          ? this.temperature
          : temperature as double?,
      topP: topP == unsetCopyWithValue ? this.topP : topP as double?,
      presencePenalty: presencePenalty == unsetCopyWithValue
          ? this.presencePenalty
          : presencePenalty as double?,
      frequencyPenalty: frequencyPenalty == unsetCopyWithValue
          ? this.frequencyPenalty
          : frequencyPenalty as double?,
      stream: stream == unsetCopyWithValue ? this.stream : stream as bool?,
      streamOptions: streamOptions == unsetCopyWithValue
          ? this.streamOptions
          : streamOptions as StreamOptions?,
      reasoning: reasoning == unsetCopyWithValue
          ? this.reasoning
          : reasoning as ReasoningConfig?,
      text: text == unsetCopyWithValue ? this.text : text as TextConfig?,
      truncation: truncation == unsetCopyWithValue
          ? this.truncation
          : truncation as Truncation?,
      contextManagement: contextManagement == unsetCopyWithValue
          ? this.contextManagement
          : contextManagement as List<ContextManagement>?,
      parallelToolCalls: parallelToolCalls == unsetCopyWithValue
          ? this.parallelToolCalls
          : parallelToolCalls as bool?,
      serviceTier: serviceTier == unsetCopyWithValue
          ? this.serviceTier
          : serviceTier as ServiceTier?,
      image: image == unsetCopyWithValue ? this.image : image as ImageOptions?,
      metadata: metadata == unsetCopyWithValue
          ? this.metadata
          : metadata as Map<String, dynamic>?,
      include: include == unsetCopyWithValue
          ? this.include
          : include as List<Include>?,
      store: store == unsetCopyWithValue ? this.store : store as bool?,
      background: background == unsetCopyWithValue
          ? this.background
          : background as bool?,
      backgroundOptions: identical(backgroundOptions, unsetCopyWithValue)
          ? this.backgroundOptions
          : backgroundOptions as BackgroundOptions?,
      maxToolCalls: maxToolCalls == unsetCopyWithValue
          ? this.maxToolCalls
          : maxToolCalls as int?,
      safetyIdentifier: safetyIdentifier == unsetCopyWithValue
          ? this.safetyIdentifier
          : safetyIdentifier as String?,
      moderation: moderation == unsetCopyWithValue
          ? this.moderation
          : moderation as ModerationConfig?,
      promptCacheKey: promptCacheKey == unsetCopyWithValue
          ? this.promptCacheKey
          : promptCacheKey as String?,
      promptCacheOptions: promptCacheOptions == unsetCopyWithValue
          ? this.promptCacheOptions
          : promptCacheOptions as ResponsePromptCacheOptionsParam?,
      promptCacheRetention: promptCacheRetention == unsetCopyWithValue
          ? this.promptCacheRetention
          : promptCacheRetention as PromptCacheRetention?,
      topLogprobs: topLogprobs == unsetCopyWithValue
          ? this.topLogprobs
          : topLogprobs as int?,
      multiAgent: multiAgent == unsetCopyWithValue
          ? this.multiAgent
          : multiAgent as MultiAgentConfig?,
      storageRouting: identical(storageRouting, unsetCopyWithValue)
          ? this.storageRouting
          : storageRouting as ResponsesStorageRouting?,
      accessPrograms: identical(accessPrograms, unsetCopyWithValue)
          ? this.accessPrograms
          : accessPrograms as AccessProgramsParam?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CreateResponseRequest) return false;

    return runtimeType == other.runtimeType &&
        model == other.model &&
        input == other.input &&
        instructions == other.instructions &&
        listsEqual(tools, other.tools) &&
        toolChoice == other.toolChoice &&
        previousResponseId == other.previousResponseId &&
        conversation == other.conversation &&
        maxOutputTokens == other.maxOutputTokens &&
        temperature == other.temperature &&
        topP == other.topP &&
        presencePenalty == other.presencePenalty &&
        frequencyPenalty == other.frequencyPenalty &&
        stream == other.stream &&
        streamOptions == other.streamOptions &&
        reasoning == other.reasoning &&
        text == other.text &&
        truncation == other.truncation &&
        listsEqual(contextManagement, other.contextManagement) &&
        parallelToolCalls == other.parallelToolCalls &&
        serviceTier == other.serviceTier &&
        image == other.image &&
        mapsDeepEqual(metadata, other.metadata) &&
        listsEqual(include, other.include) &&
        store == other.store &&
        background == other.background &&
        backgroundOptions == other.backgroundOptions &&
        maxToolCalls == other.maxToolCalls &&
        safetyIdentifier == other.safetyIdentifier &&
        moderation == other.moderation &&
        promptCacheKey == other.promptCacheKey &&
        promptCacheOptions == other.promptCacheOptions &&
        promptCacheRetention == other.promptCacheRetention &&
        topLogprobs == other.topLogprobs &&
        multiAgent == other.multiAgent &&
        accessPrograms == other.accessPrograms &&
        storageRouting == other.storageRouting;
  }

  @override
  int get hashCode => Object.hashAll([
    model,
    input,
    instructions,
    if (tools != null) Object.hashAll(tools!) else null,
    toolChoice,
    previousResponseId,
    conversation,
    maxOutputTokens,
    temperature,
    topP,
    presencePenalty,
    frequencyPenalty,
    stream,
    streamOptions,
    reasoning,
    text,
    truncation,
    if (contextManagement != null) Object.hashAll(contextManagement!) else null,
    parallelToolCalls,
    serviceTier,
    image,
    mapDeepHashCode(metadata),
    if (include != null) Object.hashAll(include!) else null,
    store,
    background,
    backgroundOptions,
    maxToolCalls,
    safetyIdentifier,
    moderation,
    promptCacheKey,
    promptCacheOptions,
    promptCacheRetention,
    topLogprobs,
    multiAgent,
    accessPrograms,
    storageRouting,
  ]);

  @override
  String toString() =>
      'CreateResponseRequest(model: $model, input: present, '
      'instructions: ${_textSummary(instructions)}, '
      'tools: ${_collectionSummary(tools)}, '
      'toolChoice: ${_presenceSummary(toolChoice)}, '
      'previousResponseId: ${_identifierSummary(previousResponseId)}, '
      'maxOutputTokens: $maxOutputTokens, '
      'temperature: $temperature, topP: $topP, presencePenalty: $presencePenalty, '
      'frequencyPenalty: $frequencyPenalty, stream: $stream, '
      'streamOptions: ${_presenceSummary(streamOptions)}, '
      'reasoning: ${_reasoningSummary(reasoning)}, text: ${_presenceSummary(text)}, '
      'truncation: $truncation, '
      'contextManagement: ${_collectionSummary(contextManagement)}, '
      'parallelToolCalls: $parallelToolCalls, serviceTier: $serviceTier, '
      'metadata: ${metadata == null ? 'null' : '${metadata!.length} entries'}, '
      'include: ${_collectionSummary(include)}, store: $store, background: $background, '
      'backgroundOptions: $backgroundOptions, '
      'maxToolCalls: $maxToolCalls, '
      'safetyIdentifier: ${_identifierSummary(safetyIdentifier)}, '
      'moderation: ${_presenceSummary(moderation)}, '
      'promptCacheKey: ${_identifierSummary(promptCacheKey)}, '
      'promptCacheOptions: ${_cacheOptionsSummary(promptCacheOptions)}, '
      'promptCacheRetention: $promptCacheRetention, '
      'topLogprobs: $topLogprobs, multiAgent: ${_presenceSummary(multiAgent)}, '
      'accessPrograms: $accessPrograms)';
}

String _textSummary(String? value) =>
    value == null ? 'null' : '${value.length} chars';

String _collectionSummary(Iterable<Object?>? value) =>
    value == null ? 'null' : '${value.length} items';

String _presenceSummary(Object? value) => value == null ? 'null' : 'present';

String _identifierSummary(String? value) =>
    value == null ? 'null' : '[REDACTED]';

String _reasoningSummary(ReasoningConfig? value) => value == null
    ? 'null'
    : 'ReasoningConfig(effort: ${value.effort}, summary: ${value.summary}, '
          'context: ${value.context}, mode: ${switch (value.mode?.value) {
            null => 'null',
            'standard' => 'standard',
            'pro' => 'pro',
            _ => '[custom]',
          }})';

String _cacheOptionsSummary(ResponsePromptCacheOptionsParam? value) =>
    value == null
    ? 'null'
    : 'ResponsePromptCacheOptionsParam(mode: ${value.mode}, ttl: ${value.ttl}, '
          'comparisonResponseId: ${_identifierSummary(value.comparisonResponseId)}, '
          'prewarm: ${value.prewarm})';
