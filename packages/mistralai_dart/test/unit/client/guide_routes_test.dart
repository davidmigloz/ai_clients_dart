import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

void main() {
  late MistralClient client;
  late List<http.Request> calls;
  Object? result;
  int? status;
  setUp(() {
    calls = [];
    result = null;
    status = null;
    client = MistralClient.withApiKey(
      'fixture',
      httpClient: MockClient((req) async {
        calls.add(req);
        expect(req.headers['authorization'], 'Bearer fixture');
        expect(req.headers.containsKey('x-api-key'), isFalse);
        expect(req.followRedirects, isFalse);
        return http.Response(
          result == null ? '' : jsonEncode(result),
          status ?? (result == null ? 204 : 200),
        );
      }),
    );
    addTearDown(client.close);
  });
  void check(String method, String path, [Object? body]) {
    final req = calls.last;
    expect(req.method, method);
    expect(req.url.toString(), 'https://api.mistral.ai$path');
    if (body != null) {
      expect(req.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(req.body), body);
    } else {
      expect(req.body, isEmpty);
    }
  }

  test('unconfigured, allow and block defaults are distinct', () async {
    for (final mode in [null, false, true]) {
      result = {'block_by_default': mode};
      expect(await client.webFilters.getConfig(), mode);
      check('GET', '/v1/web-filters/config');
      if (mode != null) {
        result = null;
        await client.webFilters.setConfig(blockByDefault: mode);
        check('PUT', '/v1/web-filters/config', {'block_by_default': mode});
      }
    }
    result = <String, dynamic>{};
    await expectLater(client.webFilters.getConfig(), throwsFormatException);
  });

  for (final entry in {
    WebFilterList.allowed: 'allowed',
    WebFilterList.blocked: 'blocked',
  }.entries) {
    test('manage ${entry.value} domains', () async {
      final filters = client.webFilters;
      final list = entry.key;
      final path = '/v1/web-filters/domains/${entry.value}';
      const stored = ['example.com'];
      result = {'domains': stored};
      expect(await filters.add(list, ['Example.com']), stored);
      check('POST', path, {
        'domains': ['Example.com'],
      });
      expect(await filters.list(list), stored);
      check('GET', path);
      result = {'domain': 'example.com'};
      expect(await filters.get(list, 'example.com'), 'example.com');
      check('GET', '$path/example.com');
      result = null;
      await filters.delete(list, 'example.com');
      check('DELETE', '$path/example.com');
      await filters.batchDelete(list, stored);
      check('POST', '$path/batch-delete', {'domains': stored});
    });
  }

  test('invalid additions and missing or conflicting domains', () async {
    final filters = client.webFilters;
    const list = WebFilterList.allowed;
    for (final size in [0, 1001]) {
      await expectLater(
        filters.add(list, List.filled(size, 'a.test')),
        throwsRangeError,
      );
    }
    expect(() => filters.delete(list, '..'), throwsArgumentError);
    expect(calls, isEmpty);
    for (final code in [404, 409, 422]) {
      status = code;
      result = {'message': 'private'};
      await expectLater(
        code == 404
            ? filters.get(list, 'x.test')
            : filters.add(list, ['x.test']),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'status', code),
        ),
      );
    }
  });

  test('Studio session, follow-up, patched agent and cursor history', () async {
    final sessions = client.studioSessions;
    const path = '/v2/agents/sessions';
    result = {
      'agent_session': {'agent_session_id': 's'},
      'initial_turn': {'id': 'one'},
    };
    final opened = await sessions.create(
      agentName: 'assistant',
      text: 'Hi',
      idempotencyKey: 'a',
    );
    expect(opened, result);
    check('POST', path, {
      'agent_name': 'assistant',
      'idempotency_key': 'a',
      'session_protocol': 'session_v1',
      'initial_turn': {
        'message': [
          {'type': 'text', 'text': 'Hi'},
        ],
      },
    });
    result = {'patched_agent_id': 'p'};
    expect((await sessions.get(sessionId: 's'))['patched_agent_id'], 'p');
    check('GET', '$path/s');
    result = {
      'turn': {'id': 'two'},
    };
    expect(
      await sessions.startTurn(
        sessionId: 's',
        text: 'Next',
        idempotencyKey: 'b',
      ),
      result,
    );
    check('POST', '$path/s/turn/start', {
      'idempotency_key': 'b',
      'source': 'agents_sdk',
      'message': [
        {'type': 'text', 'text': 'Next'},
      ],
    });
    result = {
      'events': [
        {
          'sequence': 3,
          'event': {
            'payload': {'type': 'future'},
          },
        },
      ],
    };
    expect(await sessions.history(sessionId: 's'), result);
    check('GET', '$path/s/events/history?limit=200');
    result = {
      'events': [
        {
          'sequence': 4,
          'event': {
            'payload': {
              'type': 'turn_terminated',
              'turn': {
                'id': 'two',
                'termination': {
                  'outcome': 'completed',
                  'output': [
                    {'type': 'text', 'text': 'OK'},
                  ],
                },
              },
            },
          },
        },
      ],
    };
    expect(
      await sessions.history(sessionId: 's', cursor: '3', limit: 1),
      result,
    );
    check('GET', '$path/s/events/history?cursor=3&limit=1');
  });
  test(
    'secret writes suppress echoed errors, never follow redirects and respect disposal',
    () async {
      Future<void> put() => client.workspaceSecrets.put(
        workspaceId: 'w',
        name: 'my registry',
        value: 'private',
      );
      await put();
      check('PUT', '/v1/secrets/workspaces/w/my%20registry', {
        'value': 'private',
      });
      result = {'message': 'private'};
      for (final code in [307, 403]) {
        status = code;
        await expectLater(
          put(),
          throwsA(
            isA<ApiException>()
                .having(
                  (e) => e.toString(),
                  'diagnostics',
                  isNot(contains('private')),
                )
                .having((e) => e.details, 'details', isEmpty)
                .having(
                  (e) => e.responseMetadata?.bodyExcerpt,
                  'excerpt',
                  code == 307 ? isNull : equals('[REDACTED]'),
                ),
          ),
        );
      }
      client.close();
      await expectLater(put(), throwsStateError);
      expect(calls, hasLength(3));
    },
  );
  test('a transport cannot echo a secret through exceptions or logs', () async {
    final records = <LogRecord>[];
    final previous = Logger.root.level;
    Logger.root.level = Level.ALL;
    final subscription = Logger.root.onRecord.listen(records.add);
    addTearDown(() async {
      Logger.root.level = previous;
      await subscription.cancel();
    });
    final mock = MockClient((req) {
      throw http.ClientException('send failed: ${req.body}');
    });
    final sensitive = MistralClient(
      config: const MistralConfig(
        authProvider: ApiKeyProvider('offline'),
        retryPolicy: RetryPolicy(maxRetries: 0),
        logLevel: Level.ALL,
      ),
      httpClient: mock,
    );
    addTearDown(sensitive.close);
    await expectLater(
      sensitive.workspaceSecrets.put(
        workspaceId: 'demo',
        name: 'registry',
        value: 'synthetic-secret',
      ),
      throwsA(
        isA<http.ClientException>().having(
          (e) => e.toString(),
          'description',
          isNot(contains('synthetic-secret')),
        ),
      ),
    );
    expect(records.where((r) => r.level == Level.WARNING), isNotEmpty);
    expect(
      records.map((r) => r.message).join(),
      isNot(contains('synthetic-secret')),
    );
  });
  test(
    'sensitive requests preserve transport timeout type and duration',
    () async {
      const duration = Duration(seconds: 9);
      final mock = MockClient((req) {
        throw async.TimeoutException(req.body, duration);
      });
      final sensitive = MistralClient(
        config: const MistralConfig(
          authProvider: ApiKeyProvider('offline'),
          retryPolicy: RetryPolicy(maxRetries: 0),
        ),
        httpClient: mock,
      );
      addTearDown(sensitive.close);
      await expectLater(
        sensitive.workspaceSecrets.put(
          workspaceId: 'demo',
          name: 'registry',
          value: 'synthetic-secret',
        ),
        throwsA(
          isA<async.TimeoutException>()
              .having((e) => e.duration, 'duration', duration)
              .having(
                (e) => e.toString(),
                'description',
                isNot(contains('synthetic-secret')),
              ),
        ),
      );
    },
  );
}
