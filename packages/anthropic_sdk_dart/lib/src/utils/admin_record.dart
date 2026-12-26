import 'dart:convert';

import 'package:meta/meta.dart';

import '../models/common/equality_helpers.dart';
import 'organization_parsing.dart';

/// Immutable response snapshot. Keep unfamiliar wire fields and never include
/// settings, addresses or identities in debug strings.
@immutable
abstract base class AdminRecord {
  /// Takes a detached copy and checks a fixed discriminator, if applicable.
  AdminRecord(Map<String, dynamic> json, {String? type}) : _json = _copy(json) {
    if (type != null) checkOrganizationType(json, type);
  }
  final Map<String, dynamic> _json;
  static Map<String, dynamic> _copy(Map<String, dynamic> json) =>
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

  /// Returns a detached copy of the complete response, including unknown fields.
  Map<String, dynamic> toJson() => _copy(_json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdminRecord &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(_json, other._json);
  @override
  int get hashCode => Object.hash(runtimeType, mapDeepHashCode(_json));
  @override
  String toString() => '$runtimeType()';
}

/// Reads a required property, distinguishing a missing field from a null value.
T readField<T>(Map<String, dynamic> json, String key) =>
    requiredOrganizationField<T>(json, key, 'Admin response');

/// Validates the discriminator of an open response union.
String adminTag(Map<String, dynamic> json) {
  final value = readField<String>(json, 'type');
  if (value.trim().isEmpty) throw const FormatException('Missing Admin type');
  return value;
}
