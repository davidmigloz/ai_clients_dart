import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../helpers/agents/agent_session_run.dart';
import '../models/agents/agent_enums.dart';
import '../models/agents/agent_json_helpers.dart';
import '../models/agents/agent_session_models.dart';
import '../models/agents/agent_subagent_list.dart';
import '../utils/http_error_response.dart';
import '../utils/private_agent_inspection_http.dart';
import '../utils/private_audio_http.dart';
import 'agent_environment_files_resource.dart';
import 'agent_session_stream.dart';
import 'base_resource.dart';
import 'speech_stream_transport.dart';

/// Raw durable sessions under `client.agents.sessions`.
///
/// Creating or observing a session does not execute local callbacks. A caller
/// owns required-action handling and optional self-hosted executor connectivity.
/// Cancelling observation leaves durable work running; cancellation input and
/// session deletion are separate explicitly submitted lifecycle actions.
class AgentSessionsResource extends ResourceBase with _AgentSessionHttp {
  AgentOutcomeEvaluationsResource? _evaluations;

  /// Read-only history scoped to a session and outcome.
  AgentOutcomeEvaluationsResource get evaluations {
    ensureNotClosed?.call();
    return _evaluations ??= AgentOutcomeEvaluationsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  AgentSessionArtifactsResource? _artifacts;

  /// Published immutable artifacts; lifetime is independent of the environment.
  AgentSessionArtifactsResource get artifacts {
    ensureNotClosed?.call();
    return _artifacts ??= AgentSessionArtifactsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
      streamClientFactory: streamClientFactory,
    );
  }

  /// Creates a resource using the ordinary client policy and transport.
  AgentSessionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  AgentSessionSubagentsResource? _subagents;

  /// Child state and history, separate from coordinator history. Inspection does
  /// not execute, resume, interrupt or close a child, or replay historical tools.
  AgentSessionSubagentsResource get subagents {
    ensureNotClosed?.call();
    return _subagents ??= AgentSessionSubagentsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  AgentSessionEventsResource? _events;

  /// Live event observation and manual event submission.
  AgentSessionEventsResource get events {
    ensureNotClosed?.call();
    return _events ??= AgentSessionEventsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
      streamClientFactory: streamClientFactory,
    );
  }

  AgentSessionItemsResource? _items;
  AgentSessionTurnsResource? _turns;
  AgentSessionTracesResource? _traces;

  /// Root-agent history, including coordinator interactions with children.
  AgentSessionItemsResource get items {
    ensureNotClosed?.call();
    return _items ??= AgentSessionItemsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Root turns and their persisted items; historical actions are not replayed.
  AgentSessionTurnsResource get turns {
    ensureNotClosed?.call();
    return _turns ??= AgentSessionTurnsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Currently published OTLP traces, with root-turn ID pagination.
  AgentSessionTracesResource get traces {
    ensureNotClosed?.call();
    return _traces ??= AgentSessionTracesResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Lazily follows one new root turn on an idle durable session.
  ///
  /// Requires one application input writer. Readiness precedes input submission;
  /// initial idle and child terminals cannot finish it. Use the returned run's
  /// nextEvent() for controlled pulls, or events for single Stream consumption.
  /// Breaking/canceling observation does not cancel/delete backend work. Raw
  /// events.create remains available for active-session steering and actions.
  AgentSessionRun stream(
    String sessionId, {
    required AgentSessionInitialInput input,
    bool? includeObfuscation,
    String? idempotencyKey,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    Map<String, AgentToolHandler> toolHandlers = const {},
    AgentToolErrorObserver? onToolError,
    int maxToolCalls = 1024,
    int maxBufferedEvents = 256,
    int maxBufferedBytes = 1024 * 1024,
  }) {
    ensureNotClosed?.call();
    _sessionPath(sessionId);
    return AgentSessionRun(
      sessions: this,
      sessionId: sessionId,
      input: input,
      includeObfuscation: includeObfuscation,
      idempotencyKey: idempotencyKey,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
      toolHandlers: toolHandlers,
      onToolError: onToolError,
      maxToolCalls: maxToolCalls,
      maxBufferedEvents: maxBufferedEvents,
      maxBufferedBytes: maxBufferedBytes,
    );
  }

  /// Lazily creates and follows one initial root turn with optional local tools.
  /// Omitted/true stream selects SSE; explicit false rejects before HTTP.
  /// Tool callbacks remain separate from canonical wire definitions.
  AgentSessionRun createRun(
    CreateAgentSessionRequest request, {
    Map<String, AgentToolHandler> toolHandlers = const {},
    AgentToolErrorObserver? onToolError,
    String? idempotencyKey,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    int maxToolCalls = 1024,
    int maxBufferedEvents = 256,
    int maxBufferedBytes = 1024 * 1024,
  }) {
    ensureNotClosed?.call();
    return AgentSessionRun.create(
      sessions: this,
      request: request,
      toolHandlers: toolHandlers,
      onToolError: onToolError,
      idempotencyKey: idempotencyKey,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
      maxToolCalls: maxToolCalls,
      maxBufferedEvents: maxBufferedEvents,
      maxBufferedBytes: maxBufferedBytes,
    );
  }

  /// Creates a session with HTTP 201 JSON.
  ///
  /// Inline configuration needs a model when `agentId` is omitted. Environment
  /// `none` requires initial input. A saved agent, vault or prewarmed environment
  /// is optional. Use [createStream] for SSE; `stream: true` is rejected here.
  Future<AgentSession> create(
    CreateAgentSessionRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    request.validate();
    if (request.stream == true) {
      throw const FormatException(
        'Use createStream for streamed session creation',
      );
    }
    return _json(
      'POST',
      '/agents/sessions',
      AgentSession.fromJson,
      expectedStatus: 201,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Creates a session with HTTP 201 SSE and explicit `stream: true`.
  ///
  /// The raw stream continues across idle and turn boundaries until HTTP EOF or
  /// local cancellation. EOF is not proof of completed work. Retrieve current
  /// state after an uncertain disconnect. Streamed hosted/none creation requires
  /// initial input; self-hosted creation can wait for an executor connection.
  Stream<AgentSessionEvent> createStream(
    CreateAgentSessionRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    void Function()? onReady,
  }) {
    ensureNotClosed?.call();
    final streamed = request.copyWith(stream: true)..validate();
    return _observe(
      'POST',
      '/agents/sessions',
      expectedStatus: 201,
      body: streamed.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
      onReady: onReady,
    );
  }

  /// Lists one page, retaining the same order, agent and metadata filters when
  /// advancing with [after].
  ///
  /// [metadata] requires exact string matches for every supplied pair and is
  /// encoded as `metadata[key]=value`. At most 16 pairs are accepted; keys are
  /// 1–64 characters and values at most 512 characters. Keys and values must be
  /// valid Unicode. An omitted or empty map adds no metadata filters. New
  /// sessions and metadata updates may take time to appear in filtered results.
  /// Use [fleetId] to restrict results to one fleet, as in the official SDKs.
  Future<AgentSessionList> list({
    int? limit,
    AgentListOrder? order,
    String? after,
    String? agentId,
    String? fleetId,
    Map<String, String>? metadata,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    if (limit != null) {
      validateAgentInt(limit, 'Sessions list.limit', min: 1, max: 100);
    }
    if (order != null) {
      validateAgentEnum(order.value, const [
        'asc',
        'desc',
      ], 'Sessions list.order');
    }
    if (after != null) {
      validateAgentLength(after, 'Sessions list.after', max: 1048576);
    }
    if (fleetId != null) {
      validateAgentLength(fleetId, 'Sessions list.fleetId', max: 1048576);
    }
    if (agentId != null) {
      validateAgentLength(agentId, 'Sessions list.agentId', max: 1048576);
    }
    if (metadata != null) {
      validateAgentCount(metadata.length, 'Sessions list.metadata', max: 16);
      for (final entry in metadata.entries) {
        validateAgentLength(
          entry.key,
          'Sessions list.metadata key',
          min: 1,
          max: 64,
        );
        validateAgentLength(
          entry.value,
          'Sessions list.metadata value',
          max: 512,
        );
        // URI encoding replaces lone UTF-16 surrogates with U+FFFD. Exact
        // metadata matching must reject values that cannot round-trip intact.
        if (Uri.decodeQueryComponent(Uri.encodeQueryComponent(entry.key)) !=
                entry.key ||
            Uri.decodeQueryComponent(Uri.encodeQueryComponent(entry.value)) !=
                entry.value) {
          throw const FormatException(
            'Sessions list.metadata: expected valid Unicode keys and values',
          );
        }
      }
    }
    return _json(
      'GET',
      '/agents/sessions',
      AgentSessionList.fromJson,
      query: {
        if (limit != null) 'limit': limit.toString(),
        if (order != null) 'order': order.value,
        'after': ?after,
        'agent_id': ?agentId,
        'fleet_id': ?fleetId,
        for (final entry in metadata?.entries ?? <MapEntry<String, String>>[])
          'metadata[${entry.key}]': entry.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves current state without inferring completion from HTTP acceptance.
  Future<AgentSession> retrieve(
    String sessionId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      _sessionPath(sessionId),
      AgentSession.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Updates metadata, settings for future turns, and the session spending cap.
  ///
  /// Omission retains state. Metadata replaces the full map; explicit null clears
  /// it. Agent tools may be omitted, replaced, or cleared with null/an empty list.
  /// Review applies to new root turns; existing turns and their subagents keep
  /// their review mode. A null spending cap removes the limit without resetting
  /// recorded spend.
  Future<AgentSession> update(
    String sessionId,
    UpdateAgentSessionRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = _sessionPath(sessionId);
    request.validate();
    return _json(
      'POST',
      path,
      AgentSession.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes public session state and may stop an active turn.
  ///
  /// If an active turn blocks deletion, cancel it and wait before retrying.
  /// Physical cleanup may continue asynchronously. External self-hosted compute
  /// cleanup remains the caller's responsibility.
  Future<DeletedAgentSession> delete(
    String sessionId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'DELETE',
      _sessionPath(sessionId),
      DeletedAgentSession.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Persistent live observation and raw input submission for durable sessions.
class AgentSessionEventsResource extends ResourceBase with _AgentSessionHttp {
  /// Creates an event resource sharing ordinary client authentication/context.
  AgentSessionEventsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  /// Observes HTTP 200 SSE with no replay cursor or automatic reconnection.
  ///
  /// Subscribe before submitting work to receive early events. Idle, required
  /// action and turn completion are typed events and do not close observation.
  /// Cancel/abort releases only this observer; no cancel/delete input is sent.
  /// [onReady] runs synchronously once successful SSE headers have been checked,
  /// before event delivery. It does not wait for a first event or promise replay.
  /// Set [includeObfuscation] to override server-generated event padding.
  /// When awaiting readiness, also handle the stream's error/completion path;
  /// failed or canceled setup never calls [onReady]. A callback failure closes
  /// the observation with private diagnostics and the original explicit cause.
  /// Its return is ignored; use it only to complete a local readiness signal.
  Stream<AgentSessionEvent> stream(
    String sessionId, {
    bool? includeObfuscation,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    void Function()? onReady,
  }) {
    ensureNotClosed?.call();
    return _observe(
      'GET',
      '${_sessionPath(sessionId)}/events',
      query: includeObfuscation == null
          ? null
          : {'include_obfuscation': includeObfuscation.toString()},
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
      onReady: onReady,
    );
  }

  /// Submits raw input; HTTP 202 with no JSON result confirms acceptance only.
  ///
  /// [idempotencyKey] has 1–256 Unicode characters. Reuse it for an application's
  /// retry of the same logical input. No event-retention duration is promised.
  /// Authentication form-value submissions run transport once, even if configured
  /// interceptors try to retry. After uncertain delivery, retrieve current required
  /// actions before choosing another submission. The client never saves form
  /// values to a local history or calls an approval/tool callback automatically.
  /// Set [allowRetries] false for a caller-owned once-only submission policy;
  /// true never enables retries for authentication values.
  Future<void> create(
    String sessionId,
    CreateAgentSessionEventsRequest request, {
    String? idempotencyKey,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    bool allowRetries = true,
  }) {
    ensureNotClosed?.call();
    final path = '${_sessionPath(sessionId)}/events';
    request.validate();
    if (idempotencyKey != null) {
      validateAgentLength(
        idempotencyKey,
        'Session events idempotencyKey',
        min: 1,
        max: 256,
      );
    }
    final headers = {...?additionalHeaders};
    if (idempotencyKey != null) {
      headers.removeWhere((key, _) => key.toLowerCase() == 'idempotency-key');
      headers['Idempotency-Key'] = idempotencyKey;
    }
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'idempotency-key') {
        validateAgentLength(
          entry.value,
          'Session events idempotencyKey',
          min: 1,
          max: 256,
        );
      }
    }
    final containsAuthentication = request.events.any(
      (event) =>
          event is AgentSessionApprovalResultInput &&
          event.response is AgentSessionBrowserAuthenticationSubmit,
    );
    return _sendResponse(
      'POST',
      path,
      expectedStatus: 202,
      body: request.toJson(),
      additionalHeaders: headers,
      abortTrigger: abortTrigger,
      allowRetries: allowRetries && !containsAuthentication,
      validateIdempotencyKey: true,
    ).then<void>((_) {});
  }
}

String _sessionPath(String id) {
  validateAgentLength(id, 'Agents sessionId', max: 1048576);
  if (id.isEmpty || id == '.' || id == '..') {
    throw const FormatException('Agents sessionId: expected an opaque segment');
  }
  try {
    return '/agents/sessions/${Uri.encodeComponent(id)}';
  } on ArgumentError {
    throw const FormatException(
      'Agents sessionId: expected an encodable segment',
    );
  }
}

mixin _AgentSessionHttp on ResourceBase {
  Future<T> _json<T>(
    String method,
    String path,
    T Function(Map<String, dynamic>) parse, {
    int expectedStatus = 200,
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) =>
      _sendResponse(
        method,
        path,
        expectedStatus: expectedStatus,
        body: body,
        query: query,
        additionalHeaders: additionalHeaders,
        abortTrigger: abortTrigger,
      ).then(
        (response) =>
            parsePrivateAudioResponse(response, parse, 'Agents session'),
      );

  Future<http.Response> _sendResponse(
    String method,
    String path, {
    int expectedStatus = 200,
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    bool allowRetries = true,
    bool validateIdempotencyKey = false,
  }) async {
    final callerHeaders = additionalHeaders == null
        ? null
        : Map<String, String>.unmodifiable(additionalHeaders);
    String? callerIdempotencyKey;
    if (validateIdempotencyKey && callerHeaders != null) {
      for (final entry in callerHeaders.entries) {
        if (entry.key.toLowerCase() == 'idempotency-key') {
          callerIdempotencyKey = entry.value;
        }
      }
    }
    await checkPrivateAudioAbort(abortTrigger, 'Agents sessions');
    final request = http.Request(
      method,
      requestBuilder.buildUrl(path, queryParams: query),
    );
    request.headers.addAll(
      privateAgentInspectionExternal(
        request,
        () => requestBuilder.buildBetaHeaders(
          betaFeature: 'agents=v1',
          additionalHeaders: callerHeaders,
        ),
      ),
    );
    request.headers['openai-beta'] = 'agents=v1';
    request.headers['accept'] = 'application/json';
    if (callerIdempotencyKey != null) {
      request.headers['idempotency-key'] = callerIdempotencyKey;
    }
    if (validateIdempotencyKey) {
      if (request.headers['idempotency-key'] case final key?) {
        validateAgentLength(
          key,
          'Session events idempotencyKey',
          min: 1,
          max: 256,
        );
      }
    }
    if (body == null) {
      request.headers.remove('content-type');
    } else {
      request
        ..headers['content-type'] = 'application/json; charset=utf-8'
        ..encoding = utf8
        ..bodyBytes = utf8.encode(jsonEncode(body));
    }
    final response = await sendPrivateAudioRequest(
      request,
      interceptorChain: interceptorChain,
      context: 'Agents session',
      abortTrigger: abortTrigger,
      allowRetries: allowRetries,
    );
    if (response.statusCode != expectedStatus) {
      throw ParseException(
        message:
            'Unexpected Agents session success status; expected $expectedStatus.',
        responseBody: utf8.decode(response.bodyBytes, allowMalformed: true),
      );
    }
    return response;
  }

  Stream<AgentSessionEvent> _observe(
    String method,
    String path, {
    int expectedStatus = 200,
    Map<String, dynamic>? body,
    Map<String, String>? query,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    void Function()? onReady,
  }) {
    String? callerKey;
    for (final entry
        in additionalHeaders?.entries ?? const <MapEntry<String, String>>[]) {
      if (entry.key.toLowerCase() == 'idempotency-key') callerKey = entry.value;
    }
    if (callerKey != null) {
      validateAgentLength(
        callerKey,
        'Session observation idempotencyKey',
        min: 1,
        max: 256,
      );
    }
    return decodeAgentSessionEvents(
      openPrivateByteStream(
        httpClient: httpClient,
        streamClientFactory: streamClientFactory,
        requestBuilder: requestBuilder,
        method: method,
        endpoint: path,
        query: query,
        body: body,
        additionalHeaders: additionalHeaders,
        idempotencyKey: callerKey,
        betaFeature: 'agents=v1',
        accept: 'text/event-stream',
        timeout: config.timeout,
        context: 'Agents session observation',
        parseError: (response) =>
            parseHttpErrorResponse(response, request: response.request!),
        validateResponse: (response) {
          if (response.statusCode != expectedStatus) {
            throw ParseException(
              message:
                  'Unexpected Agents session SSE status; expected $expectedStatus.',
            );
          }
        },
        onReady: onReady,
        ensureNotClosed: ensureNotClosed,
        abortTrigger: abortTrigger,
        timeoutResponseBody: false,
      ),
    );
  }
}

/// ID cursors are exclusive in the selected order. These are persisted root-agent records; each child has a separate history. They are not authority to replay old tool or approval actions.
class AgentSessionItemsResource extends ResourceBase with _AgentSessionHttp {
  /// Creates a history resource sharing ordinary client policy and ownership.
  AgentSessionItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Reads one available page; keep the same order/context when using lastId.
  Future<AgentSessionItemList> list(
    String sessionId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = _sessionPath(sessionId);
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      '$path/items',
      AgentSessionItemList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// ID cursors are exclusive in the selected order. These are persisted root-agent records; each child has a separate history. They are not authority to replay old tool or approval actions.
class AgentSessionTurnsResource extends ResourceBase with _AgentSessionHttp {
  /// Creates a history resource sharing ordinary client policy and ownership.
  AgentSessionTurnsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });
  AgentSessionTurnItemsResource? _items;

  /// Items belonging to one root-agent turn.
  AgentSessionTurnItemsResource get items {
    ensureNotClosed?.call();
    return _items ??= AgentSessionTurnItemsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Retrieves status/timestamps/usage/error; a terminal turn is distinct from session idle.
  Future<AgentSessionTurn> retrieve(
    String sessionId,
    String turnId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      _turnPath(sessionId, turnId),
      AgentSessionTurn.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Reads one available page; keep the same order/context when using lastId.
  Future<AgentSessionTurnList> list(
    String sessionId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = _sessionPath(sessionId);
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      '$path/turns',
      AgentSessionTurnList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// ID cursors are exclusive in the selected order. These are persisted root-agent records; each child has a separate history. They are not authority to replay old tool or approval actions.
class AgentSessionTurnItemsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Creates a history resource sharing ordinary client policy and ownership.
  AgentSessionTurnItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Reads one available page; keep the same order/context when using lastId.
  Future<AgentSessionItemList> list(
    String sessionId,
    String turnId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = _turnPath(sessionId, turnId);
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      '$path/items',
      AgentSessionItemList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Pages can contain fewer traces than requested to stay within the 16 MiB
/// response limit. The service returns `trace_too_large` when the first trace
/// individually exceeds the limit or cannot fit. Pages skip unpublished traces
/// and never wait for later updates. IDs are root-turn anchors. Trace export
/// requires organization or project permission.
class AgentSessionTracesResource extends ResourceBase with _AgentSessionHttp {
  /// Creates a history resource sharing ordinary client policy and ownership.
  AgentSessionTracesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Reads one available page; keep the same order/context when using lastId.
  Future<AgentSessionTraceList> list(
    String sessionId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = _sessionPath(sessionId);
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      '$path/traces',
      AgentSessionTraceList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

String _turnPath(String sessionId, String turnId) =>
    '${_sessionPath(sessionId)}/turns/${_opaqueTurnId(turnId)}';
String _opaqueTurnId(String id) {
  validateAgentLength(id, 'Agents turnId', max: 1048576);
  if (id.isEmpty || id == '.' || id == '..') {
    throw const FormatException('Agents turnId: expected an opaque segment');
  }
  try {
    return Uri.encodeComponent(id);
  } on ArgumentError {
    throw const FormatException('Agents turnId: expected an encodable segment');
  }
}

Map<String, String> _historyQuery({
  int? limit,
  AgentListOrder? order,
  String? after,
}) {
  if (limit != null) {
    validateAgentInt(limit, 'Agents history.limit', min: 1, max: 100);
  }
  if (order != null) {
    validateAgentEnum(order.value, const [
      'asc',
      'desc',
    ], 'Agents history.order');
  }
  if (after != null) {
    validateAgentLength(after, 'Agents history.after', max: 1048576);
  }
  return {
    if (limit != null) 'limit': limit.toString(),
    if (order != null) 'order': order.value,
    'after': ?after,
  };
}

/// Service-owned child state and history; root coordinator history is separate.
/// There are no child create/resume/interrupt/close actions in this resource.
/// Closed children may resume: openedAt remains stable and closedAt becomes null.
class AgentSessionSubagentsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Shares ordinary authentication, project, HTTP policy and borrowed transport.
  AgentSessionSubagentsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });
  AgentSessionSubagentItemsResource? _items;

  /// Child item history.
  AgentSessionSubagentItemsResource get items {
    ensureNotClosed?.call();
    return _items ??= AgentSessionSubagentItemsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  AgentSessionSubagentTurnsResource? _turns;

  /// Child turn history and individual turn items.
  AgentSessionSubagentTurnsResource get turns {
    ensureNotClosed?.call();
    return _turns ??= AgentSessionSubagentTurnsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Reads one ID page. Advance with lastId while retaining order and context.
  Future<AgentSessionSubagentList> list(
    String sessionId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = '${_sessionPath(sessionId)}/subagents';
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      path,
      AgentSessionSubagentList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves received service state. Does not generate local transitions.
  Future<AgentSessionSubagent> retrieve(
    String sessionId,
    String subagentId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      _subagentPath(sessionId, subagentId),
      AgentSessionSubagent.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Persisted child items. Historical tool calls never authorize automatic replay.
class AgentSessionSubagentItemsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Shares ordinary authentication, project, HTTP policy and borrowed transport.
  AgentSessionSubagentItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Reads one ID page. Advance with lastId while retaining order and context.
  Future<AgentSessionItemList> list(
    String sessionId,
    String subagentId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = '${_subagentPath(sessionId, subagentId)}/items';
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      path,
      AgentSessionItemList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Persisted child turns, with independent status/timestamps/error/usage.
class AgentSessionSubagentTurnsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Shares ordinary authentication, project, HTTP policy and borrowed transport.
  AgentSessionSubagentTurnsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });
  AgentSessionSubagentTurnItemsResource? _items;

  /// Items belonging to one child turn.
  AgentSessionSubagentTurnItemsResource get items {
    ensureNotClosed?.call();
    return _items ??= AgentSessionSubagentTurnItemsResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
  }

  /// Reads one ID page. Advance with lastId while retaining order and context.
  Future<AgentSessionTurnList> list(
    String sessionId,
    String subagentId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = '${_subagentPath(sessionId, subagentId)}/turns';
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      path,
      AgentSessionTurnList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves received service state. Does not generate local transitions.
  Future<AgentSessionTurn> retrieve(
    String sessionId,
    String subagentId,
    String turnId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      _subagentTurnPath(sessionId, subagentId, turnId),
      AgentSessionTurn.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Persisted items from one child turn, separate from root turns.
class AgentSessionSubagentTurnItemsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Shares ordinary authentication, project, HTTP policy and borrowed transport.
  AgentSessionSubagentTurnItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Reads one ID page. Advance with lastId while retaining order and context.
  Future<AgentSessionItemList> list(
    String sessionId,
    String subagentId,
    String turnId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final path = '${_subagentTurnPath(sessionId, subagentId, turnId)}/items';
    final query = _historyQuery(limit: limit, order: order, after: after);
    return _json(
      'GET',
      path,
      AgentSessionItemList.fromJson,
      query: query,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

String _subagentPath(String sessionId, String subagentId) =>
    '${_sessionPath(sessionId)}/subagents/${_subagentId(subagentId)}';
String _subagentTurnPath(String sessionId, String subagentId, String turnId) =>
    '${_subagentPath(sessionId, subagentId)}/turns/${_opaqueTurnId(turnId)}';
String _subagentId(String id) {
  validateAgentLength(id, 'Agents subagentId', max: 1048576);
  if (id.isEmpty || id == '.' || id == '..') {
    throw const FormatException(
      'Agents subagentId: expected an opaque segment',
    );
  }
  try {
    return Uri.encodeComponent(id);
  } on ArgumentError {
    throw const FormatException(
      'Agents subagentId: expected an encodable segment',
    );
  }
}

/// Evaluations of a desired outcome, including interrupted and failed attempts.
class AgentOutcomeEvaluationsResource extends ResourceBase
    with _AgentSessionHttp {
  /// Uses the client transport and beta request policy.
  AgentOutcomeEvaluationsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  String _path(String sessionId, String outcomeId) =>
      '${_sessionPath(sessionId)}/outcomes/${_opaqueTurnId(outcomeId)}/evaluations';

  /// Lists an exclusive page, newest first by default.
  Future<AgentOutcomeEvaluationList> list(
    String sessionId,
    String outcomeId, {
    int? limit,
    AgentListOrder? order,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      _path(sessionId, outcomeId),
      AgentOutcomeEvaluationList.fromJson,
      query: _historyQuery(limit: limit, order: order, after: after),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves an evaluation without resuming or modifying the session.
  Future<AgentOutcomeEvaluation> retrieve(
    String sessionId,
    String outcomeId,
    String evaluationId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return _json(
      'GET',
      '${_path(sessionId, outcomeId)}/${_opaqueTurnId(evaluationId)}',
      AgentOutcomeEvaluation.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}
