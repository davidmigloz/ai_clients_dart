# GenerateContent with application history

Use a borrowed client and a bare model ID supported on its backend and
`apiVersion`. Keep `previousInteractionId` and Interactions steps out of
this API. Put the system policy in `systemInstruction`. Use `user` and
`model` roles for conversation turns.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<String> continueChat(GoogleAIClient client, String model,
    List<Content> history, String prompt) async {
  final user = Content.user([TextPart(prompt)]);
  final result = await client.models.generateContent(
    model: model,
    request: GenerateContentRequest(
      contents: [...history, user],
      systemInstruction: const Content(parts: [TextPart('Answer briefly.')]),
    ),
  );
  if (result.promptFeedback?.blockReason != null) {
    throw StateError('Prompt blocked');
  }
  final candidate = result.candidates?.singleOrNull;
  final text = candidate?.text;
  if (candidate == null || candidate.finishReason != FinishReason.stop ||
      candidate.safetyRatings?.any((r) => r.blocked == true) == true ||
      candidate.hasFunctionCalls || text == null || text.trim().isEmpty) {
    throw StateError('Expected one complete text candidate');
  }
  history.addAll([user, candidate.content!]);
  return text;
}
```

Serialize writes per conversation. Preserve the selected content intact,
including thought signatures. Inspect safety ratings and finish reasons
before display. `response.text` can join multiple candidates. Choose one
explicitly if requesting alternatives. `candidate.text` omits thought text.
Process tool calls before committing the turn. Pair `Part.functionResponse`
with the correct name and `id` after the original model parts.

## Stream one candidate

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<String> previewAnswer(GoogleAIClient client, String model,
    String prompt, Future<void> stop, void Function(String) preview) async {
  final buffer = StringBuffer();
  FinishReason? finish;
  await for (final chunk in client.models.streamGenerateContent(
    model: model,
    request: GenerateContentRequest(contents: [Content.text(prompt)]),
    abortTrigger: stop,
  )) {
    if (chunk.promptFeedback?.blockReason != null) {
      throw StateError('Blocked');
    }
    for (final c in chunk.candidates ?? const <Candidate>[]) {
      if ((c.index ?? 0) != 0 || c.hasFunctionCalls || finish != null ||
          c.safetyRatings?.any((r) => r.blocked == true) == true) {
        throw StateError('Unexpected candidate');
      }
      buffer.write(c.text ?? '');
      preview(buffer.toString());
      finish = c.finishReason;
    }
  }
  if (finish != FinishReason.stop || buffer.toString().trim().isEmpty) {
    throw StateError('No complete answer');
  }
  return buffer.toString();
}
```

Allow usage-only chunks. Catch stream failures around iteration, including
`StreamException` on inline errors. Reject EOF without a valid finish,
safety stops and `maxTokens` truncation. For multi-turn use, also retain
all selected parts in order. Never store this preview as the entire history.
Use `cachedContent` only for a compatible model, version, backend and
authorized cache lifetime. Check conflicts with inline tools and instructions.
