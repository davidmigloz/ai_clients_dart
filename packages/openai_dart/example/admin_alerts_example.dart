/// Offline example of reading organization and project alerts and usage.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart_admin.dart';

Future<void> main() async {
  final transport = MockClient((request) async {
    final path = request.url.path;
    final page = switch (path.split('/').last) {
      'alert_rules' => {'object': 'page', 'next': null},
      'spend_alerts' => {'object': 'list', 'first_id': null, 'last_id': null},
      'costs' || 'completions' => {'object': 'page', 'next_page': null},
      _ => throw StateError('Unexpected fixture route'),
    };
    return http.Response(
      jsonEncode({...page, 'data': <Object>[], 'has_more': false}),
      200,
      headers: const {'content-type': 'application/json'},
    );
  });
  final admin = OpenAIAdminClient.withApiKey(
    'synthetic-admin',
    httpClient: transport,
  );
  try {
    final health = await admin.organization.health.list(enabled: true);
    final spend = await admin.organization.projects
        .spendAlerts('project-fixture')
        .list();
    final costs = await admin.organization.usage.costs(startTime: 1793404800);
    final usage = await admin.organization.usage.completions(
      startTime: 1793404800,
      groupBy: const ['project_id', 'completion_window'],
    );
    stdout
      ..writeln('Enabled health rules: ${health.data.length}')
      ..writeln('Project spend alerts: ${spend.data.length}')
      ..writeln('Cost buckets: ${costs.data.length}')
      ..writeln('Completion buckets: ${usage.data.length}');
  } finally {
    admin.close();
    transport.close();
  }
}
