---
name: mistralai-dart-chat
description: >-
  Build or migrate Mistral Chat Completions with mistralai_dart in Dart or
  Flutter. Use for ChatCompletionRequest, ChatMessage history, Chat SSE,
  DeltaContent, tool calling, JSON schema extraction and image prompts.
  For client.responses use mistralai-dart-responses.
metadata:
  install-from: package
---

# Complete a Mistral Chat turn

Check `pubspec.yaml`, the lockfile, imports and the resolved community
client's exports. Use its matching README and migration guide, including
the source revision for path or Git dependencies. Preserve the project's
API, deployment and model unless the change is requested.

Start new Chat code with the package Quickstart. For explicit stateless
Responses work use `mistralai-dart-responses`. Legacy Agents and
Conversations have separate resources. No standalone Agents SDK is needed.

- For live previews, read [streaming](references/streaming.md) before
  collecting text. Validate the finish even after the first visible token.
- For local actions, use [tool calling](references/tool-calling.md) to
  validate a whole batch and return a result for each call.
- For a schema or image prompt, see [structured output and vision](references/structured-output-and-vision.md).
- For a requested upgrade, follow [migration](references/migration.md)
  to update typed deltas without changing the route.

## Choose a model before adding options

The Quickstart uses `mistral-small-latest`. The
[Small 4 card](https://docs.mistral.ai/models/mistral-small-4-0-26-03)
lists this rolling alias and a dated ID. An alias can change behavior.
Use an approved version ID for reproducibility and track
[retirements](https://docs.mistral.ai/inference/model-lifecycle).
Check [model features](https://docs.mistral.ai/inference/model-features)
and deployment access for image input, tool calling, reasoning and schema
support. A Dart constructor cannot establish compatibility.

## Keep the actual assistant message

Use a shared server-side `MistralClient`. Its owner closes it after all
calls and streams. A distributed Flutter or web app calls an authenticated
backend. Keep provider secrets off the device and private turns out of logs.

This example expects one complete answer per turn. It sends the original
system and user messages, the first assistant message and the new question
in order. Update durable history only after validation.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<List<String>> garden(MistralClient client, String model) async {
  final history = <ChatMessage>[
    ChatMessage.system('Give short gardening advice.'),
  ];
  Future<String> ask(String question) async {
    final user = ChatMessage.user(question);
    final result = await client.chat.create(
      request: ChatCompletionRequest(
        model: model,
        messages: [...history, user],
      ),
    );
    final choice = result.choices.singleOrNull;
    final reply = choice?.message;
    final text = result.text;
    if (choice == null || choice.finishReason != FinishReason.stop ||
        choice.messages?.isNotEmpty == true || reply == null ||
        reply.hasToolCalls || text == null || text.trim().isEmpty) {
      throw StateError('Expected a complete assistant answer');
    }
    history.addAll([user, reply]);
    return text;
  }

  final plant = await ask('Name a herb for a sunny balcony.');
  final care = await ask('How should I water it?');
  return [plant, care];
}
```

Preserve typed content, including [thinking parts](https://docs.mistral.ai/inference/conversations/reasoning),
and any tool calls when replaying an assistant turn. Never display
reasoning as answer text. Follow the tool protocol before adding another
user message. Trim history only at complete turn boundaries under the
project's data policy.

## Interpret the result

- `ChatChoice.message` is a nullable `AssistantMessage`. `messages` on
  that choice is a separate nullable list of `DeltaContent`. Inspect
  those deltas explicitly or reject that shape as above.
- `result.messages` collects singular messages across alternatives.
  `result.message` uses `choices.first` and can throw on empty choices.
- `text`, `toolCalls` and `finishReason` describe the first choice.
  Text may be null or blank. `allText` joins alternatives. Never treat
  joined alternatives as one answer or execute every alternative's calls.

| FinishReason | Action |
| --- | --- |
| `stop` | Require the expected content and no unresolved tools. |
| `toolCalls` | Check complete calls, authorize them and pair every result. |
| `length` or `modelLength` | Treat as incomplete. Review input, context and output budgets before changing limits. |
| `error` | Fail the turn. Discard partial answers and arguments. |
| `unknown` | Stop and inspect the resolved decoder and provider contract. |
| Absent | Buffered choices default to `unknown`. Stream deltas can have null until a terminal choice arrives. |

An empty choice list provides no completion evidence. Do not infer the
exact exhausted budget from a finish label. Catch around the whole
operation, including stream iteration. For retry counts and exception
types use `mistralai-dart-error-handling`.
