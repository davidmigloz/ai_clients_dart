import 'dart:async' hide TimeoutException;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ollama_dart/ollama_dart.dart';
import 'package:ollama_dart/src/client/interceptor_chain.dart';
import 'package:ollama_dart/src/client/request_builder.dart';
import 'package:ollama_dart/src/resources/base_resource.dart';
import 'package:ollama_dart/src/resources/streaming_resource.dart';
import 'package:ollama_dart/src/utils/streaming_parser.dart';
import 'package:test/test.dart';

class PendingRequest {
  final http.BaseRequest request;
  final response = Completer<http.StreamedResponse>();
  PendingRequest(this.request);
}

class PendingTransport extends http.BaseClient {
  final sent = StreamController<PendingRequest>.broadcast(sync: true);
  final requests = <PendingRequest>[];
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final pending = PendingRequest(request);
    requests.add(pending);
    sent.add(pending);
    return pending.response.future;
  }

  @override
  void close() => closeCount++;

  Future<void> dispose() async {
    for (final pending in requests) {
      if (!pending.response.isCompleted) {
        pending.response.complete(
          http.StreamedResponse(const Stream.empty(), 200),
        );
      }
    }
    await sent.close();
  }
}

class DelayedAuth implements AuthProvider {
  final started = Completer<void>();
  final credentials = Completer<AuthCredentials>();
  @override
  Future<AuthCredentials> getCredentials() {
    started.complete();
    return credentials.future;
  }
}

class TestResource extends ResourceBase with StreamingResource {
  TestResource(http.Client client)
    : super(
        config: const OllamaConfig(),
        httpClient: client,
        interceptorChain: InterceptorChain(
          interceptors: [],
          httpClient: client,
        ),
        requestBuilder: const RequestBuilder(config: OllamaConfig()),
      );
}

const deadline = Duration(seconds: 2);
const endpoints = {
  'chat': '/api/chat',
  'generate': '/api/generate',
  'create': '/api/create',
  'pull': '/api/pull',
  'push': '/api/push',
};

Stream<dynamic> startStream(
  OllamaClient client,
  String endpoint, {
  Future<void>? abortTrigger,
}) => switch (endpoint) {
  'chat' => client.chat.createStream(
    request: const ChatRequest(
      model: 'test',
      messages: [ChatMessage.user('Hi')],
    ),
    abortTrigger: abortTrigger,
  ),
  'generate' => client.completions.generateStream(
    request: const GenerateRequest(model: 'test', prompt: 'Hi'),
    abortTrigger: abortTrigger,
  ),
  'create' => client.models.createStream(
    request: const CreateRequest(model: 'test'),
    abortTrigger: abortTrigger,
  ),
  'pull' => client.models.pullStream(
    request: const PullRequest(model: 'test'),
    abortTrigger: abortTrigger,
  ),
  'push' => client.models.pushStream(
    request: const PushRequest(model: 'test'),
    abortTrigger: abortTrigger,
  ),
  _ => throw ArgumentError.value(endpoint, 'endpoint', 'Unknown streaming API'),
};

void main() {
  late PendingTransport transport;
  late OllamaClient client;
  setUp(() {
    transport = PendingTransport();
    client = OllamaClient(httpClient: transport);
  });
  tearDown(() async {
    client.close();
    await transport.dispose();
  });

  test(
    'pull preserves per-layer counters through byte splits and final EOF',
    () async {
      final sent = transport.sent.stream.first;
      final result = startStream(client, 'pull').toList();
      final wire = utf8.encode(
        '{"status":"café","digest":"a","total":10,"completed":9}\r\n'
        '{"status":"next","digest":"b","completed":0}\n'
        '{"status":"success"}',
      );
      (await sent).response.complete(
        http.StreamedResponse(
          Stream.fromIterable(wire.map((byte) => [byte])),
          200,
        ),
      );
      expect(await result.timeout(deadline), [
        const StatusEvent(status: 'café', digest: 'a', total: 10, completed: 9),
        const StatusEvent(status: 'next', digest: 'b', completed: 0),
        const StatusEvent(status: 'success'),
      ]);
    },
  );

  test('closing during credentials prevents a later send', () async {
    final auth = DelayedAuth();
    final pending = OllamaClient(
      httpClient: transport,
      config: OllamaConfig(authProvider: auth),
    );
    final result = expectLater(
      startStream(pending, 'chat'),
      emitsInOrder([emitsError(isStateError), emitsDone]),
    );
    await auth.started.future;
    pending.close();
    auth.credentials.complete(const NoAuthCredentials());
    await result.timeout(deadline);
    expect(transport.requests, isEmpty);
    expect(transport.closeCount, 0);
  });

  test('definitive success wins while body cleanup is pending', () async {
    final sent = transport.sent.stream.first;
    final abort = Completer<void>();
    final cleanup = Completer<void>();
    final cancel = Completer<void>();
    final body = StreamController<List<int>>(
      onCancel: () {
        cancel.complete();
        return cleanup.future;
      },
    );
    final result = startStream(
      client,
      'pull',
      abortTrigger: abort.future,
    ).toList();
    (await sent).response.complete(http.StreamedResponse(body.stream, 200));
    body.add(utf8.encode('{"status":"success"}\n'));
    try {
      await cancel.future.timeout(deadline);
      abort.complete();
      expect(await result.timeout(deadline), [
        const StatusEvent(status: 'success'),
      ]);
    } finally {
      cleanup.complete();
      await body.close();
    }
  });

  test('pauses suspend idle timeout and fragmented data resets it', () async {
    final short = OllamaClient(
      httpClient: transport,
      config: const OllamaConfig(timeout: Duration(milliseconds: 600)),
    );
    addTearDown(short.close);
    final sent = transport.sent.stream.first;
    final body = StreamController<List<int>>();
    final done = Completer<void>();
    final events = <Object?>[];
    final sub = startStream(
      short,
      'pull',
    ).listen(events.add, onError: events.add, onDone: done.complete);
    (await sent).response.complete(http.StreamedResponse(body.stream, 200));
    sub.pause();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    sub.resume();
    for (final part in ['{"sta', 'tus":', '"success"}\n']) {
      await Future<void>.delayed(const Duration(milliseconds: 240));
      body.add(utf8.encode(part));
    }
    await done.future.timeout(deadline);
    expect(events, [const StatusEvent(status: 'success')]);
    await sub.cancel();
    await body.close();
  });

  for (final endpoint in endpoints.keys) {
    final generation = endpoint == 'chat' || endpoint == 'generate';
    final terminal = generation ? '{"done":true}' : '{"status":"success"}';
    test(
      '$endpoint delivers partial data then exactly one EOF error',
      () async {
        final sent = transport.sent.stream.first;
        final result = expectLater(
          startStream(client, endpoint),
          emitsInOrder([
            emits(anything),
            emitsError(isA<StreamException>()),
            emitsDone,
          ]),
        );
        final partial = generation ? '{"done":false}' : '{"status":"loading"}';
        (await sent).response.complete(
          http.StreamedResponse(
            Stream.value(utf8.encode('$partial\n{"truncated"')),
            200,
          ),
        );
        await result.timeout(deadline);
      },
    );
    if (endpoint == 'create') continue;
    test(
      '$endpoint stops on its first definitive terminal while the socket stays open',
      () async {
        final sent = transport.sent.stream.first;
        final result = startStream(client, endpoint).toList();
        final canceled = Completer<void>();
        final body = StreamController<List<int>>(onCancel: canceled.complete);
        (await sent).response.complete(http.StreamedResponse(body.stream, 200));
        body.add(utf8.encode('bad\n$terminal\n$terminal\n{"error":"late"}\n'));
        expect(await result.timeout(deadline), hasLength(1));
        await canceled.future.timeout(deadline);
        await body.close();
        expect(transport.closeCount, 0);
      },
    );
  }

  for (final tail in [
    '{"error":{"message":"write failed"}}',
    '{"status":"writing"}',
    '{"status":"writing"}\n{"status":"success"}',
    '{"truncated"',
  ]) {
    test('implicit pull during create followed by $tail', () async {
      final sent = transport.sent.stream.first;
      final result = expectLater(
        startStream(client, 'create'),
        emitsInOrder([
          const StatusEvent(status: 'success'),
          if (tail.contains('writing')) const StatusEvent(status: 'writing'),
          if (tail.contains('success'))
            const StatusEvent(status: 'success')
          else if (tail.contains('error'))
            emitsError(
              isA<StreamException>().having(
                (e) => e.message,
                'message',
                'write failed',
              ),
            )
          else
            emitsError(isA<StreamException>()),
          emitsDone,
        ]),
      );
      (await sent).response.complete(
        http.StreamedResponse(
          Stream.value(utf8.encode('{"status":"success"}\n$tail')),
          200,
        ),
      );
      await result.timeout(deadline);
    });
  }

  for (final status in [null, 200, 500]) {
    test('idle stream times out and releases transport at $status', () async {
      final short = OllamaClient(
        httpClient: transport,
        config: const OllamaConfig(timeout: Duration(milliseconds: 100)),
      );
      addTearDown(short.close);
      final sent = transport.sent.stream.first;
      final result = expectLater(
        startStream(short, 'create'),
        emitsInOrder([
          if (status == 200) const StatusEvent(status: 'success'),
          emitsError(isA<TimeoutException>()),
          emitsDone,
        ]),
      );
      final pending = await sent;
      final canceled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: canceled.complete);
      void respond() {
        pending.response.complete(
          http.StreamedResponse(body.stream, status ?? 200),
        );
        body.add(utf8.encode('{"status":"success"}\n'));
      }

      if (status != null) respond();
      await result.timeout(deadline);
      await (pending.request as http.Abortable).abortTrigger!.timeout(deadline);
      if (status == null) respond();
      await canceled.future.timeout(deadline);
      await body.close();
      expect(transport.closeCount, 0);
    });
  }

  for (final endpoint in endpoints.keys) {
    test(
      '$endpoint aborts before headers without closing a borrowed client',
      () async {
        final sent = transport.sent.stream.first;
        final abort = Completer<void>();
        final result = startStream(
          client,
          endpoint,
          abortTrigger: abort.future,
        ).toList();
        final pending = await sent;
        expect(pending.request.url.path, endpoints[endpoint]);
        final nativeAbort = (pending.request as http.Abortable).abortTrigger!;
        final aborted = expectLater(result, throwsA(isA<AbortedException>()));
        abort.complete();
        await aborted.timeout(deadline);
        await nativeAbort.timeout(deadline);
        expect(transport.closeCount, 0);
      },
    );

    for (final headersReceived in [false, true]) {
      test(
        '$endpoint idle listener cancellation reaches the transport (headers=$headersReceived)',
        () async {
          final sent = transport.sent.stream.first;
          final subscription = startStream(client, endpoint).listen((_) {});
          final pending = await sent;
          expect(pending.request.url.path, endpoints[endpoint]);
          final started = Completer<void>();
          final canceled = Completer<void>();
          final body = StreamController<List<int>>(
            onListen: started.complete,
            onCancel: canceled.complete,
          );
          if (headersReceived) {
            pending.response.complete(http.StreamedResponse(body.stream, 200));
            await started.future.timeout(deadline);
            body.add(utf8.encode('{"incomplete":'));
          }
          await subscription.cancel().timeout(deadline);
          await (pending.request as http.Abortable).abortTrigger!.timeout(
            deadline,
          );
          if (!headersReceived) {
            pending.response.complete(http.StreamedResponse(body.stream, 200));
          }
          await canceled.future.timeout(deadline);
          await body.close();
          expect(transport.closeCount, 0);
        },
      );
    }
  }

  for (final status in [200, 400]) {
    test(
      'abort releases a stalled $status response body and preserves a sibling',
      () async {
        final sent = transport.sent.stream.first;
        final abort = Completer<void>();
        final result = startStream(
          client,
          'chat',
          abortTrigger: abort.future,
        ).toList();
        final pending = await sent;
        final bodyStarted = Completer<void>();
        final bodyCanceled = Completer<void>();
        final body = StreamController<List<int>>(
          onListen: bodyStarted.complete,
          onCancel: bodyCanceled.complete,
        );
        pending.response.complete(http.StreamedResponse(body.stream, status));
        await bodyStarted.future;
        // An incomplete UTF-8 sequence/NDJSON frame must not delay cancellation.
        body.add([0xe2]);
        final siblingSent = transport.sent.stream.first;
        final sibling = startStream(client, 'chat').toList();
        final other = await siblingSent;
        var siblingAborted = false;
        unawaited(
          (other.request as http.Abortable).abortTrigger!.then((_) {
            siblingAborted = true;
          }),
        );
        final aborted = expectLater(result, throwsA(isA<AbortedException>()));
        abort.complete();
        await aborted.timeout(deadline);
        await bodyCanceled.future.timeout(deadline);
        expect(siblingAborted, isFalse);
        other.response.complete(
          http.StreamedResponse(
            Stream.value(utf8.encode('{"done":true}')),
            200,
          ),
        );
        expect(await sibling, hasLength(1));
        expect(transport.closeCount, 0);
        await body.close();
      },
    );
  }

  test('listener cancellation releases an idle response body', () async {
    final sent = transport.sent.stream.first;
    final subscription = startStream(client, 'chat').listen((_) {});
    final pending = await sent;
    final started = Completer<void>();
    final canceled = Completer<void>();
    final body = StreamController<List<int>>(
      onListen: started.complete,
      onCancel: canceled.complete,
    );
    pending.response.complete(http.StreamedResponse(body.stream, 200));
    await started.future;
    await subscription.cancel().timeout(deadline);
    await canceled.future.timeout(deadline);
    await body.close();
  });

  for (final cancelListener in [false, true]) {
    test(
      'cancellation during authentication prevents a later send ($cancelListener)',
      () async {
        final auth = DelayedAuth();
        client.close();
        client = OllamaClient(
          config: OllamaConfig(authProvider: auth),
          httpClient: transport,
        );
        final abort = Completer<void>();
        final stream = startStream(client, 'chat', abortTrigger: abort.future);
        final subscription = stream.listen((_) {}, onError: (Object _) {});
        final done = Completer<void>();
        subscription.onDone(done.complete);
        await auth.started.future;
        if (cancelListener) {
          await subscription.cancel().timeout(deadline);
        } else {
          abort.complete();
          await done.future.timeout(deadline);
        }
        auth.credentials.complete(const NoAuthCredentials());
        await Future<void>.delayed(Duration.zero);
        expect(transport.requests, isEmpty);
      },
    );
  }

  test(
    'pre-cancellation prevents sending and late authentication errors are handled',
    () async {
      final auth = DelayedAuth();
      client.close();
      client = OllamaClient(
        config: OllamaConfig(authProvider: auth),
        httpClient: transport,
      );
      await expectLater(
        startStream(client, 'chat', abortTrigger: Future.value()).toList(),
        throwsA(isA<AbortedException>()),
      );
      auth.credentials.completeError(StateError('late credential failure'));
      await Future<void>.delayed(Duration.zero);
      expect(transport.requests, isEmpty);
    },
  );

  test(
    'a late response after cancellation is canceled when native abort is unsupported',
    () async {
      final sent = transport.sent.stream.first;
      final subscription = startStream(client, 'chat').listen((_) {});
      final pending = await sent;
      await subscription.cancel().timeout(deadline);
      final canceled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: canceled.complete);
      pending.response.complete(http.StreamedResponse(body.stream, 200));
      await canceled.future.timeout(deadline);
      await body.close();
    },
  );

  test(
    'pausing before headers propagates backpressure and resume preserves events',
    () async {
      final sent = transport.sent.stream.first;
      final events = <dynamic>[];
      final done = Completer<void>();
      final subscription = startStream(
        client,
        'chat',
      ).listen(events.add, onDone: done.complete);
      final pending = await sent;
      subscription.pause();
      final started = Completer<void>();
      final paused = Completer<void>();
      final resumed = Completer<void>();
      final body = StreamController<List<int>>(
        onListen: started.complete,
        onPause: () {
          if (!paused.isCompleted) paused.complete();
        },
        onResume: () {
          if (!resumed.isCompleted) resumed.complete();
        },
      );
      pending.response.complete(http.StreamedResponse(body.stream, 200));
      // A paused parser may defer subscribing to the body until resumed.
      await Future<void>.delayed(Duration.zero);
      body.add(utf8.encode('{}\n'));
      await Future<void>.delayed(Duration.zero);
      expect(events, isEmpty);
      subscription.resume();
      await started.future.timeout(deadline);
      await Future<void>.delayed(Duration.zero);
      subscription.pause();
      await paused.future.timeout(deadline);
      subscription.resume();
      await resumed.future.timeout(deadline);
      body.add(utf8.encode('{"done":true}'));
      await body.close();
      await done.future.timeout(deadline);
      expect(events, hasLength(2));
      await subscription.cancel();
    },
  );

  for (final endpoint in endpoints.keys) {
    test('$endpoint normal completion does not signal native abort', () async {
      final sent = transport.sent.stream.first;
      final result = startStream(client, endpoint).toList();
      final pending = await sent;
      var nativeAborted = false;
      unawaited(
        (pending.request as http.Abortable).abortTrigger!.then((_) {
          nativeAborted = true;
        }),
      );
      final terminal = endpoint == 'chat' || endpoint == 'generate'
          ? '{"done":true}'
          : '{"status":"success"}';
      pending.response.complete(
        http.StreamedResponse(
          Stream.value(utf8.encode('{}\n$terminal\n')),
          200,
        ),
      );
      expect(await result.timeout(deadline), hasLength(2));
      await Future<void>.delayed(Duration.zero);
      expect(nativeAborted, isFalse);
    });
  }

  for (final failure in [
    'transport',
    'body',
    'decoder',
    'converter',
    'inline',
    'http',
  ]) {
    test(
      '$failure errors terminate listeners and release active transport',
      () async {
        final sent = transport.sent.stream.first;
        final errors = <Object>[];
        final done = Completer<void>();
        startStream(
          client,
          'chat',
        ).listen((_) {}, onError: errors.add, onDone: done.complete);
        final pending = await sent;
        final canceled = Completer<void>();
        final body = StreamController<List<int>>(onCancel: canceled.complete);
        if (failure == 'transport') {
          pending.response.completeError(StateError('transport failure'));
        } else {
          pending.response.complete(
            http.StreamedResponse(body.stream, failure == 'http' ? 401 : 200),
          );
          switch (failure) {
            case 'body':
              body.addError(StateError('body failure'));
            case 'decoder':
              body.add([0xff]);
            case 'converter':
              body.add(utf8.encode('{"done":"invalid"}\n'));
            case 'inline':
              body.add(utf8.encode('{"error":"failed"}\n'));
            case 'http':
              body.add(utf8.encode('{"error":"denied"}'));
              unawaited(body.close());
          }
        }
        await done.future.timeout(deadline);
        expect(errors, hasLength(1));
        if (failure == 'inline') expect(errors.single, isA<StreamException>());
        if (failure == 'http') {
          expect(errors.single, isA<AuthenticationException>());
        }
        await (pending.request as http.Abortable).abortTrigger!.timeout(
          deadline,
        );
        if (failure != 'transport') await canceled.future.timeout(deadline);
        if (failure != 'transport') await body.close();
      },
    );
  }

  test(
    'request construction stays lazy and failures are stream errors',
    () async {
      var constructed = false;
      final stream = TestResource(transport)
          .streamRequest<Map<String, dynamic>>(
            createRequest: () {
              constructed = true;
              throw StateError('invalid request');
            },
            fromJson: (json) => json,
          );
      expect(constructed, isFalse);
      await expectLater(stream.toList(), throwsA(isA<StateError>()));
      expect(constructed, isTrue);
      expect(transport.requests, isEmpty);
    },
  );

  test('failed abort futures do not become unhandled stream errors', () async {
    final sent = transport.sent.stream.first;
    final signal = Completer<void>();
    final result = startStream(
      client,
      'chat',
      abortTrigger: signal.future,
    ).toList();
    final pending = await sent;
    final check = expectLater(
      result,
      throwsA(
        isA<AbortedException>()
            .having((e) => e.stage, 'stage', AbortionStage.duringStream)
            .having(
              (e) => e.reason.toString(),
              'reason',
              isNot(contains('private')),
            ),
      ),
    );
    signal.completeError(
      http.ClientException('signal', Uri.parse('https://host/?token=private')),
    );
    await check.timeout(deadline);
    await (pending.request as http.Abortable).abortTrigger!.timeout(deadline);
  });

  test(
    'an abort after normal completion does not emit another terminal event',
    () async {
      final sent = transport.sent.stream.first;
      final signal = Completer<void>();
      final result = startStream(
        client,
        'chat',
        abortTrigger: signal.future,
      ).toList();
      final pending = await sent;
      pending.response.complete(
        http.StreamedResponse(Stream.value(utf8.encode('{"done":true}')), 200),
      );
      expect(await result.timeout(deadline), hasLength(1));
      signal.complete();
      await Future<void>.delayed(Duration.zero);
    },
  );
  for (final typed in [false, true]) {
    test(
      'NDJSON parser forwards cancellation with a partial frame (typed=$typed)',
      () async {
        final started = Completer<void>();
        final canceled = Completer<void>();
        final body = StreamController<List<int>>(
          onListen: started.complete,
          onCancel: canceled.complete,
        );
        final Stream<dynamic> parsed = typed
            ? parseNDJSONAs(body.stream, ChatStreamEvent.fromJson)
            : parseNDJSON(body.stream);
        final subscription = parsed.listen((_) {});
        await started.future;
        body.add(utf8.encode('{"done":'));
        await Future<void>.delayed(Duration.zero);
        await subscription.cancel().timeout(deadline);
        await canceled.future.timeout(deadline);
        await body.close();
      },
    );
  }

  test(
    'typed parser converter failures terminate without waiting for another line',
    () async {
      final canceled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: canceled.complete);
      final errors = <Object>[];
      final done = Completer<void>();
      final subscription = parseNDJSONAs(
        body.stream,
        ChatStreamEvent.fromJson,
      ).listen((_) {}, onError: errors.add, onDone: done.complete);
      body.add(utf8.encode('{"done":"invalid"}\n{"done":false}\n'));
      await done.future.timeout(deadline);
      await canceled.future.timeout(deadline);
      expect(errors, hasLength(1));
      await subscription.cancel();
      await body.close();
    },
  );
  test(
    'abort during a pause cancels transport before queued errors are resumed',
    () async {
      final sent = transport.sent.stream.first;
      final abort = Completer<void>();
      final errors = <Object>[];
      final done = Completer<void>();
      final subscription = startStream(
        client,
        'chat',
        abortTrigger: abort.future,
      ).listen((_) {}, onError: errors.add, onDone: done.complete);
      final pending = await sent;
      final started = Completer<void>();
      final canceled = Completer<void>();
      final body = StreamController<List<int>>(
        onListen: started.complete,
        onCancel: canceled.complete,
      );
      pending.response.complete(http.StreamedResponse(body.stream, 200));
      await started.future;
      subscription.pause();
      abort.complete();
      await canceled.future.timeout(deadline);
      await (pending.request as http.Abortable).abortTrigger!.timeout(deadline);
      expect(errors, isEmpty);
      subscription.resume();
      await done.future.timeout(deadline);
      expect(errors.single, isA<AbortedException>());
      await subscription.cancel();
      await body.close();
    },
  );

  test(
    'late transport and cleanup failures after cancellation are handled',
    () async {
      final sent = transport.sent.stream.first;
      final subscription = startStream(client, 'chat').listen((_) {});
      final pending = await sent;
      await subscription.cancel().timeout(deadline);
      pending.response.completeError(StateError('late transport failure'));
      await Future<void>.delayed(Duration.zero);

      final secondSent = transport.sent.stream.first;
      final second = startStream(client, 'chat').listen((_) {});
      final secondPending = await secondSent;
      final started = Completer<void>();
      final body = StreamController<List<int>>(
        onListen: started.complete,
        onCancel: () => Future<void>.error(StateError('cleanup failure')),
      );
      secondPending.response.complete(http.StreamedResponse(body.stream, 200));
      await started.future;
      await second.cancel().timeout(deadline);
      await Future<void>.delayed(Duration.zero);
      await body.close();
    },
  );
}
