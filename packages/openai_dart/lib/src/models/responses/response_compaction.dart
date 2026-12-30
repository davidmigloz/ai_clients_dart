import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/json_helpers.dart';
import 'config/image_options.dart';
import 'items/output_item.dart';
import 'response_input.dart';
import 'response_usage.dart';
import 'responses_wire_data.dart';
import 'websocket/websocket_json_helpers.dart';

/// A compacted response object returned by `responses.compact`.
@immutable
class ResponseCompaction extends ResponsesWireData with ResponsesWireValue {
  /// Unique identifier for the compacted response.
  final String id;

  /// Object type, always `response.compaction`.
  final String object;

  /// The compacted output items.
  final List<OutputItem> output;

  /// Unix timestamp (seconds) when the compaction was created.
  final int createdAt;

  /// Token usage for the compaction pass.
  final ResponseUsage usage;

  /// Effective image context options when returned by the service.
  final ResolvedImageOptions? image;

  /// The safety identifier reported by the service, when available.
  final String? safetyIdentifier;

  /// Exact name of the service tier that processed the compaction.
  final String? serviceTier;

  /// Creates a [ResponseCompaction].
  const ResponseCompaction({
    super.wire,
    required this.id,
    required this.object,
    required this.output,
    required this.createdAt,
    required this.usage,
    this.image,
    this.safetyIdentifier,
    this.serviceTier,
  });

  /// Creates a [ResponseCompaction] from JSON.
  factory ResponseCompaction.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ResponseCompaction');
    return ResponseCompaction(
      id: requireJsonString(json['id'], 'ResponseCompaction.id'),
      object: responseObject(json, 'response.compaction', 'ResponseCompaction'),
      output: responseRows(
        json['output'],
        'ResponseCompaction.output',
        OutputItem.fromJson,
      ),
      createdAt: requireJsonInt(
        json['created_at'],
        'ResponseCompaction.created_at',
      ),
      usage: ResponseUsage.fromJson(
        requireJsonObject(json['usage'], 'ResponseCompaction.usage'),
      ),
      image: ResolvedImageOptions.tryParse(json['image']),
      safetyIdentifier: json['safety_identifier'] is String
          ? json['safety_identifier'] as String
          : null,
      serviceTier: json['service_tier'] is String
          ? json['service_tier'] as String
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts the compact output to [ResponseInput] for the next API call.
  ///
  /// This serializes each [OutputItem] to JSON and wraps them as
  /// [ResponseInputRawJson], which passes the JSON through directly.
  /// The compact output item JSON is valid API input, so no conversion
  /// is needed.
  ResponseInput toInput() =>
      ResponseInput.fromOutputItems(output.map((e) => e.toJson()).toList());

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'id': id,
    'object': object,
    'output': output.map((e) => e.toJson()).toList(),
    'created_at': createdAt,
    'usage': usage.toJson(),
    if (image != null) 'image': image!.toJson(),
    'safety_identifier': ?safetyIdentifier,
    'service_tier': ?serviceTier,
  };

  @override
  String toString() =>
      'ResponseCompaction(id: $id, output: ${output.length} items)';

  /// Copies this value, retaining fields that are omitted.
  ResponseCompaction copyWith({
    String? id,
    String? object,
    List<OutputItem>? output,
    int? createdAt,
    ResponseUsage? usage,
    Object? image = unsetCopyWithValue,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? serviceTier = unsetCopyWithValue,
  }) => ResponseCompaction(
    id: id ?? this.id,
    object: object ?? this.object,
    output: output ?? this.output,
    createdAt: createdAt ?? this.createdAt,
    usage: usage ?? this.usage,
    image: identical(image, unsetCopyWithValue)
        ? this.image
        : image as ResolvedImageOptions?,
    safetyIdentifier: identical(safetyIdentifier, unsetCopyWithValue)
        ? this.safetyIdentifier
        : safetyIdentifier as String?,
    serviceTier: identical(serviceTier, unsetCopyWithValue)
        ? this.serviceTier
        : serviceTier as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (object != null) 'object',
      if (output != null) 'output',
      if (createdAt != null) 'created_at',
      if (usage != null) 'usage',
      if (!identical(image, unsetCopyWithValue)) 'image',
      if (!identical(safetyIdentifier, unsetCopyWithValue)) 'safety_identifier',
      if (!identical(serviceTier, unsetCopyWithValue)) 'service_tier',
    }),
  );
}
