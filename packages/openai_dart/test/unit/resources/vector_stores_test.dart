import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object?> _file = {
  'id': 'f',
  'object': 'vector_store.file',
  'vector_store_id': 's',
  'usage_bytes': 0,
  'created_at': 1,
  'last_error': null,
  'status': 'completed',
  'attributes': {'key': true},
  'chunking_strategy': {'type': 'other'},
};
const Map<String, Object> _batch = {
  'id': 'b',
  'object': 'vector_store.file_batch',
  'vector_store_id': 's',
  'created_at': 1,
  'status': 'failed',
  'file_counts': {
    'completed': 0,
    'failed': 1,
    'in_progress': 0,
    'cancelled': 0,
    'total': 1,
  },
};
const Map<String, Object> _match = {
  'object': 'vector_store.search_results.page',
  'search_query': ['冬'],
  'has_more': true,
  'next_page': 'next',
  'data': [
    {
      'file_id': 'f',
      'filename': 'f.txt',
      'score': 1,
      'attributes': null,
      'content': [
        {'type': 'text', 'text': '雪'},
      ],
    },
  ],
};
OpenAIClient _client(Object Function(http.Request) reply) {
  final client = OpenAIClient(
    config: const OpenAIConfig(
      baseUrl: 'https://example.invalid/prefix/v1',
      authProvider: ApiKeyProvider('key'),
      retryPolicy: RetryPolicy(maxRetries: 0),
    ),
    httpClient: MockClient((request) async {
      expect(request.headers['openai-beta'], 'assistants=v2');
      expect(request.headers['authorization'], 'Bearer key');
      expect(request.url.pathSegments.take(3), [
        'prefix',
        'v1',
        'vector_stores',
      ]);
      final result = reply(request);
      return result is http.Response
          ? result
          : http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    }),
  );
  addTearDown(client.close);
  return client;
}

void main() {
  test(
    'Top-level search shares the original client and protects opaque segments',
    () async {
      final values = ['winter'];
      final client = _client((r) {
        expect(r.method, 'POST');
        expect(r.url.pathSegments.skip(3), ['s/?%', 'search']);
        expect(jsonDecode(r.body), {
          'query': ['winter'],
          'rewrite_query': false,
          'max_num_results': 50,
          'filters': {
            'type': 'and',
            'filters': [
              {
                'type': 'in',
                'key': 'k',
                'value': [1, 2],
              },
            ],
          },
          'ranking_options': {'ranker': 'none', 'score_threshold': 0.5},
        });
        return _match;
      });
      expect(client.beta.vectorStores, same(client.vectorStores));
      final search = VectorStoreSearchRequest(
        query: values,
        rewriteQuery: false,
        maxNumResults: 50,
        filters: const CompoundFilter(
          type: 'and',
          filters: [
            ComparisonFilter(type: 'in', key: 'k', value: [1, 2]),
          ],
        ),
        ranker: 'none',
        scoreThreshold: 0.5,
      );
      values.clear();
      final page = await client.vectorStores.search('s/?%', search);
      expect(page.nextPage, 'next');
      expect(page.hasMore, isTrue);
      expect(page.data.single.content.single.text, '雪');
      expect(page.toJson(), _match);
      expect(() => page.data.clear(), throwsUnsupportedError);
      expect(search, VectorStoreSearchRequest.fromJson(search.toJson()));
    },
  );
  test('Parsed content and nullable attributes use distinct methods', () async {
    final files = _client((r) {
      expect(r.url.pathSegments.skip(3).take(3), ['s', 'files', 'f/#']);
      if (r.method == 'GET') {
        expect(r.url.pathSegments.last, 'content');
        return {
          'object': 'vector_store.file_content.page',
          'data': [
            {'text': 'decoded'},
            <String, Object>{},
          ],
          'next_page': null,
          'has_more': false,
        };
      }
      expect(r.method, 'POST');
      expect(jsonDecode(r.body), {'attributes': null});
      return _file;
    }).vectorStores.files;
    final updated = await files.update('s', 'f/#', attributes: null);
    expect(updated.hasOtherChunking, isTrue);
    expect(updated.attributes, {'key': true});
    expect(updated.toJson(), _file);
    final parts = await files.content('s', 'f/#');
    expect(parts.data.first.text, 'decoded');
    expect(parts.data.last.type, isNull);
  });
  test(
    'Batch writes, polling, file pages and cancellation preserve request contracts',
    () async {
      var reads = 0;
      final calls = <String>[];
      final resource = _client((r) {
        final path = r.url.pathSegments.skip(3).join('|');
        calls.add('${r.method} $path');
        if (path.endsWith('|files')) {
          expect(r.url.queryParameters, {
            'filter': 'failed',
            'after': 'x+',
            'limit': '1',
            'order': 'desc',
          });
          return {
            'object': 'list',
            'data': [_file],
            'first_id': 'f',
            'last_id': 'f',
            'has_more': true,
          };
        }
        if (r.method == 'GET' && reads++ == 0) {
          return {..._batch, 'status': 'in_progress'};
        }
        if (path.endsWith('file_batches')) {
          expect(jsonDecode(r.body), {
            'files': [
              {
                'file_id': 'f',
                'attributes': {'count': 2},
                'chunking_strategy': {'type': 'auto'},
              },
            ],
          });
        }
        return _batch;
      }).vectorStores.fileBatches;
      final batch = await resource.create(
        's',
        CreateVectorStoreFileBatchRequest.files(const [
          CreateVectorStoreFileRequest(
            fileId: 'f',
            attributes: {'count': 2},
            chunkingStrategy: AutoChunkingStrategy(),
          ),
        ]),
      );
      expect(batch.fileCounts.failed, 1);
      final done = await resource.poll('s', 'b/1', pollInterval: Duration.zero);
      expect(done.status, VectorStoreFileStatus.failed);
      final page = await resource.listFiles(
        's',
        'b/1',
        filter: VectorStoreFileStatus.failed,
        after: 'x+',
        limit: 1,
        order: 'desc',
      );
      expect(page.hasMore, isTrue);
      await resource.cancel('s', 'b/1');
      expect(calls, [
        'POST s|file_batches',
        'GET s|file_batches|b/1',
        'GET s|file_batches|b/1',
        'GET s|file_batches|b/1|files',
        'POST s|file_batches|b/1|cancel',
      ]);
    },
  );
  test(
    'Polling abort interrupts a long interval and never dispatches again',
    () async {
      final stop = Completer<void>();
      var count = 0;
      final files = _client((req) {
        count++;
        Timer.run(stop.complete);
        return {..._file, 'status': 'in_progress'};
      }).vectorStores.files;
      await expectLater(
        files
            .poll(
              's',
              'f',
              pollInterval: const Duration(minutes: 10),
              abortTrigger: stop.future,
            )
            .timeout(const Duration(seconds: 3)),
        throwsA(isA<AbortedException>()),
      );
      expect(count, 1);
    },
  );
  test(
    'Refuses invalid filters, sizes, attributes, malformed results and traversal',
    () async {
      for (final body in <Map<String, dynamic>>[
        {'query': <String>[]},
        {'query': 'q', 'max_num_results': 51},
        {
          'query': 'q',
          'ranking_options': {'score_threshold': -1},
        },
        {
          'query': 'q',
          'filters': {
            'type': 'in',
            'key': 'k',
            'value': [true],
          },
        },
        {'query': 'q', 'filters': null},
      ]) {
        expect(
          () => VectorStoreSearchRequest.fromJson(body),
          throwsFormatException,
        );
      }
      for (final body in <Map<String, dynamic>>[
        {'file_ids': <String>[]},
        {'file_ids': List.filled(2001, 'f')},
        {
          'files': <String>[],
          'file_ids': ['f'],
        },
        {
          'file_ids': ['f'],
          'attributes': {'a': double.nan},
        },
        {
          'file_ids': ['f'],
          'attributes': {'a': 'x' * 513},
        },
        {
          'files': [
            {'file_id': 'f', 'chunking_strategy': null},
          ],
        },
      ]) {
        expect(
          () => CreateVectorStoreFileBatchRequest.fromJson(body),
          throwsFormatException,
        );
      }
      expect(
        () => VectorStoreSearchResultsPage.fromJson(
          Map.of(_match)..addAll({'object': 'list'}),
        ),
        throwsFormatException,
      );
      expect(
        () => VectorStoreSearchResultsPage.fromJson(
          Map.of(_match)..addAll({'next_page': 5}),
        ),
        throwsFormatException,
      );
      final stores = _client((_) => fail('unexpected dispatch')).vectorStores;
      expect(
        () => stores.fileBatches.retrieve('s', '..'),
        throwsFormatException,
      );
      await expectLater(stores.files.delete('.', 'f'), throwsFormatException);
    },
  );
  test('Closed clients and HTTP errors leave no phantom batch', () async {
    var requests = 0;
    final client = _client((_) {
      requests++;
      return http.Response('{"error":{"message":"bad"}}', 400);
    });
    final stores = client.vectorStores;
    await expectLater(
      stores.fileBatches.retrieve('s', 'b'),
      throwsA(isA<ApiException>()),
    );
    client.close();
    await expectLater(stores.fileBatches.cancel('s', 'b'), throwsStateError);
    expect(requests, 1);
  });
  test(
    'Description, explicit clears, shared batch fields and chunk limits',
    () {
      expect(const CreateVectorStoreRequest(description: 'sample').toJson(), {
        'description': 'sample',
      });
      const clear = ModifyVectorStoreRequest(
        clearName: true,
        clearExpiresAfter: true,
        clearMetadata: true,
      );
      expect(clear.toJson(), {
        'name': null,
        'expires_after': null,
        'metadata': null,
      });
      expect(ModifyVectorStoreRequest.fromJson(clear.toJson()), clear);
      expect(
        CreateVectorStoreFileBatchRequest(
          fileIds: const ['f'],
          attributes: const {'ok': true},
        ).toJson(),
        {
          'file_ids': ['f'],
          'attributes': {'ok': true},
        },
      );
      expect(
        () => CreateVectorStoreFileBatchRequest(
          fileIds: const ['f'],
          chunkingStrategy: ChunkingStrategy.static$(
            maxChunkSizeTokens: 512,
            chunkOverlapTokens: 257,
          ),
        ),
        throwsFormatException,
      );
    },
  );
}
