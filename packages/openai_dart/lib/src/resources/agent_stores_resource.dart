part of 'agents_resource.dart';

/// Project-scoped Agent store creation, read, and update operations.
sealed class AgentStoresResource {
  AgentStoresResource._(this._agents, this._path);
  final AgentsResource _agents;
  final String _path;

  /// Creates a project store.
  Future<AgentStore> create(
    AgentStoreRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    request.validate();
    return _agents._send(
      'POST',
      _path,
      AgentStore.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves a store by ID.
  Future<AgentStore> retrieve(
    String storeId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'GET',
      _storePath(storeId),
      AgentStore.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Updates the provided store name or metadata.
  Future<AgentStore> update(
    String storeId,
    AgentStoreRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    request.validate();
    return _agents._send(
      'POST',
      _storePath(storeId),
      AgentStore.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns a cursor page of stores.
  Future<AgentStorePage<AgentStore>> list({
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'GET',
      _path,
      (json) => AgentStorePage.fromJson(json, AgentStore.fromJson),
      query: _storeQuery(limit, page, 'page'),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  String _storePath(String id) => '$_path/${_storeSegment(id, 'storeId')}';
}

/// History stores preserve searchable Agent session history.
final class AgentHistoryStoresResource extends AgentStoresResource {
  AgentHistoryStoresResource._(AgentsResource agents)
    : super._(agents, '/agents/history_stores');

  /// Deletes a history store.
  Future<AgentStoreDeletion> delete(
    String storeId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'DELETE',
      _storePath(storeId),
      AgentStoreDeletion.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Lists sessions indexed in the store.
  Future<AgentStorePage<AgentSession>> listSessions(
    String storeId, {
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'GET',
      '${_storePath(storeId)}/sessions',
      (json) => AgentStorePage.fromJson(json, AgentSession.fromJson),
      query: _storeQuery(limit, page, 'page'),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Memory stores give Agents access to project-owned notes.
final class AgentMemoryStoresResource extends AgentStoresResource {
  AgentMemoryStoresResource._(AgentsResource agents)
    : super._(agents, '/agents/memory_stores') {
    notes = AgentMemoryNotesResource._(this);
  }

  /// Memory note operations, scoped by store ID.
  late final AgentMemoryNotesResource notes;
}

/// Revision-aware CRUD for notes in an Agent memory store.
final class AgentMemoryNotesResource {
  AgentMemoryNotesResource._(this._stores);
  final AgentMemoryStoresResource _stores;
  AgentsResource get _agents => _stores._agents;

  /// Creates a note with text at a logical path.
  Future<AgentMemoryNote> create(
    String storeId,
    CreateAgentMemoryNoteRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    request.validate();
    return _agents._send(
      'POST',
      _path(storeId),
      AgentMemoryNote.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves a note including its content.
  Future<AgentMemoryNote> retrieve(
    String storeId,
    String noteId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'GET',
      _notePath(storeId, noteId),
      AgentMemoryNote.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Replaces the note content if its revision still matches.
  Future<AgentMemoryNote> update(
    String storeId,
    String noteId,
    UpdateAgentMemoryNoteRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    request.validate();
    return _agents._send(
      'POST',
      _notePath(storeId, noteId),
      AgentMemoryNote.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes the note if [expectedRevision] still matches its current revision.
  Future<AgentStoreDeletion> delete(
    String storeId,
    String noteId, {
    required int expectedRevision,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    validateAgentInt(expectedRevision, 'Memory note.expectedRevision', min: 0);
    return _agents._send(
      'DELETE',
      _notePath(storeId, noteId),
      AgentStoreDeletion.fromJson,
      query: {'expected_revision': expectedRevision.toString()},
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Lists metadata for notes in this store.
  Future<AgentMemoryNoteList> list(
    String storeId, {
    int? limit,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _agents.ensureNotClosed?.call();
    return _agents._send(
      'GET',
      _path(storeId),
      AgentMemoryNoteList.fromJson,
      query: _storeQuery(limit, after, 'after'),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  String _path(String id) => '${_stores._storePath(id)}/notes';
  String _notePath(String id, String noteId) =>
      '${_path(id)}/${_storeSegment(noteId, 'noteId')}';
}

Map<String, String> _storeQuery(int? limit, String? cursor, String cursorKey) {
  if (limit != null) {
    validateAgentInt(limit, 'Agent stores.limit', min: 1, max: 100);
  }
  if (cursor != null) {
    validateAgentLength(cursor, 'Agent stores cursor', max: 1048576);
  }
  return {if (limit != null) 'limit': limit.toString(), cursorKey: ?cursor};
}

String _storeSegment(String id, String field) {
  validateAgentLength(id, 'Agent stores.$field', max: 1048576);
  if (id.isEmpty || id == '.' || id == '..') {
    throw FormatException('Agent stores.$field must be an opaque path segment');
  }
  try {
    return Uri.encodeComponent(id);
  } on ArgumentError {
    throw FormatException('Agent stores.$field must be encodable');
  }
}
