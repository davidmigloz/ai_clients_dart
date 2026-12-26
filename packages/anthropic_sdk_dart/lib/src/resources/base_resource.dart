import 'package:http/http.dart' as http;

import '../client/config.dart';
import '../client/interceptor_chain.dart';
import '../client/request_builder.dart';

/// Base class for all API resources.
///
/// Provides shared infrastructure (config, HTTP client, interceptors, request
/// builder) to all resource implementations. Resources delegate actual
/// HTTP execution to the interceptor chain to maintain consistent auth, retry,
/// logging, and error handling behavior.
abstract class ResourceBase {
  /// Client configuration.
  final AnthropicConfig config;

  /// HTTP client for making requests.
  final http.Client httpClient;

  /// Interceptor chain for request/response processing.
  final InterceptorChain interceptorChain;

  /// Request builder for constructing HTTP requests.
  final RequestBuilder requestBuilder;

  /// Callback to check if the client has been closed.
  final void Function()? ensureNotClosed;

  /// Creates a [ResourceBase].
  ResourceBase({
    required this.config,
    required this.httpClient,
    required this.interceptorChain,
    required this.requestBuilder,
    this.ensureNotClosed,
  });
}

/// Lets a transport report that its provider cannot create Messages threads.
abstract interface class MessageThreadSupport {
  /// Throws [UnsupportedError] for a provider without server-held threads.
  void ensureMessageThreadsSupported();
}

/// Allows a provider transport to normalize a successful count response
/// without changing how Messages handles status codes and diagnostics.
abstract interface class TokenCountAdapter {
  /// Translate a native provider object into the Claude count format.
  Map<String, dynamic> adaptTokenCount(Map<String, dynamic> response);
}

/// Compose an endpoint requirement after resolving normal header precedence.
/// Explicit per-call selectors override client defaults, as on other routes.
Map<String, String> requiredBetaHeaders(
  ResourceBase resource,
  String feature, {
  List<String> betas = const [],
  String? workspaceId,
}) {
  final headers = resource.requestBuilder.buildHeaders(
    betas: betas,
    workspaceId: workspaceId,
  );
  headers['anthropic-beta'] = {
    for (final item in (headers['anthropic-beta'] ?? '').split(','))
      if (item.trim().isNotEmpty) item.trim(),
    feature,
  }.join(',');
  return headers;
}
