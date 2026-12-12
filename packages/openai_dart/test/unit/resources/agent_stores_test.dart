import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'public store and note resources cover all fifteen operations',
    () async {
      final requests = <http.Request>[];
      final client = OpenAIClient.withApiKey(
        'synthetic-agent',
        httpClient: MockClient((req) async {
          requests.add(req);
          expect(req.headers['openai-beta'], 'agents=v1');
          expect(req.headers['authorization'], 'Bearer synthetic-agent');
          final p = req.url.path;
          return http.Response(
            jsonEncode(switch (p) {
              '/v1/agents/history_stores/s/sessions' => {
                'object': 'page',
                'data': <Object?>[],
                'next': null,
                'has_more': false,
              },
              '/v1/agents/memory_stores/s/notes' when req.method == 'GET' => {
                'object': 'list',
                'data': [_noteMetadata],
                'first_id': 'note-fixture',
                'last_id': 'note-fixture',
                'has_more': false,
              },
              '/v1/agents/memory_stores/s/notes' ||
              '/v1/agents/memory_stores/s/notes/n'
                  when req.method != 'DELETE' =>
                {..._noteMetadata, 'content': 'Fixture note'},
              '/v1/agents/memory_stores/s/notes/n' => {
                'id': 'n',
                'deleted': true,
              },
              '/v1/agents/history_stores/s' when req.method == 'DELETE' => {
                'id': 's',
                'deleted': true,
              },
              '/v1/agents/history_stores' ||
              '/v1/agents/memory_stores' when req.method == 'GET' => {
                'object': 'page',
                'data': [_store],
                'next': 'next-page',
                'has_more': true,
              },
              _ => _store,
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final histories = client.agents.historyStores;
      final memories = client.agents.memoryStores;
      final store = AgentStoreRequest(
        name: 'Fixture',
        metadata: const {'purpose': 'unit'},
      );
      expect(await histories.create(store), AgentStore.fromJson(_store));
      expect(
        (await histories.list(limit: 4, page: 'cursor')).next,
        'next-page',
      );
      expect((await histories.retrieve('s')).id, 's');
      expect(
        (await histories.update(
          's',
          AgentStoreRequest(name: 'New name'),
        )).metadata,
        isNull,
      );
      expect((await histories.delete('s')).deleted, isTrue);
      expect(
        (await histories.listSessions('s', limit: 3, page: 'sessions')).data,
        isEmpty,
      );
      expect(await memories.create(store), AgentStore.fromJson(_store));
      expect(
        (await memories.list(limit: 2, page: 'memory')).data.single.id,
        's',
      );
      expect((await memories.retrieve('s')).id, 's');
      expect(
        (await memories.update('s', AgentStoreRequest(metadata: const {}))).id,
        's',
      );
      final notes = memories.notes;
      expect(
        (await notes.create(
          's',
          const CreateAgentMemoryNoteRequest(
            path: 'demo/note',
            content: 'Initial text',
          ),
        )).revision,
        5,
      );
      expect(
        (await notes.list('s', limit: 8, after: 'last-note')).lastId,
        'note-fixture',
      );
      expect((await notes.retrieve('s', 'n')).content, 'Fixture note');
      expect(
        (await notes.update(
          's',
          'n',
          const UpdateAgentMemoryNoteRequest(
            content: 'Updated text',
            expectedRevision: 4,
          ),
        )).path,
        'demo/note',
      );
      expect(
        (await notes.delete('s', 'n', expectedRevision: 5)).deleted,
        isTrue,
      );
      expect(requests.map((req) => '${req.method} ${req.url.path}'), [
        'POST /v1/agents/history_stores',
        'GET /v1/agents/history_stores',
        'GET /v1/agents/history_stores/s',
        'POST /v1/agents/history_stores/s',
        'DELETE /v1/agents/history_stores/s',
        'GET /v1/agents/history_stores/s/sessions',
        'POST /v1/agents/memory_stores',
        'GET /v1/agents/memory_stores',
        'GET /v1/agents/memory_stores/s',
        'POST /v1/agents/memory_stores/s',
        'POST /v1/agents/memory_stores/s/notes',
        'GET /v1/agents/memory_stores/s/notes',
        'GET /v1/agents/memory_stores/s/notes/n',
        'POST /v1/agents/memory_stores/s/notes/n',
        'DELETE /v1/agents/memory_stores/s/notes/n',
      ]);
      expect(requests[1].url.queryParameters, {'limit': '4', 'page': 'cursor'});
      expect(requests[5].url.queryParameters, {
        'limit': '3',
        'page': 'sessions',
      });
      expect(requests[7].url.queryParameters, {'limit': '2', 'page': 'memory'});
      expect(requests[11].url.queryParameters, {
        'limit': '8',
        'after': 'last-note',
      });
      expect(requests.last.url.queryParameters, {'expected_revision': '5'});
      expect(requests.last.body, isEmpty);
      expect(jsonDecode(requests[13].body), {
        'content': 'Updated text',
        'expected_revision': 4,
      });
    },
  );

  test(
    'store tools round trip across saved and session config and resources',
    () {
      const memory = {
        'type': 'memory',
        'store_id': 'store-fixture',
        'instructions': null,
      };
      const history = {'type': 'history', 'store_id': null};
      const resolved = {...memory, 'memory_store_id': 'legacy-fixture'};
      final savedMemory = AgentTool.fromJson(memory) as AgentMemoryTool;
      expect(savedMemory.storeId, 'store-fixture');
      expect(savedMemory.toJson(), memory);
      expect(savedMemory.toString(), isNot(contains('store-fixture')));
      expect(AgentSessionTool.fromJson(history).toJson(), history);
      expect(AgentToolResource.fromJson(resolved).toJson(), resolved);
      expect(AgentSessionToolResource.fromJson(resolved).toJson(), resolved);
      expect(AgentSessionToolResource.fromJson(history).toJson(), history);
      expect(
        () => AgentTool.fromJson(const {'type': 'memory', 'store_id': 1}),
        throwsFormatException,
      );
    },
  );

  test(
    'private note text, IDs and error details are redacted from diagnostics',
    () async {
      const marker = 'private-note-fixture';
      final records = <String>[];
      final prior = Logger.root.level;
      final priorHierarchical = hierarchicalLoggingEnabled;
      hierarchicalLoggingEnabled = true;
      Logger.root.level = Level.ALL;
      final subscription = Logger.root.onRecord.listen(
        (record) => records.add('${record.message} ${record.error ?? ''}'),
      );
      addTearDown(() async {
        await subscription.cancel();
        Logger.root.level = prior;
        hierarchicalLoggingEnabled = priorHierarchical;
      });
      final client = OpenAIClient(
        config: const OpenAIConfig(
          baseUrl: 'https://fixture.invalid/proxy/v1',
          authProvider: ApiKeyProvider('synthetic-agent'),
          logLevel: Level.ALL,
          retryPolicy: RetryPolicy(maxRetries: 0),
        ),
        httpClient: MockClient((req) async {
          expect(req.url.pathSegments, [
            'proxy',
            'v1',
            'agents',
            'memory_stores',
            'store/$marker',
            'notes',
            'note/$marker',
          ]);
          expect(req.body, contains(marker));
          return http.Response(
            jsonEncode({
              'error': {'message': marker, 'code': 'stale_revision'},
            }),
            409,
          );
        }),
      );
      addTearDown(client.close);
      await expectLater(
        client.agents.memoryStores.notes.update(
          'store/$marker',
          'note/$marker',
          const UpdateAgentMemoryNoteRequest(
            content: marker,
            expectedRevision: 0,
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'status', 409)
              .having(
                (error) => error.toString(),
                'diagnostics',
                isNot(contains(marker)),
              ),
        ),
      );
      expect(records, isNotEmpty);
      expect(records.join(), isNot(contains(marker)));
    },
  );

  test('store input validates limits, IDs and revisions before I/O', () {
    final client = OpenAIClient.withApiKey(
      'synthetic-agent',
      httpClient: MockClient((_) async => fail('Unexpected HTTP request')),
    );
    addTearDown(client.close);
    expect(
      () => client.agents.historyStores.list(limit: 0),
      throwsFormatException,
    );
    expect(
      () => client.agents.historyStores.retrieve('..'),
      throwsFormatException,
    );
    expect(
      () => client.agents.memoryStores.notes.delete(
        'store',
        'note',
        expectedRevision: -1,
      ),
      throwsFormatException,
    );
  });
}

const Map<String, Object?> _store = {
  'id': 's',
  'created_at': 1,
  'name': null,
  'metadata': null,
};

const Map<String, Object?> _noteMetadata = {
  'id': 'note-fixture',
  'path': 'demo/note',
  'revision': 5,
  'created_at': 1,
  'updated_at': 2,
};
