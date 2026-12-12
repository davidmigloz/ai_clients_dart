import 'package:meta/meta.dart';

import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// A result returned by the web search tool.
///
/// [WebSearchImageResult] follows the web-search guide. Future result objects are
/// retained as [UnknownWebSearchResult].
sealed class WebSearchResult extends ResponsesWireData with ResponsesWireValue {
  /// Creates a [WebSearchResult].
  const WebSearchResult({super.wire});

  /// The result discriminator.
  String get type;

  /// Parses known results, preserving future result objects.
  factory WebSearchResult.fromJson(
    Map<String, dynamic> json, {
    String context = 'WebSearchResult',
  }) {
    final type = requireResponsesType(json, context);
    return switch (type) {
      'text_result' => WebSearchTextResult.fromJson(json, context: context),
      'image_result' => WebSearchImageResult.fromJson(json, context: context),
      _ => UnknownWebSearchResult(type: type, data: json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// A text result from web search.
@immutable
final class WebSearchTextResult extends WebSearchResult {
  /// Creates a text result with the available fields.
  const WebSearchTextResult({this.url, this.title, this.snippet, super.wire});

  @override
  String get type => 'text_result';

  /// URL of the result, when reported.
  final String? url;

  /// Page title, when reported.
  final String? title;

  /// Result excerpt, when reported.
  final String? snippet;

  /// Decodes a text result while preserving future fields.
  factory WebSearchTextResult.fromJson(
    Map<String, dynamic> source, {
    String context = 'WebSearchTextResult',
  }) {
    final json = snapshotResponsesJson(source, context);
    requireJsonType(json, 'text_result', context);
    return WebSearchTextResult(
      url: optionalJsonString(json, 'url', context),
      title: optionalJsonString(json, 'title', context),
      snippet: optionalJsonString(json, 'snippet', context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {'url': ?url, 'title': ?title, 'snippet': ?snippet},
    type: type,
  );

  @override
  String toString() => 'WebSearchTextResult(content: [REDACTED])';
}

/// An image result from the web search tool.
@immutable
class WebSearchImageResult extends WebSearchResult {
  @override
  String get type => 'image_result';

  /// The image URL.
  final String imageUrl;

  /// The website URL that supplied the image.
  final String sourceWebsiteUrl;

  /// The thumbnail URL, when provided.
  final String? thumbnailUrl;

  /// The image caption, when provided.
  final String? caption;

  /// Indexed original width in pixels, when reported.
  final int? imageWidth;

  /// Indexed original height in pixels, when reported.
  final int? imageHeight;

  /// Indexed thumbnail width in pixels, when reported.
  final int? thumbnailWidth;

  /// Indexed thumbnail height in pixels, when reported.
  final int? thumbnailHeight;

  /// Creates an image result.
  const WebSearchImageResult({
    super.wire,
    required this.imageUrl,
    required this.sourceWebsiteUrl,
    this.thumbnailUrl,
    this.caption,
    this.thumbnailHeight,
    this.thumbnailWidth,
    this.imageHeight,
    this.imageWidth,
  });

  /// Creates a [WebSearchImageResult] from JSON.
  ///
  /// Absent or null optional image metadata is normalized to absence for client
  /// compatibility; this is not an upstream-schema requiredness claim.
  factory WebSearchImageResult.fromJson(
    Map<String, dynamic> source, {
    String context = 'WebSearchImageResult',
  }) {
    final json = snapshotResponsesJson(source, 'WebSearchImageResult');
    requireJsonType(json, 'image_result', context);
    return WebSearchImageResult(
      imageUrl: requireJsonString(json['image_url'], '$context.image_url'),
      sourceWebsiteUrl: requireJsonString(
        json['source_website_url'],
        '$context.source_website_url',
      ),
      thumbnailUrl: optionalJsonString(
        json,
        'thumbnail_url',
        context,
        nullable: true,
      ),
      caption: optionalJsonString(json, 'caption', context, nullable: true),
      imageWidth: optionalJsonInt(json, 'image_width', context),
      imageHeight: optionalJsonInt(json, 'image_height', context),
      thumbnailWidth: optionalJsonInt(json, 'thumbnail_width', context),
      thumbnailHeight: optionalJsonInt(json, 'thumbnail_height', context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'image_url': imageUrl,
    'source_website_url': sourceWebsiteUrl,
    if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
    if (caption != null) 'caption': caption,
    'thumbnail_height': ?thumbnailHeight,
    'thumbnail_width': ?thumbnailWidth,
    'image_height': ?imageHeight,
    'image_width': ?imageWidth,
  };

  /// Copies every field; explicit null clears optional image metadata.
  WebSearchImageResult copyWith({
    String? imageUrl,
    String? sourceWebsiteUrl,
    Object? thumbnailUrl = unsetCopyWithValue,
    Object? caption = unsetCopyWithValue,
    Object? thumbnailHeight = unsetCopyWithValue,
    Object? thumbnailWidth = unsetCopyWithValue,
    Object? imageHeight = unsetCopyWithValue,
    Object? imageWidth = unsetCopyWithValue,
  }) => WebSearchImageResult(
    imageUrl: imageUrl ?? this.imageUrl,
    sourceWebsiteUrl: sourceWebsiteUrl ?? this.sourceWebsiteUrl,
    thumbnailUrl: thumbnailUrl == unsetCopyWithValue
        ? this.thumbnailUrl
        : thumbnailUrl as String?,
    caption: caption == unsetCopyWithValue ? this.caption : caption as String?,
    imageWidth: identical(imageWidth, unsetCopyWithValue)
        ? this.imageWidth
        : imageWidth as int?,
    imageHeight: identical(imageHeight, unsetCopyWithValue)
        ? this.imageHeight
        : imageHeight as int?,
    thumbnailWidth: identical(thumbnailWidth, unsetCopyWithValue)
        ? this.thumbnailWidth
        : thumbnailWidth as int?,
    thumbnailHeight: identical(thumbnailHeight, unsetCopyWithValue)
        ? this.thumbnailHeight
        : thumbnailHeight as int?,
    wire: editResponsesWire(this, {
      if (!identical(thumbnailHeight, unsetCopyWithValue)) 'thumbnail_height',
      if (!identical(thumbnailWidth, unsetCopyWithValue)) 'thumbnail_width',
      if (!identical(imageHeight, unsetCopyWithValue)) 'image_height',
      if (!identical(imageWidth, unsetCopyWithValue)) 'image_width',
      if (imageUrl != null) 'image_url',
      if (sourceWebsiteUrl != null) 'source_website_url',
      if (!identical(thumbnailUrl, unsetCopyWithValue)) 'thumbnail_url',
      if (!identical(caption, unsetCopyWithValue)) 'caption',
    }),
  );

  @override
  String toString() =>
      'WebSearchImageResult(type: $type, imageUrl: ${imageUrl.length} chars, sourceWebsiteUrl: ${sourceWebsiteUrl.length} chars, thumbnailUrl: ${thumbnailUrl == null ? 'null' : '${thumbnailUrl!.length} chars'}, caption: ${caption == null ? 'null' : '${caption!.length} chars'})';
}

/// A future result preserved without interpreting its JSON fields.
@immutable
class UnknownWebSearchResult extends WebSearchResult {
  @override
  final String type;

  /// A recursively immutable snapshot of the original result JSON.
  final Map<String, dynamic> data;

  @override
  Map<String, dynamic> get rawJson => data;

  /// Creates an unknown result, taking a recursively immutable snapshot.
  UnknownWebSearchResult({
    required this.type,
    required Map<String, dynamic> data,
  }) : data = snapshotResponsesJson({
         ...data,
         'type': type,
       }, 'UnknownWebSearchResult');

  @override
  Map<String, dynamic> toJson() => {...data, 'type': type};

  /// Copies every field, taking a fresh immutable snapshot of [data].
  UnknownWebSearchResult copyWith({String? type, Map<String, dynamic>? data}) =>
      UnknownWebSearchResult(type: type ?? this.type, data: data ?? this.data);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownWebSearchResult &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          mapsDeepEqual(data, other.data);

  @override
  int get hashCode => Object.hash(type, mapDeepHashCode(data));

  @override
  String toString() =>
      'UnknownWebSearchResult(type: $type, data: ${data.length} entries)';
}
