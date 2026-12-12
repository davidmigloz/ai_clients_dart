import '../common/json_helpers.dart';

/// Decodes and owns the annotations array returned by Chat Completions.
List<Map<String, dynamic>>? snapshotChatAnnotations(Object? value) {
  if (value == null) return null;
  if (value is! List) {
    throw const FormatException('Chat annotations: expected an array');
  }
  return List.unmodifiable([
    for (final entry in value)
      freezeFiniteJsonObject(
        requireJsonObject(entry, 'Chat annotation'),
        'Chat annotation',
      ),
  ]);
}
