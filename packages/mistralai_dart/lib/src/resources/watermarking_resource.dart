import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/watermarking/detection_response.dart';
import 'base_resource.dart';
import 'platform_resource.dart';

/// Detects Mistral watermarks and file Content Credentials.
class WatermarkingResource extends ResourceBase with PlatformResource {
  /// Creates a watermark detector.
  WatermarkingResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _path = '/v1/watermarking/detect';

  /// Checks text using the JSON endpoint.
  Future<DetectionResponse> detectText({required String text}) {
    if (text.isEmpty) {
      return Future.error(ArgumentError('Text must not be empty.'));
    }
    return requestPlatform(
      'POST',
      _path,
      (json) => DetectionResponse.fromJson(json! as Map<String, dynamic>),
      body: {'text': text},
      redactErrorBody: true,
    );
  }

  /// Uploads a single file as multipart data.
  Future<DetectionResponse> detectFile({
    required List<int> bytes,
    required String filename,
  }) async {
    ensureNotClosed?.call();
    http.MultipartRequest build() =>
        http.MultipartRequest('POST', requestBuilder.buildUrl(_path))
          ..followRedirects = false
          ..headers.addAll(
            requestBuilder.buildHeaders(
              additionalHeaders: {'Accept': 'application/json'},
            ),
          )
          ..files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: filename),
          );
    final response = await interceptorChain.execute(
      build(),
      requestFactory: build,
      redactErrorBody: true,
    );
    if (response.statusCode >= 300) {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Unexpected redirect from the detection API.',
      );
    }
    try {
      return DetectionResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on FormatException {
      throw const FormatException('Invalid detection response.');
    }
  }
}
