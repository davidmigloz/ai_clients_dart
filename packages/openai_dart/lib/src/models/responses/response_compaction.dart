import 'package:meta/meta.dart';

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
      id: json['id'] as String,
      object: json['object'] as String,
      output: List<OutputItem>.unmodifiable(
        (json['output'] as List<dynamic>).map(
          (e) => OutputItem.fromJson(e as Map<String, dynamic>),
        ),
      ),
      createdAt: json['created_at'] as int,
      usage: ResponseUsage.fromJson(json['usage'] as Map<String, dynamic>),
      image: json['image'] == null
          ? null
          : ResolvedImageOptions.fromJson(
              requireJsonObject(json['image'], 'ResponseCompaction.image'),
            ),
      safetyIdentifier: optionalJsonString(
        json,
        'safety_identifier',
        'ResponseCompaction',
        nullable: true,
      ),
      serviceTier: optionalJsonString(
        json,
        'service_tier',
        'ResponseCompaction',
        nullable: true,
      ),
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
}
