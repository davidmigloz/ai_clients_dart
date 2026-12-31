/// Chat custom tool definitions and streamed calls, entirely offline.
library;

import 'package:openai_dart/openai_dart.dart';

void main() {
  const definition = ChatCustomToolDefinition(
    name: 'lookup',
    format: 'grammar',
    grammar: (syntax: 'regex', definition: '[A-Z][0-9]'),
  );
  final request = ChatCompletionCreateRequest(
    model: 'example-model',
    messages: [ChatMessage.user('Look up SKU A1')],
    tools: const [Tool.custom(definition: definition)],
    toolChoice: ToolChoice.custom('lookup'),
  );
  final encoded = request.toJson();
  if (encoded['tools'] == null) throw StateError('Missing tools');

  final stream = ChatStreamAccumulator();
  for (final delta in [
    {
      'index': 0,
      'id': 'call_1',
      'type': 'custom',
      'custom': {'name': 'lookup', 'input': 'A'},
    },
    {
      'index': 0,
      'custom': {'input': '1'},
    },
  ]) {
    stream.add(
      ChatStreamEvent.fromJson({
        'id': 'example',
        'object': 'chat.completion.chunk',
        'model': request.model,
        'created': 0,
        'choices': [
          {
            'index': 0,
            'delta': {
              'role': 'assistant',
              'tool_calls': [delta],
            },
          },
        ],
      }),
    );
  }
  final call = stream.toolCalls.single;
  // Validate the name and input before using an application-owned lookup.
  const inventory = {'A1': 42};
  final custom = call.custom;
  if (custom == null ||
      custom.name != definition.name ||
      !inventory.containsKey(custom.input)) {
    throw StateError('Unexpected tool call');
  }
  final result = ChatMessage.tool(
    toolCallId: call.id,
    content: inventory[custom.input]!.toString(),
  );
  // ignore: avoid_print
  print('Offline lookup returned ${result.toJson()['content']}');
}
