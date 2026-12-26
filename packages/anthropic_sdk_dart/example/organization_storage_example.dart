import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Use the credential scoped for the selected operation.
/// Pass storage, project NUMBER, profile ID or eligibility POLICY.
Future<void> main(List<String> args) async {
  final admin =
      args.isNotEmpty && const {'storage', 'project'}.contains(args.first);
  final variable = admin ? 'ANTHROPIC_ADMIN_KEY' : 'ANTHROPIC_API_KEY';
  final key = Platform.environment[variable];
  if (key == null || key.isEmpty) {
    stderr.writeln('Set $variable for this read.');
    exitCode = 64;
    return;
  }
  final client = AnthropicClient.withApiKey(key);
  try {
    switch (args) {
      case ['storage']:
        final page = await client.organization.externalStorage.list(limit: 10);
        for (final registration in page.data) {
          stdout.writeln(registration.status.type);
        }
      case ['project', final project]:
        final settings = await client.organization.googleDataControls.retrieve(
          project,
        );
        stdout.writeln(settings.cmek.type);
      case ['profile', final id]:
        final settings = await client.userProfiles.current.googleDataControls
            .retrieve(id);
        stdout.writeln(settings.storage.type);
      case ['eligibility', final policy]:
        final lists = client.userProfiles.current.eligibilityLists;
        final page = await lists.list(policy: policy, limit: 1);
        if (page.data.isNotEmpty) {
          final list = page.data.single;
          final data = await lists.content(list.id, expected: list.file);
          stdout.writeln('Verified ${data.length} bytes.');
        }
      default:
        stderr.writeln(
          'Choose storage, project NUMBER, profile ID or eligibility POLICY.',
        );
        exitCode = 64;
    }
  } finally {
    client.close();
  }
}
