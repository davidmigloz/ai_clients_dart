import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A thread item in a ChatKit thread.
///
/// Thread items represent messages, tool calls, and other content
/// within a conversation thread.
///
/// ## Example
///
/// ```dart
/// final items = await client.chatkit.threads.items.list('thread-abc123');
/// for (final item in items.data) {
///   print('${item.type}: ${item.id}');
/// }
/// ```
@immutable
class ThreadItem {
  /// Creates a [ThreadItem].
  const ThreadItem({required this.id, required this.type, required this.json});

  /// Creates a [ThreadItem] from JSON.
  factory ThreadItem.fromJson(Map<String, dynamic> json) {
    final data = freezeFiniteJsonObject(json, 'ChatKit item');
    final id = requireJsonString(data['id'], 'id');
    final type = requireJsonString(data['type'], 'type');
    if (data.containsKey('object') && data['object'] != 'chatkit.thread_item') {
      throw const FormatException('Invalid ChatKit thread item');
    }
    if (type.startsWith('chatkit.') &&
        const {
          'chatkit.user_message',
          'chatkit.assistant_message',
          'chatkit.widget',
          'chatkit.client_tool_call',
          'chatkit.task',
          'chatkit.task_group',
        }.contains(type)) {
      requireJsonString(data['thread_id'], 'thread_id');
      requireJsonInt(data['created_at'], 'created_at');
      if (data['object'] != 'chatkit.thread_item') {
        throw const FormatException('Missing ChatKit thread item tag');
      }
      return switch (type) {
        'chatkit.user_message' => ChatkitUserMessage._(id, type, data),
        'chatkit.assistant_message' => ChatkitAssistantMessage._(
          id,
          type,
          data,
        ),
        'chatkit.widget' => ChatkitWidget._(id, type, data),
        'chatkit.client_tool_call' => ChatkitClientToolCall._(id, type, data),
        'chatkit.task' => ChatkitTask._(id, type, data),
        _ => ChatkitTaskGroup._(id, type, data),
      };
    }
    return ThreadItem(id: id, type: type, json: data);
  }

  /// Parent thread, when present in historical records.
  String? get threadId =>
      json['thread_id'] is String ? json['thread_id'] as String : null;

  /// Creation time in Unix seconds.
  int? get createdAt =>
      json['created_at'] is int ? json['created_at'] as int : null;

  /// The item identifier.
  final String id;

  /// The original type, including the chatkit. prefix when present.
  final String type;

  /// The raw JSON data for the item.
  final Map<String, dynamic> json;

  /// Whether this is a user message.
  bool get isUserMessage =>
      type == 'user_message' || type == 'chatkit.user_message';

  /// Whether this is an assistant message.
  bool get isAssistantMessage =>
      type == 'assistant_message' || type == 'chatkit.assistant_message';

  /// Whether this is a widget message.
  bool get isWidgetMessage =>
      type == 'widget_message' || type == 'chatkit.widget';

  /// Whether this is a client tool call.
  bool get isClientToolCall =>
      type == 'client_tool_call' || type == 'chatkit.client_tool_call';

  /// Whether this is a task.
  bool get isTask => type == 'task' || type == 'chatkit.task';

  /// Whether this is a task group.
  bool get isTaskGroup => type == 'task_group' || type == 'chatkit.task_group';

  /// Converts to JSON.
  Map<String, dynamic> toJson() => json;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ThreadItem(id: $id, type: $type)';
}

/// A list of thread items.
@immutable
class ThreadItemList {
  /// Creates a [ThreadItemList].
  const ThreadItemList({
    this.additionalProperties = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ThreadItemList] from JSON.
  factory ThreadItemList.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'list') {
      throw const FormatException('Invalid ChatKit object');
    }
    if (!json.containsKey('first_id') || !json.containsKey('last_id')) {
      throw const FormatException('Incomplete ThreadItemList');
    }
    return ThreadItemList(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
            'object',
            'data',
            'first_id',
            'last_id',
            'has_more',
          }.contains(e.key))
            e.key: e.value,
      }),
      object: json['object'] as String? ?? 'list',
      data: responseRows(
        json['data'],
        'ThreadItemList.data',
        ThreadItem.fromJson,
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'ThreadItemList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'ThreadItemList',
        nullable: true,
      ),
      hasMore: responseHasMore(json, 'ThreadItemList'),
    );
  }

  /// The object type, which is always `list`.
  final String object;

  /// The list of thread items.
  final List<ThreadItem> data;

  /// The ID of the first item in the list.
  final String? firstId;

  /// The ID of the last item in the list.
  final String? lastId;

  /// Whether there are more items available.
  final bool hasMore;

  /// Whether the list is empty.
  bool get isEmpty => data.isEmpty;

  /// Whether the list is not empty.
  bool get isNotEmpty => data.isNotEmpty;

  /// The number of items.
  int get length => data.length;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'object': object,
    'data': data.map((i) => i.toJson()).toList(),
    'first_id': firstId,
    'last_id': lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThreadItemList &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          firstId == other.firstId &&
          lastId == other.lastId &&
          hasMore == other.hasMore &&
          listsEqual(data, other.data);

  @override
  int get hashCode =>
      Object.hash(object, firstId, lastId, hasMore, Object.hashAll(data));

  @override
  String toString() => 'ThreadItemList(${data.length} items)';

  /// Copies this value, retaining fields that are omitted.
  ThreadItemList copyWith({
    List<ThreadItem>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) {
    final copy = ThreadItemList(
      object: object,
      data: List.unmodifiable(data ?? this.data),
      firstId: identical(firstId, unsetCopyWithValue)
          ? this.firstId
          : firstId as String?,
      lastId: identical(lastId, unsetCopyWithValue)
          ? this.lastId
          : lastId as String?,
      hasMore: hasMore ?? this.hasMore,
      additionalProperties: freezeJsonObject(additionalProperties),
    );
    validateResponseCursor(
      copy.lastId,
      'ThreadItemList.last_id',
      more: copy.hasMore,
    );
    return copy;
  }
}

typedef _Json = Map<String, dynamic>;

String _text(_Json data, String key) => requireJsonString(data[key], key);
String? _nullable(_Json data, String key) {
  if (!data.containsKey(key)) throw FormatException('Missing ChatKit $key');
  return data[key] == null ? null : _text(data, key);
}

String _kind(_Json data, String key, Set<String> choices) {
  final value = _text(data, key);
  if (!choices.contains(value)) throw FormatException('Invalid ChatKit $key');
  return value;
}

List<T> _list<T>(_Json data, String key, T Function(_Json) decode) {
  final values = data[key];
  if (values is! List) throw FormatException('Invalid ChatKit $key');
  return List.unmodifiable(
    values.map((Object? item) => decode(requireJsonObject(item, key))),
  );
}

/// User-authored text or quoted text.
typedef ChatkitInputText = ({String type, String text});

/// File or image reference attached to a message.
typedef ChatkitAttachment = ({
  String type,
  String id,
  String name,
  String mimeType,
  String? previewUrl,
});

/// Per-message inference preferences.
typedef ChatkitInferenceOptions = ({String? model, String? toolId});

/// A message sent by a user, including any quoted text and uploaded files.
final class ChatkitUserMessage extends ThreadItem {
  ChatkitUserMessage._(String id, String type, _Json data)
    : content = _list(
        data,
        'content',
        (p) => (
          type: _kind(p, 'type', {'input_text', 'quoted_text'}),
          text: _text(p, 'text'),
        ),
      ),
      attachments = _list(
        data,
        'attachments',
        (p) => (
          type: _kind(p, 'type', {'image', 'file'}),
          id: _text(p, 'id'),
          name: _text(p, 'name'),
          mimeType: _text(p, 'mime_type'),
          previewUrl: _nullable(p, 'preview_url'),
        ),
      ),
      inferenceOptions = _options(data),
      super(id: id, type: type, json: data);
  static ChatkitInferenceOptions? _options(_Json data) {
    if (!data.containsKey('inference_options')) {
      throw const FormatException('Missing inference options');
    }
    if (data['inference_options'] == null) return null;
    final opts = requireJsonObject(
      data['inference_options'],
      'inference_options',
    );
    if (!opts.containsKey('tool_choice')) {
      throw const FormatException('Missing tool choice');
    }
    return (
      model: _nullable(opts, 'model'),
      toolId: opts['tool_choice'] == null
          ? null
          : _text(requireJsonObject(opts['tool_choice'], 'tool_choice'), 'id'),
    );
  }

  /// Input text in order.
  final List<ChatkitInputText> content;

  /// Files and images.
  final List<ChatkitAttachment> attachments;

  /// Message-specific model and tool preferences.
  final ChatkitInferenceOptions? inferenceOptions;
}

/// A source cited in an assistant answer.
typedef ChatkitAnnotation = ({String type, String? filename, String? url});

/// One annotated assistant text block.
typedef ChatkitOutputText = ({
  String text,
  List<ChatkitAnnotation> annotations,
});

/// A ChatKit assistant reply.
final class ChatkitAssistantMessage extends ThreadItem {
  ChatkitAssistantMessage._(String id, String type, _Json data)
    : content = _list(data, 'content', (p) {
        requireJsonType(p, 'output_text', 'content');
        return (
          text: _text(p, 'text'),
          annotations: _list<ChatkitAnnotation>(p, 'annotations', (a) {
            final kind = _kind(a, 'type', {'url', 'file'});
            final source = requireJsonObject(a['source'], 'source');
            requireJsonType(source, kind, 'source');
            return (
              type: kind,
              filename: kind == 'file' ? _text(source, 'filename') : null,
              url: kind == 'url' ? _text(source, 'url') : null,
            );
          }),
        );
      }),
      super(id: id, type: type, json: data);

  /// Text and associated sources.
  final List<ChatkitOutputText> content;
}

/// A serialized widget returned by the workflow.
final class ChatkitWidget extends ThreadItem {
  ChatkitWidget._(String id, String type, _Json data)
    : widget = _text(data, 'widget'),
      super(id: id, type: type, json: data);

  /// Original widget definition.
  final String widget;
}

/// A client-side tool invocation.
final class ChatkitClientToolCall extends ThreadItem {
  ChatkitClientToolCall._(String id, String type, _Json data)
    : status = _kind(data, 'status', {'in_progress', 'completed'}),
      callId = _text(data, 'call_id'),
      name = _text(data, 'name'),
      arguments = _text(data, 'arguments'),
      output = _nullable(data, 'output'),
      super(id: id, type: type, json: data);

  /// Invocation state.
  final String status;

  /// Tool call identifier.
  final String callId;

  /// Name of the selected tool.
  final String name;

  /// Arguments as received, without execution.
  final String arguments;

  /// Result if available.
  final String? output;
}

/// A task description in a ChatKit thread.
typedef ChatkitTaskDescription = ({
  String type,
  String? heading,
  String? summary,
});
ChatkitTaskDescription _task(_Json data, String key) => (
  type: _kind(data, key, {'custom', 'thought'}),
  heading: _nullable(data, 'heading'),
  summary: _nullable(data, 'summary'),
);

/// A single workflow task.
final class ChatkitTask extends ThreadItem {
  ChatkitTask._(String id, String type, _Json data)
    : task = _task(data, 'task_type'),
      super(id: id, type: type, json: data);

  /// Task details.
  final ChatkitTaskDescription task;
}

/// A related group of workflow tasks.
final class ChatkitTaskGroup extends ThreadItem {
  ChatkitTaskGroup._(String id, String type, _Json data)
    : tasks = _list(data, 'tasks', (t) => _task(t, 'type')),
      super(id: id, type: type, json: data);

  /// Tasks in workflow order.
  final List<ChatkitTaskDescription> tasks;
}
