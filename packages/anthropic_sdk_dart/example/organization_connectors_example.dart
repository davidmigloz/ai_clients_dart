import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Inspect Enterprise connector state with a read-only Admin key.
Future<void> main() async {
  final key = Platform.environment['ANTHROPIC_ADMIN_KEY'];
  if (key == null || key.isEmpty) {
    stderr.writeln('Set ANTHROPIC_ADMIN_KEY with read:connectors.');
    exitCode = 64;
    return;
  }
  final client = AnthropicClient.withApiKey(key);
  try {
    final organization = client.organization;
    final installed = await organization.connectors.list(
      enabled: true,
      limit: 10,
    );
    final pending = await organization.connectorRequests.list(
      status: const [ConnectorRequestStatus.pending],
      limit: 10,
    );
    final blocks = await organization.connectorRequestBlocks.list(limit: 10);
    stdout.writeln(
      'First pages contain ${installed.data.length} enabled installations, ${pending.data.length} open requests and ${blocks.data.length} blocks.',
    );
  } finally {
    client.close();
  }
}
