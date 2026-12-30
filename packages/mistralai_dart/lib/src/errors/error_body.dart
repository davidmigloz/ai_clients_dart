import 'dart:convert';

/// Parses error message and details from response body.
(String, List<Object>) parseErrorBody(String body) {
  if (body.isEmpty) {
    return ('Unknown error', []);
  }

  try {
    final json = jsonDecode(body);
    if (json is Map<String, dynamic>) {
      // Mistral error format: {"message": "...", "request_id": "..."}
      // or {"detail": "..."} for validation errors
      final message = json['message'];
      if (message is String) {
        return (message, [json]);
      }

      final detail = json['detail'];
      if (detail is String) {
        return (detail, [json]);
      }
      if (detail is Map<String, dynamic> && detail['message'] is String) {
        return (detail['message'] as String, [json]);
      }
      if (detail is List) {
        // Validation error details
        return ('Validation error', [json]);
      }

      // Fallback to body
      return (body, []);
    }
    return (body, []);
  } catch (_) {
    return (body, []);
  }
}
