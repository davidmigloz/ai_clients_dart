// ignore_for_file: avoid_print
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';

/// Exercises cloud calls offline. Never embed workspace secrets in a frontend.
Future<void> main() async {
  final mock = MockClient(
    (request) async => switch (request.url.path) {
      '/v1/web-filters/config' => http.Response(
        '{"block_by_default":null}',
        200,
      ),
      '/v2/agents/sessions' => http.Response(
        '{"agent_session":{"agent_session_id":"s"},"initial_turn":{"id":"t"}}',
        200,
      ),
      '/v1/secrets/workspaces/demo/registry' => http.Response('', 204),
      _ => throw StateError('Unexpected call'),
    },
  );
  final client = MistralClient.withApiKey('offline', httpClient: mock);
  try {
    final mode = await client.webFilters.getConfig();
    print(mode == null ? 'No domain policy' : 'Block by default: $mode');
    final opened = await client.studioSessions.create(
      agentName: 'assistant',
      text: 'Which files changed?',
      idempotencyKey: '8ac6a506-e096-435e-971b-fe55f4a23521',
    );
    final session = opened['agent_session'] as Map<String, dynamic>;
    print('Opened session ${session['agent_session_id']}');
    await client.workspaceSecrets.put(
      workspaceId: 'demo',
      name: 'registry',
      value: '{"auths":{}}',
    );
  } finally {
    client.close();
    mock.close();
  }
}
