import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '_system_one_helpers.dart';

/// Optional descriptions for the false and true outcomes of a Noul question.
///
/// Omitted descriptions use model defaults. Use [SystemOneNoulCriteria.fromJson] for
/// arbitrary descriptions, including explicit nulls, on compatible models.
@immutable
class SystemOneNoulCriteria {
  /// Creates descriptions for either or both outcomes.
  const SystemOneNoulCriteria({
    String? falseDescription,
    String? trueDescription,
  }) : _values = null,
       _falseText = falseDescription,
       _trueText = trueDescription;

  const SystemOneNoulCriteria._(this._values)
    : _falseText = null,
      _trueText = null;
  final String? _falseText;
  final String? _trueText;
  final Map<String, dynamic>? _values;

  /// Text description of the false outcome, or null for omitted or non-text values.
  String? get falseDescription => switch (_values?['false']) {
    final String text => text,
    _ => _falseText,
  };

  /// Text description of the true outcome, or null for omitted or non-text values.
  String? get trueDescription => switch (_values?['true']) {
    final String text => text,
    _ => _trueText,
  };

  /// Decodes ordered descriptions. Only the two outcome keys are valid.
  factory SystemOneNoulCriteria.fromJson(Map<String, dynamic> json) {
    if (json.keys.any((key) => key != 'false' && key != 'true')) {
      throw const FormatException('Expected only false and true outcomes');
    }
    return SystemOneNoulCriteria._(
      systemOneFreezeJson(json, 'SystemOneNoulCriteria')!
          as Map<String, dynamic>,
    );
  }

  /// Returns all supplied JSON descriptions including explicit null values.
  Map<String, dynamic> toJson() => _values == null
      ? {
          if (falseDescription != null) 'false': falseDescription,
          if (trueDescription != null) 'true': trueDescription,
        }
      : {..._values};

  /// Replaces descriptions, retaining omitted values. Null clears the key.
  SystemOneNoulCriteria copyWith({
    Object? falseDescription = unsetCopyWithValue,
    Object? trueDescription = unsetCopyWithValue,
  }) {
    final values = {...toJson()};
    void replace(String key, Object? value) {
      if (identical(value, unsetCopyWithValue)) return;
      if (value == null) {
        values.remove(key);
      } else {
        values[key] = value;
      }
    }

    replace('false', falseDescription);
    replace('true', trueDescription);
    return SystemOneNoulCriteria.fromJson(values);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemOneNoulCriteria &&
          systemOneJsonEqual(toJson(), other.toJson());

  @override
  int get hashCode => systemOneJsonHash(toJson());

  @override
  String toString() => 'SystemOneNoulCriteria(${toJson().length} entries)';
}
