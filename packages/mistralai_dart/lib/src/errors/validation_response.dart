import 'package:meta/meta.dart';

import '../models/common/copy_with_sentinel.dart';
import '../models/common/equality_helpers.dart';
import 'exceptions.dart';

/// One invalid request field. Locations contain field names and list indices.
@immutable
final class ValidationErrorDetail {
  /// Creates a field error.
  const ValidationErrorDetail({
    required this.loc,
    required this.msg,
    required this.type,
  });

  /// Path to the invalid field.
  final List<Object> loc;

  /// Server explanation. Treat this as private diagnostic information.
  final String msg;

  /// Server validation rule.
  final String type;

  /// Reads only the public fields, omitting legacy echoed inputs and context.
  factory ValidationErrorDetail.fromJson(Map<String, dynamic> json) {
    if (json case {
      'loc': final List<dynamic> loc,
      'msg': final String msg,
      'type': final String type,
    } when loc.every((v) => v is String || v is int)) {
      return ValidationErrorDetail(
        loc: List<Object>.unmodifiable(loc.cast<Object>()),
        msg: msg,
        type: type,
      );
    }
    throw const FormatException('Invalid validation detail.');
  }

  /// Serializes the public fields.
  Map<String, dynamic> toJson() => {'loc': loc, 'msg': msg, 'type': type};

  /// Copies this detail with replacements.
  ValidationErrorDetail copyWith({
    List<Object>? loc,
    String? msg,
    String? type,
  }) => ValidationErrorDetail(
    loc: loc ?? this.loc,
    msg: msg ?? this.msg,
    type: type ?? this.type,
  );

  @override
  bool operator ==(Object other) =>
      other is ValidationErrorDetail &&
      valuesDeepEqual(loc, other.loc) &&
      msg == other.msg &&
      type == other.type;

  @override
  int get hashCode => Object.hash(valueDeepHashCode(loc), msg, type);
}

/// Structured HTTP 422 information from an inference request.
@immutable
final class RequestValidationErrorResponse {
  /// Creates a validation response.
  const RequestValidationErrorResponse({
    required this.code,
    required this.message,
    required this.type,
    required this.detail,
    this.param,
    this.object = 'Error',
  });

  /// Numeric API error code.
  final int code;

  /// Server explanation.
  final String message;

  /// API error type.
  final String type;

  /// All invalid fields in request order.
  final List<ValidationErrorDetail> detail;

  /// First invalid parameter, when available.
  final String? param;

  /// Response object label.
  final String object;

  /// Reads the current inference error envelope.
  factory RequestValidationErrorResponse.fromJson(Map<String, dynamic> json) {
    if (json
        case {
          'code': final int code,
          'message': final String message,
          'type': final String type,
          'detail': final List<dynamic> detail,
        }
        when (json['param'] == null || json['param'] is String) &&
            (!json.containsKey('object') || json['object'] is String)) {
      return RequestValidationErrorResponse(
        code: code,
        message: message,
        type: type,
        detail: detail.map((row) {
          if (row is! Map<String, dynamic>) {
            throw const FormatException('Invalid validation detail.');
          }
          return ValidationErrorDetail.fromJson(row);
        }).toList(),
        param: json['param'] as String?,
        object: json['object'] as String? ?? 'Error',
      );
    }
    throw const FormatException('Invalid validation response.');
  }

  /// Serializes the public fields.
  Map<String, dynamic> toJson() => {
    'code': code,
    'message': message,
    'type': type,
    'detail': detail.map((v) => v.toJson()).toList(),
    'param': ?param,
    'object': object,
  };

  /// Copies this error. Pass null to clear [param].
  RequestValidationErrorResponse copyWith({
    int? code,
    String? message,
    String? type,
    List<ValidationErrorDetail>? detail,
    Object? param = unsetCopyWithValue,
    String? object,
  }) => RequestValidationErrorResponse(
    code: code ?? this.code,
    message: message ?? this.message,
    type: type ?? this.type,
    detail: detail ?? this.detail,
    param: param == unsetCopyWithValue ? this.param : param as String?,
    object: object ?? this.object,
  );

  @override
  bool operator ==(Object other) =>
      other is RequestValidationErrorResponse &&
      code == other.code &&
      message == other.message &&
      type == other.type &&
      valuesDeepEqual(detail, other.detail) &&
      param == other.param &&
      object == other.object;

  @override
  int get hashCode => Object.hash(
    code,
    message,
    type,
    valueDeepHashCode(detail),
    param,
    object,
  );
}

/// Typed access without changing the existing [ApiException] interface.
extension InferenceValidation on ApiException {
  /// The structured 422 response, or null for other, historical or malformed
  /// replies. Raw [ApiException.details] may include sensitive inputs.
  RequestValidationErrorResponse? get validationError {
    if (statusCode != 422 || details.isEmpty) return null;
    final data = details.first;
    if (data is! Map<String, dynamic>) return null;
    try {
      return RequestValidationErrorResponse.fromJson(data);
    } on FormatException {
      return null;
    }
  }
}
