---
name: mistralai-dart-responses
description: >-
  Build stateless Mistral Responses with mistralai_dart in Dart or Flutter.
  Use for client.responses, CreateResponseRequest, ResponseInput, manual
  history replay, function outputs, counting input tokens or typed
  Responses streams. Route ChatCompletionRequest to mistralai-dart-chat.
metadata:
  install-from: package
---

# Continue a stateless Mistral response

Use this route for an explicit [Mistral Responses](https://docs.mistral.ai/inference/conversations/responses)
task. Check the project's imports, `pubspec.yaml`, lockfile and resolved
community package exports. Use the README matching that revision.
Preserve existing Chat, legacy Agents or Conversations code unless asked
to move it. Each has its own request and history types.

Use a server client with an approved model. Its owner closes it when all
work finishes. Keep credentials off distributed clients. Confirm that
sending earlier inputs and output items again is allowed. Stateless
history describes continuation mechanics. Check retention terms separately.

## Check the whole result before replay

`MistralResponse.outputText` joins output text parts of output messages.
It can omit refusals, reasoning, function calls and unknown items. HTTP
success and nonempty text alone are insufficient. This text task accepts
completed messages and optional reasoning items. It stops on mixed refusals
or calls instead of silently carrying an unresolved action forward.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> followUp(MistralClient client, String model) async {
  Future<MistralResponse> ask(ResponseInput input) async {
    final result = await client.responses.create(
      request: CreateResponseRequest(model: model, input: input),
    );
    if (result.status != 'completed' || result.error != null ||
        result.incompleteDetails != null || result.outputText.trim().isEmpty) {
      throw StateError('No complete answer');
    }
    for (final item in result.output) {
      if (item is ResponseReasoningItem &&
          (item.status == null || item.status == 'completed')) {
        continue;
      }
      if (item is! ResponseOutputMessage || item.status != 'completed' ||
          item.content.any((part) => part is! ResponseOutputText)) {
        throw StateError('Unexpected output item');
      }
    }
    return result;
  }

  const question = 'Suggest a spring vegetable.';
  final first = await ask(const ResponseInput.text(question));
  final next = await ask(ResponseInput.items([
    const ResponseInputMessage(
      role: 'user',
      content: ResponseMessageContent.text(question),
    ),
    ...first.output,
    const ResponseInputMessage(
      role: 'user',
      content: ResponseMessageContent.text('When should I sow it?'),
    ),
  ]));
  return next.outputText;
}
```

Keep the original typed items for multimodal inputs. Resend earlier
inputs, all accepted outputs in order, matching function results if any,
then the next user message. Repeat applicable instructions, model, tools
and settings on each request. Preserve reasoning items for replay without
showing them as answer text.

For streaming previews or an authorized lookup, read
[streaming and tools](references/streaming-and-tools.md) before consuming
events or answering function calls. Only execute complete validated
arguments. Pair outputs by `callId` and cap rounds and total calls.

## Check the request budget

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<int> count(MistralClient client, String model, ResponseInput input) async {
  final result = await client.responses.countInputTokens(
    request: CountResponseInputTokensRequest(model: model, input: input),
  );
  return result.inputTokens;
}
```

Counting sends the input to the service. Include the same relevant
history, instructions and tools in the count. Reserve output space and
handle oversize inputs explicitly. Never cut a call away from its result.

## Avoid unsupported continuation options

`CreateResponseRequest` serializes `background: false` and
`truncation: disabled`. Use the typed fields. The resource rejects
non-null `conversation`, `previous_response_id`, `prompt` and `moderation`,
and non-null values other than `false` for `store` or `0` for
`top_logprobs`. These checks also apply to counting.
Do not copy options from OpenAI into `extra`.
A response field such as `previousResponseId` does not enable stored history.

On failure inspect status, error and incomplete details privately. Never
log raw items, private inputs or errors. Do not replay a failed stream
or repeat an uncertain action automatically.
