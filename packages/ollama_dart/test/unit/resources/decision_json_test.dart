import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Nemotron preserves structured options and mixed score legends',
    () async {
      final payload = <String, dynamic>{
        'model': 'nemotron-3.5-decision',
        'state': {'z': 2, 'a': 1},
        'questions': {
          'pick': {
            'type': 'choice',
            'instructions': {'pick': true},
            'criteria': {
              'z': null,
              'a': {'desc': 'A'},
            },
          },
          'yes': {
            'type': 'noul',
            'instructions': true,
            'criteria': {
              'true': [1, 2],
              'false': null,
            },
          },
          'rate': {
            'type': 'score',
            'instructions': null,
            'criteria': [
              0,
              {'nested': 1},
              null,
            ],
          },
        },
      };
      final request = SystemOneRequest.fromJson(payload);
      expect(jsonEncode(request.toJson()), jsonEncode(payload));
      final copy = SystemOneRequest.fromJson(
        jsonDecode(jsonEncode(payload)) as Map<String, dynamic>,
      );
      expect(request, copy);
      expect(request.hashCode, copy.hashCode);
      final choices = request.questions['pick']! as SystemOneChoiceQuestion;
      expect(choices.copyWith(), choices);
      expect(
        choices,
        isNot(
          choices.copyWith(
            criteria: {
              'a': {'desc': 'A'},
              'z': null,
            },
          ),
        ),
      );
      expect(
        (choices.criteria['a']! as Map<String, dynamic>).clear,
        throwsUnsupportedError,
      );
      final score = request.questions['rate']! as SystemOneScoreQuestion;
      expect(score.copyWith(), score);
      expect(
        (score.criteria[1]! as Map<String, dynamic>).clear,
        throwsUnsupportedError,
      );
      final noul =
          (request.questions['yes']! as SystemOneNoulQuestion).criteria!;
      expect(noul.copyWith(), noul);
      final edited = noul.toJson()..['false'] = 'edited';
      expect(edited['false'], 'edited');
      expect(noul.toJson()['false'], isNull);
      expect(noul.copyWith(falseDescription: null).toJson(), {
        'true': [1, 2],
      });
      expect(noul, isNot(noul.copyWith(falseDescription: null)));
      final reply = {
        'model': 'nemotron-3.5-decision',
        'answers': {
          'pick': {
            'type': 'choice',
            'choice': 'z',
            'probabilities': {'z': 0.75, 'a': 0.25},
            'confidence': 0.5,
          },
          'yes': {'type': 'noul', 'noul': 0.75},
          'rate': {
            'type': 'score',
            'score': 1,
            'legend': {
              '0': 0,
              '1': {'nested': 1},
              '2': null,
            },
            'probabilities': {'0': 0.2, '1': 0.6, '2': 0.2},
            'confidence': 0.4,
          },
        },
        'usage': {'input_tokens': 42, 'output_tokens': 0},
      };
      final client = OllamaClient(
        httpClient: MockClient((wire) async {
          expect(wire.method, 'POST');
          expect(wire.url.path, '/v1/systemone');
          expect(wire.headers['content-type'], startsWith('application/json'));
          expect(wire.body, jsonEncode(payload));
          return http.Response(jsonEncode(reply), 200);
        }),
      );
      addTearDown(client.close);
      final response = await client.systemOne.create(request: request);
      expect(response.toJson(), reply);
      final answer = response.answers['rate']! as SystemOneScoreAnswer;
      expect(answer.legend, {
        '0': 0,
        '1': {'nested': 1},
        '2': null,
      });
      expect(
        (answer.legend['1']! as Map<String, dynamic>).clear,
        throwsUnsupportedError,
      );
      expect(answer.copyWith(), answer);
      expect(answer.copyWith().hashCode, answer.hashCode);
      expect(answer.copyWith(legend: {'0': false}), isNot(answer));
      expect(
        () => SystemOneRequest.fromJson({...payload}..remove('state')),
        throwsFormatException,
      );
      expect(
        () => SystemOneQuestion.fromJson(const {
          'type': 'score',
          'criteria': [1, 2],
        }),
        throwsFormatException,
      );
    },
  );

  test('Clef uses the question name for null instructions', () {
    final request = SystemOneRequest(
      model: 'safetensors-clef',
      state: SystemOneContent.scalar(null),
      questions: {
        'refund': SystemOneQuestion.noul(
          instructions: SystemOneContent.scalar(null),
        ),
      },
    );
    expect(request.toJson(), {
      'model': 'safetensors-clef',
      'state': null,
      'questions': {
        'refund': {'type': 'noul', 'instructions': null},
      },
    });
    expect(SystemOneRequest.fromJson(request.toJson()), request);
  });

  test('explicit null is a value, distinct from a missing field', () {
    for (final value in [true, false, 42, 1.5, null]) {
      final content = SystemOneContent.fromJson(value);
      expect(content.toJson(), value);
      final scalar = SystemOneScalarContent.fromJson(value);
      expect(scalar, content);
      expect(content.hashCode, scalar.hashCode);
      expect(scalar.copyWith(), scalar);
      expect(scalar.copyWith(value: null), SystemOneContent.scalar(null));
      expect(
        SystemOneRequest.fromJson({
          'model': 'm',
          'state': value,
          'questions': {
            'q': {'type': 'noul', 'instructions': value},
          },
        }).toJson()['state'],
        value,
      );
    }
    for (final value in [
      'text',
      <String, dynamic>{},
      <Object?>[],
      double.nan,
      double.infinity,
    ]) {
      expect(() => SystemOneScalarContent(value), throwsFormatException);
    }
  });
}
