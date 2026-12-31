import 'dart:convert';

import 'package:meta/meta.dart';

import '../chat/chat_audio.dart';
import '../chat/chat_completion.dart';
import '../chat/chat_completion_moderation.dart';
import '../chat/chat_message.dart';
import '../chat/chat_response_metadata.dart';
import '../chat/reasoning_detail.dart';
import '../chat/tool_call.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/finish_reason.dart';
import '../common/json_helpers.dart';
import '../common/logprobs.dart';
import '../common/usage.dart';

/// A streaming event from the chat completions API.
///
/// Streaming events are received as the model generates tokens.
/// Each event contains partial content that can be displayed
/// progressively to the user.
///
/// ## Example
///
/// ```dart
/// final stream = client.chat.completions.createStream(request);
///
/// await for (final event in stream) {
///   final content = event.textDelta;
///   if (content != null) {
///     stdout.write(content);
///   }
/// }
/// ```
@immutable
class ChatStreamEvent {
  /// Creates a [ChatStreamEvent].
  const ChatStreamEvent({
    this.id,
    this.object,
    this.created,
    this.model,
    this.choices,
    this.usage,
    this.systemFingerprint,
    this.serviceTier,
    this.moderation,
    this.provider,
    this.obfuscation,
  }) : additionalProperties = const {};

  const ChatStreamEvent._({
    required this.additionalProperties,
    this.id,
    this.object,
    this.created,
    this.model,
    this.choices,
    this.usage,
    this.systemFingerprint,
    this.serviceTier,
    this.moderation,
    this.provider,
    this.obfuscation,
  });

  /// Creates a [ChatStreamEvent] from JSON.
  factory ChatStreamEvent.fromJson(Map<String, dynamic> json) {
    final fields = ChatResponseMetadata(json, stream: true);
    return ChatStreamEvent._(
      additionalProperties: fields.additionalProperties,
      id: optionalJsonString(json, 'id', 'ChatStreamEvent', nullable: true),
      object: optionalJsonString(json, 'object', 'ChatStreamEvent'),
      created: fields.created,
      model: optionalJsonString(
        json,
        'model',
        'ChatStreamEvent',
        nullable: true,
      ),
      choices: json['choices'] == null
          ? null
          : responseRows(
              json['choices'],
              'ChatStreamEvent.choices',
              ChatStreamChoice.fromJson,
            ),
      usage: json['usage'] != null
          ? Usage.fromJson(
              requireJsonObject(json['usage'], 'ChatStreamEvent.usage'),
            )
          : null,
      systemFingerprint: fields.systemFingerprint,
      serviceTier: fields.serviceTier,
      moderation: json['moderation'] != null
          ? ChatCompletionModeration.fromJson(
              requireJsonObject(
                json['moderation'],
                'ChatStreamEvent.moderation',
              ),
            )
          : null,
      provider: fields.provider,
      obfuscation: json.containsKey('obfuscation')
          ? requireJsonString(
              json['obfuscation'],
              'ChatStreamEvent.obfuscation',
            )
          : null,
    );
  }

  /// The unique identifier for this completion.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., OpenRouter
  /// doesn't return `id` with some models).
  final String? id;

  /// The object type (usually "chat.completion.chunk").
  ///
  /// May be null with some OpenAI-compatible providers (e.g., FastChat).
  /// Some providers send "chat.completion" instead of "chat.completion.chunk".
  final String? object;

  /// The Unix timestamp when this completion was created.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., FastChat).
  final int? created;

  /// The model used for this completion.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., TogetherAI).
  final String? model;

  /// The list of completion choices.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., Groq doesn't
  /// always return this field).
  final List<ChatStreamChoice>? choices;

  /// Token usage statistics (only in the final event if requested).
  final Usage? usage;

  /// The system fingerprint for the model configuration.
  final String? systemFingerprint;

  /// The service tier used (if applicable).
  final String? serviceTier;

  /// Moderation results for the request input and generated output.
  ///
  /// Present on the dedicated moderation chunk when moderated completions were
  /// requested via `ChatCompletionCreateRequest.moderation`.
  final ChatCompletionModeration? moderation;

  /// **OpenRouter only.** The provider that served the request.
  ///
  /// Not part of the official OpenAI API.
  final String? provider;

  /// Random padding used to normalize streaming payload sizes.
  ///
  /// This is metadata rather than model output. It must not be appended to
  /// content, tool arguments, or reasoning. An empty string is preserved when
  /// supplied. Omission is supported; an explicitly null wire value is invalid.
  final String? obfuscation;

  /// Immutable response-only provider fields and incompatible metadata.
  final Map<String, dynamic> additionalProperties;

  /// Gets the text delta from the first choice.
  ///
  /// Returns null if there are no choices or no content delta.
  String? get textDelta => choices?.firstOrNull?.delta.content;

  /// Gets the first choice.
  ///
  /// Returns null if there are no choices.
  ChatStreamChoice? get firstChoice => choices?.firstOrNull;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    if (id != null) 'id': id,
    if (object != null) 'object': object,
    if (created != null) 'created': created,
    if (model != null) 'model': model,
    if (choices != null) 'choices': choices!.map((c) => c.toJson()).toList(),
    if (usage != null) 'usage': usage!.toJson(),
    if (systemFingerprint != null) 'system_fingerprint': systemFingerprint,
    if (serviceTier != null) 'service_tier': serviceTier,
    if (moderation != null) 'moderation': moderation!.toJson(),
    if (provider != null) 'provider': provider,
    if (obfuscation != null) 'obfuscation': obfuscation,
  };

  /// Creates a copy, allowing every optional field to be explicitly cleared.
  ChatStreamEvent copyWith({
    Object? id = unsetCopyWithValue,
    Object? object = unsetCopyWithValue,
    Object? created = unsetCopyWithValue,
    Object? model = unsetCopyWithValue,
    Object? choices = unsetCopyWithValue,
    Object? usage = unsetCopyWithValue,
    Object? systemFingerprint = unsetCopyWithValue,
    Object? serviceTier = unsetCopyWithValue,
    Object? moderation = unsetCopyWithValue,
    Object? provider = unsetCopyWithValue,
    Object? obfuscation = unsetCopyWithValue,
  }) => ChatStreamEvent._(
    additionalProperties: copyChatExtras(
      additionalProperties,
      usage: usage,
      moderation: moderation,
      choices: choices,
      model: model,
      id: id,
      created: created,
      systemFingerprint: systemFingerprint,
      serviceTier: serviceTier,
      provider: provider,
    ),
    id: id == unsetCopyWithValue ? this.id : id as String?,
    object: object == unsetCopyWithValue ? this.object : object as String?,
    created: created == unsetCopyWithValue ? this.created : created as int?,
    model: model == unsetCopyWithValue ? this.model : model as String?,
    choices: choices == unsetCopyWithValue
        ? this.choices
        : choices == null
        ? null
        : List<ChatStreamChoice>.from(choices as List),
    usage: usage == unsetCopyWithValue ? this.usage : usage as Usage?,
    systemFingerprint: systemFingerprint == unsetCopyWithValue
        ? this.systemFingerprint
        : systemFingerprint as String?,
    serviceTier: serviceTier == unsetCopyWithValue
        ? this.serviceTier
        : serviceTier as String?,
    moderation: moderation == unsetCopyWithValue
        ? this.moderation
        : moderation as ChatCompletionModeration?,
    provider: provider == unsetCopyWithValue
        ? this.provider
        : provider as String?,
    obfuscation: obfuscation == unsetCopyWithValue
        ? this.obfuscation
        : obfuscation as String?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatStreamEvent &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          object == other.object &&
          created == other.created &&
          model == other.model &&
          listsEqual(choices, other.choices) &&
          usage == other.usage &&
          systemFingerprint == other.systemFingerprint &&
          serviceTier == other.serviceTier &&
          moderation == other.moderation &&
          provider == other.provider &&
          obfuscation == other.obfuscation &&
          mapsDeepEqual(additionalProperties, other.additionalProperties);

  @override
  int get hashCode => Object.hash(
    id,
    object,
    created,
    model,
    listHash(choices),
    usage,
    systemFingerprint,
    serviceTier,
    moderation,
    provider,
    obfuscation,
    mapDeepHashCode(additionalProperties),
  );

  @override
  String toString() =>
      'ChatStreamEvent(id: $id, object: $object, created: $created, model: $model, '
      'choices: ${choices == null ? 'null' : '${choices!.length} items'}, '
      'usage: $usage, systemFingerprint: $systemFingerprint, '
      'serviceTier: $serviceTier, moderation: ${moderation == null ? 'null' : 'present'}, '
      'provider: $provider, '
      'obfuscation: ${obfuscation == null ? 'null' : '${obfuscation!.length} chars'})';
}

/// A single choice in a streaming response.
@immutable
class ChatStreamChoice {
  /// Creates a [ChatStreamChoice].
  const ChatStreamChoice({
    this.index,
    required this.delta,
    this._finishReason,
    this._finishReasonValue,
    this.logprobs,
  }) : _deltaPresence = _DeltaPresence.present;

  const ChatStreamChoice._({
    this.index,
    required this.delta,
    this._finishReason,
    this._finishReasonValue,
    this.logprobs,
    required this._deltaPresence,
  });

  /// Creates a [ChatStreamChoice] from JSON.
  factory ChatStreamChoice.fromJson(Map<String, dynamic> json) {
    final rawDelta = json['delta'];
    return ChatStreamChoice._(
      index: json['index'] == null
          ? null
          : requireJsonInt(json['index'], 'ChatStreamChoice.index'),
      // Some providers may return null or omit the delta field
      delta: rawDelta != null
          ? ChatDelta.fromJson(
              requireJsonObject(rawDelta, 'ChatStreamChoice.delta'),
            )
          : const ChatDelta(),
      deltaPresence: !json.containsKey('delta')
          ? _DeltaPresence.absent
          : rawDelta == null
          ? _DeltaPresence.nullValue
          : _DeltaPresence.present,
      finishReasonValue: json['finish_reason'] as String?,
      logprobs: json['logprobs'] != null
          ? Logprobs.fromJson(
              requireJsonObject(json['logprobs'], 'choice.logprobs'),
              legacy: false,
            )
          : null,
    );
  }

  /// The index of this choice in the list.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., OpenRouter).
  final int? index;

  /// The delta content for this chunk.
  ///
  /// Defaults to an empty delta if null or missing in the JSON response,
  /// which can occur with some OpenAI-compatible providers.
  final ChatDelta delta;

  // Node ignores absent/null deltas when tracking the final audio update.
  final _DeltaPresence _deltaPresence;

  /// The reason the model stopped generating (in the final chunk).
  FinishReason? get finishReason => _finishReasonValue == null
      ? _finishReason
      : FinishReason.fromJson(_finishReasonValue);

  final FinishReason? _finishReason;
  final String? _finishReasonValue;

  /// The original finish reason token, or the canonical token for a constructed choice.
  String? get finishReasonValue =>
      _finishReasonValue ?? _finishReason?.toJson();

  /// Log probability information.
  final Logprobs? logprobs;

  /// Whether this is the final chunk (has a finish reason).
  bool get isFinal => finishReason != null;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (index != null) 'index': index,
    if (_deltaPresence == _DeltaPresence.present) 'delta': delta.toJson(),
    if (_deltaPresence == _DeltaPresence.nullValue) 'delta': null,
    if (finishReasonValue != null) 'finish_reason': finishReasonValue,
    if (logprobs != null) 'logprobs': logprobs!.toJson(),
  };

  /// Creates a copy, allowing nullable metadata to be explicitly cleared.
  ChatStreamChoice copyWith({
    Object? index = unsetCopyWithValue,
    ChatDelta? delta,
    Object? finishReason = unsetCopyWithValue,
    Object? logprobs = unsetCopyWithValue,
  }) => ChatStreamChoice._(
    index: index == unsetCopyWithValue ? this.index : index as int?,
    delta: delta ?? this.delta,
    deltaPresence: delta == null ? _deltaPresence : _DeltaPresence.present,
    finishReason: finishReason == unsetCopyWithValue
        ? this.finishReason
        : finishReason as FinishReason?,
    finishReasonValue: identical(finishReason, unsetCopyWithValue)
        ? _finishReasonValue
        : null,
    logprobs: logprobs == unsetCopyWithValue
        ? this.logprobs
        : logprobs as Logprobs?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatStreamChoice &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          delta == other.delta &&
          _deltaPresence == other._deltaPresence &&
          finishReasonValue == other.finishReasonValue &&
          logprobs == other.logprobs;

  @override
  int get hashCode =>
      Object.hash(index, delta, _deltaPresence, finishReasonValue, logprobs);

  @override
  String toString() =>
      'ChatStreamChoice(index: $index, delta: ${_deltaPresence.name}, finishReason: $finishReason, '
      'logprobs: ${logprobs == null ? 'null' : 'present'})';
}

enum _DeltaPresence { absent, nullValue, present }

/// The delta content in a streaming chunk.
///
/// Each delta contains only the new tokens generated since the last chunk.
@immutable
class ChatDelta {
  /// Creates a [ChatDelta].
  const ChatDelta({
    this.role,
    this.content,
    this.refusal,
    this.toolCalls,
    this.reasoningContent,
    this.reasoning,
    this.reasoningDetails,
    this.audio,
    this.annotations,
  }) : _extraFields = const {};

  const ChatDelta._({
    this.role,
    this.content,
    this.refusal,
    this.toolCalls,
    this.reasoningContent,
    this.reasoning,
    this.reasoningDetails,
    this.audio,
    this.annotations,
    required this._extraFields,
  });

  /// Creates a [ChatDelta] from JSON.
  factory ChatDelta.fromJson(Map<String, dynamic> json) {
    ChatAudioDelta? audio;
    if (json.containsKey('audio')) {
      final rawAudio = requireJsonObject(json['audio'], 'ChatDelta.audio');
      try {
        audio = ChatAudioDelta.fromJson(rawAudio);
      } on FormatException catch (error) {
        throw FormatException('ChatDelta.audio: ${error.message}');
      }
    }
    final annotations = readChatAnnotations(json['annotations']);
    return ChatDelta._(
      role: json['role'] as String?,
      content: json['content'] as String?,
      refusal: json['refusal'] as String?,
      toolCalls: (json['tool_calls'] as List<dynamic>?)?.indexed
          .map(
            (e) => ToolCallDelta.fromJson(
              e.$2 as Map<String, dynamic>,
              fallbackIndex: e.$1,
            ),
          )
          .toList(),
      // Reasoning fields for OpenRouter/DeepSeek compatibility
      reasoningContent: json['reasoning_content'] as String?,
      reasoning: json['reasoning'] as String?,
      reasoningDetails: (json['reasoning_details'] as List<dynamic>?)
          ?.map((e) => ReasoningDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      audio: audio,
      annotations: annotations.typed,
      extraFields: freezeJsonObject({
        ...annotations.fallback,
        for (final entry in json.entries)
          if (!_knownDeltaKeys.contains(entry.key) ||
              ((_providerReasoningKeys.contains(entry.key) ||
                      entry.key == 'annotations') &&
                  entry.value == null))
            entry.key: entry.value,
      }),
    );
  }

  /// The role of the message author (only in the first chunk).
  final String? role;

  /// The new content tokens.
  final String? content;

  /// Refusal content (if the model refused to respond).
  final String? refusal;

  /// Tool call deltas.
  final List<ToolCallDelta>? toolCalls;

  /// **DeepSeek R1 / vLLM only.** Reasoning content delta.
  ///
  /// Not part of the official OpenAI API. Contains new reasoning tokens.
  final String? reasoningContent;

  /// **OpenRouter only.** Reasoning summary delta.
  ///
  /// Not part of the official OpenAI API.
  final String? reasoning;

  /// **OpenRouter only.** Detailed reasoning delta.
  ///
  /// Not part of the official OpenAI API.
  final List<ReasoningDetail>? reasoningDetails;

  /// Partial audio output, whose fields arrive independently across chunks.
  ///
  /// Empty objects and empty strings are preserved. Present-null audio objects
  /// or members are invalid wire values. Use the accumulator's audio snapshot
  /// to inspect progress without requiring a complete output.
  final ChatAudioDelta? audio;

  /// Object annotations in wire order. See [rawAnnotations] for other shapes.
  final List<Map<String, dynamic>>? annotations;

  /// Original annotation value, including any non-object members.
  Object? get rawAnnotations => _extraFields['annotations'] ?? annotations;

  // Unknown and provider-reasoning keys affect Node's pure-expiry predicate.
  // Preserve their parsed presence and JSON, including explicit nulls.
  final Map<String, dynamic> _extraFields;

  static const _knownDeltaKeys = {
    'role',
    'content',
    'refusal',
    'tool_calls',
    'reasoning_content',
    'reasoning',
    'reasoning_details',
    'audio',
    'annotations',
  };
  static const _providerReasoningKeys = {
    'reasoning_content',
    'reasoning',
    'reasoning_details',
  };

  bool get _isPureAudioExpiry =>
      audio?.expiresAt != null &&
      audio?.id == null &&
      audio?.data == null &&
      audio?.transcript == null &&
      role == null &&
      content == null &&
      refusal == null &&
      toolCalls == null &&
      reasoningContent == null &&
      reasoning == null &&
      reasoningDetails == null &&
      annotations == null &&
      _extraFields.keys.every((key) => key == 'function_call') &&
      _extraFields['function_call'] == null;

  /// Whether this delta has content.
  bool get hasContent => content != null && content!.isNotEmpty;

  /// Whether this delta has tool calls.
  bool get hasToolCalls => toolCalls != null && toolCalls!.isNotEmpty;

  /// Whether this delta has reasoning content.
  bool get hasReasoningContent =>
      reasoningContent != null || reasoning != null || reasoningDetails != null;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ..._extraFields,
    if (role != null) 'role': role,
    if (content != null) 'content': content,
    if (refusal != null) 'refusal': refusal,
    if (toolCalls != null)
      'tool_calls': toolCalls!.map((tc) => tc.toJson()).toList(),
    if (reasoningContent != null) 'reasoning_content': reasoningContent,
    if (reasoning != null) 'reasoning': reasoning,
    if (reasoningDetails != null)
      'reasoning_details': reasoningDetails!.map((rd) => rd.toJson()).toList(),
    if (audio != null) 'audio': audio!.toJson(),
    if (annotations != null) 'annotations': rawAnnotations,
  };

  /// Creates a copy, allowing every optional field to be explicitly cleared.
  ///
  /// Clearing provider reasoning also removes its parsed-presence marker.
  ChatDelta copyWith({
    Object? role = unsetCopyWithValue,
    Object? content = unsetCopyWithValue,
    Object? refusal = unsetCopyWithValue,
    Object? toolCalls = unsetCopyWithValue,
    Object? reasoningContent = unsetCopyWithValue,
    Object? reasoning = unsetCopyWithValue,
    Object? reasoningDetails = unsetCopyWithValue,
    Object? audio = unsetCopyWithValue,
    Object? annotations = unsetCopyWithValue,
  }) {
    final extras = Map<String, dynamic>.of(_extraFields);
    if (!identical(annotations, unsetCopyWithValue)) {
      extras.remove('annotations');
    }
    if (reasoningContent != unsetCopyWithValue) {
      extras.remove('reasoning_content');
    }
    if (reasoning != unsetCopyWithValue) extras.remove('reasoning');
    if (reasoningDetails != unsetCopyWithValue) {
      extras.remove('reasoning_details');
    }
    return ChatDelta._(
      role: role == unsetCopyWithValue ? this.role : role as String?,
      content: content == unsetCopyWithValue
          ? this.content
          : content as String?,
      refusal: refusal == unsetCopyWithValue
          ? this.refusal
          : refusal as String?,
      toolCalls: toolCalls == unsetCopyWithValue
          ? this.toolCalls
          : toolCalls == null
          ? null
          : List<ToolCallDelta>.from(toolCalls as List),
      reasoningContent: reasoningContent == unsetCopyWithValue
          ? this.reasoningContent
          : reasoningContent as String?,
      reasoning: reasoning == unsetCopyWithValue
          ? this.reasoning
          : reasoning as String?,
      reasoningDetails: reasoningDetails == unsetCopyWithValue
          ? this.reasoningDetails
          : reasoningDetails == null
          ? null
          : List<ReasoningDetail>.from(reasoningDetails as List),
      annotations: identical(annotations, unsetCopyWithValue)
          ? this.annotations
          : snapshotChatAnnotations(annotations),
      audio: audio == unsetCopyWithValue
          ? this.audio
          : audio as ChatAudioDelta?,
      extraFields: freezeJsonObject(extras),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatDelta &&
          runtimeType == other.runtimeType &&
          role == other.role &&
          content == other.content &&
          refusal == other.refusal &&
          listsEqual(toolCalls, other.toolCalls) &&
          reasoningContent == other.reasoningContent &&
          reasoning == other.reasoning &&
          listsEqual(reasoningDetails, other.reasoningDetails) &&
          listOfMapsDeepEqual(annotations, other.annotations) &&
          audio == other.audio &&
          mapsDeepEqual(_extraFields, other._extraFields);

  @override
  int get hashCode => Object.hash(
    role,
    content,
    refusal,
    toolCalls != null ? Object.hashAll(toolCalls!) : null,
    reasoningContent,
    reasoning,
    reasoningDetails != null ? Object.hashAll(reasoningDetails!) : null,
    listOfMapsHashCode(annotations),
    audio,
    mapDeepHashCode(_extraFields),
  );

  @override
  String toString() =>
      'ChatDelta(role: $role, content: ${_textSummary(content)}, '
      'refusal: ${_textSummary(refusal)}, toolCalls: ${_listSummary(toolCalls)}, '
      'reasoningContent: ${_textSummary(reasoningContent)}, reasoning: ${_textSummary(reasoning)}, '
      'reasoningDetails: ${_listSummary(reasoningDetails)}, audio: $audio, '
      'additionalFields: ${_extraFields.length} entries)';
}

String _textSummary(String? value) =>
    value == null ? 'null' : '${value.length} chars';
String _listSummary(List<dynamic>? value) =>
    value == null ? 'null' : '${value.length} items';

/// A tool call delta in a streaming chunk.
@immutable
class ToolCallDelta {
  /// Creates a [ToolCallDelta].
  const ToolCallDelta({
    required this.index,
    this.id,
    this.type,
    this.function,
    this.custom,
  });

  /// Creates a [ToolCallDelta] from JSON.
  ///
  /// If `index` is missing from [json], [fallbackIndex] is used instead
  /// (defaults to 0). This handles OpenAI-compatible providers (e.g. Ollama)
  /// that omit the field.
  factory ToolCallDelta.fromJson(
    Map<String, dynamic> json, {
    int fallbackIndex = 0,
  }) {
    final custom = json['custom'];
    return ToolCallDelta(
      index: json['index'] as int? ?? fallbackIndex,
      id: json['id'] as String?,
      type: json['type'] as String?,
      custom: switch (custom) {
        null => null,
        final Map<String, dynamic> c
            when (c['input'] == null || c['input'] is String) &&
                (c['name'] == null || c['name'] is String) =>
          (name: c['name'] as String?, input: c['input'] as String?),
        _ => throw const FormatException('Invalid custom tool delta'),
      },
      function: json['function'] != null
          ? FunctionCallDelta.fromJson(json['function'] as Map<String, dynamic>)
          : null,
    );
  }

  /// The index of this tool call in the list.
  final int index;

  /// The ID of the tool call (only in the first chunk for this tool call).
  final String? id;

  /// The type of the tool call (only in the first chunk).
  final String? type;

  /// Partial Chat custom call as supported by the Node SDK.
  final ({String? name, String? input})? custom;

  /// The function call delta.
  final FunctionCallDelta? function;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'index': index,
    if (id != null) 'id': id,
    if (type != null) 'type': type,
    if (custom case final c?) 'custom': {'name': ?c.name, 'input': ?c.input},
    if (function != null) 'function': function!.toJson(),
  };

  /// Creates a copy, allowing optional metadata to be explicitly cleared.
  ToolCallDelta copyWith({
    int? index,
    Object? id = unsetCopyWithValue,
    Object? type = unsetCopyWithValue,
    Object? custom = unsetCopyWithValue,
    Object? function = unsetCopyWithValue,
  }) => ToolCallDelta(
    index: index ?? this.index,
    id: id == unsetCopyWithValue ? this.id : id as String?,
    type: type == unsetCopyWithValue ? this.type : type as String?,
    custom: custom == unsetCopyWithValue
        ? this.custom
        : custom as ({String? name, String? input})?,
    function: function == unsetCopyWithValue
        ? this.function
        : function as FunctionCallDelta?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToolCallDelta &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          id == other.id &&
          type == other.type &&
          function == other.function &&
          custom == other.custom;

  @override
  int get hashCode => Object.hash(index, id, type, function, custom);

  @override
  String toString() =>
      'ToolCallDelta(index: $index, id: $id, type: $type, '
      'function: ${function == null ? 'null' : 'present'})';
}

/// A function call delta in a streaming chunk.
@immutable
class FunctionCallDelta {
  /// Creates a [FunctionCallDelta].
  const FunctionCallDelta({this.name, this.arguments});

  /// Creates a [FunctionCallDelta] from JSON.
  factory FunctionCallDelta.fromJson(Map<String, dynamic> json) {
    return FunctionCallDelta(
      name: json['name'] as String?,
      // Some providers (e.g., Llamafile, custom Bedrock proxies) may return
      // a parsed object instead of a JSON string fragment.
      arguments: switch (json['arguments']) {
        final String s => s,
        final Map<dynamic, dynamic> m => jsonEncode(m),
        _ => null,
      },
    );
  }

  /// The name of the function (only in the first chunk for this function).
  final String? name;

  /// The partial arguments string for this chunk.
  ///
  /// Per the OpenAI spec, this is a JSON string fragment. Some providers
  /// (e.g., Llamafile, custom Bedrock proxies) may return a parsed object
  /// instead. The [fromJson] factory handles both formats.
  final String? arguments;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (arguments != null) 'arguments': arguments,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FunctionCallDelta &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          arguments == other.arguments;

  @override
  int get hashCode => Object.hash(name, arguments);

  @override
  String toString() {
    if (name != null) return 'FunctionCallDelta(name: $name)';
    return 'FunctionCallDelta(arguments: ${arguments?.length ?? 0} chars)';
  }
}

/// A read-only snapshot of a single accumulated choice's state.
///
/// Each instance corresponds to one of the `n` choices in the request.
/// For standard requests (`n=1`), there is a single [AccumulatedChoice].
///
/// Use [ChatStreamAccumulator.choices] to access per-choice state.
@immutable
class AccumulatedChoice {
  const AccumulatedChoice._({
    required this.index,
    required this.content,
    required this.refusal,
    required this.role,
    required this._finishReason,
    this._finishReasonValue,
    required this.toolCalls,
    required this.reasoningContent,
    required this.reasoning,
    required this.reasoningDetails,
    required this.reasoningDetailsPresent,
    required this.logprobs,
    required this.audio,
    required this.annotations,
  });

  /// The index of this choice.
  final int index;

  /// The accumulated text content.
  final String content;

  /// The accumulated refusal content.
  final String refusal;

  /// The message role.
  final String? role;

  /// The finish reason.
  FinishReason? get finishReason => _finishReasonValue == null
      ? _finishReason
      : FinishReason.fromJson(_finishReasonValue);

  final FinishReason? _finishReason;
  final String? _finishReasonValue;

  /// The original finish reason token, or the canonical token for a constructed choice.
  String? get finishReasonValue =>
      _finishReasonValue ?? _finishReason?.toJson();

  /// The accumulated tool calls.
  final List<ToolCall> toolCalls;

  /// **DeepSeek R1 / vLLM only.** The accumulated reasoning content.
  final String reasoningContent;

  /// **OpenRouter only.** The accumulated reasoning summary.
  final String reasoning;

  /// **OpenRouter only.** The accumulated reasoning details.
  final List<ReasoningDetail> reasoningDetails;

  /// Whether at least one delta contained the `reasoning_details` field.
  ///
  /// This distinguishes an explicitly empty array from an absent field.
  final bool reasoningDetailsPresent;

  /// Log probability information.
  final Logprobs? logprobs;

  /// An immutable snapshot of the audio fields received for this choice.
  ///
  /// Null means no audio object was received; an empty object remains a partial
  /// snapshot. Its strings are stable when subsequent chunks arrive.
  final ChatAudioDelta? audio;

  /// Snapshot of the annotations received for this choice, in arrival order.
  final List<Map<String, dynamic>>? annotations;

  /// Whether there are any tool calls.
  bool get hasToolCalls => toolCalls.isNotEmpty;

  /// Whether there is any reasoning content.
  bool get hasReasoningContent =>
      reasoningContent.isNotEmpty ||
      reasoning.isNotEmpty ||
      reasoningDetailsPresent;

  /// Creates an immutable copy; nullable metadata can be explicitly cleared.
  AccumulatedChoice copyWith({
    int? index,
    String? content,
    String? refusal,
    Object? role = unsetCopyWithValue,
    Object? finishReason = unsetCopyWithValue,
    List<ToolCall>? toolCalls,
    String? reasoningContent,
    String? reasoning,
    List<ReasoningDetail>? reasoningDetails,
    bool? reasoningDetailsPresent,
    Object? logprobs = unsetCopyWithValue,
    Object? audio = unsetCopyWithValue,
    Object? annotations = unsetCopyWithValue,
  }) => AccumulatedChoice._(
    index: index ?? this.index,
    content: content ?? this.content,
    refusal: refusal ?? this.refusal,
    role: role == unsetCopyWithValue ? this.role : role as String?,
    finishReason: finishReason == unsetCopyWithValue
        ? this.finishReason
        : finishReason as FinishReason?,
    finishReasonValue: identical(finishReason, unsetCopyWithValue)
        ? _finishReasonValue
        : null,
    toolCalls: List.unmodifiable(toolCalls ?? this.toolCalls),
    reasoningContent: reasoningContent ?? this.reasoningContent,
    reasoning: reasoning ?? this.reasoning,
    reasoningDetails: List.unmodifiable(
      reasoningDetails ?? this.reasoningDetails,
    ),
    reasoningDetailsPresent:
        reasoningDetailsPresent ?? this.reasoningDetailsPresent,
    logprobs: logprobs == unsetCopyWithValue
        ? this.logprobs
        : logprobs as Logprobs?,
    audio: audio == unsetCopyWithValue ? this.audio : audio as ChatAudioDelta?,
    annotations: identical(annotations, unsetCopyWithValue)
        ? this.annotations
        : snapshotChatAnnotations(annotations),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccumulatedChoice &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          content == other.content &&
          refusal == other.refusal &&
          role == other.role &&
          finishReasonValue == other.finishReasonValue &&
          listsEqual(toolCalls, other.toolCalls) &&
          reasoningContent == other.reasoningContent &&
          reasoning == other.reasoning &&
          listsEqual(reasoningDetails, other.reasoningDetails) &&
          reasoningDetailsPresent == other.reasoningDetailsPresent &&
          logprobs == other.logprobs &&
          listOfMapsDeepEqual(annotations, other.annotations) &&
          audio == other.audio;

  @override
  int get hashCode => Object.hash(
    index,
    content,
    refusal,
    role,
    finishReasonValue,
    listHash(toolCalls),
    reasoningContent,
    reasoning,
    listHash(reasoningDetails),
    reasoningDetailsPresent,
    logprobs,
    listOfMapsHashCode(annotations),
    audio,
  );

  @override
  String toString() =>
      'AccumulatedChoice(index: $index, content: ${_textSummary(content)}, '
      'refusal: ${_textSummary(refusal)}, role: $role, finishReason: $finishReason, '
      'toolCalls: ${_listSummary(toolCalls)}, reasoningContent: ${_textSummary(reasoningContent)}, '
      'reasoning: ${_textSummary(reasoning)}, reasoningDetails: ${_listSummary(reasoningDetails)}, '
      'reasoningDetailsPresent: $reasoningDetailsPresent, logprobs: $logprobs, audio: $audio)';
}

/// Helper class for accumulating streaming chunks into a complete response.
///
/// Use this to merge all streaming deltas into a final [ChatCompletion]-like
/// object. Supports multi-choice streams (`n > 1`) with independent
/// per-choice accumulation.
///
/// ## Example
///
/// ```dart
/// final accumulator = ChatStreamAccumulator();
///
/// await for (final event in stream) {
///   accumulator.add(event);
///   stdout.write(event.textDelta ?? '');
/// }
///
/// final fullContent = accumulator.content;
/// final toolCalls = accumulator.toolCalls;
///
/// // For multi-choice streams, access per-choice state:
/// for (final choice in accumulator.choices) {
///   print('Choice ${choice.index}: ${choice.content}');
/// }
/// ```
class ChatStreamAccumulator {
  /// Creates a [ChatStreamAccumulator].
  ChatStreamAccumulator();

  String? _id;
  String? _model;
  int? _created;
  String? _systemFingerprint;
  String? _serviceTier;
  String? _provider;
  Usage? _usage;
  ChatCompletionModeration? _moderation;
  final List<_AccumulatedChoice> _choices = [];
  final _metadata = <String, dynamic>{};

  _AccumulatedChoice _getOrCreateChoice(int index) {
    while (_choices.length <= index) {
      _choices.add(_AccumulatedChoice());
    }
    return _choices[index];
  }

  /// Adds a streaming event to the accumulator.
  void add(ChatStreamEvent event) {
    _id ??= event.id;
    _model ??= event.model;
    _created ??= event.created;
    _systemFingerprint ??= event.systemFingerprint;
    _serviceTier ??= event.serviceTier;
    _provider ??= event.provider;
    // Keep the first fallback for completion metadata. Chunk-specific
    // extensions and padding stay on their original event.
    for (final entry in event.additionalProperties.entries) {
      if (const {
        'created',
        'system_fingerprint',
        'service_tier',
        'provider',
        'metadata',
      }.contains(entry.key)) {
        _metadata[entry.key] ??= entry.value;
      }
    }
    if (event.usage != null) _usage = event.usage;
    if (event.moderation != null) _moderation = event.moderation;

    // Handle nullable choices for compatibility with providers like Groq
    final choices = event.choices;
    if (choices == null) return;

    for (final choice in choices) {
      final choiceIndex = choice.index ?? 0;
      final accumulated = _getOrCreateChoice(choiceIndex);
      final delta = choice.delta;

      accumulated.role ??= delta.role;
      accumulated.finishReasonValue ??= choice.finishReasonValue;

      if (choice.logprobs != null) {
        if (choice.logprobs!.content != null) {
          accumulated.logprobsContent.addAll(choice.logprobs!.content!);
        }
        if (choice.logprobs!.refusal != null) {
          accumulated.logprobsRefusal.addAll(choice.logprobs!.refusal!);
        }
      }

      if (choice._deltaPresence != _DeltaPresence.present) continue;
      accumulated
        ..audioDone = delta._isPureAudioExpiry
        ..addAnnotations(delta);
      if (delta.audio case final audio?) {
        accumulated.audioSeen = true;
        if (audio.id case final id?) accumulated.audioId = id;
        if (audio.data case final data?) {
          (accumulated.audioData ??= StringBuffer()).write(data);
        }
        if (audio.transcript case final transcript?) {
          (accumulated.audioTranscript ??= StringBuffer()).write(transcript);
        }
        if (audio.expiresAt case final expiry?) {
          accumulated.audioExpiresAt = expiry;
        }
      }

      if (delta.content != null) {
        accumulated.content.write(delta.content);
      }

      if (delta.refusal != null) {
        accumulated.refusal.write(delta.refusal);
      }

      // Accumulate reasoning content for OpenRouter/DeepSeek compatibility
      if (delta.reasoningContent != null) {
        accumulated.reasoningContent.write(delta.reasoningContent);
      }

      if (delta.reasoning != null) {
        accumulated.reasoning.write(delta.reasoning);
      }

      if (delta.reasoningDetails != null) {
        accumulated.reasoningDetailsPresent = true;
        accumulated.reasoningDetails.addAll(delta.reasoningDetails!);
      }

      if (delta._extraFields['function_call'] case final Object value) {
        final call = requireJsonObject(value, 'delta.function_call');
        final name = optionalJsonString(call, 'name', 'delta.function_call');
        if (name != null && name.isNotEmpty) accumulated.legacyName = name;
        final fragment = optionalJsonString(
          call,
          'arguments',
          'delta.function_call',
        );
        if (fragment != null) {
          (accumulated.legacyArguments ??= StringBuffer()).write(fragment);
        }
        // Empty provider placeholders still suppress audio expiry inference.
        if (call.isNotEmpty) accumulated.hasLegacyCall = true;
      }
      if (delta.toolCalls != null) {
        for (final tc in delta.toolCalls!) {
          _accumulateToolCall(accumulated, tc);
        }
      }
    }
  }

  void _accumulateToolCall(_AccumulatedChoice choice, ToolCallDelta delta) {
    // Find or create the tool call at this index
    while (choice.toolCalls.length <= delta.index) {
      choice.toolCalls.add(_AccumulatedToolCall());
    }

    final previous = choice.toolCalls[delta.index];
    if (previous.type != null &&
            delta.type != null &&
            delta.type != previous.type ||
        previous.sawFunction &&
            (delta.type == 'custom' || delta.custom != null)) {
      throw const FormatException('Conflicting Chat tool types at one index');
    }
    String? mergeIdentity(String? current, String? incoming) {
      if (incoming == null || incoming.isEmpty) return current;
      if (current != null && current != incoming) {
        throw const FormatException(
          'Conflicting Chat tool identity at one index',
        );
      }
      return incoming;
    }

    final id = mergeIdentity(previous.id, delta.id);
    final name = mergeIdentity(previous.customName, delta.custom?.name);
    final functionName = mergeIdentity(
      previous.functionName,
      delta.function?.name,
    );
    final type = previous.type ?? delta.type;
    if (delta.custom != null &&
            (type != null && type != 'custom' || delta.function != null) ||
        delta.function != null && type == 'custom') {
      throw const FormatException('Mixed Chat tool deltas');
    }
    final accumulated = previous
      ..id = id
      ..type = type;

    if (delta.custom case final c?) {
      accumulated
        ..type = 'custom'
        ..customName = name;
      if (c.input case final input?) accumulated.customInput.write(input);
    }
    if (delta.function case final fn?) {
      accumulated
        ..sawFunction = true
        ..functionName = functionName;
      if (fn.arguments case final args?) {
        accumulated.arguments.write(args);
      }
    }
  }

  List<ToolCall> _buildToolCalls(_AccumulatedChoice choice) {
    return [
      for (final tc in choice.toolCalls)
        if (tc.id != null)
          if (tc.type == 'custom' && tc.customName != null)
            ToolCall.customCall(
              id: tc.id!,
              name: tc.customName!,
              input: tc.customInput.toString(),
            )
          else if (tc.functionName != null)
            ToolCall(
              id: tc.id!,
              type: tc.type ?? 'function',
              function: FunctionCall(
                name: tc.functionName!,
                arguments: tc.arguments.toString(),
              ),
            ),
    ];
  }

  Logprobs? _buildLogprobs(_AccumulatedChoice choice) {
    if (choice.logprobsContent.isEmpty && choice.logprobsRefusal.isEmpty) {
      return null;
    }
    return Logprobs(
      content: choice.logprobsContent.isNotEmpty
          ? List.unmodifiable(choice.logprobsContent)
          : null,
      refusal: choice.logprobsRefusal.isNotEmpty
          ? List.unmodifiable(choice.logprobsRefusal)
          : null,
    );
  }

  ChatAudioDelta? _buildAudio(_AccumulatedChoice choice) => choice.audioSeen
      ? ChatAudioDelta(
          id: choice.audioId,
          data: choice.audioData?.toString(),
          transcript: choice.audioTranscript?.toString(),
          expiresAt: choice.audioExpiresAt,
        )
      : null;

  /// The completion ID.
  String? get id => _id;

  /// The model used.
  String? get model => _model;

  /// The service tier used (if applicable).
  String? get serviceTier => _serviceTier;

  /// **OpenRouter only.** The provider that served the request.
  String? get provider => _provider;

  /// The accumulated text content.
  ///
  /// For multi-choice streams, returns choice 0's content.
  String get content => _choices.isEmpty ? '' : _choices[0].content.toString();

  /// An immutable snapshot of choice zero's audio fields received so far.
  ///
  /// Null means no audio object was received. Partial snapshots can be inspected
  /// safely before all fields required by a complete audio output arrive.
  ChatAudioDelta? get audio =>
      _choices.isEmpty ? null : _buildAudio(_choices[0]);

  /// The accumulated refusal content.
  ///
  /// For multi-choice streams, returns choice 0's refusal.
  String get refusal => _choices.isEmpty ? '' : _choices[0].refusal.toString();

  /// **DeepSeek R1 / vLLM only.** The accumulated reasoning content.
  ///
  /// Not part of the official OpenAI API.
  /// For multi-choice streams, returns choice 0's reasoning content.
  String get reasoningContent =>
      _choices.isEmpty ? '' : _choices[0].reasoningContent.toString();

  /// **OpenRouter only.** The accumulated reasoning summary.
  ///
  /// Not part of the official OpenAI API.
  /// For multi-choice streams, returns choice 0's reasoning.
  String get reasoning =>
      _choices.isEmpty ? '' : _choices[0].reasoning.toString();

  /// Whether there is any reasoning content.
  ///
  /// For multi-choice streams, checks choice 0.
  bool get hasReasoningContent =>
      _choices.isNotEmpty &&
      (_choices[0].reasoningContent.isNotEmpty ||
          _choices[0].reasoning.isNotEmpty ||
          _choices[0].reasoningDetailsPresent);

  /// The message role.
  ///
  /// For multi-choice streams, returns choice 0's role.
  String? get role => _choices.isEmpty ? null : _choices[0].role;

  /// The finish reason.
  ///
  /// For multi-choice streams, returns choice 0's finish reason.
  FinishReason? get finishReason => finishReasonValue == null
      ? null
      : FinishReason.fromJson(finishReasonValue!);

  /// The first finish reason token received for choice 0.
  String? get finishReasonValue =>
      _choices.isEmpty ? null : _choices[0].finishReasonValue;

  /// Token usage statistics.
  Usage? get usage => _usage;

  /// Moderation results for the request input and generated output.
  ///
  /// Populated from the dedicated moderation chunk when moderated completions
  /// were requested.
  ChatCompletionModeration? get moderation => _moderation;

  /// The accumulated tool calls.
  ///
  /// For multi-choice streams, returns choice 0's tool calls.
  List<ToolCall> get toolCalls =>
      _choices.isEmpty ? const [] : _buildToolCalls(_choices[0]);

  /// Whether there are any tool calls.
  ///
  /// For multi-choice streams, checks choice 0.
  bool get hasToolCalls =>
      _choices.isNotEmpty && _choices[0].toolCalls.any((tc) => tc.id != null);

  /// Returns a read-only view of all accumulated choices.
  ///
  /// Each element corresponds to one of the `n` choices in the request.
  /// For standard requests (`n=1`), this list has a single element.
  ///
  /// Note: Each call creates fresh snapshot objects. For hot-path access
  /// during streaming, prefer the flat getters (`content`, `toolCalls`, etc.)
  /// which delegate to choice 0 without allocation.
  List<AccumulatedChoice> get choices => List.unmodifiable([
    for (var i = 0; i < _choices.length; i++)
      AccumulatedChoice._(
        index: i,
        content: _choices[i].content.toString(),
        refusal: _choices[i].refusal.toString(),
        role: _choices[i].role,
        finishReason: null,
        finishReasonValue: _choices[i].finishReasonValue,
        annotations: _choices[i].snapshotAnnotations(),
        toolCalls: List.unmodifiable(_buildToolCalls(_choices[i])),
        reasoningContent: _choices[i].reasoningContent.toString(),
        reasoning: _choices[i].reasoning.toString(),
        reasoningDetails: List.unmodifiable(_choices[i].reasoningDetails),
        reasoningDetailsPresent: _choices[i].reasoningDetailsPresent,
        logprobs: _buildLogprobs(_choices[i]),
        audio: _buildAudio(_choices[i]),
      ),
  ]);

  /// Builds a [ChatCompletion] from the accumulated stream data.
  ///
  /// This assembles the accumulated content, tool calls, reasoning, and
  /// metadata into a complete [ChatCompletion] object — the same type
  /// returned by the non-streaming chat completions endpoint.
  ///
  /// For multi-choice streams, produces one [ChatChoice] per accumulated
  /// choice with independent content, tool calls, and finish reasons.
  ///
  /// Throws [StateError] if any choice has received audio without all four
  /// required fields. Inspect [audio] or [choices] for partial snapshots.
  /// Final conversion can infer `stop` from a pure expiry-only last delta with
  /// complete audio; raw events and snapshot finish reasons stay unchanged.
  ChatCompletion toChatCompletion() {
    final chatChoices = _choices.isEmpty
        ? [const ChatChoice(index: 0, message: AssistantMessage())]
        : [
            for (var i = 0; i < _choices.length; i++)
              _buildChatChoice(i, _choices[i]),
          ];

    // A later typed value takes precedence over an earlier fallback.
    return ChatCompletion.fromJson({
      ..._metadata,
      'id': ?_id,
      'created': ?_created,
      'model': ?_model,
      'system_fingerprint': ?_systemFingerprint,
      'service_tier': ?_serviceTier,
      'provider': ?_provider,
    }).copyWith(choices: chatChoices, usage: _usage, moderation: _moderation);
  }

  ChatChoice _buildChatChoice(int index, _AccumulatedChoice choice) {
    final contentStr = choice.content.toString();
    final refusalStr = choice.refusal.toString();
    final reasoningContentStr = choice.reasoningContent.toString();
    final reasoningStr = choice.reasoning.toString();
    final tcs = _buildToolCalls(choice);
    final lp = _buildLogprobs(choice);
    final rds = choice.reasoningDetails;
    final audio = _buildAudio(choice);
    if (audio != null && !audio.isComplete) {
      throw StateError(
        'Incomplete audio for choice $index; inspect partial audio snapshots before converting.',
      );
    }

    return ChatChoice(
      index: index,
      finishReasonValue: choice.finishReasonValue,
      finishReason: choice.audioDone && audio?.isComplete == true
          ? FinishReason.stop
          : null,
      logprobs: lp,
      message: choice.annotationMessage().copyWith(
        functionCall: choice.legacyCall(index),
        audio: audio?.toCompleteAudio(),
        content: contentStr.isNotEmpty ? contentStr : null,
        refusal: refusalStr.isNotEmpty ? refusalStr : null,
        toolCalls: tcs.isNotEmpty ? tcs : null,
        reasoningContent: reasoningContentStr.isNotEmpty
            ? reasoningContentStr
            : null,
        reasoning: reasoningStr.isNotEmpty ? reasoningStr : null,
        reasoningDetails: choice.reasoningDetailsPresent
            ? List<ReasoningDetail>.unmodifiable(rds)
            : null,
      ),
    );
  }

  /// Resets the accumulator for reuse.
  void reset() {
    _id = null;
    _model = null;
    _created = null;
    _systemFingerprint = null;
    _serviceTier = null;
    _provider = null;
    _usage = null;
    _moderation = null;
    _metadata.clear();
    _choices.clear();
  }
}

/// Internal helper for accumulating per-choice state.
class _AccumulatedChoice {
  String? legacyName;
  StringBuffer? legacyArguments;
  bool hasLegacyCall = false;
  FunctionCall? legacyCall(int index) {
    if (!hasLegacyCall && finishReasonValue != 'function_call') return null;
    if (legacyName == null || legacyName!.isEmpty || legacyArguments == null) {
      throw StateError('Incomplete function_call for choice $index');
    }
    return FunctionCall(
      name: legacyName!,
      arguments: legacyArguments.toString(),
    );
  }

  String? role;
  String? finishReasonValue;
  List<Object?>? _annotations;
  bool _singleNonList = false;

  void addAnnotations(ChatDelta delta) {
    final raw = delta.rawAnnotations;
    if (raw == null) return;
    _singleNonList = _annotations == null && raw is! List;
    final items = _annotations ??= [];
    if (raw is List) {
      items.addAll(raw);
    } else {
      items.add(raw);
    }
  }

  List<Map<String, dynamic>>? snapshotAnnotations() {
    final items = _annotations;
    if (items == null || _singleNonList) return null;
    final typed = items.whereType<Map<String, dynamic>>();
    return items.isNotEmpty && typed.isEmpty ? null : List.unmodifiable(typed);
  }

  AssistantMessage annotationMessage() {
    final items = _annotations;
    if (items == null) return const AssistantMessage();
    return AssistantMessage.fromResponseJson({
      'annotations': _singleNonList ? items.single : items,
    });
  }

  final StringBuffer content = StringBuffer();
  final StringBuffer refusal = StringBuffer();
  final StringBuffer reasoningContent = StringBuffer();
  final StringBuffer reasoning = StringBuffer();
  final List<ReasoningDetail> reasoningDetails = [];
  bool reasoningDetailsPresent = false;
  final List<_AccumulatedToolCall> toolCalls = [];
  final List<TokenLogprob> logprobsContent = [];
  final List<TokenLogprob> logprobsRefusal = [];
  bool audioSeen = false;
  String? audioId;
  StringBuffer? audioData;
  StringBuffer? audioTranscript;
  int? audioExpiresAt;
  bool audioDone = false;
}

/// Internal helper for accumulating tool call data.
class _AccumulatedToolCall {
  String? customName;
  final customInput = StringBuffer();
  String? id;
  String? type;
  bool sawFunction = false;
  String? functionName;
  final StringBuffer arguments = StringBuffer();
}
