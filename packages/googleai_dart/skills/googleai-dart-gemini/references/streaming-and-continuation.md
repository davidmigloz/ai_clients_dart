# Stream one foreground Interactions answer

This deliberately narrow reader accepts one text output step, optional
thought steps and no tools. The server owns the client. The caller passes
a fresh stop future and replaces provisional UI state only on success.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<String> streamText(GoogleAIClient client, String model, String prompt,
    Future<void> stop, void Function(String) preview) async {
  final buffer = StringBuffer();
  final seen = <int>{};
  final thoughts = <int>{};
  int? output;
  var closed = false;
  Interaction? terminal;
  await for (final event in client.interactions.createStream(
    model: model, input: InteractionInput.text(prompt),
    store: false, abortTrigger: stop,
  )) {
    if (terminal != null) throw StateError('Event after completion');
    switch (event) {
      case ErrorEvent() || UnknownInteractionEvent():
        throw StateError('Failed or unsupported stream');
      case InteractionStatusUpdateEvent(:final status):
        if (event.unrecognizedStatus != null ||
            !{null, InteractionStatus.inProgress, InteractionStatus.completed,
              InteractionStatus.queued}.contains(status)) {
          throw StateError('Unexpected status');
        }
      case StepStartEvent(:final step, :final index):
        if (!seen.add(index)) throw StateError('Repeated step');
        if (step is ThoughtStep) {
          thoughts.add(index);
          continue;
        }
        if (step is! ModelOutputStep || step.error != null || output != null) {
          throw StateError('Unexpected step');
        }
        output = index;
        for (final part in step.content ?? const <InteractionContent>[]) {
          if (part is! TextContent) throw StateError('Expected text');
          buffer.write(part.text);
        }
      case StepDeltaEvent(:final index, :final delta):
        if (thoughts.contains(index)) continue;
        if (index != output) throw StateError('Missing step start');
        if (closed || delta is! TextDelta || delta.text == null) {
          throw StateError('Unexpected delta');
        }
        buffer.write(delta.text);
        preview(buffer.toString());
      case StepStopEvent(:final index):
        if (thoughts.remove(index)) continue;
        if (index != output || closed) throw StateError('Unexpected step stop');
        closed = true;
      case InteractionCompletedEvent(:final interaction):
        terminal = interaction;
      case InteractionCreatedEvent():
        break;
    }
  }
  if (!closed || thoughts.isNotEmpty || terminal == null || terminal.status != InteractionStatus.completed ||
      terminal.errors?.isNotEmpty == true || terminal.hasFunctionCalls ||
      terminal.modelOutputSteps.any((s) => s.error != null) ||
      buffer.toString().trim().isEmpty) {
    throw StateError('Missing or incomplete answer');
  }
  return buffer.toString();
}
```

Catch transport, decoding and SDK errors around the whole iteration.
On Stop, deadline or disconnect complete a `Completer<void>` once. Treat
`AbortedException` as cancellation. Suppress stale callbacks, clear
unfinished previews and never save a cancelled answer. Completing a local
future does not guarantee cancellation of stored background work.

## Pick the next request

- **Replay stored SSE** with `client.interactions.resumeStream(id,
  lastEventId: cursor)`. Save the created interaction ID and each nonempty
  `event.eventId` only after processing it. Restore the corresponding step
  buffers and deduplicate by interaction and event ID. Without a reliable
  cursor reconcile stored state first. Never replay a tool effect.
- **Continue a foreground decode** on `requiresContinuation` with a fresh
  `continuationToken`. Use `create` or `createStream`. For stored state
  set `previousInteractionId` to the issuing hop's ID and omit input.
  For stateless state repeat `store: false` and original input. Preserve
  model, tools, instructions, generation settings and total token budget.
  Checkpoint tokens also arrive on `InteractionStatusUpdateEvent`.
- **Start a new turn** only after successful completion. Supply new input
  and authorized stored ID or replay full stateless history. Omit the token.

## Budget long decoding separately

`automaticContinuation` defaults to false. Check the [long decode guide](https://aistudio.google.com/docs/long-decode)
for model and route limits. The package examples use Developer v1
Interactions and v1beta GenerateContent with increased output budgets.
Automatic mode shares one timeout and abort signal. It can issue many
requests. Three no-progress reconnects are a recovery bound, not a total
hop limit. For a strict cap use manual mode, e.g. four requests total,
reject missing or repeated tokens and fail unfinished at the limit.

Interactions ignores automatic mode for background jobs. Unary merges
steps and usage. Streaming exposes per-hop events, so extend the reader
above to reset step indexes per hop, retain output and require final success.
Use the last cumulative usage per hop. On
`InteractionContinuationInterruptedException` check `partialInteraction`,
`interactionId` and `continuationToken`. Discard output beyond the durable
checkpoint before resuming. Never log the checkpoint.

GenerateContent uses the first candidate's `continuationToken` and
`original.copyWith(continuationToken: token)`. Manual continuation normally
follows `FinishReason.continuation`. Automatic mode can also follow a fresh
token with no finish reason and no prompt feedback. It merges unary results
and clears intermediate continuation finishes when advancing a stream.
Use latest cumulative usage. Don't automatically continue `maxTokens`.
A raised budget needs explicit approval and provider support. Keep the
uncheckpointed suffix provisional. A disconnect after more output can
throw instead of reconnecting. Never infer completion from EOF.
