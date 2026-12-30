# Tool calling with Responses

Use a function when the model needs data from your application. If all the
model needs to do is return typed JSON, prefer `TextConfig` with
`JsonSchemaFormat`. To combine both, send the same text schema on each turn,
process calls first, then decode the final checked text.

## Run a bounded loop

This read-only example returns inventory for a known SKU. Pass the server's
shared client and current model. Set `stateless: true` when the server
must not store responses. The loop allows four rounds of tool execution
and one last model request for the answer.

```dart
import 'dart:convert';
import 'package:openai_dart/openai_dart.dart';

String lookup(FunctionCallOutputItemResponse call) {
  if (call.name != 'stock' || call.namespace != null) {
    throw StateError('Unknown tool');
  }
  if (call.status != null && call.status != ItemStatus.completed) {
    throw StateError('Unfinished tool call');
  }
  final args = jsonDecode(call.arguments);
  if (args is! Map<String, dynamic> || args.length != 1 ||
      args['sku'] != 'A1') {
    throw const FormatException('Expected only sku A1');
  }
  return jsonEncode({'sku': 'A1', 'units': 7});
}

Future<String> stockAnswer(
  OpenAIClient client,
  String model, {
  bool stateless = false,
}) async {
  final tools = [
    ResponseTool.function(
      name: 'stock',
      description: 'Read inventory for SKU A1.',
      strict: true,
      parameters: const {
        'type': 'object',
        'properties': {
          'sku': {'type': 'string', 'enum': ['A1']},
        },
        'required': ['sku'],
        'additionalProperties': false,
      },
    ),
  ];
  final question = MessageItem.userText('How many units of A1 are left?');
  final history = [question.toJson()];
  ResponseInput input = ResponseInput.items([question]);
  String? previous;
  const maxRounds = 4;
  for (var round = 0; round <= maxRounds; round++) {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: model,
        instructions: 'Use stock for inventory. Never guess a quantity.',
        input: input,
        tools: tools,
        toolChoice: round == 0 ? ResponseToolChoice.function(name: 'stock') : null,
        store: !stateless,
        previousResponseId: previous,
        include: stateless ? const [Include.reasoningEncryptedContent] : null,
      ),
    );
    if (!response.isComplete) {
      throw StateError('Turn ${response.status}: ${response.incompleteDetails?.reason}');
    }
    final messages = response.output.whereType<MessageOutputItem>();
    if (messages.any((m) =>
        (m.status != null && m.status != ItemStatus.completed) ||
        m.content.any((p) => p is RefusalContent))) {
      throw StateError('Refused or unfinished message');
    }
    final phased = messages.any((m) => m.phase != null);
    final text = messages.where((m) => m.role == MessageRole.assistant &&
        (!phased || m.phase == MessagePhase.finalAnswer))
        .expand((m) => m.content).whereType<OutputTextContent>()
        .map((part) => part.text).join();
    final calls = response.functionCalls;
    if (calls.isEmpty) {
      if (round == 0 || text.isEmpty) throw StateError('Missing lookup or answer');
      return text;
    }
    if (round == maxRounds) break;
    final results = [
      for (final call in calls)
        FunctionCallOutputItem.string(
          callId: call.callId,
          output: lookup(call),
        ),
    ];
    if (stateless) {
      history.addAll(response.output.map((item) => item.toJson()));
      history.addAll(results.map((item) => item.toJson()));
      input = ResponseInput.fromOutputItems(history);
    } else {
      previous = response.id;
      input = ResponseInput.items(results);
    }
  }
  throw StateError('Tool round limit reached');
}
```

## Keep the right history

- **Stored turns.** Use only when your data policy allows storage. Send
  `previousResponseId` plus the new results. Match `call.callId`, never
  the output item's own `id`. Answer every call before requesting the next turn.
- **Stateless turns.** Send `store: false` and omit the previous ID.
  Keep the original user input, replayable output items in order (including
  reasoning), and all results. Use the JSON maps from `toJson()` with
  `ResponseInput.fromOutputItems`. Check provider support for encrypted
  reasoning and item replay. Avoid rebuilding history from `outputText`.

## Guard the tool boundary

Treat names, arguments and tool results as untrusted. Validate the full
argument shape and enforce limits even with `strict: true`. Reject
unknown functions. For real data, check the signed-in user's access to
the requested object. Before any side effect, require the application's
authorization, confirmation and duplicate protection. Never execute arbitrary
commands, URLs or code supplied by the model.

## Stored tool history

Use `ToolHistoryItem.output` for returned tool records with IDs. New
approvals and compaction inputs may lack an ID. Check `approve` for an
explicit denial, and keep `reason` with that decision during replay.
