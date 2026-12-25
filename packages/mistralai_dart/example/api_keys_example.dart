import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';

/// Demonstrates key self-revocation offline. On a live client this operation
/// permanently invalidates the workspace key used for the request.
Future<void> main() async {
  final client = MistralClient.withApiKey(
    'example-only',
    httpClient: MockClient((request) async => http.Response('', 204)),
  );
  try {
    await client.apiKeys.selfRevoke();
  } finally {
    client.close();
  }
}
