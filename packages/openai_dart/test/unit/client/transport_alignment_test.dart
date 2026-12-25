import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

class _Peer extends http.BaseClient {
  _Peer(this.reply);
  final http.StreamedResponse Function(http.BaseRequest) reply;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      reply(request);
}

const _policy = RetryPolicy(
  maxRetries: 1,
  initialDelay: Duration.zero,
  maxDelay: Duration(milliseconds: 100),
  jitter: 0,
);

OpenAIClient _client(
  http.Client peer, {
  Duration timeout = const Duration(seconds: 30),
}) {
  final client = OpenAIClient(
    config: OpenAIConfig(
      authProvider: const ApiKeyProvider('test'),
      timeout: timeout,
      retryPolicy: _policy,
    ),
    httpClient: peer,
  );
  addTearDown(client.close);
  return client;
}

void main() {
  test('A failed abort trigger after success stays handled', () async {
    final stop = Completer<void>();
    final client = _client(MockClient((_) async => http.Response('ok', 200)));
    await client.files.content('f', abortTrigger: stop.future);
    stop.completeError(StateError('cancel'));
    await Future<void>.delayed(Duration.zero);
  });
  test('Close during abort checks prevents dispatch', () async {
    var calls = 0;
    final client = _client(
      MockClient((_) async {
        calls++;
        return http.Response('ok', 200);
      }),
    );
    final result = client.interceptorChain.execute(
      http.Request('GET', Uri.parse('https://api.openai.com/v1/models')),
      abortTrigger: Completer<void>().future,
    );
    client.close();
    await expectLater(result, throwsStateError);
    expect(calls, 0);
  });

  test(
    'Interrupted file bodies cannot be mistaken for successful downloads',
    () async {
      var count = 0;
      final client = _client(
        _Peer((request) {
          count++;
          return http.StreamedResponse(
            Stream.value([1, 2]),
            200,
            contentLength: 7,
            headers: {'x-should-retry': 'false'},
          );
        }),
      );
      await expectLater(
        client.files.content('f'),
        throwsA(isA<ConnectionException>()),
      );
      expect(count, 1);
    },
  );
  test(
    'Decode UTF-8 by default and honor an explicit single-byte charset',
    () async {
      final client = _client(
        MockClient(
          (request) async => request.url.path.contains('/utf/')
              ? http.Response.bytes(
                  utf8.encode('hello 雪'),
                  200,
                  headers: {'content-type': 'application/binary'},
                )
              : http.Response.bytes(
                  [195, 169],
                  200,
                  headers: {'content-type': 'text/plain; charset=iso-8859-1'},
                ),
        ),
      );
      expect(await client.files.retrieveContent('utf'), 'hello 雪');
      expect(await client.files.retrieveContent('latin'), 'Ã©');
    },
  );
  for (final fail in [true, false]) {
    test(
      'Cancel a stalled read even when the borrowed transport ignores abort (failed trigger: $fail)',
      () async {
        final stop = Completer<void>();
        final reading = Completer<void>();
        final cancelled = Completer<void>();
        final stream = StreamController<List<int>>(
          onListen: reading.complete,
          onCancel: cancelled.complete,
        );
        addTearDown(stream.close);
        final client = _client(
          _Peer((_) => http.StreamedResponse(stream.stream, 200)),
        );
        final result = client.files.content('f', abortTrigger: stop.future);
        await reading.future;
        if (fail) {
          stop.completeError(StateError('cancel'));
        } else {
          stop.complete();
        }
        await expectLater(
          result.timeout(const Duration(seconds: 2)),
          throwsA(isA<AbortedException>()),
        );
        await cancelled.future.timeout(const Duration(seconds: 2));
      },
    );
  }
  test(
    'Upload IDs occupy a single segment and request values preserve order',
    () async {
      final client = _client(
        MockClient((request) async {
          expect(request.url.pathSegments, ['v1', 'uploads', 'a/b', 'parts']);
          return http.Response(
            '{"object":"upload.part","id":"p","created_at":1,"upload_id":"a/b"}',
            200,
          );
        }),
      );
      await client.uploads.addPart('a/b', data: [0]);
      await expectLater(client.uploads.cancel('..'), throwsFormatException);
      await expectLater(
        client.uploads.complete('', partIds: []),
        throwsFormatException,
      );
      expect(
        AddUploadPartRequest(data: Uint8List.fromList([1])),
        isNot(AddUploadPartRequest(data: Uint8List.fromList([2]))),
      );
      const one = CompleteUploadRequest(partIds: ['a', 'b']);
      expect(one, isNot(const CompleteUploadRequest(partIds: ['b', 'a'])));
      expect(
        one,
        isNot(
          const CompleteUploadRequest(partIds: ['a', 'b'], md5: 'checksum'),
        ),
      );
      expect(
        () => Upload.fromJson(const {'object': null}),
        throwsFormatException,
      );
      expect(
        () => UploadPart.fromJson(const {'object': 'other'}),
        throwsFormatException,
      );
      expect(
        () => FileObject.fromJson(const {'object': 'other', 'bytes': null}),
        throwsFormatException,
      );
    },
  );

  test(
    'Buffered and streaming API calls disable automatic redirects',
    () async {
      var count = 0;
      final client = _client(
        MockClient((request) async {
          count++;
          expect(request.followRedirects, isFalse);
          return http.Response(
            '{}',
            307,
            headers: {'location': 'https://elsewhere.invalid/'},
          );
        }),
      );
      await expectLater(
        client.models.list(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'redirect', 307),
        ),
      );
      await expectLater(
        client.chat.completions
            .createStream(
              ChatCompletionCreateRequest(
                model: 'test',
                messages: [ChatMessage.user('hello')],
              ),
            )
            .drain<void>(),
        throwsA(isA<ApiException>()),
      );
      expect(count, 2);
    },
  );

  test(
    'A stalled SSE HTTP error body also observes the request deadline',
    () async {
      final cancelled = Completer<void>();
      final stream = StreamController<List<int>>(onCancel: cancelled.complete);
      addTearDown(stream.close);
      final client = _client(
        _Peer((request) => http.StreamedResponse(stream.stream, 400)),
        timeout: const Duration(milliseconds: 80),
      );
      final events = client.chat.completions.createStream(
        ChatCompletionCreateRequest(
          model: 'test',
          messages: [ChatMessage.user('hello')],
        ),
      );
      await expectLater(
        events.drain<void>(),
        throwsA(isA<RequestTimeoutException>()),
      );
      await cancelled.future.timeout(const Duration(seconds: 3));
    },
  );

  test(
    'Read exact binary file data and protect the path and media headers',
    () async {
      var count = 0;
      final client = _client(
        MockClient((request) async {
          count++;
          expect(request.url.pathSegments, ['v1', 'files', 'a/b?c', 'content']);
          expect(request.headers['accept'], 'application/binary');
          expect(request.headers.containsKey('content-type'), isFalse);
          expect(request.followRedirects, isFalse);
          return http.Response.bytes([0, 255, 1], 200);
        }),
      );
      expect(
        await client.files.content(
          'a/b?c',
          additionalHeaders: {'ACCEPT': 'other', 'Content-Type': 'text/plain'},
        ),
        [0, 255, 1],
      );
      await expectLater(client.files.content('..'), throwsFormatException);
      expect(count, 1);
    },
  );
  test(
    'Retain nullable file size, cursors and expiration in multipart and large uploads',
    () async {
      const file = {
        'id': 'f',
        'object': 'file',
        'filename': 'f',
        'bytes': null,
        'created_at': 1,
        'purpose': 'batch',
        'status': 'processed',
      };
      var calls = 0;
      final client = _client(
        MockClient((request) async {
          calls++;
          if (request.url.path.endsWith('/uploads')) {
            final body = jsonDecode(request.body) as Map;
            expect(body['expires_after'], {
              'anchor': 'created_at',
              'seconds': 3600,
            });
            return http.Response(
              jsonEncode({
                ...body,
                'status': 'pending',
                'id': 'u',
                'created_at': 1,
                'expires_at': 2,
              }),
              200,
            );
          }
          if (request.method == 'POST') {
            expect(
              request.body,
              contains('name="expires_after[anchor]"\r\n\r\ncreated_at'),
            );
            expect(
              request.body,
              contains('name="expires_after[seconds]"\r\n\r\n3600'),
            );
            return http.Response(jsonEncode(file), 200);
          }
          if (request.url.path.endsWith('/files')) {
            return http.Response(
              jsonEncode({
                'object': 'list',
                'data': [file],
                'first_id': 'f',
                'last_id': 'f',
                'has_more': false,
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              ...file,
              'status': calls == 4 ? 'uploaded' : 'processed',
            }),
            200,
          );
        }),
      );
      final expires = FileExpirationAfter(seconds: 3600);
      final page = await client.files.list();
      expect(page.lastId, 'f');
      expect(page.hasMore, isFalse);
      expect(page.data.single.toJson(), file);
      await client.files.upload(
        bytes: [1],
        filename: 'f',
        purpose: FilePurpose.batch,
        expiresAfter: expires,
      );
      await client.uploads.create(
        CreateUploadRequest(
          filename: 'f',
          purpose: FilePurpose.batch,
          bytes: 1,
          mimeType: 'text/plain',
          expiresAfter: expires,
        ),
      );
      final done = await client.files.waitForProcessing(
        'f',
        pollInterval: const Duration(milliseconds: 1),
      );
      expect(done.status, FileStatus.processed);
      expect(calls, 5);
      expect(() => expires.copyWith(seconds: 3599), throwsFormatException);
      expect(() => expires.copyWith(seconds: 2592001), throwsFormatException);
    },
  );
  for (final broken in [false, true]) {
    for (final stop in [false, true]) {
      test(
        'Retry stop and excessive wait on buffered reads (broken=$broken, stop=$stop)',
        () async {
          var attempts = 0;
          final client = _client(
            _Peer((request) {
              attempts++;
              return http.StreamedResponse(
                broken
                    ? Stream.error(http.ClientException('interrupted'))
                    : Stream.value(utf8.encode('{}')),
                503,
                headers: stop
                    ? {'X-Should-Retry': 'false'}
                    : {'retry-after-ms': '-1', 'Retry-After': '123'},
              );
            }),
          );
          await expectLater(
            client.models.list(),
            throwsA(broken ? isA<http.ClientException>() : isA<ApiException>()),
          );
          expect(attempts, 1);
        },
      );
    }
  }
  test('Permitted short backoff survives an interrupted read', () async {
    var count = 0;
    final timer = Stopwatch()..start();
    final client = _client(
      _Peer((request) {
        if (++count == 1) {
          return http.StreamedResponse(
            Stream.error(http.ClientException('lost')),
            503,
            headers: {'retry-after-ms': '30'},
          );
        }
        expect(timer.elapsedMilliseconds, greaterThanOrEqualTo(29));
        return http.StreamedResponse(
          Stream.value(utf8.encode('{"object":"list","data":[]}')),
          200,
        );
      }),
    );
    await client.models.list();
    expect(count, 2);
  });
  test(
    'An error that never finishes is cancelled at the read deadline',
    () async {
      var attempts = 0;
      final cancelled = Completer<void>();
      final stream = StreamController<List<int>>(onCancel: cancelled.complete);
      addTearDown(stream.close);
      final client = _client(
        _Peer((request) {
          attempts++;
          return http.StreamedResponse(
            stream.stream,
            503,
            headers: {'x-should-retry': 'false'},
          );
        }),
        timeout: const Duration(milliseconds: 50),
      );
      await expectLater(
        client.models.list(),
        throwsA(isA<RequestTimeoutException>()),
      );
      await cancelled.future.timeout(const Duration(seconds: 3));
      expect(attempts, 1);
    },
  );
}
