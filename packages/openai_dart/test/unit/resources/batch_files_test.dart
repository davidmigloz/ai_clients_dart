import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object> _job = {
  'id': 'job',
  'object': 'batch',
  'endpoint': '/v1/responses',
  'input_file_id': 'file',
  'completion_window': '24h',
  'created_at': 1,
  'status': 'completed',
};
const Map<String, Object> _usage = {
  'input_tokens': 10,
  'input_tokens_details': {'cached_tokens': 3},
  'output_tokens': 7,
  'output_tokens_details': {'reasoning_tokens': 2},
  'total_tokens': 17,
};
const _upload = CreateUploadRequest(
  bytes: 5,
  filename: 'input.jsonl',
  purpose: FilePurpose.batch,
  mimeType: 'application/jsonl',
);
Map<String, dynamic> _uploaded(String status) => {
  ..._upload.toJson(),
  'id': 'u',
  'object': 'upload',
  'created_at': 1,
  'expires_at': 3601,
  'status': status,
};
OpenAIClient _client(http.Response Function(http.Request) reply) {
  final mock = MockClient((req) async {
    expect(req.headers['authorization'], 'Bearer test');
    return reply(req);
  });
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('test'),
      retryPolicy: RetryPolicy(maxRetries: 0),
    ),
    httpClient: mock,
  );
  addTearDown(mock.close);
  addTearDown(client.close);
  return client;
}

void main() {
  test(
    'batch routes preserve usage, historic endpoints and opaque IDs',
    () async {
      final calls = <String>[];
      final result = {..._job, 'model': 'model-id', 'usage': _usage};
      final api = _client((req) {
        calls.add('${req.method} ${req.url.path}');
        expect(req.headers['content-type'], startsWith('application/json'));
        if (req.method == 'GET' && req.url.path == '/v1/batches') {
          expect(req.url.queryParameters, {'after': 'a+b', 'limit': '2'});
          return http.Response(
            jsonEncode({
              'object': 'list',
              'has_more': true,
              'first_id': 'job',
              'last_id': 'old',
              'data': [
                result,
                {
                  ..._job,
                  'id': 'old',
                  'endpoint': '/v1/videos',
                  'errors': <String, dynamic>{},
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/v1/batches') {
          expect(jsonDecode(req.body), {
            'input_file_id': 'file',
            'completion_window': '24h',
            'endpoint': '/v1/responses',
            'output_expires_after': {'anchor': 'created_at', 'seconds': 3600},
          });
        }
        return http.Response(jsonEncode(result), 200);
      }).batches;
      final request = CreateBatchRequest(
        inputFileId: 'file',
        endpoint: BatchEndpoint.responses,
        completionWindow: CompletionWindow.hours24,
        outputExpiresAfter: FileExpirationAfter(seconds: 3600),
      );
      final created = await api.create(request);
      final page = await api.list(after: 'a+b', limit: 2);
      expect(page.lastId, 'old');
      expect(page.hasMore, isTrue);
      expect(page.data.last.endpoint, '/v1/videos');
      expect(page.data.last.errors!.data, isEmpty);
      expect(page.data.last.usage, isNull);
      expect(page.data.clear, throwsUnsupportedError);
      for (final item in [
        created,
        page.data.first,
        await api.retrieve('a/b?c'),
        await api.cancel('a/b?c'),
      ]) {
        expect(item.model, 'model-id');
        expect(item.usage!.cachedTokens, 3);
        expect(item.usage!.reasoningTokens, 2);
        expect(item.copyWith().toJson(), result);
        expect(item.copyWith(usage: null, model: null).toJson(), _job);
      }
      await expectLater(api.retrieve('..'), throwsFormatException);
      expect(calls, [
        'POST /v1/batches',
        'GET /v1/batches',
        'GET /v1/batches/a%2Fb%3Fc',
        'POST /v1/batches/a%2Fb%3Fc/cancel',
      ]);
    },
  );

  test('expiry is optional, bounded and anchored to file creation', () {
    const request = CreateBatchRequest(
      inputFileId: 'file',
      endpoint: BatchEndpoint.imagesEdits,
      completionWindow: CompletionWindow.hours24,
    );
    expect(request.toJson(), isNot(contains('output_expires_after')));
    final updated = request.copyWith(
      outputExpiresAfter: FileExpirationAfter(seconds: 2592000),
    );
    final restored = CreateBatchRequest.fromJson(updated.toJson());
    expect(restored, updated);
    expect(restored.hashCode, updated.hashCode);
    expect(restored, isNot(request));
    expect(restored.copyWith(outputExpiresAfter: null), request);
    expect(restored.copyWith(metadata: {'p': 'q'}), isNot(restored));
    for (final bad in [
      null,
      {'anchor': 'created_at', 'seconds': 3599},
      {'anchor': 'created_at', 'seconds': 2592001},
      {'anchor': 'batch', 'seconds': 3600},
      {'seconds': 3600},
    ]) {
      expect(
        () => CreateBatchRequest.fromJson({
          ...request.toJson(),
          'output_expires_after': bad,
        }),
        throwsFormatException,
      );
    }
    expect(() => BatchEndpoint.fromJson('/v1/videos'), throwsFormatException);
  });

  test('a provider collision and a future status survive a mixed page', () {
    final values = <int>[9];
    final page = BatchList.fromJson({
      'object': 'list',
      'has_more': false,
      'data': [
        {
          ..._job,
          'model': values,
          'usage': false,
          'status': 'paused',
          'other': const {'value': 1},
        },
        Map<String, dynamic>.of(_job)
          ..addAll(const {'id': 'next', 'model': null, 'usage': null}),
      ],
    });
    values.clear();
    final item = page.data.first;
    expect(item.usage, isNull);
    expect(item.model, isNull);
    expect(item.status, BatchStatus.unknown);
    expect(item.statusValue, 'paused');
    expect(item.copyWith().toJson(), {
      ..._job,
      'model': [9],
      'usage': false,
      'status': 'paused',
      'other': {'value': 1},
    });
    expect(
      () => (item.additionalProperties['model'] as List).clear(),
      throwsUnsupportedError,
    );
    expect(
      item
          .copyWith(usage: null, model: 'new', status: BatchStatus.completed)
          .toJson(),
      {
        ..._job,
        'model': 'new',
        'other': {'value': 1},
      },
    );
    expect(page.data.last.model, isNull);
    expect(page.copyWith(hasMore: true), isNot(page));
    expect(page.copyWith(), page);
    expect(page.copyWith().hashCode, page.hashCode);
  });

  test('unrelated usage metadata stays immutable until replaced', () {
    final json = {
      ..._job,
      'usage': {'cost': 5},
    };
    final item = Batch.fromJson(json);
    expect(item.usage, isNull);
    expect(item.toJson(), json);
    expect(
      () => (item.additionalProperties['usage'] as Map).clear(),
      throwsUnsupportedError,
    );
    expect(item.copyWith(usage: BatchUsage.fromJson(_usage)).toJson(), {
      ..._job,
      'usage': _usage,
    });
  });

  test('reject malformed rows, discriminators and incomplete counts', () {
    for (final key in [
      'id',
      'input_file_id',
      'endpoint',
      'created_at',
      'status',
      'completion_window',
    ]) {
      expect(
        () => Batch.fromJson(Map.of(_job)..remove(key)),
        throwsFormatException,
      );
    }
    for (final bad in [null, 'job']) {
      expect(
        () => Batch.fromJson({..._job, 'object': bad}),
        throwsFormatException,
      );
      expect(
        () => BatchList.fromJson({
          'data': const [_job],
          'has_more': false,
          'object': bad,
        }),
        throwsFormatException,
      );
      expect(
        () => BatchErrors.fromJson({'object': bad}),
        throwsFormatException,
      );
    }
    for (final key in _usage.keys) {
      expect(
        () => Batch.fromJson({..._job, 'usage': Map.of(_usage)..remove(key)}),
        throwsFormatException,
      );
    }
    expect(
      () => BatchList.fromJson(const {
        'data': [_job, null],
        'has_more': false,
      }),
      throwsFormatException,
    );
    expect(
      () => BatchList.fromJson(const {
        'data': [_job],
      }),
      throwsFormatException,
    );
    expect(
      () => Batch.fromJson(const {
        ..._job,
        'request_counts': {'total': 2},
      }),
      throwsFormatException,
    );
    final usage = BatchUsage.fromJson(_usage);
    expect(usage, usage.copyWith());
    expect(usage.hashCode, usage.copyWith().hashCode);
    expect(usage.copyWith(cachedTokens: 1), isNot(usage));
    const error = BatchError(message: 'private', param: 'x');
    expect(error.copyWith(message: null), isNot(error));
    expect(error.toString(), isNot(contains('private')));
  });

  for (final typed in [false, true]) {
    test('ordered parts own input across awaits (typed: $typed)', () async {
      final source = typed
          ? Uint8List.fromList([255, 2, 3, 128])
          : [255, 2, 3, 128];
      final parts = <List<int>>[];
      final paths = <String>[];
      final api = _client((req) {
        paths.add(req.url.path);
        expect(req.method, 'POST');
        if (req.url.path == '/v1/uploads') {
          expect(jsonDecode(req.body), _upload.toJson());
          return http.Response(jsonEncode(_uploaded('pending')), 200);
        }
        if (req.url.path.endsWith('/parts')) {
          if (parts.isEmpty) {
            source[3] = typed ? 22 : 300;
            if (!typed) source.add(42);
          }
          if (parts.length >= 3) fail('unexpected extra part');
          final boundary = req.headers['content-type']!.split('boundary=').last;
          final body = latin1.decode(req.bodyBytes);
          expect(body, contains('name="data"; filename="part"'));
          parts.add(
            latin1.encode(
              body.split('\r\n\r\n').last.split('\r\n--$boundary').first,
            ),
          );
          return http.Response(
            jsonEncode({
              'id': 'p${parts.length}',
              'object': 'upload.part',
              'created_at': 1,
              'upload_id': 'u',
            }),
            200,
          );
        }
        expect(jsonDecode(req.body), {
          'part_ids': ['p1', 'p2', 'p3'],
          'md5': 'checksum',
        });
        return http.Response(jsonEncode(_uploaded('completed')), 200);
      }).uploads;
      final result = await api.uploadFileChunked(
        _upload,
        partSize: 2,
        md5: 'checksum',
        data: Stream.fromIterable([
          <int>[],
          [0],
          source,
        ]),
      );
      expect(result.isCompleted, isTrue);
      expect(parts, [
        [0, 255],
        [2, 3],
        [128],
      ]);
      expect(paths, [
        '/v1/uploads',
        ...List.filled(3, '/v1/uploads/u/parts'),
        '/v1/uploads/u/complete',
      ]);
    });
  }

  test(
    'input and part failures cancel without completing or masking the cause',
    () async {
      for (final mode in [
        'under',
        'over',
        'bad byte',
        'source',
        'wrong id',
        'part',
      ]) {
        final paths = <String>[];
        final api = _client((req) {
          paths.add(req.url.path);
          if (req.url.path == '/v1/uploads') {
            return http.Response(jsonEncode(_uploaded('pending')), 200);
          }
          if (req.url.path.endsWith('/cancel')) {
            return http.Response('cleanup failed', 400);
          }
          if (mode == 'part') return http.Response('part failed', 400);
          return http.Response(
            jsonEncode({
              'id': 'p',
              'object': 'upload.part',
              'created_at': 1,
              'upload_id': 'wrong',
            }),
            200,
          );
        }).uploads;
        Stream<List<int>> data() async* {
          if (mode == 'source') throw StateError('input');
          yield switch (mode) {
            'under' => [1],
            'over' => List.filled(6, 0),
            'bad byte' => [-1],
            _ => List.filled(5, 0),
          };
        }

        await expectLater(
          api.uploadFileChunked(_upload, data: data()),
          switch (mode) {
            'source' => throwsStateError,
            'part' => throwsA(isA<ApiException>()),
            _ => throwsFormatException,
          },
        );
        expect(paths, [
          '/v1/uploads',
          if (mode == 'wrong id' || mode == 'part') '/v1/uploads/u/parts',
          '/v1/uploads/u/cancel',
        ]);
      }
    },
  );

  test(
    'source cleanup cannot mask a rejected part or block remote cleanup',
    () async {
      var cancelled = false;
      final source = StreamController<List<int>>(
        onCancel: () {
          cancelled = true;
          return Future<void>.error(StateError('cleanup failed'));
        },
      )..add([1, 2]);
      addTearDown(source.close);
      final paths = <String>[];
      final api = _client((req) {
        paths.add(req.url.path);
        if (req.url.path.endsWith('/parts')) {
          return http.Response('part failed', 400);
        }
        return http.Response(
          jsonEncode(
            _uploaded(
              req.url.path.endsWith('/cancel') ? 'cancelled' : 'pending',
            ),
          ),
          200,
        );
      }).uploads;
      await expectLater(
        api.uploadFileChunked(_upload, data: source.stream, partSize: 2),
        throwsA(isA<BadRequestException>()),
      );
      expect(cancelled, isTrue);
      expect(paths, [
        '/v1/uploads',
        '/v1/uploads/u/parts',
        '/v1/uploads/u/cancel',
      ]);
    },
  );

  test('part size limits fail before opening an upload', () async {
    final api = _client((_) => fail('unexpected transport')).uploads;
    for (final size in [0, 67108865]) {
      await expectLater(
        api.uploadFileChunked(
          _upload,
          data: const Stream.empty(),
          partSize: size,
        ),
        throwsRangeError,
      );
    }
  });
}
