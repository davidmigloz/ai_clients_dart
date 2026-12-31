import '../copy_with_sentinel.dart';

/// Config for image generation features.
class ImageConfig {
  /// Image processing operation.
  final ImageTask? task;

  /// Background treatment for supported images.
  final ImageBackground? background;

  /// The aspect ratio of the image to generate.
  ///
  /// Supported ratios vary by model, for example 1:1, 4:5, 9:16 and 16:9.
  /// If not specified, the model will choose a default aspect ratio based
  /// on any reference images provided.
  final String? aspectRatio;

  /// Specifies the size of generated images.
  ///
  /// Sizes depend on the model and can include `8K`.
  /// If not specified, the model will use default value `1K`.
  final String? imageSize;

  /// Creates an [ImageConfig].
  const ImageConfig({
    this.task,
    this.background,
    this.aspectRatio,
    this.imageSize,
  });

  /// Creates an [ImageConfig] from JSON.
  factory ImageConfig.fromJson(Map<String, dynamic> json) => ImageConfig(
    task: json['task'] == null ? null : ImageTask(json['task'] as String),
    background: json['background'] == null
        ? null
        : ImageBackground(json['background'] as String),
    aspectRatio: json['aspectRatio'] as String?,
    imageSize: json['imageSize'] as String?,
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'task': ?task?.value,
    'background': ?background?.value,
    if (aspectRatio != null) 'aspectRatio': aspectRatio,
    if (imageSize != null) 'imageSize': imageSize,
  };

  /// Creates a copy with replaced values.
  ImageConfig copyWith({
    Object? task = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? aspectRatio = unsetCopyWithValue,
    Object? imageSize = unsetCopyWithValue,
  }) {
    return ImageConfig(
      task: task == unsetCopyWithValue ? this.task : task as ImageTask?,
      background: background == unsetCopyWithValue
          ? this.background
          : background as ImageBackground?,
      aspectRatio: aspectRatio == unsetCopyWithValue
          ? this.aspectRatio
          : aspectRatio as String?,
      imageSize: imageSize == unsetCopyWithValue
          ? this.imageSize
          : imageSize as String?,
    );
  }

  @override
  String toString() =>
      'ImageConfig(aspectRatio: $aspectRatio, imageSize: $imageSize, background: $background, task: $task)';
}

/// Background treatment for image generation.
extension type const ImageBackground(String value) {
  /// Choose automatically.
  static const auto = ImageBackground('AUTO');

  /// Preserve transparency. Requires PNG or an omitted MIME type.
  static const transparent = ImageBackground('TRANSPARENT');

  /// Render a solid background.
  static const opaque = ImageBackground('OPAQUE');
}

/// Generation task for an image model.
extension type const ImageTask(String value) {
  /// Increase resolution.
  static const upscale = ImageTask('UPSCALE');

  /// Return SVG layers.
  static const svgLayering = ImageTask('SVG_LAYERING');
}
