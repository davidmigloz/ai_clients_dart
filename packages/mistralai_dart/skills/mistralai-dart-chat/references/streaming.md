# Preview one Chat answer

Borrow the server client. Use one subscription for display and validation.
This text-only recipe accepts choice zero. Empty choice lists can carry
usage. Do not return on the first stop and miss a later error.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> preview(MistralClient client, String model, String question,
    Future<void> stop, void Function(String) append) async {
  final buffer = StringBuffer();
  var finished = false;
  final stream = client.chat.createStream(
    request: ChatCompletionRequest(
      model: model,
      messages: [ChatMessage.user(question)],
    ),
    abortTrigger: stop,
  );
  await for (final chunk in stream) {
    for (final choice in chunk.choices) {
      if (choice.index != 0 || finished || choice.hasToolCalls) {
        throw StateError('Unexpected choice or tool delta');
      }
      final reason = choice.finishReason;
      if (reason != null && reason != FinishReason.stop) {
        throw StateError('Incomplete answer');
      }
      final text = choice.delta.content?.text;
      if (text != null && text.isNotEmpty) {
        buffer.write(text);
        append(text);
      }
      finished = reason == FinishReason.stop;
    }
  }
  if (!finished || buffer.toString().trim().isEmpty) {
    throw StateError('Missing stop or answer');
  }
  return buffer.toString();
}
```

Use a fresh `Completer<void>` from `dart:async` and pass its future.
Complete it normally once on disconnect, timeout, disposal or Stop.
Handle `AbortedException` as cancellation. Ignore stale UI callbacks.
Replace the preview on success. Discard or mark it unfinished on any
failure. Never restart a visible stream automatically.

`MessageContent.text` as an instance getter extracts plain text or joins
only `TextContentPart` entries from `MessagePartsContent`. Keep other
parts separate for replay. This display buffer cannot reconstruct history.
For multiple choices, keep separate state per index and select one turn.
`chunk.text`, `isFinal` and tool getters use only the first choice.
`isFinal` includes unsuccessful reasons. `await stream.text` consumes the
stream and can return partial output on clean early EOF.

HTTP and transport failures throw during iteration. Inline `error` fields
and error events with data can throw `StreamException`. Ordinary malformed
JSON frames can be dropped silently. `[DONE]` closes the parser without a
typed success event. A stop check catches missing completion but cannot
prove every frame arrived. Validate final application data separately.
