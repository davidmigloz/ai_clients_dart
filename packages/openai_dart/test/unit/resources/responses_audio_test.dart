import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('audio variants preserve format, null and omission', () {
    const file = InputAudioContent.file('file-audio');
    expect(file.toJson(), {'type': 'input_audio', 'file_id': 'file-audio'});
    final inline = InputAudioContent.bytes(const [
      0,
      1,
      2,
      3,
    ], format: ResponsesAudioFormat.pcm(sampleRate: 16000));
    expect(inline.toJson(), {
      'type': 'input_audio',
      'audio_url': 'data:audio/pcm;base64,AAECAw==',
      'format': {'type': 'audio/pcm', 'sample_rate': 16000},
    });
    final json = {...inline.toJson(), 'prompt_cache_breakpoint': null};
    final restored = InputContent.fromJson(json);
    expect(restored.toJson(), json);
    expect(restored, InputAudioContent.fromJson(json));
    expect(restored.hashCode, InputAudioContent.fromJson(json).hashCode);
    expect(restored.toString(), isNot(contains('AAECAw==')));
  });

  test('rejects invalid variants before transport and redacts details', () {
    expect(
      () => ResponsesAudioFormat.pcm(sampleRate: 7000),
      throwsArgumentError,
    );
    for (final url in [
      'https://example.test/recording.wav',
      'data:audio/wav;base64,A?==',
      'data:audio/pcm;base64,AA==',
    ]) {
      expect(
        () => InputAudioContent.dataUrl(url).toJson(),
        throwsArgumentError,
      );
    }
    expect(
      () => InputContent.fromJson({
        'type': 'input_audio',
        'file_id': 'file-audio',
        'audio_url': null,
      }),
      throwsFormatException,
    );
  });

  for (final streaming in [false, true]) {
    test('public HTTP ${streaming ? 'SSE' : 'create'} sends audio', () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          expect(req.url.path, '/v1/responses');
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['input'], _request.input.toJson());
          expect(body['stream'], streaming ? true : null);
          return streaming
              ? http.Response(
                  'data: ${jsonEncode({'type': 'response.completed', 'sequence_number': 1, 'response': _response})}\n\n',
                  200,
                  headers: {'content-type': 'text/event-stream'},
                )
              : http.Response(jsonEncode(_response), 200);
        }),
      );
      addTearDown(client.close);
      final response = streaming
          ? (await client.responses.createStream(_request).single
                    as ResponseCompletedEvent)
                .response
          : await client.responses.create(_request);
      final output = response.output.single as MessageOutputItem;
      final audio = output.content.single as InputAudioOutputContent;
      expect(audio.format?.type, 'audio/future');
      expect(audio.toJson(), _echo);
      expect(audio.toString(), isNot(contains('file-audio')));
    });
  }

  test(
    'input-item history decodes audio without a replayable source',
    () async {
      const returnedPart = {
        'type': 'input_audio',
        'format': {'type': 'audio/future'},
        'future': {'received': true},
      };
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          expect(req.url.path, '/v1/responses/resp-audio/input_items');
          return http.Response(
            jsonEncode({
              'object': 'list',
              'has_more': false,
              'data': [
                {
                  'id': 'msg-audio',
                  'type': 'message',
                  'role': 'user',
                  'content': [returnedPart],
                },
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final items = await client.responses.inputItems.list('resp-audio');
      final message = items.data.single as MessageItem;
      final content = message.content.single as ReturnedInputAudioContent;
      expect(content.audio.format?.type, 'audio/future');
      expect(content.toJson(), returnedPart);
    },
  );

  test(
    'HTTP rejects lane references and counts reject audio before I/O',
    () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((_) async => fail('Unexpected HTTP request')),
      );
      addTearDown(client.close);
      await expectLater(
        client.responses.create(
          _request.copyWith(
            input: ResponseInput.items([
              MessageItem.user(const [InputAudioBufferReference('buffer')]),
            ]),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.responses.inputTokens.count(
          model: _request.model,
          input: _request.input,
        ),
        throwsArgumentError,
      );
    },
  );
}

final _request = CreateResponseRequest(
  model: 'gpt-6.3-astra',
  input: ResponseInput.items([
    MessageItem.user(const [
      InputAudioContent.file('file-audio'),
      InputContent.text('What sounds can you hear?'),
    ]),
  ]),
);

const Map<String, Object?> _echo = {
  'type': 'input_audio',
  'file_id': 'file-audio',
  'prompt_cache_breakpoint': null,
  'format': {'type': 'audio/future', 'provider_field': true},
};

const Map<String, Object?> _response = {
  'id': 'resp-audio',
  'object': 'response',
  'created_at': 1,
  'model': 'gpt-6.3-astra',
  'status': 'completed',
  'output': [
    {
      'type': 'message',
      'id': 'msg-audio',
      'role': 'user',
      'status': 'completed',
      'content': [_echo],
    },
  ],
};
