# Validate structured answers and images

Check server and model support before using a format. Ollama currently
excludes Cloud from [structured outputs](https://docs.ollama.com/capabilities/structured-outputs).
Never route private images to a hosted fallback.

`ResponseFormat.json()` requests JSON without specifying its fields.
`ResponseFormat.schema(...)` supplies a JSON schema. Describe the expected
shape in the prompt too. Always parse and enforce application constraints.

```dart
import 'dart:convert';
import 'package:ollama_dart/ollama_dart.dart';

Future<int> countTrees(OllamaClient client, String tag, List<int> image) async {
  const schema = {
    'type': 'object',
    'properties': {'trees': {'type': 'integer'}},
    'required': ['trees'],
    'additionalProperties': false,
  };
  final r = await client.chat.create(
    request: ChatRequest(
      model: tag,
      format: ResponseFormat.schema(schema),
      messages: [
        ChatMessage.user('Count trees. Reply as JSON: {"trees": 2}',
            images: [base64Encode(image)]),
      ],
    ),
  );
  final m = r.message;
  final text = m?.content;
  if (r.done != true || r.doneReason != DoneReason.stop ||
      m?.role != MessageRole.assistant || m?.toolCalls?.isNotEmpty == true ||
      text == null) {
    throw StateError('Incomplete answer');
  }
  final Object? data = jsonDecode(text);
  if (data case {'trees': final int n} when data.length == 1 && n >= 0 && n <= 50) {
    return n;
  }
  throw FormatException('Expected one count from 0 to 50');
}
```

Borrow a client for an approved model supporting both features. Validate
file type and size first. `ChatMessage.user` accepts `List<String>` for
[images](https://docs.ollama.com/capabilities/vision). Encode the file
bytes as plain base64 without a data URL prefix. Do not pass a path or URL.
For streamed JSON, collect all content and validate completion before parsing.

Inspect `(await client.models.show(request: ShowRequest(model: tag))).thinking`
and the model's [thinking controls](https://docs.ollama.com/capabilities/thinking).
Match `values` and `defaultValue` where available. Use
`ThinkValue.enabled(false)` only for a boolean switch,
`ThinkValue.level(ThinkLevel.low)` for a supported level, or
`ThinkValue.string(...)` for a documented custom value. Omit `think`
when uncertain. Keep thinking separate from the JSON.
