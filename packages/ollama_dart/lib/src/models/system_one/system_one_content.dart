import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '_system_one_helpers.dart';

/// Text or structured JSON submitted as System One state or instructions.
///
/// Objects and arrays are rendered as JSON text by the server, rather than
/// interpreted as chat messages or multimodal input. Submit images separately
/// through `SystemOneRequest.images`.
///
/// Variants: [SystemOneStringContent], [SystemOneObjectContent],
/// [SystemOneArrayContent] and [SystemOneScalarContent].
@immutable
sealed class SystemOneContent {
  const SystemOneContent();

  /// Creates content from text.
  const factory SystemOneContent.string(String value) = SystemOneStringContent;

  /// Creates content from a JSON object.
  factory SystemOneContent.object(Map<String, dynamic> value) =
      SystemOneObjectContent;

  /// Creates content from a JSON array.
  factory SystemOneContent.array(List<Object?> values) = SystemOneArrayContent;

  /// Creates a boolean, finite number or explicit null for compatible models.
  factory SystemOneContent.scalar(Object? value) = SystemOneScalarContent;

  /// Parses arbitrary JSON. Scalar support depends on the decision model.
  factory SystemOneContent.fromJson(
    Object? json, {
    String context = 'SystemOneContent',
  }) => switch (json) {
    final String value => SystemOneStringContent(value),
    final Map<Object?, Object?> value => SystemOneObjectContent(
      systemOneObject(value, context),
    ),
    final List<Object?> values => SystemOneArrayContent(values),
    null || bool() || num() => SystemOneScalarContent(json),
    _ => throw FormatException('$context must be JSON'),
  };

  /// Returns the JSON value expected by the API.
  Object? toJson();
}

/// System One content containing text.
@immutable
class SystemOneStringContent extends SystemOneContent {
  /// Creates text content.
  const SystemOneStringContent(this.value);

  /// The text to evaluate.
  final String value;

  /// Creates text content from JSON.
  factory SystemOneStringContent.fromJson(Object? json) =>
      SystemOneStringContent(systemOneString(json, 'SystemOneStringContent'));

  @override
  String toJson() => value;

  /// Creates a copy with replaced text.
  SystemOneStringContent copyWith({String? value}) =>
      SystemOneStringContent(value ?? this.value);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemOneStringContent && value == other.value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'SystemOneStringContent(value: $value)';
}

/// System One content containing an immutable JSON object.
@immutable
class SystemOneObjectContent extends SystemOneContent {
  /// Creates content and copies nested JSON collections.
  SystemOneObjectContent(Map<String, dynamic> value)
    : value =
          systemOneFreezeJson(value, 'SystemOneObjectContent.value')!
              as Map<String, dynamic>;

  /// The object to evaluate.
  final Map<String, dynamic> value;

  /// Creates object content from JSON.
  factory SystemOneObjectContent.fromJson(Object? json) =>
      SystemOneObjectContent(systemOneObject(json, 'SystemOneObjectContent'));

  @override
  Map<String, dynamic> toJson() => value;

  /// Creates a copy with a replaced object.
  SystemOneObjectContent copyWith({Map<String, dynamic>? value}) =>
      SystemOneObjectContent(value ?? this.value);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemOneObjectContent && systemOneJsonEqual(value, other.value);

  @override
  int get hashCode => systemOneJsonHash(value);

  @override
  String toString() => 'SystemOneObjectContent(value: ${value.length} entries)';
}

/// System One content containing an immutable JSON array.
@immutable
class SystemOneArrayContent extends SystemOneContent {
  /// Creates content and copies nested JSON collections.
  SystemOneArrayContent(List<Object?> values)
    : values =
          systemOneFreezeJson(values, 'SystemOneArrayContent.values')!
              as List<Object?>;

  /// The array to evaluate.
  final List<Object?> values;

  /// Creates array content from JSON.
  factory SystemOneArrayContent.fromJson(Object? json) {
    if (json is! List<Object?>) {
      throw const FormatException('SystemOneArrayContent must be an array');
    }
    return SystemOneArrayContent(json);
  }

  @override
  List<Object?> toJson() => values;

  /// Creates a copy with a replaced array.
  SystemOneArrayContent copyWith({List<Object?>? values}) =>
      SystemOneArrayContent(values ?? this.values);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemOneArrayContent &&
          systemOneJsonEqual(values, other.values);

  @override
  int get hashCode => systemOneJsonHash(values);

  @override
  String toString() => 'SystemOneArrayContent(values: ${values.length} items)';
}

/// A boolean, number or explicit null for models such as Nemotron Decision.
@immutable
final class SystemOneScalarContent extends SystemOneContent {
  /// Creates a scalar. Strings have their own [SystemOneStringContent] variant.
  SystemOneScalarContent(this.value) {
    final scalar = value;
    if (scalar != null &&
        scalar is! bool &&
        !(scalar is num && scalar.isFinite)) {
      throw const FormatException('Expected a boolean, finite number or null');
    }
  }

  /// The original JSON scalar, including explicit null.
  final Object? value;

  /// Decodes a scalar, rejecting text and collections.
  factory SystemOneScalarContent.fromJson(Object? json) =>
      SystemOneScalarContent(json);

  @override
  Object? toJson() => value;

  /// Replaces the scalar. Passing null sets an explicit JSON null.
  SystemOneScalarContent copyWith({Object? value = unsetCopyWithValue}) =>
      SystemOneScalarContent(
        identical(value, unsetCopyWithValue) ? this.value : value,
      );

  @override
  bool operator ==(Object other) =>
      other is SystemOneScalarContent && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'SystemOneScalarContent(value: $value)';
}
