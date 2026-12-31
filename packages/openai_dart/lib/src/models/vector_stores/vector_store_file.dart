import 'package:meta/meta.dart';

import '../../utils/vector_contract.dart';
import '../assistants/tool_resources.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A file in a vector store.
///
/// Files are processed and indexed for semantic search.
@immutable
class VectorStoreFile {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [VectorStoreFile].
  const VectorStoreFile({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.usageBytes,
    required this.createdAt,
    required this.vectorStoreId,
    required this.status,
    this.lastError,
    this.hasOtherChunking = false,
    this.chunkingStrategy,
    this.attributes,
    this.sendNullAttributes = false,
  });

  /// Creates a [VectorStoreFile] from JSON.
  factory VectorStoreFile.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'vector_store.file') {
      throw const FormatException('Unexpected vector store object');
    }
    final chunk = json['chunking_strategy'] == null
        ? null
        : requireJsonObject(
            json['chunking_strategy'],
            'VectorStoreFile.chunking_strategy',
          );
    if (chunk != null) {
      final type = requireJsonString(
        chunk['type'],
        'VectorStoreFile.chunking_strategy.type',
      );
      if (type.trim().isEmpty) {
        throw const FormatException(
          'Empty VectorStoreFile.chunking_strategy.type',
        );
      }
      if (type == 'static') {
        const field = 'VectorStoreFile.chunking_strategy.static';
        final settings = requireJsonObject(chunk['static'], field);
        for (final key in ['max_chunk_size_tokens', 'chunk_overlap_tokens']) {
          requireJsonInt(settings[key], '$field.$key');
        }
        chunk['static'] = settings;
      }
    }
    return VectorStoreFile(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'VectorStoreFile.id'),
      object: requireJsonString(json['object'], 'VectorStoreFile.object'),
      usageBytes: requireJsonInt(
        json['usage_bytes'],
        'VectorStoreFile.usage_bytes',
      ),
      createdAt: requireJsonInt(
        json['created_at'],
        'VectorStoreFile.created_at',
      ),
      vectorStoreId: requireJsonString(
        json['vector_store_id'],
        'VectorStoreFile.vector_store_id',
      ),
      status: VectorStoreFileStatus.fromJson(
        requireJsonString(json['status'], 'VectorStoreFile.status'),
      ),
      lastError: json['last_error'] != null
          ? VectorStoreFileError.fromJson(
              requireJsonObject(
                json['last_error'],
                'VectorStoreFile.last_error',
              ),
            )
          : null,
      sendNullAttributes:
          json.containsKey('attributes') && json['attributes'] == null,
      attributes: vectorAttributes(json['attributes']),
      hasOtherChunking: chunk?['type'] == 'other',
      chunkingStrategy:
          chunk != null && const {'auto', 'static'}.contains(chunk['type'])
          ? ChunkingStrategy.fromJson(chunk)
          : null,
    );
  }

  /// The file identifier.
  final String id;

  /// The object type (always "vector_store.file").
  final String object;

  /// The size of the file in bytes.
  final int usageBytes;

  /// The Unix timestamp when the file was added.
  final int createdAt;

  /// The vector store ID this file belongs to.
  final String vectorStoreId;

  /// The processing status.
  final VectorStoreFileStatus status;

  /// The last error if processing failed.
  final VectorStoreFileError? lastError;

  /// True for historical files whose original chunking is unknown.
  final bool hasOtherChunking;

  /// The chunking strategy used.
  final ChunkingStrategy? chunkingStrategy;

  /// File attributes for filtering and search.
  final Map<String, Object>? attributes;

  /// Whether null attributes are explicit on the wire.
  final bool sendNullAttributes;

  /// Whether the file is ready.
  bool get isReady => status == VectorStoreFileStatus.completed;

  /// Whether the file failed processing.
  bool get isFailed => status == VectorStoreFileStatus.failed;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'usage_bytes': usageBytes,
    'created_at': createdAt,
    'vector_store_id': vectorStoreId,
    'status': status == VectorStoreFileStatus.unknown
        ? rawJson['status'] ?? 'unknown'
        : status.toJson(),
    if (rawJson.isEmpty) 'last_error': lastError?.toJson(),
    if (sendNullAttributes || attributes != null) 'attributes': attributes,
    if (hasOtherChunking && rawJson.isEmpty)
      'chunking_strategy': {'type': 'other'}
    else if (chunkingStrategy != null && rawJson.isEmpty)
      'chunking_strategy': chunkingStrategy!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStoreFile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'VectorStoreFile(id: $id, status: $status)';

  /// Copies the received file. Null clears a nullable field, and a null
  /// chunking strategy removes that optional field.
  VectorStoreFile copyWith({
    String? id,
    int? usageBytes,
    int? createdAt,
    String? vectorStoreId,
    VectorStoreFileStatus? status,
    Object? lastError = unsetCopyWithValue,
    Object? attributes = unsetCopyWithValue,
    Object? chunkingStrategy = unsetCopyWithValue,
  }) {
    final edited = {
      ...toJson(),
      'id': ?id,
      'created_at': ?createdAt,
      'usage_bytes': ?usageBytes,
      'vector_store_id': ?vectorStoreId,
      if (status != null && status != this.status) 'status': status.toJson(),
      if (!identical(lastError, unsetCopyWithValue))
        'last_error': (lastError as VectorStoreFileError?)?.toJson(),
      if (!identical(attributes, unsetCopyWithValue))
        'attributes': copyMapValue<Object>(attributes),
    };
    if (!identical(chunkingStrategy, unsetCopyWithValue)) {
      if (chunkingStrategy == null) {
        edited.remove('chunking_strategy');
      } else {
        edited['chunking_strategy'] = (chunkingStrategy as ChunkingStrategy)
            .toJson();
      }
    }
    return VectorStoreFile.fromJson(edited);
  }
}

/// A list of vector store files.
@immutable
class VectorStoreFileList {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [VectorStoreFileList].
  const VectorStoreFileList({
    this.rawJson = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Creates a [VectorStoreFileList] from JSON.
  factory VectorStoreFileList.fromJson(Map<String, dynamic> json) {
    return VectorStoreFileList(
      rawJson: freezeJsonObject(json),
      object: responseObject(json, 'list', 'VectorStoreFileList'),
      data: responseRows(
        json['data'],
        'VectorStoreFileList.data',
        VectorStoreFile.fromJson,
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'VectorStoreFileList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'VectorStoreFileList',
        nullable: true,
      ),
      hasMore: responseHasMore(json, 'VectorStoreFileList'),
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of files.
  final List<VectorStoreFile> data;

  /// The ID of the first file.
  final String? firstId;

  /// The ID of the last file.
  final String? lastId;

  /// Whether there are more files.
  final bool hasMore;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': object,
    'data': data.map((f) => f.toJson()).toList(),
    'first_id': ?firstId,
    'last_id': ?lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStoreFileList && mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'VectorStoreFileList(${data.length} files)';

  /// Copies this value, retaining fields that are omitted.
  VectorStoreFileList copyWith({
    List<VectorStoreFile>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) {
    final copy = VectorStoreFileList(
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
      'VectorStoreFileList.last_id',
      more: copy.hasMore,
    );
    return copy;
  }
}

/// A request to create a vector store file.
@immutable
class CreateVectorStoreFileRequest {
  /// Creates a [CreateVectorStoreFileRequest].
  const CreateVectorStoreFileRequest({
    required this.fileId,
    this.chunkingStrategy,
    this.attributes,
    this.sendNullAttributes = false,
  });

  /// Creates a [CreateVectorStoreFileRequest] from JSON.
  factory CreateVectorStoreFileRequest.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('chunking_strategy') &&
        json['chunking_strategy'] == null) {
      throw const FormatException('Missing chunking strategy');
    }
    return CreateVectorStoreFileRequest(
      fileId: json['file_id'] as String,
      sendNullAttributes:
          json.containsKey('attributes') && json['attributes'] == null,
      attributes: vectorAttributes(json['attributes']),
      chunkingStrategy: json['chunking_strategy'] != null
          ? ChunkingStrategy.fromJson(
              json['chunking_strategy'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// The file ID to add.
  final String fileId;

  /// The chunking strategy.
  final ChunkingStrategy? chunkingStrategy;

  /// File attributes for filtering and search.
  final Map<String, Object>? attributes;

  /// Whether null attributes are explicit on the wire.
  final bool sendNullAttributes;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'file_id': fileId.isNotEmpty
        ? fileId
        : throw const FormatException('Empty file ID'),
    if (sendNullAttributes || attributes != null)
      'attributes': vectorAttributes(attributes),
    if (chunkingStrategy != null)
      'chunking_strategy': vectorChunking(chunkingStrategy!),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateVectorStoreFileRequest &&
          runtimeType == other.runtimeType &&
          fileId == other.fileId &&
          mapsDeepEqual(attributes, other.attributes) &&
          chunkingStrategy == other.chunkingStrategy &&
          (attributes != null ||
              sendNullAttributes == other.sendNullAttributes);

  @override
  int get hashCode => Object.hash(
    runtimeType,
    fileId,
    mapDeepHashCode(attributes),
    chunkingStrategy,
    attributes == null && sendNullAttributes,
  );

  @override
  String toString() => 'CreateVectorStoreFileRequest(fileId: $fileId)';

  /// Copies this value, retaining fields that are omitted.
  CreateVectorStoreFileRequest copyWith({
    String? fileId,
    Object? chunkingStrategy = unsetCopyWithValue,
    Object? attributes = unsetCopyWithValue,
    bool? sendNullAttributes,
  }) => CreateVectorStoreFileRequest(
    fileId: fileId ?? this.fileId,
    chunkingStrategy: identical(chunkingStrategy, unsetCopyWithValue)
        ? this.chunkingStrategy
        : chunkingStrategy as ChunkingStrategy?,
    attributes:
        sendNullAttributes == true && identical(attributes, unsetCopyWithValue)
        ? null
        : identical(attributes, unsetCopyWithValue)
        ? this.attributes == null
              ? null
              : Map<String, Object>.unmodifiable(this.attributes!)
        : copyMapValue<Object>(attributes),
    sendNullAttributes:
        sendNullAttributes ??
        (identical(attributes, unsetCopyWithValue)
            ? this.sendNullAttributes
            : attributes == null),
  );
}

/// The response from deleting a vector store file.
@immutable
class DeleteVectorStoreFileResponse {
  /// Creates a [DeleteVectorStoreFileResponse].
  const DeleteVectorStoreFileResponse({
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Creates a [DeleteVectorStoreFileResponse] from JSON.
  factory DeleteVectorStoreFileResponse.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'vector_store.file.deleted') {
      throw const FormatException('Unexpected vector store object');
    }
    return DeleteVectorStoreFileResponse(
      id: json['id'] as String,
      object: json['object'] as String,
      deleted: json['deleted'] as bool,
    );
  }

  /// The ID of the deleted file.
  final String id;

  /// The object type.
  final String object;

  /// Whether the file was deleted.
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
      other is DeleteVectorStoreFileResponse &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'DeleteVectorStoreFileResponse(id: $id, deleted: $deleted)';

  /// Copies this value, retaining fields that are omitted.
  DeleteVectorStoreFileResponse copyWith({String? id, bool? deleted}) =>
      DeleteVectorStoreFileResponse(
        id: id ?? this.id,
        object: object,
        deleted: deleted ?? this.deleted,
      );
}

/// Vector store file status values.
enum VectorStoreFileStatus {
  /// File is in progress.
  inProgress._('in_progress'),

  /// File processing completed.
  completed._('completed'),

  /// File processing was cancelled.
  cancelled._('cancelled'),

  /// File processing failed.
  failed._('failed'),

  /// Unrecognized response spelling preserved in the record.
  unknown._('unknown');

  const VectorStoreFileStatus._(this._value);

  /// Creates from JSON string.
  factory VectorStoreFileStatus.fromJson(String json) {
    return values.firstWhere((e) => e._value == json, orElse: () => unknown);
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

/// An error from vector store file processing.
@immutable
class VectorStoreFileError {
  /// Creates a [VectorStoreFileError].
  const VectorStoreFileError({required this.code, required this.message});

  /// Creates a [VectorStoreFileError] from JSON.
  factory VectorStoreFileError.fromJson(Map<String, dynamic> json) {
    return VectorStoreFileError(
      code: requireJsonString(json['code'], 'VectorStoreFile.last_error.code'),
      message: requireJsonString(
        json['message'],
        'VectorStoreFile.last_error.message',
      ),
    );
  }

  /// The error code.
  final String code;

  /// The error message.
  final String message;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'code': code, 'message': message};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VectorStoreFileError &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'VectorStoreFileError(code: $code)';
}
