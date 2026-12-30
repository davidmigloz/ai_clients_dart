import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

void main() {
  test('legacy SDK embedding_only is not a native generation option', () async {
    final client = OllamaClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/generate');
        expect((jsonDecode(request.body) as Map<String, dynamic>)['options'], {
          'num_ctx': 512,
        });
        return http.Response(
          '{"model":"m","created_at":"2026-01-01T00:00:00Z","response":"ok","done":true}',
          200,
        );
      }),
    );
    addTearDown(client.close);
    final request = GenerateRequest.fromJson(const {
      'model': 'm',
      'prompt': 'hello',
      'options': {'embedding_only': true, 'num_ctx': 512},
    });
    expect(
      (await client.completions.generate(request: request)).response,
      'ok',
    );
  });

  test('all floating options accept integers, fractions and null', () {
    const original = ModelOptions(seed: 0);
    ModelOptions change(Object? value) => original.copyWith(
      temperature: value,
      topP: value,
      minP: value,
      typicalP: value,
      repeatPenalty: value,
      presencePenalty: value,
      frequencyPenalty: value,
      mirostatTau: value,
      mirostatEta: value,
      tfsZ: value,
    );
    for (final n in [0, 0.125]) {
      final result = change(n);
      expect(result.toJson(), {
        'seed': 0,
        for (final key in [
          'temperature',
          'top_p',
          'min_p',
          'typical_p',
          'repeat_penalty',
          'presence_penalty',
          'frequency_penalty',
          'mirostat_tau',
          'mirostat_eta',
          'tfs_z',
        ])
          key: n.toDouble(),
      });
      expect(result.copyWith(), result);
      expect(result.copyWith(temperature: null).temperature, isNull);
    }
    expect(change(null), original);
    expect(() => change('0'), throwsA(isA<TypeError>()));
    expect(() => original.copyWith(seed: 0.25), throwsA(isA<TypeError>()));
    expect(ModelOptions.fromJson(const {'unknown': 1}).toJson(), isEmpty);
  });

  for (final stop in const [
    StopSequence.string('END'),
    StopSequence.list(['a', 'b']),
  ]) {
    for (final format in [
      null,
      const ResponseFormat.json(),
      ResponseFormat.schema(const {
        'type': 'object',
        'properties': {
          'ok': {'type': 'boolean'},
        },
        'required': ['ok'],
      }),
    ]) {
      test(
        'native stop and format through both generation modes ($stop, $format)',
        () async {
          final options = ModelOptions(
            stop: stop,
            temperature: 0,
            draftNumPredict: 0,
            useMmap: false,
          );
          final chat = ChatRequest(
            model: 'm',
            messages: const [ChatMessage.user('json')],
            options: options,
            format: format,
            think: const ThinkValue.string('custom'),
            runner: 'mlx',
            logprobs: true,
            topLogprobs: 1,
            stream: true,
          );
          final generate = GenerateRequest(
            model: 'm',
            prompt: 'json',
            options: options,
            format: format,
            think: const ThinkValue.string('custom'),
            runner: 'mlx',
            logprobs: true,
            topLogprobs: 1,
            stream: false,
          );
          final calls = <String>[];
          final client = OllamaClient(
            httpClient: MockClient((request) async {
              final data = jsonDecode(request.body) as Map<String, dynamic>;
              expect(request.method, 'POST');
              expect(
                request.headers['content-type'],
                startsWith('application/json'),
              );
              expect(data['options'], {
                'stop': stop is StopString ? ['END'] : ['a', 'b'],
                'temperature': 0,
                'draft_num_predict': 0,
                'use_mmap': false,
              });
              expect(data.containsKey('format'), format != null);
              expect(data['format'], format?.toJson());
              expect(data['think'], 'custom');
              expect(data['logprobs'], true);
              expect(data['top_logprobs'], 1);
              expect(data['runner'], 'mlx');
              final path = request.url.path;
              final stream = data['stream'] as bool;
              calls.add('$path $stream');
              String event(String value, {required bool done}) => jsonEncode({
                'model': 'm',
                'created_at': '2026-12-25T00:00:00Z',
                'done': done,
                'logprobs': [
                  {
                    'token': 'x',
                    'logprob': 0,
                    'bytes': [120],
                    'top_logprobs': [
                      {
                        'token': 'y',
                        'logprob': -1.5,
                        'bytes': [121],
                      },
                    ],
                  },
                ],
                if (path == '/api/chat')
                  'message': {'role': 'assistant', 'content': value}
                else
                  'response': value,
                if (done) ...{
                  'done_reason': 'stop',
                  'eval_count': 3,
                  'eval_duration': 5,
                  'load_duration': 1,
                  'prompt_eval_count': 2,
                  'prompt_eval_duration': 4,
                  'total_duration': 10,
                  'prompt_eval_cached_count': 0,
                },
              });
              return http.Response(
                stream
                    ? '${event('{"ok":', done: false)}\n${event('true}', done: true)}'
                    : event('{"ok":true}', done: true),
                200,
              );
            }),
          );
          addTearDown(client.close);
          expect(
            (await client.chat.create(request: chat)).promptEvalCachedCount,
            0,
          );
          final messages = await client.chat
              .createStream(request: chat)
              .toList();
          expect(jsonDecode(messages.map((e) => e.message!.content).join()), {
            'ok': true,
          });
          final token = messages.last.logprobs!.single;
          final alternative = token.topLogprobs!.single;
          expect(token.bytes, [120]);
          expect(alternative.bytes, [121]);
          expect(token.copyWith(logprob: 0), token);
          expect(alternative.copyWith(logprob: 0).logprob, 0.0);
          expect(token.copyWith(logprob: -1.5).logprob, -1.5);
          expect(alternative.copyWith(logprob: -1.5), alternative);
          expect(token.copyWith(logprob: null).logprob, isNull);
          expect(alternative.copyWith(logprob: null).logprob, isNull);
          expect(token.copyWith(), token);
          expect(alternative.copyWith(), alternative);
          expect(messages.last.doneReason, DoneReason.stop);
          expect(messages.last.evalCount, 3);
          expect(messages.last.evalDuration, 5);
          expect(messages.last.loadDuration, 1);
          expect(messages.last.promptEvalCount, 2);
          expect(messages.last.promptEvalDuration, 4);
          expect(messages.last.totalDuration, 10);
          expect(messages.last.promptEvalCachedCount, 0);
          expect(
            (await client.completions.generate(
              request: generate,
            )).promptEvalCachedCount,
            0,
          );
          final tokens = await client.completions
              .generateStream(request: generate)
              .toList();
          expect(jsonDecode(tokens.map((e) => e.response).join()), {
            'ok': true,
          });
          expect(tokens.last.logprobs!.single.toJson(), token.toJson());
          expect(tokens.last.promptEvalCachedCount, 0);
          expect(calls, [
            '/api/chat false',
            '/api/chat true',
            '/api/generate false',
            '/api/generate true',
          ]);
          expect(chat.stream, isTrue);
          expect(generate.stream, isFalse);
          expect(options.toJson()['stop'], stop.toJson());
        },
      );
    }
  }

  test(
    'embed, show variants and saved parameters normalize a scalar stop without mutation',
    () async {
      const options = ModelOptions(stop: StopSequence.string('x'));
      final parameters = options.toJson();
      final paths = <String>[];
      final client = OllamaClient(
        httpClient: MockClient((request) async {
          final path = request.url.path;
          paths.add(path);
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data[path == '/api/create' ? 'parameters' : 'options'], {
            'stop': ['x'],
          });
          if (path == '/api/embed') {
            expect(data['input'], [
              'a',
              {'image': '/w=='},
              {'audio': 'AQ=='},
            ]);
            expect(data['runner'], 'mlx');
            expect(data['dimensions'], 1);
            expect(data['truncate'], false);
            return http.Response(
              '{"model":"m","embeddings":[[1],[2],[3]]}',
              200,
            );
          }
          if (path == '/api/create') {
            expect(data['stream'], paths.length == 5);
            expect(data['capabilities'], ['completion']);
            return http.Response('{"status":"success"}', 200);
          }
          final details = {
            'license': 'one\ntwo',
            'licenses': ['one', 'two'],
            if (data['all_manifests'] != true) 'serving_context_length': 4096,
          };
          return http.Response(
            jsonEncode(
              data['all_manifests'] == true
                  ? {
                      'license': details['license'],
                      'manifests': [
                        {'runner': 'mlx', ...details},
                      ],
                    }
                  : details,
            ),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final vectors = await client.embeddings.create(
        request: EmbedRequest(
          model: 'm',
          options: options,
          runner: 'mlx',
          truncate: false,
          dimensions: 1,
          input: EmbedInput.batch(const [
            EmbedInput.string('a'),
            EmbedInput.multimodal(image: '/w=='),
            EmbedInput.multimodal(audio: 'AQ=='),
          ]),
        ),
      );
      expect(vectors.embeddings, [
        [1],
        [2],
        [3],
      ]);
      const request = ShowRequest(model: 'm', options: options);
      final details = await client.models.show(request: request);
      final variants = await client.models.showManifests(request: request);
      for (final item in [details, variants.manifests.single.details]) {
        expect(item.toJson()['licenses'], ['one', 'two']);

        expect(item.license, 'one\ntwo');
      }
      expect(details.servingContextLength, 4096);
      expect(details.toJson()['serving_context_length'], 4096);
      expect(variants.license, details.license);
      expect(variants.manifests.single.details.servingContextLength, isNull);
      final create = CreateRequest(
        model: 'derived',
        from: 'm',
        parameters: parameters,
        capabilities: const ['completion'],
      );
      expect((await client.models.create(request: create)).status, 'success');
      expect(
        (await client.models.createStream(request: create).single).status,
        'success',
      );
      expect(paths, [
        '/api/embed',
        '/api/show',
        '/api/show',
        '/api/create',
        '/api/create',
      ]);
      expect(parameters, {'stop': 'x'});
    },
  );
  test('model inspection preserves legacy callers, layer order and limits', () {
    const old = ShowResponse(license: 'joined');
    const ShowResponse Function({String? license}) build = ShowResponse.new;
    expect(build(license: 'joined'), old);
    expect(old.toJson(), {'license': 'joined'});
    final layers = ['private', 'second'];
    final value = old.copyWith(licenses: layers, servingContextLength: 2048);
    final decoded = ShowResponse.fromJson(value.toJson());
    layers.clear();
    expect(value.licenses, ['private', 'second']);
    expect(decoded.licenses!.clear, throwsUnsupportedError);
    expect(decoded, value);
    expect(decoded.hashCode, value.hashCode);
    expect(value.copyWith(), value);
    expect(value.copyWith(licenses: null, servingContextLength: null), old);
    expect(value.copyWith(licenses: ['second', 'private']), isNot(value));
    expect(value.copyWith(servingContextLength: 0), isNot(value));
    expect(value.toString(), isNot(contains('private')));
    expect(
      () => ShowResponse.fromJson(const {
        'licenses': [1],
      }),
      throwsA(isA<TypeError>()),
    );
  });

  test(
    'model list, running context, adapter failure and deletion use the configured daemon',
    () async {
      final calls = <String>[];
      final client = OllamaClient(
        config: const OllamaConfig(
          baseUrl: 'http://localhost:11434/proxy?tenant=1',
        ),
        httpClient: MockClient((request) async {
          expect(request.url.query, 'tenant=1');
          expect(request.headers, isNot(contains('authorization')));
          calls.add('${request.method} ${request.url.path}');
          switch (request.url.path) {
            case '/proxy/api/tags':
              return http.Response(
                '{"models":[{"name":"m","model":"m","digest":"d","modified_at":"2026-01-01T00:00:00Z","size":20,"capabilities":["vision"],"details":{"runner":"mlx"}}]}',
                200,
              );
            case '/proxy/api/ps':
              return http.Response(
                '{"models":[{"name":"m","model":"m","size":20,"digest":"d","details":{},"expires_at":"2026-01-01T00:00:00Z","runner":"mlx","context_length":64,"size_vram":10}]}',
                200,
              );
            case '/proxy/api/create':
              expect(jsonDecode(request.body), {
                'model': 'm',
                'from': 'base',
                'adapters': {'x': 'digest'},
                'stream': false,
              });
              return http.Response(
                '{"error":"LoRA adapters are no longer supported"}',
                400,
              );
            default:
              expect(jsonDecode(request.body), {'model': 'm'});
              return http.Response('', 200);
          }
        }),
      );
      addTearDown(client.close);
      final listed = (await client.models.list()).models!.single;
      expect(listed.name, 'm');
      expect(listed.capabilities, ['vision']);
      expect(listed.details?.runner, 'mlx');
      final active = (await client.models.ps()).models!.single;
      expect(active.contextLength, 64);
      expect(active.sizeVram, 10);
      expect(active.runner, 'mlx');
      await expectLater(
        client.models.create(
          request: const CreateRequest(
            model: 'm',
            from: 'base',
            adapters: {'x': 'digest'},
          ),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
      await client.models.delete(request: const DeleteRequest(model: 'm'));
      expect(calls, [
        'GET /proxy/api/tags',
        'GET /proxy/api/ps',
        'POST /proxy/api/create',
        'DELETE /proxy/api/delete',
      ]);
    },
  );

  test(
    'streamed assistant reasoning, indexed calls and tool schemas survive replay',
    () async {
      const parameters = {
        'type': 'object',
        'additionalProperties': false,
        'properties': {
          'x': {
            'anyOf': [
              {'type': 'integer', 'minimum': 0},
              {'type': 'null'},
            ],
          },
        },
      };
      const tool = ToolDefinition(
        function: ToolFunction(name: 'f', parameters: parameters),
      );
      const message = {
        'role': 'assistant',
        'thinking': 'thought',
        'content': 'calling',
        'tool_calls': [
          {
            'id': 'one',
            'function': {
              'index': 0,
              'name': 'f',
              'arguments': {'x': 3},
            },
          },
        ],
      };
      var calls = 0;
      final client = OllamaClient(
        httpClient: MockClient((request) async {
          calls++;
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data['tools'], [
            {
              'type': 'function',
              'function': {'name': 'f', 'parameters': parameters},
            },
          ]);
          if (calls == 2) {
            expect(data['messages'], [
              {'role': 'user', 'content': 'go'},
              message,
              {
                'role': 'tool',
                'tool_name': 'f',
                'tool_call_id': 'one',
                'content': 'ok',
              },
            ]);
          }
          return http.Response(
            jsonEncode({
              'model': 'm',
              'created_at': '2026-12-25T00:00:00Z',
              'message': message,
              'done': true,
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      const start = ChatRequest(
        model: 'm',
        messages: [ChatMessage.user('go')],
        tools: [tool],
      );
      final result =
          (await client.chat.createStream(request: start).single).message!;
      final next = start.copyWith(
        messages: [
          ...start.messages,
          ChatMessage.fromJson(result.toJson()),
          ChatMessage.tool(
            'ok',
            toolName: result.toolCalls!.single.function!.name,
            toolCallId: result.toolCalls!.single.id,
          ),
        ],
      );
      expect(
        (await client.chat.create(request: next)).message!.toJson(),
        message,
      );
      expect(calls, 2);
    },
  );
}
