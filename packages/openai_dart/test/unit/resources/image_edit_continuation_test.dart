import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const _state = 'opaque+/=';
const Map<String, Object> _body = {
  'created': 1,
  'data': [
    {'b64_json': '/w==', 'encrypted_edit_state': _state},
  ],
};

OpenAIClient _peer(void Function(http.Request) inspect, {bool stream = false}) {
  final transport = MockClient((request) async {
    expect(request.url.path, '/v1/images/edits');
    expect(request.method, 'POST');
    expect(request.headers['authorization'], 'Bearer fixture');
    inspect(request);
    if (stream) {
      return http.Response(
        'data: {"type":"fixture.future","extra":1}\n\ndata: [DONE]\n\n',
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }
    return http.Response(
      jsonEncode(_body),
      200,
      headers: {'X-Request-ID': 'req_secret'},
    );
  });
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('fixture'),
      baseUrl: 'https://example.invalid/v1',
    ),
    httpClient: transport,
  );
  addTearDown(() {
    client.close();
    transport.close();
  });
  return client;
}

void main() {
  test(
    'save, continue by header and replay unchanged state with original image',
    () async {
      var calls = 0;
      final client = _peer((request) {
        expect(request.headers['content-type'], contains('application/json'));
        final body = jsonDecode(request.body);
        switch (calls++) {
          case 0:
            expect(body, {
              'images': [
                {'file_id': 'id'},
              ],
              'prompt': 'first',
              'store': true,
            });
          case 1:
            expect(body, {
              'previous_request_id': 'req_secret',
              'prompt': 'next',
              'store': false,
            });
          case 2:
            expect(body, {
              'images': [
                {'image_url': 'data:image/png;base64,/w=='},
              ],
              'prompt': 'again',
              'encrypted_edit_state': _state,
            });
        }
      });
      final first = ImageEditJsonRequest(
        images: const [ImageReference.file('id')],
        prompt: 'first',
        store: true,
      );
      final response = await client.images.editJson(first);
      expect(response.requestId, 'req_secret');
      expect(response.toJson(), _body);
      expect(response.copyWith().requestId, response.requestId);
      expect(
        response.copyWith(requestId: null),
        ImageResponse.fromJson(response.toJson()),
      );
      expect(response.toString(), isNot(contains('req_secret')));
      final image = response.first;
      expect(image.encryptedEditState, _state);
      expect(image.toString(), isNot(contains(_state)));
      expect(image, isNot(const GeneratedImage(b64Json: '/w==')));
      final next = first.copyWith(
        reuseStoredImages: true,
        previousRequestId: response.requestId,
        prompt: 'next',
        store: false,
      );
      expect(next.toString(), isNot(contains('req_secret')));
      final restored = ImageEditJsonRequest.fromJson(next.toJson());
      expect(restored, next);
      expect(restored.hashCode, next.hashCode);
      final second = await client.images.editJson(restored.copyWith());
      final replay = next.copyWith(
        previousRequestId: null,
        store: null,
        images: [
          ImageReference.url('data:image/png;base64,${second.first.b64Json}'),
        ],
        prompt: 'again',
        encryptedEditState: second.first.encryptedEditState,
      );
      expect(replay.toString(), isNot(contains(_state)));
      expect(
        replay.copyWith(encryptedEditState: null).encryptedEditState,
        isNull,
      );
      expect((await client.images.editJson(replay)).first, image);
      expect(calls, 3);
    },
  );
  for (final stream in [false, true]) {
    test(
      'multipart state accompanies the binary image, streaming=$stream',
      () async {
        final client = _peer((request) {
          final body = latin1.decode(request.bodyBytes);
          expect(
            body,
            contains('name="encrypted_edit_state"\r\n\r\n$_state\r\n'),
          );
          expect(body, contains('\r\n\r\nÿ\r\n'));
          expect(body, isNot(contains('name="store"')));
        }, stream: stream);
        final edit = ImageEditRequest(
          image: Uint8List.fromList([255]),
          imageFilename: 'sample.png',
          model: 'gpt-image-2.6-flare',
          prompt: 'edit',
          encryptedEditState: _state,
        );
        expect(edit.copyWith(), edit);
        expect(edit.copyWith().hashCode, edit.hashCode);
        expect(edit.copyWith(encryptedEditState: null), isNot(edit));
        expect(edit.toString(), isNot(contains(_state)));
        if (stream) {
          expect(
            await client.images.editStream(edit).single,
            isA<ImageEditUnknownEvent>(),
          );
        } else {
          expect(
            (await client.images.edit(edit)).first.encryptedEditState,
            _state,
          );
        }
      },
    );
  }
  test('stream keeps continuation and optional overrides', () async {
    final client = _peer((request) {
      expect(jsonDecode(request.body), {
        'prompt': 'edit',
        'previous_request_id': 'req',
        'stream': true,
        'store': false,
      });
    }, stream: true);
    final edit = ImageEditJsonRequest(
      previousRequestId: 'req',
      prompt: 'edit',
      store: false,
    );
    expect(
      await client.images.editJsonStream(edit).single,
      isA<ImageEditUnknownEvent>(),
    );
    expect(edit.stream, isNull);
  });
  test('reject malformed edit branches and explicit nulls', () {
    for (final fields in <Map<String, dynamic>>[
      {},
      {'previous_request_id': ''},
      {'previous_request_id': 'x' * 129},
      for (final key in ['store', 'images', 'encrypted_edit_state'])
        {'previous_request_id': 'req', key: null},
      {'previous_request_id': 'req', 'images': <Object>[]},
    ]) {
      expect(
        () => ImageEditJsonRequest.fromJson({'prompt': 'edit', ...fields}),
        throwsFormatException,
      );
    }
    expect(
      () => GeneratedImage.fromJson(const {'encrypted_edit_state': true}),
      throwsFormatException,
    );
  });
}
