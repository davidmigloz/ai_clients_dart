import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _agents = 'managed-agents-2026-04-01';
const _memory = 'agent-memory-2026-07-22';
const _dreams = 'dreaming-2026-04-21';

void main() {
  late AnthropicClient client;
  late MockHttpClient transport;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('fixture'),
        defaultHeaders: {
          'Anthropic-Beta': ' configured , configured, ,second ',
        },
        workspaceId: 'workspace',
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
  });

  final routes = <(String, String, Future<void> Function())>[
    ('agents', _agents, () => client.agents.retrieve('id')),
    ('sessions', _agents, () => client.sessions.retrieve('id')),
    ('resources', _agents, () => client.sessions.resources('s').retrieve('id')),
    ('threads', _agents, () => client.sessions.threads('s').retrieve('id')),
    ('session events', _agents, () => client.sessions.events('s').list()),
    (
      'thread events',
      _agents,
      () => client.sessions.threads('s').events('t').list(),
    ),
    (
      'session SSE',
      _agents,
      () => client.sessions.events('s').stream().drain<void>(),
    ),
    (
      'thread SSE',
      _agents,
      () => client.sessions.threads('s').events('t').stream().drain<void>(),
    ),
    ('deployments', _agents, () => client.deployments.retrieve('id')),
    ('deployment runs', _agents, () => client.deploymentRuns.retrieve('id')),
    ('environments', _agents, () => client.environments.retrieve('id')),
    ('vaults', _agents, () => client.vaults.retrieve('id')),
    (
      'credentials',
      _agents,
      () => client.vaults.credentials('v').retrieve('id'),
    ),
    ('dreams', _dreams, () => client.dreams.retrieve('id')),
    ('stores', _memory, () => client.memoryStores.retrieve('id')),
    (
      'memories',
      _memory,
      () => client.memoryStores.memories('m').retrieve('id'),
    ),
    (
      'versions',
      _memory,
      () => client.memoryStores.memoryVersions('m').retrieve('id'),
    ),
  ];
  for (final (label, feature, call) in routes) {
    test('$label retains configured selectors and failure metadata', () async {
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {'type': 'not_found_error', 'message': 'missing'},
        },
        statusCode: 404,
        headers: {'request-id': 'req'},
      );
      await expectLater(
        call(),
        throwsA(
          isA<ApiException>().having((e) => e.requestId, 'requestId', 'req'),
        ),
      );
      final req = transport.requests.single;
      expect(req.headers['anthropic-beta'], 'configured,second,$feature');
      expect(req.headers['anthropic-workspace-id'], 'workspace');
      expect(req.headers['x-api-key'], 'fixture');
    });
  }
  test(
    'per-call overrides replace defaults and retain the required selector once',
    () async {
      transport.queueJsonResponse({'data': <Object>[], 'next_page': null});
      final result = await client.environments.list(
        betas: const ['caller,$_agents', 'caller'],
        workspaceId: 'other',
      );
      expect(result.data, isEmpty);
      final req = transport.requests.single;
      expect(req.headers['anthropic-beta'], 'caller,$_agents');
      expect(req.headers['anthropic-workspace-id'], 'other');
    },
  );

  for (final (caller, expected) in [
    ('managed-agents-extra-feature', 'managed-agents-extra-feature,$_agents'),
    ('managed-agents-2099-01-01', 'managed-agents-2099-01-01'),
  ]) {
    test('scoped Files distinguishes a dated selector from $caller', () async {
      transport.queueJsonResponse({'data': <Object>[], 'next_page': null});
      await client.files.list(scopeId: 'session', betas: [caller]);
      final req = transport.requests.single;
      expect(req.headers['anthropic-beta'], expected);
      expect(req.url.queryParameters['scope_id'], 'session');
    });
  }
}
