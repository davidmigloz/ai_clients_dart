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
    'poll deadlines skip reads and validate options before writes',
    () async {
      var count = 0;
      final client = _client((_) {
        count++;
        return {..._file, 'status': 'in_progress'};
      });
      final files = client.vectorStores.files;
      await expectLater(
        files.poll('s', 'f', maxWait: Duration.zero),
        throwsA(isA<TimeoutException>()),
      );
      await expectLater(
        files.createAndPoll(
          's',
          const CreateVectorStoreFileRequest(fileId: 'f'),
          maxWait: const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.vectorStores.fileBatches.uploadAndPoll(
          's',
          files: const [],
          maxConcurrency: 0,
        ),
        throwsArgumentError,
      );
      expect(count, 0);
      await expectLater(
        files.poll('s', 'f', maxWait: const Duration(milliseconds: 50)),
        throwsA(isA<TimeoutException>()),
      );
      expect(count, lessThanOrEqualTo(2));
    },
  );

  test(
    'upload helpers keep batch order, bound concurrency and poll returned IDs',
    () async {
      var running = 0;
      var peak = 0;
      var uploads = 0;
      final paths = <String>[];
      final client = OpenAIClient(
        config: const OpenAIConfig(
          authProvider: ApiKeyProvider('key'),
          baseUrl: 'https://example.invalid/v1',
        ),
        httpClient: MockClient((request) async {
          paths.add(request.url.path);
          http.Response reply(Object value) =>
              http.Response(jsonEncode(value), 200);
          if (request.url.path == '/v1/files') {
            expect(request.body, contains('assistants'));
            final id = uploads++;
            running++;
            if (peak < running) peak = running;
            await Future<void>.delayed(
              Duration(milliseconds: id == 1 ? 20 : 1),
            );
            running--;
            return reply({
              'id': 'f$id',
              'object': 'file',
              'filename': 'f.txt',
              'purpose': 'assistants',
              'bytes': 1,
              'created_at': 1,
              'status': 'processed',
            });
          }
          expect(request.headers['openai-beta'], 'assistants=v2');
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map;
            if (request.url.path.endsWith('/file_batches')) {
              expect(body['file_ids'], ['existing', 'f1', 'f2', 'f3']);
              return reply(_batch);
            }
            expect(body['file_id'], 'f0');
            return reply(_file);
          }
          if (request.url.path.endsWith('/file_batches/b')) {
            return reply(_batch);
          }
          expect(request.url.path, '/v1/vector_stores/s/files/f');
          return reply(_file);
        }),
      );
      addTearDown(client.close);
      final files = client.vectorStores.files;
      expect(
        (await files.uploadAndPoll(
          's',
          filename: 'f.txt',
          bytes: const [1],
        )).id,
        'f',
      );
      final batch = await client.vectorStores.fileBatches.uploadAndPoll(
        's',
        files: List.filled(3, (filename: 'f.txt', bytes: [1])),
        fileIds: const ['existing'],
        maxConcurrency: 2,
      );
      expect(batch.id, 'b');
      expect(peak, 2);
      expect(paths.last, '/v1/vector_stores/s/file_batches/b');
      expect(paths, hasLength(8));
    },
  );

  test(
    'failed upload leaves remaining files unscheduled and avoids attaching',
    () async {
      var writes = 0;
      final client = OpenAIClient(
        config: const OpenAIConfig(
          authProvider: ApiKeyProvider('key'),
          baseUrl: 'https://example.invalid/v1',
        ),
        httpClient: MockClient((request) async {
          writes++;
          expect(request.url.path, '/v1/files');
          return http.Response(
            '{"error":{"message":"secret_filename.pdf"}}',
            400,
          );
        }),
      );
      addTearDown(client.close);
      final redacted = throwsA(
        isA<OpenAIException>().having(
          (e) => e.toString(),
          'diagnostics',
          isNot(contains('secret_filename.pdf')),
        ),
      );
      await expectLater(
        client.vectorStores.fileBatches.uploadAndPoll(
          's',
          files: List.filled(3, (filename: 'f.txt', bytes: [1])),
          maxConcurrency: 1,
        ),
        redacted,
      );
      expect(writes, 1);
      await expectLater(
        client.vectorStores.files.upload(
          's',
          filename: 'secret_filename.pdf',
          bytes: const [1],
        ),
        redacted,
      );
      expect(writes, 2);
    },
  );

  test(
    'Legacy SDK batch payload and HTTP request ID remain available',
    () async {
      final payload = Map<String, dynamic>.of(_batch)
        ..['object'] = 'vector_store.files_batch'
        ..['future'] = {'ok': true};
      final batches = _client(
        (_) => http.Response(
          jsonEncode(payload),
          200,
          headers: {'X-Request-Id': 'request'},
        ),
      ).vectorStores.fileBatches;
      for (final batch in [
        await batches.retrieve('s', 'b'),
        await batches.create(
          's',
          CreateVectorStoreFileBatchRequest(fileIds: const ['f']),
        ),
        await batches.cancel('s', 'b'),
        await batches.poll('s', 'b'),
      ]) {
        expect(batch.object, 'vector_store.files_batch');
        expect(batch.toJson(), payload);
        expect(batch.requestId, 'request');
      }
    },
  );
  test(
    'Rejects bad page, invalid metadata and private response diagnostics',
    () async {
      final stores = _client(
        (_) => http.Response('private-document', 200),
      ).vectorStores;
      await expectLater(stores.list(order: 'foo'), throwsArgumentError);
      await expectLater(stores.files.list('s', limit: 101), throwsRangeError);
      await expectLater(
        stores.files.list('s', filter: 'bad'),
        throwsFormatException,
      );
      await expectLater(
        stores.files.content('s', 'f'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'diagnostics',
            isNot(contains('private-document')),
          ),
        ),
      );
      expect(
        () => CreateVectorStoreRequest(
          metadata: {for (var i = 0; i < 17; i++) 'k$i': 'x'},
        ).toJson(),
        throwsFormatException,
      );
    },
  );

  test(
    'Nullable store metadata, file attributes and timestamps survive decoding',
    () {
      final data = {
        'object': 'vector_store',
        'id': 's',
        'name': 'name',
        'created_at': 1,
        'usage_bytes': 0,
        'status': 'completed',
        'file_counts': _batch['file_counts'],
        'last_active_at': null,
        'expires_at': null,
        'metadata': null,
      };
      final store = VectorStore.fromJson(data);
      expect(store.metadata, isEmpty);
      expect(store.toJson(), data);
      final file = Map<String, dynamic>.of(_file)..['attributes'] = null;
      expect(VectorStoreFile.fromJson(file).toJson(), file);
      expect(
        CreateVectorStoreRequest.fromJson(const {'metadata': null}).toJson(),
        {'metadata': null},
      );
      expect(
        CreateVectorStoreFileRequest.fromJson(const {
          'file_id': 'f',
          'attributes': null,
        }).toJson(),
        {'file_id': 'f', 'attributes': null},
      );
    },
  );
  test(
    'Rejects unknown chunking properties in shared and individual batch forms',
    () {
      for (final strategy in [
        {'type': 'auto', 'static': <String, Object>{}},
        {
          'type': 'static',
          'static': {
            'max_chunk_size_tokens': 200,
            'chunk_overlap_tokens': 10,
            'extra': true,
          },
        },
      ]) {
        expect(
          () => CreateVectorStoreFileBatchRequest.fromJson({
            'file_ids': const ['f'],
            'chunking_strategy': strategy,
          }),
          throwsFormatException,
        );
        expect(
          () => CreateVectorStoreFileBatchRequest.fromJson({
            'files': [
              {'file_id': 'f', 'chunking_strategy': strategy},
            ],
          }),
          throwsFormatException,
        );
      }
    },
  );
  for (final batch in [false, true]) {
    test(
      'Mixed-case server hint of zero avoids fallback batch=$batch',
      () async {
        var count = 0;
        final stores = _client(
          (r) => http.Response(
            jsonEncode({
              ...batch ? _batch : _file,
              'status': ++count == 1 ? 'in_progress' : 'completed',
            }),
            200,
            headers: {'OpenAI-Poll-After-Ms': '0'},
          ),
        ).vectorStores;
        final result = batch
            ? stores.fileBatches.poll('s', 'b')
            : stores.files.poll('s', 'f');
        await result.timeout(const Duration(seconds: 3));
        expect(count, 2);
      },
    );
    for (final custom in [false, true]) {
      test(
        'Polling respects server delays and zero overrides batch=$batch custom=$custom',
        () async {
          var count = 0;
          final stop = Completer<void>();
          final stores = _client((r) {
            count++;
            expect(r.headers['x-stainless-poll-helper'], 'true');
            expect(
              r.headers['x-stainless-custom-poll-interval'],
              custom ? '0' : null,
            );
            if (count == 1 && !custom) {
              Timer(const Duration(milliseconds: 1100), stop.complete);
            }
            return http.Response(
              jsonEncode({
                ...batch ? _batch : _file,
                'status': count == 1 ? 'in_progress' : 'completed',
              }),
              200,
              headers: {'OpenAI-Poll-After-Ms': '30000'},
            );
          }).vectorStores;
          final delay = custom ? Duration.zero : null;
          final result = batch
              ? stores.fileBatches.poll(
                  's',
                  'b',
                  pollInterval: delay,
                  abortTrigger: stop.future,
                )
              : stores.files.poll(
                  's',
                  'f',
                  pollInterval: delay,
                  abortTrigger: stop.future,
                );
          await expectLater(
            result.timeout(const Duration(seconds: 4)),
            custom ? completes : throwsA(isA<AbortedException>()),
          );
          expect(count, custom ? 2 : 1);
        },
      );
    }
  }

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
