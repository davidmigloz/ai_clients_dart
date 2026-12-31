# Tool calling with a trusted server

Use a typed runner for routine tools. Choose a manual loop when you must
inspect the whole turn before dispatch, enforce a custom budget or control
exactly which results go back. Both examples borrow a server client and
read an approved inventory snapshot. The server must authorize access to
A1 for this user before supplying it.

Let Claude choose automatically. Sonnet 5.6 supports auto and none.
Do not force a named tool or require any tool on models that reject
forced choice. Instead, require proof of a successful lookup in application
state. Use the actual inventory value for decisions.

## Run a typed tool

`runTools` registers the definition, replays assistant content and pairs
results. Both examples cap each turn at eight calls. Set `maxIterations`
explicitly. It counts model turns, including the final answer.
The runner can return errors to the model for unknown
tools and failed decoders or callbacks. Reject unexpected calls before
dispatch with `onTurn` when the workflow must fail closed.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<String> checkStock(AnthropicClient client, String model,
    Map<String, int> authorizedStock) async {
  final seen = <String>{};
  var lookedUp = false;
  final stock = RunnableMessageTool<String>(
    definition: const Tool(
      name: 'stock',
      description: 'Read inventory for A1.',
      inputSchema: InputSchema(
        properties: {'sku': {'type': 'string', 'enum': ['A1']}},
        required: ['sku'],
        extra: {'additionalProperties': false},
      ),
      strict: true,
    ),
    decode: (input) {
      if (input.length != 1 || input['sku'] != 'A1') {
        throw const FormatException('Expected only sku A1');
      }
      return 'A1';
    },
    run: (sku, call) {
      final units = authorizedStock[sku];
      if (units == null) throw StateError('Unavailable');
      lookedUp = true;
      return MessageToolResult.text('$units units');
    },
  );
  final result = await client.messages.runTools(
    MessageCreateRequest(
      model: model,
      maxTokens: 2048,
      messages: [InputMessage.user('Use stock. How many units of A1 remain?')],
    ),
    tools: [stock],
    maxIterations: 4,
    onTurn: (turn) {
      if (turn.incompleteContent?.isNotEmpty == true ||
          turn.toolUseBlocks.length > 8 ||
          turn.toolUseBlocks.any((call) => call.name != 'stock' ||
              call.toolsetName != null || !seen.add(call.id))) {
        throw StateError('Unsafe or excessive calls');
      }
    },
    onToolError: (call, error, stack) => throw StateError('Lookup failed'),
  );
  final answer = result.message;
  if (result.iterationLimitReached || !lookedUp || !answer.isEndTurn ||
      answer.hasToolUse || answer.text.trim().isEmpty) {
    throw StateError('No verified stock answer');
  }
  return answer.text;
}
```

## Control every round

This ordinary, non-resumable loop allows two tool rounds and one final
request. Validate the entire set before running any call. On failure,
stop the operation without submitting an incomplete set of results.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<String> manualStock(AnthropicClient client, String model,
    Map<String, int> authorizedStock) async {
  const stock = Tool(
    name: 'stock',
    description: 'Read inventory for A1.',
    inputSchema: InputSchema(
      properties: {'sku': {'type': 'string'}},
      required: ['sku'],
      extra: {'additionalProperties': false},
    ),
  );
  final history = [InputMessage.user('Use stock to check A1 inventory.')];
  final ids = <String>{};
  var lookedUp = false;
  for (var round = 0; round <= 2; round++) {
    final turn = await client.messages.create(MessageCreateRequest(
      model: model,
      maxTokens: 2048,
      messages: [...history],
      tools: [ToolDefinition.custom(stock)],
    ));
    final calls = turn.toolUseBlocks;
    if (turn.role != MessageRole.assistant ||
        turn.incompleteContent?.isNotEmpty == true) {
      throw StateError('Unexpected or incomplete message');
    }
    if (turn.isEndTurn && calls.isEmpty && lookedUp &&
        turn.text.trim().isNotEmpty) {
      return turn.text;
    }
    if (!turn.isToolUse || calls.isEmpty || calls.length > 8 || round == 2) {
      throw StateError('Missing lookup, unsafe stop or exhausted budget');
    }
    final assistant = turn.toInputMessage();
    for (final call in calls) {
      if (call.name != 'stock' || call.toolsetName != null ||
          call.id.isEmpty || RegExp(r'[^a-zA-Z0-9_-]').hasMatch(call.id) ||
          !ids.add(call.id) || call.input.length != 1 ||
          call.input['sku'] != 'A1') {
        throw const FormatException('Invalid stock call');
      }
    }
    final units = authorizedStock['A1'];
    if (units == null) throw StateError('Unavailable');
    lookedUp = true;
    final results = [
      for (final call in calls)
        InputContentBlock.toolResult(
          toolUseId: call.id,
          content: [ToolResultContent.text('$units units')],
        ),
    ];
    history.addAll([assistant, InputMessage.userBlocks(results)]);
  }
  throw StateError('Tool budget exhausted');
}
```

Treat tool input and returned data as untrusted. Never execute partial
streamed JSON. For writes, require authorization and confirmation before
execution. Enforce a durable operation key across requests and reconcile
uncertain outcomes before retrying. Call IDs pair results within history.
A repeated action can have a new ID. Bound calls per turn and total time
as well as iterations.

## Client-side memory

For a completed call to the declared `MemoryTool()`, decode
`MemoryCommand.fromJson(call.input)`. Do not parse a partial stream delta.
Authorize each operation against isolated user storage and reject unknown
commands. The decoder performs no file operations.
