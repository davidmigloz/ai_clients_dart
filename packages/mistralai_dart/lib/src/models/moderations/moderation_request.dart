import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

import '../content/content_part.dart';

/// Request to moderate text, or text and image chunks on compatible models.
@immutable
class ModerationRequest {
  /// The model to use for moderation.
  final String model;

  /// Input texts, including the text of a scalar input when present.
  final List<String> input;

  /// Optional metadata for the request.
  final Map<String, dynamic>? metadata;

  /// Named moderation queries. Omit to use the model's default categories.
  final Map<String, String>? queries;

  /// A single multimodal input, or null for text arrays and batches.
  final List<ContentPart>? chunks;

  /// Multiple multimodal inputs, or null for text and single inputs.
  final List<List<ContentPart>>? chunkBatch;

  final bool _scalarInput;

  /// Creates a request with an array of input texts.
  const ModerationRequest({
    this.model = 'mistral-moderation-2603',
    required this.input,
    this.metadata,
    this.queries,
  }) : chunks = null,
       chunkBatch = null,
       _scalarInput = false;

  /// Moderates one sequence of text and image parts.
  const ModerationRequest.chunks({
    required List<ContentPart> input,
    this.model = 'mistral-moderation-2603',
    this.metadata,
    this.queries,
  }) : chunks = input,
       chunkBatch = null,
       input = const [],
       _scalarInput = false;

  /// Moderates a batch of text and image sequences.
  const ModerationRequest.chunkBatch({
    required List<List<ContentPart>> input,
    this.model = 'mistral-moderation-2603',
    this.metadata,
    this.queries,
  }) : chunkBatch = input,
       chunks = null,
       input = const [],
       _scalarInput = false;

  static List<ContentPart> _parseParts(List<Object?> items) => items.map((
    item,
  ) {
    if (item is! Map<String, dynamic> ||
        !switch (item) {
          {'type': 'text', 'text': String()} ||
          {'type': 'image_url', 'image_url': String()} ||
          {'type': 'image_url', 'image_url': {'url': String()}} => true,
          _ => false,
        }) {
      throw const FormatException('Expected a text or image moderation chunk.');
    }
    return ContentPart.fromJson(item);
  }).toList();

  static List<Map<String, dynamic>> _encodeParts(List<ContentPart> parts) =>
      parts.map((part) {
        if (part is! TextContentPart && part is! ImageUrlContentPart) {
          throw ArgumentError('Only text and image parts can be moderated.');
        }
        return part.toJson();
      }).toList();

  ModerationRequest._text({
    required this.model,
    required String text,
    this.metadata,
    this.queries,
  }) : chunks = null,
       chunkBatch = null,
       input = [text],
       _scalarInput = true;

  /// Creates a request for one input, serialized as a one-element array.
  factory ModerationRequest.single({
    String model = 'mistral-moderation-2603',
    required String input,
    Map<String, dynamic>? metadata,
    Map<String, String>? queries,
  }) => ModerationRequest(
    model: model,
    input: [input],
    metadata: metadata,
    queries: queries,
  );

  /// Creates a request for one input, serialized as a string.
  factory ModerationRequest.text({
    String model = 'mistral-moderation-2603',
    required String input,
    Map<String, dynamic>? metadata,
    Map<String, String>? queries,
  }) => ModerationRequest._text(
    model: model,
    text: input,
    metadata: metadata,
    queries: queries,
  );

  /// Creates a [ModerationRequest] from JSON.
  factory ModerationRequest.fromJson(Map<String, dynamic> json) {
    final model = json['model'] as String? ?? 'mistral-moderation-2603';
    final metadata = json['metadata'] as Map<String, dynamic>?;
    final queriesJson = json['queries'];
    final queries = queriesJson == null
        ? null
        : Map<String, String>.from(queriesJson as Map<Object?, Object?>);
    if (queries != null && queries.isEmpty) {
      throw const FormatException('Moderation queries must not be empty');
    }
    final input = json['input'];
    return switch (input) {
      final String text => ModerationRequest._text(
        model: model,
        text: text,
        metadata: metadata,
        queries: queries,
      ),
      final List<Object?> parts when parts.isNotEmpty && parts.first is Map =>
        ModerationRequest.chunks(
          model: model,
          input: _parseParts(parts),
          metadata: metadata,
          queries: queries,
        ),
      final List<Object?> batch when batch.isNotEmpty && batch.first is List =>
        ModerationRequest.chunkBatch(
          model: model,
          input: batch.map((items) {
            if (items is! List<Object?>) {
              throw const FormatException('Expected a moderation chunk list.');
            }
            return _parseParts(items);
          }).toList(),
          metadata: metadata,
          queries: queries,
        ),
      final List<Object?> texts => ModerationRequest(
        model: model,
        input: List<String>.from(texts),
        metadata: metadata,
        queries: queries,
      ),
      _ => throw const FormatException(
        'Expected a string or array of text inputs',
      ),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if (queries != null && queries!.isEmpty) {
      throw ArgumentError('Moderation queries must not be empty');
    }

    return {
      'model': model,
      'input': chunks != null
          ? _encodeParts(chunks!)
          : chunkBatch?.map(_encodeParts).toList() ??
                (_scalarInput ? input.single : input),
      if (metadata != null) 'metadata': metadata,
      if (queries != null) 'queries': queries,
    };
  }

  /// Creates a copy with replaced values.
  ///
  /// Passing [input] uses the array representation.
  ModerationRequest copyWith({
    String? model,
    List<String>? input,
    Object? metadata = unsetCopyWithValue,
    Object? queries = unsetCopyWithValue,
  }) {
    final nextModel = model ?? this.model;
    final nextMetadata = metadata == unsetCopyWithValue
        ? this.metadata
        : metadata == null
        ? null
        : Map<String, dynamic>.from(metadata as Map<Object?, Object?>);
    final nextQueries = queries == unsetCopyWithValue
        ? this.queries
        : queries == null
        ? null
        : Map<String, String>.from(queries as Map<Object?, Object?>);
    if (input == null && chunks != null) {
      return ModerationRequest.chunks(
        input: chunks!,
        model: nextModel,
        queries: nextQueries,
        metadata: nextMetadata,
      );
    }
    if (input == null && chunkBatch != null) {
      return ModerationRequest.chunkBatch(
        input: chunkBatch!,
        model: nextModel,
        queries: nextQueries,
        metadata: nextMetadata,
      );
    }
    return input == null && _scalarInput
        ? ModerationRequest._text(
            model: nextModel,
            text: this.input.single,
            metadata: nextMetadata,
            queries: nextQueries,
          )
        : ModerationRequest(
            model: nextModel,
            input: input ?? this.input,
            metadata: nextMetadata,
            queries: nextQueries,
          );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModerationRequest &&
          valuesDeepEqual(chunks, other.chunks) &&
          valuesDeepEqual(chunkBatch, other.chunkBatch) &&
          model == other.model &&
          _scalarInput == other._scalarInput &&
          listsEqual(input, other.input) &&
          mapsEqual(queries, other.queries) &&
          mapsDeepEqual(metadata, other.metadata);

  @override
  int get hashCode => Object.hash(
    model,
    _scalarInput,
    listHash(input),
    valueDeepHashCode(chunks),
    valueDeepHashCode(chunkBatch),
    mapHash(queries),
    mapDeepHashCode(metadata),
  );

  @override
  String toString() =>
      'ModerationRequest(model: $model, inputs: ${input.length}, '
      'queries: ${queries?.length}, '
      'metadata: ${metadata?.length})';
}
