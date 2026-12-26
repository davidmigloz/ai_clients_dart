import 'package:meta/meta.dart';

import '../models/assistants/tool_resources.dart';

/// Validates the scalar attributes used by files, batches and search results.
@internal
Map<String, Object>? vectorAttributes(Object? value) {
  if (value == null) return null;
  if (value is! Map || value.length > 16) {
    throw const FormatException('Expected up to 16 file attributes');
  }
  final result = <String, Object>{};
  for (final e in value.entries) {
    final k = e.key;
    final v = e.value;
    if (k is! String ||
        k.runes.length > 64 ||
        !(v is bool ||
            v is String && v.runes.length <= 512 ||
            v is num && v.isFinite)) {
      throw const FormatException('Invalid vector store file attribute');
    }
    result[k] = v as Object;
  }
  return Map.unmodifiable(result);
}

/// Encodes a request chunking strategy. Historical unknown chunking is read only.
@internal
Map<String, dynamic> vectorChunking(ChunkingStrategy strategy) {
  if (strategy is StaticChunkingStrategy) {
    final size = strategy.maxChunkSizeTokens;
    final overlap = strategy.chunkOverlapTokens;
    if (size < 100 || size > 4096 || overlap < 0 || overlap * 2 > size) {
      throw const FormatException('Invalid chunk size or overlap');
    }
  }
  return strategy.toJson();
}
