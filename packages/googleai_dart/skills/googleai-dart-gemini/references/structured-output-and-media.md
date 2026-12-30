# Extract one validated value

Use a borrowed client configured for a model supporting Developer v1
Interactions and JSON Schema. Check the provider's schema subset. Validate
status, step errors and tool requests before decoding. Treat a safety
block, truncation or missing answer as failure.

```dart
import 'dart:convert';
import 'package:googleai_dart/googleai_dart.dart';

Future<int> extractUnits(GoogleAIClient client, String model, String input) async {
  final turn = await client.interactions.create(
    model: model, store: false,
    input: InteractionInput.text('Extract units remaining, or -1 if unknown. $input'),
    responseFormat: const InteractionResponseFormatConfig.single(
      InteractionTextResponseFormat(
        mimeType: InteractionTextResponseFormatMimeType.applicationJson,
        schema: {
          'type': 'object',
          'properties': {'units': {'type': 'integer'}},
          'required': ['units'],
        },
      ),
    ),
  );
  final text = turn.outputText;
  if (turn.status != InteractionStatus.completed || turn.hasFunctionCalls ||
      turn.errors?.isNotEmpty == true || turn.modelOutputSteps.single.error != null ||
      text == null || text.trim().isEmpty) {
    throw StateError('Expected complete JSON');
  }
  final data = jsonDecode(text);
  if (data is Map<String, dynamic> && data.length == 1) {
    final count = data['units'];
    if (count is int && count >= 0 && count <= 10000) return count;
  }
  throw const FormatException('Unknown or invalid inventory');
}
```

The range is application policy. Check values against trusted data before
acting. Avoid legacy beta `responseMimeType` on stable Interactions.
For GenerateContent set `GenerationConfig.responseMimeType` to
`application/json` and choose `responseJsonSchema` for JSON Schema
or `responseSchema` for the supported alternative. Never send both.
Reject blocked prompts or candidates without `FinishReason.stop` before
decoding one selected candidate. Never decode a streaming prefix.

## Request PNG output

For GenerateContent on supported Developer v1beta models, set
`GenerationConfig.responseFormat` to a `ResponseFormatConfig` whose
`image` is `ImageResponseFormat(mimeType: ImageResponseFormatMimeType.imagePng)`.
It serializes as `IMAGE_PNG`. For a transparent background, choose PNG or
omit the MIME type. Stable v1 discovery lists JPEG only. Interactions uses
`InteractionImageResponseFormatMimeType.imagePng`, serialized as `image/png`.

## Send image bytes

Pass validated PNG file bytes, without a data URL or a second base64
encoding. Check size and modality support before constructing the request.

```dart
import 'package:googleai_dart/googleai_dart.dart';

GenerateContentRequest describePng(List<int> png) => GenerateContentRequest(
  contents: [
    Content.user([TextPart('Describe this image.'), Part.bytes(png, 'image/png')]),
  ],
);
```

Use `client.models.generateContent` with this request. For larger reusable
Developer files use `client.files.upload` where supported. Wait for active
processing with a deadline, then use `Part.file` with the returned URI and
MIME type. Delete owned temporary files via `client.files.delete` after
use, including on failure. Vertex lacks this Files resource. Use supported
inline data or an authorized Cloud Storage URI and apply the bucket's
retention policy. Never let a user select another tenant's file.
