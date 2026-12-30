import 'dart:convert';

import 'package:http/http.dart' as http;

/// Retain rate-limit guidance if the error body breaks or stalls.
///
/// Never interpret partial bytes as a complete server error.
http.Response? rateLimitHeaders(http.StreamedResponse response) =>
    response.statusCode == 429
    ? http.Response.bytes(
        const [],
        response.statusCode,
        headers: response.headers,
        request: response.request,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      )
    : null;

/// Keep the HTTP status and headers when an error body cannot be decoded.
///
/// Do not infer sign-in links or other details from damaged text.
String errorResponseBody(http.Response response) {
  try {
    return response.body;
  } on FormatException {
    return '';
  }
}

const _sensitive = [
  'authorization',
  'token',
  'secret',
  'password',
  'bearer',
  'cookie',
  'api-key',
  'apikey',
  'api_key',
  'location',
];

bool _private(String key, List<String> extra) {
  final name = key.toLowerCase();
  return _sensitive.any(name.contains) ||
      extra.any((field) => name.contains(field.toLowerCase()));
}

/// Keep private caller IDs on the wire and use a separate ID in diagnostics.
String? visibleRequestId(http.BaseRequest request, List<String> extra) =>
    _private('X-Request-ID', extra) ? null : request.headers['X-Request-ID'];

/// Strip query, fragment and URI credentials before logging a request.
Uri diagnosticUrl(Uri uri) => Uri(
  scheme: uri.scheme,
  host: uri.host,
  port: uri.hasPort ? uri.port : null,
  path: uri.path,
);

/// Redact built-in secrets even if the caller configures a custom list.
Map<String, String> diagnosticHeaders(
  Map<String, String> headers,
  List<String> extra,
) => headers.map(
  (key, value) => MapEntry(key, _private(key, extra) ? '[REDACTED]' : value),
);

/// Never allow a transport to automatically forward credentials to a redirect.
bool allowRedirects(http.BaseRequest request, List<String> extra) =>
    request.followRedirects &&
    request.url.userInfo.isEmpty &&
    !request.url.hasQuery &&
    !request.headers.keys.any((key) => _private(key, extra));

/// Ollama can return a sign-in hint with a 401. Never follow it automatically.
String? signInHint(String body) {
  try {
    final json = jsonDecode(body);
    if (json case {'signin_url': final String url}) return url;
    if (json case {'error': {'signin_url': final String url}}) return url;
  } on FormatException {
    return null;
  }
  return null;
}

/// HTTP clients may repeat the full URI in both message and uri.
Object transportError(Object error) {
  if (error is! http.ClientException) return error;
  final uri = error.uri;
  if (uri == null) return error;
  final safe = diagnosticUrl(uri);
  if (uri == safe) return error;
  if (error is http.RequestAbortedException) {
    return http.RequestAbortedException(safe);
  }
  return http.ClientException('HTTP transport failed', safe);
}
