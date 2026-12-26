import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Read bundle metadata with an Enterprise Admin key and a bundle ID.
Future<void> main(List<String> args) async {
  final key = Platform.environment['ANTHROPIC_ADMIN_KEY'];
  if (key == null || key.isEmpty || args.length != 1) {
    stderr.writeln(
      'Set ANTHROPIC_ADMIN_KEY with read:claude_tag and pass a bundle ID.',
    );
    exitCode = 64;
    return;
  }
  final client = AnthropicClient.withApiKey(key);
  try {
    final bundles = client.organization.claudeTag.bundles;
    final bundle = await bundles.retrieve(args.single);
    final repositories = await bundles.repositories(bundle.id);
    final plugins = await bundles.plugins(bundle.id);
    final domains = await bundles.domains.list(bundle.id);
    final credentials = await bundles.credentials.list(bundle.id);
    stdout
      ..writeln('Writable repositories: ${repositories.repositories.length}')
      ..writeln(
        'Read-only repositories: ${repositories.readOnlyRepositories.length}',
      )
      ..writeln('Plugins: ${plugins.pluginIds.length}')
      ..writeln(
        'First pages contain ${domains.data.length} rules and ${credentials.data.length} credentials.',
      );
  } finally {
    client.close();
  }
}
