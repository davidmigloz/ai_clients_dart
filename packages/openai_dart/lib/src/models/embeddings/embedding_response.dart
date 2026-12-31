import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// A response from the embeddings API.
///
/// Contains the generated embeddings along with token usage information.
///
/// ## Example
///
/// ```dart
/// final response = await client.embeddings.create(request);
///
/// for (final embedding in response.data) {
///   print('Embedding ${embedding.index}: ${embedding.embedding.length} dims');
/// }
///
/// if (response.usage != null) {
///   print('Used ${response.usage!.totalTokens} tokens');
/// }
/// ```
@immutable
class EmbeddingResponse {
  /// Creates an [EmbeddingResponse].
  const EmbeddingResponse({
    required this.object,
    required this.data,
    required this.model,
    this.usage,
  });

  /// Creates an [EmbeddingResponse] from JSON.
  factory EmbeddingResponse.fromJson(Map<String, dynamic> json) {
    return EmbeddingResponse(
      object: json['object'] as String,
      data: (json['data'] as List<dynamic>)
          .map((e) => Embedding.fromJson(e as Map<String, dynamic>))
          .toList(),
      model: json['model'] as String,
      usage: json['usage'] != null
          ? EmbeddingUsage.fromJson(json['usage'] as Map<String, dynamic>)
          : null,
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of embeddings generated.
  final List<Embedding> data;

  /// The model used for generating embeddings.
  final String model;

  /// Token usage statistics.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., Together AI
  /// doesn't return `usage` with some models).
  final EmbeddingUsage? usage;

  /// Gets the first embedding vector.
  ///
  /// Convenient when embedding a single input.
  List<double> get firstEmbedding => data.first.embedding;

  /// Creates a copy with the given fields replaced.
  EmbeddingResponse copyWith({
    String? object,
    List<Embedding>? data,
    String? model,
    Object? usage = unsetCopyWithValue,
  }) {
    return EmbeddingResponse(
      object: object ?? this.object,
      data: data ?? this.data,
      model: model ?? this.model,
      usage: usage == unsetCopyWithValue
          ? this.usage
          : usage as EmbeddingUsage?,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'object': object,
    'data': data.map((e) => e.toJson()).toList(),
    'model': model,
    if (usage != null) 'usage': usage!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EmbeddingResponse &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          listsEqual(data, other.data) &&
          model == other.model &&
          usage == other.usage;

  @override
  int get hashCode => Object.hash(object, Object.hashAll(data), model, usage);

  @override
  String toString() =>
      'EmbeddingResponse(object: $object, data: ${data.length} items, '
      'model: $model, usage: $usage)';
}

/// A single embedding object.
///
/// Contains the embedding vector and its index in the input list.
@immutable
class Embedding {
  /// Creates an [Embedding].
  const Embedding({
    required this.object,
    required this.embedding,
    required this.index,
  }) : _encoded = null;

  const Embedding._encoded(
    this.object,
    this.index,
    this.embedding,
    this._encoded,
  );
  final String? _encoded;

  /// Creates an [Embedding] from JSON.
  factory Embedding.fromJson(Map<String, dynamic> json) {
    if (json['embedding'] case final String encoded) {
      final Uint8List bytes;
      try {
        bytes = base64Decode(encoded);
      } on FormatException {
        throw const FormatException('Invalid base64 embedding');
      }
      if (bytes.isEmpty || bytes.length % 4 != 0) {
        throw const FormatException('Expected a non-empty float32 vector');
      }
      final data = ByteData.sublistView(bytes);
      final vector = List<double>.generate(
        bytes.length ~/ 4,
        (i) => data.getFloat32(i * 4, Endian.little),
      );
      if (vector.any((value) => !value.isFinite)) {
        throw const FormatException('Expected finite embedding values');
      }
      return Embedding._encoded(
        json['object'] as String,
        json['index'] as int,
        List<double>.unmodifiable(vector),
        encoded,
      );
    }
    return Embedding(
      object: json['object'] as String,
      embedding: (json['embedding'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList(),
      index: json['index'] as int,
    );
  }

  /// The object type (always "embedding").
  final String object;

  /// The embedding vector.
  ///
  /// A list of floats representing the semantic meaning of the input.
  /// Base64 responses expose a read-only list decoded from little-endian
  /// float32 bytes. Serialization preserves the encoded value.
  /// The length depends on the model and any dimensions parameter.
  final List<double> embedding;

  /// The index of this embedding in the input list.
  final int index;

  /// The number of dimensions in this embedding.
  int get dimensions => embedding.length;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'object': object,
    'embedding': _encoded ?? embedding,
    'index': index,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Embedding &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          index == other.index &&
          listsEqual(embedding, other.embedding) &&
          _encoded == other._encoded;

  @override
  int get hashCode => Object.hash(object, index, listHash(embedding), _encoded);

  @override
  String toString() => 'Embedding(index: $index, dimensions: $dimensions)';
}

/// Token usage statistics for an embedding request.
@immutable
class EmbeddingUsage {
  /// Creates an [EmbeddingUsage].
  const EmbeddingUsage({required this.promptTokens, required this.totalTokens});

  /// Creates an [EmbeddingUsage] from JSON.
  factory EmbeddingUsage.fromJson(Map<String, dynamic> json) {
    return EmbeddingUsage(
      promptTokens: json['prompt_tokens'] as int,
      totalTokens: json['total_tokens'] as int,
    );
  }

  /// The number of tokens in the input.
  final int promptTokens;

  /// The total number of tokens used.
  final int totalTokens;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'prompt_tokens': promptTokens,
    'total_tokens': totalTokens,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EmbeddingUsage &&
          runtimeType == other.runtimeType &&
          promptTokens == other.promptTokens &&
          totalTokens == other.totalTokens;

  @override
  int get hashCode => Object.hash(promptTokens, totalTokens);

  @override
  String toString() =>
      'EmbeddingUsage(promptTokens: $promptTokens, totalTokens: $totalTokens)';
}
