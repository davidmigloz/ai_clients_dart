import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Count distinct cases without reading transcripts or submitting a response.
/// Use an Admin API key scoped to read:compliance_review_cases.
Future<void> main() async {
  final key = Platform.environment['ANTHROPIC_ADMIN_KEY'];
  if (key == null || key.isEmpty) {
    stderr.writeln('Set ANTHROPIC_ADMIN_KEY with case read access.');
    exitCode = 64;
    return;
  }
  final client = AnthropicClient.withApiKey(key);
  try {
    final ids = <String>{};
    final cursors = <String>{};
    String? page;
    do {
      final result = await client.compliance.review.listCases(
        orderBy: ComplianceReviewOrderBy.updatedAt,
        order: ComplianceOrder.asc,
        page: page,
      );
      ids.addAll(result.data.map((entry) => entry.id));
      page = result.nextPage;
      if (page != null && !cursors.add(page)) {
        throw StateError('Repeated case cursor');
      }
    } while (page != null);
    stdout.writeln('Found ${ids.length} cases.');
  } finally {
    client.close();
  }
}
