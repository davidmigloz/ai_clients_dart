# Complete a prompt or migrate an existing call

Use [Generate](https://docs.ollama.com/api/generate) for a single prompt.
Use Chat for roles, history and tool calling. Generate returns `response`.
Neither endpoint manages your conversation. Avoid using deprecated token
`context` fields as portable memory.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<String> finishLine(OllamaClient client, String tag, bool stream) async {
  final request = GenerateRequest(
    model: tag,
    prompt: 'The orchard in spring',
    system: 'Finish the sentence.',
    options: const ModelOptions(numPredict: 80),
  );
  final text = StringBuffer();
  bool? done;
  DoneReason? reason;
  if (stream) {
    await for (final event in client.completions.generateStream(request: request)) {
      text.write(event.response ?? '');
      done = event.done;
      reason = event.doneReason;
    }
  } else {
    final reply = await client.completions.generate(request: request);
    text.write(reply.response ?? '');
    done = reply.done;
    reason = reply.doneReason;
  }
  if (done != true || reason != DoneReason.stop || text.toString().trim().isEmpty) {
    throw StateError('Incomplete completion');
  }
  return text.toString();
}
```

The caller owns the client. Choose one method per turn. The method sets
`stream` on the wire. `raw: true` bypasses prompt templating. Supply the
complete formatted prompt yourself and omit separate system and template
overrides. On compatible targets `numCtx` controls the context window and
`numPredict` limits generation. Check the actual server and model limits.

## Change only the requested layer

Adapted from the package's MIGRATION.md, v0.x to v1.0.0, Chat Completions.
Preserve the user's tag, instructions and conversation.

```diff
-final r = await old.generateChatCompletion(
-  request: GenerateChatCompletionRequest(
+final r = await client.chat.create(
+  request: ChatRequest(
     model: 'llama3.1',
-    messages: [Message(role: MessageRole.user, content: 'Hello!')],
+    messages: [ChatMessage.user('Hello!')],
   ),
 );
```

1. Check the resolved release's migration guide and exports. Review
   intervening changes, including the Dart 3.12 minimum from v3. Refresh
   package skills after a dependency upgrade.
2. Keep server changes and model replacements separate. Recheck capability,
   locality and context before any requested replacement.
3. Compare saved JSON fixtures with actual mock request bytes. For example,
   newer native encoding sends a single `options.stop` string as an array
   even when `toJson()` preserves a scalar. Verify paths, stream flags,
   history, tool pairing, cancellation and early EOF before rollout.
