import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

void main() {
  const request = ChatCompletionRequest(
    model: 'mistral-small-latest',
    messages: [UserMessage(content: MessageContent.text('hello'))],
  );
  const validation = {
    'message': 'Invalid request',
    'code': 103,
    'object': 'Error',
    'type': 'invalid_request',
    'param': 'messages',
    'detail': [
      {
        'loc': ['body', 'messages', 0, 'role'],
        'msg': 'missing',
        'type': 'required',
      },
      {
        'loc': ['body', 'model'],
        'msg': 'unknown',
        'type': 'invalid',
      },
    ],
  };
  for (final stream in [false, true]) {
    test(
      'HTTP 422 retains locations and safely reports legacy errors, stream=$stream',
      () async {
        Object result = validation;
        final client = MistralClient.withApiKey(
          'offline',
          httpClient: MockClient((req) async {
            expect(req.url.path, '/v1/chat/completions');
            expect((jsonDecode(req.body) as Map)['stream'], stream);
            return http.Response(jsonEncode(result), 422);
          }),
        );
        addTearDown(client.close);
        Future<ApiException> send() async {
          try {
            if (stream) {
              await client.chat.createStream(request: request).drain<void>();
            } else {
              await client.chat.create(request: request);
            }
          } on ApiException catch (e) {
            return e;
          }
          fail('Expected 422');
        }

        for (final unknown in const <Object>[
          {'input': 'private'},
          {
            'detail': {'input': 'private'},
          },
          {
            'error': {'message': 'private'},
          },
          ['private'],
        ]) {
          result = unknown;
          final failure = await send();
          expect(failure.message, 'HTTP 422 error');
          expect(failure.toString(), isNot(contains('private')));
        }
        result = validation;
        final error = await send();
        expect(error.statusCode, 422);
        final parsed = error.validationError!;
        expect(parsed.detail.first.loc, ['body', 'messages', 0, 'role']);
        expect(parsed.copyWith().toJson(), validation);
        expect(parsed.copyWith(param: null).param, isNull);
        expect(
          parsed.detail.last.copyWith(msg: 'other'),
          isNot(parsed.detail.last),
        );
        expect(
          parsed,
          RequestValidationErrorResponse.fromJson(parsed.toJson()),
        );
        expect(
          parsed.hashCode,
          RequestValidationErrorResponse.fromJson(parsed.toJson()).hashCode,
        );
        result = {
          'detail': [
            {
              'input': 'do-not-log',
              'ctx': {'value': 'secret'},
            },
          ],
        };
        final legacy = await send();
        expect(legacy.message, 'Validation error');
        expect(legacy.validationError, isNull);
        expect(legacy.toString(), isNot(contains('do-not-log')));
        result = {
          ...validation,
          'detail': [
            {
              'loc': [false],
              'msg': 'bad',
              'type': 'test',
            },
          ],
        };
        expect((await send()).validationError, isNull);
      },
    );
  }

  test('invalid speech and speaker options stop before dispatch', () async {
    final client = MistralClient.withApiKey(
      'offline',
      httpClient: MockClient((_) async => fail('unexpected transport')),
    );
    addTearDown(client.close);
    for (final speech in const [
      SpeechRequest(input: 'a', voiceId: 'v', refAudio: 'YQ=='),
      SpeechRequest(input: 'a', voiceId: 'v', extra: {'ref_audio': 'YQ=='}),
    ]) {
      await expectLater(
        client.audio.speech.create(request: speech),
        throwsArgumentError,
      );
      await expectLater(
        client.audio.speech.createStream(request: speech).drain<void>(),
        throwsArgumentError,
      );
    }
    final clips = {for (var i = 0; i < 9; i++) 'speaker$i': 'YQ=='};
    final transcription = TranscriptionRequest(
      file: 'f',
      diarize: true,
      speakerReferences: clips,
    );
    await expectLater(
      client.audio.transcriptions.create(request: transcription),
      throwsArgumentError,
    );
    await expectLater(
      client.audio.transcriptions
          .createStream(request: transcription)
          .drain<void>(),
      throwsArgumentError,
    );
    for (final options in [
      RealtimeTranscriptionOptions(speakerReferences: clips),
      const RealtimeTranscriptionOptions(
        diarize: false,
        speakerReferences: {'name': 'YQ=='},
      ),
      const RealtimeTranscriptionOptions(
        diarize: true,
        turnDetection: RealtimeTurnDetection(),
      ),
    ]) {
      expect(options.toJson, throwsArgumentError);
    }
    expect(
      const RealtimeTranscriptionOptions(
        speakerReferences: {'A': 'YQ=='},
      ).toJson(),
      {
        'speaker_references': {'A': 'YQ=='},
      },
    );
  });

  test(
    'historical Voice connector credentials are readable but never replayed',
    () async {
      final client = MistralClient.withApiKey(
        'offline',
        httpClient: MockClient((_) async => fail('unexpected transport')),
      );
      addTearDown(client.close);
      final old = VoiceAgentCustomConnector.fromJson(const {
        'type': 'connector',
        'connector_id': 'c',
        'authorization': {'type': 'api-key', 'value': 'private'},
      });
      expect(old.toString(), isNot(contains('private')));
      expect(old.authorization, isA<ApiKeyAuth>());
      for (final tool in [
        old,
        old.copyWith(authorization: null, timeoutMs: 4999),
        old.copyWith(authorization: null, timeoutMs: 60001),
      ]) {
        final tools = [tool];
        final config = AudioAgentConfiguration(tools: tools);
        await expectLater(
          client.audio.agents.create(
            request: CreateAudioAgentRequest(
              name: 'test',
              configuration: config,
            ),
          ),
          throwsArgumentError,
        );
        await expectLater(
          client.audio.agents.update(
            agentId: 'a',
            request: UpdateAudioAgentRequest(
              name: 'test',
              configuration: config,
            ),
          ),
          throwsArgumentError,
        );
        await expectLater(
          client.audio.sessions.create(
            request: CreateAudioSessionRequest(tools: tools),
          ),
          throwsArgumentError,
        );
        await expectLater(
          client.audio.sessions.update(
            sessionId: 's',
            request: UpdateAudioSessionRequest(tools: tools),
          ),
          throwsArgumentError,
        );
      }
    },
  );

  test('malformed moderation chunks cannot turn into empty content', () {
    for (final part in const [
      {'type': 'text'},
      {'type': 'image_url'},
      {'type': 'image_url', 'image_url': <String, String>{}},
    ]) {
      for (final input in [
        [part],
        [
          [part],
        ],
      ]) {
        expect(
          () => ModerationRequest.fromJson({'model': 'm', 'input': input}),
          throwsFormatException,
        );
      }
    }
  });

  test(
    'current member windows and historical billing data remain distinct',
    () {
      const window = {
        'amount': null,
        'used': null,
        'counts_for': 'member',
        'name': 'member_month',
        'resets_at': null,
        'usage_percentage': 0,
        'included': false,
      };
      const seat = {
        'user_id': 'u',
        'seat_uuid': 's',
        'api': window,
        'vibe': null,
      };
      expect(SeatBudget.fromJson(seat).toJson(), seat);
      final historical = Map<String, dynamic>.of(seat)..['user_id'] = null;
      expect(SeatBudget.fromJson(historical).toJson(), historical);
      const detail = {
        'initial_budget': 0,
        'reset_at': '2027-01-01T00:00:00Z',
        'usage_percentage': 0,
        'included': false,
      };
      const billing = {'api_budget': detail, 'vibe_budget': detail};
      final allowance = BillingBudgetDetail.fromJson(detail);
      final direct = BillingBudget(apiBudget: allowance, vibeBudget: allowance);
      expect(direct.merged, isFalse);
      expect(BillingBudget.fromJson(billing), direct);
      final shared = direct.copyWith(merged: true);
      expect(shared.copyWith(merged: null), shared);
      expect(shared.copyWith(merged: false), direct);
      for (final budget in [direct, shared]) {
        final replay = BillingBudget.fromJson(budget.toJson());
        expect(replay, budget);
        expect(replay.hashCode, budget.hashCode);
      }
      expect(
        BillingBudget.fromJson(const {
          ...billing,
          'merged': true,
        }).toJson()['merged'],
        isTrue,
      );
      expect(
        () => BillingBudget.fromJson(const {...billing, 'merged': null}),
        throwsA(isA<TypeError>()),
      );
      for (final json in [detail, window]) {
        bool? read(Map<String, dynamic> row) => row.containsKey('name')
            ? BillingBudgetWindow.fromJson(row).included
            : BillingBudgetDetail.fromJson(row).included;
        expect(read(json), isFalse);
        expect(read(Map<String, dynamic>.of(json)..remove('included')), isNull);
        expect(
          () => read({...json, 'included': null}),
          throwsA(isA<TypeError>()),
        );
      }
      for (final value in ['', null]) {
        final row = {'description': value, 'uuid': 'g', 'name': 'test'};
        expect(
          AdminUserGroup.fromJson(row).copyWith().toJson()['description'],
          value,
        );
      }
      expect(AdminAuditActorType.fromJson('APP'), AdminAuditActorType.app);
      expect(
        AdminAuditTargetType.fromJson('GIT_REPOSITORY'),
        AdminAuditTargetType.gitRepository,
      );
      expect(
        AdminAuditEventType.fromJson('git_server.repo.create'),
        AdminAuditEventType.gitServerRepoCreate,
      );
      expect(
        AdminAuditEventType.fromJson(
          'billing.external_provider_prices.set',
        ).toJson(),
        'billing.external_provider_prices.set',
      );
      expect(AdminApiZone.euMistral.toJson(), 'eu_mistral');
    },
  );

  test(
    'required nullable keys survive empty option lists and document replay',
    () {
      const options = {'options': null};
      for (final json in [
        GetTraceFieldOptions.fromJson(options).toJson(),
        GetSpanFieldOptions.fromJson(options).toJson(),
        GetLogFieldOptions.fromJson(options).toJson(),
        GetSpanEvaluationFieldOptions.fromJson(options).toJson(),
      ]) {
        expect(json, options);
      }
      final document = LibraryDocument.fromJson(const {
        'id': 'd',
        'name': 'doc',
        'library_id': 'l',
        'hash': null,
        'size': null,
        'mime_type': null,
        'extension': null,
        'uploaded_by_id': null,
        'uploaded_by_type': 'user',
        'tokens_processing_total': 0,
        'created_at': '2026-12-30T00:00:00Z',
        'process_status': 'done',
        'processing_status': 'Completed',
      });
      for (final key in [
        'size',
        'hash',
        'extension',
        'mime_type',
        'uploaded_by_id',
      ]) {
        expect(document.copyWith().toJson(), containsPair(key, null));
      }
    },
  );
}
