# Stream an answer or run a function round

Both recipes borrow the server's client. Budget time and handle failures
around the entire operation, including iteration.

## Stream one text task

Pass a fresh `Completer<void>` future as `stop`. Complete it normally on
disconnect, timeout or Stop. Treat `AbortedException` as cancellation.
This example requires consecutive sequence numbers after the first event
as an application safeguard. It accepts one answer plus optional reasoning.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> previewResponse(MistralClient client, String model,
    String question, Future<void> stop, void Function(String) append) async {
  int? last;
  MistralResponse? finalResult;
  await for (final event in client.responses.createStream(
    request: CreateResponseRequest(
      model: model, input: ResponseInput.text(question),
    ),
    abortTrigger: stop,
  )) {
    final n = event.sequenceNumber;
    if (finalResult != null || n == null || (last != null && n != last + 1) ||
        event is UnknownResponseStreamEvent) {
      throw StateError('Unexpected event sequence');
    }
    last = n;
    if (event is ResponseTextDeltaEvent) {
      append(event.delta);
    } else if (event is ResponseCompletedEvent) {
      finalResult = event.response;
    } else if (event is ResponseFailedEvent || event is ResponseIncompleteEvent ||
        event is ResponseStreamErrorEvent) {
      throw StateError('Response failed or incomplete');
    }
  }
  final result = finalResult;
  if (result == null || result.status != 'completed' ||
      result.error != null || result.incompleteDetails != null ||
      result.outputText.trim().isEmpty) {
    throw StateError('Missing complete answer');
  }
  final message = result.output.whereType<ResponseOutputMessage>().single;
  if (message.status != 'completed' ||
      message.content.any((p) => p is! ResponseOutputText) ||
      result.output.any((i) => i is! ResponseOutputMessage &&
          !(i is ResponseReasoningItem &&
              (i.status == null || i.status == 'completed')))) {
    throw StateError('Unexpected answer shape');
  }
  return result.outputText;
}
```

Replace the provisional UI with this result once. A text-done event ends
a part. Require response completion and clean iteration. Discard previews
on early EOF, thrown errors or failed events. Never display reasoning.

An SSE event name other than `message` can supply the payload type.
A conflicting type throws `FormatException`. Malformed ordinary JSON can
vanish in the parser. Known event decoders require integer sequence numbers.
An `error` event with sequence number and message can decode as
`ResponseStreamErrorEvent`. A top-level non-null `error` or named error
without an integer sequence throws `StreamException`. HTTP failures before
events throw separately. There is no automatic stream retry.

## Answer all calls in one buffered round

This lookup permits one batch of up to four calls and one final request.
Use a read-only map scoped to the signed-in user. Restrict the first
output to direct function calls and optional reasoning. Never execute
argument deltas, even if a prefix parses. Validate the entire batch first.

```dart
import 'dart:convert';
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> lookup(MistralClient client, String model,
    Map<String, int> authorized) async {
  const tool = ResponseFunctionTool(
    name: 'stock',
    parameters: {
      'type': 'object',
      'properties': {'sku': {'type': 'string'}},
      'required': ['sku'],
      'additionalProperties': false,
    },
  );
  final history = <ResponseItem>[
    const ResponseInputMessage(
      role: 'user', content: ResponseMessageContent.text('Check stock for A1.'),
    ),
  ];
  Future<MistralResponse> send() async {
    final result = await client.responses.create(
      request: CreateResponseRequest(
        model: model, input: ResponseInput.items([...history]), tools: [tool],
      ),
    );
    if (result.status != 'completed' || result.error != null ||
        result.incompleteDetails != null ||
        result.output.whereType<ResponseReasoningItem>().any(
          (r) => r.status != null && r.status != 'completed',
        )) {
      throw StateError('Unfinished response');
    }
    return result;
  }

  final first = await send();
  final batch = <String, String>{};
  for (final item in first.output) {
    if (item is ResponseReasoningItem) continue;
    if (item is! ResponseFunctionCall || item.name != 'stock' ||
        item.namespace != null || item.isAsync == true ||
        (item.caller != null && item.caller is! ResponseDirectCaller) ||
        (item.status != null && item.status != 'completed') ||
        item.callId.trim().isEmpty || batch.containsKey(item.callId) ||
        batch.length >= 4) {
      throw StateError('Unexpected call');
    }
    // On the Dart VM count members before duplicate keys collapse.
    var fields = 0;
    final args = jsonDecode(item.arguments, reviver: (key, member) {
      if (key is String) fields++;
      return member;
    });
    if (args is! Map || fields != 1 || args['sku'] is! String ||
        !authorized.containsKey(args['sku'])) {
      throw StateError('Rejected arguments');
    }
    batch[item.callId] = args['sku'] as String;
  }
  if (!batch.containsValue('A1')) throw StateError('Missing required call');
  history.addAll(first.output);
  for (final entry in batch.entries) {
    final count = authorized[entry.value]!;
    history.add(ResponseFunctionCallOutput(
      callId: entry.key,
      output: ResponseFunctionOutput.text(jsonEncode({'count': count})),
    ));
  }
  final answer = await send();
  for (final item in answer.output) {
    if (item is ResponseReasoningItem) continue;
    if (item is! ResponseOutputMessage || item.status != 'completed' ||
        item.content.any((p) => p is! ResponseOutputText)) {
      throw StateError('Refusal, extra call or unexpected output');
    }
  }
  if (answer.outputText.trim().isEmpty) throw StateError('Empty answer');
  return answer.outputText;
}
```

`callId` pairs the result. The item's own `id` can be absent or different.
Use verified lookup data for decisions. Treat all generated arguments and
tool data as untrusted. For side effects require authorization, confirmation
and a durable operation key. A repeat can have a new call ID. Reconcile
uncertain work before retrying.
