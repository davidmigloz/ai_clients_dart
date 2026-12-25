/// Image edit overlays and safety identifiers using an offline synthetic peer.
/// No API key, image generation, network request or charge is involved.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  // A tiny transparent PNG is sufficient for this mock wire demonstration.
  // Supply your real image and matching overlay when using a live service.
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAAIAAAUAAXpeqz8AAAAASUVORK5CYII=';
  final bytes = base64Decode(png);
  var requests = 0;
  final transport = MockClient((request) async {
    requests++;
    if (request.url.path != '/v1/images/edits') {
      throw StateError('Unexpected synthetic endpoint.');
    }
    if (request.headers['content-type']!.startsWith('application/json')) {
      final body =
          jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;
      if (body['previous_request_id'] == 'req_fixture' &&
          body['store'] == false &&
          !body.containsKey('images')) {
        return http.Response('{"created":2,"data":[{"b64_json":"$png"}]}', 200);
      }
      if (body['store'] != true ||
          body['markup'] == null ||
          body.containsKey('mask') ||
          body['safety_identifier'] != 'synthetic-user-hash') {
        throw StateError('Missing overlay or safety identifier.');
      }
      return http.Response(
        jsonEncode({
          'created': 1,
          'data': [
            {'b64_json': png},
          ],
          'safety_identifier': 'synthetic-user-hash',
        }),
        200,
        headers: {'x-request-id': 'req_fixture'},
      );
    }
    final body = latin1.decode(request.bodyBytes);
    if (!body.contains('name="markup"') ||
        !body.contains('name="safety_identifier"') ||
        body.contains('name="mask"')) {
      throw StateError('Unexpected synthetic multipart fields.');
    }
    return http.Response(
      'data: ${jsonEncode({
        'type': 'image_edit.completed',
        'b64_json': png,
        'created_at': 1,
        'size': '1024x1024',
        'quality': 'high',
        'background': 'transparent',
        'output_format': 'png',
        'safety_identifier': 'synthetic-user-hash',
        'usage': {
          'input_tokens': 1,
          'output_tokens': 1,
          'total_tokens': 2,
          'input_tokens_details': {'text_tokens': 1, 'image_tokens': 0},
        },
      })}\n\ndata: [DONE]\n\n',
      200,
      headers: {'content-type': 'text/event-stream'},
    );
  });
  final client = OpenAIClient(httpClient: transport);
  try {
    final edited = await client.images.editJson(
      ImageEditJsonRequest(
        store: true,
        images: const [ImageReference.file('file_original')],
        markup: const ImageReference.url('data:image/png;base64,$png'),
        model: ImageModels.gptImage26Sunburst,
        prompt:
            'Follow the transparent PNG overlay while retaining the subject.',
        safetyIdentifier: 'synthetic-user-hash',
      ),
    );
    if (edited.safetyIdentifier != 'synthetic-user-hash') {
      throw StateError('The effective identifier was lost.');
    }
    final requestId = edited.requestId;
    if (requestId == null) throw StateError('Missing request ID.');
    final continued = await client.images.editJson(
      ImageEditJsonRequest(
        previousRequestId: requestId,
        prompt: 'Brighten the sky.',
        store: false,
      ),
    );
    if (continued.data.isEmpty) throw StateError('Missing continued edit.');
    var completed = false;
    await for (final event in client.images.editStream(
      ImageEditRequest(
        image: bytes,
        imageFilename: 'original.png',
        markup: bytes,
        markupFilename: 'overlay.png',
        model: ImageModels.gptImage26Sunburst,
        prompt: 'Follow the overlay in the first input image.',
        safetyIdentifier: 'synthetic-user-hash',
        outputFormat: ImageOutputFormat.png,
      ),
    )) {
      if (event is ImageEditCompletedEvent) {
        // Decode base64 before treating a result as image bytes.
        final imageBytes = base64Decode(event.b64Json);
        if (imageBytes.isEmpty ||
            event.safetyIdentifier != 'synthetic-user-hash') {
          throw StateError('The completed result was incomplete.');
        }
        completed = true;
      }
    }
    if (!completed || requests != 3) {
      throw StateError('The offline edit flow did not finish.');
    }
    stdout.writeln('Completed three mock edits offline.');
  } finally {
    client.close();
    transport.close();
  }
}
