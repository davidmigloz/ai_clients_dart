import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('constructed custom tools and calls switch variants explicitly', () {
    const definition = ChatCustomToolDefinition(
      name: 'run',
      format: 'grammar',
      grammar: (syntax: 'regex', definition: '[a-z]+'),
    );
    const tool = Tool.custom(definition: definition);
    expect(Tool.fromJson(tool.toJson()), tool);
    expect(
      tool
          .copyWith(function: const FunctionDefinition(name: 'f'))
          .function
          .name,
      'f',
    );
    expect(() => tool.function, throwsStateError);
    const custom = ToolCall.customCall(id: 'c', name: 'run', input: 'ls');
    expect(custom.custom?.input, 'ls');
    expect(
      custom.copyWith(id: 'x').toJson()['custom'],
      custom.toJson()['custom'],
    );
    expect(
      custom
          .copyWith(
            function: const FunctionCall(name: 'f', arguments: '{}'),
          )
          .type,
      'function',
    );
    expect(() => custom.function, throwsStateError);
    expect(
      () => const Tool.custom(
        definition: ChatCustomToolDefinition(name: 'x', format: 'grammar'),
      ).toJson(),
      throwsFormatException,
    );
    expect(
      () => ToolCallDelta.fromJson(const {
        'custom': {'input': 3},
      }),
      throwsFormatException,
    );
  });

  const raw = 'unquoted\n{not JSON}';
  const call = {
    'id': 'c',
    'type': 'custom',
    'custom': {'name': 'exec', 'input': raw},
  };
  const request = <String, dynamic>{
    'model': 'm',
    'messages': [
      {'role': 'user', 'content': 'hello'},
    ],
  };
  test('Chat accepts text and nested custom grammar definitions', () {
    for (final format in [
      null,
      {'type': 'text'},
      for (final syntax in ['regex', 'lark'])
        {
          'type': 'grammar',
          'grammar': {'syntax': syntax, 'definition': raw},
        },
    ]) {
      final spec = {
        'type': 'custom',
        'custom': {
          'name': 'exec',
          'description': 'free-form',
          'format': ?format,
        },
      };
      final parsed = ChatCompletionCreateRequest.fromJson({
        ...request,
        'tools': [spec],
        'tool_choice': const {
          'type': 'custom',
          'custom': {'name': 'exec'},
        },
      });
      expect(parsed.toJson()['tools'], [spec]);
      final tool = parsed.tools!.single;
      expect(tool.copyWith(), Tool.fromJson(spec));
      expect(tool.hashCode, Tool.fromJson(spec).hashCode);
      expect(tool.toString(), isNot(contains(raw)));
    }
  });
  test('assistant custom calls replay raw input', () {
    final parsed = ChatMessage.fromJson(const {
      'role': 'assistant',
      'tool_calls': [call],
    });
    expect(parsed.toJson()['tool_calls'], [call]);
    final a = ToolCall.fromJson(call);
    expect(a, ToolCall.fromJson(call));
    expect(a.hashCode, ToolCall.fromJson(call).hashCode);
    expect(a.toString(), isNot(contains(raw)));
  });
  test('stream keeps custom and function calls separate by index', () {
    final acc = ChatStreamAccumulator();
    for (final calls in [
      [
        {
          'index': 1,
          'id': 'c',
          'type': 'custom',
          'custom': {'name': 'exec', 'input': 'unquoted'},
        },
        {
          'index': 0,
          'id': 'f',
          'type': 'function',
          'function': {'name': 'fn', 'arguments': '{}'},
        },
      ],
      [
        {
          'index': 1,
          'custom': {'input': '\n{not JSON}'},
        },
      ],
    ]) {
      for (final chunk in calls) {
        final delta = ToolCallDelta.fromJson(chunk);
        expect(delta.toJson(), chunk);
        expect(delta.copyWith(), delta);
        expect(delta.hashCode, delta.copyWith().hashCode);
      }
      acc.add(
        ChatStreamEvent.fromJson({
          'id': 'r',
          'created': 1,
          'object': 'chat.completion.chunk',
          'model': 'm',
          'choices': [
            {
              'index': 0,
              'delta': {'role': 'assistant', 'tool_calls': calls},
            },
          ],
        }),
      );
    }
    expect(acc.toolCalls.first.function.argumentsMap, isEmpty);
    expect(acc.toolCalls.last.toJson(), call);
    expect(
      acc.toChatCompletion().choices.single.message.toolCalls!.last.toJson(),
      call,
    );
  });
  test(
    'tool streams resolve placeholders and reject conflicting identities',
    () {
      final acc = ChatStreamAccumulator();
      void add(String id, String name, String input) {
        acc.add(
          ChatStreamEvent.fromJson({
            'id': 'r',
            'created': 1,
            'object': 'chat.completion.chunk',
            'model': 'm',
            'choices': [
              {
                'index': 0,
                'delta': {
                  'role': 'assistant',
                  'tool_calls': [
                    {
                      'index': 0,
                      'type': 'custom',
                      'id': id,
                      'custom': {'name': name, 'input': input},
                    },
                  ],
                },
              },
            ],
          }),
        );
      }

      add('', '', 'x');
      add('a', 'foo', 'y');
      expect(() => add('b', 'foo', 'z'), throwsFormatException);
      expect(() => add('a', 'bar', 'z'), throwsFormatException);
      add('a', '', '!');
      expect(
        acc.toolCalls.single,
        const ToolCall.customCall(id: 'a', name: 'foo', input: 'xy!'),
      );
    },
  );

  test('malformed custom payloads fail at the variant boundary', () {
    for (final custom in [
      null,
      <String, dynamic>{},
      {
        'name': 'x',
        'format': {
          'type': 'grammar',
          'grammar': {'syntax': 'bad', 'definition': 'x'},
        },
      },
    ]) {
      expect(
        () => Tool.fromJson({'type': 'custom', 'custom': custom}),
        throwsFormatException,
      );
    }
    expect(
      () => ToolCall.fromJson(const {
        'type': 'custom',
        'id': 'c',
        'custom': {'name': 'x'},
      }),
      throwsFormatException,
    );
  });
  test(
    'nested response format preserves absent and null strict and omitted schema',
    () {
      for (final strict in [
        <String, dynamic>{},
        {'strict': null},
        {'strict': false},
        {'strict': true},
      ]) {
        final format = {
          'type': 'json_schema',
          'json_schema': {'name': 'x', ...strict},
        };
        final parsed = ChatCompletionCreateRequest.fromJson({
          ...request,
          'response_format': format,
        });
        expect(parsed.toJson()['response_format'], format);
        final value = parsed.responseFormat! as JsonSchemaResponseFormat;
        expect(value.copyWith().toJson(), format);
        expect(value.strict, strict['strict'] ?? false);
        expect(
          value.copyWith(schema: {}, strict: true).toJson()['json_schema'],
          {'name': 'x', 'schema': <String, dynamic>{}, 'strict': true},
        );
      }
      expect(
        const JsonSchemaResponseFormat(name: 'x', schema: {}).strict,
        isTrue,
      );
    },
  );
}
