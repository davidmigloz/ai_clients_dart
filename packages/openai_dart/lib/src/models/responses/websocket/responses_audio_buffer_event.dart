import 'dart:convert';

import 'package:meta/meta.dart';

import '../content/responses_audio_format.dart';
import 'websocket_json_helpers.dart';

/// A create, append or delete command for a temporary Responses audio buffer.
@immutable
final class ResponsesAudioBufferEvent {
  /// Creates a buffer in the selected lane. Wait for its acknowledgement.
  const ResponsesAudioBufferEvent.create({
    required this.bufferId,
    required ResponsesAudioFormat this.format,
    this.streamId,
  }) : type = 'content_part_buffer.create',
       data = null;

  /// Appends independently encoded standard base64 bytes to an existing buffer.
  const ResponsesAudioBufferEvent.append({
    required this.bufferId,
    required String this.data,
    this.streamId,
  }) : type = 'content_part_buffer.append',
       format = null;

  /// Encodes and appends one chunk without a data URL prefix.
  factory ResponsesAudioBufferEvent.appendBytes({
    required String bufferId,
    required List<int> bytes,
    String? streamId,
  }) => ResponsesAudioBufferEvent.append(
    bufferId: bufferId,
    data: base64Encode(bytes),
    streamId: streamId,
  );

  /// Discards an unused buffer in the selected lane.
  const ResponsesAudioBufferEvent.delete({
    required this.bufferId,
    this.streamId,
  }) : type = 'content_part_buffer.delete',
       format = null,
       data = null;

  /// Wire discriminator of this command.
  final String type;

  /// Buffer identity, scoped to the connection and lane.
  final String bufferId;

  /// Originating lane, or null for the default lane.
  final String? streamId;

  /// Format declared when creating a buffer.
  final ResponsesAudioFormat? format;

  /// Base64 bytes for an append command.
  final String? data;

  static final _lanePattern = RegExp(r'^[A-Za-z0-9_.-]+$');

  /// Serializes this command. A lane helper can supply its routing identity.
  Map<String, dynamic> toJson() => _toJson(streamId);

  /// Serializes this command for an explicit lane, checking any supplied ID.
  Map<String, dynamic> toLaneJson(String? lane) {
    if (streamId != null && streamId != lane) {
      throw ArgumentError('Audio buffer stream ID does not match its lane');
    }
    return _toJson(lane);
  }

  Map<String, dynamic> _toJson(String? lane) {
    if (bufferId.isEmpty || bufferId.runes.length > 32) {
      throw ArgumentError(
        'Audio buffer ID must be between 1 and 32 characters',
      );
    }
    if (lane != null &&
        (lane.length > 256 ||
            _lanePattern.matchAsPrefix(lane)?.end != lane.length)) {
      throw ArgumentError('Invalid Responses WebSocket stream ID');
    }
    if (data case final value?) {
      if (value.length > 512 * 1024 || !isResponsesBase64(value)) {
        throw ArgumentError(
          'Expected standard base64 audio chunk without a data URL prefix',
        );
      }
      final padding = value.endsWith('==') ? 2 : (value.endsWith('=') ? 1 : 0);
      if ((value.length ~/ 4) * 3 - padding > 256 * 1024) {
        throw ArgumentError('An audio append accepts at most 256 KiB of audio');
      }
    }
    return {
      'type': type,
      'buffer_id': bufferId,
      'stream_id': ?lane,
      if (format case final format?)
        'content': {'type': 'input_audio', 'format': format.toRequestJson()},
      'data': ?data,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is ResponsesAudioBufferEvent &&
      type == other.type &&
      bufferId == other.bufferId &&
      streamId == other.streamId &&
      format == other.format &&
      data == other.data;

  @override
  int get hashCode => Object.hash(type, bufferId, streamId, format, data);

  @override
  String toString() =>
      'ResponsesAudioBufferEvent(type: $type, streamId: ${responsesPresence(streamId)})';
}
