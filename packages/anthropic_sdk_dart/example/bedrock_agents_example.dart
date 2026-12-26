import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Inspect version history without modifying a Bedrock agent.
/// Configure AWS_REGION and AWS IAM credentials, then pass an agent ID.
Future<void> main(List<String> args) async {
  final region = Platform.environment['AWS_REGION'];
  if (region == null || args.length != 1) {
    stderr.writeln('Set AWS_REGION and pass an agent ID.');
    exitCode = 64;
    return;
  }
  final client = AnthropicBedrockAgentsClient(region: region);
  try {
    final agent = await client.agents.retrieve(args.single);
    stdout.writeln(
      'Current version ${agent.version}, ${agent.tools.length} tools',
    );
    String? cursor;
    do {
      final page = await client.agents.versions(agent.id, page: cursor);
      for (final version in page.data) {
        stdout.writeln('${version.version} ${version.modelId}');
      }
      cursor = page.nextPage;
    } while (cursor != null && cursor.isNotEmpty);
  } finally {
    client.close();
  }
}
