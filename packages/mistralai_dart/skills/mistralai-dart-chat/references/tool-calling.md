# Run bounded Chat tool rounds

Use [tool calling](https://docs.mistral.ai/inference/conversations/function-calling)
with a borrowed server client. The server supplies a read-only inventory
snapshot scoped to this user. Require a lookup for A1. Allow additional
authorized SKUs. Check every call before returning any data.

```dart
import 'dart:convert';
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> inventory(MistralClient client, String model,
    Map<String, int> authorized) async {
  final tool = Tool.function(
    name: 'stock',
    parameters: const {
      'type': 'object',
      'properties': {'sku': {'type': 'string'}},
      'required': ['sku'],
      'additionalProperties': false,
    },
  );
  final history = <ChatMessage>[ChatMessage.user('Check stock for A1.')];
  final ids = <String>{};
  var checked = false;
  for (var turn = 0; turn < 3; turn++) {
    final result = await client.chat.create(
      request: ChatCompletionRequest(
        model: model, messages: [...history], tools: [tool],
      ),
    );
    final choice = result.choices.single;
    final reply = choice.message;
    if (reply == null || choice.messages?.isNotEmpty == true) {
      throw StateError('Ambiguous turn');
    }
    final calls = reply.toolCalls ?? const <ToolCall>[];
    if (choice.finishReason == FinishReason.stop && calls.isEmpty) {
      final text = result.text;
      if (!checked || text == null || text.trim().isEmpty) {
        throw StateError('Missing lookup or answer');
      }
      return text;
    }
    if (choice.finishReason != FinishReason.toolCalls || turn == 2 ||
        calls.isEmpty || calls.length > 4) {
      throw StateError('Invalid or excessive tool round');
    }
    final batch = <String, String>{};
    for (final call in calls) {
      // On the Dart VM count members before duplicate keys collapse.
      var fields = 0;
      final args = jsonDecode(call.function.arguments, reviver: (key, member) {
        if (key is String) fields++;
        return member;
      });
      if (call.type != 'function' || call.function.name != 'stock' ||
          call.id.trim().isEmpty || !ids.add(call.id) ||
          args is! Map || fields != 1 || args['sku'] is! String ||
          !authorized.containsKey(args['sku'])) {
        throw StateError('Rejected stock call');
      }
      batch[call.id] = args['sku'] as String;
    }
    history.add(reply);
    for (final entry in batch.entries) {
      final count = authorized[entry.value]!;
      checked = checked || entry.value == 'A1';
      history.add(ChatMessage.tool(
        toolCallId: entry.key,
        content: jsonEncode({'count': count}),
      ));
    }
  }
  throw StateError('Turn limit reached');
}
```

Malformed JSON fails the round. Treat model data and tool results as
untrusted. Verify any final structured count against the lookup itself.
Bound total time too. For writes, require approval and durable deduplication
by business operation, including across retries with different call IDs.
Reconcile uncertain outcomes before repeating work.

## Keep tool rounds buffered

`await stream.allToolCalls` collects first-choice deltas without merging.
Parallel choices can reuse a `ToolCall.index`. That index is nullable.
Later chunks can omit IDs and names, decoded as empty strings. Omitted
arguments become `'{}'`, indistinguishable from a genuine fragment.
For example, inserting that default between `{"sk` and `u":"A1"}` breaks
the JSON. Concatenating across choices or calls can change its meaning.
Never execute deltas or guess a merger. Use `client.chat.create` for
these rounds and stream only a separate answer where appropriate.
