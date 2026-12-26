import '../errors/response_error.dart';

/// Sanitize in-band provider diagnostics before retaining the raw response.
void sanitizeGoogleDiagnostics(
  Map<String, dynamic> json,
  Set<String> credentials,
) {
  for (final name in ['cmek', 'storage']) {
    if (json[name] case {'status': final Map<String, dynamic> regions}) {
      for (final region in regions.values.whereType<Map<String, dynamic>>()) {
        if (region['error'] case final String error) {
          region['error'] = redactDiagnosticText(error, credentials);
        }
        if (region['failed_checks'] case final List<dynamic> checks) {
          for (final check in checks.whereType<Map<String, dynamic>>()) {
            if (check['message'] case final String message) {
              check['message'] = redactDiagnosticText(message, credentials);
            }
          }
        }
      }
    }
  }
}
