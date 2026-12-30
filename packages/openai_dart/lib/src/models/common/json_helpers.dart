import 'dart:collection';

/// Reads a string with a contextual error instead of coercing malformed JSON.
String requireJsonString(Object? value, String field) {
  if (value is! String) throw FormatException('$field: expected a string');
  return value;
}

/// Reads an integer without rounding a fractional number.
int requireJsonInt(Object? value, String field) {
  if (value is! int) throw FormatException('$field: expected an integer');
  return value;
}

/// Reads an object and normalizes dynamically typed string-keyed maps.
Map<String, dynamic> requireJsonObject(Object? value, String field) {
  if (value is! Map<dynamic, dynamic>) {
    throw FormatException('$field: expected an object');
  }
  return {
    for (final entry in value.entries)
      requireJsonString(entry.key, '$field key'): entry.value,
  };
}

/// Reads an optional string, allowing explicit null only when requested.
String? optionalJsonString(
  Map<String, dynamic> json,
  String key,
  String model, {
  bool nullable = false,
}) => !json.containsKey(key) || (nullable && json[key] == null)
    ? null
    : requireJsonString(json[key], '$model.$key');

/// Reads an optional nonnullable integer.
int? optionalJsonInt(Map<String, dynamic> json, String key, String model) =>
    json.containsKey(key) ? requireJsonInt(json[key], '$model.$key') : null;

/// Reads an optional nonnullable boolean.
bool? optionalJsonBool(Map<String, dynamic> json, String key, String model) {
  if (!json.containsKey(key)) return null;
  final value = json[key];
  if (value is! bool) throw FormatException('$model.$key: expected a boolean');
  return value;
}

/// Checks a required fixed discriminator.
void requireJsonType(Map<String, dynamic> json, String type, String model) {
  if (json['type'] != type) {
    throw FormatException('$model.type: expected "$type"');
  }
}

/// Takes a recursively unmodifiable snapshot of a JSON object.
Map<String, dynamic> freezeJsonObject(Map<String, dynamic> json) =>
    Map<String, dynamic>.unmodifiable({
      for (final entry in json.entries)
        entry.key: _freezeJsonValue(entry.value),
    });

Object? _freezeJsonValue(Object? value) => switch (value) {
  final Map<dynamic, dynamic> map => freezeJsonObject(
    requireJsonObject(map, 'JSON object'),
  ),
  final List<dynamic> list => List<Object?>.unmodifiable(
    list.map(_freezeJsonValue),
  ),
  _ => value,
};

/// Owns finite, acyclic JSON while rejecting non-JSON caller objects privately.
Map<String, dynamic> freezeFiniteJsonObject(
  Map<String, dynamic> json,
  String context,
) {
  void check(Object? value, Set<Object> ancestors) {
    if (value == null || value is String || value is bool) return;
    if (value is num && value.isFinite) return;
    if (value is Map || value is List) {
      if (!ancestors.add(value)) {
        throw FormatException('$context: expected acyclic JSON');
      }
      try {
        if (value is Map) {
          for (final entry in value.entries) {
            if (entry.key is! String) {
              throw FormatException('$context: expected string object keys');
            }
            check(entry.value, ancestors);
          }
        } else if (value is List) {
          for (final item in value) {
            check(item, ancestors);
          }
        }
      } finally {
        ancestors.remove(value);
      }
      return;
    }
    throw FormatException('$context: expected finite JSON');
  }

  check(json, HashSet<Object>.identity());
  return freezeJsonObject(json);
}

/// Checks the DateTime range before multiplying seconds to avoid overflow.
DateTime? dateTimeFromUnixSeconds(int? seconds) {
  const limit = 100_000_000 * Duration.secondsPerDay;
  if (seconds == null || seconds < -limit || seconds > limit) return null;
  return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}

/// Validates an endpoint-specific discriminator, allowing omission only.
String responseObject(
  Map<String, dynamic> json,
  String expected,
  String model,
) {
  if (json.containsKey('object') && json['object'] != expected) {
    throw FormatException('$model.object: expected $expected');
  }
  return expected;
}

/// Reads a required boolean without assuming a terminal page on failure.
bool requireJsonBool(Object? value, String field) {
  if (value is! bool) throw FormatException('$field: expected a boolean');
  return value;
}

/// Decodes every entry and retains the index of a malformed row.
List<T> responseRows<T>(
  Object? value,
  String field,
  T Function(Map<String, dynamic>) read,
) {
  if (value is! List) throw FormatException('$field: expected a list');
  T row(int index) {
    try {
      return read(requireJsonObject(value[index], 'row'));
    } on FormatException catch (e) {
      throw FormatException('$field[$index]: ${e.message}');
    } on TypeError {
      throw FormatException('$field[$index]: malformed row');
    }
  }

  return List<T>.unmodifiable(Iterable<T>.generate(value.length, row));
}

/// Forward pagination requires a usable continuation when more rows exist.
bool responseHasMore(
  Map<String, dynamic> json,
  String model, {
  String cursor = 'last_id',
}) {
  final more = requireJsonBool(json['has_more'], '$model.has_more');
  final token = optionalJsonString(json, cursor, model, nullable: true);
  validateResponseCursor(token, '$model.$cursor', more: more);
  return more;
}

/// Enforces the same forward continuation contract after local edits.
void validateResponseCursor(
  String? token,
  String field, {
  required bool? more,
}) {
  if (more == true && (token == null || token.trim().isEmpty)) {
    throw FormatException('$field: required when has_more is true');
  }
}

/// Reads descriptive metadata without forcing a cast on later access.
Map<String, String>? responseMetadata(Object? value) {
  if (value is! Map ||
      !value.keys.every((k) => k is String) ||
      !value.values.every((v) => v is String)) {
    return null;
  }
  return Map<String, String>.unmodifiable(value);
}
