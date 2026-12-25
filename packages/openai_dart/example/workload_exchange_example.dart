/// Offline demonstration of the native token exchange and API transports.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final peer = MockClient((request) async {
    final json = switch (request.url.host) {
      'auth.openai.com' => {'access_token': 'synthetic', 'expires_in': 3600},
      'api.openai.com' => {'object': 'list', 'data': <Object>[]},
      _ => throw StateError('Unexpected destination'),
    };
    return http.Response(
      jsonEncode(json),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
  final workload = WorkloadIdentityClient(
    identityProviderId: 'example',
    serviceAccountId: 'example',
    subjectToken: () async => 'synthetic-assertion',
    httpClient: peer,
  );
  final client = OpenAIClient(
    config: OpenAIConfig(baseUrl: workload.baseUrl),
    httpClient: workload,
  );
  try {
    final models = await client.models.list();
    stdout.writeln('Found ${models.data.length} models.');
  } finally {
    client.close();
    workload.close();
    peer.close();
  }
}
