# Stream one provisional answer

Native Chat and Generate use [NDJSON](https://docs.ollama.com/api/streaming).
The SDK decodes UTF-8 and lines across byte chunks. Never split individual
network buffers or wait for SSE events or `[DONE]`. Follow the provider's
[history guidance](https://docs.ollama.com/capabilities/streaming).

This helper borrows the client. Pass a fresh `Completer<void>`'s future
from `dart:async` per turn. The callback appends only new answer text.
Commit the returned assistant message only after handling any tool calls.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<ChatMessage> preview(OllamaClient client, ChatRequest request,
    Future<void> stop, void Function(String) append) async {
  final text = StringBuffer();
  final thought = StringBuffer();
  final calls = <ToolCall>[];
  final images = <String>[];
  ChatStreamEvent? last;
  await for (final event in client.chat.createStream(
    request: request,
    abortTrigger: stop,
  )) {
    final part = event.message;
    if (part?.role != null && part?.role != MessageRole.assistant) {
      throw StateError('Unexpected role');
    }
    if (part?.content case final delta? when delta.isNotEmpty) {
      text.write(delta);
      append(delta);
    }
    if (part?.thinking case final delta?) thought.write(delta);
    calls.addAll(part?.toolCalls ?? const []);
    images.addAll(part?.images ?? const []);
    last = event;
  }
  if (last?.done != true || last?.doneReason != DoneReason.stop ||
      (text.toString().trim().isEmpty && calls.isEmpty)) {
    throw StateError('Incomplete turn');
  }
  return ChatMessage(
    role: MessageRole.assistant, content: text.toString(),
    images: images.isEmpty ? null : images,
    thinking: thought.isEmpty ? null : thought.toString(),
    toolCalls: calls.isEmpty ? null : calls,
  );
}
```

For tools, require complete, unambiguous calls before execution. Prefer
buffered rounds if a server fragments or repeats calls. Ignore stale UI
callbacks after Stop, a newer turn or disposal. Complete the trigger once
and catch `AbortedException` around the await. Guard the final history
write too. Replace the preview with the accepted answer to avoid duplication.

With a manual `listen`, keep the subscription and await `cancel()` to
stop delivery and signal transport cancellation. Do not expect a final
event or an abort error on a cancelled subscription. Avoid closing the
shared client to stop one turn.

## Handle failures during iteration

- Inline `error` after HTTP 200 raises `StreamException`. Malformed JSON
  and non-object lines can be skipped. Valid objects with invalid field
  types or invalid UTF-8 can still fail. A terminal event cannot prove
  no intermediate data was lost.
- The newer implementation ends at `done: true` and throws
  `StreamException` on clean EOF without it. The published 5.0.0 tag
  already has that exception type but can end silently on truncation.
  Always check the final event. A completed `length` is a separate case.
- The newer `OllamaConfig.timeout` covers startup and gaps between
  nonempty byte chunks. Pausing suspends the idle timer. Resume restarts
  it. Budget overall duration independently. Catch SDK `TimeoutException`.

Use the final event's nullable `promptEvalCount` and `evalCount` for
usage. Cached prompt tokens are included when reported. One chunk can
contain several tokens. [Durations](https://docs.ollama.com/api/chat)
are nanoseconds. For generation tokens per second compute
`evalCount * 1e9 / evalDuration` only with both values and positive duration.
