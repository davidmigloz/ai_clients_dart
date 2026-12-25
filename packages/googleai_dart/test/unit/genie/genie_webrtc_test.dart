import 'dart:async';
import 'dart:convert';

import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const _token = 'auth_tokens/rtc+fixture';
const _deadline = Duration(seconds: 3);

class _Peer implements GenieWebRtcPeer, GenieWebRtcDataChannel {
  final calls = <String>[];
  final sent = <Map<String, dynamic>>[];
  final channel = StreamController<Object>();
  final channelOpened = Completer<void>();
  String offer = 'v=0\r\ns=offline-offer\r\n';
  bool openAfterAnswer = true;
  final closed = Completer<void>();

  @override
  int? maxMessageSize = 1024;

  @override
  void addReceiveOnlyTransceiver(GenieWebRtcMediaKind kind) {
    calls.add('recvonly:${kind.name}');
  }

  @override
  GenieWebRtcDataChannel createDataChannel(String label) {
    calls.add('channel:$label');
    return this;
  }

  @override
  Future<String> createOffer() async {
    calls.add('offer');
    return offer;
  }

  @override
  Future<void> setAnswer(String sdp) async {
    calls.add('answer:$sdp');
    if (openAfterAnswer) channelOpened.complete();
  }

  @override
  Future<void> get opened => channelOpened.future;

  @override
  Stream<Object> get messages => channel.stream;

  @override
  void sendText(String message) {
    final frame = jsonDecode(message) as Map<String, dynamic>;
    sent.add(frame);
    if (frame['event_type'] == 'interaction.complete') {
      emit({
        'event_type': 'interaction.completed',
        'status': {'code': 0},
      }, binary: true);
    }
  }

  void emit(Map<String, dynamic> event, {bool binary = false}) {
    final text = jsonEncode(event);
    channel.add(binary ? utf8.encode(text) : text);
  }

  @override
  Future<void> flush() async => calls.add('flush');

  @override
  Future<void> close() async {
    calls.add('close');
    unawaited(channel.close());
    closed.complete();
  }
}

class _PendingSignaling extends http.BaseClient {
  final requestStarted = Completer<void>();
  final requestAborted = Completer<void>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final abortable = request as http.Abortable;
    expect(request.followRedirects, isFalse);
    requestStarted.complete();
    await abortable.abortTrigger;
    requestAborted.complete();
    throw http.RequestAbortedException(request.url);
  }
}

class _StalledAnswer extends http.BaseClient {
  _StalledAnswer({required this.lateHeaders});

  final bool lateHeaders;
  final requestStarted = Completer<void>();
  final headersReady = Completer<void>();
  final bodyListening = Completer<void>();
  final bodyCanceled = Completer<void>();
  late final body = StreamController<List<int>>(
    onListen: bodyListening.complete,
    onCancel: bodyCanceled.complete,
  );

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestStarted.complete();
    if (lateHeaders) await headersReady.future;
    return http.StreamedResponse(body.stream, 200);
  }
}

http.Response _answer(String sdp) =>
    http.Response(jsonEncode({'answer_sdp': sdp}), 200);

GenieResource _genie(http.Client transport, {GoogleAIConfig? config}) {
  final client = GoogleAIClient(
    config: config ?? const GoogleAIConfig(),
    httpClient: transport,
  );
  addTearDown(transport.close);
  addTearDown(client.close);
  return client.interactions.genie;
}

class _DelayedPeer extends _Peer {
  final started = Completer<void>();
  final permit = Completer<void>();
  @override
  Future<String> createOffer() async {
    started.complete();
    await permit.future;
    return super.createOffer();
  }
}

class _DelayedKey implements AuthProvider {
  final key = Completer<AuthCredentials>();
  @override
  Future<AuthCredentials> getCredentials() => key.future;
}

void main() {
  test('scoped auth is distinct from general Live tokens', () async {
    final live = LiveInteractionsResource(
      _genie(
        MockClient((_) async => fail('unexpected HTTP')),
        config: const GoogleAIConfig(
          authProvider: EphemeralTokenProvider('authTokens/bidi'),
        ),
      ),
    );
    final peer = _Peer();
    await expectLater(
      live.connectWebRtc(
        'i',
        options: const LiveInteractionOptions(),
        peer: peer,
      ),
      throwsA(isA<GenieConnectionException>()),
    );
    expect(peer.calls, ['close']);
    await expectLater(
      live.start(const LiveInteractionOptions()),
      throwsA(isA<GenieConnectionException>()),
    );
  });
  test('local audio and video need no receive-only fallback', () async {
    final peer = _Peer();
    final live = LiveInteractionsResource(
      _genie(MockClient((_) async => _answer('ok'))),
    );
    final session = await live.connectWebRtc(
      'i',
      peer: peer,
      hasLocalAudio: true,
      hasLocalVideo: true,
      authToken: _token,
      options: const LiveInteractionOptions(),
    );
    expect(peer.calls, ['channel:events', 'offer', 'answer:ok']);
    final cancel = session.cancel();
    peer.emit({'event_type': 'interaction.canceled'});
    await cancel;
    final event = await session.receive().single;
    expect(event.eventType, 'interaction.canceled');
    expect(event.type, LiveInteractionEventType.interactionCancelled);
  });
  for (final lateHeaders in [true, false]) {
    test(
      'Live REST abort cancels the body, late headers $lateHeaders',
      () async {
        final stalled = _StalledAnswer(lateHeaders: lateHeaders);
        final live = LiveInteractionsResource(
          _genie(
            stalled,
            config: const GoogleAIConfig(
              authProvider: ApiKeyProvider('backend'),
            ),
          ),
        );
        final abort = Completer<void>();
        final creation = live.create(
          const LiveInteractionOptions(),
          abortTrigger: abort.future,
        );
        await stalled.requestStarted.future;
        if (!lateHeaders) await stalled.bodyListening.future;
        abort.complete();
        await expectLater(creation, throwsA(isA<AbortedException>()));
        stalled.headersReady.complete();
        await stalled.bodyCanceled.future.timeout(_deadline);
      },
      testOn: 'vm',
    );
  }

  test(
    'parent closing during credentials or SDP stops pending upgrades',
    () async {
      for (final delayed in [true, false]) {
        final provider = _DelayedKey();
        final peer = _DelayedPeer();
        var requests = 0;
        final transport = MockClient((_) async {
          requests++;
          return _answer('ok');
        });
        final client = GoogleAIClient(
          config: GoogleAIConfig(authProvider: provider),
          httpClient: transport,
        );
        addTearDown(transport.close);
        final opening = client.interactions.live.connectWebRtc(
          'i',
          peer: peer,
          options: const LiveInteractionOptions(),
        );
        if (!delayed) {
          provider.key.complete(const ApiKeyCredentials(_token));
          await peer.started.future.timeout(_deadline);
        }
        client.close();
        if (delayed) provider.key.complete(const ApiKeyCredentials(_token));
        peer.permit.complete();
        await expectLater(opening, throwsA(isA<GenieConnectionException>()));
        await peer.closed.future;
        expect(requests, 0);
        expect(peer.started.isCompleted, !delayed);
      }
    },
  );
  test('RTC closes cleanly only after reconnection warning', () async {
    for (final reconnect in [true, false]) {
      final peer = _Peer();
      final session =
          await LiveInteractionsResource(
            _genie(MockClient((_) async => _answer('ok'))),
          ).connectWebRtc(
            'i',
            options: const LiveInteractionOptions(),
            authToken: _token,
            peer: peer,
          );
      if (reconnect) {
        peer.emit({'event_type': 'interaction.requires_reconnection'});
      }
      unawaited(peer.channel.close());
      if (reconnect) {
        expect(
          (await session.receive().single).type,
          LiveInteractionEventType.interactionRequiresReconnection,
        );
      } else {
        await expectLater(
          session.receive().toList(),
          throwsA(isA<GenieConnectionException>()),
        );
      }
      await peer.closed.future;
    }
  });
  test('pending event limit counts UTF-8 bytes', () async {
    final peer = _Peer();
    final session =
        await LiveInteractionsResource(
          _genie(MockClient((_) async => _answer('ok'))),
        ).connectWebRtc(
          'i',
          options: const LiveInteractionOptions(),
          authToken: _token,
          peer: peer,
        );
    final frame = jsonEncode({'event_type': 'future', 'text': '水' * 65536});
    for (var i = 0; i < 90; i++) {
      peer.channel.add(frame);
    }
    await peer.closed.future.timeout(const Duration(seconds: 20));
    await expectLater(
      session.receive().toList(),
      throwsA(
        isA<GenieConnectionException>().having(
          (e) => e.message,
          'limit',
          contains('backlog'),
        ),
      ),
    );
  }, testOn: 'vm');

  test(
    'Live Interactions exchanges a scoped offer and listens before startup',
    () async {
      final peer = _Peer();
      final live = LiveInteractionsResource(
        _genie(
          MockClient((request) async {
            expect(request.url.path, '/v1beta/interactions/i:webrtc');
            expect(request.url.queryParameters, {'auth_token': _token});
            expect(request.headers, isNot(contains('x-goog-api-key')));
            expect(request.headers, isNot(contains('authorization')));
            expect(jsonDecode(request.body), {'offer_sdp': peer.offer});
            expect(request.followRedirects, isFalse);
            peer.emit({'event_type': 'interaction.connected'});
            return _answer('ok');
          }),
          config: const GoogleAIConfig(
            authProvider: ApiKeyProvider('backend'),
            defaultHeaders: {'Authorization': 'stale'},
            defaultQueryParams: {'key': 'old'},
          ),
        ),
      );
      final session = await live.connectWebRtc(
        'i',
        authToken: _token,
        options: const LiveInteractionOptions(),
        peer: peer,
        hasLocalAudio: true,
      );
      addTearDown(session.detach);
      expect(peer.calls, [
        'recvonly:video',
        'channel:events',
        'offer',
        'answer:ok',
      ]);
      expect(peer.sent, isEmpty);
      expect(
        () => session.update(systemInstruction: 'change'),
        throwsUnsupportedError,
      );
      expect(() => session.appendAudio([0, 1]), throwsUnsupportedError);
      expect(
        () => session.appendVideo(List.filled(2000, 0)),
        throwsArgumentError,
      );
      expect(
        () => session.input(const [ImageContent(uri: 'files/i')]),
        throwsArgumentError,
      );
      session.input(const [TextContent(text: 'hi')]);
      await session.complete();
      expect((await session.receive().toList()).map((e) => e.eventType), [
        'interaction.connected',
        'interaction.completed',
      ]);
      await peer.closed.future;
      expect(peer.sent.map((e) => e['event_type']), [
        'input',
        'interaction.complete',
      ]);
    },
  );
  test('Live rejects invalid setup before signaling', () async {
    final live = LiveInteractionsResource(
      _genie(MockClient((_) async => fail('unexpected HTTP'))),
    );
    await expectLater(
      live.connectWebRtc(
        'i',
        options: const LiveInteractionOptions(
          audioConfig: LiveInteractionAudioConfig(manual: true),
        ),
      ),
      throwsArgumentError,
    );
    for (final seconds in [4, 61]) {
      expect(
        () => LiveInteractionAudioConfig(standbySeconds: seconds).toJson(),
        throwsRangeError,
      );
    }
    for (final config in const [
      LiveInteractionAudioConfig(interruptOnSpeech: false),
      LiveInteractionAudioConfig(prefixPaddingMs: 50),
      LiveInteractionAudioConfig(silenceDurationMs: 500),
      LiveInteractionAudioConfig(startSensitivity: LiveSpeechSensitivity.high),
      LiveInteractionAudioConfig(endSensitivity: LiveSpeechSensitivity.low),
    ]) {
      expect(
        LiveInteractionOptions(
          model: LiveInteractionModel.duplex,
          audioConfig: config,
        ).toJson,
        throwsArgumentError,
      );
    }
    for (final options in const [
      LiveInteractionOptions(
        model: LiveInteractionModel.duplex,
        audioConfig: LiveInteractionAudioConfig(manual: true),
      ),
      LiveInteractionOptions(
        model: LiveInteractionModel.duplex,
        generationConfig: InteractionGenerationConfig(
          thinkingLevel: InteractionThinkingLevel.minimal,
        ),
      ),
      LiveInteractionOptions(
        audioConfig: LiveInteractionAudioConfig(
          manual: true,
          startSensitivity: LiveSpeechSensitivity.high,
        ),
      ),
    ]) {
      expect(options.toJson, throwsArgumentError);
    }
    final stable = LiveInteractionsResource(
      _genie(
        MockClient((_) async => fail('unexpected HTTP')),
        config: const GoogleAIConfig(interactionsApiVersion: ApiVersion.v1),
      ),
    );
    await expectLater(
      stable.connect('i', options: const LiveInteractionOptions()),
      throwsUnsupportedError,
    );
  });

  test(
    'negotiates v1beta SDP with scoped auth and uses the ordered controls',
    () async {
      final peer = _Peer();
      const answer = 'v=0\r\ns=offline-answer\r\n';
      final genie = _genie(
        MockClient((request) async {
          expect(peer.calls, [
            'recvonly:audio',
            'recvonly:video',
            'channel:events',
            'offer',
          ]);
          expect(request.method, 'POST');
          expect(request.url.pathSegments, [
            'proxy',
            'v1beta',
            'interactions',
            'int/test:webrtc',
          ]);
          expect(request.url.queryParametersAll, {
            'proxy': ['a', 'b'],
            'trace': ['on'],
          });
          expect(request.url.fragment, isEmpty);
          expect(request.headers['content-type'], 'application/json');
          expect(request.headers['accept'], 'application/json');
          expect(request.headers['x-goog-api-key'], _token);
          expect(request.headers['api-revision'], isNull);
          expect(request.headers['authorization'], isNull);
          expect(request.headers['x-proxy'], 'keep');
          expect(jsonDecode(request.body), {'offer_sdp': peer.offer});
          peer.emit({'event_type': 'interaction.connected'});
          return _answer(answer);
        }),
        config: const GoogleAIConfig(
          baseUrl:
              'https://proxy.invalid/proxy/?key=old&proxy=a&proxy=b#remove',
          apiVersion: ApiVersion.v1,
          interactionsApiVersion: ApiVersion.v1,
          authProvider: ApiKeyProvider('raw-inherited-key'),
          defaultHeaders: {
            'API-Revision': 'stale',
            'X-Goog-Api-Key': 'stale',
            'Authorization': 'stale',
            'x-proxy': 'keep',
          },
          defaultQueryParams: {'auth_token': 'stale', 'trace': 'on'},
        ),
      );
      final session = await genie.connectWebRtc(
        'int/test',
        authToken: _token,
        peer: peer,
        timeout: _deadline,
      );
      addTearDown(session.detach);
      expect(peer.calls.last, 'answer:$answer');
      expect(
        peer.sent,
        isEmpty,
      ); // Signaling already associated the interaction ID.
      expect(await session.receive().first, isA<GenieConnectedEvent>());
      expect(
        () => session.send(GenieWorldSetup(prompt: '♫' * 400)),
        throwsArgumentError,
      );
      session.sendBatch([
        const GenieWorldSetup(prompt: 'A port town'),
        const GenieUserAction(
          action: GenieAction.keyClick,
          key: GenieKey.arrowUp,
        ),
      ]);
      expect(peer.sent.single, {
        'events': [
          {
            'event_type': 'world_setup',
            'world_prompt': {'text': 'A port town'},
          },
          {
            'event_type': 'user_action',
            'action': 'key_click',
            'input': 'arrow_up',
          },
        ],
      });
      final received = session.receive().toList();
      await session.complete();
      expect(peer.sent.last, {'event_type': 'interaction.complete'});
      expect(await received, [isA<GenieTerminalEvent>()]);
      await peer.closed.future;
      expect(peer.calls.sublist(peer.calls.length - 2), ['flush', 'close']);
    },
  );

  test(
    'bounds the default SCTP message size when no limit was negotiated',
    () async {
      final peer = _Peer()..maxMessageSize = null;
      final session = await _genie(MockClient((_) async => _answer('fixture')))
          .connectWebRtc(
            'int_default',
            authToken: _token,
            peer: peer,
            timeout: _deadline,
          );
      expect(
        () => session.send(GenieWorldSetup(prompt: '森' * 22000)),
        throwsArgumentError,
      );
      expect(peer.sent, isEmpty);
      session.send(const GenieWorldSetup(prompt: 'A woodland'));
      await session.cancel();
      expect(peer.sent.last, {'event_type': 'interaction.cancel'});
      expect(peer.calls.sublist(peer.calls.length - 2), ['flush', 'close']);
    },
  );

  test(
    'closes failed peers and keeps credentials and SDP out of HTTP errors',
    () async {
      final peer = _Peer();
      final genie = _genie(
        MockClient(
          (_) async => http.Response('echo $_token ${peer.offer}', 403),
        ),
      );
      await expectLater(
        genie.connectWebRtc(
          'int_failed',
          authToken: _token,
          peer: peer,
          timeout: _deadline,
        ),
        throwsA(
          isA<GenieConnectionException>()
              .having((error) => error.httpStatus, 'status', 403)
              .having(
                (error) => error.toString(),
                'diagnostic',
                allOf(isNot(contains(_token)), isNot(contains(peer.offer))),
              )
              .having((error) => error.cause, 'cause', isNull),
        ),
      );
      await peer.closed.future;
      expect(peer.calls, [
        'recvonly:audio',
        'recvonly:video',
        'channel:events',
        'offer',
        'close',
      ]);
    },
  );

  test(
    'rejects malformed signaling answers before opening a channel',
    () async {
      final peer = _Peer();
      await expectLater(
        _genie(MockClient((_) async => _answer('  '))).connectWebRtc(
          'int_malformed',
          authToken: _token,
          peer: peer,
          timeout: _deadline,
        ),
        throwsA(
          isA<GenieConnectionException>().having(
            (error) => error.message,
            'message',
            contains('SDP answer'),
          ),
        ),
      );
      await peer.closed.future;
      expect(peer.calls, isNot(contains(startsWith('answer:'))));
    },
  );

  test('a signaling timeout interrupts HTTP and releases the peer', () async {
    final transport = _PendingSignaling();
    final peer = _Peer();
    final failure = expectLater(
      _genie(transport).connectWebRtc(
        'int_signal_timeout',
        authToken: _token,
        peer: peer,
        timeout: const Duration(milliseconds: 100),
      ),
      throwsA(
        isA<GenieConnectionException>().having(
          (error) => error.message,
          'message',
          contains('Timed out'),
        ),
      ),
    );
    await transport.requestStarted.future.timeout(_deadline);
    await failure;
    await transport.requestAborted.future.timeout(_deadline);
    await peer.closed.future.timeout(_deadline);
    expect(peer.calls, isNot(contains(startsWith('answer:'))));
  });

  for (final lateHeaders in [false, true]) {
    test(
      'cancels a stalled signaling body with ${lateHeaders ? 'late' : 'early'} headers',
      () async {
        final transport = _StalledAnswer(lateHeaders: lateHeaders);
        addTearDown(() {
          transport.body.close().ignore();
        });
        final peer = _Peer();
        final failed = expectLater(
          _genie(transport).connectWebRtc(
            'int_stalled_answer',
            authToken: _token,
            peer: peer,
            timeout: const Duration(milliseconds: 100),
          ),
          throwsA(
            isA<GenieConnectionException>().having(
              (error) => error.message,
              'message',
              contains('Timed out'),
            ),
          ),
        );
        await transport.requestStarted.future.timeout(_deadline);
        if (!lateHeaders) {
          await transport.bodyListening.future.timeout(_deadline);
        }
        await failed;
        if (lateHeaders) transport.headersReady.complete();
        await transport.bodyCanceled.future.timeout(_deadline);
        await peer.closed.future.timeout(_deadline);
        expect(transport.body.hasListener, isFalse);
        expect(peer.calls, isNot(contains(startsWith('answer:'))));
      },
    );
  }

  test(
    'times out and releases a peer whose control channel never opens',
    () async {
      final peer = _Peer()..openAfterAnswer = false;
      await expectLater(
        _genie(MockClient((_) async => _answer('fixture'))).connectWebRtc(
          'int_timeout',
          authToken: _token,
          peer: peer,
          timeout: const Duration(milliseconds: 100),
        ),
        throwsA(
          isA<GenieConnectionException>().having(
            (error) => error.message,
            'message',
            contains('Timed out'),
          ),
        ),
      );
      await peer.closed.future;
      expect(peer.calls, contains('answer:fixture'));
    },
  );
}
