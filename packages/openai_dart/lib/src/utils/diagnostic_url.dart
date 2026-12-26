import 'package:http/http.dart' as http;

/// Avoid logging credentials from a base URL or opaque query parameters.
String diagnosticRequestUrl(Uri uri) =>
    uri.hasQuery || uri.userInfo.isNotEmpty || uri.hasFragment
    ? '[REDACTED]'
    : uri.toString();

/// A ClientException can include a copy of the URI in its message and
/// append it again in toString. Keep the network retry and abort categories.
Object protectTransportFailure(Uri request, Object error) {
  if (error is! http.ClientException) return error;
  final uri = error.uri ?? request;
  if (!uri.hasQuery &&
      uri.userInfo.isEmpty &&
      !uri.hasFragment &&
      !request.hasQuery &&
      request.userInfo.isEmpty &&
      !request.hasFragment) {
    return error;
  }
  if (error is http.RequestAbortedException) {
    return http.RequestAbortedException();
  }
  return http.ClientException('HTTP transport failed');
}
