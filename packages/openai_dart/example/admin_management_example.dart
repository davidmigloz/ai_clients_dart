/// Read the effective key policy and distinguish webhook dispatch from delivery offline.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart_admin.dart';

Future<void> main() async {
  final admin = OpenAIAdminClient.withApiKey(
    'synthetic',
    httpClient: MockClient((request) async {
      final body = switch (request.url.path) {
        '/v1/organization/projects/p/api_key_expiry_policy' => {
          'object': 'project.api_key_expiry_policy',
          'max_expiry_seconds': null,
          'effective_max_expiry_seconds': {
            'value': 3600,
            'source': 'organization',
          },
        },
        '/v1/organization/webhook_endpoints/w/test' => {
          'object': 'webhook_endpoint.test',
          'webhook_endpoint_id': 'w',
          'event_type': 'sample',
          'success': true,
          'status_code': 503,
        },
        _ => throw StateError('Unexpected URL'),
      };
      return http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  try {
    final org = admin.organization;
    final policy = await org.projects.apiKeyExpiryPolicy.retrieve('p');
    final max = policy.effectiveMaxExpirySeconds;
    if (max != null) {
      stdout.writeln(
        'Key lifetime limited to ${max.value} seconds by ${max.source}',
      );
    }
    final result = await org.webhookEndpoints.test(
      'w',
      AdminOrganizationTestEndpointBody(eventType: 'sample'),
    );
    if (!result.receiverSucceeded) {
      stdout.writeln('Receiver returned HTTP ${result.statusCode}');
    }
  } finally {
    admin.close();
  }
}
