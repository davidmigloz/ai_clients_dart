/// Compares two lists for equality.
bool listsEqual<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Compares two maps for equality.
bool mapsEqual<K, V>(Map<K, V>? a, Map<K, V>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key) || a[key] != b[key]) return false;
  }
  return true;
}

/// Compares two lists of maps for shallow equality.
bool listOfMapsEqual<K, V>(List<Map<K, V>>? a, List<Map<K, V>>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!mapsEqual(a[i], b[i])) return false;
  }
  return true;
}

/// Compares two lists of maps for deep equality (handles nested maps and lists).
bool listOfMapsDeepEqual(
  List<Map<String, dynamic>>? a,
  List<Map<String, dynamic>>? b,
) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!mapsDeepEqual(a[i], b[i])) return false;
  }
  return true;
}

/// Compares two maps for deep equality (handles nested maps and lists).
bool mapsDeepEqual(Map<String, dynamic>? a, Map<String, dynamic>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    if (!b.containsKey(key)) return false;
    if (!_valuesDeepEqual(a[key], b[key])) return false;
  }
  return true;
}

bool _valuesDeepEqual(dynamic a, dynamic b) {
  if (a is Map && b is Map) {
    return mapsDeepEqual(a.cast<String, dynamic>(), b.cast<String, dynamic>());
  } else if (a is List && b is List) {
    return _listsDeepEqual(a, b);
  }
  return a == b;
}

bool _listsDeepEqual(List<dynamic> a, List<dynamic> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!_valuesDeepEqual(a[i], b[i])) return false;
  }
  return true;
}

// ============================================================================
// Hash helpers
// ============================================================================

/// Content-based hash code for a nullable list.
int listHash<T>(List<T>? list) {
  if (list == null) return null.hashCode;
  return Object.hashAll(list);
}

/// Content-based hash code for a nullable map (order-independent).
///
/// Uses [Object.hashAllUnordered] so key-insertion order does not matter.
int mapHash<K, V>(Map<K, V>? map) {
  if (map == null) return null.hashCode;
  return Object.hashAllUnordered(
    map.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

/// Content-based hash code for a nullable list of maps.
int listOfMapsHash<K, V>(List<Map<K, V>>? list) {
  if (list == null) return null.hashCode;
  return Object.hashAll(list.map(mapHash));
}

/// Computes a deep hash code for a list of maps.
int listOfMapsHashCode(List<Map<String, dynamic>>? list) {
  if (list == null) return null.hashCode;
  return Object.hashAll(list.map(mapDeepHashCode));
}

/// Computes a deep hash code for a map (handles nested maps and lists).
///
/// Uses sorted keys with [Object.hashAll] for consistent, order-independent
/// hashing without XOR collision issues.
int mapDeepHashCode(Map<String, dynamic>? map) {
  if (map == null) return null.hashCode;
  final sortedKeys = map.keys.toList()..sort();
  return Object.hashAll(
    sortedKeys.map((k) => Object.hash(k, _valueDeepHashCode(map[k]))),
  );
}

int _valueDeepHashCode(dynamic value) {
  if (value is Map) {
    return mapDeepHashCode(value.cast<String, dynamic>());
  } else if (value is List) {
    return Object.hashAll(value.map(_valueDeepHashCode));
  }
  return value.hashCode;
}

// ============================================================================
// Deep immutability helpers
// ============================================================================

/// Returns a deeply-unmodifiable copy of a decoded-JSON map.
///
/// Recursively copies nested [Map]s and [List]s into unmodifiable views, so the
/// result cannot be mutated at any depth. Use this to freeze free-form JSON
/// stored on an `@immutable` model — `Map.unmodifiable` alone only protects the
/// outer map, leaving nested containers aliased and mutable, which would let the
/// model's deep `==`/`hashCode` and serialized output change after construction.
Map<String, dynamic> deepUnmodifiableMap(Map<String, dynamic> map) {
  return Map<String, dynamic>.unmodifiable(
    map.map((key, value) => MapEntry(key, _deepUnmodifiableValue(value))),
  );
}

dynamic _deepUnmodifiableValue(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.unmodifiable(
      value.map(
        (key, v) => MapEntry(key.toString(), _deepUnmodifiableValue(v)),
      ),
    );
  } else if (value is List) {
    return List<dynamic>.unmodifiable(value.map(_deepUnmodifiableValue));
  }
  return value;
}

/// Detach a JSON object while keeping decoded tool-use inputs mutable.
Map<String, dynamic> copyJsonObject(Object? value) {
  final map = value! as Map;
  // Edited jsonDecode maps on dart2js can throw when enumerating entries.
  // Read keys directly, including for generic maps with string keys.
  return {for (final key in map.keys) key as String: _copyJsonValue(map[key])};
}

Object? _copyJsonValue(Object? value) => switch (value) {
  Map() => copyJsonObject(value),
  List() => value.map(_copyJsonValue).toList(),
  _ => value,
};
