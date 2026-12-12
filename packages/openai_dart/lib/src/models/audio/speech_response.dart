import 'dart:typed_data';

/// Buffered audio returned by speech synthesis and its HTTP metadata.
class SpeechResponse {
  /// Creates a speech response with an immutable snapshot of its headers.
  SpeechResponse({
    required this.bytes,
    required this.statusCode,
    required Map<String, String> headers,
  }) : headers = Map.unmodifiable(headers);

  /// The generated audio bytes.
  final Uint8List bytes;

  /// The HTTP response status.
  final int statusCode;

  /// The HTTP response headers.
  final Map<String, String> headers;

  /// The server's Content-Type, including any media type parameters.
  String? get contentType {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'content-type') return entry.value;
    }
    return null;
  }

  @override
  String toString() =>
      'SpeechResponse(statusCode: $statusCode, bytes: ${bytes.length}, '
      'headers: ${headers.length})';
}
