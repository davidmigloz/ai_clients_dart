// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';

/// Offline example. Replace the mock with your authenticated backend client.
Future<void> main() async {
  final transport = MockClient((request) async {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    if (body['text'] != 'Example text') throw StateError('Expected text');
    return http.Response(
      '{"watermarked":"false","metadata_valid":null,'
      '"metadata_reason":"No metadata on text"}',
      200,
    );
  });
  final client = MistralClient(
    config: const MistralConfig(authProvider: ApiKeyProvider('offline')),
    httpClient: transport,
  );
  try {
    final result = await client.watermarking.detectText(text: 'Example text');
    print('Watermark detected: ${result.watermarked}');
    print(result.metadataReason);
  } finally {
    client.close();
    transport.close();
  }
}
