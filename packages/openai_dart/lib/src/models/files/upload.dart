import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'file_object.dart';

/// Retention period measured from file creation.
@immutable
final class FileExpirationAfter {
  /// One hour to thirty days, in whole seconds.
  FileExpirationAfter({required this.seconds}) {
    if (seconds < 3600 || seconds > 2592000) {
      throw const FormatException('Invalid file expiration interval');
    }
  }

  /// Seconds after creation.
  final int seconds;

  /// Decodes a creation-relative expiration policy.
  factory FileExpirationAfter.fromJson(Map<String, dynamic> json) {
    if (json['anchor'] != 'created_at' || json['seconds'] is! int) {
      throw const FormatException('Invalid file expiration policy');
    }
    return FileExpirationAfter(seconds: json['seconds'] as int);
  }

  /// Serializes the fixed creation anchor.
  Map<String, dynamic> toJson() => {'anchor': 'created_at', 'seconds': seconds};

  /// Copies the policy with an optional replacement duration.
  FileExpirationAfter copyWith({int? seconds}) =>
      FileExpirationAfter(seconds: seconds ?? this.seconds);
  @override
  bool operator ==(Object other) =>
      other is FileExpirationAfter && seconds == other.seconds;
  @override
  int get hashCode => seconds.hashCode;
  @override
  String toString() => 'FileExpirationAfter(seconds: $seconds)';
}

/// A request to create an upload.
///
/// Uploads allow you to send large files in parts.
///
/// ## Example
///
/// ```dart
/// final upload = await client.uploads.create(
///   CreateUploadRequest(
///     filename: 'large_file.jsonl',
///     purpose: FilePurpose.batch,
///     bytes: totalBytes,
///     mimeType: 'text/jsonl',
///   ),
/// );
/// ```
@immutable
class CreateUploadRequest {
  /// Creates a [CreateUploadRequest].
  const CreateUploadRequest({
    required this.filename,
    required this.purpose,
    required this.bytes,
    required this.mimeType,
    this.expiresAfter,
  });

  /// Creates a [CreateUploadRequest] from JSON.
  factory CreateUploadRequest.fromJson(Map<String, dynamic> json) {
    return CreateUploadRequest(
      filename: json['filename'] as String,
      purpose: FilePurpose.fromJson(json['purpose'] as String),
      bytes: json['bytes'] as int,
      mimeType: json['mime_type'] as String,
      expiresAfter: json.containsKey('expires_after')
          ? FileExpirationAfter.fromJson(
              json['expires_after'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// The name of the file to upload.
  final String filename;

  /// The intended purpose of the file.
  final FilePurpose purpose;

  /// The total size of the file in bytes.
  final int bytes;

  /// The MIME type of the file.
  ///
  /// Must be one of the supported types for the purpose.
  final String mimeType;

  /// Retention for the completed file.
  final FileExpirationAfter? expiresAfter;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'filename': filename,
    'purpose': purpose.toUploadPurpose(),
    'bytes': bytes,
    'mime_type': mimeType,
    'expires_after': ?expiresAfter?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateUploadRequest &&
          runtimeType == other.runtimeType &&
          filename == other.filename &&
          bytes == other.bytes &&
          purpose == other.purpose &&
          mimeType == other.mimeType &&
          expiresAfter == other.expiresAfter;

  @override
  int get hashCode =>
      Object.hash(filename, bytes, purpose, mimeType, expiresAfter);

  @override
  String toString() => 'CreateUploadRequest(filename: $filename, $bytes bytes)';

  /// Copies this value, retaining fields that are omitted.
  CreateUploadRequest copyWith({
    String? filename,
    FilePurpose? purpose,
    int? bytes,
    String? mimeType,
    Object? expiresAfter = unsetCopyWithValue,
  }) => CreateUploadRequest(
    filename: filename ?? this.filename,
    purpose: purpose ?? this.purpose,
    bytes: bytes ?? this.bytes,
    mimeType: mimeType ?? this.mimeType,
    expiresAfter: identical(expiresAfter, unsetCopyWithValue)
        ? this.expiresAfter
        : expiresAfter as FileExpirationAfter?,
  );
}

/// An upload object.
///
/// Represents an in-progress or completed upload.
@immutable
class Upload {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates an [Upload].
  const Upload({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.bytes,
    required this.createdAt,
    required this.filename,
    required this.purpose,
    required this.status,
    this.expiresAt,
    this.file,
  });

  /// Creates an [Upload] from JSON.
  factory Upload.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'upload') {
      throw const FormatException('Invalid upload object');
    }
    return Upload(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'Upload.id'),
      object: json['object'] as String? ?? 'upload',
      bytes: requireJsonInt(json['bytes'], 'Upload.bytes'),
      createdAt: requireJsonInt(json['created_at'], 'Upload.created_at'),
      filename: requireJsonString(json['filename'], 'Upload.filename'),
      purpose: FilePurpose.fromResponse(
        requireJsonString(json['purpose'], 'Upload.purpose'),
      ),
      status: UploadStatus.fromJson(
        requireJsonString(json['status'], 'Upload.status'),
      ),
      expiresAt: json['expires_at'] is int ? json['expires_at'] as int? : null,
      file: json['file'] != null
          ? FileObject.fromJson(requireJsonObject(json['file'], 'Upload.file'))
          : null,
    );
  }

  /// The upload identifier.
  final String id;

  /// The object type (always "upload").
  final String object;

  /// The total size in bytes.
  final int bytes;

  /// The Unix timestamp when the upload was created.
  final int createdAt;

  /// The filename.
  final String filename;

  /// The intended purpose.
  final FilePurpose purpose;

  /// The upload status.
  final UploadStatus status;

  /// The Unix timestamp when the upload expires.
  final int? expiresAt;

  /// The resulting file object (when completed).
  final FileObject? file;

  /// Whether the upload is still pending.
  bool get isPending => status == UploadStatus.pending;

  /// Whether the upload is completed.
  bool get isCompleted => status == UploadStatus.completed;

  /// Whether the upload is cancelled.
  bool get isCancelled => status == UploadStatus.cancelled;

  /// Whether the upload has expired.
  bool get isExpired => status == UploadStatus.expired;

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
    'status': status == UploadStatus.unknown
        ? rawJson['status'] ?? 'unknown'
        : status.toJson(),
    if (expiresAt != null) 'expires_at': expiresAt,
    if (file != null) 'file': file!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Upload && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Upload(id: $id, status: $status)';

  /// Copies this value, retaining fields that are omitted.
  Upload copyWith({
    String? id,
    int? bytes,
    int? createdAt,
    String? filename,
    FilePurpose? purpose,
    UploadStatus? status,
    Object? expiresAt = unsetCopyWithValue,
    Object? file = unsetCopyWithValue,
  }) => Upload(
    id: id ?? this.id,
    object: object,
    bytes: bytes ?? this.bytes,
    createdAt: createdAt ?? this.createdAt,
    filename: filename ?? this.filename,
    purpose: purpose ?? this.purpose,
    status: status ?? this.status,
    expiresAt: identical(expiresAt, unsetCopyWithValue)
        ? this.expiresAt
        : expiresAt as int?,
    file: identical(file, unsetCopyWithValue) ? this.file : file as FileObject?,
    rawJson: freezeJsonObject({
      for (final e in rawJson.entries)
        if ((e.key != 'id' || id == null) &&
            (e.key != 'bytes' || bytes == null) &&
            (e.key != 'created_at' || createdAt == null) &&
            (e.key != 'filename' || filename == null) &&
            (e.key != 'purpose' ||
                purpose == null ||
                purpose == this.purpose) &&
            (e.key != 'status' || status == null || status == this.status) &&
            (e.key != 'expires_at' ||
                identical(expiresAt, unsetCopyWithValue)) &&
            (e.key != 'file' || identical(file, unsetCopyWithValue)))
          e.key: e.value,
    }),
  );
}

/// A request to add a part to an upload.
@immutable
class AddUploadPartRequest {
  /// Creates an [AddUploadPartRequest].
  const AddUploadPartRequest({required this.data});

  /// The chunk of bytes for this part.
  ///
  /// Each part can contain up to 64 MB.
  final Uint8List data;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddUploadPartRequest &&
          runtimeType == other.runtimeType &&
          listsEqual(data, other.data);

  @override
  int get hashCode => Object.hashAll(data);

  @override
  String toString() => 'AddUploadPartRequest(${data.length} bytes)';

  /// Copies this value, retaining fields that are omitted.
  AddUploadPartRequest copyWith({Uint8List? data}) => AddUploadPartRequest(
    data: Uint8List.fromList(data ?? this.data).asUnmodifiableView(),
  );
}

/// An upload part.
@immutable
class UploadPart {
  /// Creates an [UploadPart].
  const UploadPart({
    required this.id,
    required this.object,
    required this.createdAt,
    required this.uploadId,
  });

  /// Creates an [UploadPart] from JSON.
  factory UploadPart.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'upload.part') {
      throw const FormatException('Invalid part object');
    }
    return UploadPart(
      id: json['id'] as String,
      object: json['object'] as String,
      createdAt: json['created_at'] as int,
      uploadId: json['upload_id'] as String,
    );
  }

  /// The part identifier.
  final String id;

  /// The object type (always "upload.part").
  final String object;

  /// The Unix timestamp when the part was created.
  final int createdAt;

  /// The ID of the upload this part belongs to.
  final String uploadId;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'object': object,
    'created_at': createdAt,
    'upload_id': uploadId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UploadPart && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'UploadPart(id: $id)';

  /// Copies this value, retaining fields that are omitted.
  UploadPart copyWith({String? id, int? createdAt, String? uploadId}) =>
      UploadPart(
        id: id ?? this.id,
        object: object,
        createdAt: createdAt ?? this.createdAt,
        uploadId: uploadId ?? this.uploadId,
      );
}

/// A request to complete an upload.
@immutable
class CompleteUploadRequest {
  /// Creates a [CompleteUploadRequest].
  const CompleteUploadRequest({required this.partIds, this.md5});

  /// Creates a [CompleteUploadRequest] from JSON.
  factory CompleteUploadRequest.fromJson(Map<String, dynamic> json) {
    return CompleteUploadRequest(
      partIds: (json['part_ids'] as List<dynamic>).cast<String>(),
      md5: json['md5'] as String?,
    );
  }

  /// The ordered list of part IDs.
  final List<String> partIds;

  /// Optional MD5 checksum to verify the file.
  final String? md5;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'part_ids': partIds,
    if (md5 != null) 'md5': md5,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompleteUploadRequest &&
          runtimeType == other.runtimeType &&
          md5 == other.md5 &&
          listsEqual(partIds, other.partIds);

  @override
  int get hashCode => Object.hash(md5, Object.hashAll(partIds));

  @override
  String toString() => 'CompleteUploadRequest(${partIds.length} parts)';

  /// Copies this value, retaining fields that are omitted.
  CompleteUploadRequest copyWith({
    List<String>? partIds,
    Object? md5 = unsetCopyWithValue,
  }) => CompleteUploadRequest(
    partIds: List.unmodifiable(partIds ?? this.partIds),
    md5: identical(md5, unsetCopyWithValue) ? this.md5 : md5 as String?,
  );
}

/// Upload status.
enum UploadStatus {
  /// Upload is pending parts.
  pending._('pending'),

  /// Upload is completed.
  completed._('completed'),

  /// Upload was cancelled.
  cancelled._('cancelled'),

  /// Upload has expired.
  expired._('expired'),

  /// Unrecognized response spelling preserved in the record.
  unknown._('unknown');

  const UploadStatus._(this._value);

  /// Creates from JSON string.
  factory UploadStatus.fromJson(String json) {
    return values.firstWhere((e) => e._value == json, orElse: () => unknown);
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}
