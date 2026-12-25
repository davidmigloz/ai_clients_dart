import 'dart:convert';

import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

GoogleAIClient _client(
  MockClientHandler handler, {
  ApiVersion version = ApiVersion.v1beta,
}) {
  final transport = MockClient(handler);
  final client = GoogleAIClient(
    config: GoogleAIConfig(interactionsApiVersion: version),
    httpClient: transport,
  );
  addTearDown(transport.close);
  addTearDown(client.close);
  return client;
}

void main() {
  const input = InteractionInput.steps([
    SystemInputStep(
      content: [TextContent(text: 'Use French')],
      addedTools: [FunctionTool(name: 'read')],
      removedTools: [],
    ),
    UserInputStep(content: [TextContent(text: 'Hello')]),
  ]);
  const system = {
    'type': 'system_input',
    'content': [
      {'type': 'text', 'text': 'Use French'},
    ],
    'added_tools': [
      {'type': 'function', 'name': 'read'},
    ],
    'removed_tools': <Object>[],
  };
  const citation = {
    'type': 'url_citation',
    'url': 'https://example.test/',
    'title': 'Photo',
    'image_url': 'https://example.test/photo.png',
  };
  const future = {'type': 'later', 'more': true};
  const delta = {
    'type': 'image_annotation_delta',
    'annotations': [citation, future],
  };
  test(
    'system step and per-turn policy on unary create and stored replay',
    () async {
      final client = _client((r) async {
        expect(r.headers['api-revision'], '2026-05-20');
        if (r.method == 'POST') {
          expect(r.url.path, '/v1beta/interactions');
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          expect(body['input'], [
            system,
            {
              'type': 'user_input',
              'content': [
                {'type': 'text', 'text': 'Hello'},
              ],
            },
          ]);
          expect(body['cache_control'], {'mode': 'off'});
          expect(body['previous_interaction_id'], 'previous');
        } else {
          expect(r.method, 'GET');
          expect(r.url.path, '/v1beta/interactions/result');
        }
        return http.Response(
          jsonEncode({
            'id': 'result',
            'status': 'completed',
            'steps': [system],
            'cache_control': {'mode': 'off'},
          }),
          200,
        );
      });
      final created = await client.interactions.create(
        model: 'gemini-helium',
        input: input,
        previousInteractionId: 'previous',
        cacheControl: InteractionCacheControl.off,
      );
      for (final result in [created, await client.interactions.get('result')]) {
        expect(result.toJson(), isNot(contains('cache_control')));
        final step = result.steps!.single as SystemInputStep;
        expect(step.copyWith().toJson(), system);
        expect(
          step.copyWith(addedTools: null).toJson(),
          isNot(contains('added_tools')),
        );
      }
      expect(
        () => SystemInputStep.fromJson({'type': 'user_input'}),
        throwsFormatException,
      );
    },
  );
  test(
    'stable cache writes and beta-only system steps stay separate',
    () async {
      var calls = 0;
      final client = _client((r) async {
        calls++;
        expect(r.url.path, '/v1/interactions');
        expect(r.headers['api-revision'], isNull);
        expect((jsonDecode(r.body) as Map)['cache_control'], {'mode': 'off'});
        return http.Response('{"id":"a","status":"completed"}', 200);
      }, version: ApiVersion.v1);
      await client.interactions.create(
        model: 'gemini-helium',
        input: const InteractionInput.text('Hello'),
        cacheControl: InteractionCacheControl.off,
      );
      await expectLater(
        client.interactions.create(model: 'm', input: input),
        throwsUnsupportedError,
      );
      await expectLater(
        client.interactions.create(
          model: 'm',
          responseFormat: const InteractionResponseFormatConfig.single(
            InteractionImageResponseFormat(
              background: InteractionImageBackground.transparent,
              mimeType: InteractionImageResponseFormatMimeType.imageJpeg,
            ),
          ),
        ),
        throwsArgumentError,
      );
      expect(calls, 1);
      final params = CreateModelInteractionParams.fromJson({
        'model': 'm',
        'cache_control': 'off',
        'stream': false,
      });
      expect(params.toJson()['cache_control'], {'mode': 'off'});
      expect(params.cacheControl!.copyWith().mode, 'off');
      expect(params.toJson()['stream'], isFalse);
      expect(
        const CreateModelInteractionParams(model: 'm').toJson(),
        isNot(contains('stream')),
      );
      expect(
        () => params.cacheControl!.copyWith(mode: 'unknown'),
        throwsFormatException,
      );
      expect(
        () => InteractionCacheControl.fromJson('on'),
        throwsFormatException,
      );
    },
  );
  test('Cloud beta1 accepts system steps and completed tool history', () async {
    final transport = MockClient((r) async {
      expect(r.url.path, '/v1beta1/projects/p/locations/global/interactions');
      expect(((jsonDecode(r.body) as Map)['input'] as List)[2], system);
      return http.Response('{"id":"a","status":"completed"}', 200);
    });
    final client = GoogleAIClient(
      config: GoogleAIConfig.vertexAI(
        projectId: 'p',
        location: 'global',
        interactionsApiVersion: ApiVersion.v1beta1,
        authProvider: const NoAuthProvider(),
      ),
      httpClient: transport,
    );
    addTearDown(transport.close);
    addTearDown(client.close);
    await client.interactions.create(
      model: 'm',
      store: false,
      input: InteractionInput.steps([
        const FunctionResultStep(callId: 'a', result: ToolResult.text('ok')),
        const ModelOutputStep(content: [TextContent(text: 'OK')]),
        ...(input as StepListInput).steps,
      ]),
    );
  });
  test(
    'invalid system writes stop before transport for both request modes',
    () async {
      final client = _client((r) async => fail('Unexpected transport'));
      const user = UserInputStep(content: [TextContent(text: 'hi')]);
      const update = SystemInputStep(content: [TextContent(text: 'hello')]);
      const result = FunctionResultStep(
        callId: 'a',
        result: ToolResult.text('ok'),
      );
      for (final steps in const <List<InteractionStep>>[
        [update],
        [user, update, user],
        [update, update, user],
        [SystemInputStep(), user],
        [
          SystemInputStep(content: [ImageContent(data: 'AA==')]),
          user,
        ],
        [
          SystemInputStep(
            addedTools: [McpServerTool(url: 'https://example.test')],
          ),
          user,
        ],
        [result, update, user],
        [update, user, result],
      ]) {
        final invalid = InteractionInput.steps(steps);
        await expectLater(
          client.interactions.create(model: 'm', input: invalid),
          throwsArgumentError,
        );
        await expectLater(
          client.interactions
              .createStream(model: 'm', input: invalid)
              .drain<void>(),
          throwsArgumentError,
        );
      }
      await expectLater(
        client.interactions.createWithAgent(agent: 'a', input: input),
        throwsUnsupportedError,
      );
      await expectLater(
        client.interactions.create(
          model: 'm',
          generationConfig: const InteractionGenerationConfig(
            streamFunctionCallArguments: true,
          ),
        ),
        throwsUnsupportedError,
      );
    },
  );
  test('image roles, annotation deltas, media options and future variants', () {
    const image = {
      'type': 'image',
      'data': 'AA==',
      'annotations': [
        {'type': 'image_metadata', 'reference_type': 'mask'},
        citation,
        future,
      ],
    };
    final content = InteractionContent.fromJson(image) as ImageContent;
    expect(
      (content.annotations!.first as InteractionImageMetadata).referenceType,
      InteractionImageReferenceType.mask,
    );
    expect(
      (content.annotations![1] as ImageUrlCitation).imageUrl,
      citation['image_url'],
    );
    expect(content.annotations!.last, isA<UnknownImageAnnotation>());
    expect(content.copyWith().toJson(), image);
    expect(content.copyWith(annotations: null).annotations, isNull);
    expect(FunctionResultSubcontent.fromJson(image).toJson(), image);
    expect(() => ImageAnnotation.fromJson({}), throwsFormatException);
    expect(
      () => InteractionImageMetadata.fromJson(citation),
      throwsFormatException,
    );
    expect(() => ImageUrlCitation.fromJson(future), throwsFormatException);
    expect(
      () => ImageAnnotationDelta.fromJson(citation),
      throwsFormatException,
    );
    expect(UrlCitation.fromJson(citation).copyWith().toJson(), citation);
    expect(
      WordInfo.fromJson({'language_code': 'de'}).copyWith().languageCode,
      'de',
    );
    expect(const InteractionVideoProcessing.auto().toJson(), 'auto');
    expect(InteractionVideoProcessing.fromJson('auto').toJson(), 'auto');
    const format = {
      'type': 'image',
      'background': 'transparent',
      'mime_type': 'image/png',
      'image_size': '8K',
    };
    final response =
        InteractionResponseFormat.fromJson(format)
            as InteractionImageResponseFormat;
    expect(response.imageSize, InteractionImageResponseFormatSize.size8k);
    expect(response.mimeType, InteractionImageResponseFormatMimeType.imagePng);
    expect(response.copyWith().toJson(), format);
    expect(response.copyWith(background: null).background, isNull);
    const config = InteractionImageConfig(
      task: InteractionImageTask.svgLayering,
    );
    expect(
      InteractionImageConfig.fromJson(config.toJson()).copyWith().toJson(),
      {'task': 'svg_layering'},
    );
    const tool = {
      'type': 'mcp_server',
      'url': 'https://example.test',
      'credential': 'saved',
    };
    final mcp = McpServerTool.fromJson(tool);
    expect(mcp.copyWith().toJson(), tool);
    expect(mcp.copyWith(credential: null).credential, isNull);
    expect(
      AgentTemplate.fromJson({
        'tools': [tool],
      }).tools!.single.toJson(),
      tool,
    );
  });
  test(
    'streamed fragments and image annotations retain event and index',
    () async {
      final client = _client((r) async {
        expect(r.headers['api-revision'], '2026-05-20');
        expect(r.headers['accept'], 'text/event-stream');
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        expect(body['stream'], true);
        expect(body['cache_control'], {'mode': 'off'});
        expect(body['generation_config'], {
          'stream_function_call_arguments': true,
        });
        final events = [
          for (final text in ['{"x":', '1}'])
            {
              'event_type': 'step.delta',
              'index': 1,
              'delta': {'type': 'arguments_delta', 'arguments': text},
            },
          {'event_type': 'step.delta', 'index': 2, 'delta': delta},
        ];
        return http.Response(
          events.map((e) => 'data: ${jsonEncode(e)}\n\n').join(),
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      final events = await client.interactions
          .createStream(
            model: 'gemini-helium',
            input: input,
            previousInteractionId: 'previous',
            cacheControl: InteractionCacheControl.off,
            generationConfig: const InteractionGenerationConfig(
              streamFunctionCallArguments: true,
            ),
          )
          .toList();
      expect(events, hasLength(3));
      expect(
        events
            .take(2)
            .map(
              (e) => ((e as StepDeltaEvent).delta as ArgumentsDelta).arguments,
            )
            .join(),
        '{"x":1}',
      );
      final last = events.last as StepDeltaEvent;
      expect(last.index, 2);
      final annotation = last.delta as ImageAnnotationDelta;
      expect(annotation.annotations!.last, isA<UnknownImageAnnotation>());
      expect(annotation.copyWith().toJson(), delta);
    },
  );
}
