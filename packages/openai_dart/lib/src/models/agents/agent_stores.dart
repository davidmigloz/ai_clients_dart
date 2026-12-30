import '../common/copy_with_sentinel.dart';
import '../common/json_helpers.dart';
import 'agent_json_helpers.dart';

/// Write options for an Agent memory or history store.
final class AgentStoreRequest extends AgentJsonModel {
  /// Creates a store request. Omitted values remain unchanged on updates.
  AgentStoreRequest({this.name, Map<String, String>? metadata})
    : metadata = metadata == null ? null : Map.unmodifiable(metadata);

  /// Display name for the store.
  final String? name;

  /// Application-owned string metadata.
  final Map<String, String>? metadata;

  /// Reads the optional store fields.
  factory AgentStoreRequest.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const [
      'name',
      'metadata',
    ], 'AgentStoreRequest');
    return AgentStoreRequest(
      name: json.containsKey('name')
          ? requireAgentString(json['name'], 'AgentStoreRequest.name')
          : null,
      metadata: json.containsKey('metadata')
          ? requireAgentStringMap(
              json['metadata'],
              'AgentStoreRequest.metadata',
            )
          : null,
    );
  }

  @override
  void validate() {
    if (name case final value?) {
      validateAgentLength(value, 'AgentStoreRequest.name', max: 1048576);
    }
    if ((metadata?.length ?? 0) > 1024) {
      throw const FormatException(
        'Agent stores accept at most 1024 metadata keys',
      );
    }
    for (final entry in metadata?.entries ?? <MapEntry<String, String>>[]) {
      validateAgentLength(
        entry.key,
        'AgentStoreRequest metadata key',
        min: 1,
        max: 256,
      );
      validateAgentLength(
        entry.value,
        'AgentStoreRequest metadata value',
        max: 1048576,
      );
    }
  }

  @override
  Map<String, dynamic> toJson() => {'name': ?name, 'metadata': ?metadata};

  /// Copies this value, retaining fields that are omitted.
  AgentStoreRequest copyWith({
    Object? name = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
  }) => AgentStoreRequest(
    name: identical(name, unsetCopyWithValue) ? this.name : name as String?,
    metadata: identical(metadata, unsetCopyWithValue)
        ? this.metadata
        : copyMapValue<String>(metadata),
  );
}

/// A memory or history store associated with a project.
final class AgentStore extends AgentJsonModel {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a detached store record.
  AgentStore({
    this.rawJson = const {},
    required this.id,
    required this.createdAt,
    required this.name,
    required Map<String, String>? metadata,
  }) : metadata = metadata == null ? null : Map.unmodifiable(metadata);

  /// API store ID.
  final String id;

  /// Store creation time in Unix seconds.
  final int createdAt;

  /// Returned display name, if set.
  final String? name;

  /// Returned string metadata, if set.
  final Map<String, String>? metadata;

  /// Decodes store metadata.
  factory AgentStore.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('metadata')) {
      throw const FormatException('AgentStore.metadata is required');
    }
    return AgentStore(
      rawJson: freezeJsonObject(json),
      id: requireAgentString(json['id'], 'AgentStore.id'),
      createdAt: requireAgentInt(json['created_at'], 'AgentStore.created_at'),
      name: _requiredNullableString(json, 'name', 'AgentStore'),
      metadata: responseMetadata(json['metadata']),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'created_at': createdAt,
    'name': name,
    if (!rawJson.containsKey('metadata') || metadata != null)
      'metadata': metadata,
  };

  /// Copies this value, retaining fields that are omitted.
  AgentStore copyWith({
    String? id,
    int? createdAt,
    Object? name = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
  }) => AgentStore(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    name: identical(name, unsetCopyWithValue) ? this.name : name as String?,
    metadata: identical(metadata, unsetCopyWithValue)
        ? this.metadata
        : copyMapValue<String>(metadata),
    rawJson: freezeJsonObject({
      for (final e in rawJson.entries)
        if ((e.key != 'id' || id == null) &&
            (e.key != 'created_at' || createdAt == null) &&
            (e.key != 'name' || identical(name, unsetCopyWithValue)) &&
            (e.key != 'metadata' || identical(metadata, unsetCopyWithValue)))
          e.key: e.value,
    }),
  );
}

/// One store or history-session page.
final class AgentStorePage<T extends AgentJsonModel> extends AgentJsonModel {
  /// Creates a detached cursor page.
  AgentStorePage({
    this.rawJson = const {},
    required Iterable<T> data,
    required this.next,
    required this.hasMore,
  }) : data = List.unmodifiable(data) {
    validateResponseCursor(next, 'AgentStorePage.next', more: hasMore);
  }

  /// Original response fields, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Records in the page.
  final List<T> data;

  /// Token to supply as `page` for the next request.
  final String? next;

  /// Whether more pages are available.
  final bool hasMore;

  /// Parses the cursor page using the resource's item decoder.
  factory AgentStorePage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) read,
  ) {
    requireAgentTag(json, 'object', 'page', 'AgentStorePage');
    return AgentStorePage<T>(
      rawJson: freezeJsonObject(json),
      data: _readList(json['data'], 'AgentStorePage.data', read),
      next: _requiredNullableString(json, 'next', 'AgentStorePage'),
      hasMore: responseHasMore(json, 'AgentStorePage', cursor: 'next'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': 'page',
    'data': data.map((record) => record.toJson()).toList(),
    'next': next,
    'has_more': hasMore,
  };

  /// Copies this value, retaining fields that are omitted.
  AgentStorePage<T> copyWith({
    List<T>? data,
    Object? next = unsetCopyWithValue,
    bool? hasMore,
  }) => AgentStorePage<T>(
    data: data ?? this.data,
    next: identical(next, unsetCopyWithValue) ? this.next : next as String?,
    hasMore: hasMore ?? this.hasMore,
    rawJson: freezeJsonObject({
      for (final e in rawJson.entries)
        if ((e.key != 'data' || data == null) &&
            (e.key != 'next' || identical(next, unsetCopyWithValue)) &&
            (e.key != 'has_more' || hasMore == null))
          e.key: e.value,
    }),
  );
}

/// Result of deleting an Agent history store or memory note.
final class AgentStoreDeletion extends AgentJsonModel {
  /// Creates a deletion receipt.
  const AgentStoreDeletion({required this.id, required this.deleted});

  /// Resource ID.
  final String id;

  /// Whether the resource was deleted.
  final bool deleted;

  /// Reads a deletion receipt.
  factory AgentStoreDeletion.fromJson(Map<String, dynamic> json) =>
      AgentStoreDeletion(
        id: requireAgentString(json['id'], 'AgentStoreDeletion.id'),
        deleted: requireAgentBool(
          json['deleted'],
          'AgentStoreDeletion.deleted',
        ),
      );

  @override
  Map<String, dynamic> toJson() => {'id': id, 'deleted': deleted};

  /// Copies this value, retaining fields that are omitted.
  AgentStoreDeletion copyWith({String? id, bool? deleted}) =>
      AgentStoreDeletion(id: id ?? this.id, deleted: deleted ?? this.deleted);
}

/// The initial path and contents of a memory note.
final class CreateAgentMemoryNoteRequest extends AgentJsonModel {
  /// Creates a note on a memory store.
  const CreateAgentMemoryNoteRequest({
    required this.path,
    required this.content,
  });

  /// Logical note path within the store.
  final String path;

  /// Text content of the note.
  final String content;

  /// Reads the write fields for note creation.
  factory CreateAgentMemoryNoteRequest.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const [
      'path',
      'content',
    ], 'CreateAgentMemoryNoteRequest');
    return CreateAgentMemoryNoteRequest(
      path: requireAgentString(json['path'], 'Memory note.path'),
      content: requireAgentString(json['content'], 'Memory note.content'),
    );
  }

  @override
  void validate() {
    validateAgentLength(path, 'Memory note.path', max: 1048576);
    validateAgentLength(content, 'Memory note.content', max: 1048576);
  }

  @override
  Map<String, dynamic> toJson() => {'path': path, 'content': content};
}

/// Updates a note at a specific revision.
final class UpdateAgentMemoryNoteRequest extends AgentJsonModel {
  /// Creates an optimistic-concurrency update.
  const UpdateAgentMemoryNoteRequest({
    required this.content,
    required this.expectedRevision,
  });

  /// Replacement note contents.
  final String content;

  /// The revision read before editing.
  final int expectedRevision;

  /// Reads the write fields for note updates.
  factory UpdateAgentMemoryNoteRequest.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const [
      'content',
      'expected_revision',
    ], 'UpdateAgentMemoryNoteRequest');
    return UpdateAgentMemoryNoteRequest(
      content: requireAgentString(json['content'], 'Memory note.content'),
      expectedRevision: requireAgentInt(
        json['expected_revision'],
        'Memory note.expected_revision',
      ),
    );
  }

  @override
  void validate() {
    validateAgentLength(content, 'Memory note.content', max: 1048576);
    validateAgentInt(expectedRevision, 'Memory note.expected_revision', min: 0);
  }

  @override
  Map<String, dynamic> toJson() => {
    'content': content,
    'expected_revision': expectedRevision,
  };
}

/// The metadata returned for a note in list results.
class AgentMemoryNoteMetadata extends AgentJsonModel {
  /// Creates note metadata.
  const AgentMemoryNoteMetadata({
    required this.id,
    required this.path,
    required this.revision,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The note ID used to retrieve or change this note.
  final String id;

  /// Logical note path.
  final String path;

  /// Current revision for conditional update and deletion.
  final int revision;

  /// Creation time in Unix seconds.
  final int createdAt;

  /// Last update time in Unix seconds.
  final int updatedAt;

  /// Reads a record without its full contents.
  factory AgentMemoryNoteMetadata.fromJson(Map<String, dynamic> json) {
    final revision = requireAgentInt(json['revision'], 'Memory note.revision');
    validateAgentInt(revision, 'Memory note.revision', min: 0);
    return AgentMemoryNoteMetadata(
      id: requireAgentString(json['id'], 'Memory note.id'),
      path: requireAgentString(json['path'], 'Memory note.path'),
      revision: revision,
      createdAt: requireAgentInt(json['created_at'], 'Memory note.created_at'),
      updatedAt: requireAgentInt(json['updated_at'], 'Memory note.updated_at'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'path': path,
    'revision': revision,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

/// A memory note with its contents.
final class AgentMemoryNote extends AgentMemoryNoteMetadata {
  /// Creates a note with metadata and contents.
  const AgentMemoryNote({
    required super.id,
    required super.path,
    required super.revision,
    required super.createdAt,
    required super.updatedAt,
    required this.content,
  });

  /// Full note text.
  final String content;

  /// Reads a full note.
  factory AgentMemoryNote.fromJson(Map<String, dynamic> json) {
    final metadata = AgentMemoryNoteMetadata.fromJson(json);
    return AgentMemoryNote(
      id: metadata.id,
      path: metadata.path,
      revision: metadata.revision,
      createdAt: metadata.createdAt,
      updatedAt: metadata.updatedAt,
      content: requireAgentString(json['content'], 'Memory note.content'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {...super.toJson(), 'content': content};
}

/// One page of metadata for notes in a store.
final class AgentMemoryNoteList extends AgentJsonModel {
  /// Creates a detached note list.
  AgentMemoryNoteList({
    required Iterable<AgentMemoryNoteMetadata> data,
    required this.firstId,
    required this.lastId,
    required this.hasMore,
  }) : data = List.unmodifiable(data);

  /// Note summaries. Retrieve a note separately for its contents.
  final List<AgentMemoryNoteMetadata> data;

  /// ID of the first note in the page.
  final String? firstId;

  /// Use this ID as `after` to continue listing.
  final String? lastId;

  /// Whether more notes are available.
  final bool hasMore;

  /// Reads a note list and its cursor metadata.
  factory AgentMemoryNoteList.fromJson(Map<String, dynamic> json) {
    requireAgentTag(json, 'object', 'list', 'AgentMemoryNoteList');
    return AgentMemoryNoteList(
      data: _readList(
        json['data'],
        'AgentMemoryNoteList.data',
        AgentMemoryNoteMetadata.fromJson,
      ),
      firstId: _requiredNullableString(json, 'first_id', 'AgentMemoryNoteList'),
      lastId: _requiredNullableString(json, 'last_id', 'AgentMemoryNoteList'),
      hasMore: requireAgentBool(
        json['has_more'],
        'AgentMemoryNoteList.has_more',
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': 'list',
    'data': data.map((note) => note.toJson()).toList(),
    'first_id': firstId,
    'last_id': lastId,
    'has_more': hasMore,
  };
}

String? _requiredNullableString(
  Map<String, dynamic> json,
  String key,
  String context,
) {
  if (!json.containsKey(key)) {
    throw FormatException('$context.$key is required');
  }
  return json[key] == null
      ? null
      : requireAgentString(json[key], '$context.$key');
}

Iterable<T> _readList<T>(
  Object? value,
  String context,
  T Function(Map<String, dynamic>) read,
) {
  if (value is! List<Object?>) throw FormatException('$context must be a list');
  return value.map((item) => read(requireAgentObject(item, context)));
}
