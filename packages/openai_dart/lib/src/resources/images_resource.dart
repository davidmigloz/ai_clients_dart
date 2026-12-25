import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../errors/exceptions.dart';
import '../models/images/images.dart';
import '../utils/private_agent_inspection_http.dart';
import '../utils/private_audio_http.dart';
import 'base_resource.dart';
import 'streaming_resource.dart';

/// Resource for image operations.
///
/// Provides image generation, editing, and variation capabilities using
/// GPT image models (e.g. `gpt-image-2.5-flare`) and DALL-E.
///
/// Access this resource through [OpenAIClient.images].
///
/// ## Example
///
/// ```dart
/// // Generate an image with GPT Image 2.5
/// final response = await client.images.generate(
///   ImageGenerationRequest(
///     model: ImageModels.gptImage25Flare,
///     prompt: 'A white cat sitting on a windowsill',
///     size: ImageSize.size1024x1024,
///     background: ImageBackground.transparent,
///   ),
/// );
///
/// // GPT image models always return base64; decode before using as bytes.
/// final b64Json = response.data.first.b64Json;
/// if (b64Json == null) {
///   throw StateError('Expected base64 image data but got null');
/// }
/// final bytes = base64Decode(b64Json);
/// print('Tokens used: ${response.usage?.totalTokens}');
/// ```
class ImagesResource extends ResourceBase with StreamingResource {
  /// Creates an [ImagesResource].
  ImagesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  static const _generateEndpoint = '/images/generations';
  static const _editEndpoint = '/images/edits';
  static const _variationEndpoint = '/images/variations';

  /// Generates images from a text prompt.
  ///
  /// Creates one or more images based on the provided text description.
  ///
  /// ## Parameters
  ///
  /// - [request] - The image generation request.
  ///
  /// ## Returns
  ///
  /// An [ImageResponse] containing the generated images.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response = await client.images.generate(
  ///   ImageGenerationRequest(
  ///     model: ImageModels.gptImage25Flare,
  ///     prompt: 'A beautiful sunset over mountains',
  ///     size: ImageSize.size1536x1024,
  ///     quality: ImageQuality.high,
  ///     outputFormat: ImageOutputFormat.webp,
  ///   ),
  /// );
  ///
  /// for (final image in response.data) {
  ///   print('Base64 image: ${image.b64Json?.length} chars');
  /// }
  /// ```
  Future<ImageResponse> generate(ImageGenerationRequest request) async {
    ensureNotClosed?.call();
    request.validate();
    if (request.stream ?? false) {
      throw ArgumentError(
        'generate() does not support stream: true. The server returns SSE '
        'for streaming generations, which this method cannot parse. Use '
        'generateStream() instead.',
      );
    }
    final url = requestBuilder.buildUrl(_generateEndpoint);
    final httpRequest = http.Request('POST', url);
    httpRequest.headers.addAll(
      privateAgentInspectionExternal(httpRequest, requestBuilder.buildHeaders),
    );
    httpRequest.headers['content-type'] = 'application/json; charset=utf-8';
    httpRequest.headers['accept'] = 'application/json';
    httpRequest.bodyBytes = utf8.encode(jsonEncode(request.toJson()));
    final response = await sendPrivateAudioRequest(
      httpRequest,
      interceptorChain: interceptorChain,
      context: 'Images',
    );
    return _parseImageResponse(response);
  }

  /// Streams image generation as Server-Sent Events (GPT image models only).
  ///
  /// Forces `stream: true` on the request. Yields one or more
  /// [ImageGenPartialImageEvent]s followed by a terminal
  /// [ImageGenCompletedEvent] carrying the final image and token-based usage.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final stream = client.images.generateStream(
  ///   ImageGenerationRequest(
  ///     model: ImageModels.gptImage25Flare,
  ///     prompt: 'A white cat wearing a top hat',
  ///     partialImages: 2,
  ///   ),
  /// );
  ///
  /// await for (final event in stream) {
  ///   switch (event) {
  ///     case ImageGenPartialImageEvent():
  ///       print('partial #${event.partialImageIndex}');
  ///     case ImageGenCompletedEvent():
  ///       print('done — ${event.usage.totalTokens} tokens');
  ///     case ImageGenUnknownEvent():
  ///       // Forward-compatibility fallback.
  ///   }
  /// }
  /// ```
  Stream<ImageGenStreamEvent> generateStream(
    ImageGenerationRequest request, {
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final body = _streamingBody(request.toJson());
    return streamSseEvents(
      endpoint: _generateEndpoint,
      body: body,
      abortTrigger: abortTrigger,
    ).map((json) {
      final sseEvent = json['_event'] as String?;
      final error = json['error'];
      if (sseEvent == 'error' || error != null) {
        throwInlineStreamError(json, sseEvent, error, redactDiagnostics: true);
      }
      try {
        return ImageGenStreamEvent.fromJson(json);
      } on FormatException {
        throw ParseException(
          message: 'Failed to parse image generation stream event.',
          responseBody: jsonEncode(json),
          cause: const FormatException('A known image event field is invalid.'),
        );
      } on TypeError {
        throw ParseException(
          message: 'Failed to parse image generation stream event.',
          responseBody: jsonEncode(json),
          cause: const FormatException('A known image event field is invalid.'),
        );
      }
    });
  }

  /// Creates edited or extended images.
  ///
  /// Given an original image and a mask, generates new images where
  /// the mask area has been replaced based on the prompt.
  ///
  /// ## Parameters
  ///
  /// - [request] - The image edit request with image, mask, and prompt.
  ///
  /// ## Returns
  ///
  /// An [ImageResponse] containing the edited images.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final imageBytes = File('original.png').readAsBytesSync();
  ///
  /// final response = await client.images.edit(
  ///   ImageEditRequest(
  ///     image: imageBytes,
  ///     imageFilename: 'original.png',
  ///     prompt: 'Add a rainbow in the sky',
  ///     model: ImageModels.gptImage25Flare,
  ///     quality: ImageQuality.max,
  ///   ),
  /// );
  /// ```
  Future<ImageResponse> edit(ImageEditRequest request) async {
    ensureNotClosed?.call();
    if (request.stream ?? false) {
      throw ArgumentError(
        'edit() does not support stream: true. The server returns SSE for '
        'streaming edits, which this method cannot parse. Use editStream() '
        'instead.',
      );
    }
    final httpRequest = _createEditMultipartRequest(request);
    httpRequest.headers.addAll(
      privateAgentInspectionExternal(
        httpRequest,
        requestBuilder.buildMultipartHeaders,
      ),
    );
    httpRequest.headers['accept'] = 'application/json';
    final response = await sendPrivateAudioRequest(
      httpRequest,
      interceptorChain: interceptorChain,
      context: 'Images',
    );
    return _parseImageResponse(response);
  }

  /// Creates edited images using JSON payload references.
  ///
  /// This method sends `application/json` and is intended for GPT image
  /// editing workflows where images are referenced by URL or File ID.
  Future<ImageResponse> editJson(ImageEditJsonRequest request) async {
    ensureNotClosed?.call();
    request.validate();
    if (request.stream ?? false) {
      throw ArgumentError(
        'editJson() does not support stream: true. Use editJsonStream() '
        'instead.',
      );
    }
    final url = requestBuilder.buildUrl(_editEndpoint);
    final httpRequest = http.Request('POST', url);
    httpRequest.headers.addAll(
      privateAgentInspectionExternal(httpRequest, requestBuilder.buildHeaders),
    );
    httpRequest.headers['content-type'] = 'application/json; charset=utf-8';
    httpRequest.headers['accept'] = 'application/json';
    httpRequest.bodyBytes = utf8.encode(jsonEncode(request.toJson()));
    final response = await sendPrivateAudioRequest(
      httpRequest,
      interceptorChain: interceptorChain,
      context: 'Images',
    );
    return _parseImageResponse(response);
  }

  /// Streams an image edit using a JSON payload (GPT image models only).
  ///
  /// Forces `stream: true` on the request. Yields
  /// [ImageEditPartialImageEvent]s then a terminal [ImageEditCompletedEvent].
  Stream<ImageEditStreamEvent> editJsonStream(
    ImageEditJsonRequest request, {
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    final body = _streamingBody(request.toJson());
    return streamSseEvents(
      endpoint: _editEndpoint,
      body: body,
      abortTrigger: abortTrigger,
    ).map(_mapEditEvent);
  }

  /// Streams a multipart image edit (GPT image models only).
  ///
  /// Forces `stream: true` on the multipart body. Yields
  /// [ImageEditPartialImageEvent]s then a terminal [ImageEditCompletedEvent].
  ///
  /// When [abortTrigger] completes, the underlying HTTP connection is closed
  /// and the stream terminates — same contract as [generateStream] and
  /// [editJsonStream].
  Stream<ImageEditStreamEvent> editStream(
    ImageEditRequest request, {
    Future<void>? abortTrigger,
  }) {
    // Perform the closed-client check eagerly (before the stream is
    // listened to), matching the pattern used by generateStream and
    // editJsonStream. Without this, the `async*` body is lazy and defers
    // the check inside sendStream until subscription time.
    ensureNotClosed?.call();
    return _editStreamImpl(request, abortTrigger: abortTrigger);
  }

  Stream<ImageEditStreamEvent> _editStreamImpl(
    ImageEditRequest request, {
    Future<void>? abortTrigger,
  }) {
    final multipart = _createEditMultipartRequest(
      request.copyWith(stream: true),
    );
    return streamSseEventsForRequest(
      request: multipart,
      abortTrigger: abortTrigger,
    ).transform(
      StreamTransformer<
        Map<String, dynamic>,
        ImageEditStreamEvent
      >.fromHandlers(
        handleData: (json, sink) {
          try {
            sink.add(_mapEditEvent(json));
          } catch (error, stackTrace) {
            sink
              ..addError(error, stackTrace)
              ..close();
          }
        },
      ),
    );
  }

  Map<String, dynamic> _streamingBody(Map<String, dynamic> body) {
    final format = body['output_format'];
    if (format == 'gif' || format == 'svg') {
      throw const FormatException(
        'GIF and SVG Images output cannot be streamed',
      );
    }
    return {...body, 'stream': true};
  }

  ImageEditStreamEvent _mapEditEvent(Map<String, dynamic> json) {
    final sseEvent = json['_event'] as String?;
    final error = json['error'];
    if (sseEvent == 'error' || error != null) {
      throwInlineStreamError(json, sseEvent, error, redactDiagnostics: true);
    }
    try {
      return ImageEditStreamEvent.fromJson(json);
    } on FormatException {
      throw ParseException(
        message: 'Failed to parse image edit stream event.',
        responseBody: jsonEncode(json),
        cause: const FormatException('A known image event field is invalid.'),
      );
    } on TypeError {
      throw ParseException(
        message: 'Failed to parse image edit stream event.',
        responseBody: jsonEncode(json),
        cause: const FormatException('A known image event field is invalid.'),
      );
    }
  }

  /// Creates variations of an existing image.
  ///
  /// Generates images that are similar in style and content to
  /// the provided image.
  ///
  /// ## Parameters
  ///
  /// - [request] - The image variation request with source image.
  ///
  /// ## Returns
  ///
  /// An [ImageResponse] containing the image variations.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final imageBytes = File('original.png').readAsBytesSync();
  ///
  /// final response = await client.images.createVariation(
  ///   ImageVariationRequest(
  ///     image: imageBytes,
  ///     imageFilename: 'original.png',
  ///     n: 3, // Generate 3 variations
  ///     size: ImageSize.size512x512,
  ///   ),
  /// );
  /// ```
  Future<ImageResponse> createVariation(ImageVariationRequest request) async {
    ensureNotClosed?.call();
    final httpRequest = _createVariationMultipartRequest(request);
    httpRequest.headers.addAll(
      privateAgentInspectionExternal(
        httpRequest,
        requestBuilder.buildMultipartHeaders,
      ),
    );
    httpRequest.headers['accept'] = 'application/json';
    final response = await sendPrivateAudioRequest(
      httpRequest,
      interceptorChain: interceptorChain,
      context: 'image variation',
    );
    return _parseImageResponse(response, context: 'image variation');
  }

  ImageResponse _parseImageResponse(
    http.Response response, {
    String context = 'Images',
  }) {
    final result = parsePrivateAudioResponse(
      response,
      ImageResponse.fromJson,
      context,
    );
    final requestId = response.headers.entries
        .where((entry) => entry.key.toLowerCase() == 'x-request-id')
        .firstOrNull
        ?.value;
    return requestId == null ? result : result.copyWith(requestId: requestId);
  }

  http.MultipartRequest _createEditMultipartRequest(ImageEditRequest request) {
    request.validate();
    final url = requestBuilder.buildUrl(_editEndpoint);
    final httpRequest = http.MultipartRequest('POST', url);

    if (request.encryptedEditState case final state?) {
      httpRequest.fields['encrypted_edit_state'] = state;
    }
    // Add image file. Passing an explicit Content-Type is required for
    // GPT image models when `stream=true` — the server's streaming
    // multipart parser rejects parts with the default
    // `application/octet-stream` content-type.
    final field = request.additionalImages.isEmpty ? 'image' : 'image[]';
    void addImage(String name, List<int> bytes) {
      httpRequest.files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: name,
          contentType: _inferImageContentType(name),
        ),
      );
    }

    addImage(request.imageFilename, request.image);
    for (final image in request.additionalImages) {
      addImage(image.filename, image.bytes);
    }

    // Add mask if provided
    if (request.mask != null) {
      final maskName = request.maskFilename ?? 'mask.png';
      httpRequest.files.add(
        http.MultipartFile.fromBytes(
          'mask',
          request.mask!,
          filename: maskName,
          contentType: _inferImageContentType(maskName),
        ),
      );
    }

    if (request.markup != null) {
      httpRequest.files.add(
        http.MultipartFile.fromBytes(
          'markup',
          request.markup!,
          filename: request.markupFilename ?? 'markup.png',
          contentType: MediaType('image', 'png'),
        ),
      );
    }

    // Add required fields
    httpRequest.fields['prompt'] = request.prompt;
    httpRequest.fields['model'] = request.model;

    // Add optional fields
    if (request.n != null) {
      httpRequest.fields['n'] = request.n.toString();
    }
    if (request.size != null) {
      httpRequest.fields['size'] = request.size!.toJson();
    }
    if (request.responseFormat != null) {
      httpRequest.fields['response_format'] = request.responseFormat!.toJson();
    }
    if (request.user != null) {
      httpRequest.fields['user'] = request.user!;
    }
    if (request.safetyIdentifier != null) {
      httpRequest.fields['safety_identifier'] = request.safetyIdentifier!;
    }
    if (request.background != null) {
      httpRequest.fields['background'] = request.background!.toJson();
    }
    if (request.inputFidelity != null) {
      httpRequest.fields['input_fidelity'] = request.inputFidelity!.toJson();
    }
    if (request.quality != null) {
      httpRequest.fields['quality'] = request.quality!.toJson();
    }
    if (request.outputFormat != null) {
      httpRequest.fields['output_format'] = request.outputFormat!.toJson();
    }
    if (request.complexity case final complexity?) {
      httpRequest.fields['complexity'] = complexity.toJson();
    }
    if (request.frameCount case final frameCount?) {
      httpRequest.fields['frame_count'] = frameCount.toString();
    }
    if (request.frameDurationMs case final frameDurationMs?) {
      httpRequest.fields['frame_duration_ms'] = frameDurationMs.toString();
    }
    if (request.svg?.model case final model?) {
      httpRequest.fields['svg[model]'] = model;
    }
    if (request.svg?.reasoning?.effort case final effort?) {
      httpRequest.fields['svg[reasoning][effort]'] = effort.toJson();
    }
    if (request.outputCompression != null) {
      httpRequest.fields['output_compression'] = request.outputCompression
          .toString();
    }
    if (request.moderation != null) {
      httpRequest.fields['moderation'] = request.moderation!.toJson();
    }
    if (request.stream != null) {
      httpRequest.fields['stream'] = request.stream! ? 'true' : 'false';
    }
    if (request.partialImages != null) {
      httpRequest.fields['partial_images'] = request.partialImages.toString();
    }

    return httpRequest;
  }

  http.MultipartRequest _createVariationMultipartRequest(
    ImageVariationRequest request,
  ) {
    final url = requestBuilder.buildUrl(_variationEndpoint);
    final httpRequest = http.MultipartRequest('POST', url);

    // Add image file with an explicit Content-Type — keeps parity with
    // the edit endpoint so consumers get predictable behavior.
    httpRequest.files.add(
      http.MultipartFile.fromBytes(
        'image',
        request.image,
        filename: request.imageFilename,
        contentType: _inferImageContentType(request.imageFilename),
      ),
    );

    // Add optional fields
    if (request.model != null) {
      httpRequest.fields['model'] = request.model!;
    }
    if (request.n != null) {
      httpRequest.fields['n'] = request.n.toString();
    }
    if (request.size != null) {
      httpRequest.fields['size'] = request.size!.toJson();
    }
    if (request.responseFormat != null) {
      httpRequest.fields['response_format'] = request.responseFormat!.toJson();
    }
    if (request.user != null) {
      httpRequest.fields['user'] = request.user!;
    }

    return httpRequest;
  }

  /// Infers a multipart `Content-Type` from an image filename.
  ///
  /// Covers the formats accepted by the OpenAI images endpoints
  /// (`png`, `jpeg`/`jpg`, `webp`, `gif`). Falls back to
  /// `application/octet-stream` for unknown extensions — callers can still
  /// set their filename precisely to match a supported extension.
  static MediaType _inferImageContentType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.gif')) return MediaType('image', 'gif');
    return MediaType('application', 'octet-stream');
  }
}
