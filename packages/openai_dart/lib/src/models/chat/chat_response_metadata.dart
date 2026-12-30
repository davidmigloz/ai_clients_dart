import '../common/copy_with_sentinel.dart';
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

/// Keeps unfamiliar annotation shapes on the response side only.
({List<Map<String, dynamic>>? typed, Map<String, dynamic> fallback})
readChatAnnotations(Object? value) {
  if (value == null || value is List && value.every((item) => item is Map)) {
    return (typed: snapshotChatAnnotations(value), fallback: const {});
  }
  final raw = freezeFiniteJsonObject({
    'annotations': value,
  }, 'Chat annotations');
  final items = raw['annotations'];
  final objects = items is List
      ? items.whereType<Map<String, dynamic>>().toList(growable: false)
      : null;
  return (
    typed: objects == null || objects.isEmpty
        ? null
        : List.unmodifiable(objects),
    fallback: raw,
  );
}

/// Collects response-only fields without coercing provider metadata.
final class ChatResponseMetadata {
  /// Reads the typed fields and keeps all other values as immutable JSON.
  ChatResponseMetadata(Map<String, dynamic> json, {required bool stream}) {
    final extra = {
      for (final key in [
        'id',
        'usage',
        'moderation',
        if (stream) ...['choices', 'model'],
      ])
        if (json.containsKey(key) && json[key] == null) key: null,
      for (final entry in json.entries)
        if (!_commonKeys.contains(entry.key) &&
            !(stream && entry.key == 'obfuscation'))
          entry.key: entry.value,
    };

    T? take<T extends Object>(String key) {
      final value = extra[key];
      if (value is! T) return null;
      extra.remove(key);
      return value;
    }

    created = take<int>('created');
    systemFingerprint = take<String>('system_fingerprint');
    serviceTier = take<String>('service_tier');
    provider = take<String>('provider');
    final raw = extra['metadata'];
    if (!stream && raw is Map && raw.values.every((v) => v is String)) {
      metadata = Map<String, String>.unmodifiable(raw);
      extra.remove('metadata');
    } else {
      metadata = null;
    }
    additionalProperties = extra.isEmpty
        ? const {}
        : freezeFiniteJsonObject(extra, 'Chat response metadata');
  }

  /// Creation time in Unix seconds.
  late final int? created;

  /// Server configuration identifier.
  late final String? systemFingerprint;

  /// Serving tier.
  late final String? serviceTier;

  /// Serving provider.
  late final String? provider;

  /// Stored string metadata on buffered completions.
  late final Map<String, String>? metadata;

  /// Unknown fields and incompatible metadata.
  late final Map<String, dynamic> additionalProperties;

  static const _commonKeys = {
    'id',
    'object',
    'model',
    'choices',
    'usage',
    'moderation',
  };
}

/// Explicit edits, including clears, supersede the wire value.
Map<String, dynamic> copyChatExtras(
  Map<String, dynamic> extras, {
  required Object? id,
  Object? usage = unsetCopyWithValue,
  Object? moderation = unsetCopyWithValue,
  Object? choices = unsetCopyWithValue,
  Object? model = unsetCopyWithValue,
  required Object? created,
  required Object? systemFingerprint,
  required Object? serviceTier,
  required Object? provider,
  Object? metadata = unsetCopyWithValue,
}) {
  if (extras.isEmpty) return extras;
  final copy = Map.of(extras);
  if (!identical(id, unsetCopyWithValue)) copy.remove('id');
  if (!identical(usage, unsetCopyWithValue)) copy.remove('usage');
  if (!identical(moderation, unsetCopyWithValue)) copy.remove('moderation');
  if (!identical(choices, unsetCopyWithValue)) copy.remove('choices');
  if (!identical(model, unsetCopyWithValue)) copy.remove('model');
  if (!identical(created, unsetCopyWithValue)) copy.remove('created');
  if (!identical(systemFingerprint, unsetCopyWithValue)) {
    copy.remove('system_fingerprint');
  }
  if (!identical(serviceTier, unsetCopyWithValue)) copy.remove('service_tier');
  if (!identical(provider, unsetCopyWithValue)) copy.remove('provider');
  if (!identical(metadata, unsetCopyWithValue)) copy.remove('metadata');
  return Map.unmodifiable(copy);
}
