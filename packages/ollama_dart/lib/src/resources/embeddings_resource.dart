import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/embeddings/embed_request.dart';
import '../models/embeddings/embed_response.dart';
import '../utils/native_request.dart';
import 'base_resource.dart';

/// Resource for the Embeddings API.
///
/// Provides embedding generation for text and multimodal inputs.
class EmbeddingsResource extends ResourceBase {
  /// Creates an [EmbeddingsResource].
  EmbeddingsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Generates embeddings for one input or an ordered batch.
  ///
  /// The [request] contains the model and text, image or audio inputs.
  ///
  /// Returns an [EmbedResponse] containing the embedding vectors.
  ///
  /// Complete [abortTrigger] to cancel this request.
  Future<EmbedResponse> create({
    required EmbedRequest request,
    Future<void>? abortTrigger,
  }) async {
    final url = requestBuilder.buildUrl('/api/embed');

    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = encodeNativeRequest(request.toJson());

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return EmbedResponse.fromJson(responseBody);
  }
}
