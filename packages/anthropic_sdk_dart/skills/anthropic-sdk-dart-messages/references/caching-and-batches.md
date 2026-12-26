# Reuse a prefix or queue independent work

Both recipes borrow the server's client. Check model and endpoint support
and your retention policy before using either feature.

## Measure prompt caching

Keep the long, trusted handbook and any preceding tool definitions stable.
Put the breakpoint on the last fixed system block and vary only the later
question. Call this function for different questions using the same model
and handbook. Compare the nullable token counters across requests.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<({String answer, int? written, int? read})> askHandbook(
    AnthropicClient client, String model, String handbook, String question) async {
  final message = await client.messages.create(MessageCreateRequest(
    model: model,
    maxTokens: 2048,
    system: SystemPrompt.blocks([
      SystemTextBlock(text: handbook, cacheControl: const CacheControlEphemeral()),
    ]),
    messages: [InputMessage.user(question)],
  ));
  if (message.role != MessageRole.assistant ||
      !message.isEndTurn || message.hasToolUse ||
      message.incompleteContent?.isNotEmpty == true ||
      message.text.trim().isEmpty) {
    throw StateError('No complete answer');
  }
  return (
    answer: message.text,
    written: message.usage.cacheCreationInputTokens,
    read: message.usage.cacheReadInputTokens,
  );
}
```

A breakpoint does not guarantee a hit. Check the model's minimum prefix,
expiry and exact prefix match in the
[prompt caching guide](https://platform.claude.com/docs/en/build-with-claude/prompt-caching).
Keep sensitive content out of metrics.

## Submit once and poll a saved batch

Use [Message Batches](https://platform.claude.com/docs/en/build-with-claude/batch-processing)
for independent jobs that can wait. Persist the returned batch ID before
polling. The caller can resume polling by ID after a timeout. Do not
resubmit the batch. Keep the original unique custom IDs with the job.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<String> submit(AnthropicClient client, String model,
    Map<String, String> questions) async {
  final batch = await client.messages.batches.create(MessageBatchCreateRequest(
    requests: [
      for (final entry in questions.entries)
        BatchRequestItem(
          customId: entry.key,
          params: MessageCreateRequest(
            model: model,
            maxTokens: 2048,
            messages: [InputMessage.user(entry.value)],
          ),
        ),
    ],
  ));
  return batch.id;
}

Future<Map<String, String?>?> poll(AnthropicClient client, String batchId,
    Set<String> expected) async {
  final batches = client.messages.batches;
  for (var attempt = 0; attempt < 5; attempt++) {
    if (attempt > 0) await Future<void>.delayed(const Duration(minutes: 1));
    final batch = await batches.retrieve(batchId);
    if (batch.processingStatus != ProcessingStatus.ended) continue;
    final answers = <String, String?>{};
    await for (final item in batches.results(batchId)) {
      final id = item.customId;
      if (!expected.contains(id) || answers.containsKey(id)) {
        throw StateError('Unexpected or duplicate result');
      }
      answers[id] = switch (item.result) {
        BatchResultSucceeded(:final message)
            when message.role == MessageRole.assistant &&
                message.isEndTurn && !message.hasToolUse &&
                message.incompleteContent?.isNotEmpty != true &&
                message.text.trim().isNotEmpty => message.text,
        BatchResultErrored() || BatchResultCanceled() || BatchResultExpired() => null,
        _ => null,
      };
    }
    if (answers.length != expected.length) throw StateError('Missing results');
    return answers;
  }
  return null;
}
```

Use IDs of 1 to 64 letters (ASCII), digits, underscores or hyphens.
A null map means polling stopped before completion. A null value means
that ID failed, was canceled or expired, returned an unknown result or
lacked an accepted answer. Track those cases separately if retry policy
differs. Match by ID regardless of result order. A transport failure during
download can leave missing items. Reconcile before retrying any work.
