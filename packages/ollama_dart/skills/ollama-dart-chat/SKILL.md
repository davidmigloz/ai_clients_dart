---
name: ollama-dart-chat
description: >-
  Build native Ollama chat and text generation in Dart or Flutter with
  ollama_dart. Use for ChatRequest, caller-managed history, NDJSON
  previews and cancellation, thinking, tool calling, structured JSON,
  vision, GenerateRequest or requested migrations of legacy Dart calls.
metadata:
  install-from: package
---

# Build a native Ollama turn

Check the resolved `ollama_dart` package in `pubspec.lock` and its public
exports. Use the README and migration guide matching the release or source
revision. Check the target daemon version and exact model tag or digest
independently. The 5.0.0 checkout includes unreleased stream checks.

Use `client.chat.create` for a list of messages. For a single prompt use
`client.completions.generate`. Keep existing compatibility clients and
wrappers unless asked to migrate. These examples use native `/api` routes.

- For a Flutter preview or Stop button, read [streaming](references/streaming.md)
  before wiring the listener.
- For multiple calls, missing IDs and result pairing, use
  [tool calling](references/tool-calling.md).
- For JSON validation, thinking controls or images, read
  [structured output and vision](references/structured-output-and-vision.md).
- For prompt completion or an explicit upgrade, see
  [Generate and migration](references/generate-and-migration.md).

Newer revisions accept `abortTrigger` on buffered chat and generation too.
Use `ChatMessage.user` for user input. Newer clients expose
`ChatMessage.developer` for trusted application instructions. Verify the
renderer first. Flint keeps this role distinct, Inkling2 maps it to
system and other models may ignore it. Update exhaustive role switches.
When importing history, validate roles first. Known mixed-case names now
decode to their native roles. Unknown request roles still become user.
Preserve the complete assistant message, including any returned images.

## Select a model before sending input

Use `client.models.list()` and `client.models.show(request: ...)` on the
intended daemon. Pass an available, approved chat tag as `tag` below.
The README's `gpt-oss` is an example. Check tools, vision and thinking
separately. Never pull a model or change providers as a silent fix.

For local-only work, establish where the app, server and inference run.
Even a loopback daemon can forward a cloud model. Check aliases and proxy
policy. If uncertain, stop before transmitting history. Never send private
inputs to a hosted fallback. Keep credentials outside distributed apps.
See `ollama-dart-setup` for routing.

## Extend history only after accepting the turn

This text-only helper borrows a reusable client. Its owner closes it after
all calls finish. Keep history separate per user and conversation.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<List<ChatMessage>> twoTurns(OllamaClient client, String tag) async {
  final history = <ChatMessage>[
    const ChatMessage.system('Give short answers.'),
  ];

  Future<void> ask(String question) async {
    final user = ChatMessage.user(question);
    final reply = await client.chat.create(
      request: ChatRequest(model: tag, messages: [...history, user]),
    );
    final message = reply.message;
    final text = message?.content;
    if (reply.done != true || reply.doneReason != DoneReason.stop ||
        message == null || message.role != MessageRole.assistant ||
        message.images?.isNotEmpty == true || message.toolCalls?.isNotEmpty == true ||
        text == null || text.trim().isEmpty) {
      throw StateError('Expected a complete text answer');
    }
    history.addAll([
      user,
      ChatMessage.assistant(text, thinking: message.thinking),
    ]);
  }

  await ask('Name a deciduous tree.');
  await ask('What shape are its leaves?');
  return history;
}
```

`ChatResponseMessage` has nullable fields. Build an input `ChatMessage`
for the next request. Preserve content, thinking and any tool calls as
one assistant turn. A tool-only turn can have empty content. Append all
matching results before continuing. Show only answer text to the user.
Never log prompts, thinking, raw responses or tool arguments.

## Decide whether to commit

Check `done == true` first. Then inspect `doneReason` and the expected
output. A successful HTTP status alone is insufficient.

| Reason | Decision |
| --- | --- |
| `DoneReason.stop` | Validate the answer or complete tool calls before use. |
| `DoneReason.length` | Mark as truncated. Review context and output budgets. Never execute partial calls. |
| `DoneReason.load` or `DoneReason.unload` | Model residency event. Keep it out of history. |
| `null` | Missing or unrecognized reason. Check compatibility before accepting. |

For a stream, subscribe once. Accumulate content, thinking and tool calls
separately. Treat visible output as provisional until iteration succeeds
and the final event passes these checks. On cancellation, transport failure,
inline error or early EOF, discard or mark the preview incomplete. Never
blindly replay a visible response. See `ollama-dart-error-handling`.

Send the required history on each request. Preserve system instructions
and tool exchanges together when reducing history for the context window.
Use synthetic fixtures to check the second request, especially message
order, role, thinking, tool names and IDs.
