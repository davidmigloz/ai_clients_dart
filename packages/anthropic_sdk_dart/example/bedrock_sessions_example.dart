import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Inspect Bedrock sessions and event history without sending events.
/// Configure AWS_REGION and AWS IAM credentials, then pass a session ID.
Future<void> main(List<String> args) async {
  final region = Platform.environment['AWS_REGION'];
  if (region == null || args.length != 1) {
    stderr.writeln('Set AWS_REGION and pass a session ID.');
    exitCode = 64;
    return;
  }
  final client = AnthropicBedrockAgentsClient(region: region);
  try {
    final session = await client.sessions.retrieve(args.single);
    final events = client.sessions.events(session.id);
    stdout.writeln(session.rawStatus);
    String? cursor;
    do {
      final page = await events.list(page: cursor);
      for (final item in page.data) {
        stdout.writeln(item.mountFailure?.value ?? item.type);
      }
      cursor = page.nextPage;
    } while (cursor != null && cursor.isNotEmpty);
  } finally {
    client.close();
  }
}
