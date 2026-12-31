# Chat Completions in existing projects

Keep the project's endpoint, model, prompts and options. Check which features
the provider implements. Use `client.chat.completions` throughout a Chat
workflow. Keep Responses types out of Chat requests.

| Task | Responses | Chat Completions |
| --- | --- | --- |
| Request | `CreateResponseRequest` | `ChatCompletionCreateRequest` |
| Text | `response.outputText` | `completion.text` (nullable) |
| Function tool | `ResponseTool.function` | `Tool.function` |
| Tool choice | `ResponseToolChoice` | `ToolChoice` |
| Tool calls | `response.functionCalls` | `completion.allToolCalls` |
| Tool result | `FunctionCallOutputItem` | `ChatMessage.tool` |
| JSON schema | `JsonSchemaFormat` in `TextConfig` | `ResponseFormat.jsonSchema` |
| Refusal | `RefusalContent` items | `completion.refusal` |
| Inline SSE error | `ErrorEvent` | throws `StreamException` |

## Send messages and read structured data

For multi-turn chat, keep a list of messages. Append a verified assistant
message, then the next user message. Use one choice in these examples.
For plain text, omit `responseFormat` and return the checked text directly.

```dart
import 'dart:convert';
import 'package:openai_dart/openai_dart.dart';

Future<String> city(OpenAIClient client, String model, String address) async {
  final completion = await client.chat.completions.create(
    ChatCompletionCreateRequest(
      model: model,
      messages: [
        ChatMessage.system('Extract the city. Return an empty string if unknown.'),
        ChatMessage.user(address),
      ],
      responseFormat: ResponseFormat.jsonSchema(
        name: 'location',
        strict: true,
        schema: const {
          'type': 'object',
          'properties': {'city': {'type': 'string'}},
          'required': ['city'],
          'additionalProperties': false,
        },
      ),
    ),
  );
  final text = completion.text;
  if (completion.refusal != null || text == null ||
      completion.choices.single.finishReason != FinishReason.stop) {
    throw StateError('Expected a complete, accepted answer');
  }
  final data = jsonDecode(text);
  if (data case {'city': String city} when data.length == 1) return city;
  throw const FormatException('Expected only a city string');
}
```

## Stream a single answer

Let HTTP and stream exceptions propagate to the caller. A clean stream
close alone does not establish a successful finish. Use the accumulated
text for preview and replace it only after checking the reason and refusal.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<String> chatStream(
  OpenAIClient client,
  String model,
  String prompt,
  Future<void> stop,
  void Function(String) preview,
) async {
  final events = client.chat.completions.createStream(
    ChatCompletionCreateRequest(model: model, messages: [ChatMessage.user(prompt)]),
    abortTrigger: stop,
  );
  final result = ChatStreamAccumulator();
  await for (final event in events) {
    result.add(event);
    preview(result.content);
  }
  if (result.finishReason != FinishReason.stop || result.refusal.isNotEmpty ||
      result.content.isEmpty) {
    throw StateError('Chat did not finish with usable text');
  }
  return result.content;
}
```

Read provider-specific response fields from `additionalProperties` on a
completion or stream event. Use `message.rawAnnotations` or
`delta.rawAnnotations` when a provider sends annotations outside the usual
array of objects. Keep those fields out of outgoing messages.

## Return tool results

Preserve the assistant call message before sending results. Pair each
`ChatMessage.tool` with the corresponding `call.id`. Reject unknown names
and invalid arguments. Check application permissions before any side effect.

```dart
import 'dart:convert';
import 'package:openai_dart/openai_dart.dart';

Future<String> checkStock(OpenAIClient client, String model) async {
  final messages = [ChatMessage.user('Use stock to check inventory of A1.')];
  final stock = Tool.function(
    name: 'stock',
    strict: true,
    parameters: const {
      'type': 'object',
      'properties': {
        'sku': {'type': 'string', 'enum': ['A1']},
      },
      'required': ['sku'],
      'additionalProperties': false,
    },
  );
  for (var round = 0; round <= 4; round++) {
    final completion = await client.chat.completions.create(
      ChatCompletionCreateRequest(
        model: model,
        messages: messages,
        tools: [stock],
        toolChoice: round == 0 ? ToolChoice.function('stock') : null,
      ),
    );
    final choice = completion.choices.single;
    if (completion.refusal != null) throw StateError('Refused');
    final calls = completion.allToolCalls;
    if (calls.isEmpty) {
      if (round == 0) throw StateError('Missing inventory lookup');
      final text = completion.text;
      if (choice.finishReason != FinishReason.stop || text == null || text.isEmpty) {
        throw StateError('No complete answer');
      }
      return text;
    }
    if (choice.finishReason != FinishReason.toolCalls || round == 4) break;
    messages.add(choice.message);
    for (final call in calls) {
      if (call.custom != null || call.function.name != 'stock') throw StateError('Unknown tool');
      final args = jsonDecode(call.function.arguments);
      if (args is! Map<String, dynamic> || args.length != 1 || args['sku'] != 'A1') {
        throw const FormatException('Invalid stock arguments');
      }
      messages.add(ChatMessage.tool(
        toolCallId: call.id,
        content: jsonEncode({'sku': 'A1', 'units': 7}),
      ));
    }
  }
  throw StateError('Unexpected finish or tool round limit');
}
```

## Multipart message history

Read `parts` before flattening system, developer, tool or assistant messages.
Use the named `.parts` factories for text arrays. An assistant refusal is a
single refusal part. Preserve historical `function_call` records via
`AssistantMessage.functionCall` and `LegacyFunctionMessage`.


## Free-form Chat tools

Use `Tool.custom(definition: ChatCustomToolDefinition(name: 'lookup'))`
and `ToolChoice.custom('lookup')` with a compatible model. In each returned
call, check `call.custom` before reading `call.function`. Custom inputs are
raw strings. Validate the tool name and input against your own allowed
operations. Never execute arbitrary model text. ChatStreamAccumulator
combines fragments by call index when the provider supports custom deltas.

## Prediction and allowed tools

Use `Prediction.content(text)` for a string or `Prediction.parts(parts)`
for a nonempty iterable of TextContentPart values. ToolChoice.allowedTools
accepts auto or required. To disable tools choose ToolChoice.none() instead.
