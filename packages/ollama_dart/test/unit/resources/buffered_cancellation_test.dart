import 'dart:async' hide TimeoutException;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

import 'streaming_cancellation_test.dart' show DelayedAuth, PendingTransport;

void main() {
  const chat = ChatRequest(
    model: 'm',
    messages: [ChatMessage.user('hello')],
    stream: true,
  );
  const generate = GenerateRequest(model: 'm', prompt: 'hello', stream: true);
  const pull = PullRequest(model: 'm', stream: true);
  const push = PushRequest(model: 'm', stream: true);
  const create = CreateRequest(model: 'm', from: 'base', stream: true);

  final calls = <String, Future<void> Function(OllamaClient, Future<void>)>{
    'POST chat': (c, stop) => c.chat.create(request: chat, abortTrigger: stop),
    'POST generate': (c, stop) =>
        c.completions.generate(request: generate, abortTrigger: stop),
    'POST embed': (c, stop) => c.embeddings.create(
      request: const EmbedRequest(model: 'm', input: EmbedInput.string('text')),
      abortTrigger: stop,
    ),
    'GET version': (c, stop) => c.version.get(abortTrigger: stop),
    'GET tags': (c, stop) => c.models.list(abortTrigger: stop),
    'GET ps': (c, stop) => c.models.ps(abortTrigger: stop),
    'POST show': (c, stop) => c.models.show(
      request: const ShowRequest(model: 'm'),
      abortTrigger: stop,
    ),
    'POST create': (c, stop) =>
        c.models.create(request: create, abortTrigger: stop),
    'POST copy': (c, stop) => c.models.copy(
      request: const CopyRequest(source: 'm', destination: 'm2'),
      abortTrigger: stop,
    ),
    'DELETE delete': (c, stop) => c.models.delete(
      request: const DeleteRequest(model: 'm'),
      abortTrigger: stop,
    ),
    'POST pull': (c, stop) => c.models.pull(request: pull, abortTrigger: stop),
    'POST push': (c, stop) => c.models.push(request: push, abortTrigger: stop),
  };
  for (final entry in calls.entries) {
    test(
      '${entry.key} forwards cancellation through headers and prevents pre-aborted sends',
      () async {
        final transport = PendingTransport();
        addTearDown(transport.dispose);
        final client = OllamaClient(
          httpClient: transport,
          config: const OllamaConfig(
            baseUrl: 'https://example.test/proxy?tenant=t',
          ),
        );
        addTearDown(client.close);
        await expectLater(
          entry
              .value(client, Future<void>.value())
              .timeout(const Duration(seconds: 2)),
          throwsA(
            isA<AbortedException>().having(
              (e) => e.stage,
              'stage',
              AbortionStage.beforeRequest,
            ),
          ),
        );
        expect(transport.requests, isEmpty);
        final stop = Completer<void>();
        final sent = transport.sent.stream.first;
        final failure = expectLater(
          entry.value(client, stop.future),
          throwsA(
            isA<AbortedException>().having(
              (e) => e.stage,
              'stage',
              AbortionStage.duringRequest,
            ),
          ),
        );
        final pending = await sent;
        final request = pending.request;
        final parts = entry.key.split(' ');
        expect(request.method, parts.first);
        expect(
          request.url,
          Uri.parse('https://example.test/proxy/api/${parts.last}?tenant=t'),
        );
        if ([
          'chat',
          'generate',
          'pull',
          'push',
          'create',
        ].contains(parts.last)) {
          final body =
              jsonDecode(await request.finalize().bytesToString())
                  as Map<String, dynamic>;
          expect(body['stream'], false);
        }
        stop.complete();
        await failure;
        await (request as http.Abortable).abortTrigger!.timeout(
          const Duration(seconds: 2),
        );
        expect(transport.requests, hasLength(1));
        client.close();
        expect(transport.closeCount, 0);
      },
    );
  }

  test('cancel during authentication prevents embedding work', () async {
    final auth = DelayedAuth();
    final transport = PendingTransport();
    addTearDown(transport.dispose);
    final client = OllamaClient(
      httpClient: transport,
      config: OllamaConfig(authProvider: auth),
    );
    addTearDown(client.close);
    final stop = Completer<void>();
    final failure = expectLater(
      calls['POST embed']!(client, stop.future),
      throwsA(
        isA<AbortedException>().having(
          (e) => e.stage,
          'stage',
          AbortionStage.beforeRequest,
        ),
      ),
    );
    await auth.started.future;
    stop.completeError(StateError('stop'));
    await failure;
    auth.credentials.complete(const NoAuthCredentials());
    await Future<void>.delayed(Duration.zero);
    expect(transport.requests, isEmpty);
  });

  test(
    'cancelling a chat body leaves concurrent version lookup usable',
    () async {
      final transport = PendingTransport();
      addTearDown(transport.dispose);
      final client = OllamaClient(httpClient: transport);
      addTearDown(client.close);
      final stop = Completer<void>();
      final sent = transport.sent.stream.first;
      final failure = expectLater(
        client.chat.create(request: chat, abortTrigger: stop.future),
        throwsA(
          isA<AbortedException>().having(
            (e) => e.stage,
            'stage',
            AbortionStage.duringResponse,
          ),
        ),
      );
      final pending = await sent;
      final listening = Completer<void>();
      final cancelled = Completer<void>();
      final body = StreamController<List<int>>(
        onListen: listening.complete,
        onCancel: cancelled.complete,
      );
      pending.response.complete(http.StreamedResponse(body.stream, 200));
      await listening.future;
      final lookup = transport.sent.stream.first;
      final version = client.version.get();
      final other = await lookup;
      stop.complete();
      await failure;
      await cancelled.future;
      await body.close();
      other.response.complete(
        http.StreamedResponse(
          Stream.value(utf8.encode('{"version":"1"}')),
          200,
        ),
      );
      expect((await version).version, '1');
      expect(transport.closeCount, 0);
    },
  );

  for (final override in [false, true]) {
    test(
      'NDJSON negotiates all five operations (custom Accept=$override)',
      () async {
        final chatInput = chat.copyWith(stream: false);
        final generateInput = generate.copyWith(stream: false);
        final createInput = create.copyWith(stream: false);
        final pullInput = pull.copyWith(stream: false);
        final pushInput = push.copyWith(stream: false);
        final paths = <String>[];
        final client = OllamaClient(
          config: OllamaConfig(defaultHeaders: {if (override) 'aCcEpT': '*/*'}),
          httpClient: MockClient((req) async {
            paths.add(req.url.path);
            expect(
              req.headers['accept'],
              override ? '*/*' : 'application/x-ndjson',
            );
            expect(req.headers['content-type'], startsWith('application/json'));
            expect(
              (jsonDecode(req.body) as Map<String, dynamic>)['stream'],
              true,
            );
            return http.Response(
              paths.length <= 2 ? '{"done":true}' : '{"status":"success"}',
              200,
            );
          }),
        );
        addTearDown(client.close);
        expect(
          (await client.chat.createStream(request: chatInput).single).done,
          isTrue,
        );
        expect(
          (await client.completions
                  .generateStream(request: generateInput)
                  .single)
              .done,
          isTrue,
        );
        expect(
          (await client.models.createStream(request: createInput).single)
              .status,
          'success',
        );
        expect(
          (await client.models.pullStream(request: pullInput).single).status,
          'success',
        );
        expect(
          (await client.models.pushStream(request: pushInput).single).status,
          'success',
        );
        expect(chatInput.stream, isFalse);
        expect(generateInput.stream, isFalse);
        expect(createInput.stream, isFalse);
        expect(pullInput.stream, isFalse);
        expect(pushInput.stream, isFalse);
        expect(paths, [
          '/api/chat',
          '/api/generate',
          '/api/create',
          '/api/pull',
          '/api/push',
        ]);
      },
    );
  }
}
