import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'image_common.dart';
import 'image_json_helpers.dart';
import 'svg_options.dart';

/// A response from the images API.
///
/// Contains the generated image(s) as URLs or base64-encoded data. For GPT
/// image models (e.g. `gpt-image-2`), also includes token-based pricing info
/// in [usage] and request-echo metadata ([background], [outputFormat],
/// [quality], [size]). These extra fields are `null` for DALL-E responses.
///
/// ## Example
///
/// ```dart
/// final response = await client.images.generate(request);
///
/// for (final image in response.data) {
///   if (image.b64Json case final b64?) {
///     final bytes = base64Decode(b64);
///     // …save bytes to disk
///   }
/// }
/// print('Total tokens: ${response.usage?.totalTokens}');
/// ```
@immutable
class ImageResponse {
  /// Creates an [ImageResponse].
  ImageResponse({
    Map<String, dynamic> additionalProperties = const {},
    required this.created,
    this.requestId,
    required List<GeneratedImage> data,
    this.hasData = true,
    this.background,
    this.outputFormat,
    this.quality,
    this.size,
    this.usage,
    this.svgUsage,
    this.safetyIdentifier,
    this.model,
  }) : additionalProperties = freezeJsonObject(additionalProperties),
       data = List<GeneratedImage>.unmodifiable(data) {
    if (!hasData && data.isNotEmpty) {
      throw const FormatException(
        'ImageResponse: absent data cannot contain images',
      );
    }
  }

  /// Creates an [ImageResponse] from JSON.
  factory ImageResponse.fromJson(Map<String, dynamic> json) {
    final dataJson = json['data'];
    if (json.containsKey('data') && dataJson is! List) {
      throw FormatException(
        'ImageResponse.data: expected a List when present, '
        'got ${dataJson.runtimeType}',
      );
    }
    return ImageResponse(
      additionalProperties: Map.of(json)
        ..removeWhere(
          (key, value) =>
              value != null &&
              const {
                'created',
                'data',
                'usage',
                'svg_usage',
                'safety_identifier',
              }.contains(key),
        ),
      safetyIdentifier: readImageSafetyIdentifier(json, 'ImageResponse'),
      model: json['model'] is String ? json['model'] as String : null,
      created: requireJsonInt(json['created'], 'ImageResponse.created'),
      hasData: json.containsKey('data'),
      data: responseRows(
        dataJson ?? const <Object>[],
        'ImageResponse.data',
        GeneratedImage.fromJson,
      ),
      background: json['background'] is String
          ? ImageBackground.fromJson(json['background'] as String)
          : null,
      outputFormat: json['output_format'] is String
          ? ImageOutputFormat.fromJson(json['output_format'] as String)
          : null,
      quality: json['quality'] is String
          ? ImageQuality.fromJson(json['quality'] as String)
          : null,
      size: json['size'] is String
          ? ImageSize.fromJson(json['size'] as String)
          : null,
      usage: json['usage'] != null
          ? ImagesUsage.fromJson(
              requireJsonObject(json['usage'], 'ImageResponse.usage'),
            )
          : null,
      svgUsage: json['svg_usage'] == null
          ? null
          : SvgUsage.fromJson(
              requireJsonObject(json['svg_usage'], 'ImageResponse.svg_usage'),
            ),
    );
  }

  /// HTTP x-request-id, if exposed. Use this to continue a saved JSON edit.
  /// This transport metadata is absent from the JSON body.
  final String? requestId;

  /// Response extensions and original descriptive metadata.
  final Map<String, dynamic> additionalProperties;

  /// The Unix timestamp when the images were created.
  final int created;

  /// Effective safety identifier, including the legacy user fallback; may be null.
  final String? safetyIdentifier;

  /// Image model ID actually used by the API, when reported.
  final String? model;

  /// The list of generated images.
  final List<GeneratedImage> data;

  /// Whether the optional data key was present; false keeps wire absence distinct
  /// from an empty returned image list. The data getter is empty when absent.
  final bool hasData;

  /// Background used (GPT image models only).
  final ImageBackground? background;

  /// Output format used (GPT image models only).
  final ImageOutputFormat? outputFormat;

  /// Quality used (GPT image models only).
  final ImageQuality? quality;

  /// Size used (GPT image models only).
  final ImageSize? size;

  /// Token usage (GPT image models only).
  final ImagesUsage? usage;

  /// Token usage for the SVG author, separate from [usage].
  final SvgUsage? svgUsage;

  /// Gets the first generated image.
  GeneratedImage get first => data.first;

  /// Gets the URL of the first image.
  ///
  /// Returns null if the response format was base64.
  String? get firstUrl => data.first.url;

  /// Gets the base64 data of the first image.
  ///
  /// Returns null if the response format was URL.
  String? get firstBase64 => data.first.b64Json;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'created': created,
    'model': ?model,
    if (safetyIdentifier != null) 'safety_identifier': safetyIdentifier,
    if (hasData) 'data': data.map((i) => i.toJson()).toList(),
    if (background != null &&
        (background != ImageBackground.unknown ||
            additionalProperties['background'] is! String))
      'background': background!.toJson(),
    if (outputFormat != null &&
        (outputFormat != ImageOutputFormat.unknown ||
            additionalProperties['output_format'] is! String))
      'output_format': outputFormat!.toJson(),
    if (quality != null &&
        (quality != ImageQuality.unknown ||
            additionalProperties['quality'] is! String))
      'quality': quality!.toJson(),
    if (size != null) 'size': size!.toJson(),
    if (usage != null) 'usage': usage!.toJson(),
    if (svgUsage != null) 'svg_usage': svgUsage!.toJson(),
  };

  /// Copies the response; explicit null clears nullable fields locally.
  ImageResponse copyWith({
    int? created,
    Object? requestId = unsetCopyWithValue,
    List<GeneratedImage>? data,
    bool? hasData,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? model = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? outputFormat = unsetCopyWithValue,
    Object? quality = unsetCopyWithValue,
    Object? size = unsetCopyWithValue,
    Object? usage = unsetCopyWithValue,
    Object? svgUsage = unsetCopyWithValue,
  }) => ImageResponse(
    additionalProperties: Map.of(additionalProperties)
      ..removeWhere(
        (key, _) => switch (key) {
          'background' => !identical(background, unsetCopyWithValue),
          'quality' => !identical(quality, unsetCopyWithValue),
          'output_format' => !identical(outputFormat, unsetCopyWithValue),
          'size' => !identical(size, unsetCopyWithValue),
          'model' => !identical(model, unsetCopyWithValue),
          'usage' => !identical(usage, unsetCopyWithValue),
          'svg_usage' => !identical(svgUsage, unsetCopyWithValue),
          'safety_identifier' => !identical(
            safetyIdentifier,
            unsetCopyWithValue,
          ),
          _ => false,
        },
      ),
    requestId: copyImageValue<String>(
      requestId,
      this.requestId,
      'ImageResponse.requestId',
    ),
    created: created ?? this.created,
    data: data ?? this.data,
    hasData: hasData ?? (!(data == null) || this.hasData),
    safetyIdentifier: copyImageValue<String>(
      safetyIdentifier,
      this.safetyIdentifier,
      'ImageResponse.safetyIdentifier',
    ),
    model: copyImageValue<String>(model, this.model, 'ImageResponse.model'),
    background: copyImageValue<ImageBackground>(
      background,
      this.background,
      'ImageResponse.background',
    ),
    outputFormat: copyImageValue<ImageOutputFormat>(
      outputFormat,
      this.outputFormat,
      'ImageResponse.outputFormat',
    ),
    quality: copyImageValue<ImageQuality>(
      quality,
      this.quality,
      'ImageResponse.quality',
    ),
    size: copyImageValue<ImageSize>(size, this.size, 'ImageResponse.size'),
    usage: copyImageValue<ImagesUsage>(
      usage,
      this.usage,
      'ImageResponse.usage',
    ),
    svgUsage: copyImageValue<SvgUsage>(
      svgUsage,
      this.svgUsage,
      'ImageResponse.svgUsage',
    ),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageResponse &&
          runtimeType == other.runtimeType &&
          requestId == other.requestId &&
          created == other.created &&
          model == other.model &&
          safetyIdentifier == other.safetyIdentifier &&
          listsEqual(data, other.data) &&
          hasData == other.hasData &&
          background == other.background &&
          outputFormat == other.outputFormat &&
          quality == other.quality &&
          size == other.size &&
          usage == other.usage &&
          svgUsage == other.svgUsage;

  @override
  int get hashCode => Object.hash(
    requestId,
    created,
    model,
    safetyIdentifier,
    listHash(data),
    hasData,
    background,
    outputFormat,
    quality,
    size,
    usage,
    svgUsage,
  );

  @override
  String toString() =>
      'ImageResponse(safetyIdentifier: ${imageIdentifierSummary(safetyIdentifier)}, created: $created, hasData: $hasData, images: ${data.length}, '
      'model: $model, size: $size, usage: $usage)';
}

/// A generated image.
///
/// Contains either a URL or base64-encoded data depending on the
/// requested response format. GPT image models always return `b64Json`.
@immutable
class GeneratedImage {
  /// Creates a [GeneratedImage].
  const GeneratedImage({
    this.additionalProperties = const {},
    this.encryptedEditState,
    this.url,
    this.b64Json,
    this.revisedPrompt,
  });

  /// Unmodeled fields, explicit nulls and incompatible descriptive metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [GeneratedImage] from JSON.
  factory GeneratedImage.fromJson(Map<String, dynamic> json) {
    return GeneratedImage(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'url',
                'b64_json',
                'revised_prompt',
                'encrypted_edit_state',
              }.contains(e.key) ||
              e.value == null ||
              (e.key == 'revised_prompt' && e.value is! String))
            e.key: e.value,
      }),
      url: optionalJsonString(json, 'url', 'GeneratedImage', nullable: true),
      b64Json: optionalJsonString(
        json,
        'b64_json',
        'GeneratedImage',
        nullable: true,
      ),
      encryptedEditState: optionalJsonString(
        json,
        'encrypted_edit_state',
        'GeneratedImage',
      ),
      revisedPrompt: json['revised_prompt'] is String
          ? json['revised_prompt'] as String
          : null,
    );
  }

  /// The URL of the generated image (DALL-E only).
  ///
  /// The URL expires after 60 minutes — download the image to persist it.
  final String? url;

  /// The base64-encoded image data (GPT image models always use this).
  ///
  /// Present when `response_format` is `b64_json` or when the model is a
  /// GPT image model.
  final String? b64Json;

  /// The prompt used after server-side revision (DALL-E 3 only).
  final String? revisedPrompt;

  /// Opaque state to send unchanged with this image on a later edit.
  final String? encryptedEditState;

  /// Whether this image has a URL.
  bool get hasUrl => url != null;

  /// Whether this image has base64 data.
  bool get hasBase64 => b64Json != null;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    if (url != null) 'url': url,
    if (b64Json != null) 'b64_json': b64Json,
    'encrypted_edit_state': ?encryptedEditState,
    if (revisedPrompt != null) 'revised_prompt': revisedPrompt,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeneratedImage &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          b64Json == other.b64Json &&
          encryptedEditState == other.encryptedEditState &&
          revisedPrompt == other.revisedPrompt;

  @override
  int get hashCode =>
      Object.hash(url, b64Json, revisedPrompt, encryptedEditState);

  @override
  String toString() {
    if (hasUrl) {
      final preview = url!.length > 50 ? '${url!.substring(0, 50)}...' : url!;
      return 'GeneratedImage(url: $preview)';
    }
    if (hasBase64) return 'GeneratedImage(b64_json: ${b64Json!.length} chars)';
    return 'GeneratedImage()';
  }

  /// Copies this value, retaining fields that are omitted.
  GeneratedImage copyWith({
    Object? encryptedEditState = unsetCopyWithValue,
    Object? url = unsetCopyWithValue,
    Object? b64Json = unsetCopyWithValue,
    Object? revisedPrompt = unsetCopyWithValue,
  }) => GeneratedImage(
    additionalProperties: Map.unmodifiable({
      for (final e in additionalProperties.entries)
        if ((e.key != 'revised_prompt' ||
                identical(revisedPrompt, unsetCopyWithValue)) &&
            (e.key != 'url' || identical(url, unsetCopyWithValue)) &&
            (e.key != 'b64_json' || identical(b64Json, unsetCopyWithValue)))
          e.key: e.value,
    }),
    encryptedEditState: identical(encryptedEditState, unsetCopyWithValue)
        ? this.encryptedEditState
        : encryptedEditState as String?,
    url: identical(url, unsetCopyWithValue) ? this.url : url as String?,
    b64Json: identical(b64Json, unsetCopyWithValue)
        ? this.b64Json
        : b64Json as String?,
    revisedPrompt: identical(revisedPrompt, unsetCopyWithValue)
        ? this.revisedPrompt
        : revisedPrompt as String?,
  );
}

/// Token usage for a GPT image generation or edit request.
///
/// Only emitted for GPT image models (e.g. `gpt-image-2`). DALL-E responses
/// have `null` usage.
@immutable
class ImagesUsage {
  /// Creates an [ImagesUsage].
  const ImagesUsage({
    required this.totalTokens,
    required this.inputTokens,
    required this.outputTokens,
    required this.inputTokensDetails,
    this.outputTokensDetails,
  });

  /// Creates an [ImagesUsage] from JSON.
  factory ImagesUsage.fromJson(Map<String, dynamic> json) {
    return ImagesUsage(
      totalTokens: json['total_tokens'] as int,
      inputTokens: json['input_tokens'] as int,
      outputTokens: json['output_tokens'] as int,
      inputTokensDetails: ImagesUsageInputTokensDetails.fromJson(
        json['input_tokens_details'] as Map<String, dynamic>,
      ),
      outputTokensDetails: json['output_tokens_details'] != null
          ? ImagesUsageOutputTokensDetails.fromJson(
              json['output_tokens_details'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Total tokens (images + text) used for the request.
  final int totalTokens;

  /// Input tokens (images + text).
  final int inputTokens;

  /// Output image tokens generated.
  final int outputTokens;

  /// Breakdown of input tokens.
  final ImagesUsageInputTokensDetails inputTokensDetails;

  /// Breakdown of output tokens (not always emitted).
  final ImagesUsageOutputTokensDetails? outputTokensDetails;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'total_tokens': totalTokens,
    'input_tokens': inputTokens,
    'output_tokens': outputTokens,
    'input_tokens_details': inputTokensDetails.toJson(),
    if (outputTokensDetails != null)
      'output_tokens_details': outputTokensDetails!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImagesUsage &&
          runtimeType == other.runtimeType &&
          totalTokens == other.totalTokens &&
          inputTokens == other.inputTokens &&
          outputTokens == other.outputTokens &&
          inputTokensDetails == other.inputTokensDetails &&
          outputTokensDetails == other.outputTokensDetails;

  @override
  int get hashCode => Object.hash(
    totalTokens,
    inputTokens,
    outputTokens,
    inputTokensDetails,
    outputTokensDetails,
  );

  @override
  String toString() =>
      'ImagesUsage(total: $totalTokens, in: $inputTokens, out: $outputTokens)';
}

/// Breakdown of input tokens for an image request.
@immutable
class ImagesUsageInputTokensDetails {
  /// Creates an [ImagesUsageInputTokensDetails].
  const ImagesUsageInputTokensDetails({
    required this.textTokens,
    required this.imageTokens,
  });

  /// Creates from JSON.
  factory ImagesUsageInputTokensDetails.fromJson(Map<String, dynamic> json) {
    return ImagesUsageInputTokensDetails(
      textTokens: json['text_tokens'] as int,
      imageTokens: json['image_tokens'] as int,
    );
  }

  /// Text tokens in the input prompt.
  final int textTokens;

  /// Image tokens in the input prompt.
  final int imageTokens;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'text_tokens': textTokens,
    'image_tokens': imageTokens,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImagesUsageInputTokensDetails &&
          runtimeType == other.runtimeType &&
          textTokens == other.textTokens &&
          imageTokens == other.imageTokens;

  @override
  int get hashCode => Object.hash(textTokens, imageTokens);

  @override
  String toString() =>
      'ImagesUsageInputTokensDetails(text: $textTokens, image: $imageTokens)';
}

/// Breakdown of output tokens for an image request.
@immutable
class ImagesUsageOutputTokensDetails {
  /// Creates an [ImagesUsageOutputTokensDetails].
  const ImagesUsageOutputTokensDetails({
    required this.textTokens,
    required this.imageTokens,
  });

  /// Creates from JSON.
  factory ImagesUsageOutputTokensDetails.fromJson(Map<String, dynamic> json) {
    return ImagesUsageOutputTokensDetails(
      textTokens: json['text_tokens'] as int,
      imageTokens: json['image_tokens'] as int,
    );
  }

  /// Text tokens in the output.
  final int textTokens;

  /// Image tokens in the output.
  final int imageTokens;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'text_tokens': textTokens,
    'image_tokens': imageTokens,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImagesUsageOutputTokensDetails &&
          runtimeType == other.runtimeType &&
          textTokens == other.textTokens &&
          imageTokens == other.imageTokens;

  @override
  int get hashCode => Object.hash(textTokens, imageTokens);

  @override
  String toString() =>
      'ImagesUsageOutputTokensDetails(text: $textTokens, image: $imageTokens)';
}

/// Well-known OpenAI image model IDs.
///
/// The request `model` field is a free-form `String`; use these constants or
/// pass any custom model id directly. GPT Image 2.5 models support both
/// generation and editing. Legacy models carry deprecation
/// annotations (see the [deprecations page](https://developers.openai.com/api/docs/deprecations)).
abstract final class ImageModels {
  /// GPT Image 2.6 Sunburst.
  static const String gptImage26Sunburst = 'gpt-image-2.6-sunburst';

  /// GPT Image 2.6 Flare.
  static const String gptImage26Flare = 'gpt-image-2.6-flare';

  /// GPT Image 2.5 Sunburst, for precise editing and detailed creative work.
  static const String gptImage25Sunburst = 'gpt-image-2.5-sunburst';

  /// GPT Image 2.5 Sunburst snapshot from September 8, 2026.
  static const String gptImage25Sunburst20260908 =
      'gpt-image-2.5-sunburst-2026-09-08';

  /// GPT Image 2.5 Flare, for fast image generation and editing.
  static const String gptImage25Flare = 'gpt-image-2.5-flare';

  /// GPT Image 2.5 Flare snapshot from September 8, 2026.
  static const String gptImage25Flare20260908 =
      'gpt-image-2.5-flare-2026-09-08';

  /// GPT Image 2, with token-based pricing,
  /// flexible sizes, high-fidelity inputs, and Batch API support.
  static const String gptImage2 = 'gpt-image-2';

  /// GPT Image 1.5.
  @Deprecated(
    'Deprecated by OpenAI on 2026-06-02 and scheduled for shutdown. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String gptImage15 = 'gpt-image-1.5';

  /// GPT Image 1.
  @Deprecated(
    'GPT Image 1 shut down on October 23, 2026. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String gptImage1 = 'gpt-image-1';

  /// GPT Image 1 mini.
  @Deprecated(
    'Deprecated by OpenAI on 2026-06-02 and scheduled for shutdown. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String gptImage1Mini = 'gpt-image-1-mini';

  /// ChatGPT image latest (snapshot routed to the current ChatGPT image model).
  @Deprecated(
    'Deprecated by OpenAI on 2026-06-02 and scheduled for shutdown. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String chatgptImageLatest = 'chatgpt-image-latest';

  /// DALL-E 3.
  @Deprecated(
    'Removed from the OpenAI API on 2026-05-12. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String dallE3 = 'dall-e-3';

  /// DALL-E 2.
  @Deprecated(
    'Removed from the OpenAI API on 2026-05-12. '
    'Use ImageModels.gptImage25Sunburst or ImageModels.gptImage25Flare instead.',
  )
  static const String dallE2 = 'dall-e-2';
}
