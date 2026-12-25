import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'image_common.dart';
import 'image_json_helpers.dart';
import 'svg_options.dart';

/// A request to generate images from a text prompt.
///
/// Supports GPT image models (including GPT Image 2.5) and legacy identifiers.
/// DALL-E 2/3 retired May 12, 2026; legacy parameters remain for compatibility.
///
/// ## Example
///
/// ```dart
/// final request = ImageGenerationRequest(
///   prompt: 'A white cat wearing a top hat',
///   model: 'gpt-image-2.5-flare',
///   size: ImageSize.size1024x1024,
///   quality: ImageQuality.high,
///   background: ImageBackground.transparent,
/// );
/// ```
@immutable
class ImageGenerationRequest {
  /// Creates an [ImageGenerationRequest].
  const ImageGenerationRequest({
    required this.prompt,
    required this.model,
    this.n,
    this.quality,
    this.responseFormat,
    this.size,
    this.style,
    @Deprecated('Use safetyIdentifier instead.') this.user,
    this.safetyIdentifier,
    this.background,
    this.moderation,
    this.outputFormat,
    this.complexity,
    this.frameCount,
    this.frameDurationMs,
    this.svg,
    this.outputCompression,
    this.stream,
    this.partialImages,
  });

  /// Creates an [ImageGenerationRequest] from JSON.
  factory ImageGenerationRequest.fromJson(Map<String, dynamic> json) {
    return ImageGenerationRequest(
      prompt: requireJsonString(
        json['prompt'],
        'ImageGenerationRequest.prompt',
      ),
      model: requireJsonString(json['model'], 'ImageGenerationRequest.model'),
      n: json['n'] as int?,
      quality: json['quality'] != null
          ? ImageQuality.fromJson(json['quality'] as String)
          : null,
      responseFormat: json['response_format'] != null
          ? ImageResponseFormat.fromJson(json['response_format'] as String)
          : null,
      size: json['size'] != null
          ? ImageSize.fromJson(json['size'] as String)
          : null,
      style: json['style'] != null
          ? ImageStyle.fromJson(json['style'] as String)
          : null,
      user: json['user'] as String?,
      safetyIdentifier: readImageSafetyIdentifier(
        json,
        'ImageGenerationRequest',
        validateLength: true,
      ),
      background: json['background'] != null
          ? ImageBackground.fromJson(json['background'] as String)
          : null,
      moderation: json['moderation'] != null
          ? ImageModerationLevel.fromJson(json['moderation'] as String)
          : null,
      outputFormat: json['output_format'] != null
          ? ImageOutputFormat.fromJson(json['output_format'] as String)
          : null,
      complexity: readImageComplexity(json, 'ImageGenerationRequest'),
      frameCount: json['frame_count'] == null
          ? null
          : requireJsonInt(
              json['frame_count'],
              'ImageGenerationRequest.frameCount',
            ),
      frameDurationMs: json['frame_duration_ms'] == null
          ? null
          : requireJsonInt(
              json['frame_duration_ms'],
              'ImageGenerationRequest.frameDurationMs',
            ),
      svg: json['svg'] == null
          ? null
          : SvgOptions.fromJson(
              requireJsonObject(json['svg'], 'ImageGenerationRequest.svg'),
            ),
      outputCompression: json['output_compression'] as int?,
      stream: json['stream'] as bool?,
      partialImages: json['partial_images'] as int?,
    );
  }

  /// The text description of the desired image(s).
  ///
  /// Maximum length:
  /// - DALL-E 2: 1000 characters
  /// - DALL-E 3: 4000 characters
  /// - GPT image models: 32000 characters
  final String prompt;

  /// The model to use for generation.
  ///
  /// Examples:
  /// - `gpt-image-2.5-flare` — fast generation and editing
  /// - `gpt-image-2.5-sunburst` — precise editing and detailed creative work
  /// - Their `2026-09-08` snapshots
  /// - `gpt-image-2` and its `2026-04-21` snapshot
  /// - `gpt-image-1.5`, `gpt-image-1`, `gpt-image-1-mini`
  /// - `dall-e-3`, `dall-e-2` (legacy identifiers; retired May 12, 2026)
  ///
  /// `gpt-image-1` shut down October 23, 2026. Select a supported model explicitly.
  final String model;

  /// The number of images to generate.
  ///
  /// For DALL-E 3, only 1 is supported. For DALL-E 2 and GPT image models,
  /// 1-10 images.
  final int? n;

  /// The quality of the generated images.
  ///
  /// `standard`/`hd` apply to DALL-E 3. `low`/`medium`/`high`/`auto` apply to
  /// GPT image models. GPT Image 2.5 also supports `xhigh` and `max`.
  final ImageQuality? quality;

  /// The format for the generated images.
  ///
  /// Only supported for DALL-E 2 and DALL-E 3. GPT image models always
  /// return base64-encoded data.
  final ImageResponseFormat? responseFormat;

  /// The size of the generated images.
  ///
  /// Supported sizes vary by model — see [ImageSize].
  final ImageSize? size;

  /// The style of the generated images.
  ///
  /// Only supported for DALL-E 3.
  final ImageStyle? style;

  /// Legacy end-user identifier. A nonempty safetyIdentifier takes precedence.
  @Deprecated('Use safetyIdentifier instead.')
  final String? user;

  /// Stable privacy-preserving end-user identifier, at most 128 code points.
  /// Omission, null or an empty string permits the legacy user fallback.
  final String? safetyIdentifier;

  /// Transparency of the background.
  ///
  /// Only supported for GPT image models. Transparent backgrounds require
  /// PNG or WebP output; see [ImageBackground].
  final ImageBackground? background;

  /// Content-moderation level.
  ///
  /// Only supported for GPT image models.
  final ImageModerationLevel? moderation;

  /// The format in which generated images are returned.
  ///
  /// Only supported for GPT image models.
  final ImageOutputFormat? outputFormat;

  /// Planning effort, independently of rendering quality.
  final ImageComplexity? complexity;

  /// Number of GIF animation frames (2–16). Requires GIF output.
  final int? frameCount;

  /// Requested GIF frame duration in milliseconds. Requires GIF output.
  final int? frameDurationMs;

  /// Optional SVG author configuration. Requires SVG output.
  final SvgOptions? svg;

  /// Compression level (0-100) for `jpeg`/`webp` outputs.
  ///
  /// Only supported for GPT image models.
  final int? outputCompression;

  /// Whether to stream partial images via SSE.
  ///
  /// Only supported for GPT image models.
  final bool? stream;

  /// Number of partial images to emit while streaming.
  ///
  /// Only supported for GPT image models.
  final int? partialImages;

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    validate();
    return {
      'prompt': prompt,
      'model': model,
      if (n != null) 'n': n,
      if (quality != null) 'quality': quality!.toJson(),
      if (responseFormat != null) 'response_format': responseFormat!.toJson(),
      if (size != null) 'size': size!.toJson(),
      if (style != null) 'style': style!.toJson(),
      if (user != null) 'user': user,
      if (safetyIdentifier != null) 'safety_identifier': safetyIdentifier,
      if (background != null) 'background': background!.toJson(),
      if (moderation != null) 'moderation': moderation!.toJson(),
      if (outputFormat != null) 'output_format': outputFormat!.toJson(),
      if (complexity != null) 'complexity': complexity!.toJson(),
      if (frameCount != null) 'frame_count': frameCount,
      if (frameDurationMs != null) 'frame_duration_ms': frameDurationMs,
      if (svg != null) 'svg': svg!.toJson(),
      if (outputCompression != null) 'output_compression': outputCompression,
      if (stream != null) 'stream': stream,
      if (partialImages != null) 'partial_images': partialImages,
    };
  }

  /// Validates safety and format-specific settings before dispatch.
  void validate() {
    validateImageSafetyIdentifier(safetyIdentifier);
    validateImageOutputSettings(
      format: outputFormat?.toJson(),
      frameCount: frameCount,
      frameDurationMs: frameDurationMs,
      svg: svg,
      compression: outputCompression,
      partialImages: partialImages,
      stream: stream ?? false,
      n: n,
      requireSvgModel: true,
    );
  }

  /// Creates a copy with the given fields replaced.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them. Required
  /// `prompt` and `model` retain their current values when omitted or null.
  ImageGenerationRequest copyWith({
    String? prompt,
    String? model,
    Object? n = unsetCopyWithValue,
    Object? quality = unsetCopyWithValue,
    Object? responseFormat = unsetCopyWithValue,
    Object? size = unsetCopyWithValue,
    Object? style = unsetCopyWithValue,
    Object? user = unsetCopyWithValue,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? moderation = unsetCopyWithValue,
    Object? outputFormat = unsetCopyWithValue,
    Object? complexity = unsetCopyWithValue,
    Object? frameCount = unsetCopyWithValue,
    Object? frameDurationMs = unsetCopyWithValue,
    Object? svg = unsetCopyWithValue,
    Object? outputCompression = unsetCopyWithValue,
    Object? stream = unsetCopyWithValue,
    Object? partialImages = unsetCopyWithValue,
  }) {
    return ImageGenerationRequest(
      prompt: prompt ?? this.prompt,
      model: model ?? this.model,
      n: n == unsetCopyWithValue ? this.n : n as int?,
      quality: quality == unsetCopyWithValue
          ? this.quality
          : quality as ImageQuality?,
      responseFormat: responseFormat == unsetCopyWithValue
          ? this.responseFormat
          : responseFormat as ImageResponseFormat?,
      size: size == unsetCopyWithValue ? this.size : size as ImageSize?,
      style: style == unsetCopyWithValue ? this.style : style as ImageStyle?,
      user: user == unsetCopyWithValue ? this.user : user as String?,
      safetyIdentifier: copyImageValue<String>(
        safetyIdentifier,
        this.safetyIdentifier,
        'safetyIdentifier',
      ),
      background: background == unsetCopyWithValue
          ? this.background
          : background as ImageBackground?,
      moderation: moderation == unsetCopyWithValue
          ? this.moderation
          : moderation as ImageModerationLevel?,
      outputFormat: outputFormat == unsetCopyWithValue
          ? this.outputFormat
          : outputFormat as ImageOutputFormat?,
      complexity: copyImageValue<ImageComplexity>(
        complexity,
        this.complexity,
        'ImageGenerationRequest.complexity',
      ),
      frameCount: copyImageValue<int>(
        frameCount,
        this.frameCount,
        'ImageGenerationRequest.frameCount',
      ),
      frameDurationMs: copyImageValue<int>(
        frameDurationMs,
        this.frameDurationMs,
        'ImageGenerationRequest.frameDurationMs',
      ),
      svg: copyImageValue<SvgOptions>(
        svg,
        this.svg,
        'ImageGenerationRequest.svg',
      ),
      outputCompression: outputCompression == unsetCopyWithValue
          ? this.outputCompression
          : outputCompression as int?,
      stream: stream == unsetCopyWithValue ? this.stream : stream as bool?,
      partialImages: partialImages == unsetCopyWithValue
          ? this.partialImages
          : partialImages as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageGenerationRequest &&
          runtimeType == other.runtimeType &&
          prompt == other.prompt &&
          model == other.model &&
          n == other.n &&
          quality == other.quality &&
          responseFormat == other.responseFormat &&
          size == other.size &&
          style == other.style &&
          user == other.user &&
          safetyIdentifier == other.safetyIdentifier &&
          background == other.background &&
          moderation == other.moderation &&
          outputFormat == other.outputFormat &&
          complexity == other.complexity &&
          frameCount == other.frameCount &&
          frameDurationMs == other.frameDurationMs &&
          svg == other.svg &&
          outputCompression == other.outputCompression &&
          stream == other.stream &&
          partialImages == other.partialImages;

  @override
  int get hashCode => Object.hash(
    prompt,
    model,
    n,
    quality,
    responseFormat,
    size,
    style,
    user,
    safetyIdentifier,
    background,
    moderation,
    outputFormat,
    complexity,
    frameCount,
    frameDurationMs,
    svg,
    outputCompression,
    stream,
    partialImages,
  );

  @override
  String toString() =>
      'ImageGenerationRequest(prompt: ${prompt.length} chars, model: $model, '
      'n: $n, size: $size, quality: $quality, responseFormat: $responseFormat, '
      'safetyIdentifier: ${imageIdentifierSummary(safetyIdentifier)}, style: $style, user: ${user == null ? 'null' : '[REDACTED]'}, background: $background, '
      'moderation: $moderation, outputFormat: $outputFormat, '
      'outputCompression: $outputCompression, stream: $stream, '
      'partialImages: $partialImages)';
}

/// A supplementary image supplied after the primary multipart input.
@immutable
final class ImageEditFile {
  /// Owns a read-only copy of [bytes]. The file extension determines the media type.
  ImageEditFile({required this.filename, required List<int> bytes})
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();

  /// File name with a PNG, JPEG or WebP extension.
  final String filename;

  /// Original image data.
  final Uint8List bytes;

  @override
  bool operator ==(Object other) =>
      other is ImageEditFile &&
      filename == other.filename &&
      listsEqual(bytes, other.bytes);
  @override
  int get hashCode => Object.hash(filename, listHash(bytes));
}

/// A request to edit one to sixteen images via multipart upload.
///
/// Creates edits or extensions of an existing image using a prompt. For
/// GPT image models (e.g. `gpt-image-2.5-sunburst`), supports image inputs,
/// custom backgrounds, output format, and token-based pricing.
///
/// ## Example
///
/// ```dart
/// final request = ImageEditRequest(
///   image: originalImageBytes,
///   imageFilename: 'original.png',
///   prompt: 'Add a rainbow in the sky',
///   model: 'gpt-image-2.5-sunburst',
///   quality: ImageQuality.max,
/// );
/// ```
@immutable
class ImageEditRequest {
  /// Creates an [ImageEditRequest].
  ImageEditRequest({
    required Uint8List image,
    required this.imageFilename,
    List<ImageEditFile> additionalImages = const [],
    required this.prompt,
    this.encryptedEditState,
    Uint8List? mask,
    this.maskFilename,
    Uint8List? markup,
    this.markupFilename,
    required this.model,
    this.n,
    this.size,
    this.responseFormat,
    @Deprecated('Use safetyIdentifier instead.') this.user,
    this.safetyIdentifier,
    this.background,
    this.inputFidelity,
    this.quality,
    this.outputFormat,
    this.complexity,
    this.frameCount,
    this.frameDurationMs,
    this.svg,
    this.outputCompression,
    this.moderation,
    this.stream,
    this.partialImages,
  }) : additionalImages = List.unmodifiable(additionalImages),
       image = Uint8List.fromList(image).asUnmodifiableView(),
       mask = mask == null
           ? null
           : Uint8List.fromList(mask).asUnmodifiableView(),
       markup = markup == null
           ? null
           : Uint8List.fromList(markup).asUnmodifiableView() {
    validate();
  }

  /// Opaque state paired with the original image, sent unchanged.
  final String? encryptedEditState;

  /// Up to fifteen additional images, in order after the primary [image].
  final List<ImageEditFile> additionalImages;

  /// The image to edit.
  ///
  /// For DALL-E 2: PNG, square, ≤4MB. For GPT image models: PNG/JPEG/WebP,
  /// any supported size.
  final Uint8List image;

  /// The filename of the image.
  final String imageFilename;

  /// The text description of the desired edit.
  ///
  /// Maximum length: 1000 characters (DALL-E 2) or 32000 (GPT image models).
  final String prompt;

  /// An optional mask image for inpainting.
  ///
  /// Transparent areas indicate where edits should be made.
  final Uint8List? mask;

  /// The filename of the mask image.
  final String? maskFilename;

  /// Transparent PNG overlay for the first image. Mutually exclusive with mask.
  /// Dimensions must match after orientation; service checks transparency.
  final Uint8List? markup;

  /// Filename for markup; defaults to markup.png on upload.
  final String? markupFilename;

  /// The model to use.
  ///
  /// Examples: `gpt-image-2.5-sunburst`, `gpt-image-2.5-flare`, their
  /// `2026-09-08` snapshots, and `gpt-image-2`.
  final String model;

  /// The number of images to generate.
  final int? n;

  /// The size of the generated images. Use [ImageSize.custom] for custom
  /// resolutions on GPT Image 2 and 2.5.
  final ImageSize? size;

  /// The format for the generated images.
  ///
  /// Only supported for DALL-E 2.
  final ImageResponseFormat? responseFormat;

  /// Legacy end-user identifier. A nonempty safetyIdentifier takes precedence.
  @Deprecated('Use safetyIdentifier instead.')
  final String? user;

  /// Stable privacy-preserving end-user identifier, at most 128 code points.
  /// Omission, null or an empty string permits the legacy user fallback.
  final String? safetyIdentifier;

  /// Transparency of the background. GPT image models only.
  final ImageBackground? background;

  /// How closely the edit follows the input image. GPT image models only.
  final ImageInputFidelity? inputFidelity;

  /// Output quality. GPT Image 2.5 also supports `xhigh` and `max`.
  final ImageQuality? quality;

  /// Output format. GPT image models only.
  final ImageOutputFormat? outputFormat;

  /// Planning effort, independently of rendering quality.
  final ImageComplexity? complexity;

  /// Number of GIF animation frames (2–16). Requires GIF output.
  final int? frameCount;

  /// Requested GIF frame duration in milliseconds. Requires GIF output.
  final int? frameDurationMs;

  /// Optional SVG author configuration. Requires SVG output.
  final SvgOptions? svg;

  /// Compression level (0-100) for `jpeg`/`webp`. GPT image models only.
  final int? outputCompression;

  /// Content-moderation level. GPT image models only.
  final ImageModerationLevel? moderation;

  /// Whether to stream partial edits via SSE. GPT image models only.
  final bool? stream;

  /// Number of partial images to emit while streaming. GPT image models only.
  final int? partialImages;

  /// Validates mutually exclusive overlays and the safety identifier.
  void validate() {
    if (additionalImages.length > 15) {
      throw const FormatException('Image edits accept at most 16 input images');
    }
    validateEncryptedEditState(encryptedEditState);
    validateImageSafetyIdentifier(safetyIdentifier);
    validateImageOutputSettings(
      format: outputFormat?.toJson(),
      frameCount: frameCount,
      frameDurationMs: frameDurationMs,
      svg: svg,
      compression: outputCompression,
      partialImages: partialImages,
      stream: stream ?? false,
      n: n,
      hasMask: mask != null,
    );
    if (inputFidelity == ImageInputFidelity.unknown) {
      throw const FormatException(
        'ImageEditRequest.inputFidelity: unsupported request value',
      );
    }
    if (mask != null && markup != null) {
      throw const FormatException(
        'ImageEditRequest: mask and markup are mutually exclusive',
      );
    }
  }

  /// Creates a copy with the given fields replaced.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them. The
  /// required `image`, `imageFilename`, `prompt`, and `model` are passed through
  /// unchanged unless explicitly overridden.
  ImageEditRequest copyWith({
    Uint8List? image,
    List<ImageEditFile>? additionalImages,
    String? imageFilename,
    String? prompt,
    Object? encryptedEditState = unsetCopyWithValue,
    Object? mask = unsetCopyWithValue,
    Object? maskFilename = unsetCopyWithValue,
    Object? markup = unsetCopyWithValue,
    Object? markupFilename = unsetCopyWithValue,
    String? model,
    Object? n = unsetCopyWithValue,
    Object? size = unsetCopyWithValue,
    Object? responseFormat = unsetCopyWithValue,
    Object? user = unsetCopyWithValue,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? inputFidelity = unsetCopyWithValue,
    Object? quality = unsetCopyWithValue,
    Object? outputFormat = unsetCopyWithValue,
    Object? complexity = unsetCopyWithValue,
    Object? frameCount = unsetCopyWithValue,
    Object? frameDurationMs = unsetCopyWithValue,
    Object? svg = unsetCopyWithValue,
    Object? outputCompression = unsetCopyWithValue,
    Object? moderation = unsetCopyWithValue,
    Object? stream = unsetCopyWithValue,
    Object? partialImages = unsetCopyWithValue,
  }) {
    return ImageEditRequest(
      encryptedEditState: copyImageValue<String>(
        encryptedEditState,
        this.encryptedEditState,
        'ImageEditRequest.encryptedEditState',
      ),
      image: image ?? this.image,
      additionalImages: additionalImages ?? this.additionalImages,
      imageFilename: imageFilename ?? this.imageFilename,
      prompt: prompt ?? this.prompt,
      mask: mask == unsetCopyWithValue ? this.mask : mask as Uint8List?,
      maskFilename: maskFilename == unsetCopyWithValue
          ? this.maskFilename
          : maskFilename as String?,
      markup: copyImageValue<Uint8List>(
        markup,
        this.markup,
        'ImageEditRequest.markup',
      ),
      markupFilename: copyImageValue<String>(
        markupFilename,
        this.markupFilename,
        'ImageEditRequest.markupFilename',
      ),
      model: model ?? this.model,
      n: n == unsetCopyWithValue ? this.n : n as int?,
      size: size == unsetCopyWithValue ? this.size : size as ImageSize?,
      responseFormat: responseFormat == unsetCopyWithValue
          ? this.responseFormat
          : responseFormat as ImageResponseFormat?,
      user: user == unsetCopyWithValue ? this.user : user as String?,
      safetyIdentifier: copyImageValue<String>(
        safetyIdentifier,
        this.safetyIdentifier,
        'safetyIdentifier',
      ),
      background: background == unsetCopyWithValue
          ? this.background
          : background as ImageBackground?,
      inputFidelity: inputFidelity == unsetCopyWithValue
          ? this.inputFidelity
          : inputFidelity as ImageInputFidelity?,
      quality: quality == unsetCopyWithValue
          ? this.quality
          : quality as ImageQuality?,
      outputFormat: outputFormat == unsetCopyWithValue
          ? this.outputFormat
          : outputFormat as ImageOutputFormat?,
      complexity: copyImageValue<ImageComplexity>(
        complexity,
        this.complexity,
        'ImageEditRequest.complexity',
      ),
      frameCount: copyImageValue<int>(
        frameCount,
        this.frameCount,
        'ImageEditRequest.frameCount',
      ),
      frameDurationMs: copyImageValue<int>(
        frameDurationMs,
        this.frameDurationMs,
        'ImageEditRequest.frameDurationMs',
      ),
      svg: copyImageValue<SvgOptions>(svg, this.svg, 'ImageEditRequest.svg'),
      outputCompression: outputCompression == unsetCopyWithValue
          ? this.outputCompression
          : outputCompression as int?,
      moderation: moderation == unsetCopyWithValue
          ? this.moderation
          : moderation as ImageModerationLevel?,
      stream: stream == unsetCopyWithValue ? this.stream : stream as bool?,
      partialImages: partialImages == unsetCopyWithValue
          ? this.partialImages
          : partialImages as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageEditRequest &&
          runtimeType == other.runtimeType &&
          listsEqual(image, other.image) &&
          listsEqual(additionalImages, other.additionalImages) &&
          imageFilename == other.imageFilename &&
          listsEqual(mask, other.mask) &&
          maskFilename == other.maskFilename &&
          listsEqual(markup, other.markup) &&
          markupFilename == other.markupFilename &&
          prompt == other.prompt &&
          encryptedEditState == other.encryptedEditState &&
          model == other.model &&
          n == other.n &&
          size == other.size &&
          responseFormat == other.responseFormat &&
          user == other.user &&
          safetyIdentifier == other.safetyIdentifier &&
          background == other.background &&
          inputFidelity == other.inputFidelity &&
          quality == other.quality &&
          outputFormat == other.outputFormat &&
          complexity == other.complexity &&
          frameCount == other.frameCount &&
          frameDurationMs == other.frameDurationMs &&
          svg == other.svg &&
          outputCompression == other.outputCompression &&
          moderation == other.moderation &&
          stream == other.stream &&
          partialImages == other.partialImages;

  @override
  int get hashCode => Object.hashAll([
    encryptedEditState,
    listHash(image),
    listHash(additionalImages),
    imageFilename,
    listHash(mask),
    maskFilename,
    listHash(markup),
    markupFilename,
    prompt,
    model,
    n,
    size,
    responseFormat,
    user,
    safetyIdentifier,
    background,
    inputFidelity,
    quality,
    outputFormat,
    complexity,
    frameCount,
    frameDurationMs,
    svg,
    outputCompression,
    moderation,
    stream,
    partialImages,
  ]);

  @override
  String toString() =>
      'ImageEditRequest(image: ${image.length} bytes, imageFilename: ${imageFilename.length} chars, '
      'prompt: ${prompt.length} chars, mask: ${mask == null ? 'null' : '${mask!.length} bytes'}, '
      'maskFilename: ${maskFilename == null ? 'null' : '${maskFilename!.length} chars'}, '
      'markup: ${markup == null ? 'null' : '${markup!.length} bytes'}, markupFilename: ${imageIdentifierSummary(markupFilename)}, model: $model, n: $n, size: $size, responseFormat: $responseFormat, '
      'safetyIdentifier: ${imageIdentifierSummary(safetyIdentifier)}, user: ${user == null ? 'null' : '[REDACTED]'}, background: $background, '
      'inputFidelity: $inputFidelity, quality: $quality, outputFormat: $outputFormat, '
      'outputCompression: $outputCompression, moderation: $moderation, '
      'stream: $stream, partialImages: $partialImages)';
}

/// A request to create variations of an image.
///
/// Creates variations of an existing image.
///
/// ## Example
///
/// ```dart
/// final request = ImageVariationRequest(
///   image: originalImageBytes,
///   imageFilename: 'original.png',
///   n: 3,
/// );
/// ```
@immutable
class ImageVariationRequest {
  /// Creates an [ImageVariationRequest].
  const ImageVariationRequest({
    required this.image,
    required this.imageFilename,
    this.model,
    this.n,
    this.responseFormat,
    this.size,
    this.user,
  });

  /// The image to use as the basis for variations.
  ///
  /// Must be a valid PNG file, less than 4MB, and square.
  final Uint8List image;

  /// The filename of the image.
  final String imageFilename;

  /// The model to use.
  ///
  /// Only `dall-e-2` is supported.
  final String? model;

  /// The number of images to generate.
  final int? n;

  /// The format for the generated images.
  final ImageResponseFormat? responseFormat;

  /// The size of the generated images.
  final ImageSize? size;

  /// A unique identifier representing your end-user.
  final String? user;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImageVariationRequest &&
          runtimeType == other.runtimeType &&
          imageFilename == other.imageFilename;

  @override
  int get hashCode => imageFilename.hashCode;

  @override
  String toString() => 'ImageVariationRequest(image: $imageFilename)';
}

/// Image response format options.
enum ImageResponseFormat {
  /// Unknown format — forward-compat fallback for unrecognized values.
  unknown._('unknown'),

  /// Return a URL to the generated image.
  url._('url'),

  /// Return the image as base64-encoded JSON.
  b64Json._('b64_json');

  const ImageResponseFormat._(this._value);

  /// Creates from JSON string. Unknown values map to
  /// [ImageResponseFormat.unknown].
  factory ImageResponseFormat.fromJson(String json) {
    return values.firstWhere(
      (e) => e._value == json,
      orElse: () => ImageResponseFormat.unknown,
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

/// Image style options.
enum ImageStyle {
  /// Unknown style — forward-compat fallback for unrecognized values.
  unknown._('unknown'),

  /// Vivid style (more hyper-real and dramatic).
  vivid._('vivid'),

  /// Natural style (more realistic, less hyper-real).
  natural._('natural');

  const ImageStyle._(this._value);

  /// Creates from JSON string. Unknown values map to [ImageStyle.unknown].
  factory ImageStyle.fromJson(String json) {
    return values.firstWhere(
      (e) => e._value == json,
      orElse: () => ImageStyle.unknown,
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}
