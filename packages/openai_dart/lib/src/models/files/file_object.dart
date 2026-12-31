import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A file that has been uploaded to OpenAI.
///
/// Files can be used for Responses, batch processing, and more.
///
/// ## Example
///
/// ```dart
/// final files = await client.files.list();
///
/// for (final file in files.data) {
///   print('${file.filename}: ${file.bytes} bytes');
/// }
/// ```
@immutable
class FileObject {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [FileObject].
  const FileObject({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.bytes,
    required this.createdAt,
    required this.filename,
    required this.purpose,
    this.status,
    this.statusDetails,
    this.expiresAt,
  });

  /// Creates a [FileObject] from JSON.
  factory FileObject.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'file') {
      throw const FormatException('Invalid file object');
    }
    if (!json.containsKey('bytes')) {
      throw const FormatException('File size is required but may be null');
    }
    return FileObject(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'FileObject.id'),
      object: responseObject(json, 'file', 'FileObject'),
      bytes: json['bytes'] == null
          ? null
          : requireJsonInt(json['bytes'], 'FileObject.bytes'),
      createdAt: requireJsonInt(json['created_at'], 'FileObject.created_at'),
      filename: requireJsonString(json['filename'], 'FileObject.filename'),
      purpose: FilePurpose.fromResponse(
        requireJsonString(json['purpose'], 'FileObject.purpose'),
      ),
      status: json['status'] is String
          ? FileStatus.values
                .where((v) => v.toJson() == json['status'])
                .firstOrNull
          : null,
      statusDetails: json['status_details'] is String
          ? json['status_details'] as String?
          : null,
      expiresAt: json['expires_at'] is int ? json['expires_at'] as int? : null,
    );
  }

  /// The file identifier.
  final String id;

  /// The object type (always "file").
  final String object;

  /// The size of the file in bytes, or null while unknown.
  final int? bytes;

  /// The Unix timestamp when the file was created.
  final int createdAt;

  /// The name of the file.
  final String filename;

  /// The intended purpose of the file.
  final FilePurpose purpose;

  /// The processing status (deprecated, but still returned).
  final FileStatus? status;

  /// Additional details about the status (if any).
  final String? statusDetails;

  /// The Unix timestamp (in seconds) for when the file will expire.
  final int? expiresAt;

  /// The file expiration time as a DateTime, or null if no expiration.
  DateTime? get expiresAtDateTime => expiresAt != null
      ? DateTime.fromMillisecondsSinceEpoch(expiresAt! * 1000)
      : null;

  /// The file creation time as a DateTime.
  DateTime get createdAtDateTime =>
      DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'bytes': bytes,
    'created_at': createdAt,
    'filename': filename,
    'purpose': purpose == FilePurpose.unknown
        ? rawJson['purpose'] ?? 'unknown'
        : purpose.toJson(),
    if (status != null) 'status': status!.toJson(),
    if (statusDetails != null) 'status_details': statusDetails,
    if (expiresAt != null) 'expires_at': expiresAt,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileObject && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'FileObject(id: $id, filename: $filename)';

  /// Copies this value, retaining fields that are omitted.
  FileObject copyWith({
    String? id,
    Object? bytes = unsetCopyWithValue,
    int? createdAt,
    String? filename,
    FilePurpose? purpose,
    Object? status = unsetCopyWithValue,
    Object? statusDetails = unsetCopyWithValue,
    Object? expiresAt = unsetCopyWithValue,
  }) => FileObject(
    id: id ?? this.id,
    object: object,
    bytes: identical(bytes, unsetCopyWithValue) ? this.bytes : bytes as int?,
    createdAt: createdAt ?? this.createdAt,
    filename: filename ?? this.filename,
    purpose: purpose ?? this.purpose,
    status: identical(status, unsetCopyWithValue)
        ? this.status
        : status as FileStatus?,
    statusDetails: identical(statusDetails, unsetCopyWithValue)
        ? this.statusDetails
        : statusDetails as String?,
    expiresAt: identical(expiresAt, unsetCopyWithValue)
        ? this.expiresAt
        : expiresAt as int?,
    rawJson: freezeJsonObject({
      for (final e in rawJson.entries)
        if ((e.key != 'id' || id == null) &&
            (e.key != 'bytes' || identical(bytes, unsetCopyWithValue)) &&
            (e.key != 'created_at' || createdAt == null) &&
            (e.key != 'filename' || filename == null) &&
            (e.key != 'purpose' ||
                purpose == null ||
                purpose == this.purpose) &&
            (e.key != 'status' || identical(status, unsetCopyWithValue)) &&
            (e.key != 'status_details' ||
                identical(statusDetails, unsetCopyWithValue)) &&
            (e.key != 'expires_at' || identical(expiresAt, unsetCopyWithValue)))
          e.key: e.value,
    }),
  );
}

/// A list of files.
@immutable
class FileList {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [FileList].
  const FileList({
    this.rawJson = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    this.hasMore,
  });

  /// Creates a [FileList] from JSON.
  factory FileList.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('has_more') &&
        (json.containsKey('first_id') || json.containsKey('last_id'))) {
      throw const FormatException('FileList.has_more is required with cursors');
    }
    return FileList(
      rawJson: freezeJsonObject(json),
      firstId: optionalJsonString(json, 'first_id', 'FileList', nullable: true),
      lastId: optionalJsonString(json, 'last_id', 'FileList', nullable: true),
      hasMore: json.containsKey('has_more')
          ? responseHasMore(json, 'FileList')
          : null,
      object: responseObject(json, 'list', 'FileList'),
      data: responseRows(json['data'], 'FileList.data', FileObject.fromJson),
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of files.
  final List<FileObject> data;

  /// First identifier when supplied by the backend.
  final String? firstId;

  /// Cursor for the next page, absent on legacy pages.
  final String? lastId;

  /// More files are available when true.
  final bool? hasMore;

  /// Whether the list is empty.
  bool get isEmpty => data.isEmpty;

  /// Whether the list is not empty.
  bool get isNotEmpty => data.isNotEmpty;

  /// The number of files.
  int get length => data.length;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': object,
    'first_id': ?firstId,
    'last_id': ?lastId,
    'has_more': ?hasMore,
    'data': data.map((f) => f.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileList &&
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
  String toString() => 'FileList(${data.length} files)';

  /// Copies this value, retaining fields that are omitted.
  FileList copyWith({
    List<FileObject>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    Object? hasMore = unsetCopyWithValue,
  }) {
    final copy = FileList(
      object: object,
      data: List.unmodifiable(data ?? this.data),
      firstId: identical(firstId, unsetCopyWithValue)
          ? this.firstId
          : firstId as String?,
      lastId: identical(lastId, unsetCopyWithValue)
          ? this.lastId
          : lastId as String?,
      hasMore: identical(hasMore, unsetCopyWithValue)
          ? this.hasMore
          : hasMore as bool?,
      rawJson: freezeJsonObject({
        for (final e in rawJson.entries)
          if ((e.key != 'data' || data == null) &&
              (e.key != 'first_id' || identical(firstId, unsetCopyWithValue)) &&
              (e.key != 'last_id' || identical(lastId, unsetCopyWithValue)) &&
              (e.key != 'has_more' || identical(hasMore, unsetCopyWithValue)))
            e.key: e.value,
      }),
    );
    if (copy.hasMore == null &&
        (copy.firstId != null ||
            copy.lastId != null ||
            copy.rawJson.containsKey('first_id') ||
            copy.rawJson.containsKey('last_id'))) {
      throw const FormatException('FileList.has_more is required with cursors');
    }
    validateResponseCursor(copy.lastId, 'FileList.last_id', more: copy.hasMore);
    return copy;
  }
}

/// The response from deleting a file.
@immutable
class DeleteFileResponse {
  /// Creates a [DeleteFileResponse].
  const DeleteFileResponse({
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Creates a [DeleteFileResponse] from JSON.
  factory DeleteFileResponse.fromJson(Map<String, dynamic> json) {
    return DeleteFileResponse(
      id: json['id'] as String,
      object: json['object'] as String,
      deleted: json['deleted'] as bool,
    );
  }

  /// The ID of the deleted file.
  final String id;

  /// The object type (always "file").
  final String object;

  /// Whether the file was successfully deleted.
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
      other is DeleteFileResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          deleted == other.deleted;

  @override
  int get hashCode => Object.hash(id, deleted);

  @override
  String toString() => 'DeleteFileResponse(id: $id, deleted: $deleted)';

  /// Copies this value, retaining fields that are omitted.
  DeleteFileResponse copyWith({String? id, bool? deleted}) =>
      DeleteFileResponse(
        id: id ?? this.id,
        object: object,
        deleted: deleted ?? this.deleted,
      );
}

/// The intended purpose of a file.
enum FilePurpose {
  /// For fine-tuning.
  fineTune._('fine-tune'),

  /// For fine-tuning results.
  fineTuneResults._('fine-tune-results'),

  /// For the Assistants API.
  assistants._('assistants'),

  /// For Assistants API output.
  assistantsOutput._('assistants_output'),

  /// For batch API input.
  batch._('batch'),

  /// For batch API output.
  batchOutput._('batch_output'),

  /// For vision (deprecated).
  vision._('vision'),

  /// For evaluations.
  evals._('evals'),

  /// User data.
  userData._('user_data'),

  /// Unrecognized response spelling preserved in the record.
  unknown._('unknown');

  const FilePurpose._(this._value);

  /// Returns a purpose accepted for file creation by the SDKs.
  /// Output-only values remain valid for reading and list filters.
  String toUploadPurpose() => switch (this) {
    fineTune || assistants || batch || vision || evals || userData => _value,
    _ => throw ArgumentError('Expected a writable file purpose'),
  };

  /// Accepts unfamiliar values only when decoding a server record.
  static FilePurpose fromResponse(String value) =>
      values.firstWhere((v) => v._value == value, orElse: () => unknown);

  /// Creates from JSON string.
  factory FilePurpose.fromJson(String json) {
    return values.firstWhere(
      (e) => e != unknown && e._value == json,
      orElse: () => throw FormatException('Unknown purpose: $json'),
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() {
    if (this == unknown) {
      throw ArgumentError('Unknown file purpose cannot be sent');
    }
    return _value;
  }

  @override
  String toString() => _value;
}

/// File processing status.
enum FileStatus {
  /// File is being uploaded.
  uploaded._('uploaded'),

  /// File is being processed.
  processed._('processed'),

  /// File processing resulted in an error.
  error._('error'),

  /// Terminal status also recognized by the SDK polling helper.
  deleted._('deleted');

  const FileStatus._(this._value);

  /// Creates from JSON string.
  factory FileStatus.fromJson(String json) {
    return values.firstWhere(
      (e) => e._value == json,
      orElse: () => throw FormatException('Unknown status: $json'),
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}
