import 'base_resource.dart';
import 'cloud_path.dart';
import 'platform_resource.dart';

/// Sessions for deployed Studio agents. This is separate from v1 Conversations.
///
/// The initial turn and follow-ups accept text. The guide does not define
/// a closed event schema, so preserve the original envelopes for callers.
final class StudioSessionsResource extends ResourceBase with PlatformResource {
  /// Creates a Studio sessions resource.
  StudioSessionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _path = '/v2/agents/sessions';

  static Map<String, dynamic> _object(Object? json) {
    if (json is Map<String, dynamic>) return json;
    throw const FormatException('Expected a Studio response object.');
  }

  static List<Map<String, String>> _content(String text) => [
    {'type': 'text', 'text': text},
  ];

  /// Opens a session and starts its initial turn. Use a fresh idempotency
  /// key for each logical turn and reuse it only for retries.
  Future<Map<String, dynamic>> create({
    required String agentName,
    required String text,
    required String idempotencyKey,
  }) => requestPlatform(
    'POST',
    _path,
    _object,
    body: {
      'idempotency_key': idempotencyKey,
      'agent_name': agentName,
      'session_protocol': 'session_v1',
      'initial_turn': {'message': _content(text)},
    },
    redactErrorBody: true,
  );

  /// Retrieves session metadata, including patched_agent_id when present.
  Future<Map<String, dynamic>> get({required String sessionId}) =>
      requestPlatform(
        'GET',
        '$_path/${cloudSegment(sessionId)}',
        _object,
        redactErrorBody: true,
      );

  /// Starts a follow-up turn in the same session.
  Future<Map<String, dynamic>> startTurn({
    required String sessionId,
    required String text,
    required String idempotencyKey,
  }) => requestPlatform(
    'POST',
    '$_path/${cloudSegment(sessionId)}/turn/start',
    _object,
    body: {
      'idempotency_key': idempotencyKey,
      'source': 'agents_sdk',
      'message': _content(text),
    },
    redactErrorBody: true,
  );

  /// Reads a page of events. Pass the last event's sequence as [cursor].
  /// An empty page need not mean the requested turn has terminated.
  Future<Map<String, dynamic>> history({
    required String sessionId,
    String? cursor,
    int limit = 200,
  }) => requestPlatform(
    'GET',
    '$_path/${cloudSegment(sessionId)}/events/history',
    _object,
    query: {'cursor': ?cursor, 'limit': limit.toString()},
    redactErrorBody: true,
  );
}
