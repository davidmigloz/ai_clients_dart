import 'package:meta/meta.dart';

import '../../../utils/deletion_id.dart';
import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import '../memory_stores/mount_mode.dart';
import 'session_resource_params.dart';

/// A resource attached to a session.
///
/// Variants:
/// - [FileResource] — A file resource (type: "file")
/// - [GitHubRepositoryResource] — A GitHub repository (type: "github_repository")
/// - [MemoryStoreSessionResource] — A mounted memory store (type: "memory_store")
/// - [UnknownSessionResource] — Unrecognized type (preserves raw JSON)
sealed class SessionResource {
  const SessionResource();

  /// Creates a [SessionResource] from JSON.
  factory SessionResource.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    return switch (type) {
      'file' => FileResource.fromJson(json),
      'github_repository' => GitHubRepositoryResource.fromJson(json),
      'memory_store' => MemoryStoreSessionResource.fromJson(json),
      _ => UnknownSessionResource.fromJson(json),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// A file resource attached to a session.
@immutable
class FileResource extends SessionResource {
  /// The type discriminator. Always `file`.
  final String type;

  /// Unique identifier for this resource.
  final String id;

  /// ID of the uploaded file.
  final String fileId;

  /// Mount path in the container.
  final String mountPath;

  /// ISO 8601 timestamp of when the resource was created.
  final DateTime createdAt;

  /// ISO 8601 timestamp of when the resource was last updated.
  final DateTime updatedAt;

  /// Creates a [FileResource].
  const FileResource({
    this.type = 'file',
    required this.id,
    required this.fileId,
    required this.mountPath,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [FileResource] from JSON.
  factory FileResource.fromJson(Map<String, dynamic> json) {
    return FileResource(
      type: json['type'] as String? ?? 'file',
      id: json['id'] as String,
      fileId: json['file_id'] as String,
      mountPath: json['mount_path'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'id': id,
    'file_id': fileId,
    'mount_path': mountPath,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  /// Creates a copy with replaced values.
  FileResource copyWith({
    String? type,
    String? id,
    String? fileId,
    String? mountPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FileResource(
      type: type ?? this.type,
      id: id ?? this.id,
      fileId: fileId ?? this.fileId,
      mountPath: mountPath ?? this.mountPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileResource &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          id == other.id &&
          fileId == other.fileId &&
          mountPath == other.mountPath &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      Object.hash(type, id, fileId, mountPath, createdAt, updatedAt);

  @override
  String toString() =>
      'FileResource('
      'type: $type, '
      'id: $id, '
      'fileId: $fileId, '
      'mountPath: $mountPath, '
      'createdAt: $createdAt, '
      'updatedAt: $updatedAt)';
}

/// A GitHub repository resource attached to a session.
@immutable
class GitHubRepositoryResource extends SessionResource {
  /// The type discriminator. Always `github_repository`.
  final String type;

  /// Unique identifier for this resource.
  final String id;

  /// GitHub URL of the repository.
  final String url;

  /// Mount path in the container.
  final String mountPath;

  /// Branch or commit checkout configuration.
  final RepositoryCheckout? checkout;

  /// ISO 8601 timestamp of when the resource was created.
  final DateTime createdAt;

  /// ISO 8601 timestamp of when the resource was last updated.
  final DateTime updatedAt;

  /// Creates a [GitHubRepositoryResource].
  const GitHubRepositoryResource({
    this.type = 'github_repository',
    required this.id,
    required this.url,
    required this.mountPath,
    this.checkout,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [GitHubRepositoryResource] from JSON.
  factory GitHubRepositoryResource.fromJson(Map<String, dynamic> json) {
    return GitHubRepositoryResource(
      type: json['type'] as String? ?? 'github_repository',
      id: json['id'] as String,
      url: json['url'] as String,
      mountPath: json['mount_path'] as String,
      checkout: json['checkout'] != null
          ? RepositoryCheckout.fromJson(
              json['checkout'] as Map<String, dynamic>,
            )
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'id': id,
    'url': url,
    'mount_path': mountPath,
    if (checkout != null) 'checkout': checkout!.toJson(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };

  /// Creates a copy with replaced values.
  GitHubRepositoryResource copyWith({
    String? type,
    String? id,
    String? url,
    String? mountPath,
    Object? checkout = unsetCopyWithValue,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GitHubRepositoryResource(
      type: type ?? this.type,
      id: id ?? this.id,
      url: url ?? this.url,
      mountPath: mountPath ?? this.mountPath,
      checkout: checkout == unsetCopyWithValue
          ? this.checkout
          : checkout as RepositoryCheckout?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GitHubRepositoryResource &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          id == other.id &&
          url == other.url &&
          mountPath == other.mountPath &&
          checkout == other.checkout &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      Object.hash(type, id, url, mountPath, checkout, createdAt, updatedAt);

  @override
  String toString() =>
      'GitHubRepositoryResource('
      'type: $type, '
      'id: $id, '
      'url: $url, '
      'mountPath: $mountPath, '
      'checkout: $checkout, '
      'createdAt: $createdAt, '
      'updatedAt: $updatedAt)';
}

/// A memory store mounted into a session as a filesystem resource.
@immutable
class MemoryStoreSessionResource extends SessionResource {
  /// The type discriminator. Always `memory_store`.
  final String type;

  /// The memory store ID (`memstore_...`).
  final String memoryStoreId;

  /// Display name of the memory store, snapshotted at attach time. Later
  /// edits to the store's name do not propagate to this resource.
  final String? name;

  /// Description of the memory store, snapshotted at attach time. Rendered
  /// into the agent's system prompt. May be `null` (or an empty string) when
  /// the store has no description.
  final String? description;

  /// Per-attachment guidance for the agent on how to use this store.
  /// Rendered into the memory section of the system prompt. Max 4096 chars.
  final String? instructions;

  /// Filesystem path where the store is mounted in the session container,
  /// e.g. `/mnt/memory/user-preferences`. Derived from the store's name.
  /// Output-only.
  final String? mountPath;

  /// Access mode for the mounted store. Defaults to `read_write`.
  final MountMode? access;

  /// Creates a [MemoryStoreSessionResource].
  const MemoryStoreSessionResource({
    this.type = 'memory_store',
    required this.memoryStoreId,
    this.name,
    this.description,
    this.instructions,
    this.mountPath,
    this.access,
  });

  /// Creates a [MemoryStoreSessionResource] from JSON.
  factory MemoryStoreSessionResource.fromJson(Map<String, dynamic> json) {
    return MemoryStoreSessionResource(
      type: json['type'] as String? ?? 'memory_store',
      memoryStoreId: json['memory_store_id'] as String,
      name: json['name'] as String?,
      description: json['description'] as String?,
      instructions: json['instructions'] as String?,
      mountPath: json['mount_path'] as String?,
      access: json['access'] != null
          ? MountMode.fromJson(json['access'] as String)
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'memory_store_id': memoryStoreId,
    if (name != null) 'name': name,
    if (description != null) 'description': description,
    if (instructions != null) 'instructions': instructions,
    if (mountPath != null) 'mount_path': mountPath,
    if (access != null) 'access': access!.toJson(),
  };

  /// Creates a copy with replaced values.
  MemoryStoreSessionResource copyWith({
    String? type,
    String? memoryStoreId,
    Object? name = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
    Object? instructions = unsetCopyWithValue,
    Object? mountPath = unsetCopyWithValue,
    Object? access = unsetCopyWithValue,
  }) {
    return MemoryStoreSessionResource(
      type: type ?? this.type,
      memoryStoreId: memoryStoreId ?? this.memoryStoreId,
      name: name == unsetCopyWithValue ? this.name : name as String?,
      description: description == unsetCopyWithValue
          ? this.description
          : description as String?,
      instructions: instructions == unsetCopyWithValue
          ? this.instructions
          : instructions as String?,
      mountPath: mountPath == unsetCopyWithValue
          ? this.mountPath
          : mountPath as String?,
      access: access == unsetCopyWithValue ? this.access : access as MountMode?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryStoreSessionResource &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          memoryStoreId == other.memoryStoreId &&
          name == other.name &&
          description == other.description &&
          instructions == other.instructions &&
          mountPath == other.mountPath &&
          access == other.access;

  @override
  int get hashCode => Object.hash(
    type,
    memoryStoreId,
    name,
    description,
    instructions,
    mountPath,
    access,
  );

  @override
  String toString() =>
      'MemoryStoreSessionResource('
      'type: $type, '
      'memoryStoreId: $memoryStoreId, '
      'name: $name, '
      'description: $description, '
      'instructions: $instructions, '
      'mountPath: $mountPath, '
      'access: $access)';
}

/// Unrecognized session resource type (preserves raw JSON).
@immutable
class UnknownSessionResource extends SessionResource {
  /// The raw JSON data.
  final Map<String, dynamic> rawJson;

  /// Creates an [UnknownSessionResource].
  const UnknownSessionResource({required this.rawJson});

  /// Creates an [UnknownSessionResource] from JSON.
  factory UnknownSessionResource.fromJson(Map<String, dynamic> json) {
    return UnknownSessionResource(rawJson: json);
  }

  @override
  Map<String, dynamic> toJson() => rawJson;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownSessionResource &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(rawJson, other.rawJson);

  @override
  int get hashCode => mapDeepHashCode(rawJson);

  @override
  String toString() => 'UnknownSessionResource(rawJson: $rawJson)';
}

/// Confirmation of resource deletion.
@immutable
class DeletedSessionResource {
  /// Unique identifier of the deleted resource.
  final String id;

  /// Resource identifier from `session_resource_id`, with legacy `id` fallback.
  String get sessionResourceId => id;

  final DeletionIdKeys _keys;

  /// Object type. Always "session_resource_deleted".
  final String type;

  /// Creates a [DeletedSessionResource].
  const DeletedSessionResource({
    required this.id,
    this.type = 'session_resource_deleted',
  }) : _keys = DeletionIdKeys.legacy;

  const DeletedSessionResource._(
    this._keys, {
    required this.id,
    required this.type,
  });

  /// Creates a [DeletedSessionResource] from JSON.
  factory DeletedSessionResource.fromJson(Map<String, dynamic> json) {
    return DeletedSessionResource._(
      DeletionIdKeys.fromJson(json, 'session_resource_id'),
      id: deletionId(json, 'session_resource_id'),
      type: json['type'] as String? ?? 'session_resource_deleted',
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ..._keys.encode('session_resource_id', id),
    'type': type,
  };

  /// Creates a copy with replaced values.
  DeletedSessionResource copyWith({String? id, String? type}) {
    return DeletedSessionResource._(
      _keys,
      id: id ?? this.id,
      type: type ?? this.type,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletedSessionResource &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type;

  @override
  int get hashCode => Object.hash(id, type);

  @override
  String toString() => 'DeletedSessionResource(id: $id, type: $type)';
}

/// Paginated list of resources attached to a session.
@immutable
class ListSessionResourcesResponse {
  /// Resources for the session, ordered by `created_at`.
  final List<SessionResource> data;

  /// Opaque cursor for the next page. Null when no more results.
  final String? nextPage;

  /// Creates a [ListSessionResourcesResponse].
  const ListSessionResourcesResponse({required this.data, this.nextPage});

  /// Creates a [ListSessionResourcesResponse] from JSON.
  factory ListSessionResourcesResponse.fromJson(Map<String, dynamic> json) {
    return ListSessionResourcesResponse(
      data:
          (json['data'] as List?)
              ?.map((e) => SessionResource.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      nextPage: json['next_page'] as String?,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'data': data.map((e) => e.toJson()).toList(),
    if (nextPage != null) 'next_page': nextPage,
  };

  /// Creates a copy with replaced values.
  ListSessionResourcesResponse copyWith({
    List<SessionResource>? data,
    Object? nextPage = unsetCopyWithValue,
  }) {
    return ListSessionResourcesResponse(
      data: data ?? this.data,
      nextPage: nextPage == unsetCopyWithValue
          ? this.nextPage
          : nextPage as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ListSessionResourcesResponse &&
          runtimeType == other.runtimeType &&
          listsEqual(data, other.data) &&
          nextPage == other.nextPage;

  @override
  int get hashCode => Object.hash(listHash(data), nextPage);

  @override
  String toString() =>
      'ListSessionResourcesResponse(data: $data, nextPage: $nextPage)';
}
