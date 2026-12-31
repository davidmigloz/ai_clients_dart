import 'package:open_responses/open_responses.dart';
import 'package:test/test.dart';

void main() {
  final request = CreateResponseRequest(
    model: 'm',
    input: ResponseInput.text('x'),
  );
  test(
    'nested response choices may omit names but request choices require them',
    () {
      const raw = {
        'type': 'allowed_tools',
        'mode': 'auto',
        'tools': [
          {'type': 'function'},
        ],
      };
      final response = ResponseResource.fromJson(const {
        'id': 'r',
        'status': 'completed',
        'tool_choice': raw,
      });
      expect(response.toJson()['tool_choice'], raw);
      final choices = response.toolChoice! as ToolChoiceAllowedTools;
      expect(
        choices.tools.single,
        isNot(const SpecificFunctionChoice(name: '')),
      );
      expect(
        request.copyWith(toolChoice: choices).toJson,
        throwsFormatException,
      );
      final named = choices.copyWith(
        tools: const [SpecificFunctionChoice(name: 'f')],
      );
      expect(
        request.copyWith(toolChoice: named).toJson()['tool_choice'],
        named.toJson(),
      );
    },
  );

  test(
    'returned nullable schema and function fields survive streamed responses',
    () {
      const format = {
        'type': 'json_schema',
        'name': 'x',
        'description': null,
        'schema': null,
        'strict': true,
      };
      const wire = {
        'id': 'r',
        'status': 'completed',
        'text': {'format': format},
        'tools': [
          {
            'type': 'function',
            'name': 'f',
            'strict': null,
            'description': null,
            'parameters': null,
          },
        ],
        'reasoning': {'effort': null, 'summary': null},
        'tool_choice': {'type': 'function'},
      };
      final response = ResponseResource.fromJson(wire);
      final schema = response.text!.format! as JsonSchemaFormat;
      expect(schema.hasSchema, isFalse);
      expect(schema.schema, isEmpty);
      expect(
        schema,
        isNot(const JsonSchemaFormat(name: 'x', schema: {}, strict: true)),
      );
      expect(schema, JsonSchemaFormat.fromJson(schema.toJson()));
      final event = StreamingEvent.fromJson({
        'sequence_number': 1,
        'type': 'response.completed',
        'response': wire,
      });
      for (final map in [
        response.copyWith().toJson(),
        event.toJson()['response'] as Map<String, dynamic>,
      ]) {
        for (final key in wire.keys) {
          expect(map[key], wire[key], reason: key);
        }
      }
      expect(
        request.copyWith(text: response.text).toJson,
        throwsFormatException,
      );
      expect(
        request.copyWith(toolChoice: response.toolChoice).toJson,
        throwsFormatException,
      );
      expect(request.copyWith(tools: response.tools).toJson()['tools'], [
        {'type': 'function', 'name': 'f'},
      ]);
      final provider = TextConfig.fromJson({
        'format': Map<String, dynamic>.of(format)
          ..['schema'] = <String, dynamic>{},
      });
      expect(request.copyWith(text: provider).toJson()['text'], {
        'format': {
          'type': 'json_schema',
          'name': 'x',
          'schema': <String, dynamic>{},
          'strict': true,
        },
      });
    },
  );
  test('sparse images retain absent and explicit null URL', () {
    for (final image in <Map<String, dynamic>>[
      {'type': 'input_image'},
      {'type': 'input_image', 'detail': 'auto'},
      {'type': 'input_image', 'image_url': null},
    ]) {
      final value = InputContent.fromJson(image) as InputImageContent;
      expect(value.copyWith().toJson(), image);
      expect(value.toJson(), image);
    }
  });
  test('metadata bounds count Unicode scalars', () {
    final fields = {for (var i = 0; i < 16; i++) '$i': 'x'};
    expect(request.copyWith(metadata: fields).toJson, returnsNormally);
    expect(
      request.copyWith(metadata: {'🙂' * 64: '🙂' * 512}).toJson,
      returnsNormally,
    );
    for (final bad in [
      {'a' * 65: 'b'},
      {'a': 'b' * 513},
      {...fields, 'extra': 'x'},
    ]) {
      expect(request.copyWith(metadata: bad).toJson, throwsFormatException);
    }
  });
  test('validate tool names and call IDs on submission', () {
    for (final name in ['', 'bad name', 'a' * 65, 'name\n', 'a-_1', 'x' * 64]) {
      final expected = name == 'a-_1' || name == 'x' * 64
          ? returnsNormally
          : throwsFormatException;
      expect(
        request.copyWith(tools: [FunctionTool(name: name)]).toJson,
        expected,
      );
      expect(
        request
            .copyWith(
              text: TextConfig(
                format: JsonSchemaFormat(name: name, schema: const {}),
              ),
            )
            .toJson,
        expected,
      );
      final input = ResponseInput.items([
        FunctionCallItem(name: name, callId: 'ok', arguments: '{}'),
      ]);
      expect(request.copyWith(input: input).toJson, expected);
    }
    for (final id in ['', '🙂' * 65]) {
      final input = ResponseInput.items([
        FunctionCallItem(name: 'x', callId: id, arguments: '{}'),
      ]);
      expect(
        CompactResponseRequest(model: 'm', input: input).toJson,
        throwsFormatException,
      );
    }
  });
  test('assistant replay uses input text fields only', () {
    ResponseInput input(OutputContent value) => ResponseInput.items([
      AssistantMessageItem(content: AssistantMessageContent.parts([value])),
    ]);
    const text = OutputTextContent(text: 'x', logprobs: []);
    final result =
        request.copyWith(input: input(text)).toJson()['input'] as List;
    expect((result.first as Map)['content'], [
      {'type': 'output_text', 'text': 'x'},
    ]);
    expect(text.toJson(), contains('logprobs'));
    expect(input(OutputContent.reasoning('x')).toJson, throwsFormatException);
    expect(
      input(
        const OutputTextContent(
          text: 'x',
          annotations: [
            UrlCitation(startIndex: -1, endIndex: 1, title: 'x', url: 'url'),
          ],
        ),
      ).toJson,
      throwsFormatException,
    );
  });
}
