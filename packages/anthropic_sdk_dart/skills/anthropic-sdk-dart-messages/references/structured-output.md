# Extract one typed answer

Use [structured output](https://platform.claude.com/docs/en/build-with-claude/structured-outputs)
for the answer's shape. Use tool calling to request work from your program.
Strict tool use constrains tool names and inputs. It cannot prove permission,
that the lookup ran or that the final answer is true.

## Parse buffered or streamed Messages

Borrow the server's client. Use a schema supported by the selected model.
Declare all required properties and close the object with
`additionalProperties: false`. Check ranges and business rules in Dart.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<int> extractCount(AnthropicClient client, String model, String label,
    {required bool stream}) async {
  final output = StructuredOutput<int>(
    schema: {
      'type': 'object',
      'properties': {'units': {'type': 'integer'}},
      'required': ['units'],
      'additionalProperties': false,
    },
    decode: (json) {
      if (json case {'units': final int units}
          when json.length == 1 && units >= 0 && units <= 10000) {
        return units;
      }
      throw const FormatException('Expected a valid unit count');
    },
  );
  final request = MessageCreateRequest(
    model: model,
    maxTokens: 2048,
    messages: [InputMessage.user('Extract the unit count. Use -1 if absent.\n$label')],
  );
  final result = stream
      ? await client.messages.parseStream(request, output: output).finalParsedMessage()
      : await client.messages.parse(request, output: output);
  final message = result.message;
  final units = result.parsedOutput;
  if (message.role != MessageRole.assistant ||
      message.stopReason != StopReason.endTurn || message.hasToolUse ||
      message.incompleteContent?.isNotEmpty == true ||
      result.parsedTextBlocks.length != 1 || units == null) {
    throw StateError('No accepted count: ${message.stopReason}');
  }
  return units;
}
```

`parse` and `parseStream` supply `output_config.format` using
`JsonOutputFormat`. Keep other `OutputConfig` settings such as effort.
Supplying a second format triggers `ValidationException`. Consume the
stream once. Use `finalParsedMessage(onEvent: ...)` to observe events.

- `StructuredOutput.parseMessage` runs `jsonDecode` then your decoder on
  **each text block** only for `endTurn` or `stopSequence`. Keep it pure.
  Even a custom stop may cut JSON short. This recipe accepts only `endTurn`.
- `parsedOutput` returns the first non-null value. Inspect
  `parsedTextBlocks` by block index if multiple values are expected.
  No text, all-null results or a different stop can leave no parsed value.
- Invalid JSON and decoder errors throw `StructuredOutputParseException`
  with `blockIndex` and `cause`. Avoid logging its message payload or cause.
  A failed stream can throw `MessageStreamFailure` or `StateError` before
  parsing, including a missing terminal reason.
- Stop on refusal. Reject token or context truncation. For
  `StopReason.schemaEnforcementFailed` discard the answer and any calls.
  For `toolUse` validate all calls, preserve the assistant and pair results
  before continuing. Never parse a tool's input as the final answer.

To combine both features, pass `OutputConfig(format: output.format)`
on the request to `runTools`. After verifying the required lookup, budget
and final stop, use `output.parseMessage(result.message)` and compare
the decoded values with the authorized tool results. Never accept a
plausible guess in place of a lookup.
