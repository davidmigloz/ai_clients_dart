import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../client/anthropic_client.dart';
import '../../errors/response_error.dart';
import '../base_resource.dart';
import '../streaming_resource.dart';

/// Internal control-plane transport. Selector qualifiers never enter URLs.
final class BedrockTransport extends ResourceBase with StreamingResource {
  /// Uses the same middleware and close guard as the provider client.
  BedrockTransport(AnthropicClient client)
    : super(
        config: client.config,
        httpClient: client.httpClient,
        interceptorChain: client.interceptorChain,
        requestBuilder: client.requestBuilder,
        ensureNotClosed: client.agents.ensureNotClosed,
      );

  /// Combines the caller's selectors with the Bedrock Managed Agents beta.
  Map<String, String> headers(List<String> betas) {
    final headers = requestBuilder.buildHeaders(includeWorkspace: false);
    headers['anthropic-beta'] = {
      for (final source in [
        if (headers['anthropic-beta'] case final String value) value,
        ...betas,
      ])
        for (final value in source.split(','))
          if (value.trim().isNotEmpty) value.trim(),
      'managed-agents-2026-04-01',
    }.join(',');
    return headers;
  }

  /// Send the native JSON body. The provider signs the final request.
  Future<T> send<T>(
    String method,
    String path,
    T Function(Map<String, dynamic>) decode, {
    required List<String> betas,
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final request =
        http.Request(
            method,
            requestBuilder.buildUrl('/v1/$path', queryParams: query),
          )
          ..followRedirects = false
          ..headers.addAll(headers(betas));
    if (body != null) request.body = jsonEncode(body);
    final response = await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
      redirectErrorMessage: 'Unexpected Bedrock redirect',
    );
    return decodeApiJsonResponse(response, decode);
  }
}
