# Validate structured answers and image prompts

Use `const ResponseFormatJsonObject()` for [JSON mode](https://docs.mistral.ai/inference/conversations/structured-output/json-mode).
Explicitly ask for JSON in a system or user message and describe the
fields. A JSON object alone gives no application schema.

For [schema output](https://docs.mistral.ai/inference/conversations/structured-output/custom),
`ResponseFormatJsonSchema` takes `name` and a `schema` map, plus optional
`description` and `strict`. Check supported keywords on the target model.
Borrow the server client and reject truncation before parsing.

```dart
import 'dart:convert';
import 'package:mistralai_dart/mistralai_dart.dart';

Future<int> quantity(MistralClient client, String model, String label) async {
  final response = await client.chat.create(
    request: ChatCompletionRequest(
      model: model,
      messages: [
        ChatMessage.system('Extract the quantity as JSON with one count field.'),
        ChatMessage.user(label),
      ],
      responseFormat: const ResponseFormatJsonSchema(
        name: 'quantity',
        schema: {
          'type': 'object',
          'properties': {'count': {'type': 'integer'}},
          'required': ['count'],
          'additionalProperties': false,
        },
      ),
    ),
  );
  final text = response.text;
  if (response.choices.length != 1 ||
      response.choices.single.messages?.isNotEmpty == true ||
      response.finishReason != FinishReason.stop ||
      response.hasToolCalls || text == null || text.trim().isEmpty) {
    throw StateError('No complete JSON answer');
  }
  // On the Dart VM count members before duplicate keys collapse.
  var fields = 0;
  final value = jsonDecode(text, reviver: (key, member) {
    if (key is String) fields++;
    return member;
  });
  if (value is Map && fields == 1) {
    final count = value['count'];
    if (count is int && count > 0 && count <= 100) return count;
  }
  throw const FormatException('Expected a count from 1 to 100');
}
```

Handle `FormatException` from decoding or validation without logging the
payload. Check the original source or an authorized lookup before acting.

## Ask about an image

Use a vision-capable Chat model for a visual question. Supply an approved
image URL accessible to the provider. Keep signed URLs out of logs.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

ChatCompletionRequest imageQuestion(String model, String approvedUrl) =>
    ChatCompletionRequest(
      model: model,
      messages: [
        ChatMessage.userMultimodal([
          ContentPart.text('What shape is the plant pot?'),
          ContentPart.imageUrl(approvedUrl),
        ]),
      ],
    );
```

Apply the same Chat finish and content checks. For page Markdown, bounding
boxes or separate tables, use `mistralai-dart-ocr`.
