part of 'content.dart';

/// An image content block.
class ImageContent extends InteractionContent {
  /// Mask roles and image grounding citations.
  final List<ImageAnnotation>? annotations;

  @override
  String get type => 'image';

  /// Base64-encoded image data.
  final String? data;

  /// URI of the image.
  final String? uri;

  /// The MIME type of the image.
  final String? mimeType;

  /// The resolution of the media.
  final InteractionMediaResolution? resolution;

  /// Creates an [ImageContent] instance.
  const ImageContent({
    this.annotations,
    this.data,
    this.uri,
    this.mimeType,
    this.resolution,
  });

  /// Creates an [ImageContent] from JSON.
  factory ImageContent.fromJson(Map<String, dynamic> json) => ImageContent(
    annotations: (json['annotations'] as List?)
        ?.map((e) => ImageAnnotation.fromJson(e as Map<String, dynamic>))
        .toList(),
    data: json['data'] as String?,
    uri: json['uri'] as String?,
    mimeType: json['mime_type'] as String?,
    resolution: json['resolution'] != null
        ? interactionMediaResolutionFromString(json['resolution'] as String?)
        : null,
  );

  @override
  Map<String, dynamic> toJson() => {
    'annotations': ?annotations?.map((e) => e.toJson()).toList(),
    'type': type,
    if (data != null) 'data': data,
    if (uri != null) 'uri': uri,
    if (mimeType != null) 'mime_type': mimeType,
    if (resolution != null)
      'resolution': interactionMediaResolutionToString(resolution!),
  };

  /// Creates a copy with replaced values.
  ImageContent copyWith({
    Object? annotations = unsetCopyWithValue,
    Object? data = unsetCopyWithValue,
    Object? uri = unsetCopyWithValue,
    Object? mimeType = unsetCopyWithValue,
    Object? resolution = unsetCopyWithValue,
  }) {
    return ImageContent(
      annotations: annotations == unsetCopyWithValue
          ? this.annotations
          : annotations as List<ImageAnnotation>?,
      data: data == unsetCopyWithValue ? this.data : data as String?,
      uri: uri == unsetCopyWithValue ? this.uri : uri as String?,
      mimeType: mimeType == unsetCopyWithValue
          ? this.mimeType
          : mimeType as String?,
      resolution: resolution == unsetCopyWithValue
          ? this.resolution
          : resolution as InteractionMediaResolution?,
    );
  }
}
