# Return application tool results

Provider tools such as Google Search run remotely. Declare an application
function only for actions your code must take. Keep credentials and
authorization on the server. Treat calls and returned data as untrusted.

## Run a bounded stateless lookup

Pass a borrowed client and an inventory snapshot containing only SKUs
this user may read. This recipe requires both lookups, supports parallel
calls in one response and accepts one read per SKU. It allows two batches
and a final request. It rejects ambiguous repeats before acting.

```dart
import 'dart:convert';
import 'package:googleai_dart/googleai_dart.dart';

Future<String> compare(GoogleAIClient client, String model,
    Map<String, int> authorizedStock) async {
  const wanted = {'A1', 'B2'};
  const tools = [
    FunctionTool(
      name: 'stock',
      description: 'Read inventory for one SKU.',
      parameters: {
        'type': 'object',
        'properties': {'sku': {'type': 'string', 'enum': ['A1', 'B2']}},
        'required': ['sku'],
      },
    ),
  ];
  final history = <InteractionStep>[
    const UserInputStep(content: [
      TextContent(text: 'Call stock for A1 and B2 once each. Compare counts.'),
    ]),
  ];
  final ids = <String>{};
  final read = <String>{};
  for (var round = 0; round <= 2; round++) {
    final turn = await client.interactions.create(
      model: model, tools: tools, store: false,
      input: InteractionInput.steps([...history]),
    );
    if (turn.errors?.isNotEmpty == true ||
        turn.modelOutputSteps.any((s) => s.error != null)) {
      throw StateError('Tool turn failed');
    }
    final calls = turn.functionCallSteps;
    if (calls.isEmpty) {
      final text = turn.outputText;
      if (turn.status != InteractionStatus.completed ||
          !read.containsAll(wanted) || text == null || text.trim().isEmpty) {
        throw StateError('Missing lookup or final answer');
      }
      return text;
    }
    if (round == 2 || calls.length > wanted.length ||
        (turn.status != InteractionStatus.requiresAction &&
         turn.status != InteractionStatus.completed)) {
      throw StateError('Unexpected status or tool limit');
    }
    final results = <FunctionResultStep>[];
    for (final call in calls) {
      final sku = call.arguments['sku'];
      if (call.name != 'stock' || call.id.trim().isEmpty || !ids.add(call.id) ||
          call.argumentsFragment != null || call.arguments.length != 1 ||
          sku is! String || !wanted.contains(sku) || !read.add(sku) ||
          !authorizedStock.containsKey(sku)) {
        throw StateError('Invalid, repeated or unauthorized call');
      }
      results.add(FunctionResultStep(
        callId: call.id, name: call.name,
        result: ToolResult.contentList([
          FunctionResultSubcontentText(TextContent(
            text: jsonEncode({'sku': sku, 'units': authorizedStock[sku]}),
          )),
        ]),
      ));
    }
    history.addAll(turn.steps!);
    history.addAll(results);
  }
  throw StateError('Tool budget exhausted');
}
```

Preserve returned steps including signatures. With permitted stored history
send `previousInteractionId: turn.id` and just `InteractionInput.steps(results)`.
Repeat the declarations. Pair each `call.id` with exactly one `callId`.
Inspect calls even when the hop says completed. For structured extraction
validate the final answer against the actual lookup results.

For side effects, validate the entire batch first, check per-object access,
require confirmation where appropriate and persist an idempotency record
across retries. Never execute arbitrary model-provided commands or URLs.
Stop on unknown calls, missing lookups or exhausted budgets.

## Streamed arguments

Only enable `InteractionGenerationConfig.streamFunctionCallArguments` on a
supported Developer v1beta model stream here. Index buffers by interaction,
hop and step index. Start with `FunctionCallStep.argumentsFragment`, then
append `ArgumentsDelta.arguments` in order. A partial call can expose an
empty `arguments` map. Preserve already complete maps separately.
At `StepStopEvent` decode the full JSON object and validate it. Wait for
a successful call-bearing terminal hop before dispatch. Reject gaps, mixed
representations, malformed JSON, duplicate IDs and failed streams. Never
execute from a delta or replay a previously committed effect.
