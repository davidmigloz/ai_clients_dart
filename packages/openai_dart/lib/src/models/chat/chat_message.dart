import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'chat_audio.dart';
import 'chat_response_metadata.dart';
import 'content_part.dart';
import 'reasoning_detail.dart';
import 'tool_call.dart';
import 'user_message_content.dart';

/// A message in a chat conversation.
///
/// Messages represent the conversation history between the user, assistant,
/// and system. Different message types have different capabilities:
///
/// - [SystemMessage]: Sets the behavior and context for the assistant
/// - [DeveloperMessage]: Similar to system but for multi-turn conversations
/// - [UserMessage]: User input (text, images, or audio)
/// - [AssistantMessage]: Model responses, including tool calls
/// - [ToolMessage]: Results from tool/function calls
///
/// ## Example
///
/// ```dart
/// final messages = [
///   ChatMessage.system('You are a helpful assistant.'),
///   ChatMessage.user('Hello!'),
///   ChatMessage.assistant(content: 'Hi! How can I help you today?'),
/// ];
/// ```
@immutable
sealed class ChatMessage {
  const ChatMessage();

  /// Creates a [ChatMessage] from JSON.
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final role = requireJsonString(json['role'], 'ChatMessage.role');
    return switch (role) {
      'function' => LegacyFunctionMessage.fromJson(json),
      'system' => SystemMessage.fromJson(json),
      'developer' => DeveloperMessage.fromJson(json),
      'user' => UserMessage.fromJson(json),
      'assistant' => AssistantMessage.fromJson(json),
      'tool' => ToolMessage.fromJson(json),
      _ => throw FormatException('Unknown message role: $role'),
    };
  }

  /// Creates a system message.
  static ChatMessage system(String content, {String? name}) =>
      SystemMessage(content: content, name: name);

  /// Creates a developer message.
  static ChatMessage developer(String content, {String? name}) =>
      DeveloperMessage(content: content, name: name);

  /// Creates a user message with text or multipart content.
  ///
  /// The [content] can be:
  /// - A [String] for simple text messages
  /// - A [List<ContentPart>] for multimodal messages
  /// - A [UserMessageContent] for type-safe content
  static ChatMessage user(Object content, {String? name}) {
    final messageContent = switch (content) {
      final String text => UserMessageContent.text(text),
      final List<ContentPart> parts => UserMessageContent.parts(parts),
      final UserMessageContent c => c,
      _ => throw ArgumentError.value(
        content,
        'content',
        'Must be String, List<ContentPart>, or UserMessageContent',
      ),
    };
    return UserMessage(content: messageContent, name: name);
  }

  /// Creates an assistant message.
  static ChatMessage assistant({
    String? content,
    String? name,
    String? refusal,
    FunctionCall? functionCall,
    List<ToolCall>? toolCalls,
    ChatAudio? audio,
  }) => AssistantMessage(
    content: content,
    name: name,
    refusal: refusal,
    functionCall: functionCall,
    toolCalls: toolCalls,
    audio: audio,
  );

  /// Creates a tool message with the result of a tool call.
  static ChatMessage tool({
    required String toolCallId,
    required String content,
  }) => ToolMessage(toolCallId: toolCallId, content: content);

  /// The role of the message author.
  String get role;

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// A system message that sets behavior and context.
///
/// System messages help set the behavior of the assistant. For example,
/// you can modify the personality or provide specific instructions.
///
/// ## Example
///
/// ```dart
/// final message = ChatMessage.system(
///   'You are a helpful assistant that speaks like a pirate.',
/// );
/// ```
@immutable
class SystemMessage extends ChatMessage {
  /// Creates a [SystemMessage].
  const SystemMessage({required this.content, this.name}) : parts = null;
  const SystemMessage._({
    required this.parts,
    required this.content,
    this.name,
  });

  /// Text parts in their original order, or null for a string message.
  final List<TextContentPart>? parts;

  /// Constructs a multipart message while retaining the plain text view.
  factory SystemMessage.parts(
    Iterable<TextContentPart> values, {
    String? name,
  }) {
    final parts = List<TextContentPart>.unmodifiable(values);
    if (parts.isEmpty) {
      throw const FormatException('SystemMessage.content: empty array');
    }
    return SystemMessage._(
      parts: parts,
      content: parts.map((p) => p.text).join(),
      name: name,
    );
  }

  /// Creates a [SystemMessage] from JSON.
  factory SystemMessage.fromJson(Map<String, dynamic> json) {
    if (json['content'] is List) {
      return SystemMessage.parts(
        responseRows(json['content'], 'SystemMessage.content', (row) {
          requireJsonType(row, 'text', 'SystemMessage.content');
          return TextContentPart.fromJson(row);
        }),
        name: json['name'] as String?,
      );
    }
    return SystemMessage(
      content: requireJsonString(json['content'], 'SystemMessage.content'),
      name: json['name'] as String?,
    );
  }

  /// The content of the system message.
  final String content;

  /// An optional name for the participant.
  final String? name;

  @override
  String get role => 'system';

  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    'content': parts?.map((p) => p.toJson()).toList() ?? content,
    if (name != null) 'name': name,
  };

  /// Creates a copy with the given fields replaced.
  SystemMessage copyWith({String? content, Object? name = unsetCopyWithValue}) {
    return SystemMessage._(
      parts: content == null ? parts : null,
      content: content ?? this.content,
      name: name == unsetCopyWithValue ? this.name : name as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemMessage &&
          runtimeType == other.runtimeType &&
          listsEqual(parts, other.parts) &&
          content == other.content &&
          name == other.name;

  @override
  int get hashCode => Object.hash(content, name, listHash(parts));

  @override
  String toString() =>
      'ChatMessage.system(content: ${_textSummary(content)}, name: [redacted])';
}

/// A developer message for multi-turn developer instructions.
///
/// Developer messages are similar to system messages but can appear
/// anywhere in the conversation to provide ongoing instructions.
@immutable
class DeveloperMessage extends ChatMessage {
  /// Creates a [DeveloperMessage].
  const DeveloperMessage({required this.content, this.name}) : parts = null;
  const DeveloperMessage._({
    required this.parts,
    required this.content,
    this.name,
  });

  /// Text parts in their original order, or null for a string message.
  final List<TextContentPart>? parts;

  /// Constructs a multipart message while retaining the plain text view.
  factory DeveloperMessage.parts(
    Iterable<TextContentPart> values, {
    String? name,
  }) {
    final parts = List<TextContentPart>.unmodifiable(values);
    if (parts.isEmpty) {
      throw const FormatException('DeveloperMessage.content: empty array');
    }
    return DeveloperMessage._(
      parts: parts,
      content: parts.map((p) => p.text).join(),
      name: name,
    );
  }

  /// Creates a [DeveloperMessage] from JSON.
  factory DeveloperMessage.fromJson(Map<String, dynamic> json) {
    if (json['content'] is List) {
      return DeveloperMessage.parts(
        responseRows(json['content'], 'DeveloperMessage.content', (row) {
          requireJsonType(row, 'text', 'DeveloperMessage.content');
          return TextContentPart.fromJson(row);
        }),
        name: json['name'] as String?,
      );
    }
    return DeveloperMessage(
      content: requireJsonString(json['content'], 'DeveloperMessage.content'),
      name: json['name'] as String?,
    );
  }

  /// The content of the developer message.
  final String content;

  /// An optional name for the participant.
  final String? name;

  @override
  String get role => 'developer';

  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    'content': parts?.map((p) => p.toJson()).toList() ?? content,
    if (name != null) 'name': name,
  };

  /// Creates a copy with the given fields replaced.
  DeveloperMessage copyWith({
    String? content,
    Object? name = unsetCopyWithValue,
  }) {
    return DeveloperMessage._(
      parts: content == null ? parts : null,
      content: content ?? this.content,
      name: name == unsetCopyWithValue ? this.name : name as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeveloperMessage &&
          runtimeType == other.runtimeType &&
          listsEqual(parts, other.parts) &&
          content == other.content &&
          name == other.name;

  @override
  int get hashCode => Object.hash(content, name, listHash(parts));

  @override
  String toString() =>
      'ChatMessage.developer(content: ${_textSummary(content)}, name: [redacted])';
}

/// A user message containing text, images, or audio.
///
/// User messages can contain:
/// - Simple text (as [UserTextContent])
/// - Multiple content parts (as [UserPartsContent])
///
/// ## Examples
///
/// ```dart
/// // Simple text message
/// final textMessage = ChatMessage.user('Hello!');
///
/// // Multimodal message with image
/// final imageMessage = ChatMessage.user([
///   ContentPart.text('What is in this image?'),
///   ContentPart.imageUrl('https://example.com/image.jpg'),
/// ]);
/// ```
@immutable
class UserMessage extends ChatMessage {
  /// Creates a [UserMessage].
  const UserMessage({required this.content, this.name});

  /// Creates a [UserMessage] from JSON.
  factory UserMessage.fromJson(Map<String, dynamic> json) {
    return UserMessage(
      content: UserMessageContent.fromJson(json['content'] as Object),
      name: json['name'] as String?,
    );
  }

  /// The content of the user message.
  final UserMessageContent content;

  /// An optional name for the participant.
  final String? name;

  /// Gets the text content if this is a simple text message.
  String? get text => switch (content) {
    UserTextContent(:final text) => text,
    UserPartsContent() => null,
  };

  /// Gets the content parts if this is a multimodal message.
  List<ContentPart>? get parts => switch (content) {
    UserTextContent() => null,
    UserPartsContent(:final parts) => parts,
  };

  @override
  String get role => 'user';

  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    'content': content.toJson(),
    if (name != null) 'name': name,
  };

  /// Creates a copy with the given fields replaced.
  UserMessage copyWith({
    UserMessageContent? content,
    Object? name = unsetCopyWithValue,
  }) {
    return UserMessage(
      content: content ?? this.content,
      name: name == unsetCopyWithValue ? this.name : name as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserMessage &&
          runtimeType == other.runtimeType &&
          content == other.content &&
          name == other.name;

  @override
  int get hashCode => Object.hash(content, name);

  @override
  String toString() => switch (content) {
    UserTextContent(:final text) =>
      'ChatMessage.user(content: $text, name: $name)',
    UserPartsContent(:final parts) =>
      'ChatMessage.user(content: [${parts.length} parts], name: $name)',
  };
}

/// An assistant message containing a response or tool calls.
///
/// Assistant messages represent responses from the model. They can contain:
/// - Text content
/// - Tool/function calls
/// - A refusal message
/// - Complete audio or an audio reference for conversation replay
/// - Reasoning content (for models that support reasoning like DeepSeek R1)
///
/// ## Example
///
/// ```dart
/// final message = ChatMessage.assistant(
///   content: 'The weather in San Francisco is sunny.',
/// );
/// ```
@immutable
class AssistantMessage extends ChatMessage {
  /// Creates an [AssistantMessage].
  const AssistantMessage({
    this.functionCall,
    this.content,
    this.name,
    this.refusal,
    this.toolCalls,
    this.reasoningContent,
    this.reasoning,
    this.reasoningDetails,
    this.audio,
    this.annotations,
  }) : parts = null,
       _annotationFallback = const {};

  const AssistantMessage._({
    required this._annotationFallback,
    this.parts,
    this.functionCall,
    this.content,
    this.name,
    this.refusal,
    this.toolCalls,
    this.reasoningContent,
    this.reasoning,
    this.reasoningDetails,
    this.audio,
    this.annotations,
  });

  /// Creates an [AssistantMessage] from JSON.
  factory AssistantMessage.fromJson(Map<String, dynamic> json) {
    return AssistantMessage._fromJson(json, response: false);
  }

  /// Creates a response message, requiring complete audio when supplied.
  ///
  /// An absent or null audio member is accepted. A nonnull response audio
  /// object must contain id, data, transcript, and expiry.
  factory AssistantMessage.fromResponseJson(Map<String, dynamic> json) {
    return AssistantMessage._fromJson(json, response: true);
  }

  factory AssistantMessage._fromJson(
    Map<String, dynamic> json, {
    required bool response,
  }) {
    ChatAudio? audio;
    if (json['audio'] != null) {
      final raw = requireJsonObject(json['audio'], 'AssistantMessage.audio');
      try {
        audio = response
            ? ChatCompletionAudio.fromJson(raw)
            : ChatAudio.fromJson(raw);
      } on FormatException catch (error) {
        throw FormatException('AssistantMessage.audio: ${error.message}');
      }
    }
    final parts = json['content'] is List
        ? _assistantParts(
            responseRows(
              json['content'],
              'AssistantMessage.content',
              ContentPart.fromJson,
            ),
          )
        : null;
    final annotations = readChatAnnotations(json['annotations']);
    return AssistantMessage._(
      annotationFallback: annotations.fallback,
      parts: parts,
      content: parts == null
          ? optionalJsonString(
              json,
              'content',
              'AssistantMessage',
              nullable: true,
            )
          : _partsText(parts),
      functionCall: json['function_call'] == null
          ? null
          : _legacyCall(json['function_call']),
      name: json['name'] as String?,
      refusal: json['refusal'] as String?,
      toolCalls: (json['tool_calls'] as List<dynamic>?)
          ?.map((e) => ToolCall.fromJson(e as Map<String, dynamic>))
          .toList(),
      audio: audio,
      annotations: annotations.typed,
      // Reasoning fields for OpenRouter/DeepSeek compatibility
      reasoningContent: json['reasoning_content'] as String?,
      reasoning: json['reasoning'] as String?,
      reasoningDetails: (json['reasoning_details'] as List<dynamic>?)
          ?.map((e) => ReasoningDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// The text content of the assistant message.
  final String? content;

  /// Original text parts or a single refusal for an array message.
  final List<ContentPart>? parts;

  /// Legacy function call. Prefer [toolCalls] for new requests.
  final FunctionCall? functionCall;

  /// Constructs a multipart assistant message.
  factory AssistantMessage.parts(Iterable<ContentPart> values, {String? name}) {
    final parts = _assistantParts(values);
    return AssistantMessage._(
      annotationFallback: const {},
      parts: parts,
      content: _partsText(parts),
      name: name,
    );
  }
  static List<ContentPart> _assistantParts(Iterable<ContentPart> values) {
    final parts = List<ContentPart>.unmodifiable(values);
    if (parts.isEmpty ||
        !(parts.every((p) => p is TextContentPart) ||
            parts.length == 1 && parts.single is RefusalContentPart)) {
      throw const FormatException(
        'AssistantMessage.content expects text parts or one refusal',
      );
    }
    return parts;
  }

  static String? _partsText(List<ContentPart> parts) =>
      parts.first is RefusalContentPart
      ? null
      : parts.cast<TextContentPart>().map((p) => p.text).join();
  Object? get _wireContent => parts?.map((p) => p.toJson()).toList() ?? content;

  /// An optional name for the participant.
  final String? name;

  /// The refusal message if the model declined to respond.
  final String? refusal;

  /// The tool calls made by the assistant.
  final List<ToolCall>? toolCalls;

  /// **DeepSeek R1 / vLLM only.** The reasoning content from the model.
  ///
  /// Not part of the official OpenAI API. This field contains the model's
  /// internal reasoning process when using models that support it.
  final String? reasoningContent;

  /// **OpenRouter only.** The reasoning summary from the model.
  ///
  /// Not part of the official OpenAI API. This is a simplified version of
  /// the reasoning returned by OpenRouter.
  final String? reasoning;

  /// **OpenRouter only.** Detailed reasoning information.
  ///
  /// Not part of the official OpenAI API. Contains structured reasoning
  /// details including summaries, text, and encrypted data.
  final List<ReasoningDetail>? reasoningDetails;

  /// Complete generated audio or an ID-only reference for later replay.
  ///
  /// Response parsing requires [ChatCompletionAudio]. Request serialization
  /// sends only the identifier, including when complete audio is supplied.
  final ChatAudio? audio;

  final Map<String, dynamic> _annotationFallback;

  /// Object annotations in wire order. See [rawAnnotations] for other shapes.
  final List<Map<String, dynamic>>? annotations;

  /// Original annotation value, including any non-object members.
  Object? get rawAnnotations =>
      _annotationFallback['annotations'] ?? annotations;

  /// Whether this message contains tool calls.
  bool get hasToolCalls => toolCalls != null && toolCalls!.isNotEmpty;

  /// Whether the model refused to respond.
  bool get isRefusal => refusal != null || parts?.first is RefusalContentPart;

  /// Whether this message contains reasoning content.
  bool get hasReasoningContent =>
      reasoningContent != null || reasoning != null || reasoningDetails != null;

  @override
  String get role => 'assistant';

  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    if (parts != null || content != null) 'content': _wireContent,
    'function_call': ?functionCall?.toJson(),
    if (name != null) 'name': name,
    if (refusal != null) 'refusal': refusal,
    if (toolCalls != null)
      'tool_calls': toolCalls!.map((tc) => tc.toJson()).toList(),
    // Include reasoning fields in toJson for serialization/debugging
    if (reasoningContent != null) 'reasoning_content': reasoningContent,
    if (reasoning != null) 'reasoning': reasoning,
    if (reasoningDetails != null)
      'reasoning_details': reasoningDetails!.map((rd) => rd.toJson()).toList(),
    if (audio != null) 'audio': audio!.toJson(),
  };

  /// Converts a response message, always emitting its required nullable content.
  ///
  /// Other optional members keep the same omission/provider behavior as [toJson].
  Map<String, dynamic> toResponseJson() => {
    ...toJson(),
    'content': _wireContent,
    if (rawAnnotations != null) 'annotations': rawAnnotations,
  };

  /// Converts to JSON for sending back to the API.
  ///
  /// **IMPORTANT:** This method excludes reasoning fields that would cause
  /// 400 errors when sent back to some providers. Use this instead of
  /// [toJson] when sending messages back to the API.
  Map<String, dynamic> toApiJson() => {
    'role': role,
    if (parts != null || content != null) 'content': _wireContent,
    'function_call': ?functionCall?.toJson(),
    if (name != null) 'name': name,
    if (refusal != null) 'refusal': refusal,
    if (toolCalls != null)
      'tool_calls': toolCalls!.map((tc) => tc.toJson()).toList(),
    if (audio != null) 'audio': {'id': audio!.id},
    // NOTE: reasoning fields intentionally excluded for API compatibility
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssistantMessage &&
          runtimeType == other.runtimeType &&
          listsEqual(parts, other.parts) &&
          functionCall == other.functionCall &&
          content == other.content &&
          name == other.name &&
          refusal == other.refusal &&
          listsEqual(toolCalls, other.toolCalls) &&
          reasoningContent == other.reasoningContent &&
          reasoning == other.reasoning &&
          listsEqual(reasoningDetails, other.reasoningDetails) &&
          mapsDeepEqual(_annotationFallback, other._annotationFallback) &&
          listOfMapsDeepEqual(annotations, other.annotations) &&
          audio == other.audio;

  @override
  int get hashCode => Object.hash(
    listHash(parts),
    functionCall,
    content,
    name,
    refusal,
    listHash(toolCalls),
    reasoningContent,
    reasoning,
    listHash(reasoningDetails),
    mapDeepHashCode(_annotationFallback),
    listOfMapsHashCode(annotations),
    audio,
  );

  /// Creates a copy with the given fields replaced.
  AssistantMessage copyWith({
    Object? functionCall = unsetCopyWithValue,
    Object? content = unsetCopyWithValue,
    Object? name = unsetCopyWithValue,
    Object? refusal = unsetCopyWithValue,
    Object? toolCalls = unsetCopyWithValue,
    Object? reasoningContent = unsetCopyWithValue,
    Object? reasoning = unsetCopyWithValue,
    Object? reasoningDetails = unsetCopyWithValue,
    Object? audio = unsetCopyWithValue,
    Object? annotations = unsetCopyWithValue,
  }) {
    return AssistantMessage._(
      annotationFallback: identical(annotations, unsetCopyWithValue)
          ? _annotationFallback
          : const {},
      parts: content == unsetCopyWithValue ? parts : null,
      functionCall: functionCall == unsetCopyWithValue
          ? this.functionCall
          : functionCall as FunctionCall?,
      content: content == unsetCopyWithValue
          ? this.content
          : content as String?,
      name: name == unsetCopyWithValue ? this.name : name as String?,
      refusal: refusal == unsetCopyWithValue
          ? this.refusal
          : refusal as String?,
      toolCalls: toolCalls == unsetCopyWithValue
          ? this.toolCalls
          : toolCalls == null
          ? null
          : List<ToolCall>.from(toolCalls as List),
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
      audio: audio == unsetCopyWithValue ? this.audio : audio as ChatAudio?,
    );
  }

  @override
  String toString() =>
      'ChatMessage.assistant(content: ${_textSummary(content)}, '
      'name: ${name == null ? 'null' : '[REDACTED]'}, '
      'refusal: ${_textSummary(refusal)}, '
      'toolCalls: ${_listSummary(toolCalls)}, '
      'reasoningContent: ${_textSummary(reasoningContent)}, '
      'reasoning: ${_textSummary(reasoning)}, '
      'reasoningDetails: ${_listSummary(reasoningDetails)}, audio: $audio)';
}

String _textSummary(String? value) =>
    value == null ? 'null' : '${value.length} chars';

String _listSummary(List<Object?>? value) =>
    value == null ? 'null' : '${value.length} items';

/// A tool message containing the result of a tool call.
///
/// Tool messages are used to provide the results of function/tool calls
/// back to the model so it can continue generating.
///
/// ## Example
///
/// ```dart
/// final message = ChatMessage.tool(
///   toolCallId: 'call_abc123',
///   content: '{"temperature": 72, "condition": "sunny"}',
/// );
/// ```
@immutable
class ToolMessage extends ChatMessage {
  /// Creates a [ToolMessage].
  const ToolMessage({required this.toolCallId, required this.content})
    : parts = null;
  const ToolMessage._({
    required this.parts,
    required this.toolCallId,
    required this.content,
  });

  /// Text parts in their original order, or null for a string message.
  final List<TextContentPart>? parts;

  /// Constructs a multipart message while retaining the plain text view.
  factory ToolMessage.parts(
    Iterable<TextContentPart> values, {
    required String toolCallId,
  }) {
    final parts = List<TextContentPart>.unmodifiable(values);
    if (parts.isEmpty) {
      throw const FormatException('ToolMessage.content: empty array');
    }
    return ToolMessage._(
      parts: parts,
      content: parts.map((p) => p.text).join(),
      toolCallId: toolCallId,
    );
  }

  /// Creates a [ToolMessage] from JSON.
  factory ToolMessage.fromJson(Map<String, dynamic> json) {
    if (json['content'] is List) {
      return ToolMessage.parts(
        responseRows(json['content'], 'ToolMessage.content', (row) {
          requireJsonType(row, 'text', 'ToolMessage.content');
          return TextContentPart.fromJson(row);
        }),
        toolCallId: requireJsonString(
          json['tool_call_id'],
          'ToolMessage.tool_call_id',
        ),
      );
    }
    return ToolMessage(
      toolCallId: json['tool_call_id'] as String,
      content: requireJsonString(json['content'], 'ToolMessage.content'),
    );
  }

  /// The ID of the tool call this message is responding to.
  final String toolCallId;

  /// The content of the tool response (typically JSON).
  final String content;

  @override
  String get role => 'tool';

  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    'tool_call_id': toolCallId,
    'content': parts?.map((p) => p.toJson()).toList() ?? content,
  };

  /// Creates a copy with the given fields replaced.
  ToolMessage copyWith({String? toolCallId, String? content}) {
    return ToolMessage._(
      parts: content == null ? parts : null,
      toolCallId: toolCallId ?? this.toolCallId,
      content: content ?? this.content,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ToolMessage &&
          runtimeType == other.runtimeType &&
          listsEqual(parts, other.parts) &&
          toolCallId == other.toolCallId &&
          content == other.content;

  @override
  int get hashCode => Object.hash(toolCallId, content, listHash(parts));

  @override
  String toString() =>
      'ChatMessage.tool(toolCallId: [redacted], content: ${_textSummary(content)})';
}

/// A historical function result. Prefer a tool message for new requests.
final class LegacyFunctionMessage extends ChatMessage {
  /// Creates a legacy function result.
  const LegacyFunctionMessage({
    this.additionalProperties = const {},
    required this.name,
    required this.content,
  });

  /// Reads a stored function message.
  factory LegacyFunctionMessage.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('role') && json['role'] != 'function') {
      throw const FormatException(
        'LegacyFunctionMessage.role must be function',
      );
    }
    if (!json.containsKey('content')) {
      throw const FormatException('LegacyFunctionMessage.content is required');
    }
    return LegacyFunctionMessage(
      additionalProperties: freezeJsonObject(
        {
          ...json,
        }..removeWhere((k, _) => const {'role', 'name', 'content'}.contains(k)),
      ),
      name: requireJsonString(json['name'], 'LegacyFunctionMessage.name'),
      content: optionalJsonString(
        json,
        'content',
        'LegacyFunctionMessage',
        nullable: true,
      ),
    );
  }

  /// Function name.
  final String name;

  /// Nullable function result.
  final String? content;
  @override
  String get role => 'function';
  @override
  Map<String, dynamic> toJson() => {
    'role': role,
    'name': name,
    'content': content,
  };
  @override
  bool operator ==(Object other) =>
      other is LegacyFunctionMessage &&
      name == other.name &&
      content == other.content;
  @override
  int get hashCode => Object.hash(name, content);

  /// Stored fields excluded from the request projection.
  final Map<String, dynamic> additionalProperties;

  /// Replays the complete historical message.
  Map<String, dynamic> toResponseJson() => {
    ...additionalProperties,
    ...toJson(),
  };

  /// Explicit null keeps the required content key with a null result.
  LegacyFunctionMessage copyWith({
    String? name,
    Object? content = unsetCopyWithValue,
  }) => LegacyFunctionMessage(
    name: name ?? this.name,
    content: identical(content, unsetCopyWithValue)
        ? this.content
        : content as String?,
    additionalProperties: freezeJsonObject(additionalProperties),
  );
}

FunctionCall _legacyCall(Object? value) {
  const path = 'AssistantMessage.function_call';
  final call = requireJsonObject(value, path);
  requireJsonString(call['name'], '$path.name');
  if (call['arguments'] is! String &&
      call['arguments'] is! Map<String, dynamic>) {
    throw const FormatException('$path.arguments: expected string or object');
  }
  return FunctionCall.fromJson(call);
}
