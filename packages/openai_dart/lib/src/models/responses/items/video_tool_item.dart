import 'dart:convert';

import '../../common/json_helpers.dart';
import '../content/responses_video.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// The four video tool item discriminators.
enum VideoToolItemType {
  /// Requests source metadata.
  metadataCall('video_metadata_call'),

  /// Returns source metadata.
  metadataResult('video_metadata_call_output'),

  /// Requests frames or audio from an interval.
  readCall('video_read_call'),

  /// Returns frames or audio.
  readResult('video_read_call_output');

  const VideoToolItemType(this.value);

  /// Exact discriminator used by Responses.
  final String value;

  /// Reads the exact discriminator.
  factory VideoToolItemType.fromJson(Object? value) => switch (value) {
    'video_metadata_call' => metadataCall,
    'video_metadata_call_output' => metadataResult,
    'video_read_call' => readCall,
    'video_read_call_output' => readResult,
    _ => throw const UnsupportedResponsesDiscriminator('VideoToolItemType'),
  };
}

/// A video tool call or result that can be inspected and replayed.
final class VideoToolItem extends ResponsesWireData with ResponsesWireValue {
  const VideoToolItem._({
    required this.type,
    required this.callId,
    this.id,
    this.execution,
    this.status,
    this.videoId,
    this.fileId,
    this.startSeconds,
    this.endSeconds,
    this.compression,
    this.modalities,
    this.frames,
    this.metadata,
    this.media,
    this.error,
    super.wire,
  });

  /// Supplies source properties for a client-executed metadata call.
  factory VideoToolItem.metadataResult({
    required String callId,
    required VideoMetadata metadata,
  }) {
    _validateCallId(callId);
    final fps = metadata.sourceFps;
    if (metadata.width < 1 ||
        metadata.width > 4294967295 ||
        metadata.height < 1 ||
        metadata.height > 4294967295 ||
        !metadata.durationSeconds.isFinite ||
        metadata.durationSeconds <= 0 ||
        fps == null ||
        !fps.isFinite ||
        fps <= 0) {
      throw const FormatException(
        'Client video metadata needs positive dimensions, duration and frame rate',
      );
    }
    return VideoToolItem._(
      type: VideoToolItemType.metadataResult,
      callId: callId,
      execution: VideoExecution.client,
      metadata: metadata,
    );
  }

  /// Supplies frames or audio for a client-executed video read.
  factory VideoToolItem.readResult({
    required String callId,
    required VideoMedia media,
  }) {
    _validateCallId(callId);
    final frames = media.frames ?? const <VideoFrame>[];
    if ((frames.isEmpty && media.audio == null) || frames.length > 16384) {
      throw const FormatException(
        'Supply video frames or audio for a client read',
      );
    }
    num previous = -1;
    for (final frame in frames) {
      final imageUrl = frame.imageUrl;
      final time = frame.timestampSeconds;
      if (!time.isFinite ||
          time < 0 ||
          time <= previous ||
          imageUrl == null ||
          !_frameDataUrl.hasMatch(imageUrl)) {
        throw const FormatException(
          'Video frames need increasing timestamps and PNG or JPEG data URLs',
        );
      }
      previous = time;
    }
    if (media.audio case final audio?) {
      if (!audio.startSeconds.isFinite ||
          audio.startSeconds < 0 ||
          audio.audioUrl == null ||
          audio.audioUrl!.length > 50 * 1024 * 1024 ||
          !_clientAudioDataUrl.hasMatch(audio.audioUrl!)) {
        throw const FormatException(
          'Client video audio needs a WAV or M4A data URL and valid start time',
        );
      }
    }
    return VideoToolItem._(
      type: VideoToolItemType.readResult,
      callId: callId,
      execution: VideoExecution.client,
      status: 'completed',
      media: media,
    );
  }

  /// Returns an application error string for a client-executed interval read.
  factory VideoToolItem.readError({
    required String callId,
    required String message,
  }) {
    _validateCallId(callId);
    if (message.isEmpty || message.runes.length > 2000) {
      throw const FormatException(
        'Video tool error must be 1 to 2000 characters',
      );
    }
    return VideoToolItem._(
      type: VideoToolItemType.readResult,
      callId: callId,
      execution: VideoExecution.client,
      status: 'completed',
      error: message,
    );
  }

  static final _frameDataUrl = RegExp(
    r'^\s*data:image/(?:png|jpeg)(?:;[^;,=]+=[^;,]*)*;base64(?:;[^;,=]+=[^;,]*)*,\s*[A-Za-z0-9+/]',
    caseSensitive: false,
  );
  static final _clientAudioDataUrl = RegExp(
    r'^\s*data:audio/(?:wav|wave|x-wav|mp4|m4a|x-m4a)(?:;[^;,=]+=[^;,]*)*;base64(?:;[^;,=]+=[^;,]*)*,\s*[A-Za-z0-9+/]',
    caseSensitive: false,
  );

  /// Kind of call or result.
  final VideoToolItemType type;

  /// Returned item identifier, if present.
  final String? id;

  /// Correlation ID used when replying to a call.
  final String callId;

  /// Where the read is performed, when present.
  final VideoExecution? execution;

  /// Read status as reported by the provider.
  final String? status;

  /// Application ID of the requested client-side video.
  final String? videoId;

  /// Uploaded file ID of the requested hosted video.
  final String? fileId;

  /// Inclusive start of the requested interval.
  final num? startSeconds;

  /// Exclusive end of the requested interval.
  final num? endSeconds;

  /// Requested compression, when supplied.
  final num? compression;

  /// Requested media, when supplied.
  final List<VideoModality>? modalities;

  /// Frame extraction options, when requested.
  final VideoFrameOptions? frames;

  /// Result metadata, when available.
  final VideoMetadata? metadata;

  /// Result video media, when available.
  final VideoMedia? media;

  /// Tool error string, when returned instead of a result object.
  final String? error;

  /// Reads a tool item, preserving the original data for exact replay.
  factory VideoToolItem.fromJson(
    Map<String, dynamic> json, {
    bool returned = false,
  }) {
    const context = 'VideoToolItem';
    final raw = snapshotResponsesJson(json, context);
    final type = VideoToolItemType.fromJson(raw['type']);
    final output = raw['output'];
    final modalities = raw['modalities'];
    final frameOptions = raw['frames'];
    final read = type == VideoToolItemType.readCall;
    final result =
        type == VideoToolItemType.metadataResult ||
        type == VideoToolItemType.readResult;
    final metadataResult = type == VideoToolItemType.metadataResult;
    final requiredOutput = result && (!returned || metadataResult);
    if ((output != null || requiredOutput) &&
        (output is! String && output is! Map<String, dynamic>)) {
      throw const FormatException(
        'VideoToolItem.output must be a result object or error string',
      );
    }
    final id = optionalJsonString(
      raw,
      'id',
      context,
      nullable: !returned && result,
    );
    final execution = raw['execution'] == null
        ? null
        : VideoExecution.fromJson(raw['execution']);
    final status = optionalJsonString(raw, 'status', context);
    if ((returned || !result) && id == null ||
        (returned ? !read : !metadataResult) && execution == null ||
        !metadataResult && result && status == null ||
        read && status == null) {
      throw const FormatException(
        'Video tool item is missing required identity or status',
      );
    }
    return VideoToolItem._(
      type: type,
      id: id,
      callId: requireJsonString(raw['call_id'], '$context.call_id'),
      execution: execution,
      status: status,
      videoId: optionalJsonString(
        raw,
        'video_id',
        context,
        nullable: !returned,
      ),
      fileId: optionalJsonString(raw, 'file_id', context, nullable: !returned),
      startSeconds: _optionalNumber(raw, 'start_seconds'),
      endSeconds: _optionalNumber(raw, 'end_seconds'),
      compression: _optionalNumber(raw, 'compression'),
      modalities: switch (modalities) {
        final List<Object?> items => List.unmodifiable(
          items.map(VideoModality.fromJson),
        ),
        null => null,
        _ => throw const FormatException(
          'VideoToolItem.modalities must be a list',
        ),
      },
      frames: frameOptions == null
          ? null
          : VideoFrameOptions.fromJson(
              requireJsonObject(frameOptions, '$context.frames'),
            ),
      metadata: metadataResult && output is Map<String, dynamic>
          ? VideoMetadata.fromJson(output)
          : null,
      media:
          type == VideoToolItemType.readResult && output is Map<String, dynamic>
          ? VideoMedia.fromJson(output)
          : null,
      error: result && output is String ? output : null,
      wire: ResponsesWireSnapshot(raw),
    );
  }

  /// Serializes an item that can be used as Responses request input.
  ///
  /// Partial calls and payloads omitted by the server can be inspected with
  /// [toJson]. They cannot be fed back as completed call history.
  Map<String, dynamic> toInputJson() {
    _validateCallId(callId);
    final hasSource = switch (execution) {
      VideoExecution.server => _validReplaySource(fileId) && videoId == null,
      VideoExecution.client => _validReplaySource(videoId) && fileId == null,
      null => false,
    };
    switch (type) {
      case VideoToolItemType.metadataCall:
        if (id == null || !hasSource) {
          throw const FormatException(
            'Video metadata replay needs its original ID and execution mode',
          );
        }
      case VideoToolItemType.readCall:
        if (id == null ||
            !hasSource ||
            status != 'completed' ||
            startSeconds == null ||
            startSeconds! < 0 ||
            endSeconds == null ||
            endSeconds! <= startSeconds! ||
            modalities == null ||
            modalities!.isEmpty ||
            modalities!.toSet().length != modalities!.length ||
            (modalities!.contains(VideoModality.frames) && frames == null)) {
          throw const FormatException(
            'Video read replay needs a completed call with its interval and modalities',
          );
        }
      case VideoToolItemType.metadataResult:
        if (execution != VideoExecution.server &&
            (metadata?.sourceFps == null || metadata!.sourceFps! <= 0)) {
          throw const FormatException(
            'Client video metadata replay requires a positive source frame rate',
          );
        }
        if (metadata == null && error == null) {
          throw const FormatException('Video metadata replay needs its result');
        }
      case VideoToolItemType.readResult:
        if (execution == null ||
            status != 'completed' ||
            (media == null && error == null)) {
          throw const FormatException(
            'Video read replay needs a completed result',
          );
        }
        if (media case final media?) {
          if ((media.frames?.any((frame) => frame.imageUrl == null) ?? false) ||
              (media.audio != null && media.audio!.audioUrl == null)) {
            throw const FormatException(
              'Video media replay needs the original frame and audio data',
            );
          }
        }
    }
    return toJson();
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {
      'call_id': callId,
      'id': ?id,
      if (execution != null) 'execution': execution!.name,
      'status': ?status,
      'video_id': ?videoId,
      'file_id': ?fileId,
      'start_seconds': ?startSeconds,
      'end_seconds': ?endSeconds,
      'compression': ?compression,
      if (modalities != null)
        'modalities': modalities!.map((value) => value.name).toList(),
      if (frames != null) 'frames': frames!.toJson(),
      if (metadata != null) 'output': metadata!.toJson(),
      if (media != null) 'output': media!.toJson(),
      if (error != null) 'output': error,
    },
    type: type.value,
  );

  @override
  String toString() => 'VideoToolItem(type: $type, status: [REDACTED])';
}

bool _validReplaySource(String? value) =>
    value != null && value.isNotEmpty && utf8.encode(value).length <= 64;

void _validateCallId(String callId) {
  if (callId.isEmpty || utf8.encode(callId).length > 64) {
    throw const FormatException(
      'Video tool call ID must be 1 to 64 UTF-8 bytes',
    );
  }
}

num? _optionalNumber(Map<String, dynamic> raw, String key) {
  final value = raw[key];
  if (value == null) return null;
  if (value is! num || !value.isFinite) {
    throw FormatException('VideoToolItem.$key must be a finite number');
  }
  return value;
}
