---
name: googleai-dart-gemini
description: >-
  Build or migrate Gemini generation in Dart or Flutter using googleai_dart.
  Use for GoogleAIClient interactions, generateContent, SSE streaming,
  multi-turn history, tool calling, structured output and multimodal prompts.
  For bidirectional Live sessions use googleai-dart-live.
metadata:
  install-from: package
---

# Choose the generation surface

| Task in googleai_dart | Start here |
| --- | --- |
| New supported Developer API text turn | `client.interactions.create` on v1 |
| Existing GenerateContent integration or feature requiring it | [GenerateContent](references/generate-content.md) for candidates, parts and history |
| Incremental output, disconnect or long decode | [Streaming and continuation](references/streaming-and-continuation.md) for terminal checks and replay |
| Application function or parallel calls | [Tool calling](references/tool-calling.md) for a bounded result loop |
| JSON extraction or image input | [Structured output and media](references/structured-output-and-media.md) for schema and byte handling |
| Explicit SDK, model, route or version change | [Migration](references/migration.md) for the corresponding checks |
| Duplex audio or barge-in | `googleai-dart-live` |

## Confirm the contract

- Inspect the manifest, imports, lockfile and resolved package source via
  `.dart_tool/package_config.json`. Use `package:googleai_dart/googleai_dart.dart`.
  This community package has no `GenerativeModel`. Keep `firebase_ai`,
  `vertex_ai` and deprecated `google_generative_ai` separate. Only migrate
  on request. Avoid translating Python or JavaScript SDK calls literally.
- Preserve backend, surface, API version, model, credentials, deployment
  and retention. Use `googleai-dart-setup` for routing. Keep privileged
  credentials on a trusted backend, including for Flutter and web.
- Check the resolved version's exports, examples, available tests, changelog
  and migration notes. Main can be ahead of published packages.
  For model support and deprecations, consult an already trusted Gemini
  API Docs MCP server or the [official index](https://ai.google.dev/gemini-api/docs/llms.txt)
  and relevant Markdown. Use public queries only. Verify [Cloud](https://cloud.google.com/vertex-ai/generative-ai/docs/overview)
  separately. Offline, use local sources and `llms.txt` and state what
  remains uncertain. A provider feature may lack a Dart wrapper.

## Continue a stored text turn

The package Quickstart uses `gemini-4-hydrogen` on Developer v1. Verify
availability for the project before adopting it. Keep an existing compatible
model. This native server example owns the client. Pass a shared client to
handlers in a service. Only use stored history with authorization.

```dart
import 'package:googleai_dart/googleai_dart.dart';

String answer(Interaction turn) {
  final text = turn.outputText;
  if (turn.status != InteractionStatus.completed ||
      turn.errors?.isNotEmpty == true || turn.hasFunctionCalls ||
      turn.modelOutputSteps.any((s) => s.error != null) ||
      text == null || text.trim().isEmpty) {
    throw StateError('Expected a complete text answer');
  }
  return text;
}

Future<List<String>> garden(String model) async {
  final client = GoogleAIClient.fromEnvironment(
    interactionsApiVersion: ApiVersion.v1,
  );
  try {
    final first = await client.interactions.create(
      model: model,
      input: const InteractionInput.text('Name a garden.'),
      store: true,
    );
    final name = answer(first);
    if (first.id.trim().isEmpty) throw StateError('Missing stored turn');
    final second = await client.interactions.create(
      model: model,
      previousInteractionId: first.id,
      input: const InteractionInput.text('Explain your choice.'),
      store: true,
    );
    return [name, answer(second)];
  } finally {
    client.close();
  }
}
```

## Keep the right state

- Bind stored IDs to the authorized conversation. Commit history only
  after success. Send the next input with `previousInteractionId` and
  reapply required instructions, tools and settings.
- For stateless turns set `store: false` each time and omit the previous
  ID. Send `InteractionInput.steps` with original `UserInputStep`,
  replayable returned steps in order, results and the next user step.
  Preserve media, `ThoughtStep.signature`, function signatures and call IDs.
  Avoid duplicating echoed input. Never rebuild a conversation from visible
  text alone. Check provider retention separately from stored history.
- `outputText` normally joins text in the last `ModelOutputStep`. For
  combined automatic continuations it collects trailing answer text
  across steps. `text` joins all model text, including earlier commentary.
  Both can be null. Inspect `steps` for typed tools, thoughts, errors and
  media. `hasFunctionCalls` includes prior calls in the returned steps.
- `requiresAction` needs tool handling. `requiresContinuation` is unfinished
  decoding. `queued` and `inProgress` are pending. Reject unknown statuses
  (see `unrecognizedStatus`), `failed`, `incomplete`, `cancelled` and
  `budgetExceeded`. Never parse a partial answer or infer success from text.
- For SSE, listen once, handle `ErrorEvent` and thrown errors, and require
  `InteractionCompletedEvent` with a successful final status. Its steps
  may be empty. Preserve step events while streaming. Treat deltas as
  previews and discard or mark them unfinished on Stop, error or early EOF.
