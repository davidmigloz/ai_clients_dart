import 'package:http/http.dart' as http;

import '../../auth/auth_provider.dart';
import '../base_resource.dart';

/// A failure reported by the Mistral gateway in a Proxy-Status header.
///
/// Upstream HTTP errors are returned directly to the caller.
class ConnectorGatewayException implements Exception {
  /// Creates a gateway exception.
  const ConnectorGatewayException(
    this.statusCode,
    this.error, {
    this.proxyStatusCode,
    this.details,
  });

  /// HTTP response status.
  final int statusCode;

  /// Gateway error token.
  final String error;

  /// Optional gateway status code.
  final int? proxyStatusCode;

  /// Gateway diagnostics. Treat as sensitive.
  final String? details;

  @override
  String toString() => 'ConnectorGatewayException($statusCode)';
}

/// Sends raw requests through one configured connector.
///
/// Returns the unbuffered response, including upstream errors. Consume or
/// cancel the response stream. This transport never retries side effects.
/// Pass decoded path segments and query parameters separately.
class ConnectorGateway {
  /// Binds this transport to one connector.
  ConnectorGateway(
    this._resource,
    String connectorIdOrName, {
    this.credentialsName,
  }) : _reference = _segment(connectorIdOrName);

  final ResourceBase _resource;
  final String _reference;

  /// Optional named credentials stored on the connector.
  final String? credentialsName;

  static String _segment(String part) {
    if (part.isEmpty ||
        part == '.' ||
        part == '..' ||
        part.contains(RegExp(r'[/\\%?#]'))) {
      throw ArgumentError('Expected a decoded connector path segment.');
    }
    return Uri.encodeComponent(part);
  }

  /// Calls the HTTP connector, for example with path segments
  /// `['projects', '123']`. Repeated query parameters are supported.
  Future<http.StreamedResponse> send(
    String method, {
    List<String> pathSegments = const [],
    Map<String, dynamic>? query,
    Map<String, String> headers = const {},
    List<int>? body,
  }) => _send(method, 'http', pathSegments, query, headers, body);

  /// Forwards an MCP message or opens the MCP event stream. The caller
  /// manages JSON-RPC, Accept, session and protocol version headers.
  Future<http.StreamedResponse> sendMcp(
    String method, {
    Map<String, String> headers = const {},
    List<int>? body,
  }) => _send(method, 'mcp', const [], null, headers, body);

  Future<http.StreamedResponse> _send(
    String method,
    String protocol,
    List<String> segments,
    Map<String, dynamic>? query,
    Map<String, String> headers,
    List<int>? body,
  ) async {
    _resource.ensureNotClosed?.call();
    final path = [
      '/v1/connectors-gateway',
      _reference,
      protocol,
      ...segments.map(_segment),
    ].join('/');
    final uri = _resource.requestBuilder.buildUrl(path, queryParams: query);
    const reserved = {
      'authorization',
      'x-api-key',
      'host',
      'x-credentials-name',
      'proxy-authorization',
      'cookie',
    };
    if (headers.keys.any((h) => reserved.contains(h.toLowerCase()))) {
      throw ArgumentError(
        'Connector authentication and routing headers are reserved.',
      );
    }
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll(_resource.requestBuilder.buildHeaders());
    request.headers.removeWhere((k, v) => reserved.contains(k.toLowerCase()));
    request.headers.addAll(headers);
    if (body != null) request.bodyBytes = body;
    final credentials = await _resource.config.authProvider?.getCredentials();
    if (credentials is BearerTokenCredentials) {
      request.headers['Authorization'] = 'Bearer ${credentials.token}';
    }
    if (credentialsName != null) {
      request.headers['x-credentials-name'] = credentialsName!;
    }
    _resource.ensureNotClosed?.call();
    final response = await _resource.httpClient
        .send(request)
        .timeout(_resource.config.timeout);
    if (response.statusCode >= 400) {
      final failure = _failure(response);
      if (failure != null) {
        await response.stream.listen(null).cancel();
        throw failure;
      }
    }
    return response;
  }

  static ConnectorGatewayException? _failure(http.StreamedResponse response) {
    final status = response.headers['proxy-status'];
    if (status == null) return null;
    for (final member in _split(status, ',')) {
      final params = _split(member, ';').iterator;
      if (!params.moveNext() || params.current != 'connectors-gateway') {
        continue;
      }
      final fields = <String, String>{};
      while (params.moveNext()) {
        final item = params.current;
        final eq = item.indexOf('=');
        if (eq < 1) continue;
        final value = item.substring(eq + 1).trim();
        fields[item.substring(0, eq).trim()] =
            value.length >= 2 && value.startsWith('"') && value.endsWith('"')
            ? value
                  .substring(1, value.length - 1)
                  .replaceAllMapped(RegExp(r'\\(.)'), (m) => m[1]!)
            : value;
      }
      final error = fields['error'];
      if (error != null) {
        return ConnectorGatewayException(
          response.statusCode,
          error,
          proxyStatusCode: int.tryParse(fields['status-code'] ?? ''),
          details: fields['details'],
        );
      }
    }
    return null;
  }

  // Proxy-Status allows quoted strings containing commas and semicolons.
  static Iterable<String> _split(String value, String delimiter) sync* {
    var quoted = false;
    var start = 0;
    for (var i = 0; i < value.length; i++) {
      if (quoted && value[i] == r'\') {
        i++;
        continue;
      }
      if (value[i] == '"') quoted = !quoted;
      if (!quoted && value[i] == delimiter) {
        yield value.substring(start, i).trim();
        start = i + 1;
      }
    }
    yield value.substring(start).trim();
  }
}
