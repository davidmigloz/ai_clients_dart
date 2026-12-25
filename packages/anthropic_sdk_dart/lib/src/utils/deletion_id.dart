/// Preserve the received field names through serialization and copying.
enum DeletionIdKeys {
  /// Historical id only.
  legacy,

  /// Resource identifier only.
  named,

  /// Resource identifier and legacy alias.
  both;

  factory DeletionIdKeys.fromJson(Map<String, dynamic> json, String key) =>
      !json.containsKey(key)
      ? legacy
      : json.containsKey('id')
      ? both
      : named;

  /// Writes the same combination of keys as the original response.
  Map<String, dynamic> encode(String key, String id) => {
    if (this != named) 'id': id,
    if (this != legacy) key: id,
  };
}

/// Reads the resource-specific ID and its historical alias. When both are
/// present the service defines them as identical. Never silently substitute
/// one identifier for another in a deletion confirmation.
String deletionId(Map<String, dynamic> json, String key) {
  // Legacy receipts sometimes omitted the discriminator. A named ID on
  // its own could also belong to a live resource, never accept that as proof.
  if (key.endsWith('_id') &&
      (json.containsKey(key) || json.containsKey('type'))) {
    final expected = '${key.substring(0, key.length - 3)}_deleted';
    if (json['type'] != expected) throw FormatException('Expected $expected');
  }
  final id = json.containsKey(key) ? json[key] : json['id'];
  if (id is! String ||
      id.isEmpty ||
      (json.containsKey('id') && json['id'] != id)) {
    throw FormatException('Missing or inconsistent deletion identifier ($key)');
  }
  return id;
}
