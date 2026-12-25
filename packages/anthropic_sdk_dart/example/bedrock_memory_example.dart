import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Read-only Amazon Bedrock Managed Agents example.
/// Set AWS_REGION and configure AWS credentials or AWS_BEARER_TOKEN_BEDROCK.
/// Optionally pass a store ID to inspect a page of its version metadata.
Future<void> main(List<String> arguments) async {
  final region = Platform.environment['AWS_REGION'];
  if (region == null || arguments.length > 1) {
    stderr.writeln('Set AWS_REGION and optionally pass one store ID.');
    exitCode = 64;
    return;
  }
  final client = AnthropicBedrockAgentsClient(region: region);
  try {
    final stores = client.memoryStores;
    if (arguments.isNotEmpty) {
      final versions = await stores
          .memoryVersions(arguments.single)
          .list(view: MemoryView.basic);
      for (final version in versions.data) {
        stdout.writeln(
          '${version.id} ${version.rawOperation} ${version.createdBy.type}',
        );
      }
      return;
    }
    String? cursor;
    do {
      final page = await stores.list(page: cursor);
      for (final store in page.data) {
        stdout.writeln('${store.id} ${store.createdAt}');
      }
      cursor = page.nextPage;
    } while (cursor != null && cursor.isNotEmpty);
  } finally {
    client.close();
  }
}
