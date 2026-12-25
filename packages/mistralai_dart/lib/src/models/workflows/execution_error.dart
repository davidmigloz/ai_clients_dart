import 'package:meta/meta.dart';

/// Execution Error.
@immutable
class ExecutionError {
  /// Creates a [ExecutionError].
  const ExecutionError({required this.code, required this.detail});

  /// The error code, such as WF_1116
  final String code;

  /// What stopped the execution, and what to do about it
  final String detail;

  /// Decodes a complete API payload.
  factory ExecutionError.fromJson(Map<String, dynamic> json) {
    if (json['code'] == null) {
      throw const FormatException('ExecutionError: missing code');
    }
    if (json['detail'] == null) {
      throw const FormatException('ExecutionError: missing detail');
    }
    return ExecutionError(
      code: json['code'] as String,
      detail: json['detail'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'code': code, 'detail': detail};
  }

  /// Creates a copy with the supplied values.
  ExecutionError copyWith({String? code, String? detail}) =>
      ExecutionError(code: code ?? this.code, detail: detail ?? this.detail);

  @override
  bool operator ==(Object other) =>
      other is ExecutionError && code == other.code && detail == other.detail;

  @override
  int get hashCode => Object.hashAll([code, detail]);

  @override
  String toString() =>
      'ExecutionError('
      'code: $code, '
      'detailLength: ${detail.length})';
}
