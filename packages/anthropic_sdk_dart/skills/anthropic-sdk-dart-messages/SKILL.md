---
name: anthropic-sdk-dart-messages
description: >-
  Build and debug Claude Messages with anthropic_sdk_dart in Dart or Flutter.
  Use for MessageCreateRequest, multi-turn history, streaming SSE, tool
  calling, structured output, prompt caching, message batches, adaptive
  thinking or requested migrations of Claude model IDs and Messages code.
metadata:
  install-from: package
---

# Build a Claude Messages turn

Check `pubspec.yaml`, `pubspec.lock` and the resolved community client's
exports. Use the README and migration guide matching the release or source
revision. A checkout can include unreleased changes. Keep the project's
model, provider and API version unless asked to migrate. These coding
instructions are separate from the hosted Skills API (`client.skills`).

Use a shared, server-side `AnthropicClient`. Its owner closes it after the
last request or stream. Distributed Flutter and web apps call their own
authenticated backend. Never embed a provider credential in the app.
See `anthropic-sdk-dart-setup` for configuration.

- For local actions or data lookups, follow [tool calling](references/tool-calling.md)
  to bound execution and pair results.
- For typed JSON answers, use [structured output](references/structured-output.md)
  to validate both the stop and the decoded value.
- For repeated prefixes or offline jobs, read [caching and batches](references/caching-and-batches.md).
- For a requested SDK, API version or model change, follow
  [migration](references/migration.md) before editing call sites.

## Choose a compatible request

For a new Claude API project the package Quickstart uses `claude-sonnet-5-6`.
Confirm [availability](https://platform.claude.com/docs/en/models/overview)
and [model constraints](https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide).
Sonnet 5.6 requires adaptive thinking. Omit `thinking` or use
`ThinkingConfig.adaptive()`. Leave room in `maxTokens` for thinking and
the answer. Default effort is medium. Omit fixed thinking budgets,
sampling controls, assistant prefill and forced tool choice.

## Accept the answer before extending history

For ordinary text, require a completed assistant turn. `message.text`
concatenates text blocks and may be empty or partial. Check `stopReason`
even after HTTP 200. This example handles two turns with one configuration.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<List<String>> twoTurns(AnthropicClient client, String model) async {
  final history = <InputMessage>[];
  Future<String> ask(String question) async {
    final user = InputMessage.user(question);
    final message = await client.messages.create(
      MessageCreateRequest(
        model: model,
        system: SystemPrompt.text('Use short sentences.'),
        maxTokens: 2048,
        messages: [...history, user],
      ),
    );
    switch (message.stopReason) {
      case StopReason.endTurn:
        if (message.role != MessageRole.assistant || message.hasToolUse ||
            message.incompleteContent?.isNotEmpty == true ||
            message.text.trim().isEmpty) {
          throw StateError('Expected a complete text answer');
        }
        history.addAll([user, message.toInputMessage()]);
        return message.text;
      case StopReason.refusal:
        throw StateError('Request refused');
      default:
        throw StateError('Unexpected stop: ${message.stopReason}');
    }
  }

  final name = await ask('Suggest a name for a garden.');
  final reason = await ask('Why did you choose that name?');
  return [name, reason];
}
```

Keep initial instructions in `system` and resend them on each stateless
request. Append to the original history. Preserve the full assistant
turn with `toInputMessage()`, including signed thinking (even empty blocks),
tool calls and block order. Never rebuild it from display text. Leave
earlier messages, system instructions and tools unchanged.

| StopReason | Decision |
| --- | --- |
| `endTurn` | Accept only after checking the expected content. |
| `stopSequence` | Accept only if the intended delimiter and application contract are satisfied. |
| `toolUse` | Validate complete calls. Reply with every result before asking for the answer. |
| `refusal` | Stop. Do not retry automatically or execute tools. |
| `maxTokens` | Treat as truncated. Review budget or use an eligible continuation. |
| `modelContextWindowExceeded` | Review context size. Preserve signed history when reducing input. |
| `pauseTurn` | For ordinary server tools, send the full assistant turn back with the same tools under a round limit. |
| `schemaEnforcementFailed` | Discard output and calls. Review schema and model support. |
| `compaction`, `serverTimeout` | Follow the enabled beta protocol or stop. |
| `unknown` or null | Fail closed. Inspect `stopReasonValue` privately and check version support. |

## Stream one provisional answer

Subscribe once. Feed every event to one accumulator. Ignore replayed text
only for display. Commit history only after this function returns a verified
message. A failed preview must stay visibly unfinished or be discarded.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<Message> previewAnswer(AnthropicClient client, String model,
    String question, Future<void> stop, void Function(String) append) async {
  final events = client.messages.createStream(
    MessageCreateRequest(
      model: model,
      maxTokens: 2048,
      messages: [InputMessage.user(question)],
    ),
    abortTrigger: stop,
  );
  final result = MessageStreamAccumulator();
  await for (final event in events) {
    result.add(event);
    if (event is ErrorEvent) throw MessageStreamFailure(event);
    if (event case ContentBlockDeltaEvent(delta: TextDelta(:final text))
        when event.replayed != true) {
      append(text);
    }
  }
  final message = result.toFinalMessage();
  if (!message.isEndTurn || message.role != MessageRole.assistant ||
      message.hasToolUse || message.incompleteContent?.isNotEmpty == true ||
      message.text.trim().isEmpty) {
    throw StateError('No complete answer: ${message.stopReason}');
  }
  return message;
}
```

Pass a fresh `Completer<void>`'s future from `dart:async`. Complete it once
on Stop, disconnect or disposal. Handle `AbortedException` as cancellation.
Ignore callbacks for disposed screens. Replace the preview with the final
text. Never append the entire answer to already visible deltas.

Catch around iteration. HTTP, transport and decoding failures can throw.
Raw in-band errors arrive as `ErrorEvent`. Plain-text errors can span
multiple lines. Empty non-error data is skipped. Malformed nonempty delta JSON
throws `FormatException`. `textDeltas()`, `collectText()`
and `finalMessage()` throw `MessageStreamFailure` on an error event. A clean
early EOF can leave the text helpers with partial text. `finalMessage()`
and `toFinalMessage()` check the block sequence and require `message_delta`
and `message_stop`. Missing terminal events raise `StateError`. Still check
the stop reason. Use `finalMessage()` alone when no preview is needed.

## Separate retries, continuations and tool rounds

Streaming has no automatic transport retries. For buffered attempts, see
`anthropic-sdk-dart-error-handling`. Do not restart a visible stream blindly.

[Resumable Messages](https://platform.claude.com/docs/en/build-with-claude/resumption)
is a beta. On supported targets `client.messages.createResuming` with
`policy: AutoResume(maxResumes: 2)` can issue two additional billable
continuations for one turn. The SDK adds `resumption-2026-10-08` when
resumption is enabled. Its `onEvent` sees raw events from each response.
Skip `replayed == true` deltas in the UI and use the joined return value.
Recheck its stop reason even after exhausting the policy. Never run
partial JSON, `incompleteContent` or tools from a failed response. Budget
application tool rounds separately from continuations and transport retries.

When the caller explicitly requests a fallback credit retry, follow the
[redemption rules](https://platform.claude.com/docs/en/build-with-claude/fallback-credit/redemption).
Use `fallback-credit-2026-07-01` on both calls. Send the full request
without a fallback chain, enabled resumption or thread continuation.
Automatic helpers skip enabling resumption for this request. A threaded
tool run keeps its original beta set on later turns. A thread handle
uses credit only on the first logical send or stream. Buffered sends
can retry the body on HTTP 429 unless you set `RetryPolicy(maxRetries: 0)`.
Inspect
`message.usage.fallbackCredit?.status` after `finalMessage()`. Never log
a token or run tools from a refused response.

When using `createThread`, select `mcp-client-2026-11-21` from the start
if later messages may include MCP images. A continuation cannot add that
beta. On `ValidationException`, start a new thread with the full history
and compatible flags if the caller permits replay. Never mix MCP versions.
