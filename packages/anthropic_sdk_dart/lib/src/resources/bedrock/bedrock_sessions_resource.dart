import '../../models/bedrock/bedrock_agent.dart';
import '../../models/bedrock/bedrock_events.dart';
import '../../models/bedrock/bedrock_memory.dart';
import '../../models/bedrock/bedrock_session.dart';
import '../../models/managed_agents/common/budget.dart';
import '../../models/managed_agents/common/list_order.dart';
import '../../models/managed_agents/config/execution_identity.dart';
import '../../models/managed_agents/config/model_config.dart';
import '../../models/managed_agents/sessions/session.dart';
import '../../utils/path_segment.dart';
import '../streaming_resource.dart';
import 'bedrock_transport.dart';

String _session(String id) => 'sessions/${encodePathSegment(id, 'sessionId')}';

/// Managed Agents sessions in an Amazon Bedrock sandbox.
final class BedrockSessionsResource {
  /// Creates a resource on the signed transport.
  const BedrockSessionsResource(this._transport);
  final BedrockTransport _transport;

  /// Creates a session for an agent ID, pinned version or explicit overrides.
  /// IAM role callers should specify [executionRoleArn] to select the session
  /// role reliably. Identity provider users must omit roles and supply only
  /// the ID of an agent with an execution role in the agent field.
  /// Supply the sandbox ARN as [environmentId]. [roleArn] is the historical
  /// spelling of [executionRoleArn]. Never send both. A mount failure can
  /// leave the initial events queued. Inspect history before sending more.
  Future<BedrockSession> create({
    required String agentId,
    int? version,
    required String environmentId,
    ModelParams? model,
    String? system,
    bool clearSystem = false,
    List<BedrockToolParams>? tools,
    List<BedrockGateway>? mcpServers,
    List<BedrockSkill>? skills,
    String? roleArn,
    String? executionRoleArn,
    String? workingDirectory,
    String? title,
    Map<String, String>? metadata,
    List<BedrockResourceParams>? resources,
    List<BedrockEventParams>? initialEvents,
    BudgetLimit? budget,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (roleArn != null && executionRoleArn != null ||
        (executionRoleArn ?? roleArn)?.trim().isEmpty == true) {
      throw ArgumentError('Provide only one nonempty execution role');
    }
    if (workingDirectory != null &&
        workingDirectory.isNotEmpty &&
        (!workingDirectory.startsWith('/') ||
            workingDirectory.split('/').contains('..') ||
            workingDirectory.length > 1024 ||
            workingDirectory.codeUnits.any((c) => c < 32 || c > 126))) {
      throw ArgumentError(
        'Expected an absolute printable sandbox working directory',
      );
    }
    if (clearSystem && system != null) {
      throw ArgumentError('Cannot clear and set system');
    }
    final events = initialEvents?.map((e) => e.toJson()).toList();
    if (events != null &&
        (events.length > 50 ||
            events.any((e) => e['type'] != 'user.message'))) {
      throw ArgumentError('Expected up to 50 initial user messages');
    }
    final attached = resources?.map((e) => e.toJson()).toList();
    if (attached != null) {
      final stores = attached.where((e) => e['type'] == 'memory_store').length;
      if (stores > 8 || attached.length - stores > 20) {
        throw ArgumentError('Too many session resources');
      }
    }
    final overrides = {
      if (model != null) 'model': bedrockModel(model),
      if (clearSystem || system != null) 'system': system,
      ...bedrockOptions(tools: tools, mcpServers: mcpServers, skills: skills),
    };
    return _transport.send(
      'POST',
      'sessions',
      BedrockSession.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: {
        'agent': overrides.isEmpty && version == null
            ? agentId
            : {
                'type': overrides.isEmpty ? 'agent' : 'agent_with_overrides',
                'id': agentId,
                'version': ?version,
                ...overrides,
              },
        'environment_id': environmentId,
        'role_arn': ?roleArn,
        if (executionRoleArn != null)
          'execution_identity': AgentExecutionIdentity.awsRole(
            executionRoleArn,
          ).toJson(),
        'working_directory': ?workingDirectory,
        'title': ?title,
        'metadata': ?metadata,
        'resources': ?attached,
        'initial_events': ?events,
        'budget': ?budget?.toJson(),
      },
    );
  }

  /// Retrieves a session, including sandbox resources and execution role.
  Future<BedrockSession> retrieve(
    String sessionId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    _session(sessionId),
    BedrockSession.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Changes session settings. Only replace tools and servers while idle.
  /// Changing a budget may restart stopped work. Removing it is permanent.
  /// Only sessions created with a budget support one. A null title has no effect.
  /// Omit fields to preserve them. Pass empty lists to remove tools or servers.
  Future<BedrockSession> update(
    String sessionId, {
    String? title,
    Map<String, String?>? metadata,
    List<BedrockToolParams>? tools,
    List<BedrockGateway>? mcpServers,
    BudgetLimit? budget,
    bool clearBudget = false,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (clearBudget && budget != null) {
      throw ArgumentError('Cannot set and clear the same field');
    }
    return _transport.send(
      'POST',
      _session(sessionId),
      BedrockSession.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: {
        'title': ?title,
        'metadata': ?metadata,
        if (tools != null || mcpServers != null)
          'agent': bedrockOptions(tools: tools, mcpServers: mcpServers),
        if (clearBudget || budget != null) 'budget': budget?.toJson(),
      },
    );
  }

  /// Lists sessions with creation, ownership, store and state filters.
  Future<BedrockPage<BedrockSessionListItem>> list({
    int? limit,
    String? page,
    String? createdAtGte,
    String? createdAtLte,
    String? createdAtGt,
    String? createdAtLt,
    bool? includeArchived,
    bool? createdByMe,
    String? agentId,
    int? agentVersion,
    ListOrder? order,
    String? memoryStoreId,
    List<SessionStatus>? statuses,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    'sessions',
    (json) => BedrockPage.fromJson(json, BedrockSessionListItem.fromJson),
    query: {
      'limit': ?limit?.toString(),
      'page': ?page,
      'created_at[gte]': ?createdAtGte,
      'created_at[lte]': ?createdAtLte,
      'created_at[gt]': ?createdAtGt,
      'created_at[lt]': ?createdAtLt,
      'include_archived': ?includeArchived?.toString(),
      'created_by_me': ?createdByMe?.toString(),
      'agent_id': ?agentId,
      'agent_version': ?agentVersion?.toString(),
      'order': ?order?.value,
      'memory_store_id': ?memoryStoreId,
      'statuses[]': ?statuses?.map((e) => e.value).toList(),
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Archives the session.
  Future<BedrockSession> archive(
    String sessionId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'POST',
    '${_session(sessionId)}/archive',
    BedrockSession.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Deletes the session and its history.
  Future<DeletedSession> delete(
    String sessionId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'DELETE',
    _session(sessionId),
    (json) {
      if (json['type'] != 'session_deleted') {
        throw const FormatException('Expected session_deleted');
      }
      return DeletedSession.fromJson(json);
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Main session events.
  BedrockSessionEventsResource events(String id) =>
      BedrockSessionEventsResource._(_transport, _session(id));

  /// Threads for a coordinator session.
  BedrockThreadsResource threads(String id) =>
      BedrockThreadsResource._(_transport, '${_session(id)}/threads');
}

/// Events from a primary Bedrock session.
final class BedrockSessionEventsResource {
  const BedrockSessionEventsResource._(this._transport, this._path);
  final BedrockTransport _transport;
  final String _path;

  /// Sends messages, tool responses and interrupts. Returns accepted events.
  Future<List<BedrockSessionEvent>> send(
    List<BedrockEventParams> events, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (events.length > 1000) {
      throw ArgumentError('Send at most 1000 events');
    }
    final inputs = events.map((e) => e.toJson()).toList();
    const answer = 'user.mcp_elicitation_response';
    if (inputs.any((e) => e['type'] == answer) &&
        inputs.any(
          (e) => e['type'] != answer && e['type'] != 'user.interrupt',
        )) {
      throw ArgumentError(
        'Elicitation responses can accompany only other responses and interrupts',
      );
    }
    return _transport.send(
      'POST',
      '$_path/events',
      (json) => BedrockPage.fromJson(json, BedrockSessionEvent.fromJson).data,
      body: {'events': inputs},
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }

  /// Reads event history. Use the same filters on subsequent pages.
  Future<BedrockPage<BedrockSessionEvent>> list({
    int? limit,
    String? page,
    ListOrder? order,
    List<String>? types,
    String? createdAtGte,
    String? createdAtLte,
    String? createdAtGt,
    String? createdAtLt,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    '$_path/events',
    _events,
    query: {
      'limit': ?limit?.toString(),
      'page': ?page,
      'order': ?order?.value,
      'types[]': ?types,
      'created_at[gte]': ?createdAtGte,
      'created_at[lte]': ?createdAtLte,
      'created_at[gt]': ?createdAtGt,
      'created_at[lt]': ?createdAtLt,
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Streams live events over SSE. Recover gaps from [list].
  Stream<BedrockSessionEvent> stream({
    List<String>? eventDeltas,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _stream(
    _transport,
    '$_path/events/stream',
    eventDeltas,
    betas,
    abortTrigger,
  );
}

/// Bedrock coordinator threads.
final class BedrockThreadsResource {
  const BedrockThreadsResource._(this._transport, this._path);
  final BedrockTransport _transport;
  final String _path;
  String _thread(String id) => '$_path/${encodePathSegment(id, 'threadId')}';

  /// Lists the session's threads.
  Future<BedrockPage<BedrockSessionThread>> list({
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    _path,
    (json) => BedrockPage.fromJson(json, BedrockSessionThread.fromJson),
    query: {'limit': ?limit?.toString(), 'page': ?page},
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Retrieves a thread and its agent snapshot.
  Future<BedrockSessionThread> retrieve(
    String threadId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    _thread(threadId),
    BedrockSessionThread.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Archives one thread.
  Future<BedrockSessionThread> archive(
    String threadId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'POST',
    '${_thread(threadId)}/archive',
    BedrockSessionThread.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Reads the thread's event history.
  Future<BedrockPage<BedrockSessionEvent>> events(
    String threadId, {
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    '${_thread(threadId)}/events',
    _events,
    query: {'limit': ?limit?.toString(), 'page': ?page},
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Streams the live events of one thread.
  Stream<BedrockSessionEvent> stream(
    String threadId, {
    List<String>? eventDeltas,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _stream(
    _transport,
    '${_thread(threadId)}/stream',
    eventDeltas,
    betas,
    abortTrigger,
    threadId: threadId,
  );
}

BedrockPage<BedrockSessionEvent> _events(Map<String, dynamic> json) =>
    BedrockPage.fromJson(json, BedrockSessionEvent.fromJson);

Stream<BedrockSessionEvent> _stream(
  BedrockTransport transport,
  String path,
  List<String>? deltas,
  List<String> betas,
  Future<void>? abort, {
  String? threadId,
}) {
  transport.ensureNotClosed?.call();
  return getResourceEventStream(
    transport,
    '/v1/$path',
    BedrockSessionEvent.fromJson,
    headers: {...transport.headers(betas), 'accept': 'text/event-stream'},
    queryParams: {'event_deltas[]': ?deltas},
    abortTrigger: abort,
    isTerminal: (event) =>
        event.type == 'session.status_terminated' ||
        event.type == 'session.deleted' ||
        threadId != null &&
            event.type == 'session.thread_status_terminated' &&
            event.sessionThreadId == threadId,
  );
}
