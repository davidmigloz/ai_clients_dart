import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_assistants.dart' as a;
import 'package:openai_dart/openai_dart_realtime.dart' as rt;
import 'package:test/test.dart';

void main() {
  test(
    'base64 responses expose little-endian floats and preserve wire bytes',
    () async {
      const row = <String, dynamic>{
        'index': 0,
        'object': 'embedding',
        'embedding': 'AACAPwAAAMA=',
      };
      final client = OpenAIClient(
        config: const OpenAIConfig(
          authProvider: ApiKeyProvider('sk-fixture'),
          baseUrl: 'https://example.invalid/v1',
        ),
        httpClient: MockClient((request) async {
          expect(request.url.path, '/v1/embeddings');
          expect(
            (jsonDecode(request.body) as Map)['encoding_format'],
            'base64',
          );
          return http.Response(
            jsonEncode({
              'object': 'list',
              'model': 'm',
              'data': [row],
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final result = await client.embeddings.create(
        EmbeddingRequest(
          model: 'm',
          input: EmbeddingInput.text('x'),
          encodingFormat: EmbeddingEncodingFormat.base64,
        ),
      );
      expect(result.firstEmbedding, [1.0, -2.0]);
      expect(() => result.firstEmbedding[0] = 3, throwsUnsupportedError);
      expect(result.data.single.toJson(), row);
      expect(result.data.single, Embedding.fromJson(row));
      expect(
        Embedding.fromJson(const {
          'object': 'embedding',
          'index': 0,
          'embedding': [1],
        }),
        isNot(
          Embedding.fromJson(const {
            'object': 'embedding',
            'index': 0,
            'embedding': [2],
          }),
        ),
      );
      expect(
        () => Embedding.fromJson(const {
          'object': 'embedding',
          'index': 0,
          'embedding': 'SECRET_INPUT!',
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'diagnostics',
            isNot(contains('SECRET_INPUT')),
          ),
        ),
      );
      for (final value in ['', 'bad!', 'AA==', 'AACAfw==']) {
        expect(
          () => Embedding.fromJson({...row, 'embedding': value}),
          throwsFormatException,
        );
      }
    },
  );

  test('ordered prediction parts round trip through Chat', () {
    final parts = [
      const TextContentPart(text: 'a'),
      const TextContentPart(text: 'b'),
    ];
    final prediction = Prediction.parts(parts);
    parts.clear();
    final wire = {
      'type': 'content',
      'content': [
        {'type': 'text', 'text': 'a'},
        {'type': 'text', 'text': 'b'},
      ],
    };
    final request = ChatCompletionCreateRequest.fromJson({
      'model': 'm',
      'messages': const [
        {'role': 'user', 'content': 'hello'},
      ],
      'prediction': wire,
    });
    expect(request.prediction, prediction);
    expect(request.toJson()['prediction'], wire);
    for (final invalid in <Object>[
      <Object>[],
      [
        {'type': 'image', 'text': 'no'},
      ],
      [
        {'type': 'text'},
      ],
      false,
    ]) {
      expect(
        () => Prediction.fromJson({'type': 'content', 'content': invalid}),
        throwsFormatException,
      );
    }
    for (final mode in ['auto', 'required', 'none']) {
      expect(
        ToolChoice.allowedTools(mode: mode, tools: const []).toJson,
        mode == 'none' ? throwsFormatException : returnsNormally,
      );
    }
  });

  test('retained Realtime prompt stays detached and redacted', () {
    final reference = {'id': 'SECRET'};
    final base = {'id': 's', 'object': 'realtime.session', 'type': 'realtime'};
    final session = rt.RealtimeSessionCreateResponse.fromJson({
      ...base,
      'prompt': reference,
    });
    reference.clear();
    expect(session.copyWith().toJson()['prompt'], {'id': 'SECRET'});
    expect(session.toString(), isNot(contains('SECRET')));
    expect(session.copyWith(prompt: null).toJson(), base);
    final explicit = rt.RealtimeSessionCreateResponse.fromJson({
      ...base,
      'prompt': null,
    });
    expect(explicit.copyWith().toJson(), {...base, 'prompt': null});
    expect(explicit, isNot(session.copyWith(prompt: null)));
    expect(session, session.copyWith());
    expect(session.hashCode, session.copyWith().hashCode);
  });

  test('client secrets validate transcription language hints', () {
    for (final input in [
      const rt.InputAudioTranscription(language: 'en', languages: ['fr']),
      const rt.InputAudioTranscription(languages: []),
      const rt.InputAudioTranscription(model: 'gpt-transcribe', language: 'en'),
    ]) {
      final audio = rt.RealtimeAudioConfigInput(transcription: input);
      final request = rt.RealtimeTranscriptionClientSecretCreateRequest(
        session: rt.RealtimeTranscriptionSessionCreateRequest(
          audio: rt.RealtimeTranscriptionSessionAudio(input: audio),
        ),
      );
      expect(request.toJson, throwsArgumentError);
      expect(
        rt.RealtimeSessionCreateRequest(
          audio: rt.RealtimeAudioConfig(input: audio),
        ).toSessionJson,
        throwsArgumentError,
      );
    }
  });

  test('archived file search retains implicit ranker and threshold', () {
    const wire = {
      'type': 'file_search',
      'file_search': {
        'ranking_options': {'score_threshold': 0.2},
      },
    };
    final parsed = a.AssistantTool.fromJson(wire) as a.FileSearchTool;
    expect(parsed.rankingOptions!.ranker, 'auto');
    expect(parsed.toJson(), wire);
    expect(
      parsed.rankingOptions,
      isNot(const a.FileSearchRankingOptions(scoreThreshold: 0.3)),
    );
  });

  test('archived Eval schemas survive receipt and compare by value', () {
    for (final type in ['custom', 'logs', 'stored_completions']) {
      final config = {
        'type': type,
        'schema': {'a': 'SECRET', 'b': 2},
        if (type != 'custom') 'metadata': {'x': 'SECRET'},
      };
      final row = {
        'id': 'id',
        'name': 'n',
        'object': 'eval',
        'created_at': 1,
        'data_source_config': config,
        'testing_criteria': <Object>[],
      };
      final result = Eval.fromJson(row);
      expect(result.toJson(), row);
      final value = result.dataSourceConfig;
      final originalHash = value.hashCode;
      (config['schema']! as Map).clear();
      expect(value.toJson()['schema'], {'a': 'SECRET', 'b': 2});
      expect(value.hashCode, originalHash);
      expect(value.toString(), isNot(contains('SECRET')));
      expect(
        value,
        EvalDataSourceConfig.fromJson({
          ...config,
          'schema': const {'b': 2, 'a': 'SECRET'},
        }),
      );
      expect(
        value,
        isNot(
          EvalDataSourceConfig.fromJson({
            ...config,
            'schema': const {'b': 3},
          }),
        ),
      );
    }
    expect(
      const UpdateEvalRequest(name: 'a'),
      isNot(const UpdateEvalRequest(name: 'b')),
    );
    expect(
      const CreateEvalRequest(
        dataSourceConfig: LogsDataSourceConfig(),
        testingCriteria: [],
      ),
      isNot(
        const CreateEvalRequest(
          dataSourceConfig: CustomDataSourceConfig(),
          testingCriteria: [],
        ),
      ),
    );
    expect(
      const JsonlContentSource(
        content: [
          {'id': 1},
        ],
      ),
      isNot(
        const JsonlContentSource(
          content: [
            {'id': 2},
          ],
        ),
      ),
    );
  });
}
