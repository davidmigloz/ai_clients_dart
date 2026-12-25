import 'dart:convert';

import 'package:meta/meta.dart';

import '../models/common/equality_helpers.dart';

/// Value snapshot of a Bedrock response including future fields.
@immutable
abstract base class BedrockRecord {
  /// Snapshot and verify the wire discriminator.
  BedrockRecord(Map<String, dynamic> json, {String? type})
    : _json = _copy(json) {
    if (type != null && json['type'] != type) {
      throw FormatException('Expected Bedrock $type');
    }
  }
  final Map<String, dynamic> _json;
  static Map<String, dynamic> _copy(Map<String, dynamic> json) =>
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

  /// Returns an independent copy including unrecognized wire fields.
  Map<String, dynamic> toJson() => _copy(_json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BedrockRecord &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(_json, other._json);
  @override
  int get hashCode => Object.hash(runtimeType, mapDeepHashCode(_json));
  @override
  String toString() => '$runtimeType()';
}

/// Reads required fields, distinguishing explicit null from omission.
T bedrockField<T>(Map<String, dynamic> json, String name) {
  final value = json[name];
  if (json.containsKey(name) && value is T) return value;
  throw FormatException('Missing or invalid Bedrock field $name');
}
