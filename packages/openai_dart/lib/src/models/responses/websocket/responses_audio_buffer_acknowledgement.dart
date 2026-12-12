part of 'responses_server_event.dart';

/// A successful audio buffer operation on a Responses WebSocket lane.
@immutable
final class ResponsesAudioBufferAcknowledgement extends ResponsesServerEvent {
  const ResponsesAudioBufferAcknowledgement._({
    required this.type,
    required this.bufferId,
    required this.streamId,
    required this.expiresAt,
    required this.format,
    required this.rawJson,
  });

  @override
  final String type;

  /// Buffer identity supplied by the caller.
  final String bufferId;

  @override
  final String? streamId;

  /// Expiration in Unix seconds on creation and append acknowledgements.
  final int? expiresAt;

  /// Echoed audio format on creation acknowledgements.
  final ResponsesAudioFormat? format;

  @override
  final Map<String, dynamic> rawJson;

  /// Parses a created, appended or deleted acknowledgement.
  factory ResponsesAudioBufferAcknowledgement.fromJson(
    Map<String, dynamic> json,
  ) {
    final raw = snapshotResponsesJson(
      json,
      'ResponsesAudioBufferAcknowledgement',
    );
    final type = raw['type'];
    if (type != 'content_part_buffer.created' &&
        type != 'content_part_buffer.appended' &&
        type != 'content_part_buffer.deleted') {
      throw const FormatException('Unknown audio buffer acknowledgement');
    }
    final bufferId = requireJsonString(
      raw['buffer_id'],
      'Audio buffer acknowledgement.buffer_id',
    );
    if (bufferId.isEmpty || bufferId.runes.length > 32) {
      throw const FormatException('Invalid audio buffer acknowledgement ID');
    }
    ResponsesAudioFormat? format;
    if (type == 'content_part_buffer.created') {
      final content = requireJsonObject(
        raw['content'],
        'Audio buffer acknowledgement.content',
      );
      if (content['type'] != 'input_audio') {
        throw const FormatException('Expected an audio buffer content object');
      }
      format = ResponsesAudioFormat.fromJson(
        requireJsonObject(
          content['format'],
          'Audio buffer acknowledgement.content.format',
        ),
      );
    }
    return ResponsesAudioBufferAcknowledgement._(
      type: type as String,
      bufferId: bufferId,
      streamId: optionalJsonString(
        raw,
        'stream_id',
        'Audio buffer acknowledgement',
      ),
      expiresAt: type == 'content_part_buffer.deleted'
          ? null
          : requireJsonInt(
              raw['expires_at'],
              'Audio buffer acknowledgement.expires_at',
            ),
      format: format,
      rawJson: raw,
    );
  }

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  bool operator ==(Object other) =>
      other is ResponsesAudioBufferAcknowledgement &&
      mapsDeepEqual(rawJson, other.rawJson);

  @override
  int get hashCode => mapDeepHashCode(rawJson);

  @override
  String toString() => 'ResponsesAudioBufferAcknowledgement(type: $type)';
}
