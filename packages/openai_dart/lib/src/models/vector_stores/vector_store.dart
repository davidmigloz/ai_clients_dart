import 'package:meta/meta.dart';

import '../../utils/vector_contract.dart';
import '../assistants/tool_resources.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A vector store for semantic file search.
///
/// Vector stores process and index files for efficient semantic search
/// with Responses file search.
@immutable
class VectorStore {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [VectorStore].
  const VectorStore({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.createdAt,
    required this.name,
    required this.usageBytes,
    required this.fileCounts,
    required this.status,
    this.expiresAfter,
    this.expiresAt,
    this.lastActiveAt,
    required this.metadata,
    this.metadataWasNull = false,
    this.expiresAtWasNull = false,
  });

  /// Creates a [VectorStore] from JSON.
  factory VectorStore.fromJson(Map<String, dynamic> json) {
    return VectorStore(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'VectorStore.id'),
      object: responseObject(json, 'vector_store', 'VectorStore'),
      createdAt: requireJsonInt(json['created_at'], 'VectorStore.created_at'),
      name: json['name'] is String ? json['name'] as String? : null,
      usageBytes: requireJsonInt(
        json['usage_bytes'],
        'VectorStore.usage_bytes',
      ),
      fileCounts: VectorStoreFileCounts.fromJson(
        requireJsonObject(json['file_counts'], 'VectorStore.file_counts'),
      ),
      status: VectorStoreStatus.fromJson(
        requireJsonString(json['status'], 'VectorStore.status'),
      ),
      expiresAfter: json['expires_after'] != null
          ? ExpirationPolicy.fromJson(
              requireJsonObject(
                json['expires_after'],
                'VectorStore.expires_after',
              ),
            )
          : null,
      expiresAt: json['expires_at'] is int ? json['expires_at'] as int : null,
      lastActiveAt: json['last_active_at'] is int
          ? json['last_active_at'] as int
          : null,
      metadataWasNull: json.containsKey('metadata') && json['metadata'] == null,
      expiresAtWasNull:
          json.containsKey('expires_at') && json['expires_at'] == null,
      metadata: responseMetadata(json['metadata']) ?? const {},
    );
  }

  /// The vector store identifier.
  final String id;

  /// The object type (always "vector_store").
  final String object;

  /// The Unix timestamp when the vector store was created.
  final int createdAt;

  /// The name of the vector store.
  final String? name;

  /// The total size of files in bytes.
  final int usageBytes;

  /// File counts by status.
  final VectorStoreFileCounts fileCounts;

  /// The status of the vector store.
  final VectorStoreStatus status;

  /// The expiration policy.
  final ExpirationPolicy? expiresAfter;

  /// The Unix timestamp when the vector store expires.
  final int? expiresAt;

  /// The Unix timestamp of last activity.
  final int? lastActiveAt;

  /// Custom metadata.
  final Map<String, String> metadata;

  /// The server returned null metadata. [metadata] remains an empty map.
  final bool metadataWasNull;

  /// The optional expiration timestamp was explicitly null.
  final bool expiresAtWasNull;

  /// Whether the vector store is ready for use.
  bool get isReady => status == VectorStoreStatus.completed;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'created_at': createdAt,
    if (rawJson.isEmpty || name != null) 'name': name,
    'usage_bytes': usageBytes,
    'file_counts': fileCounts.toJson(),
    'status': status == VectorStoreStatus.unknown
        ? rawJson['status'] ?? status.toJson()
        : status.toJson(),
    if (expiresAfter != null)
      'expires_after': {
        ...?rawJson['expires_after'] as Map<String, dynamic>?,
        ...expiresAfter!.toJson(),
      },
    if (expiresAt != null || expiresAtWasNull) 'expires_at': expiresAt,
    if (rawJson.isEmpty || lastActiveAt != null) 'last_active_at': lastActiveAt,
    if (rawJson.isEmpty || metadata.isNotEmpty)
      'metadata': metadataWasNull && metadata.isEmpty ? null : metadata,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStore &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'VectorStore(id: $id, name: $name)';

  /// Copies the received store. Null replaces a nullable field on the wire.
  VectorStore copyWith({
    String? id,
    int? createdAt,
    Object? name = unsetCopyWithValue,
    int? usageBytes,
    VectorStoreFileCounts? fileCounts,
    VectorStoreStatus? status,
    Object? expiresAfter = unsetCopyWithValue,
    Object? expiresAt = unsetCopyWithValue,
    Object? lastActiveAt = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
  }) => VectorStore.fromJson({
    ...toJson(),
    'id': ?id,
    'created_at': ?createdAt,
    if (!identical(name, unsetCopyWithValue)) 'name': name as String?,
    'usage_bytes': ?usageBytes,
    'file_counts': ?fileCounts?.toJson(),
    if (status != null && status != this.status) 'status': status.toJson(),
    if (!identical(expiresAfter, unsetCopyWithValue))
      'expires_after': (expiresAfter as ExpirationPolicy?)?.toJson(),
    if (!identical(expiresAt, unsetCopyWithValue))
      'expires_at': expiresAt as int?,
    if (!identical(lastActiveAt, unsetCopyWithValue))
      'last_active_at': lastActiveAt as int?,
    if (!identical(metadata, unsetCopyWithValue))
      'metadata': metadata as Map<String, String>?,
  });
}

/// A list of vector stores.
@immutable
class VectorStoreList {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [VectorStoreList].
  const VectorStoreList({
    this.rawJson = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Creates a [VectorStoreList] from JSON.
  factory VectorStoreList.fromJson(Map<String, dynamic> json) {
    return VectorStoreList(
      rawJson: freezeJsonObject(json),
      object: responseObject(json, 'list', 'VectorStoreList'),
      data: responseRows(
        json['data'],
        'VectorStoreList.data',
        VectorStore.fromJson,
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'VectorStoreList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'VectorStoreList',
        nullable: true,
      ),
      hasMore: responseHasMore(json, 'VectorStoreList'),
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of vector stores.
  final List<VectorStore> data;

  /// The ID of the first vector store.
  final String? firstId;

  /// The ID of the last vector store.
  final String? lastId;

  /// Whether there are more vector stores.
  final bool hasMore;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': object,
    'data': data.map((v) => v.toJson()).toList(),
    'first_id': ?firstId,
    'last_id': ?lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStoreList && mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'VectorStoreList(${data.length} stores)';

  /// Copies this value, retaining fields that are omitted.
  VectorStoreList copyWith({
    List<VectorStore>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) {
    final copy = VectorStoreList(
      object: object,
      data: List.unmodifiable(data ?? this.data),
      firstId: identical(firstId, unsetCopyWithValue)
          ? this.firstId
          : firstId as String?,
      lastId: identical(lastId, unsetCopyWithValue)
          ? this.lastId
          : lastId as String?,
      hasMore: hasMore ?? this.hasMore,
      rawJson: freezeJsonObject({
        for (final e in rawJson.entries)
          if ((e.key != 'data' || data == null) &&
              (e.key != 'first_id' || identical(firstId, unsetCopyWithValue)) &&
              (e.key != 'last_id' || identical(lastId, unsetCopyWithValue)) &&
              (e.key != 'has_more' || hasMore == null))
            e.key: e.value,
      }),
    );
    validateResponseCursor(
      copy.lastId,
      'VectorStoreList.last_id',
      more: copy.hasMore,
    );
    return copy;
  }
}

/// A request to create a vector store.
@immutable
class CreateVectorStoreRequest {
  /// Creates a [CreateVectorStoreRequest].
  const CreateVectorStoreRequest({
    this.fileIds,
    this.name,
    this.description,
    this.expiresAfter,
    this.chunkingStrategy,
    this.metadata,
    this.sendNullMetadata = false,
  });

  /// Creates a [CreateVectorStoreRequest] from JSON.
  factory CreateVectorStoreRequest.fromJson(Map<String, dynamic> json) {
    for (final key in [
      'name',
      'description',
      'file_ids',
      'chunking_strategy',
      'expires_after',
    ]) {
      if (json.containsKey(key) && json[key] == null) {
        throw FormatException('Expected a non-null $key');
      }
    }
    return CreateVectorStoreRequest(
      fileIds: (json['file_ids'] as List<dynamic>?)?.cast<String>(),
      name: json['name'] as String?,
      description: json['description'] as String?,
      expiresAfter: json['expires_after'] != null
          ? ExpirationPolicy.fromJson(
              json['expires_after'] as Map<String, dynamic>,
            )
          : null,
      chunkingStrategy: json['chunking_strategy'] != null
          ? ChunkingStrategy.fromJson(
              json['chunking_strategy'] as Map<String, dynamic>,
            )
          : null,
      sendNullMetadata:
          json.containsKey('metadata') && json['metadata'] == null,
      metadata: (json['metadata'] as Map<String, dynamic>?)
          ?.cast<String, String>(),
    );
  }

  /// File IDs to add to the vector store.
  final List<String>? fileIds;

  /// The name of the vector store.
  final String? name;

  /// Description used to explain the purpose of this store.
  final String? description;

  /// The expiration policy.
  final ExpirationPolicy? expiresAfter;

  /// The chunking strategy.
  final ChunkingStrategy? chunkingStrategy;

  /// Custom metadata.
  final Map<String, String>? metadata;

  /// Whether to send null for omitted metadata.
  final bool sendNullMetadata;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (fileIds case final ids?)
      'file_ids': ids.length <= 500
          ? ids
          : throw const FormatException(
              'At most 500 files may be attached when creating a store',
            ),
    if (name != null) 'name': name,
    'description': ?description,
    if (expiresAfter != null) 'expires_after': expiresAfter!.toJson(),
    if (chunkingStrategy != null)
      'chunking_strategy': vectorChunking(chunkingStrategy!),
    if (metadata != null || sendNullMetadata)
      'metadata': vectorAttributes(metadata),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateVectorStoreRequest &&
          runtimeType == other.runtimeType &&
          listsEqual(fileIds, other.fileIds) &&
          name == other.name &&
          description == other.description &&
          expiresAfter == other.expiresAfter &&
          chunkingStrategy == other.chunkingStrategy &&
          mapsDeepEqual(metadata, other.metadata) &&
          (metadata != null || sendNullMetadata == other.sendNullMetadata);

  @override
  int get hashCode => Object.hash(
    runtimeType,
    listHash(fileIds),
    name,
    description,
    expiresAfter,
    chunkingStrategy,
    mapDeepHashCode(metadata),
    metadata == null && sendNullMetadata,
  );

  @override
  String toString() => 'CreateVectorStoreRequest(name: $name)';

  /// Copies this value, retaining fields that are omitted.
  CreateVectorStoreRequest copyWith({
    Object? fileIds = unsetCopyWithValue,
    Object? name = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
    Object? expiresAfter = unsetCopyWithValue,
    Object? chunkingStrategy = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
    bool? sendNullMetadata,
  }) => CreateVectorStoreRequest(
    fileIds: identical(fileIds, unsetCopyWithValue)
        ? this.fileIds == null
              ? null
              : List<String>.unmodifiable(this.fileIds!)
        : copyListValue<String>(fileIds),
    name: identical(name, unsetCopyWithValue) ? this.name : name as String?,
    description: identical(description, unsetCopyWithValue)
        ? this.description
        : description as String?,
    expiresAfter: identical(expiresAfter, unsetCopyWithValue)
        ? this.expiresAfter
        : expiresAfter as ExpirationPolicy?,
    chunkingStrategy: identical(chunkingStrategy, unsetCopyWithValue)
        ? this.chunkingStrategy
        : chunkingStrategy as ChunkingStrategy?,
    metadata:
        sendNullMetadata == true && identical(metadata, unsetCopyWithValue)
        ? null
        : identical(metadata, unsetCopyWithValue)
        ? this.metadata == null
              ? null
              : Map<String, String>.unmodifiable(this.metadata!)
        : copyMapValue<String>(metadata),
    sendNullMetadata:
        sendNullMetadata ??
        (identical(metadata, unsetCopyWithValue)
            ? this.sendNullMetadata
            : metadata == null),
  );
}

/// A request to modify a vector store.
@immutable
class ModifyVectorStoreRequest {
  /// Creates a [ModifyVectorStoreRequest].
  const ModifyVectorStoreRequest({
    this.name,
    this.expiresAfter,
    this.metadata,
    this.clearName = false,
    this.clearExpiresAfter = false,
    this.clearMetadata = false,
  });

  /// Creates a [ModifyVectorStoreRequest] from JSON.
  factory ModifyVectorStoreRequest.fromJson(Map<String, dynamic> json) {
    return ModifyVectorStoreRequest(
      name: json['name'] as String?,
      clearName: json.containsKey('name') && json['name'] == null,
      clearExpiresAfter:
          json.containsKey('expires_after') && json['expires_after'] == null,
      clearMetadata: json.containsKey('metadata') && json['metadata'] == null,
      expiresAfter: json['expires_after'] != null
          ? ExpirationPolicy.fromJson(
              json['expires_after'] as Map<String, dynamic>,
            )
          : null,
      metadata: (json['metadata'] as Map<String, dynamic>?)
          ?.cast<String, String>(),
    );
  }

  /// The name of the vector store.
  final String? name;

  /// Send an explicit null name.
  final bool clearName;

  /// Disable the expiry policy.
  final bool clearExpiresAfter;

  /// Clear the metadata with null.
  final bool clearMetadata;

  /// The expiration policy.
  final ExpirationPolicy? expiresAfter;

  /// Custom metadata.
  final Map<String, String>? metadata;

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if ((clearName && name != null) ||
        (clearMetadata && metadata != null) ||
        (clearExpiresAfter && expiresAfter != null)) {
      throw ArgumentError('Cannot set and clear the same property');
    }
    return {
      if (clearName) 'name': null,
      if (clearMetadata) 'metadata': null,
      if (clearExpiresAfter) 'expires_after': null,
      if (name != null) 'name': name,
      if (expiresAfter != null) 'expires_after': expiresAfter!.toJson(),
      if (metadata != null) 'metadata': vectorAttributes(metadata),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModifyVectorStoreRequest &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          clearName == other.clearName &&
          clearExpiresAfter == other.clearExpiresAfter &&
          clearMetadata == other.clearMetadata &&
          expiresAfter == other.expiresAfter &&
          mapsDeepEqual(metadata, other.metadata);

  @override
  int get hashCode => Object.hash(
    runtimeType,
    name,
    clearName,
    clearExpiresAfter,
    clearMetadata,
    expiresAfter,
    mapDeepHashCode(metadata),
  );

  @override
  String toString() => 'ModifyVectorStoreRequest(name: $name)';

  /// Copies this value, retaining fields that are omitted.
  ModifyVectorStoreRequest copyWith({
    Object? name = unsetCopyWithValue,
    Object? expiresAfter = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
    bool? clearName,
    bool? clearExpiresAfter,
    bool? clearMetadata,
  }) => ModifyVectorStoreRequest(
    name: clearName == true && identical(name, unsetCopyWithValue)
        ? null
        : identical(name, unsetCopyWithValue)
        ? this.name
        : name as String?,
    expiresAfter:
        clearExpiresAfter == true && identical(expiresAfter, unsetCopyWithValue)
        ? null
        : identical(expiresAfter, unsetCopyWithValue)
        ? this.expiresAfter
        : expiresAfter as ExpirationPolicy?,
    metadata: clearMetadata == true && identical(metadata, unsetCopyWithValue)
        ? null
        : identical(metadata, unsetCopyWithValue)
        ? this.metadata == null
              ? null
              : Map<String, String>.unmodifiable(this.metadata!)
        : copyMapValue<String>(metadata),
    clearName:
        clearName ??
        (identical(name, unsetCopyWithValue) ? this.clearName : name == null),
    clearExpiresAfter:
        clearExpiresAfter ??
        (identical(expiresAfter, unsetCopyWithValue)
            ? this.clearExpiresAfter
            : expiresAfter == null),
    clearMetadata:
        clearMetadata ??
        (identical(metadata, unsetCopyWithValue)
            ? this.clearMetadata
            : metadata == null),
  );
}

/// The response from deleting a vector store.
@immutable
class DeleteVectorStoreResponse {
  /// Creates a [DeleteVectorStoreResponse].
  const DeleteVectorStoreResponse({
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Creates a [DeleteVectorStoreResponse] from JSON.
  factory DeleteVectorStoreResponse.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'vector_store.deleted') {
      throw const FormatException('Unexpected vector store object');
    }
    return DeleteVectorStoreResponse(
      id: json['id'] as String,
      object: json['object'] as String,
      deleted: json['deleted'] as bool,
    );
  }

  /// The ID of the deleted vector store.
  final String id;

  /// The object type.
  final String object;

  /// Whether the vector store was deleted.
  final bool deleted;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'object': object,
    'deleted': deleted,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteVectorStoreResponse &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'DeleteVectorStoreResponse(id: $id, deleted: $deleted)';

  /// Copies this value, retaining fields that are omitted.
  DeleteVectorStoreResponse copyWith({String? id, bool? deleted}) =>
      DeleteVectorStoreResponse(
        id: id ?? this.id,
        object: object,
        deleted: deleted ?? this.deleted,
      );
}

/// File counts by status in a vector store.
@immutable
class VectorStoreFileCounts {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [VectorStoreFileCounts].
  const VectorStoreFileCounts({
    this.rawJson = const {},
    required this.inProgress,
    required this.completed,
    required this.failed,
    required this.cancelled,
    required this.total,
  });

  /// Creates a [VectorStoreFileCounts] from JSON.
  factory VectorStoreFileCounts.fromJson(Map<String, dynamic> json) {
    return VectorStoreFileCounts(
      rawJson: freezeJsonObject(json),
      inProgress: requireJsonInt(
        json['in_progress'],
        'VectorStoreFileCounts.in_progress',
      ),
      completed: requireJsonInt(
        json['completed'],
        'VectorStoreFileCounts.completed',
      ),
      failed: requireJsonInt(json['failed'], 'VectorStoreFileCounts.failed'),
      cancelled: requireJsonInt(
        json['cancelled'],
        'VectorStoreFileCounts.cancelled',
      ),
      total: requireJsonInt(json['total'], 'VectorStoreFileCounts.total'),
    );
  }

  /// Files in progress.
  final int inProgress;

  /// Completed files.
  final int completed;

  /// Failed files.
  final int failed;

  /// Cancelled files.
  final int cancelled;

  /// Total files.
  final int total;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'in_progress': inProgress,
    'completed': completed,
    'failed': failed,
    'cancelled': cancelled,
    'total': total,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStoreFileCounts &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'VectorStoreFileCounts(completed: $completed/$total)';
}

/// Vector store status values.
enum VectorStoreStatus {
  /// Files are being processed.
  inProgress._('in_progress'),

  /// Processing completed.
  completed._('completed'),

  /// The vector store expired.
  expired._('expired'),

  /// Unrecognized provider value retained on the store.
  unknown._('unknown');

  const VectorStoreStatus._(this._value);

  /// Creates from JSON string.
  factory VectorStoreStatus.fromJson(String json) {
    return values.firstWhere((e) => e._value == json, orElse: () => unknown);
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

/// An expiration policy for a vector store.
@immutable
class ExpirationPolicy {
  /// Creates an [ExpirationPolicy].
  const ExpirationPolicy({required this.anchor, required this.days});

  /// Creates an [ExpirationPolicy] from JSON.
  factory ExpirationPolicy.fromJson(Map<String, dynamic> json) {
    if (json['anchor'] != 'last_active_at' ||
        json['days'] is! int ||
        (json['days'] as int) < 1 ||
        (json['days'] as int) > 365) {
      throw const FormatException('Invalid vector store expiry');
    }
    return ExpirationPolicy(
      anchor: json['anchor'] as String,
      days: json['days'] as int,
    );
  }

  /// The anchor for expiration ("last_active_at").
  final String anchor;

  /// The number of days until expiration.
  final int days;

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if (anchor != 'last_active_at' || days < 1 || days > 365) {
      throw const FormatException('Invalid vector store expiry');
    }
    return {'anchor': anchor, 'days': days};
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpirationPolicy &&
          runtimeType == other.runtimeType &&
          anchor == other.anchor &&
          days == other.days;

  @override
  int get hashCode => Object.hash(anchor, days);

  @override
  String toString() => 'ExpirationPolicy(anchor: $anchor, days: $days)';

  /// Copies this value, retaining fields that are omitted.
  ExpirationPolicy copyWith({String? anchor, int? days}) =>
      ExpirationPolicy(anchor: anchor ?? this.anchor, days: days ?? this.days);
}
