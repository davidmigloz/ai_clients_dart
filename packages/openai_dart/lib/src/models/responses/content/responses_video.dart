import 'dart:convert';

import '../../common/copy_with_sentinel.dart';
import '../../common/json_helpers.dart';
import '../../common/prompt_cache_breakpoint.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// Where a video is sampled and decoded.
enum VideoExecution {
  /// The calling application returns video metadata and the requested media.
  client,

  /// OpenAI reads an uploaded file.
  server;

  /// Reads the exact execution discriminator.
  factory VideoExecution.fromJson(Object? value) => switch (value) {
    'client' => client,
    'server' => server,
    _ => throw const UnsupportedResponsesDiscriminator('VideoExecution'),
  };
}

/// Media a model requested from a video interval.
enum VideoModality {
  /// Images sampled from the source video.
  frames,

  /// Audio samples from the source video.
  audio;

  /// Reads the exact modality discriminator.
  factory VideoModality.fromJson(Object? value) => switch (value) {
    'frames' => frames,
    'audio' => audio,
    _ => throw const UnsupportedResponsesDiscriminator('VideoModality'),
  };
}

/// Exact source reference data shared by submitted and echoed video content.
final class ResponsesVideoReference extends ResponsesWireData
    with ResponsesWireValue {
  /// References an uploaded file to be processed by OpenAI.
  const ResponsesVideoReference.hosted(
    String this.fileId, {
    this.promptCacheBreakpoint,
    this.sendNullPromptCacheBreakpoint = false,
  }) : execution = VideoExecution.server,
       videoId = null;

  /// References a client-side video by an application-provided ID.
  const ResponsesVideoReference.client(
    String this.videoId, {
    this.promptCacheBreakpoint,
    this.sendNullPromptCacheBreakpoint = false,
  }) : execution = VideoExecution.client,
       fileId = null;

  const ResponsesVideoReference._({
    required this.execution,
    required this.fileId,
    required this.videoId,
    required this.promptCacheBreakpoint,
    required this.sendNullPromptCacheBreakpoint,
    super.wire,
  });

  /// Which side will read the video.
  final VideoExecution execution;

  /// Uploaded file ID for a hosted source.
  final String? fileId;

  /// Local ID for a client-side source.
  final String? videoId;

  /// Marks a cache boundary before any reads of the source.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Whether to serialize an explicit null when no breakpoint is set.
  final bool sendNullPromptCacheBreakpoint;

  /// Parses a reference. Echoed data can omit its source identifiers.
  factory ResponsesVideoReference.fromJson(
    Map<String, dynamic> json, {
    bool returned = false,
  }) {
    if (json['type'] != 'input_video_reference') {
      throw const FormatException('Expected an input video reference');
    }
    final raw = snapshotResponsesJson(json, 'ResponsesVideoReference');
    final breakpoint = raw['prompt_cache_breakpoint'];
    final reference = ResponsesVideoReference._(
      execution: VideoExecution.fromJson(raw['execution']),
      fileId: optionalJsonString(
        raw,
        'file_id',
        'ResponsesVideoReference',
        nullable: returned,
      ),
      videoId: optionalJsonString(
        raw,
        'video_id',
        'ResponsesVideoReference',
        nullable: returned,
      ),
      promptCacheBreakpoint: breakpoint == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(
              requireJsonObject(
                breakpoint,
                'ResponsesVideoReference.prompt_cache_breakpoint',
              ),
            ),
      sendNullPromptCacheBreakpoint:
          breakpoint == null && raw.containsKey('prompt_cache_breakpoint'),
      wire: returned ? ResponsesWireSnapshot(raw) : null,
    );
    if (!returned) reference._validate();
    return reference;
  }

  static final _fileIdPattern = RegExp(r'^file[a-zA-Z0-9_-]*$');

  void _validate() {
    final file = fileId;
    final video = videoId;
    if (execution == VideoExecution.server
        ? (video != null ||
              file == null ||
              file.length > 64 ||
              _fileIdPattern.matchAsPrefix(file)?.end != file.length)
        : (file != null ||
              video == null ||
              video.isEmpty ||
              utf8.encode(video).length > 64)) {
      throw const FormatException(
        'Video source does not match the execution mode',
      );
    }
  }

  @override
  Map<String, dynamic> toJson() {
    if (rawJson.isEmpty) _validate();
    return responsesWireJson(
      this,
      () => {
        'execution': execution.name,
        'file_id': ?fileId,
        'video_id': ?videoId,
        if (promptCacheBreakpoint != null || sendNullPromptCacheBreakpoint)
          'prompt_cache_breakpoint': promptCacheBreakpoint?.toJson(),
      },
      type: 'input_video_reference',
    );
  }

  @override
  String toString() => 'ResponsesVideoReference(execution: $execution)';
}

/// Dimensions of a video or requested output frame in pixels.
typedef VideoDimensions = ({int width, int height});

/// Full-resolution crop rectangle measured from the top left.
typedef VideoCrop = ({int width, int height, int x, int y});

/// Frame sampling, resizing, and cropping requested by the video tool.
final class VideoFrameOptions extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates frame sampling options.
  const VideoFrameOptions({
    required this.fps,
    this.size,
    this.crop,
    super.wire,
  });

  /// Sampling frequency in frames per second.
  final num fps;

  /// Output frame dimensions after cropping, when requested.
  final VideoDimensions? size;

  /// Requested crop before resizing.
  final VideoCrop? crop;

  /// Reads frame options from a tool call.
  factory VideoFrameOptions.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoFrameOptions');
    final size = _optionalObject(raw, 'size');
    final crop = _optionalObject(raw, 'crop');
    return VideoFrameOptions(
      fps: _number(raw['fps'], 'VideoFrameOptions.fps'),
      size: size == null
          ? null
          : (
              width: requireJsonInt(
                size['width'],
                'VideoFrameOptions.size.width',
              ),
              height: requireJsonInt(
                size['height'],
                'VideoFrameOptions.size.height',
              ),
            ),
      crop: crop == null
          ? null
          : (
              width: requireJsonInt(
                crop['width'],
                'VideoFrameOptions.crop.width',
              ),
              height: requireJsonInt(
                crop['height'],
                'VideoFrameOptions.crop.height',
              ),
              x: requireJsonInt(crop['x'], 'VideoFrameOptions.crop.x'),
              y: requireJsonInt(crop['y'], 'VideoFrameOptions.crop.y'),
            ),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {
      'fps': fps,
      if (size case final size?)
        'size': {'width': size.width, 'height': size.height},
      if (crop case final crop?)
        'crop': {
          'width': crop.width,
          'height': crop.height,
          'x': crop.x,
          'y': crop.y,
        },
    },
  );

  /// Copies this value, retaining fields that are omitted.
  VideoFrameOptions copyWith({
    num? fps,
    Object? size = unsetCopyWithValue,
    Object? crop = unsetCopyWithValue,
  }) => VideoFrameOptions(
    fps: fps ?? this.fps,
    size: identical(size, unsetCopyWithValue)
        ? this.size
        : size as VideoDimensions?,
    crop: identical(crop, unsetCopyWithValue) ? this.crop : crop as VideoCrop?,
    wire: editResponsesWire(this, {
      if (fps != null) 'fps',
      if (!identical(size, unsetCopyWithValue)) 'size',
      if (!identical(crop, unsetCopyWithValue)) 'crop',
    }),
  );
}

/// Properties of a source video returned by a metadata read.
final class VideoMetadata extends ResponsesWireData with ResponsesWireValue {
  /// Creates the metadata reported by the reader.
  const VideoMetadata({
    required this.width,
    required this.height,
    required this.durationSeconds,
    required this.hasAudio,
    this.sourceFps,
    super.wire,
  });

  /// Source pixel width.
  final int width;

  /// Source pixel height.
  final int height;

  /// Total duration in seconds.
  final num durationSeconds;

  /// Whether the source carries audio.
  final bool hasAudio;

  /// Source frame rate, required for client-executed metadata replies.
  final num? sourceFps;

  /// Reads returned metadata, retaining future fields.
  factory VideoMetadata.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoMetadata');
    final hasAudio = raw['has_audio'];
    if (hasAudio is! bool) {
      throw const FormatException('VideoMetadata.has_audio must be boolean');
    }
    return VideoMetadata(
      width: requireJsonInt(raw['width'], 'VideoMetadata.width'),
      height: requireJsonInt(raw['height'], 'VideoMetadata.height'),
      durationSeconds: _number(
        raw['duration_seconds'],
        'VideoMetadata.duration_seconds',
      ),
      hasAudio: hasAudio,
      sourceFps: raw['source_fps'] == null
          ? null
          : _number(raw['source_fps'], 'VideoMetadata.source_fps'),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {
      'width': width,
      'height': height,
      'duration_seconds': durationSeconds,
      'has_audio': hasAudio,
      'source_fps': ?sourceFps,
    },
  );

  /// Copies this value, retaining fields that are omitted.
  VideoMetadata copyWith({
    int? width,
    int? height,
    num? durationSeconds,
    bool? hasAudio,
    Object? sourceFps = unsetCopyWithValue,
  }) => VideoMetadata(
    width: width ?? this.width,
    height: height ?? this.height,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    hasAudio: hasAudio ?? this.hasAudio,
    sourceFps: identical(sourceFps, unsetCopyWithValue)
        ? this.sourceFps
        : sourceFps as num?,
    wire: editResponsesWire(this, {
      if (width != null) 'width',
      if (height != null) 'height',
      if (durationSeconds != null) 'duration_seconds',
      if (hasAudio != null) 'has_audio',
      if (!identical(sourceFps, unsetCopyWithValue)) 'source_fps',
    }),
  );
}

/// A sampled frame, with an optional image payload on returned server records.
final class VideoFrame extends ResponsesWireData with ResponsesWireValue {
  /// Creates one sampled frame.
  const VideoFrame({required this.timestampSeconds, this.imageUrl, super.wire});

  /// Source timestamp in seconds.
  final num timestampSeconds;

  /// Base64 PNG or JPEG data URL when supplied.
  final String? imageUrl;

  /// Creates a frame from JSON.
  factory VideoFrame.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoFrame');
    return VideoFrame(
      timestampSeconds: _number(
        raw['timestamp_seconds'],
        'VideoFrame.timestamp_seconds',
      ),
      imageUrl: optionalJsonString(
        raw,
        'image_url',
        'VideoFrame',
        nullable: true,
      ),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {'timestamp_seconds': timestampSeconds, 'image_url': ?imageUrl},
  );

  /// Copies this value, retaining fields that are omitted.
  VideoFrame copyWith({
    num? timestampSeconds,
    Object? imageUrl = unsetCopyWithValue,
  }) => VideoFrame(
    timestampSeconds: timestampSeconds ?? this.timestampSeconds,
    imageUrl: identical(imageUrl, unsetCopyWithValue)
        ? this.imageUrl
        : imageUrl as String?,
    wire: editResponsesWire(this, {
      if (timestampSeconds != null) 'timestamp_seconds',
      if (!identical(imageUrl, unsetCopyWithValue)) 'image_url',
    }),
  );
}

/// Audio from a video interval.
final class VideoAudio extends ResponsesWireData with ResponsesWireValue {
  /// Creates an audio segment.
  const VideoAudio({required this.startSeconds, this.audioUrl, super.wire});

  /// Source timestamp of the first sample, in seconds.
  final num startSeconds;

  /// Base64 audio data URL when supplied.
  final String? audioUrl;

  /// Creates an audio segment from JSON.
  factory VideoAudio.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoAudio');
    return VideoAudio(
      startSeconds: _number(raw['start_seconds'], 'VideoAudio.start_seconds'),
      audioUrl: optionalJsonString(
        raw,
        'audio_url',
        'VideoAudio',
        nullable: true,
      ),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {'start_seconds': startSeconds, 'audio_url': ?audioUrl},
  );

  /// Copies this value, retaining fields that are omitted.
  VideoAudio copyWith({
    num? startSeconds,
    Object? audioUrl = unsetCopyWithValue,
  }) => VideoAudio(
    startSeconds: startSeconds ?? this.startSeconds,
    audioUrl: identical(audioUrl, unsetCopyWithValue)
        ? this.audioUrl
        : audioUrl as String?,
    wire: editResponsesWire(this, {
      if (startSeconds != null) 'start_seconds',
      if (!identical(audioUrl, unsetCopyWithValue)) 'audio_url',
    }),
  );
}

/// Video frames and audio supplied in response to a read.
final class VideoMedia extends ResponsesWireData with ResponsesWireValue {
  /// Creates a read result. Frame order is preserved.
  VideoMedia({
    Iterable<VideoFrame>? frames,
    this.audio,
    this.promptCacheBreakpoint,
    this.sendNullPromptCacheBreakpoint = false,
    super.wire,
  }) : frames = frames == null ? null : List.unmodifiable(frames);

  /// Sampled images in increasing timestamp order.
  final List<VideoFrame>? frames;

  /// Read audio, when available.
  final VideoAudio? audio;

  /// Marks the end of the prompt prefix through all media in this read.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Whether to serialize a null cache breakpoint.
  final bool sendNullPromptCacheBreakpoint;

  /// Reads returned video media and preserves provider fields for replay.
  factory VideoMedia.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoMedia');
    final frames = raw['frames'];
    final audio = _optionalObject(raw, 'audio');
    final breakpoint = _optionalObject(raw, 'prompt_cache_breakpoint');
    return VideoMedia(
      frames: switch (frames) {
        final List<Object?> items => items.map(
          (item) =>
              VideoFrame.fromJson(requireJsonObject(item, 'VideoMedia.frames')),
        ),
        null => null,
        _ => throw const FormatException('VideoMedia.frames must be a list'),
      },
      audio: audio == null ? null : VideoAudio.fromJson(audio),
      promptCacheBreakpoint: breakpoint == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(breakpoint),
      sendNullPromptCacheBreakpoint:
          breakpoint == null && raw.containsKey('prompt_cache_breakpoint'),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {
      if (frames != null)
        'frames': frames!.map((frame) => frame.toJson()).toList(),
      if (audio != null) 'audio': audio!.toJson(),
      if (promptCacheBreakpoint != null || sendNullPromptCacheBreakpoint)
        'prompt_cache_breakpoint': promptCacheBreakpoint?.toJson(),
    },
  );

  /// Copies this value, retaining fields that are omitted.
  VideoMedia copyWith({
    Object? frames = unsetCopyWithValue,
    Object? audio = unsetCopyWithValue,
    Object? promptCacheBreakpoint = unsetCopyWithValue,
    bool? sendNullPromptCacheBreakpoint,
  }) => VideoMedia(
    frames: identical(frames, unsetCopyWithValue)
        ? this.frames
        : copyListValue<VideoFrame>(frames),
    audio: identical(audio, unsetCopyWithValue)
        ? this.audio
        : audio as VideoAudio?,
    promptCacheBreakpoint:
        sendNullPromptCacheBreakpoint == true &&
            identical(promptCacheBreakpoint, unsetCopyWithValue)
        ? null
        : identical(promptCacheBreakpoint, unsetCopyWithValue)
        ? this.promptCacheBreakpoint
        : promptCacheBreakpoint as PromptCacheBreakpointConfig?,
    sendNullPromptCacheBreakpoint:
        sendNullPromptCacheBreakpoint ??
        (identical(promptCacheBreakpoint, unsetCopyWithValue)
            ? this.sendNullPromptCacheBreakpoint
            : promptCacheBreakpoint == null),
    wire: editResponsesWire(this, {
      if (!identical(frames, unsetCopyWithValue)) 'frames',
      if (!identical(audio, unsetCopyWithValue)) 'audio',
      if (!identical(promptCacheBreakpoint, unsetCopyWithValue) ||
          sendNullPromptCacheBreakpoint != null)
        'prompt_cache_breakpoint',
    }),
  );
}

Map<String, dynamic>? _optionalObject(Map<String, dynamic> json, String key) =>
    json[key] == null ? null : requireJsonObject(json[key], key);

num _number(Object? value, String context) {
  if (value is! num || !value.isFinite) {
    throw FormatException('$context must be a finite number');
  }
  return value;
}
