@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const _socketTimeout = Duration(seconds: 4);
const _scopedToken = 'auth_tokens/scoped+loopback-fixture';

class _LoopbackGenie {
  final HttpServer server;
  final request = Completer<HttpRequest>();
  final socket = Completer<WebSocket>();
  late final frames = StreamIterator<dynamic>(
    Stream.fromFuture(socket.future).asyncExpand((socket) => socket),
  );

  _LoopbackGenie._(this.server) {
    server.listen((incoming) async {
      request.complete(incoming);
      socket.complete(await WebSocketTransformer.upgrade(incoming));
    });
  }

  static Future<_LoopbackGenie> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fixture = _LoopbackGenie._(server);
    addTearDown(() async {
      await fixture.frames.cancel();
      await server.close(force: true);
    });
    return fixture;
  }

  GenieResource resource({GoogleAIConfig? config}) {
    final client = GoogleAIClient(
      config:
          config ??
          GoogleAIConfig(
            baseUrl:
                'http://127.0.0.1:${server.port}/proxy/?key=stale&route=preview',
            authProvider: const ApiKeyProvider('backend-fixture'),
            apiVersion: ApiVersion.v1,
            defaultHeaders: const {
              'X-Goog-Api-Key': 'header-stale',
              'Authorization': 'bearer stale',
              'API-Revision': 'old',
              'x-test': 'retained',
            },
            defaultQueryParams: const {
              'auth_token': 'query-stale',
              'access_token': 'oauth-stale',
            },
          ),
    );
    addTearDown(client.close);
    return client.interactions.genie;
  }

  Future<dynamic> nextFrame() async {
    expect(await frames.moveNext().timeout(_socketTimeout), isTrue);
    return jsonDecode(frames.current as String);
  }

  Future<void> send(Map<String, dynamic> frame, {bool binary = false}) async {
    final text = jsonEncode(frame);
    final connection = await socket.future.timeout(_socketTimeout);
    connection.add(binary ? utf8.encode(text) : text);
  }
}

LiveInteractionsResource _live(_LoopbackGenie fixture) =>
    LiveInteractionsResource(
      fixture.resource(
        config: GoogleAIConfig(
          baseUrl: 'http://127.0.0.1:${fixture.server.port}/proxy/?key=old',
          authProvider: const ApiKeyProvider('backend-fixture'),
          defaultHeaders: const {'Authorization': 'stale'},
        ),
      ),
    );

void main() {
  test(
    'invalid live creation fails before delivering the acknowledgement',
    () async {
      for (final id in [null, ' ', 123]) {
        final server = await _LoopbackGenie.start();
        final session = await _live(
          server,
        ).start(const LiveInteractionOptions());
        addTearDown(session.detach);
        await server.nextFrame();
        await server.send({
          'event_type': 'interaction.created',
          'interaction_id': ?id,
        });
        await expectLater(
          session.receive(),
          emitsInOrder([
            emitsError(isA<GenieConnectionException>()),
            emitsDone,
          ]),
        );
        expect(session.id, isNull);
      }
    },
  );
  test(
    'an upgrade completed after client close sends no attach frame',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final client = GoogleAIClient(
        config: GoogleAIConfig(
          baseUrl: 'http://127.0.0.1:${server.port}',
          authProvider: const ApiKeyProvider('backend'),
        ),
      );
      final incoming = Completer<HttpRequest>();
      server.listen(incoming.complete);
      final opening = client.interactions.live.connect(
        'i',
        options: const LiveInteractionOptions(),
      );
      final request = await incoming.future;
      client.close();
      final socket = await WebSocketTransformer.upgrade(request);
      await expectLater(opening, throwsA(isA<GenieConnectionException>()));
      expect(await socket.toList().timeout(_socketTimeout), isEmpty);
    },
  );

  test(
    'create, mint and revoke a scoped token without logging sensitive paths',
    () async {
      final token = 'auth_tokens/${'a' * 64}';
      var count = 0;
      final httpClient = MockClient((request) async {
        expect(request.headers['x-goog-api-key'], 'server');
        expect(request.followRedirects, isFalse);
        expect(request.url.queryParameters, isEmpty);
        count++;
        if (count == 1) {
          expect(request.method, 'POST');
          expect(request.url.path, '/v1beta/interactions');
          expect(jsonDecode(request.body), {
            'model': 'gemini-live-duplex-1',
            'store': false,
            'input_mode': 'silent',
            'input': 'hello',
            'generation_config': {
              'thinking_level': 'medium',
              'audio_config': {
                'input_stream': 'audio/pcm;rate=16000',
                'vad_mode': 'auto',
                'standby_config': {'idle_timeout_seconds': 5},
              },
            },
          });
          return http.Response('{"id":"i"}', 200);
        }
        if (count == 2) {
          expect(request.url.path, '/v1beta/interactions/i/auth_tokens');
          expect(jsonDecode(request.body), {
            'expire_time': '2027-01-01T00:00:00.000Z',
          });
          return http.Response(
            jsonEncode({
              'auth_token': token,
              'expires_at': '2027-01-01T00:00:00Z',
            }),
            200,
          );
        }
        expect(request.method, 'DELETE');
        expect(request.url.path, '/v1beta/interactions/i/$token');
        if (count == 4) throw http.ClientException('bad $token');
        return http.Response('', 204);
      });
      final client = GoogleAIClient(
        config: const GoogleAIConfig(
          authProvider: ApiKeyProvider('server'),
          defaultQueryParams: {'key': 'stale'},
        ),
        httpClient: httpClient,
      );
      addTearDown(httpClient.close);
      addTearDown(client.close);
      final live = client.interactions.live;
      await expectLater(
        live.create(
          const LiveInteractionOptions(),
          abortTrigger: Future<void>.value(),
        ),
        throwsA(isA<AbortedException>()),
      );
      expect(count, 0);
      final id = await live.create(
        const LiveInteractionOptions(
          model: LiveInteractionModel.duplex,
          seed: InteractionInput.text('hello'),
          generationConfig: InteractionGenerationConfig(
            thinkingLevel: InteractionThinkingLevel.medium,
          ),
          audioConfig: LiveInteractionAudioConfig(standbySeconds: 5),
        ),
      );
      final scoped = await live.createAuthToken(
        id,
        expireTime: DateTime.utc(2027),
      );
      expect(scoped.expiresAt, DateTime.utc(2027));
      await live.revokeAuthToken(id, scoped.authToken);
      await expectLater(
        live.revokeAuthToken(id, token.split('/').last),
        throwsA(
          isA<GenieConnectionException>().having(
            (e) => e.toString(),
            'diagnostics',
            isNot(contains('a' * 64)),
          ),
        ),
      );
      await expectLater(live.revokeAuthToken(id, 'x'), throwsArgumentError);
      expect(count, 4);
    },
  );
  test(
    'direct creation, microphone, function responses and ordered startup events',
    () async {
      final server = await _LoopbackGenie.start();
      final session = await _live(server).start(
        const LiveInteractionOptions(
          audioConfig: LiveInteractionAudioConfig(manual: true),
        ),
      );
      addTearDown(session.detach);
      final request = await server.request.future;
      expect(request.headers.value('x-goog-api-key'), 'backend-fixture');
      expect(request.uri.query, isEmpty);
      expect(await server.nextFrame(), {
        'event_type': 'interaction.create',
        'model': 'gemini-live-1',
        'store': false,
        'generation_config': {
          'audio_config': {
            'input_stream': 'audio/pcm;rate=16000',
            'vad_mode': 'manual',
          },
        },
      });
      await server.send({
        'events': [
          {'event_type': 'interaction.created', 'interaction_id': 'new'},
          {
            'event_type': 'output.transcript.delta',
            'text': 'Hi',
            'transcript_id': 't',
          },
          {'event_type': 'output.audio.append', 'data': 'AA=='},
          {'event_type': 'output.audio.stop'},
          {'event_type': 'interaction.status_update', 'status': 'idle'},
          {
            'event_type': 'function_call',
            'arguments': {'x': 1},
          },
          {'event_type': 'media.standby'},
          {'event_type': 'media.active'},
          {'event_type': 'step.start'},
          {
            'event_type': 'usage_update',
            'usage': {'tokens': 2},
          },
          {'event_type': 'future', 'unknown': true},
        ],
      }, binary: true);
      expect(
        (await session.receive().first).type,
        LiveInteractionEventType.interactionCreated,
      );
      expect(session.id, 'new');
      session
        ..update(systemInstruction: 'change')
        ..activity(speaking: true)
        ..appendAudio([0, 1])
        ..activity(speaking: false)
        ..stopAudio()
        ..appendVideo([0, 1], streamId: 'v')
        ..functionResult(callId: 'c', name: 'tool', result: {'ok': true});
      for (final type in [
        'interaction.update',
        'input.audio.activity_start',
        'input.audio.append',
        'input.audio.activity_end',
        'input.audio.stop',
        'input.video.append',
        'function_result',
      ]) {
        final frame = await server.nextFrame() as Map;
        expect(frame['event_type'], type);
        if (type == 'input.audio.append') expect(frame['data'], 'AAE=');
        if (type == 'function_result') expect(frame['call_id'], 'c');
      }
      final done = session.complete();
      expect(await server.nextFrame(), {'event_type': 'interaction.complete'});
      await server.send({
        'event_type': 'interaction.completed',
        'usage': {'total': 42},
      });
      await done;
      final events = await session.receive().toList();
      expect(events.first.text, 'Hi');
      expect(events[1].data, 'AA==');
      expect(events[2].isIdle, isFalse);
      expect(events[3].isIdle, isTrue);
      expect(events[4].arguments, {'x': 1});
      expect(events[9].json['unknown'], true);
      expect(events.last.usage, {'total': 42});
      expect(session.stopAudio, throwsStateError);
    },
  );
  test('scoped reconnect and diagnostic redaction', () async {
    final server = await _LoopbackGenie.start();
    final session = await _live(server).connect(
      'i',
      options: const LiveInteractionOptions(),
      authToken: _scopedToken,
    );
    addTearDown(session.detach);
    final request = await server.request.future;
    expect(request.headers.value('x-goog-api-key'), isNull);
    expect(request.headers.value('authorization'), isNull);
    expect(request.uri.queryParameters, {'auth_token': _scopedToken});
    expect(await server.nextFrame(), {
      'event_type': 'interaction.connect',
      'id': 'i',
    });
    expect(
      () => session.update(systemInstruction: 'new'),
      throwsUnsupportedError,
    );
    await server.send({
      'event_type': 'error',
      'error': {'message': Uri.encodeComponent(_scopedToken)},
    });
    await server.send({'event_type': 'interaction.requires_reconnection'});
    await (await server.socket.future).close(1000);
    final events = await session.receive().toList();
    expect(events.first.json['error'], {'message': '[redacted]'});
    expect(
      events.last.type,
      LiveInteractionEventType.interactionRequiresReconnection,
    );
    expect(session.id, 'i');
  });
  test(
    'Duplex updates only custom functions and waits for cancellation',
    () async {
      final server = await _LoopbackGenie.start();
      final session = await _live(server).connect(
        'i',
        options: const LiveInteractionOptions(
          model: LiveInteractionModel.duplex,
        ),
      );
      addTearDown(session.detach);
      await server.nextFrame();
      expect(() => session.input([]), throwsUnsupportedError);
      expect(session.stopAudio, throwsUnsupportedError);
      expect(
        () => session.update(systemInstruction: 'x'),
        throwsUnsupportedError,
      );
      session.update(tools: const [FunctionTool(name: 'read')]);
      expect((await server.nextFrame() as Map)['tools'], [
        {'type': 'function', 'name': 'read'},
      ]);
      final cancel = session.cancel();
      expect(await server.nextFrame(), {'event_type': 'interaction.cancel'});
      await server.send({'event_type': 'interaction.cancelled'});
      await cancel;
      expect(
        (await session.receive().single).type,
        LiveInteractionEventType.interactionCancelled,
      );
    },
  );

  test(
    'uses pinned v1beta header authentication and drains typed media and terminal events',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_loopback',
        authToken: _scopedToken,
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      final request = await fixture.request.future;
      expect(request.uri.path, '/proxy/v1beta/interactions/live');
      expect(request.uri.queryParameters, {'route': 'preview'});
      expect(request.headers.value('x-goog-api-key'), _scopedToken);
      expect(request.headers.value('api-revision'), '2026-05-20');
      expect(request.headers.value('authorization'), isNull);
      expect(request.headers.value('x-test'), 'retained');
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_loopback',
      });
      expect(
        () => session.sendBatch([
          const GenieWorldSetup(prompt: 'A riverside village'),
          const GenieTextInput(' '),
        ]),
        throwsArgumentError,
      );
      expect(() => session.sendText('before setup'), throwsStateError);
      session.sendBatch([
        GenieWorldSetup(
          prompt: 'A riverside village',
          referenceImage: GenieReferenceImage.bytes([
            1,
            2,
            3,
          ], mimeType: 'image/jpeg'),
        ),
        const GenieUserAction(action: GenieAction.keyDown, key: GenieKey.w),
        const GenieTextInput('A boat approaches'),
      ]);
      expect(await fixture.nextFrame(), {
        'events': [
          {
            'event_type': 'world_setup',
            'world_prompt': {'text': 'A riverside village'},
            'reference_image': {'data': 'AQID', 'mime_type': 'image/jpeg'},
          },
          {'event_type': 'user_action', 'action': 'key_down', 'input': 'key_w'},
          {
            'event_type': 'input',
            'content': [
              {'type': 'text', 'text': 'A boat approaches'},
            ],
          },
        ],
      });
      expect(
        () => session.send(const GenieWorldSetup(prompt: 'new setup')),
        throwsStateError,
      );
      session.send(
        const GenieUserAction(action: GenieAction.keyUp, key: GenieKey.w),
      );
      expect(await fixture.nextFrame(), {
        'event_type': 'user_action',
        'action': 'key_up',
        'input': 'key_w',
      });

      final received = StreamIterator(session.receive());
      addTearDown(received.cancel);
      final connected = received.moveNext();
      await fixture.send({
        'event_type': 'interaction.connected',
        'interaction_id': 'server-reported',
        'interaction': {
          'id': 'server-reported',
          'status': 'in_progress',
          'model': 'genie-4',
        },
      });
      expect(await connected, isTrue);
      expect(
        received.current,
        isA<GenieConnectedEvent>()
            .having((e) => e.interactionId, 'id', 'server-reported')
            .having((e) => e.interaction?.model, 'model', 'genie-4'),
      );
      expect(session.id, 'int_loopback');
      await expectLater(session.receive(), emitsError(isA<StateError>()));

      final nextVideo = received.moveNext();
      await fixture.send({
        'events': [
          {
            'event_type': 'step.delta',
            'index': 0,
            'delta': {
              'type': 'video',
              'mime_type': 'image/jpeg',
              'data': 'AQID',
            },
          },
          {
            'event_type': 'step.delta',
            'index': 0,
            'delta': {
              'type': 'audio',
              'mime_type': 'audio/l16',
              'data': 'BAUGBw==',
            },
          },
          {
            'event_type': 'error',
            'error': {
              'code': 'permission_denied',
              'message': 'credential $_scopedToken',
            },
          },
          {'event_type': 'test.future', 'payload': 7},
        ],
      }, binary: true);
      expect(await nextVideo, isTrue);
      final video = received.current as GenieStepEvent;
      expect(
        (video.step as StepDeltaEvent).delta,
        isA<VideoDelta>().having(
          (delta) => delta.mimeType,
          'MIME',
          'image/jpeg',
        ),
      );
      expect(video.mediaBytes, [1, 2, 3]);
      expect(await received.moveNext(), isTrue);
      final audio = received.current as GenieStepEvent;
      expect((audio.step as StepDeltaEvent).delta, isA<AudioDelta>());
      expect(audio.mediaBytes, [4, 5, 6, 7]);
      expect(await received.moveNext(), isTrue);
      expect(
        (received.current as GenieErrorEvent).error?.message,
        'credential [redacted]',
      );
      expect(await received.moveNext(), isTrue);
      expect((received.current as GenieUnknownEvent).rawJson['payload'], 7);

      var acknowledged = false;
      final completion = session.complete().then((_) => acknowledged = true);
      expect(await fixture.nextFrame(), {'event_type': 'interaction.complete'});
      expect(acknowledged, isFalse);
      expect(
        () => session.sendText('after complete started'),
        throwsStateError,
      );
      final nextTerminal = received.moveNext();
      await fixture.send({
        'events': [
          {
            'event_type': 'interaction.completed',
            'status': {'code': 0},
            'usage': {'total_output_tokens': 8},
          },
          {'event_type': 'test.trailing'},
        ],
      });
      expect(await nextTerminal, isTrue);
      final terminal = received.current as GenieTerminalEvent;
      expect(terminal.completed, isTrue);
      expect(terminal.status?.code, 0);
      expect(terminal.usage?.totalOutputTokens, 8);
      await completion;
      expect(await received.moveNext(), isFalse);
      await session.complete();
    },
  );

  test(
    'redacts URI-encoded diagnostics and rejects nonzero completion status',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_failed_completion',
        authToken: _scopedToken,
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_failed_completion',
      });

      final tokenInQuery = Uri.encodeQueryComponent(_scopedToken);
      final mixedCaseTokenInQuery = tokenInQuery.replaceFirst('%2F', '%2f');
      final completionError = throwsA(
        isA<GenieConnectionException>().having(
          (e) => e.message,
          'message',
          contains('RPC status 13'),
        ),
      );
      final completed = expectLater(session.complete(), completionError);
      expect(await fixture.nextFrame(), {'event_type': 'interaction.complete'});
      await fixture.send({
        'events': [
          {
            'event_type': 'error',
            'error': {
              'code': 'permission_denied',
              'message': 'Upstream URL ?auth_token:$tokenInQuery',
            },
          },
          {
            'event_type': 'interaction.completed',
            'status': {
              'code': 13,
              'message':
                  'Internal processing failure for $mixedCaseTokenInQuery',
              'details': [
                {'target-$tokenInQuery': 'raw $_scopedToken'},
              ],
            },
          },
        ],
      });
      await completed;
      await expectLater(session.complete(), completionError);

      final events = await session.receive().toList().timeout(_socketTimeout);
      expect(events, hasLength(2));
      final reportedError = (events.first as GenieErrorEvent).error;
      expect(reportedError?.message, 'Upstream URL ?auth_token:[redacted]');
      final terminal = events.last as GenieTerminalEvent;
      expect(terminal.completed, isTrue);
      expect(terminal.status?.code, 13);
      expect(
        terminal.status?.message,
        'Internal processing failure for [redacted]',
      );
      expect(terminal.status?.details, [
        {'target-[redacted]': 'raw [redacted]'},
      ]);
    },
  );

  test(
    'detach after a terminal event discards unread events and sends no disconnect',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_finished',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_finished',
      });
      final completed = session.complete();
      expect(await fixture.nextFrame(), {'event_type': 'interaction.complete'});
      await fixture.send({
        'events': [
          {'event_type': 'interaction.connected'},
          {'event_type': 'interaction.completed'},
        ],
      });
      await completed;
      await session.detach();
      expect(await session.receive().toList(), isEmpty);
      expect(await fixture.frames.moveNext().timeout(_socketTimeout), isFalse);
    },
  );

  for (final paused in [false, true]) {
    test(
      'preserves terminal and control events when the receiver is ${paused ? 'paused' : 'absent'}',
      () async {
        final fixture = await _LoopbackGenie.start();
        final session = await fixture.resource().connect(
          'int_backpressure',
          timeout: _socketTimeout,
        );
        addTearDown(session.detach);
        expect(await fixture.nextFrame(), {
          'event_type': 'interaction.connect',
          'id': 'int_backpressure',
        });
        final events = <GenieServerEvent>[];
        final drained = Completer<void>();
        final StreamSubscription<GenieServerEvent>? receiver;
        if (paused) {
          receiver = session.receive().listen(
            events.add,
            onDone: drained.complete,
          )..pause();
          addTearDown(receiver.cancel);
        } else {
          receiver = null;
        }
        final completed = session.complete();
        expect(await fixture.nextFrame(), {
          'event_type': 'interaction.complete',
        });
        await fixture.send({
          'events': [
            {'event_type': 'interaction.connected'},
            for (var index = 0; index < 520; index++)
              {
                'event_type': 'step.delta',
                'index': index,
                'delta': {
                  'type': 'video',
                  'mime_type': 'image/jpeg',
                  'data': 'AQID',
                },
              },
            {'event_type': 'test.control'},
            {'event_type': 'interaction.completed'},
          ],
        }, binary: true);
        await completed.timeout(_socketTimeout);

        if (receiver == null) {
          events.addAll(
            await session.receive().toList().timeout(_socketTimeout),
          );
        } else {
          receiver.resume();
          await drained.future.timeout(_socketTimeout);
        }
        expect(events, hasLength(513));
        expect(events.first, isA<GenieConnectedEvent>());
        expect(events[events.length - 2].eventType, 'test.control');
        expect(events.last, isA<GenieTerminalEvent>());
        expect(
          events.whereType<GenieStepEvent>().map(
            (event) => (event.step as StepDeltaEvent).index,
          ),
          List.generate(510, (i) => i + 10),
        );
      },
    );
  }

  test(
    'retains terminal acknowledgement after a control-only overflow',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_control',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_control',
      });
      final completed = session.complete();
      expect(await fixture.nextFrame(), {'event_type': 'interaction.complete'});
      await fixture.send({
        'events': [
          for (var index = 0; index < 513; index++)
            {'event_type': 'test.control', 'index': index},
          {
            'event_type': 'interaction.completed',
            'status': {'code': 0},
          },
        ],
      });
      await completed.timeout(_socketTimeout);
      final events = await session.receive().toList().timeout(_socketTimeout);
      expect(events, hasLength(513));
      expect(
        events.whereType<GenieUnknownEvent>().map((e) => e.rawJson['index']),
        List.generate(512, (i) => i),
      );
      expect(
        events.last,
        isA<GenieTerminalEvent>().having((e) => e.status?.code, 'code', 0),
      );
      expect(await fixture.frames.moveNext().timeout(_socketTimeout), isFalse);
    },
  );

  test(
    'attempts cancellation after a control-only overflow without a terminal event',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_overflow',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_overflow',
      });
      await fixture.send({
        'events': [
          for (var index = 0; index < 513; index++)
            {'event_type': 'test.control', 'index': index},
        ],
      });
      expect(await fixture.nextFrame(), {'event_type': 'interaction.cancel'});
      await expectLater(
        session.receive().skip(512),
        emitsError(
          isA<GenieConnectionException>().having(
            (e) => e.message,
            'message',
            contains('backlog'),
          ),
        ),
      );
    },
  );

  test(
    'changing receiver does not change the connection and cancel aborts generation',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_cancel',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      final request = await fixture.request.future;
      expect(request.headers.value('x-goog-api-key'), 'backend-fixture');
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_cancel',
      });

      final first = session.receive();
      final initial = first.first;
      await fixture.send({'event_type': 'interaction.connected'});
      expect(await initial, isA<GenieConnectedEvent>());
      final second = StreamIterator(session.receive());
      addTearDown(second.cancel);
      final created = second.moveNext();
      session.send(
        const GenieWorldSetup(
          referenceImage: GenieReferenceImage.uri(
            uri: 'gs://fixture/start.jpg',
          ),
        ),
      );
      expect(await fixture.nextFrame(), {
        'event_type': 'world_setup',
        'reference_image': {'uri': 'gs://fixture/start.jpg'},
      });
      await fixture.send({'event_type': 'interaction.created'});
      expect(await created, isTrue);
      expect(second.current, isA<GenieCreatedEvent>());
      await session.cancel();
      expect(await fixture.nextFrame(), {'event_type': 'interaction.cancel'});
      expect(await second.moveNext(), isFalse);
      await session.cancel();
    },
  );

  test(
    'detach sends disconnect and omits completion or cancellation',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_detach',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_detach',
      });
      final first = Completer<void>();
      final done = Completer<void>();
      final events = <GenieServerEvent>[];
      late final StreamSubscription<GenieServerEvent> receiving;
      receiving = session.receive().listen((event) {
        events.add(event);
        if (!first.isCompleted) {
          receiving.pause();
          first.complete();
        }
      }, onDone: done.complete);
      addTearDown(receiving.cancel);
      await fixture.send({
        'events': [
          {'event_type': 'interaction.connected'},
          {'event_type': 'test.unread'},
        ],
      });
      await first.future.timeout(_socketTimeout);
      await session.detach();
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.disconnect',
      });
      expect(await fixture.frames.moveNext().timeout(_socketTimeout), isFalse);
      receiving.resume();
      await done.future.timeout(_socketTimeout);
      expect(events, [isA<GenieConnectedEvent>()]);
      expect(session.complete, throwsStateError);
    },
  );

  test(
    'completion timeout can be retried without a duplicate control frame',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_timeout',
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_timeout',
      });
      final timed = expectLater(
        session.complete(timeout: const Duration(milliseconds: 25)),
        throwsA(
          isA<GenieConnectionException>().having(
            (e) => e.message,
            'message',
            contains('completion'),
          ),
        ),
      );
      expect(await fixture.nextFrame(), {'event_type': 'interaction.complete'});
      await timed;
      final again = session.complete();
      await fixture.send({'event_type': 'interaction.completed'});
      await again;
      expect(await fixture.frames.moveNext().timeout(_socketTimeout), isFalse);
    },
  );

  test(
    'close diagnostics omit upstream close reason containing the credential',
    () async {
      final fixture = await _LoopbackGenie.start();
      final session = await fixture.resource().connect(
        'int_close',
        authToken: _scopedToken,
        timeout: _socketTimeout,
      );
      addTearDown(session.detach);
      expect(await fixture.nextFrame(), {
        'event_type': 'interaction.connect',
        'id': 'int_close',
      });
      final waiting = expectLater(
        session.receive(),
        emitsError(
          isA<GenieConnectionException>()
              .having((e) => e.closeCode, 'close code', 1008)
              .having(
                (e) => e.toString(),
                'message',
                isNot(contains(_scopedToken)),
              ),
        ),
      );
      final socket = await fixture.socket.future;
      await socket.close(1008, 'credential $_scopedToken');
      await waiting;
    },
  );
}
