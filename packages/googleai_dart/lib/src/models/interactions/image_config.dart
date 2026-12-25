import '../copy_with_sentinel.dart';

/// The configuration for image interaction.
class InteractionImageConfig {
  /// Image generation task.
  final InteractionImageTask? task;

  /// The aspect ratio of the generated image.
  final String? aspectRatio;

  /// The size of the generated image.
  final String? imageSize;

  /// Creates an [InteractionImageConfig] instance.
  const InteractionImageConfig({this.task, this.aspectRatio, this.imageSize});

  /// Creates an [InteractionImageConfig] from JSON.
  factory InteractionImageConfig.fromJson(Map<String, dynamic> json) =>
      InteractionImageConfig(
        task: json['task'] == null
            ? null
            : InteractionImageTask(json['task'] as String),
        aspectRatio: json['aspect_ratio'] as String?,
        imageSize: json['image_size'] as String?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'task': ?task?.value,
    if (aspectRatio != null) 'aspect_ratio': aspectRatio,
    if (imageSize != null) 'image_size': imageSize,
  };

  /// Creates a copy with replaced values.
  InteractionImageConfig copyWith({
    Object? task = unsetCopyWithValue,
    Object? aspectRatio = unsetCopyWithValue,
    Object? imageSize = unsetCopyWithValue,
  }) {
    return InteractionImageConfig(
      task: task == unsetCopyWithValue
          ? this.task
          : task as InteractionImageTask?,
      aspectRatio: aspectRatio == unsetCopyWithValue
          ? this.aspectRatio
          : aspectRatio as String?,
      imageSize: imageSize == unsetCopyWithValue
          ? this.imageSize
          : imageSize as String?,
    );
  }
}

/// Image operation on a compatible Interactions model.
extension type const InteractionImageTask(String value) {
  /// Upscale to the size specified in the response format.
  static const upscale = InteractionImageTask('upscale');

  /// Generate separate SVG layers.
  static const svgLayering = InteractionImageTask('svg_layering');
}
