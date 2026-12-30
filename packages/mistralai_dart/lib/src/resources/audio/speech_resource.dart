import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/audio/speech_request.dart';
import '../../models/audio/speech_response.dart';
import '../../models/audio/speech_stream_event.dart';
import '../base_resource.dart';
import '../streaming_resource.dart';

/// Resource for speech synthesis (text-to-speech) operations.
///
/// Provides text-to-speech capabilities with optional streaming.
///
/// Example usage:
/// ```dart
/// // Generate speech
/// final response = await client.audio.speech.create(
///   request: SpeechRequest(
///     input: 'Hello, world!',
///     model: 'voxtral-mini-tts-3-0',
///     voiceId: 'voice-123',
///   ),
/// );
/// print(response.audioData.length);
///
/// // Stream speech
/// final stream = client.audio.speech.createStream(
///   request: SpeechRequest(input: 'Hello!'),
/// );
///
/// await for (final event in stream) {
///   if (event is SpeechStreamAudioDelta) {
///     // Process audio chunk
///   }
/// }
/// ```
class SpeechResource extends ResourceBase with StreamingResource {
  /// Creates a [SpeechResource].
  SpeechResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static Map<String, dynamic> _body(
    SpeechRequest request, {
    required bool stream,
  }) {
    final data = request.toJson()..['stream'] = stream;
    if (data['voice_id'] != null && data['ref_audio'] != null) {
      throw ArgumentError('Choose either voiceId or refAudio.');
    }
    return data;
  }

  /// Creates speech from text.
  ///
  /// The [request] contains the input text, model, and options.
  ///
  /// Returns a [SpeechResponse] containing base64-encoded audio data.
  ///
  /// Throws [MistralException] if the request fails.
  Future<SpeechResponse> create({required SpeechRequest request}) async {
    final url = requestBuilder.buildUrl('/v1/audio/speech');

    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(_body(request, stream: false));

    final response = await interceptorChain.execute(httpRequest);

    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SpeechResponse.fromJson(responseBody);
  }

  /// Creates speech from text with streaming.
  ///
  /// The [request] contains the input text, model, and options.
  ///
  /// Returns a stream of [SpeechStreamEvent] chunks as the audio is generated.
  ///
  /// The optional [abortTrigger] cancels the streaming request.
  Stream<SpeechStreamEvent> createStream({
    required SpeechRequest request,
    Future<void>? abortTrigger,
  }) => streamRequest(
    () {
      final url = requestBuilder.buildUrl('/v1/audio/speech');

      final headers = requestBuilder.buildHeaders(
        additionalHeaders: {
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        },
      );

      final httpRequest = http.Request('POST', url)
        ..headers.addAll(headers)
        ..body = jsonEncode(_body(request, stream: true));
      return httpRequest;
    },
    (event) => SpeechStreamEvent.fromJson({
      ...event,
      if (event['type'] == null && event['_event'] is String)
        'type': event['_event'],
    }),
    abortTrigger: abortTrigger,
  );
}
