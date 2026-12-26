import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_realtime.dart';
import 'package:test/test.dart';
import 'package:web_socket/web_socket.dart' as ws;

void main() {
  test(
    'Realtime HTTP and socket writes share MCP and session checks',
    () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      final socket = _Socket();
      final connection = await client.realtime.connect(
        model: 'gpt-realtime-2',
        connector: (uri, {headers}) async => socket,
      );
      addTearDown(connection.close);
      expect(
        () => connection.updateSession(
          const RealtimeSessionCreateRequest(type: 'bogus'),
        ),
        throwsFormatException,
      );
      for (final tool in [
        RealtimeTool.fromJson(const {'type': 'mcp', 'server_label': 'x'}),
        const RealtimeTool(type: 'mcp', name: 'x'),
      ]) {
        expect(
          () => connection.updateSession(
            RealtimeSessionCreateRequest(tools: [tool]),
          ),
          throwsFormatException,
        );
        expect(
          () => connection.createResponse(tools: [tool]),
          throwsFormatException,
        );
      }
      expect(socket.sent, isEmpty);
      final tools = [
        RealtimeTool.mcp(
          serverLabel: 'x',
          serverUrl: 'https://example.invalid',
        ),
      ];
      const choice = RealtimeToolChoice.mcp('x');
      connection
        ..updateSession(
          RealtimeSessionCreateRequest(tools: tools, toolChoice: choice),
        )
        ..createResponse(tools: tools, toolChoice: choice);
      final config = {
        'tools': [
          {
            'type': 'mcp',
            'server_label': 'x',
            'server_url': 'https://example.invalid',
          },
        ],
        'tool_choice': {'type': 'mcp', 'server_label': 'x'},
      };
      expect(socket.sent.map(jsonDecode), [
        {
          'type': 'session.update',
          'session': {'type': 'realtime', ...config},
        },
        {'type': 'response.create', 'response': config},
      ]);
    },
  );

  test(
    'Retrieval, cancellation and notification dispatch share one connection',
    () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      final socket = _Socket();
      final connection = await client.realtime.connect(
        model: 'gpt-realtime-2.1-mini',
        connector: (uri, {headers}) async => socket,
      );
      addTearDown(connection.close);
      final received = expectLater(
        connection.events,
        emitsInOrder([
          isA<ConversationItemDoneEvent>().having(
            (e) => e.item['id'],
            'item',
            'i',
          ),
          emitsError(
            isA<RealtimeProtocolException>().having(
              (e) => e.toString(),
              'diagnostic',
              isNot(contains('PRIVATE')),
            ),
          ),
          isA<ConversationItemRetrievedEvent>().having(
            (e) => e.item['content'],
            'audio',
            isNotEmpty,
          ),
          isA<UnknownRealtimeEvent>(),
        ]),
      );
      final item = <String, dynamic>{
        'id': 'i',
        'type': 'message',
        'role': 'user',
        'content': <Object>[],
      };
      socket.emit({
        'type': 'conversation.item.done',
        'event_id': 'done',
        'item': item,
      });
      connection
        ..retrieveItem('i', eventId: 'get')
        ..cancelResponse(responseId: 'resp', eventId: 'cancel')
        ..cancelResponse();
      expect(
        () => connection.retrieveItem('i', eventId: 'x' * 513),
        throwsFormatException,
      );
      expect(socket.sent.map(jsonDecode).toList(), [
        {
          'type': 'conversation.item.retrieve',
          'item_id': 'i',
          'event_id': 'get',
        },
        {
          'type': 'response.cancel',
          'response_id': 'resp',
          'event_id': 'cancel',
        },
        {'type': 'response.cancel'},
      ]);
      socket
        ..emit({
          'type': 'response.mcp_call_arguments.delta',
          'delta': 'PRIVATE',
        })
        ..emit({
          'type': 'conversation.item.retrieved',
          'event_id': 'retrieved',
          'item': {
            ...item,
            'content': [
              {'type': 'input_audio', 'audio': 'AA=='},
            ],
          },
        })
        ..emit({'type': 'future.event'});
      await received;
    },
  );

  test(
    'transcription sends nested GA session update with explicit null VAD',
    () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      final socket = _Socket();
      final connection = await client.realtime.connect(
        intent: 'transcription',
        connector: (uri, {headers}) async {
          expect(uri.queryParameters, {'intent': 'transcription'});
          return socket;
        },
      );
      addTearDown(connection.close);
      connection.updateTranscriptionSession(
        const RealtimeTranscriptionSessionCreateRequest(
          audio: RealtimeTranscriptionSessionAudio(
            input: RealtimeAudioConfigInput(
              transcription: InputAudioTranscription(
                model: 'gpt-live-transcribe',
                languages: ['en'],
              ),
              clearTurnDetection: true,
            ),
          ),
        ),
        eventId: 'request',
      );
      expect(jsonDecode(socket.sent.single), {
        'type': 'session.update',
        'event_id': 'request',
        'session': {
          'type': 'transcription',
          'audio': {
            'input': {
              'transcription': {
                'model': 'gpt-live-transcribe',
                'languages': ['en'],
              },
              'turn_detection': null,
            },
          },
        },
      });
      expect(
        () => connection.updateTranscriptionSession(
          const RealtimeTranscriptionSessionCreateRequest(type: 'realtime'),
        ),
        throwsArgumentError,
      );
      for (final bad in <Map<String, dynamic>>[
        {
          'audio': {
            'input': {
              'transcription': {'model': 'gpt-realtime-whisper'},
              'turn_detection': {'type': 'server_vad'},
            },
          },
        },
        {
          'audio': {
            'input': {
              'transcription': {'model': 'gpt-live-transcribe', 'delay': 'low'},
            },
          },
        },
        {
          'audio': {
            'input': {
              'format': {'type': 'audio/pcm', 'rate': 8000},
            },
          },
        },
        for (final vad in [
          {'idle_timeout_ms': 4999},
          {'idle_timeout_ms': 30001},
          {'threshold': -0.1},
          {'threshold': 1.1},
        ])
          {
            'audio': {
              'input': {
                'turn_detection': {'type': 'server_vad', ...vad},
              },
            },
          },

        {
          'audio': {
            'input': {
              'transcription': {
                'model': 'gpt-live-transcribe',
                'language': 'en',
                'languages': ['en'],
              },
            },
          },
        },
        {
          'audio': {
            'input': {
              'transcription': {'languages': <String>[]},
            },
          },
        },
        {
          'audio': {
            'input': {
              'transcription': {'model': 'gpt-live-transcribe'},
              'turn_detection': {'type': 'server_vad'},
            },
          },
        },
        {
          'audio': {
            'input': {
              'transcription': {'model': 'gpt-live-transcribe'},
            },
          },
          'include': ['item.input_audio_transcription.logprobs'],
        },
        {
          'audio': {
            'input': {'transcription': null},
          },
        },
        {},
      ]) {
        final config = RealtimeTranscriptionSessionCreateRequest.fromJson(bad);
        expect(
          () => connection.updateTranscriptionSession(
            config,
            eventId: bad.isEmpty ? 'x' * 513 : null,
          ),
          throwsArgumentError,
        );
      }
      expect(socket.sent, hasLength(1));
      for (final valid in const <Map<String, dynamic>>[
        {
          'transcription': {'model': 'gpt-realtime-whisper', 'delay': 'low'},
          'turn_detection': null,
        },
        {
          'transcription': {'model': 'gpt-live-transcribe'},
        },
        {
          'format': {'type': 'audio/pcm', 'rate': 24000},
          'turn_detection': {
            'type': 'server_vad',
            'threshold': 1.0,
            'idle_timeout_ms': 5000,
          },
        },
      ]) {
        final config = RealtimeTranscriptionSessionCreateRequest.fromJson({
          'audio': {'input': valid},
        });
        connection.updateTranscriptionSession(config);
        expect((jsonDecode(socket.sent.last) as Map)['session'], {
          'type': 'transcription',
          'audio': {'input': valid},
        });
      }
    },
  );

  group('Realtime connection selectors', () {
    for (final target in [
      <String, String>{'call_id': 'call /?雪'},
      <String, String>{'intent': 'transcription'},
      <String, String>{'intent': 'realtime'},
      <String, String>{},
    ]) {
      test('encodes the optional target $target without a model', () async {
        final client = OpenAIClient(
          config: const OpenAIConfig(
            baseUrl: 'https://offline.invalid/v1?tenant=kept',
          ),
        );
        addTearDown(client.close);
        Uri? seen;
        final connection = await client.realtime.connect(
          callId: target['call_id'],
          intent: target['intent'],
          queryParameters: {'client': 'kept'},
          connector: (uri, {headers}) async {
            seen = uri;
            return _Socket();
          },
        );
        addTearDown(connection.close);
        expect(seen!.path, '/v1/realtime');
        expect(seen!.scheme, 'wss');
        expect(seen!.queryParameters, {
          'tenant': 'kept',
          'client': 'kept',
          ...target,
        });
      });
    }

    test(
      'typed keys override the same query key and retain other selectors',
      () async {
        final client = OpenAIClient();
        addTearDown(client.close);
        Uri? seen;
        final connection = await client.realtime.connect(
          model: 'typed-model',
          callId: 'typed-call',
          intent: 'realtime',
          queryParameters: {
            'model': 'query-model',
            'call_id': 'query-call',
            'intent': 'transcription',
            'extra': 'kept',
          },
          connector: (uri, {headers}) async {
            seen = uri;
            return _Socket();
          },
        );
        addTearDown(connection.close);
        // Canonical/Python parameters do not impose Node's stricter XOR. The
        // server validates these combinations, including existing query escapes.
        expect(seen!.queryParameters, {
          'model': 'typed-model',
          'call_id': 'typed-call',
          'intent': 'realtime',
          'extra': 'kept',
        });
      },
    );

    test('query model remains available without a typed model', () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      Uri? seen;
      final connection = await client.realtime.connect(
        queryParameters: {'model': 'query-model'},
        config: const RealtimeSessionCreateRequest(model: 'query-model'),
        connector: (uri, {headers}) async {
          seen = uri;
          return _Socket();
        },
      );
      addTearDown(connection.close);
      expect(seen!.queryParameters, {'model': 'query-model'});
    });

    test('invalid typed intent rejects before auth or dialing', () async {
      final auth = _Auth();
      final client = OpenAIClient(config: OpenAIConfig(authProvider: auth));
      addTearDown(client.close);
      await expectLater(
        client.realtime.connect(
          intent: 'private-invalid-intent',
          connector: (uri, {headers}) async => throw StateError('no dial'),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.toString(),
            'redacted value',
            isNot(contains('private')),
          ),
        ),
      );
      expect(auth.calls, 0);
    });

    for (final target in [
      <String, String>{'call_id': 'existing-call'},
      <String, String>{'intent': 'transcription'},
      <String, String>{},
    ]) {
      test('recovery requires a model session: $target', () async {
        final auth = _Auth();
        final client = OpenAIClient(config: OpenAIConfig(authProvider: auth));
        addTearDown(client.close);
        await expectLater(
          client.realtime.connect(
            callId: target['call_id'],
            intent: target['intent'],
            reconnect: const RealtimeReconnectOptions(
              onReconnecting: _continueRecovery,
            ),
            connector: (uri, {headers}) async => throw StateError('no dial'),
          ),
          throwsArgumentError,
        );
        expect(auth.calls, 0);
      });
    }

    for (final fromBase in [false, true]) {
      test('model query admits opt-in recovery (base=$fromBase)', () async {
        final client = OpenAIClient(
          config: OpenAIConfig(
            baseUrl:
                'https://offline.invalid/v1${fromBase ? '?model=query-model' : ''}',
          ),
        );
        addTearDown(client.close);
        final connection = await client.realtime.connect(
          queryParameters: fromBase ? null : {'model': 'query-model'},
          reconnect: const RealtimeReconnectOptions(
            onReconnecting: _continueRecovery,
          ),
          connector: (uri, {headers}) async => _Socket(),
        );
        addTearDown(connection.close);
        expect(connection.recovery, isNotNull);
      });
    }

    test(
      'retry query must retain a model session before refreshing auth',
      () async {
        final auth = _Auth();
        final client = OpenAIClient(config: OpenAIConfig(authProvider: auth));
        addTearDown(client.close);
        final socket = _Socket();
        var dials = 0;
        final connection = await client.realtime.connect(
          queryParameters: {'model': 'query-model'},
          reconnect: RealtimeReconnectOptions(
            onReconnecting: (_) =>
                const WebSocketReconnectDecision.continueWith(
                  queryParameters: {'model': ''},
                ),
            maxAttempts: 1,
            initialDelay: Duration.zero,
            maxDelay: Duration.zero,
          ),
          connector: (uri, {headers}) async {
            dials++;
            return socket;
          },
        );
        addTearDown(connection.close);
        socket.peerClose(1006);
        await connection.done.timeout(const Duration(seconds: 5));
        expect(auth.calls, 1);
        expect(dials, 1);
        expect(connection.isClosed, isTrue);
      },
    );
  });

  test(
    'public response.create encodes all typed inputs and preserves empty input',
    () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      final socket = _Socket();
      final connection = await client.realtime.connect(
        model: 'fixture-model',
        connector: (uri, {headers}) async => socket,
      );
      addTearDown(connection.close);
      final wire = <Map<String, dynamic>>[
        {'type': 'item_reference', 'id': 'existing_1'},
        {
          'type': 'message',
          'role': 'user',
          'content': [
            {'type': 'input_text', 'text': 'Explicit context'},
          ],
        },
        {
          'type': 'function_call',
          'call_id': 'call_1',
          'name': 'lookup',
          'arguments': '{}',
        },
        {
          'type': 'function_call_output',
          'call_id': 'call_1',
          'output': 'result',
        },
      ];
      connection
        ..createResponse(
          input: wire.map(RealtimeResponseInputItem.fromJson).toList(),
          conversation: 'none',
          eventId: 'request_1',
        )
        ..createResponse(input: [])
        ..createResponse();
      expect(jsonDecode(socket.sent[0]), {
        'type': 'response.create',
        'event_id': 'request_1',
        'response': {'input': wire, 'conversation': 'none'},
      });
      expect(jsonDecode(socket.sent[1]), {
        'type': 'response.create',
        'response': {'input': <dynamic>[]},
      });
      expect(jsonDecode(socket.sent[2]), {'type': 'response.create'});
    },
  );

  test(
    'public Translation flow delivers typed trailing events until peer closes',
    () async {
      final client = OpenAIClient();
      addTearDown(client.close);
      final socket = _Socket();
      Uri? seen;
      final connection = await client.realtime.connectTranslation(
        model: 'translation-model',
        config: const RealtimeTranslationSessionUpdateRequest(
          audio: RealtimeTranslationSessionAudio(
            output: RealtimeTranslationSessionAudioOutput(language: 'es'),
          ),
        ),
        connector: (uri, {headers}) async {
          seen = uri;
          return socket;
        },
      );
      addTearDown(connection.close);
      final events = <RealtimeTranslationServerEvent>[];
      final tap = connection.events.listen(events.add);
      addTearDown(tap.cancel);
      expect(seen!.path, '/v1/realtime/translations');
      expect(seen!.queryParameters, {'model': 'translation-model'});
      connection
        ..appendAudioBytes([0, 0], eventId: 'audio_1')
        ..closeSession(eventId: 'close_1');
      expect(socket.sent.map(jsonDecode).toList(), [
        {
          'type': 'session.update',
          'session': {
            'audio': {
              'output': {'language': 'es'},
            },
          },
        },
        {
          'type': 'session.input_audio_buffer.append',
          'event_id': 'audio_1',
          'audio': 'AAA=',
        },
        {'type': 'session.close', 'event_id': 'close_1'},
      ]);
      final session = {
        'id': 'sess_fixture',
        'type': 'translation',
        'expires_at': 1234,
        'model': 'translation-model',
        'audio': {
          'output': {'language': 'es'},
        },
      };
      socket
        ..emit({
          'type': 'session.created',
          'event_id': 'created',
          'session': session,
        })
        ..emit({
          'type': 'session.updated',
          'event_id': 'updated',
          'session': session,
        })
        ..emit({
          'type': 'session.input_transcript.delta',
          'event_id': 'input',
          'delta': 'hello',
          'elapsed_ms': 200,
        })
        ..emit({
          'type': 'session.output_transcript.delta',
          'event_id': 'output',
          'delta': 'hola',
          'elapsed_ms': null,
        })
        ..emit({
          'type': 'session.output_audio.delta',
          'event_id': 'audio',
          'delta': 'AAA=',
          'format': 'pcm16',
          'sample_rate': 24000,
          'channels': 1,
          'elapsed_ms': 200,
        })
        ..emit({'type': 'session.closed', 'event_id': 'closed'});
      await _until(() => events.length == 6);
      expect(events[0], isA<RealtimeTranslationSessionCreatedEvent>());
      expect(events[1], isA<RealtimeTranslationSessionUpdatedEvent>());
      expect(events[2], isA<RealtimeTranslationInputTranscriptDeltaEvent>());
      expect(events[3], isA<RealtimeTranslationOutputTranscriptDeltaEvent>());
      expect(events[4], isA<RealtimeTranslationOutputAudioDeltaEvent>());
      expect(events[5], isA<RealtimeTranslationSessionClosedEvent>());
      expect(connection.isClosed, isFalse);
      socket.peerClose();
      await connection.done;
      expect(connection.closeCode, 1000);
      expect(socket.closeCalls, 0);
    },
  );
}

WebSocketReconnectDecision _continueRecovery(WebSocketReconnectContext _) =>
    const WebSocketReconnectDecision.continueWith();

class _Auth implements AuthProvider {
  int calls = 0;
  @override
  Map<String, String> getHeaders() {
    calls++;
    return {'Authorization': 'Bearer fixture'};
  }
}

class _Socket implements ws.WebSocket {
  final _events = StreamController<ws.WebSocketEvent>();
  final sent = <String>[];
  int closeCalls = 0;
  void emit(Map<String, dynamic> json) =>
      _events.add(ws.TextDataReceived(jsonEncode(json)));
  void peerClose([int code = 1000]) {
    _events.add(ws.CloseReceived(code, 'complete'));
    unawaited(_events.close());
  }

  @override
  Stream<ws.WebSocketEvent> get events => _events.stream;
  @override
  String get protocol => '';
  @override
  void sendText(String text) => sent.add(text);
  @override
  void sendBytes(Uint8List bytes) => throw UnsupportedError('text fixture');
  @override
  Future<void> close([int? code, String? reason]) async {
    closeCalls++;
    if (!_events.isClosed) {
      _events.add(ws.CloseReceived(code ?? 1000, reason ?? ''));
      unawaited(_events.close());
    }
  }
}

Future<void> _until(bool Function() condition) async {
  for (var i = 0; i < 2000; i++) {
    if (condition()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('Offline Realtime event did not arrive.');
}
