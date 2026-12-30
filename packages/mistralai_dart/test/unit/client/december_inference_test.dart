import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

MistralClient _client(Future<http.Response> Function(http.Request) handler) {
  final transport = MockClient(handler);
  final client = MistralClient(
    config: const MistralConfig(authProvider: ApiKeyProvider('offline')),
    httpClient: transport,
  );
  addTearDown(client.close);
  addTearDown(transport.close);
  return client;
}

void main() {
  test(
    'both detectors reject redirects and redact malformed replies',
    () async {
      var status = 307;
      final client = _client((request) async {
        expect(request.followRedirects, isFalse);
        return http.Response(
          status == 307 ? '{"watermarked":"true"}' : 'PRIVATE',
          status,
        );
      });
      for (final check in [
        () => client.watermarking.detectText(text: 'hi'),
        () => client.watermarking.detectFile(bytes: [1], filename: 'a.wav'),
      ]) {
        status = 307;
        await expectLater(
          check(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 307),
          ),
        );
        status = 200;
        await expectLater(
          check(),
          throwsA(
            isA<FormatException>().having(
              (e) => e.toString(),
              'redacted',
              isNot(contains('PRIVATE')),
            ),
          ),
        );
      }
    },
  );
  test(
    'JSON text and multipart media return independent string verdicts',
    () async {
      var calls = 0;
      const body = {
        'watermarked': 'false',
        'watermarked_reason': 'No mark',
        'metadata_valid': null,
        'metadata_reason': 'No metadata',
      };
      final client = _client((request) async {
        expect(request.url.path, '/v1/watermarking/detect');
        expect(request.method, 'POST');
        expect(request.headers['authorization'], 'Bearer offline');
        expect(request.headers['accept'], 'application/json');
        if (calls++ == 0) {
          expect(
            request.headers['content-type'],
            startsWith('application/json'),
          );
          expect(jsonDecode(request.body), {'text': 'Check this'});
          return http.Response(jsonEncode(body), 200);
        }
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data; boundary='),
        );
        final form = latin1.decode(request.bodyBytes);
        expect(
          form,
          contains('name="file"; filename="clip.wav"\r\n\r\n\x00\xff\x01\r\n'),
        );
        expect(form, isNot(contains('name="text"')));
        return http.Response(
          '{"watermarked":"true","metadata_valid":"false"}',
          200,
        );
      });
      final text = await client.watermarking.detectText(text: 'Check this');
      expect(text.watermarked, isFalse);
      expect(text.metadataValid, isNull);
      expect(text.toJson(), body);
      expect(text.copyWith(), text);
      expect(text.copyWith().hashCode, text.hashCode);
      expect(text.copyWith(watermarked: null).watermarked, isNull);
      final file = await client.watermarking.detectFile(
        bytes: [0, 255, 1],
        filename: 'clip.wav',
      );
      expect(file.watermarked, isTrue);
      expect(file.metadataValid, isFalse);
      expect(
        () => DetectionResponse.fromJson(const {'watermarked': 'maybe'}),
        throwsFormatException,
      );
      await expectLater(
        client.watermarking.detectText(text: ''),
        throwsArgumentError,
      );
      expect(calls, 2);
    },
  );
  test(
    'SDK multimodal moderation keeps single and batched input shapes',
    () async {
      const parts = <ContentPart>[
        TextContentPart('hello'),
        ImageUrlContentPart('https://example.org/i.jpg'),
      ];
      const expected = [
        {'type': 'text', 'text': 'hello'},
        {
          'type': 'image_url',
          'image_url': {'url': 'https://example.org/i.jpg'},
        },
      ];
      var calls = 0;
      final client = _client((request) async {
        expect(request.url.path, '/v1/moderations');
        expect(request.method, 'POST');
        expect(request.headers['authorization'], 'Bearer offline');
        expect(
          (jsonDecode(request.body) as Map)['input'],
          calls++ == 0 ? expected : [expected],
        );
        return http.Response(
          '{"id":"m","model":"test","results":[{"categories":{},"category_scores":{}}]}',
          200,
        );
      });
      for (final input in [
        const ModerationRequest.chunks(input: parts),
        const ModerationRequest.chunkBatch(input: [parts]),
      ]) {
        final copy = ModerationRequest.fromJson(
          input.toJson(),
        ).copyWith(model: 'test');
        expect(copy, input.copyWith(model: 'test'));
        expect(copy.hashCode, input.copyWith(model: 'test').hashCode);
        expect(copy.copyWith(input: ['old']).toJson()['input'], ['old']);
        expect(
          (await client.moderations.create(request: copy)).results,
          hasLength(1),
        );
      }
      expect(calls, 2);
      expect(
        () => ModerationRequest.fromJson(const {
          'input': [
            {'type': 'other'},
          ],
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'model capabilities survive copies, clearing and historical responses',
    () {
      final model = Model.fromJson(const {
        'id': 'example',
        'released_at': '2026-12-17',
        'max_images': 10,
        'reasoning_efforts': ['low', 'max'],
        'capabilities': {'embedding': true},
        'audio_speech_capabilities': {
          'expressiveness': true,
          'phoneme_hints': false,
        },
        'audio_transcription_capabilities': {'multi_language': true},
      });
      expect(model.capabilities.embedding, isTrue);
      expect(model.maxImages, 10);
      expect(model.reasoningEfforts, ['low', 'max']);
      expect(model.audioSpeechCapabilities?.phonemeHints, isFalse);
      expect(model.audioSpeechCapabilities?.expressiveness, isTrue);
      expect(model.audioTranscriptionCapabilities?.multiLanguage, isTrue);
      expect(model.copyWith().toJson()['released_at'], '2026-12-17');
      expect(Model.fromJson(model.toJson()), model);
      expect(Model.fromJson(model.toJson()).hashCode, model.hashCode);
      expect(
        model.copyWith(maxImages: null).toJson(),
        isNot(contains('max_images')),
      );
      expect(Model.fromJson(const {'id': 'old'}).releasedAt, isNull);
      expect(
        RequestedServiceTier.fromString('priority'),
        RequestedServiceTier.priority,
      );
    },
  );
  test(
    'fine-tuned cards distinguish empty from unknown reasoning efforts',
    () async {
      const card = {
        'id': 'ft-example',
        'type': 'fine-tuned',
        'job': 'j',
        'root': 'base',
        'capabilities': <String, bool>{},
        'max_images': 3,
      };
      final client = _client((req) async {
        expect(req.method, 'GET');
        if (req.url.path == '/v1/models') {
          return http.Response(
            jsonEncode({
              'data': [
                {...card, 'reasoning_efforts': <String>[]},
                {...card, 'reasoning_efforts': null},
              ],
            }),
            200,
          );
        }
        expect(req.url.path, '/v1/models/ft-example');
        return http.Response(jsonEncode(card), 200);
      });
      final cards = (await client.models.list()).data;
      expect(cards.first.reasoningEfforts, isEmpty);
      expect(cards.first.copyWith().toJson()['reasoning_efforts'], isEmpty);
      expect(cards.last.reasoningEfforts, isNull);
      final fetched = await client.models.get('ft-example');
      expect(fetched.reasoningEfforts, isNull);
      for (final model in [...cards, fetched]) {
        expect(model.type, 'fine-tuned');
        expect(model.job, 'j');
        expect(model.root, 'base');
        expect(model.maxImages, 3);
        expect(Model.fromJson(model.toJson()), model);
      }
    },
  );
  test(
    'language candidates reject incompatible combinations before sending',
    () async {
      final client = _client((_) async => fail('unexpected transport'));
      for (final languages in [
        ['en'],
        ['en', 'hi'],
        ['en', 'hi_IN'],
        ['en', 'EN'],
        ['en-GB', 'en_gb'],
        ['en', 'invalid-tag'],
        ['en', 'fr', 'it', 'de', 'es', 'zh'],
      ]) {
        await expectLater(
          client.audio.transcriptions.create(
            request: TranscriptionRequest(file: 'f', languages: languages),
          ),
          throwsArgumentError,
        );
        expect(
          () => RealtimeTranscriptionOptions(languages: languages).toJson(),
          throwsArgumentError,
        );
      }
      await expectLater(
        client.audio.transcriptions.create(
          request: const TranscriptionRequest(
            file: 'f',
            language: 'en',
            returnLanguage: true,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => const RealtimeTranscriptionOptions(
          language: 'en',
          languages: ['en', 'fr'],
        ).toJson(),
        throwsArgumentError,
      );
      expect(
        const RealtimeTranscriptionOptions(languages: ['en', 'fr']).toJson(),
        {
          'languages': ['en', 'fr'],
        },
      );
      expect(
        const RealtimeSpeechOptions(
          language: 'fr',
          voiceLocale: 'fr-FR',
        ).toJson(),
        {'language': 'fr', 'voice_locale': 'fr-FR'},
      );
      final speech = SpeechRequest.fromJson(const {
        'input': 'hi',
        'voice_locale': 'en',
        'language': 'en',
        'watermarking': true,
      });
      expect(speech.extra, isNull);
      expect(
        speech.copyWith(watermarking: null).toJson(),
        isNot(contains('watermarking')),
      );
    },
  );
  test('Voice updates distinguish absent, null and configured recognition', () {
    for (final data in <Map<String, dynamic>>[
      {},
      {'stt': null},
      {
        'stt': {'turn_detection': null},
      },
      {
        'stt': {'turn_detection': <String, dynamic>{}},
      },
    ]) {
      final request = UpdateAudioSessionRequest.fromJson(data);
      expect(request.copyWith().toJson(), data);
      expect(request.copyWith(), request);
      expect(request.copyWith().hashCode, request.hashCode);
    }
    final start = CreateAudioSessionRequest.fromJson(const {
      'worker_name': 'a',
      'tts': {
        'phoneme_hints': {
          'word': ['a'],
        },
      },
    });
    expect(start.workerName, 'a');
    expect(start.tts?.phonemeHints?['word'], [IpaPhoneme.a]);
    expect(
      start.copyWith(workerName: null).toJson(),
      isNot(contains('worker_name')),
    );
    final connector = VoiceAgentCustomConnector.fromJson(const {
      'type': 'connector',
      'connector_id': 'c',
      'timeout_ms': 3000,
    });
    expect(connector.timeoutMs, 3000);
    expect(connector.copyWith().toJson()['timeout_ms'], 3000);
    expect(connector.copyWith().hashCode, connector.hashCode);
    expect(connector.copyWith(timeoutMs: null), isNot(connector));
    final transfer = TransferDestination.fromJson(const {
      'type': 'amazon_connect',
    });
    expect(transfer, const AmazonConnectDestination());
    expect(transfer.toJson(), {'type': 'amazon_connect'});
  });
  test('Voice webhook delivery preserves configuration and retry state', () {
    const base = {'session_id': 's', 'agent_id': 'a'};
    VoiceAgentWebhookEvent parse(String name, Map<String, dynamic> data) =>
        VoiceAgentWebhookEvent.fromJson({
          'event': name,
          'created_at': '2026-12-25T00:00:00Z',
          'data': {...base, ...data},
        });
    final ok =
        parse('session_updated', {
              'session': {'future': 42},
            })
            as VoiceSessionUpdatedWebhook;
    expect(ok.session['future'], 42);
    final error =
        parse('session_update_failed', {
              'error': 'sensitive',
              'retrying': false,
            })
            as VoiceSessionUpdateFailedWebhook;
    expect(error.retrying, isFalse);
    expect(error.toString(), isNot(contains('sensitive')));
    for (final event in [ok, error]) {
      final next = VoiceAgentWebhookEvent.fromJson(event.toJson());
      expect(next, event);
      expect(next.hashCode, event.hashCode);
    }
    expect(
      () => parse('session_update_failed', {'error': 'missing retrying'}),
      throwsFormatException,
    );
    expect(() => parse('session_updated', {}), throwsFormatException);
  });
}
