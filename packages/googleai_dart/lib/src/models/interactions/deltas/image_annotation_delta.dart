part of 'deltas.dart';

/// An image annotation delta update containing citation information.
class ImageAnnotationDelta extends StepDeltaData {
  @override
  String get type => 'image_annotation_delta';

  /// Citation information for model-generated content.
  final List<ImageAnnotation>? annotations;

  /// Creates a [ImageAnnotationDelta] instance.
  const ImageAnnotationDelta({this.annotations});

  /// Creates a [ImageAnnotationDelta] from JSON.
  factory ImageAnnotationDelta.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'image_annotation_delta') {
      throw const FormatException('Expected image_annotation_delta');
    }
    return ImageAnnotationDelta(
      annotations: (json['annotations'] as List<dynamic>?)
          ?.map((e) => ImageAnnotation.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    if (annotations != null)
      'annotations': annotations!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  ImageAnnotationDelta copyWith({Object? annotations = unsetCopyWithValue}) {
    return ImageAnnotationDelta(
      annotations: annotations == unsetCopyWithValue
          ? this.annotations
          : annotations as List<ImageAnnotation>?,
    );
  }
}
