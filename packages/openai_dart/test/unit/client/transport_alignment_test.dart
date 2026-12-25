import 'dart:async';
import 'dart:convert';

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
