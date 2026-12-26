/// Avoid logging credentials from a base URL or opaque query parameters.
String diagnosticRequestUrl(Uri uri) =>
    uri.hasQuery || uri.userInfo.isNotEmpty || uri.hasFragment
    ? '[REDACTED]'
    : uri.toString();
