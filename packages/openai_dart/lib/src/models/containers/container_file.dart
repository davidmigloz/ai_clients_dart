import 'package:meta/meta.dart';

import '../common/json_helpers.dart';

/// A file within a container.
///
/// Container files are files that have been added to a container
/// for use in isolated execution environments.
///
/// ## Example
///
/// ```dart
/// final files = await client.containers.files.list('container-abc123');
/// for (final file in files.data) {
///   print('${file.path}: ${file.bytes} bytes');
/// }
/// ```
@immutable
class ContainerFile {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ContainerFile].
  const ContainerFile({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.containerId,
    required this.createdAt,
    this.bytes,
    required this.path,
    this.source,
  });

  /// Creates a [ContainerFile] from JSON.
  factory ContainerFile.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('bytes')) {
      throw const FormatException(
        'ContainerFile.bytes is required but may be null',
      );
    }
    return ContainerFile(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'ContainerFile.id'),
      object: responseObject(json, 'container.file', 'ContainerFile'),
      containerId: requireJsonString(
        json['container_id'],
        'ContainerFile.container_id',
      ),
      createdAt: requireJsonInt(json['created_at'], 'ContainerFile.created_at'),
      bytes: json['bytes'] == null
          ? null
          : requireJsonInt(json['bytes'], 'ContainerFile.bytes'),
      path: requireJsonString(json['path'], 'ContainerFile.path'),
      source: json['source'] is String ? json['source'] as String? : null,
    );
  }

  /// Unique identifier for the file.
  final String id;

  /// The type of this object (`container.file`).
  final String object;

  /// The container this file belongs to.
  final String containerId;

  /// Unix timestamp (in seconds) when the file was created.
  final int createdAt;

  /// Size of the file in bytes, or null if not yet available.
  final int? bytes;

  /// Path of the file in the container.
  final String path;

  /// Source of the file.
  final String? source;

  /// The creation time as a DateTime.
  DateTime get createdAtDateTime =>
      DateTime.fromMillisecondsSinceEpoch(createdAt * 1000);

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'container_id': containerId,
    'created_at': createdAt,
    if (bytes != null) 'bytes': bytes,
    'path': path,
    if (source != null) 'source': source,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContainerFile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ContainerFile(id: $id, path: $path)';
}

/// A list of container files.
@immutable
class ContainerFileList {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ContainerFileList].
  const ContainerFileList({
    this.rawJson = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Creates a [ContainerFileList] from JSON.
  factory ContainerFileList.fromJson(Map<String, dynamic> json) {
    return ContainerFileList(
      rawJson: freezeJsonObject(json),
      object: responseObject(json, 'list', 'ContainerFileList'),
      data: responseRows(
        json['data'],
        'ContainerFileList.data',
        ContainerFile.fromJson,
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'ContainerFileList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'ContainerFileList',
        nullable: true,
      ),
      hasMore: responseHasMore(json, 'ContainerFileList'),
    );
  }

  /// The object type, which is always `list`.
  final String object;

  /// The list of container files.
  final List<ContainerFile> data;

  /// The ID of the first file in the list, or null if empty.
  final String? firstId;

  /// The ID of the last file in the list, or null if empty.
  final String? lastId;

  /// Whether there are more files available.
  final bool hasMore;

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
    'data': data.map((f) => f.toJson()).toList(),
    'first_id': ?firstId,
    'last_id': ?lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContainerFileList &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          data.length == other.data.length;

  @override
  int get hashCode => Object.hash(object, data.length);

  @override
  String toString() => 'ContainerFileList(${data.length} files)';
}

/// The response from deleting a container file.
@immutable
class DeleteContainerFileResponse {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [DeleteContainerFileResponse].
  const DeleteContainerFileResponse({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Creates a [DeleteContainerFileResponse] from JSON.
  factory DeleteContainerFileResponse.fromJson(Map<String, dynamic> json) {
    return DeleteContainerFileResponse(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'DeleteContainerFileResponse.id'),
      object: responseObject(
        json,
        'container.file.deleted',
        'DeleteContainerFileResponse',
      ),
      deleted: requireJsonBool(
        json['deleted'],
        'DeleteContainerFileResponse.deleted',
      ),
    );
  }

  /// The ID of the deleted file.
  final String id;

  /// The object type.
  final String object;

  /// Whether the file was successfully deleted.
  final bool deleted;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'deleted': deleted,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteContainerFileResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          deleted == other.deleted;

  @override
  int get hashCode => Object.hash(id, deleted);

  @override
  String toString() =>
      'DeleteContainerFileResponse(id: $id, deleted: $deleted)';
}
