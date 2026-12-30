import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A ChatKit thread.
///
/// Represents a conversation thread in the ChatKit API.
///
/// ## Example
///
/// ```dart
/// final threads = await client.chatkit.threads.list();
/// for (final thread in threads.data) {
///   print('${thread.title ?? thread.id}: ${thread.status.type}');
/// }
/// ```
@immutable
class ChatkitThread {
  /// Creates a [ChatkitThread].
  const ChatkitThread({
    this.additionalProperties = const {},
    required this.id,
    required this.object,
    required this.createdAt,
    this.title,
    required this.status,
    required this.user,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatkitThread] from JSON.
  factory ChatkitThread.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'chatkit.thread') {
      throw const FormatException('Invalid ChatKit object');
    }
    if (!json.containsKey('title')) {
      throw const FormatException('Incomplete ChatkitThread');
    }
    return ChatkitThread(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'id',
                'object',
                'created_at',
                'title',
                'status',
                'user',
              }.contains(e.key) ||
              (e.key == 'title' && e.value is! String && e.value != null))
            e.key: e.value,
      }),
      id: requireJsonString(json['id'], 'ChatkitThread.id'),
      object: json['object'] as String? ?? 'chatkit.thread',
      createdAt: requireJsonInt(json['created_at'], 'ChatkitThread.created_at'),
      title: json['title'] is String ? json['title'] as String : null,
      status: ChatkitThreadStatus.fromJson(
        requireJsonObject(json['status'], 'ChatkitThread.status'),
      ),
      user: requireJsonString(json['user'], 'ChatkitThread.user'),
    );
  }

  /// Identifier of the thread.
  final String id;

  /// Type discriminator that is always `chatkit.thread`.
  final String object;

  /// Unix timestamp (in seconds) for when the thread was created.
  final int createdAt;

  /// Optional human-readable title for the thread.
  final String? title;

  /// Current status for the thread.
  final ChatkitThreadStatus status;

  /// Free-form string that identifies the end user who owns the thread.
  final String user;

  /// The creation time as a DateTime.
  DateTime get createdAtDateTime =>
      DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'id': id,
    'object': object,
    'created_at': createdAt,
    if (!additionalProperties.containsKey('title')) 'title': title,
    'status': status.toJson(),
    'user': user,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatkitThread &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ChatkitThread(id: $id)';

  /// Copies this value, retaining fields that are omitted.
  ChatkitThread copyWith({
    String? id,
    int? createdAt,
    Object? title = unsetCopyWithValue,
    ChatkitThreadStatus? status,
    String? user,
  }) => ChatkitThread(
    id: id ?? this.id,
    object: object,
    createdAt: createdAt ?? this.createdAt,
    title: identical(title, unsetCopyWithValue) ? this.title : title as String?,
    status: status ?? this.status,
    user: user ?? this.user,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if ((e.key != 'title' || identical(title, unsetCopyWithValue)) &&
            (e.key != 'status' || status == null))
          e.key: e.value,
    }),
  );
}

/// A list of ChatKit threads.
@immutable
class ChatkitThreadList {
  /// Creates a [ChatkitThreadList].
  const ChatkitThreadList({
    this.additionalProperties = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatkitThreadList] from JSON.
  factory ChatkitThreadList.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'list') {
      throw const FormatException('Invalid ChatKit object');
    }
    if (!json.containsKey('first_id') || !json.containsKey('last_id')) {
      throw const FormatException('Incomplete ChatkitThreadList');
    }
    return ChatkitThreadList(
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
        'ChatkitThreadList.data',
        ChatkitThread.fromJson,
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'ChatkitThreadList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'ChatkitThreadList',
        nullable: true,
      ),
      hasMore: responseHasMore(json, 'ChatkitThreadList'),
    );
  }

  /// The object type, which is always `list`.
  final String object;

  /// The list of threads.
  final List<ChatkitThread> data;

  /// The ID of the first thread in the list.
  final String? firstId;

  /// The ID of the last thread in the list.
  final String? lastId;

  /// Whether there are more threads available.
  final bool hasMore;

  /// Whether the list is empty.
  bool get isEmpty => data.isEmpty;

  /// Whether the list is not empty.
  bool get isNotEmpty => data.isNotEmpty;

  /// The number of threads.
  int get length => data.length;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'object': object,
    'data': data.map((t) => t.toJson()).toList(),
    'first_id': firstId,
    'last_id': lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatkitThreadList &&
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
  String toString() => 'ChatkitThreadList(${data.length} threads)';

  /// Copies this value, retaining fields that are omitted.
  ChatkitThreadList copyWith({
    List<ChatkitThread>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) {
    final copy = ChatkitThreadList(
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
      'ChatkitThreadList.last_id',
      more: copy.hasMore,
    );
    return copy;
  }
}

/// The response from deleting a ChatKit thread.
@immutable
class DeleteChatkitThreadResponse {
  /// Creates a [DeleteChatkitThreadResponse].
  const DeleteChatkitThreadResponse({
    this.additionalProperties = const {},
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [DeleteChatkitThreadResponse] from JSON.
  factory DeleteChatkitThreadResponse.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') &&
        json['object'] != 'chatkit.thread.deleted') {
      throw const FormatException('Invalid ChatKit object');
    }
    return DeleteChatkitThreadResponse(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'id', 'object', 'deleted'}.contains(e.key))
            e.key: e.value,
      }),
      id: requireJsonString(json['id'], 'DeleteChatkitThreadResponse.id'),
      object: json['object'] as String? ?? 'chatkit.thread.deleted',
      deleted: requireJsonBool(
        json['deleted'],
        'DeleteChatkitThreadResponse.deleted',
      ),
    );
  }

  /// The ID of the deleted thread.
  final String id;

  /// The object type.
  final String object;

  /// Whether the thread was successfully deleted.
  final bool deleted;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'id': id,
    'object': object,
    'deleted': deleted,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteChatkitThreadResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          deleted == other.deleted;

  @override
  int get hashCode => Object.hash(id, deleted);

  @override
  String toString() =>
      'DeleteChatkitThreadResponse(id: $id, deleted: $deleted)';

  /// Copies this value, retaining fields that are omitted.
  DeleteChatkitThreadResponse copyWith({String? id, bool? deleted}) =>
      DeleteChatkitThreadResponse(
        id: id ?? this.id,
        object: object,
        deleted: deleted ?? this.deleted,
        additionalProperties: freezeJsonObject(additionalProperties),
      );
}

/// Thread status.
@immutable
class ChatkitThreadStatus {
  /// Creates a [ChatkitThreadStatus].
  const ChatkitThreadStatus({
    this.additionalProperties = const {},
    required this.type,
    this.reason,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatkitThreadStatus] from JSON.
  factory ChatkitThreadStatus.fromJson(Map<String, dynamic> json) {
    if (const {'locked', 'closed'}.contains(json['type']) &&
        !json.containsKey('reason')) {
      throw const FormatException('Incomplete ChatkitThreadStatus');
    }
    return ChatkitThreadStatus(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'type', 'reason'}.contains(e.key) ||
              (e.key == 'reason' && e.value is! String))
            e.key: e.value,
      }),
      type: requireJsonString(json['type'], 'ChatkitThreadStatus.type'),
      reason: json['reason'] is String ? json['reason'] as String : null,
    );
  }

  /// Creates an active status.
  factory ChatkitThreadStatus.active() =>
      const ChatkitThreadStatus(type: 'active');

  /// Creates a locked status.
  factory ChatkitThreadStatus.locked({String? reason}) =>
      ChatkitThreadStatus(type: 'locked', reason: reason);

  /// Creates a closed status.
  factory ChatkitThreadStatus.closed({String? reason}) =>
      ChatkitThreadStatus(type: 'closed', reason: reason);

  /// The status type (active, locked, or closed).
  final String type;

  /// Optional reason for locked or closed status.
  final String? reason;

  /// Whether the thread is active.
  bool get isActive => type == 'active';

  /// Whether the thread is locked.
  bool get isLocked => type == 'locked';

  /// Whether the thread is closed.
  bool get isClosed => type == 'closed';

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'type': type,
    if (!additionalProperties.containsKey('reason') &&
        (type == 'closed' || type == 'locked' || reason != null))
      'reason': reason,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatkitThreadStatus &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          reason == other.reason;

  @override
  int get hashCode => Object.hash(type, reason);

  @override
  String toString() => 'ChatkitThreadStatus(type: $type)';

  /// Copies this value, retaining fields that are omitted.
  ChatkitThreadStatus copyWith({
    String? type,
    Object? reason = unsetCopyWithValue,
  }) => ChatkitThreadStatus(
    type: type ?? this.type,
    reason: identical(reason, unsetCopyWithValue)
        ? this.reason
        : reason as String?,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if (e.key != 'reason' || identical(reason, unsetCopyWithValue))
          e.key: e.value,
    }),
  );
}
