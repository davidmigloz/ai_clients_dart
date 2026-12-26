import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Reads organization and workspace metadata with a Claude Console Admin key.
///
/// Set ANTHROPIC_ADMIN_KEY before running.
Future<void> main() async {
  final adminKey = Platform.environment['ANTHROPIC_ADMIN_KEY'];
  if (adminKey == null || adminKey.isEmpty) {
    stderr.writeln('Set ANTHROPIC_ADMIN_KEY.');
    exitCode = 64;
    return;
  }

  final client = AnthropicClient.withApiKey(adminKey);
  try {
    final organization = await client.organization.retrieve();
    stdout.writeln('Organization: ${organization.name}');

    final workspaces = client.organization.workspaces;
    // Opt in only for organizations with Enterprise Frontier Safeguards.
    final betas = [
      if (Platform.environment['ANTHROPIC_EFS'] == '1') 'efs-2026-10-01',
    ];
    final first = await workspaces.list(
      limit: 10,
      includeDefault: true,
      betas: betas,
    );
    if (betas.isNotEmpty) {
      final count = first.data
          .where((workspace) => workspace.inferenceDataPrivacy != null)
          .length;
      stdout.writeln('Workspaces with privacy settings on this page: $count');
    }
    stdout.writeln('Workspaces on the first page: ${first.data.length}');
    final cursor = first.lastId;
    if (first.hasMore && cursor != null) {
      final next = await workspaces.list(
        limit: 10,
        includeDefault: true,
        afterId: cursor,
        betas: betas,
      );
      stdout.writeln('Workspaces on the next page: ${next.data.length}');
    }
  } finally {
    client.close();
  }
}
