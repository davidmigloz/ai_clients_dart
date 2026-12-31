---
name: openai-dart-responses
description: >-
  Build OpenAI text and chat features with openai_dart in Dart or Flutter.
  Use for Responses API, CreateResponseRequest, Chat Completions, streaming
  SSE text, abortTrigger, conversation history, structured output, JSON
  schema, refusals, function calls and tool calling.
metadata:
  install-from: package
---

# Build a response with openai_dart

For mixed Chat tools, check `call.custom` before using `call.function`.
Treat custom input as untrusted text. For Responses tool search replay,
use a known execution mode. See [Chat tools](references/chat-completions.md).

Use `client.responses` for new work. Keep existing Chat Completions code
unless asked to migrate. Use [Chat Completions](references/chat-completions.md)
for providers that only support that API. Check the installed version and use
`openai-dart-setup` to configure a reusable client. Distributed apps must
call their own backend and keep the OpenAI key there.

Preserve the project's model. For a new project, the package Quickstart
uses `gpt-6.2-sol`. Confirm availability in the
[current model guide](https://developers.openai.com/api/docs/guides/latest-model)
and for the target account. A model change must preserve the endpoint,
prompts and parameters. Discuss incompatible settings before changing them.

For adapters that own their JSON mapping, use `responses.createRaw(body)`
or `responses.createStreamRaw(body)`. Omit `stream` from the request map.
Handle inline error events in the raw stream. A block without data is
ignored. An explicitly empty data event throws `FormatException`.
In typed responses, check
`response.createdAt` and `message.id` for null. Inspect `response.rawJson`
to distinguish omitted output from an empty list.

## Handle a complete turn

Check status and refusals **before** using `outputText`. It concatenates
text from all messages, including commentary, and omits refusals. There is
no `response.refusal`. For phased messages select the final answer.
Use `previousResponseId` only when the server can retrieve the prior
response. Repeat any instructions needed on later turns.

```dart
import 'package:openai_dart/openai_dart.dart';

String checkedText(Response response) {
  if (!response.isComplete) {
    throw StateError('Turn ${response.status}: ${response.incompleteDetails?.reason}');
  }
  final messages = response.output.whereType<MessageOutputItem>();
  if (messages.any((m) => m.role != MessageRole.assistant ||
      (m.status != null && m.status != ItemStatus.completed) ||
      m.content.any((p) => p is RefusalContent))) {
    throw StateError('Refused or unfinished message');
  }
  if (response.hasToolCalls) throw StateError('Expected text, got tool calls');
  final phased = messages.any((m) => m.phase != null);
  final text = phased
      ? messages.where((m) => m.phase == MessagePhase.finalAnswer)
          .expand((m) => m.content).whereType<OutputTextContent>()
          .map((part) => part.text).join()
      : response.outputText;
  if (text.isEmpty) throw StateError('Missing answer');
  return text;
}

Future<List<String>> twoTurns(OpenAIClient client, String model) async {
  final first = await client.responses.create(
    CreateResponseRequest(
      model: model,
      input: const ResponseInput.text('Suggest a name for a garden.'),
    ),
  );
  final name = checkedText(first);
  final next = await client.responses.create(
    CreateResponseRequest(
      model: model,
      previousResponseId: first.id,
      input: const ResponseInput.text('Explain your choice.'),
    ),
  );
  return [name, checkedText(next)];
}
```

When a model requests work, follow the bounded loop in
[Tool calling](references/tool-calling.md). It covers both stored turns and
stateless replay. Never treat a call's arguments as authorization.

## Continue a stored conversation

Use `conversation: ConversationParam.id(id)` on `CreateResponseRequest` for a
server-managed conversation. The object form is `ConversationParam.reference(id)`.
Use `conversationParam` to count its input tokens. Omit `previousResponseId`
when using either form. Check `response.conversation?.id` and `response.completedAt`.
Inspect `rawJson` when a future tool, choice or text setting has no typed value.

Use `serverUrl` or `tunnelId`. Connectors via `connectorId` are deprecated for
models released after September 1, 2026. For a trusted remote MCP server use `McpTool.allowedToolsFilter` to restrict
names or read-only hints. Use `approvalFilter` with `McpApprovalFilter` for
per-tool policies or keep global approval enabled. Never treat server hints
as permission. Use `ResponseToolChoice.mcp` to require an MCP call,
`ResponseToolChoice.hosted` for hosted tools such as file search, and
`ResponseToolChoice.webSearch` for web search. Allowed lists require an
auto or required mode. Supply fresh credentials from the backend, review destinations
before replay, and keep tool JSON, history and raw errors private.

For typed Web Search history, check that `WebSearchCallItem.status` is
present and known before replay. Partial calls remain readable. Preserve
provider-specific actions and results only when the target supports them.

Before replaying MCP tool lists, verify that each `input_schema` is an
object and that any non-null `annotations` are objects. Typed replay
omits unknown optional function call statuses.

## Stream previews, then commit a verified answer

`textDeltas()` streams text and `collectText()` joins it. Both filter out
Responses failure events. An SSE `ErrorEvent`, `ResponseFailedEvent` or
`ResponseIncompleteEvent` can leave a perfectly readable **partial** answer.
A `try` block alone cannot detect those events. HTTP failures, transport
errors and cancellation can still throw during iteration.

Listen once. Render deltas as provisional text. Save history only after
a verified completion. Reject an unexpected end even if text arrived.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<String> streamTurn(
  OpenAIClient client,
  String model,
  String prompt,
  Future<void> stop,
  void Function(String) preview,
) async {
  final events = client.responses.createStream(
    CreateResponseRequest(model: model, input: ResponseInput.text(prompt)),
    abortTrigger: stop,
  );
  Response? finalTurn;
  await for (final event in events) {
    switch (event) {
      case OutputTextDeltaEvent(:final delta):
        preview(delta);
      case ResponseCompletedEvent(:final response):
        finalTurn = response;
      case ResponseIncompleteEvent(:final response):
        throw StateError('Incomplete: ${response.incompleteDetails?.reason}');
      case ErrorEvent() || ResponseFailedEvent() || ResponseCancelledEvent():
        throw StateError('Stream failed: ${event.runtimeType}');
      default:
        break;
    }
  }
  final turn = finalTurn;
  if (turn == null || !turn.isComplete || turn.hasToolCalls) {
    throw StateError('No completed text turn');
  }
  final messages = turn.output.whereType<MessageOutputItem>();
  if (messages.any((m) => m.role != MessageRole.assistant ||
      (m.status != null && m.status != ItemStatus.completed) ||
      m.content.any((p) => p is RefusalContent))) {
    throw StateError('Refused or unfinished message');
  }
  final phased = messages.any((m) => m.phase != null);
  final text = messages.where((m) => !phased || m.phase == MessagePhase.finalAnswer)
      .expand((m) => m.content).whereType<OutputTextContent>()
      .map((part) => part.text).join();
  if (text.isEmpty) throw StateError('Empty output');
  return text;
}
```

Create a `Completer<void>` from `dart:async` per request. Pass its `future`
and complete it once on Stop or disposal. Treat `AbortedException` as
cancellation. Mark failed previews unfinished. Replace them on success.

Alternatively, iterate `events.accumulate()`. It reuses one mutable
accumulator. Watch `latestEvent` for `ErrorEvent`, require a final
`isSuccessful` and inspect `response` for refusals. `isComplete` on the
accumulator also covers failed, incomplete and cancelled terminal events.

## Request structured output

Send the schema in `text`. Reject incomplete or refused output before
`jsonDecode`, then validate the decoded shape for the application.

```dart
import 'dart:convert';
import 'package:openai_dart/openai_dart.dart';

Future<String> extractCity(OpenAIClient client, String model, String input) async {
  final response = await client.responses.create(
    CreateResponseRequest(
      model: model,
      input: ResponseInput.text(input),
      instructions: 'Extract the city. Return an empty string if unknown.',
      text: const TextConfig(format: JsonSchemaFormat(
        name: 'location',
        strict: true,
        schema: {
          'type': 'object',
          'properties': {'city': {'type': 'string'}},
          'required': ['city'],
          'additionalProperties': false,
        },
      )),
    ),
  );
  if (!response.isComplete) {
    throw StateError('Incomplete: ${response.incompleteDetails?.reason}');
  }
  final messages = response.output.whereType<MessageOutputItem>();
  if (messages.any((m) => m.role != MessageRole.assistant ||
      (m.status != null && m.status != ItemStatus.completed) ||
      m.content.any((p) => p is RefusalContent))) {
    throw StateError('Refused or unfinished message');
  }
  final phased = messages.any((m) => m.phase != null);
  final text = messages.where((m) => !phased || m.phase == MessagePhase.finalAnswer)
      .expand((m) => m.content).whereType<OutputTextContent>()
      .map((part) => part.text).join();
  if (response.hasToolCalls) throw StateError('Unexpected tool call');
  final data = jsonDecode(text);
  if (data case {'city': String city} when data.length == 1) return city;
  throw const FormatException('Expected only a city string');
}
```

## Avoid retired services

The README dates these retirements in 2026. Avoid Assistants (August 26),
Videos/Sora (September 24), Evals and reusable prompt objects (November 30),
and self-serve fine-tuning (December 15).
