import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Set ANTHROPIC_ADMIN_KEY and choose one read-only operation by scope.
/// For example, run dart run example/organization_settings_example.dart academy.
Future<void> main(List<String> args) async {
  final key = Platform.environment['ANTHROPIC_ADMIN_KEY'];
  if (key == null ||
      key.isEmpty ||
      args.length != 1 ||
      !const {'academy', 'settings', 'tags', 'ip'}.contains(args.single)) {
    stderr.writeln(
      'Set ANTHROPIC_ADMIN_KEY and choose academy, settings, tags or ip.',
    );
    exitCode = 64;
    return;
  }
  final client = AnthropicClient.withApiKey(key);
  try {
    final organization = client.organization;
    switch (args.single) {
      case 'academy':
        final page = await organization.academy.listEnrollments(limit: 10);
        stdout.writeln(
          'Completions on this page: ${page.data.where((e) => e.status.type == "completed").length}',
        );
      case 'settings':
        final config = await organization.managedSettings.configuration();
        stdout.writeln('Claude Code mode: ${config.mode}');
      case 'tags':
        final keys = await organization.projectTags.listKeys(limit: 10);
        stdout.writeln('Tag keys on this page: ${keys.data.length}');
      case 'ip':
        final policy = await organization.ipAllowlist.retrieve();
        stdout.writeln('IP enforcement: ${policy.enforcement.type}');
    }
  } finally {
    client.close();
  }
}
