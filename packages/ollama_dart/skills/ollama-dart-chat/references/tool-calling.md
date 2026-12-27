# Pair complete calls with their results

Check [tool calling](https://docs.ollama.com/capabilities/tool-calling)
support for the exact tag. Use buffered rounds for this deterministic
local tool. The caller authorizes this calculation only. Never dispatch
arbitrary names, trust arguments as permission or run partial stream data.

```dart
import 'dart:convert';
import 'package:ollama_dart/ollama_dart.dart';

const twice = ToolDefinition(
  type: ToolType.function,
  function: ToolFunction(
    name: 'doubleInteger',
    description: 'Double a small integer.',
    parameters: {
      'type': 'object',
      'properties': {
        'n': {'type': 'integer', 'minimum': -1000, 'maximum': 1000},
      },
      'required': ['n'],
      'additionalProperties': false,
    },
  ),
);

int doubleInteger(int n) => n * 2;

Future<String> calculate(OllamaClient client, String tag,
    {required bool allowed}) async {
  if (!allowed) throw StateError('Tool unavailable');
  final history = <ChatMessage>[
    const ChatMessage.user('Use doubleInteger for 6 and 9.'),
  ];
  final ids = <String>{};
  for (var round = 0; round < 4; round++) {
    final response = await client.chat.create(
      request: ChatRequest(
        model: tag, messages: [...history], tools: const [twice],
      ),
    );
    final m = response.message;
    if (response.done != true || response.doneReason != DoneReason.stop ||
        m == null || m.role != MessageRole.assistant) {
      throw StateError('Incomplete assistant turn');
    }
    final calls = m.toolCalls ?? const <ToolCall>[];
    final text = m.content ?? '';
    if (calls.isEmpty) {
      if (text.trim().isEmpty) throw StateError('Missing answer');
      return text;
    }
    if (round == 3 || calls.length > 4) throw StateError('Tool budget');
    final inputs = <int>[];
    for (final call in calls) {
      final f = call.function;
      final args = f?.arguments;
      final n = args?['n'];
      if (f?.name != twice.function.name || args?.length != 1 ||
          n is! int || n < -1000 || n > 1000) {
        throw FormatException('Invalid tool call');
      }
      final id = call.id;
      if (id == null ? calls.length > 1 : id.trim().isEmpty || !ids.add(id)) {
        throw StateError('Ambiguous tool results');
      }
      inputs.add(n);
    }
    history.add(ChatMessage.assistant(
      text, thinking: m.thinking, toolCalls: calls,
    ));
    for (var i = 0; i < calls.length; i++) {
      history.add(ChatMessage.tool(
        jsonEncode({'value': doubleInteger(inputs[i])}),
        toolName: twice.function.name,
        toolCallId: calls[i].id,
      ));
    }
  }
  throw StateError('Round limit');
}
```

The caller owns the client. `ToolCall.function` and the argument map can
be absent. Validate the entire batch before computing anything. Preserve
each optional function `index` on replay. It is not a call ID.

This loop supports multiple calls with distinct IDs. For one ID-less
call, use the tool name and order and omit the ID. With repeated calls
to the same function and missing IDs, stop instead of guessing. Never
invent IDs. Keep results in request order and send the same definitions.

For operations with side effects, require separate authorization and
durable deduplication. Reconcile uncertain outcomes before continuing.
Never repeat an action because a later model request failed.
