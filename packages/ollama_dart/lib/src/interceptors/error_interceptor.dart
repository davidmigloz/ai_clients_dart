import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../utils/http_diagnostics.dart';
import 'interceptor.dart';

/// Interceptor that transforms HTTP errors into typed exceptions.
class ErrorInterceptor implements Interceptor {
  /// Creates an [ErrorInterceptor].
  const ErrorInterceptor({this.redactionList = const []});

  /// Additional sensitive header names.
  final List<String> redactionList;

  @override
  Future<http.Response> intercept(
    RequestContext context,
    InterceptorNext next,
  ) async {
    final startTime = DateTime.now();
    final response = await next(context);

    // Check for error status codes
    if (response.statusCode >= 300) {
      final latency = DateTime.now().difference(startTime);
      throw _createException(context, response, latency);
    }

    return response;
  }

  /// Creates an appropriate exception for the response.
  OllamaException _createException(
    RequestContext context,
    http.Response response,
    Duration latency,
  ) {
    final requestMetadata = RequestMetadata(
      method: context.request.method,
      url: diagnosticUrl(context.request.url),
      headers: diagnosticHeaders(context.request.headers, redactionList),
      correlationId:
          context.metadata['correlationId'] as String? ??
          visibleRequestId(context.request, redactionList) ??
          'unknown',
      timestamp: DateTime.now(),
    );

    final hint = signInHint(response.body);
    final responseMetadata = ResponseMetadata(
      statusCode: response.statusCode,
      headers: diagnosticHeaders(response.headers, redactionList),
      bodyExcerpt: response.statusCode == 401 || hint != null
          ? '[REDACTED]'
          : _truncateBody(response.body),
      latency: latency,
    );

    // Parse error message from response body
    final (message, details) = _parseErrorBody(response.body);

    // Handle authentication errors
    if (response.statusCode == 401) {
      return AuthenticationException(
        signinUrl: hint,
        message: message,
        details: details,
        requestMetadata: requestMetadata,
        responseMetadata: responseMetadata,
      );
    }

    // Handle rate limiting
    if (response.statusCode == 429) {
      return RateLimitException(
        statusCode: response.statusCode,
        message: message,
        details: details,
        requestMetadata: requestMetadata,
        responseMetadata: responseMetadata,
        retryAfter: _parseRetryAfter(response.headers),
      );
    }

    // General API error
    return ApiException(
      statusCode: response.statusCode,
      message: message,
      details: details,
      requestMetadata: requestMetadata,
      responseMetadata: responseMetadata,
    );
  }

  /// Parses error message and details from response body.
  (String, List<Object>) _parseErrorBody(String body) {
    if (body.isEmpty) {
      return ('Unknown error', []);
    }

    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic>) {
        // Ollama error format: {"error": "message"}
        final error = json['error'];
        if (error is String) {
          return (error, []);
        }
        if (error is Map) {
          return (
            error['message']?.toString() ?? 'Unknown error',
            [Map<String, dynamic>.from(error)..remove('signin_url')],
          );
        }
        if (json.containsKey('signin_url')) {
          return ('Authentication required', []);
        }
        return (body, []);
      }
      return (body, []);
    } catch (_) {
      return (body, []);
    }
  }

  /// Parses Retry-After header.
  DateTime? _parseRetryAfter(Map<String, String> headers) {
    final retryAfter = headers['retry-after'] ?? headers['Retry-After'];
    if (retryAfter == null) return null;

    // Try parsing as seconds
    final seconds = int.tryParse(retryAfter);
    if (seconds != null) {
      return DateTime.now().add(Duration(seconds: seconds));
    }

    // Try parsing as HTTP date
    try {
      return DateTime.parse(retryAfter);
    } catch (_) {
      return null;
    }
  }

  /// Truncates body to 200 characters.
  String _truncateBody(String body) {
    if (body.length <= 200) return body;
    return '${body.substring(0, 200)}...';
  }
}
