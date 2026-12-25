part of 'content.dart';

/// Image roles ([InteractionImageMetadata]), grounding ([ImageUrlCitation])
/// and future annotations ([UnknownImageAnnotation]).
sealed class ImageAnnotation {
  const ImageAnnotation();

  /// Wire discriminator.
  String get type;

  /// Reads a stored image annotation or an annotation in a step delta.
  factory ImageAnnotation.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'image_metadata' => InteractionImageMetadata.fromJson(json),
        'url_citation' => ImageUrlCitation.fromJson(json),
        String() => UnknownImageAnnotation(json),
        _ => throw const FormatException('Missing image annotation type'),
      };

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Image roles for an Interactions masked edit.
extension type const InteractionImageReferenceType(String value) {
  /// Image to edit.
  static const baseImage = InteractionImageReferenceType('base_image');

  /// White pixels identify areas to edit.
  static const mask = InteractionImageReferenceType('mask');
}

/// Editing role assigned to an image in a prompt.
final class InteractionImageMetadata extends ImageAnnotation {
  /// Creates an editing annotation.
  const InteractionImageMetadata({this.referenceType});
  @override
  String get type => 'image_metadata';

  /// How to interpret this image.
  final InteractionImageReferenceType? referenceType;

  /// Parses a metadata annotation.
  factory InteractionImageMetadata.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'image_metadata') {
      throw const FormatException('Expected image_metadata');
    }
    return InteractionImageMetadata(
      referenceType: json['reference_type'] == null
          ? null
          : InteractionImageReferenceType(json['reference_type'] as String),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'reference_type': ?referenceType?.value,
  };

  /// Copies or clears the image role.
  InteractionImageMetadata copyWith({
    Object? referenceType = unsetCopyWithValue,
  }) => InteractionImageMetadata(
    referenceType: referenceType == unsetCopyWithValue
        ? this.referenceType
        : referenceType as InteractionImageReferenceType?,
  );
}

/// A grounding source for a generated image.
final class ImageUrlCitation extends ImageAnnotation {
  /// Creates a grounding citation.
  const ImageUrlCitation({this.url, this.title, this.imageUrl});
  @override
  String get type => 'url_citation';

  /// Source page.
  final String? url;

  /// Source title.
  final String? title;

  /// Original image URL.
  final String? imageUrl;

  /// Reads a grounding citation.
  factory ImageUrlCitation.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'url_citation') {
      throw const FormatException('Expected url_citation');
    }
    return ImageUrlCitation(
      url: json['url'] as String?,
      title: json['title'] as String?,
      imageUrl: json['image_url'] as String?,
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'url': ?url,
    'title': ?title,
    'image_url': ?imageUrl,
  };

  /// Copies or clears the supplied fields.
  ImageUrlCitation copyWith({
    Object? url = unsetCopyWithValue,
    Object? title = unsetCopyWithValue,
    Object? imageUrl = unsetCopyWithValue,
  }) => ImageUrlCitation(
    url: url == unsetCopyWithValue ? this.url : url as String?,
    title: title == unsetCopyWithValue ? this.title : title as String?,
    imageUrl: imageUrl == unsetCopyWithValue
        ? this.imageUrl
        : imageUrl as String?,
  );
}

/// A future annotation retained for history and replay.
final class UnknownImageAnnotation extends ImageAnnotation {
  /// Preserves the original keys.
  UnknownImageAnnotation(Map<String, dynamic> json)
    : type = json['type'] as String,
      rawJson = Map.unmodifiable(json);
  @override
  final String type;

  /// Raw annotation payload.
  final Map<String, dynamic> rawJson;
  @override
  Map<String, dynamic> toJson() => rawJson;
}
