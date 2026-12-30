import 'dart:async' hide TimeoutException;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

void main() {
  const chat = ChatRequest(model: 'm', messages: [ChatMessage.user('hello')]);
  const speech = SpeechRequest(model: 'm', input: 'hello');
  final transcript = TranscriptionRequest(
    model: 'm',
    file: AudioFile(bytes: const [0, 255]),
  );
  final calls = <String, Future<void> Function(OllamaClient)>{
    '/api/balance': (c) => c.balance.get(),
    '/api/usage': (c) => c.usage.get(),
    '/api/chat': (c) => c.chat.createStream(request: chat).drain<void>(),
    '/v1/audio/speech': (c) =>
        c.audio.createSpeechStream(request: speech).drain<void>(),
    '/v1/audio/transcriptions': (c) =>
        c.audio.createTranscriptionStream(request: transcript).drain<void>(),
  };
  for (final entry in calls.entries) {
    test('invalid HTTP error encodings keep status on ${entry.key}', () async {
      var status = 429;
      final client = OllamaClient(
        config: const OllamaConfig(retryPolicy: RetryPolicy(maxRetries: 0)),
        httpClient: MockClient(
          (req) async => http.Response.bytes(
            [0xff],
            status,
            headers: {
              'content-type': status == 401 ? 'broken' : 'application/json',
              'retry-after': '30',
            },
          ),
        ),
      );
      addTearDown(client.close);
      await expectLater(
        entry.value(client),
        throwsA(
          isA<RateLimitException>().having(
            (e) => e.retryAfter,
            'deadline',
            isNotNull,
          ),
        ),
      );
      status = 401;
      await expectLater(
        entry.value(client),
        throwsA(isA<AuthenticationException>()),
      );
      status = 503;
      await expectLater(
        entry.value(client),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503)),
      );
    });

    test('429 timing and error details on ${entry.key}', () async {
      String? hint;
      var attempts = 0;
      final audio = entry.key.contains('/audio/');
      final client = OllamaClient(
        config: const OllamaConfig(retryPolicy: RetryPolicy(maxRetries: 0)),
        httpClient: MockClient((request) async {
          expect(request.url.path, entry.key);
          attempts++;
          return http.Response(
            audio
                ? '{"error":{"message":"slow","type":"rate_limit"}}'
                : '{"error":"slow"}',
            429,
            headers: {if (hint != null) 'ReTrY-AfTeR': hint!},
          );
        }),
      );
      addTearDown(client.close);
      Future<void> check(String? value, Matcher time) async {
        hint = value;
        final before = attempts;
        await expectLater(
          entry.value(client),
          throwsA(
            isA<RateLimitException>()
                .having((e) => e.message, 'message', 'slow')
                .having(
                  (e) => e.details,
                  'details',
                  audio
                      ? [
                          {'message': 'slow', 'type': 'rate_limit'},
                        ]
                      : isEmpty,
                )
                .having((e) => e.retryAfter, 'retryAfter', time),
          ),
        );
        expect(attempts, before + 1);
      }

      await check(
        ' Wed, 21 Oct 2015 07:28:00 GMT ',
        equals(DateTime.utc(2015, 10, 21, 7, 28)),
      );
      await check(
        'Sun, 06 Nov 2095 08:49:37 GMT',
        equals(DateTime.utc(2095, 11, 6, 8, 49, 37)),
      );
      await check(
        'Sunday, 06-Nov-94 08:49:37 GMT',
        equals(DateTime.utc(1994, 11, 6, 8, 49, 37)),
      );
      await check(
        'Sun Nov  6 08:49:37 1994',
        equals(DateTime.utc(1994, 11, 6, 8, 49, 37)),
      );
      final start = DateTime.now();
      await check(
        ' 60 ',
        predicate<DateTime>(
          (v) =>
              !v.isBefore(start.add(const Duration(seconds: 60))) &&
              !v.isAfter(DateTime.now().add(const Duration(seconds: 60))),
        ),
      );
      for (final bad in [
        null,
        '',
        'invalid',
        '-1',
        '-00000101',
        '+20270101',
        '0xff',
        '99999999999999999999',
        '9223372036854',
        'Wed, 31 Feb 2027 08:00:00 GMT',
      ]) {
        await check(bad, isNull);
      }
    });
  }

  for (final stream in [false, true]) {
    for (final mode in ['error', 'timeout', 'abort']) {
      test('429 body $mode with streaming=$stream', () async {
        var attempts = 0;
        final stop = Completer<void>();
        final canceled = Completer<void>();
        final body = StreamController<List<int>>(
          onListen: () {
            if (mode == 'abort') stop.complete();
          },
          onCancel: canceled.complete,
        );
        addTearDown(body.close);
        body.add('{"error":"partial"}'.codeUnits);
        if (mode == 'error') body.addError(http.ClientException('broken'));
        final client = OllamaClient(
          config: const OllamaConfig(
            timeout: Duration(milliseconds: 150),
            retryPolicy: RetryPolicy(
              maxRetries: 1,
              initialDelay: Duration(milliseconds: 1),
              maxDelay: Duration(milliseconds: 10),
            ),
          ),
          httpClient: MockClient.streaming((request, bytes) async {
            attempts++;
            if (attempts > 1) throw StateError('unexpected retry');
            return http.StreamedResponse(
              body.stream,
              429,
              headers: {'retry-after': '3600'},
            );
          }),
        );
        addTearDown(client.close);
        final before = DateTime.now();
        final result = stream
            ? client.chat
                  .createStream(request: chat, abortTrigger: stop.future)
                  .drain<void>()
            : client.balance.get(abortTrigger: stop.future);
        await expectLater(
          result,
          throwsA(
            mode == 'abort'
                ? isA<AbortedException>()
                : isA<RateLimitException>()
                      .having(
                        (e) => e.message,
                        'message',
                        isNot(contains('partial')),
                      )
                      .having(
                        (e) => e.retryAfter,
                        'deadline',
                        predicate<DateTime>(
                          (v) =>
                              !v.isBefore(before.add(const Duration(hours: 1))),
                        ),
                      ),
          ),
        );
        expect(attempts, 1);
        await canceled.future.timeout(const Duration(seconds: 2));
      });
    }
  }

  test(
    'decline 429 beyond the portable timer range even with a large budget',
    () async {
      var attempts = 0;
      final client = OllamaClient(
        config: const OllamaConfig(
          retryPolicy: RetryPolicy(maxRetries: 1, maxDelay: Duration(days: 15)),
        ),
        httpClient: MockClient((req) async {
          attempts++;
          return http.Response('', 429, headers: {'retry-after': '2160000'});
        }),
      );
      addTearDown(client.close);
      final before = DateTime.now();
      await expectLater(
        runZoned(
          () => client.balance.get(),
          zoneSpecification: ZoneSpecification(
            createTimer: (self, parent, zone, duration, callback) =>
                parent.createTimer(
                  zone,
                  duration.inMilliseconds > 0x7fffffff
                      ? Duration.zero
                      : duration,
                  callback,
                ),
          ),
        ),
        throwsA(
          isA<RateLimitException>().having(
            (e) => e.retryAfter,
            'deadline',
            predicate<DateTime>(
              (v) => !v.isBefore(before.add(const Duration(days: 25))),
            ),
          ),
        ),
      );
      expect(attempts, 1);
    },
  );

  test('legacy buffered ISO timestamp remains readable', () async {
    final client = OllamaClient(
      config: const OllamaConfig(retryPolicy: RetryPolicy(maxRetries: 0)),
      httpClient: MockClient(
        (_) async => http.Response(
          '{"error":"slow"}',
          429,
          headers: {'retry-after': '2027-01-02T03:04:05Z'},
        ),
      ),
    );
    addTearDown(client.close);
    await expectLater(
      client.balance.get(),
      throwsA(
        isA<RateLimitException>().having(
          (e) => e.retryAfter,
          'retryAfter',
          DateTime.utc(2027, 1, 2, 3, 4, 5),
        ),
      ),
    );
  });

  for (final hint in [
    '1',
    'Sun, 06 Nov 2095 08:49:37 GMT',
    '99999999999999999999',
  ]) {
    test(
      'report 429 beyond retry budget without early replay ($hint)',
      () async {
        var attempts = 0;
        final client = OllamaClient(
          config: const OllamaConfig(
            retryPolicy: RetryPolicy(
              maxRetries: 1,
              initialDelay: Duration(milliseconds: 1),
              maxDelay: Duration(milliseconds: 10),
            ),
          ),
          httpClient: MockClient((req) async {
            attempts++;
            return http.Response(
              '{"error":"slow"}',
              429,
              headers: {'Retry-After': hint},
            );
          }),
        );
        addTearDown(client.close);
        final start = DateTime.now();
        await expectLater(
          client.balance.get(),
          throwsA(
            isA<RateLimitException>().having(
              (e) => e.retryAfter,
              'deadline',
              switch (hint) {
                '1' => predicate<DateTime>(
                  (v) => !v.isBefore(start.add(const Duration(seconds: 1))),
                ),
                'Sun, 06 Nov 2095 08:49:37 GMT' => equals(
                  DateTime.utc(2095, 11, 6, 8, 49, 37),
                ),
                _ => isNull,
              },
            ),
          ),
        );
        expect(attempts, 1);
      },
    );
  }

  for (final failed in [false, true]) {
    test(
      'cancel buffered chat backoff and release its timer (error=$failed)',
      () async {
        var attempts = 0;
        final stop = Completer<void>();
        final waiting = Completer<Timer>();
        const delay = Duration(seconds: 20);
        final client = OllamaClient(
          config: const OllamaConfig(
            retryPolicy: RetryPolicy(
              maxRetries: 1,
              initialDelay: Duration(seconds: 1),
              maxDelay: Duration(seconds: 10),
              jitter: 0,
            ),
          ),
          httpClient: MockClient((req) async {
            attempts++;
            return http.Response(
              '{"error":"slow"}',
              429,
              headers: {'Retry-After': failed ? ' 20 ' : '20'},
            );
          }),
        );
        addTearDown(client.close);
        final result = runZoned(
          () => client.chat.create(request: chat, abortTrigger: stop.future),
          zoneSpecification: ZoneSpecification(
            createTimer: (self, parent, zone, duration, callback) {
              final timer = parent.createTimer(zone, duration, callback);
              if (duration == delay && !waiting.isCompleted) {
                waiting.complete(timer);
              }
              return timer;
            },
          ),
        );
        final failure = expectLater(
          result,
          throwsA(
            isA<AbortedException>().having(
              (e) => e.stage,
              'stage',
              AbortionStage.beforeRequest,
            ),
          ),
        );
        final timer = await waiting.future.timeout(const Duration(seconds: 2));
        addTearDown(timer.cancel);
        expect(timer.isActive, isTrue);
        if (failed) {
          stop.completeError(StateError('stop'));
        } else {
          stop.complete();
        }
        await failure.timeout(const Duration(seconds: 2));
        expect(timer.isActive, isFalse);
        expect(attempts, 1);
      },
    );
  }
}
