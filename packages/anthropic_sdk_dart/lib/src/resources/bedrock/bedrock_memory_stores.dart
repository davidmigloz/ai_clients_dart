import '../../models/bedrock/bedrock_memory.dart';
import '../../models/managed_agents/memory_stores/create_memory_params.dart';
import '../../models/managed_agents/memory_stores/memory.dart';
import '../../models/managed_agents/memory_stores/memory_list_response.dart';
import '../../models/managed_agents/memory_stores/memory_store.dart';
import '../../models/managed_agents/memory_stores/memory_version.dart';
import '../../models/managed_agents/memory_stores/memory_view.dart';
import '../../models/managed_agents/memory_stores/update_memory_params.dart';
import '../../models/managed_agents/memory_stores/update_memory_store_params.dart';
import '../../utils/path_segment.dart';
import '../memories_resource.dart' show validateMemoryPath;
import 'bedrock_transport.dart';

String _store(String id) =>
    'memory_stores/${encodePathSegment(id, 'memoryStoreId')}';

/// Memory storage on the Bedrock Managed Agents control plane.
final class BedrockMemoryStoresResource {
  /// Creates a resource on the client's signed transport.
  const BedrockMemoryStoresResource(this._transport);
  final BedrockTransport _transport;

  /// Entries in one store.
  BedrockMemoriesResource memories(String storeId) =>
      BedrockMemoriesResource._(_transport, _store(storeId));

  /// History of entries in one store.
  BedrockMemoryVersionsResource memoryVersions(String storeId) =>
      BedrockMemoryVersionsResource._(_transport, _store(storeId));

  /// Creates a store. Omit backend for the managed default.
  Future<BedrockMemoryStore> create({
    required String name,
    String? description,
    Map<String, String>? metadata,
    BedrockMemoryBackend? backend,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      'memory_stores',
      BedrockMemoryStore.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: {
        'name': name,
        'description': ?description,
        'metadata': ?metadata,
        if (backend != null) 'backend': {'type': backend.name},
      },
    );
  }

  /// Lists stores including optional ownership and date filters.
  Future<BedrockPage<BedrockMemoryStoreListItem>> list({
    bool? includeArchived,
    String? createdAtGte,
    String? createdAtLte,
    bool? createdByMe,
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      'memory_stores',
      (json) => BedrockPage.fromJson(
        json,
        BedrockMemoryStoreListItem.fromJson,
        requireCursor: true,
      ),
      betas: betas,
      abortTrigger: abortTrigger,
      query: {
        'include_archived': ?includeArchived?.toString(),
        'created_at[gte]': ?createdAtGte,
        'created_at[lte]': ?createdAtLte,
        'created_by_me': ?createdByMe?.toString(),
        'limit': ?limit?.toString(),
        'page': ?page,
      },
    );
  }

  /// Reads the store configuration.
  Future<BedrockMemoryStore> retrieve(
    String storeId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      _store(storeId),
      BedrockMemoryStore.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }

  /// Updates a store. Clear its description with an empty string.
  Future<BedrockMemoryStore> update(
    String storeId,
    UpdateMemoryStoreParams request, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      _store(storeId),
      BedrockMemoryStore.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: request.toJson(),
    );
  }

  /// Archives a store.
  Future<BedrockMemoryStore> archive(
    String storeId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '${_store(storeId)}/archive',
      BedrockMemoryStore.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }

  /// Permanently deletes a store.
  Future<DeletedMemoryStore> delete(
    String storeId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'DELETE',
      _store(storeId),
      (json) {
        if (json['type'] != 'memory_store_deleted') {
          throw const FormatException('Expected memory_store_deleted');
        }
        return DeletedMemoryStore.fromJson(json);
      },
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }
}

/// Bedrock memories scoped to a single store.
final class BedrockMemoriesResource {
  const BedrockMemoriesResource._(this._transport, this._storePath);
  final BedrockTransport _transport;
  final String _storePath;
  String get _path => '$_storePath/memories';

  /// Writes an entry at a new path.
  Future<Memory> create(
    CreateMemoryParams request, {
    MemoryView? view,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    validateMemoryPath(request.path);
    return _transport.send(
      'POST',
      _path,
      (json) {
        if (json['type'] != 'memory') {
          throw const FormatException('Expected memory');
        }
        return Memory.fromJson(json);
      },
      betas: betas,
      abortTrigger: abortTrigger,
      query: {'view': ?view?.toJson()},
      body: request.toJson(),
    );
  }

  /// Reads an entry, optionally including its content.
  Future<Memory> retrieve(
    String memoryId, {
    MemoryView? view,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '$_path/${encodePathSegment(memoryId, 'memoryId')}',
      (json) {
        if (json['type'] != 'memory') {
          throw const FormatException('Expected memory');
        }
        return Memory.fromJson(json);
      },
      betas: betas,
      abortTrigger: abortTrigger,
      query: {'view': ?view?.toJson()},
    );
  }

  /// Replaces or moves an entry with an optional precondition.
  Future<Memory> update(
    String memoryId,
    UpdateMemoryParams request, {
    MemoryView? view,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (request.path case final String path) validateMemoryPath(path);
    return _transport.send(
      'POST',
      '$_path/${encodePathSegment(memoryId, 'memoryId')}',
      (json) {
        if (json['type'] != 'memory') {
          throw const FormatException('Expected memory');
        }
        return Memory.fromJson(json);
      },
      betas: betas,
      abortTrigger: abortTrigger,
      query: {'view': ?view?.toJson()},
      body: request.toJson(),
    );
  }

  /// Deletes an entry with an optional content precondition.
  Future<DeletedMemory> delete(
    String memoryId, {
    String? expectedContentSha256,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'DELETE',
      '$_path/${encodePathSegment(memoryId, 'memoryId')}',
      (json) {
        if (json['type'] != 'memory_deleted') {
          throw const FormatException('Expected memory_deleted');
        }
        return DeletedMemory.fromJson(json);
      },
      betas: betas,
      abortTrigger: abortTrigger,
      query: {'expected_content_sha256': ?expectedContentSha256},
    );
  }

  /// Lists entries and path prefixes. Avoid sensitive data in URL filters.
  Future<MemoryListResponse> list({
    String? pathPrefix,
    int? depth,
    MemoryView? view,
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (pathPrefix != null && !pathPrefix.endsWith('/')) {
      throw ArgumentError('Memory path prefixes must end with /');
    }
    if (depth != null && depth != 0 && depth != 1) {
      throw ArgumentError('Expected depth 0 or 1');
    }
    return _transport.send(
      'GET',
      _path,
      MemoryListResponse.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      query: {
        'path_prefix': ?pathPrefix,
        'depth': ?depth?.toString(),
        'view': ?view?.toJson(),
        'limit': ?limit?.toString(),
        'page': ?page,
      },
    );
  }
}

/// Bedrock memory versions scoped to a single store.
final class BedrockMemoryVersionsResource {
  const BedrockMemoryVersionsResource._(this._transport, this._storePath);
  final BedrockTransport _transport;
  final String _storePath;
  String get _path => '$_storePath/memory_versions';

  /// Reads a historical version, including a redaction receipt.
  Future<BedrockMemoryVersion> retrieve(
    String versionId, {
    MemoryView? view,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '$_path/${encodePathSegment(versionId, 'versionId')}',
      BedrockMemoryVersion.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      query: {'view': ?view?.toJson()},
    );
  }

  /// Permanently removes historical content and its path.
  Future<BedrockMemoryVersion> redact(
    String versionId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '$_path/${encodePathSegment(versionId, 'versionId')}/redact',
      BedrockMemoryVersion.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns changes filtered by author, operation and time.
  Future<BedrockPage<BedrockMemoryVersion>> list({
    String? memoryId,
    String? sessionId,
    String? sessionThreadId,
    String? toolUseId,
    MemoryVersionOperation? operation,
    MemoryView? view,
    String? createdAtGte,
    String? createdAtLte,
    bool? createdByMe,
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      _path,
      (json) => BedrockPage.fromJson(
        json,
        BedrockMemoryVersion.fromJson,
        requireCursor: true,
      ),
      betas: betas,
      abortTrigger: abortTrigger,
      query: {
        'memory_id': ?memoryId,
        'session_id': ?sessionId,
        'session_thread_id': ?sessionThreadId,
        'tool_use_id': ?toolUseId,
        'operation': ?operation?.toJson(),
        'view': ?view?.toJson(),
        'created_at[gte]': ?createdAtGte,
        'created_at[lte]': ?createdAtLte,
        'created_by_me': ?createdByMe?.toString(),
        'limit': ?limit?.toString(),
        'page': ?page,
      },
    );
  }
}
