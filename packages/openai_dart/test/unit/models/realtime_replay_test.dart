import 'package:openai_dart/openai_dart.dart' as oa;
import 'package:openai_dart/openai_dart_realtime.dart' as rt;
import 'package:test/test.dart';

void main() {
  test(
    'Realtime error metadata stays private and snapshots cannot override new tools',
    () {
      final data = {
        'type': 'error',
        'event_id': 'e',
        'error': {
          'message': 'private-text',
          'type': 'bad',
          'code': null,
          'future': 42,
        },
        'future': 42,
      };
      final err = rt.RealtimeTranslationServerEvent.fromJson(data);
      expect(err.toJson(), data);
      expect(err.toString(), isNot(contains('private-text')));
      final session = rt.RealtimeSession.fromJson(const {
        'id': 's',
        'tools': [
          {
            'type': 'mcp',
            'server_label': 'org',
            'server_url': 'https://example.invalid',
            'authorization': 'TOKENQ123',
          },
        ],
      });
      final edited = session.copyWith(tools: <rt.RealtimeTool>[]);
      expect(
        rt.SessionUpdatedEvent(
          eventId: 'e',
          session: edited,
        ).toJson()['session'],
        {'id': 's', 'tools': <Object>[]},
      );
      final a = rt.RealtimeTranslationSession.fromJson(const {
        'type': 'translation',
        'id': 's',
        'model': 'm',
        'audio': {
          'output': {'language': 'en'},
        },
        'expires_at': 1,
      });
      expect(
        a
            .copyWith(
              audio: const rt.RealtimeTranslationSessionAudio(
                output: rt.RealtimeTranslationSessionAudioOutput(
                  language: 'de',
                ),
              ),
            )
            .toJson()['audio'],
        {
          'output': {'language': 'de'},
        },
      );
    },
  );
  test(
    'Realtime known event tags and malformed known list members fail eagerly',
    () {
      expect(
        () => rt.SessionUpdatedEvent.fromJson(const {
          'event_id': 'e',
          'type': 'session.created',
          'session': {'id': 's'},
        }),
        throwsFormatException,
      );
      expect(
        () => rt.RealtimeSession.fromJson(const {
          'include': [1],
        }),
        throwsFormatException,
      );
      expect(
        () => oa.LogProb.fromJson(const {
          'token': 'a',
          'logprob': 0,
          'top_logprobs': [1],
        }),
        throwsFormatException,
      );
      expect(
        () => rt.RealtimeEvent.fromJson({
          'type': 'response.function_call_arguments.done',
          'event_id': 'e',
          'item_id': 'it',
          'response_id': 'r',
          'output_index': 1,
          'call_id': 'f',
          'name': null,
          'arguments': '{}',
        }),
        throwsFormatException,
      );
      final a = {
        'type': 'response.output_text.annotation.added',
        'item_id': 'it',
        'stream_id': 's',
        'annotation': null,
        'annotation_index': 0,
        'output_index': 0,
        'content_index': 0,
        'sequence_number': null,
      };
      expect(() => oa.ResponseStreamEvent.fromJson(a), throwsFormatException);
      expect(() => oa.ResponsesServerEvent.fromJson(a), throwsFormatException);
    },
  );
  test(
    'sparse Realtime fields survive replay but stay out of request projections',
    () {
      final row = {
        'type': 'function',
        'name': 'f',
        'description': 42,
        'future': 1,
      };
      final tool = rt.RealtimeTool.fromJson(row);
      expect(tool.copyWith().toJson(), row);
      expect(tool.toRequestJson(), {'type': 'function', 'name': 'f'});
      expect(
        tool.copyWith(description: null).toJson(),
        isNot(contains('description')),
      );
      final delta = {
        'type': 'session.output_audio.delta',
        'event_id': 'e',
        'delta': 'YQ==',
        'elapsed_ms': 'future',
      };
      expect(rt.RealtimeTranslationServerEvent.fromJson(delta).toJson(), delta);
      final item = {
        'event_id': 'e',
        'type': 'response.done',
        'response': {'id': 'r'},
        'vendor': 1,
      };
      expect(rt.RealtimeEvent.fromJson(item).toJson(), item);
    },
  );

  test('known and unknown events validate their envelopes', () {
    for (final read in [
      rt.RealtimeEvent.fromJson,
      rt.RealtimeTranslationServerEvent.fromJson,
      rt.RealtimeTranslationClientEvent.fromJson,
    ]) {
      for (final row in <Map<String, dynamic>>[
        {},
        {'type': null},
        {'type': ' '},
        {'type': 3},
        {'type': 'future', 'event_id': 10},
      ]) {
        expect(() => read(row), throwsFormatException);
      }
    }
    expect(
      () => rt.RealtimeTranslationServerEvent.fromJson({
        'type': 'session.closed',
      }),
      throwsFormatException,
    );
    expect(
      () => rt.RealtimeTranslationClientEvent.fromJson({
        'type': 'session.close',
        'event_id': 'x' * 513,
      }),
      throwsFormatException,
    );
    expect(
      () => rt.ResponseTextDeltaEvent.fromJson(const {
        'type': 'session.updated',
        'event_id': 'e',
        'item_id': 'it',
        'response_id': 'r',
        'output_index': 1,
        'content_index': 0,
        'delta': 'test',
      }),
      throwsFormatException,
    );
    expect(
      () => const rt.RealtimeTranslationSession(
        id: 's',
        type: 'realtime',
        model: 'm',
        expiresAt: 1,
        audio: rt.RealtimeTranslationSessionAudio(),
      ).toJson(),
      throwsFormatException,
    );
  });
  test('future SSE sequence metadata and present token byte members', () {
    final input = {'type': 'future.event', 'sequence_number': null};
    expect(oa.ResponseStreamEvent.fromJson(input).toJson(), input);
    for (final read in [oa.LogProb.fromJson, oa.TopLogProb.fromJson]) {
      expect(
        () => read({
          'token': 'a',
          'logprob': 0,
          'bytes': [1, 'x'],
        }),
        throwsFormatException,
      );
    }
  });
  test('typed edits win over snapshots and nested responses are immutable', () {
    final data = ['value'];
    final event =
        rt.RealtimeEvent.fromJson({
              'event_id': 'e',
              'type': 'response.created',
              'response': {'id': 'r', 'output': data},
            })
            as rt.ResponseCreatedEvent;
    data.clear();
    expect(event.response['output'], ['value']);
    expect(
      () => (event.response['output'] as List).clear(),
      throwsUnsupportedError,
    );
    final ev =
        rt.RealtimeEvent.fromJson({
              'event_id': 'e',
              'type': 'session.updated',
              'session': {
                'id': 's',
                'modalities': ['audio'],
                'instructions': 'old',
              },
            })
            as rt.SessionUpdatedEvent;
    final edited = ev.session.copyWith(instructions: 'new');
    expect(
      rt.SessionUpdatedEvent(
        rawJson: ev.rawJson,
        eventId: ev.eventId,
        session: edited,
      ).toJson()['session'],
      {
        'id': 's',
        'modalities': ['audio'],
        'instructions': 'new',
      },
    );
    final source = rt.RateLimit.fromJson(const {
      'name': 'requests',
      'remaining': 1,
      'test': true,
    });
    expect(rt.RateLimit(rawJson: source.rawJson, name: source.name).toJson(), {
      'name': 'requests',
      'test': true,
    });
  });

  test('GA and historical spellings survive replay', () {
    for (final kind in ['text', 'audio', 'audio_transcript']) {
      for (final prefix in ['response.', 'response.output_']) {
        for (final stage in ['delta', 'done']) {
          final input = {
            'type': '$prefix$kind.$stage',
            'event_id': 'e',
            'item_id': 'i',
            'response_id': 'r',
            'output_index': 0,
            'content_index': 1,
            'provider': true,
            if (stage == 'delta') 'delta': 'private',
            if (stage == 'done' && kind == 'text') 'text': 'private',
            if (stage == 'done' && kind == 'audio_transcript')
              'transcript': 'private',
          };
          final event = rt.RealtimeEvent.fromJson(input);
          expect(event, isNot(isA<rt.UnknownRealtimeEvent>()));
          expect(event.toJson(), input);
          expect(event.toString(), isNot(contains('private')));
        }
      }
    }
  });
  test('typed names, token scores, sparse errors and rate limits', () {
    const call = {
      'type': 'response.function_call_arguments.done',
      'event_id': 'ev',
      'item_id': 'it',
      'output_index': 0,
      'response_id': 'r',
      'call_id': 'f',
      'name': 'get_weather',
      'arguments': '{}',
    };
    final done =
        rt.RealtimeEvent.fromJson(call)
            as rt.ResponseFunctionCallArgumentsDoneEvent;
    expect(done.name, 'get_weather');
    expect(done.toJson(), call);
    const base = {'event_id': 'e', 'item_id': 'i', 'content_index': 0};
    const completed = {
      ...base,
      'type': 'conversation.item.input_audio_transcription.completed',
      'transcript': 'a',
      'usage': {'type': 'duration', 'seconds': 1},
      'logprobs': [
        {
          'bytes': [97],
          'token': 'a',
          'logprob': -0.1,
        },
      ],
    };
    final parsed =
        rt.RealtimeEvent.fromJson(completed)
            as rt.InputAudioTranscriptionCompletedEvent;
    expect(parsed.logprobs!.single.bytes, [97]);
    expect(parsed.toJson(), completed);
    const failed = {
      ...base,
      'type': 'conversation.item.input_audio_transcription.failed',
      'error': {'code': 'invalid_audio'},
    };
    expect(rt.RealtimeEvent.fromJson(failed).toJson(), failed);
    expect(
      () => rt.RealtimeEvent.fromJson(const {
        'type': 'error',
        'event_id': 'e',
        'error': {'code': 'bad'},
      }),
      throwsFormatException,
    );
    const sparse = {
      'type': 'rate_limits.updated',
      'event_id': 'e',
      'rate_limits': [
        {'name': 'tokens', 'remaining': 1},
      ],
    };
    expect(rt.RealtimeEvent.fromJson(sparse).toJson(), sparse);
  });
  test(
    'session extensions remain immutable and partial tools cannot be sent',
    () {
      final modes = ['audio'];
      final input = {
        'type': 'session.updated',
        'event_id': 'e',
        'session': {
          'type': 'realtime',
          'id': 's',
          'modalities': modes,
          'tools': [
            {'type': 'function', 'description': 'help'},
            {'name': 'f', 'type': 'function'},
          ],
        },
      };
      final event = rt.RealtimeEvent.fromJson(input) as rt.SessionUpdatedEvent;
      expect(event.toJson(), input);
      expect(event.session.tools!.last.name, 'f');
      expect(event.session.tools!.first.name, isNull);
      expect(event.session.tools!.first.toRequestJson, throwsFormatException);
      expect(event.session.toJson(), isNot(contains('modalities')));
      modes.clear();
      expect(event.session.rawJson['modalities'], ['audio']);
      expect(
        () => (event.session.rawJson['modalities'] as List).clear(),
        throwsUnsupportedError,
      );
    },
  );
  test('translation session tags, event IDs, explicit nulls and redaction', () {
    expect(
      () =>
          rt.RealtimeTranslationSessionCloseEvent(eventId: 'a' * 513).toJson(),
      throwsFormatException,
    );
    expect(
      rt.RealtimeTranslationSessionCloseEvent(
        eventId: '🚀' * 512,
      ).toJson()['event_id'],
      '🚀' * 512,
    );
    expect(
      () => rt.RealtimeTranslationServerEvent.fromJson(const {
        'type': 'session.updated',
        'event_id': 'e',
        'session': {
          'type': 'realtime',
          'model': 'm',
          'id': 's',
          'expires_at': 1,
          'audio': <String, dynamic>{},
        },
      }),
      throwsFormatException,
    );
    const payload = {
      'type': 'session.input_transcript.delta',
      'event_id': 'e',
      'delta': 'private-transcript',
      'elapsed_ms': null,
    };
    final event = rt.RealtimeTranslationServerEvent.fromJson(payload);
    expect(event.toJson(), payload);
    expect(event.toString(), isNot(contains('private-transcript')));
  });
  test('sparse streamed alternatives remain distinct from final logprobs', () {
    final json = <String, dynamic>{
      'type': 'response.output_text.delta',
      'sequence_number': 1,
      'stream_id': 's',
      'item_id': 'it',
      'content_index': 0,
      'output_index': 0,
      'delta': 'hi',
      'logprobs': [
        {
          'token': 'hi',
          'logprob': -1,
          'top_logprobs': [
            {'token': 'h'},
          ],
        },
      ],
    };
    expect(oa.ResponsesServerEvent.fromJson(json).toJson(), json);
    expect(
      () => oa.TopLogProb.fromJson(const {'token': 'h'}),
      throwsFormatException,
    );
    expect(
      () =>
          oa.ResponsesServerEvent.fromJson({...json, 'sequence_number': null}),
      throwsFormatException,
    );
  });
}
