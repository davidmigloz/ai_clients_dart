import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'provider metadata and mixed annotations survive chat and SSE',
    () async {
      const extras = {
        'created': 'yesterday',
        'system_fingerprint': {'backend': 'private'},
        'service_tier': 2,
        'provider': ['a'],
        'metadata': {'score': 1},
      };
      const mixed = [_citation, 'opaque', null];
      const message = {
        'role': 'assistant',
        'content': 'ok',
        'annotations': mixed,
      };
      final client = _client((request) async {
        final body = jsonDecode(request.body) as Map;
        if (body['stream'] == true) {
          return _sse([
            {
              ...extras,
              'extension': 7,
              'choices': [
                {'index': 0, 'delta': message},
              ],
            },
            {
              'choices': [
                {
                  'index': 0,
                  'delta': {
                    'annotations': [_futureAnnotation],
                  },
                },
              ],
            },
          ]);
        }
        return _json({
          ...extras,
          'choices': [
            {'message': message},
          ],
        });
      });
      final request = ChatCompletionCreateRequest(
        model: 'm',
        messages: [ChatMessage.user('hello')],
      );
      final buffered = await client.chat.completions.create(request);
      final events = await client.chat.completions
          .createStream(request)
          .toList();
      final event = events.first;
      expect(event.additionalProperties, {...extras, 'extension': 7});
      expect(
        event.copyWith(provider: null).toJson(),
        isNot(contains('provider')),
      );
      expect(
        event.copyWith(created: 3).additionalProperties,
        isNot(contains('created')),
      );
      expect(event.copyWith(), ChatStreamEvent.fromJson(event.toJson()));
      expect(event.hashCode, ChatStreamEvent.fromJson(event.toJson()).hashCode);
      final delta = event.firstChoice!.delta;
      expect(delta.annotations, [_citation]);
      expect(delta.rawAnnotations, mixed);
      expect(delta.copyWith(content: 'new').toJson()['annotations'], mixed);
      expect(
        delta.copyWith(annotations: null).toJson(),
        isNot(contains('annotations')),
      );
      final acc = ChatStreamAccumulator()..add(event);
      final snapshot = acc.toChatCompletion();
      acc.add(events.last);
      expect(acc.choices.single.annotations, [_citation, _futureAnnotation]);
      for (final completion in [buffered, snapshot, acc.toChatCompletion()]) {
        expect(completion.text, 'ok');
        expect(completion.additionalProperties, extras);
        expect(completion.metadata, isNull);
        expect(completion.createdAt, isNull);
        expect(completion.provider, isNull);
        expect(completion.systemFingerprint, isNull);
        expect(completion.serviceTier, isNull);
        expect(completion.toString(), isNot(contains('private')));
        final restored = ChatCompletion.fromJson(completion.toJson());
        expect(restored, completion);
        expect(restored.hashCode, completion.hashCode);
        final edited = completion.copyWith(
          created: 3,
          systemFingerprint: null,
          provider: null,
          serviceTier: 'auto',
          metadata: null,
        );
        expect(edited.additionalProperties, isEmpty);
        expect(edited.toJson(), isNot(contains('provider')));
        expect(edited.toJson()['created'], 3);
        final reply = completion.firstChoice!.message;
        expect(
          reply.rawAnnotations,
          identical(completion, buffered) || identical(completion, snapshot)
              ? mixed
              : [...mixed, _futureAnnotation],
        );
        expect(
          reply.copyWith(content: 'new').toResponseJson()['annotations'],
          reply.rawAnnotations,
        );
        expect(reply.toApiJson(), isNot(contains('annotations')));
        expect(reply.toJson(), isNot(contains('annotations')));
        expect(reply.copyWith(annotations: null).rawAnnotations, isNull);
        expect((reply.rawAnnotations! as List).clear, throwsUnsupportedError);
        expect(
          (completion.additionalProperties['provider'] as List).clear,
          throwsUnsupportedError,
        );
      }
      acc.add(const ChatStreamEvent(created: 1, provider: 'new'));
      expect(acc.toChatCompletion().provider, 'new');
      expect(
        acc.toChatCompletion().additionalProperties,
        isNot(contains('provider')),
      );
      acc.reset();
      expect(acc.toChatCompletion().additionalProperties, isEmpty);
    },
  );

  test('non-list annotations stay on responses and individual choices', () {
    for (final value in <Object>[
      false,
      'opaque',
      {'vendor': 1},
      [1],
    ]) {
      final json = {'annotations': value};
      final reply = AssistantMessage.fromResponseJson(json);
      expect(reply.annotations, isNull);
      expect(reply.rawAnnotations, value);
      expect(reply.toResponseJson()['annotations'], value);
      expect(reply.copyWith(annotations: [_citation]).rawAnnotations, [
        _citation,
      ]);
      final delta = ChatDelta.fromJson(json);
      expect(delta.annotations, isNull);
      expect(delta.toJson(), json);
      final acc = ChatStreamAccumulator()
        ..add(
          ChatStreamEvent.fromJson(
            _chatChunk([
              {'index': 0, 'delta': json},
              {
                'index': 1,
                'delta': {'content': 'ok'},
              },
            ]),
          ),
        );
      final choices = acc.toChatCompletion().choices;
      expect(choices.first.message.rawAnnotations, value);
      expect(choices.last.message.rawAnnotations, isNull);
    }
    expect(
      ChatCompletion.fromJson(const {'created': 9000000000000}).createdAt,
      isNull,
    );
    expect(
      () => ChatCompletion.fromJson(const {'usage': false}),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'field',
          contains('ChatCompletion.usage'),
        ),
      ),
    );
    expect(
      () => ChatStreamEvent.fromJson(const {'moderation': false}),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'field',
          contains('ChatStreamEvent.moderation'),
        ),
      ),
    );
  });

  test(
    'unexpected metadata preserves the whole model page and retrieval',
    () async {
      const custom = {
        'id': 'custom',
        'created': 1.5,
        'owned_by': ['team'],
        'shutdown_date': 1802217600,
        'capabilities': {'completion_chat': true},
      };
      final client = _client(
        (request) async => _json(
          request.url.path.endsWith('/models')
              ? {
                  'data': [_model, custom],
                  'first_id': _model['id'],
                  'last_id': 'custom',
                  'has_more': true,
                }
              : custom,
        ),
      );
      final page = await client.models.list();
      expect(page.data.first.toJson(), _model);
      expect(page.length, 2);
      expect(page.lastId, 'custom');
      expect(page.hasMore, isTrue);
      expect(page.toJson()['object'], 'list');
      for (final model in [
        page.data.last,
        await client.models.retrieve('custom'),
      ]) {
        expect(model.created, isNull);
        expect(model.ownedBy, isNull);
        expect(model.shutdownDate, isNull);
        expect(model.additionalProperties['shutdown_date'], 1802217600);
        expect(model.toJson(), {...custom, 'object': 'model'});
      }
    },
  );

  test('list and retrieve retain model capability metadata', () async {
    final client = _client(
      (request) async => _json(
        request.url.path.endsWith('/models')
            ? {
                'object': 'list',
                'data': [_model],
              }
            : _model,
      ),
    );
    final listed = (await client.models.list()).data.single;
    final retrieved = await client.models.retrieve('fixture-model');
    for (final model in [listed, retrieved]) {
      final capabilities = model.additionalProperties['capabilities'] as Map;
      expect(capabilities['completion_chat'], true);
      expect(capabilities.clear, throwsUnsupportedError);
      expect(model.toJson(), _model);
    }
    expect(retrieved, listed);
  });

  test(
    'Chat finish reasons and annotations survive buffered and streamed output',
    () async {
      final client = _client((request) async {
        final body = jsonDecode(request.body) as Map;
        if (body['stream'] == true) {
          return _sse([
            _chatChunk([
              {
                'index': 0,
                'delta': {
                  'annotations': [_citation],
                  'reasoning_content': 'provider reasoning',
                },
              },
              {
                'index': 1,
                'delta': <String, dynamic>{},
                'finish_reason': 'error',
              },
            ]),
            _chatChunk([
              {
                'index': 0,
                'delta': {
                  'annotations': [_futureAnnotation],
                },
                'finish_reason': 'eos',
              },
              {
                'index': 1,
                'delta': <String, dynamic>{},
                'finish_reason': 'stop',
              },
            ]),
          ]);
        }
        final message = (body['messages'] as List).first as Map;
        expect(message.containsKey('annotations'), isFalse);
        return _json({
          'id': 'completion',
          'model': 'fixture-model',
          'object': 'chat.completion',
          'created': 1,
          'choices': [
            {
              'index': 0,
              'finish_reason': 'sensitive',
              'message': {
                'role': 'assistant',
                'content': 'Fixture',
                'annotations': [_citation, _futureAnnotation],
              },
            },
            {
              'index': 1,
              'finish_reason': 'insufficient_system_resource',
              'message': {'role': 'assistant', 'content': null},
            },
          ],
        });
      });
      final request = ChatCompletionCreateRequest(
        model: 'fixture-model',
        messages: [
          const AssistantMessage(content: 'Previous', annotations: [_citation]),
          ChatMessage.user('Hello'),
        ],
      );
      final buffered = await client.chat.completions.create(request);
      for (final (index, reason) in [
        (0, 'sensitive'),
        (1, 'insufficient_system_resource'),
      ]) {
        final choice = buffered.choices[index];
        expect(choice.finishReason, FinishReason.unknown);
        expect(choice.finishReasonValue, reason);
        expect(choice.copyWith(index: 3).toJson()['finish_reason'], reason);
        expect(
          choice.copyWith(finishReason: FinishReason.stop).finishReasonValue,
          'stop',
        );
        expect(choice.copyWith(finishReason: null).finishReasonValue, isNull);
      }
      final message = buffered.choices.first.message;
      expect(message.annotations, [_citation, _futureAnnotation]);
      expect(message.annotations!.first.clear, throwsUnsupportedError);
      expect(message.toResponseJson()['annotations'], message.annotations);

      final accumulator = ChatStreamAccumulator();
      await client.chat.completions
          .createStream(request)
          .forEach(accumulator.add);
      expect(accumulator.finishReason, FinishReason.stop);
      expect(accumulator.finishReasonValue, 'eos');
      expect(accumulator.choices[0].annotations, [
        _citation,
        _futureAnnotation,
      ]);
      expect(accumulator.choices[1].finishReasonValue, 'error');
      expect(
        accumulator.choices[1].copyWith(finishReason: null).finishReasonValue,
        isNull,
      );
      final choices = accumulator.toChatCompletion().choices;
      expect(choices[0].toJson()['finish_reason'], 'eos');
      expect(choices[0].message.annotations, [_citation, _futureAnnotation]);
      expect(choices[0].message.reasoningContent, 'provider reasoning');
      expect(choices[1].toJson()['finish_reason'], 'error');
      expect(
        await client.chat.completions.createStream(request).finishReasonValue,
        'stop',
      );
    },
  );

  test(
    'annotations, including explicit null, disqualify an audio expiry delta',
    () {
      final accumulator = ChatStreamAccumulator();
      for (final delta in [
        {
          'audio': {'id': 'audio', 'data': 'AQI=', 'transcript': 'Hi'},
        },
        {
          'audio': {'expires_at': 7},
          'annotations': null,
        },
      ]) {
        final event = ChatStreamEvent.fromJson(
          _chatChunk([
            {'index': 0, 'delta': delta},
          ]),
        );
        if (delta.containsKey('annotations')) {
          expect(
            event.choices!.single.delta.toJson(),
            containsPair('annotations', null),
          );
        }
        accumulator.add(event);
      }
      expect(
        accumulator.toChatCompletion().choices.single.finishReason,
        isNull,
      );
    },
  );

  test(
    'Responses extraBody shallow overrides and reaches buffered and SSE requests',
    () async {
      var sends = 0;
      final client = _client((request) async {
        sends++;
        expect(request.url.queryParameters['beta'], 'true');
        expect(request.headers['openai-beta'], 'responses_multi_agent=v1');
        final body = jsonDecode(request.body) as Map;
        final streaming = sends >= 2;
        expect(body, {
          'model': 'provider-model',
          'input': [
            {'type': 'future_item'},
          ],
          'metadata': null,
          'text': {
            'format': {'type': 'provider_format'},
          },
          'provider': {'custom': false},
          if (streaming) 'stream': true,
        });
        return streaming
            ? _sse([
                {
                  'type': 'response.cancelled',
                  'response': {..._response, 'status': 'cancelled'},
                },
              ])
            : _json(_response);
      });
      const request = CreateResponseRequest(
        model: 'fixture-model',
        input: ResponseInput.text('Hello'),
        metadata: {'old': 'value'},
      );
      const options = <String, Object?>{
        'model': 'provider-model',
        'input': [
          {'type': 'future_item'},
        ],
        'metadata': null,
        'text': {
          'format': {'type': 'provider_format'},
        },
        'provider': {'custom': false},
      };
      expect(
        (await client.responses.create(
          request,
          beta: true,
          extraBody: options,
        )).output,
        isEmpty,
      );
      expect(
        await client.responses
            .createStream(request, beta: true, extraBody: options)
            .single,
        isA<ResponseCancelledEvent>(),
      );
      expect(
        (await client.responses
                .createStreamWithAccumulator(
                  request,
                  beta: true,
                  extraBody: options,
                )
                .single)
            .isComplete,
        isTrue,
      );
      expect(sends, 3);
      await expectLater(
        client.responses.create(request, extraBody: {'stream': null}),
        throwsArgumentError,
      );
      expect(
        () => client.responses.createStream(
          request,
          extraBody: {'stream': false},
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.responses.create(
          request,
          extraBody: {
            'background_options': {'completion_window': '2h'},
            'background': false,
          },
        ),
        throwsArgumentError,
      );
      expect(
        () => client.responses.createStream(
          request,
          extraBody: {
            'background_options': {'completion_window': '2h'},
            'background': true,
          },
        ),
        throwsArgumentError,
      );
      expect(sends, 3);
    },
  );

  test(
    'speech exposes media type, status and immutable headers alongside bytes',
    () async {
      final client = _client((request) async {
        expect(request.headers['accept'], 'application/octet-stream');
        return http.Response.bytes(
          [1, 2, 3],
          201,
          headers: {
            'Content-Type': 'audio/pcm; rate=24000',
            'X-Provider': 'fixture',
          },
        );
      });
      const request = SpeechRequest(
        model: 'fixture-model',
        input: 'Hello',
        voice: SpeechVoice.alloy,
      );
      final speech = await client.audio.speech.createWithResponse(request);
      expect(speech.statusCode, 201);
      expect(speech.contentType, 'audio/pcm; rate=24000');
      expect(speech.headers['X-Provider'], 'fixture');
      expect(speech.headers.clear, throwsUnsupportedError);
      expect(await client.audio.speech.create(request), speech.bytes);

      final withoutType = _client((_) async => http.Response.bytes([1], 200));
      expect(
        (await withoutType.audio.speech.createWithResponse(
          request,
        )).contentType,
        isNull,
      );
    },
  );
}

const Map<String, dynamic> _model = {
  'id': 'fixture-model',
  'object': 'model',
  'capabilities': {'completion_chat': true},
};

const Map<String, dynamic> _citation = {
  'type': 'url_citation',
  'url_citation': {
    'url': 'https://example.test',
    'start_index': 0,
    'end_index': 2,
  },
};

const Map<String, dynamic> _futureAnnotation = {
  'type': 'future_annotation',
  'metadata': {
    'data': [null, 1],
  },
};

const Map<String, dynamic> _response = {
  'id': 'response',
  'object': 'response',
  'created_at': 1,
  'output': <Object>[],
};

Map<String, dynamic> _chatChunk(List<Map<String, dynamic>> choices) => {
  'id': 'completion',
  'model': 'fixture-model',
  'object': 'chat.completion.chunk',
  'created': 1,
  'choices': choices,
};

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'Content-Type': 'application/json'},
);

http.Response _sse(List<Map<String, dynamic>> events) => http.Response(
  events.map((event) => 'data: ${jsonEncode(event)}\n\n').join(),
  200,
  headers: {'Content-Type': 'text/event-stream'},
);

OpenAIClient _client(Future<http.Response> Function(http.Request) send) {
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('test'),
      retryPolicy: RetryPolicy(maxRetries: 0),
    ),
    httpClient: MockClient(send),
  );
  addTearDown(client.close);
  return client;
}
