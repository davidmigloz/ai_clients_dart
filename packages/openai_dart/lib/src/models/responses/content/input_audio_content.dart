part of 'input_content.dart';

/// Audio in a Responses user message or tool result, supplied by file ID or inline data URL.
///
/// Container formats may omit [format]. Raw PCM requires an explicit format.
/// Remote audio URLs are unsupported. Use a user message with Responses create
/// or compaction. Tool results also support token counting and beta injection.
@immutable
final class InputAudioContent extends InputContent {
  /// References an audio clip uploaded through the Files API.
  const InputAudioContent.file(
    String this.fileId, {
    this.format,
    this.promptCacheBreakpoint,
    this.sendNullPromptCacheBreakpoint = false,
  }) : audioUrl = null;

  /// Supplies a base64 audio data URL.
  const InputAudioContent.dataUrl(
    String this.audioUrl, {
    this.format,
    this.promptCacheBreakpoint,
    this.sendNullPromptCacheBreakpoint = false,
  }) : fileId = null;

  /// Encodes the audio bytes into a MIME-typed base64 data URL.
  factory InputAudioContent.bytes(
    List<int> bytes, {
    required ResponsesAudioFormat format,
    PromptCacheBreakpointConfig? promptCacheBreakpoint,
  }) => InputAudioContent.dataUrl(
    'data:${format.type};base64,${base64Encode(bytes)}',
    format: format,
    promptCacheBreakpoint: promptCacheBreakpoint,
  );

  /// ID of the uploaded file when using the Files API.
  final String? fileId;

  /// Embedded audio as a data URL.
  final String? audioUrl;

  /// The audio source format if supplied.
  final ResponsesAudioFormat? format;

  /// Optional explicit cache breakpoint.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Emits a null cache breakpoint when no configuration is set.
  final bool sendNullPromptCacheBreakpoint;

  /// Parses the two source variants and validates their documented format.
  factory InputAudioContent.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'input_audio' ||
        json.containsKey('file_id') == json.containsKey('audio_url')) {
      throw const FormatException(
        'InputAudioContent: expected one audio source',
      );
    }
    final format = json.containsKey('format')
        ? ResponsesAudioFormat.fromJson(
            requireJsonObject(json['format'], 'InputAudioContent.format'),
          )
        : null;
    final breakpoint = json['prompt_cache_breakpoint'] == null
        ? null
        : PromptCacheBreakpointConfig.fromJson(
            requireJsonObject(
              json['prompt_cache_breakpoint'],
              'InputAudioContent.prompt_cache_breakpoint',
            ),
          );
    final explicitNull =
        breakpoint == null && json.containsKey('prompt_cache_breakpoint');
    final content = json.containsKey('file_id')
        ? InputAudioContent.file(
            requireJsonString(json['file_id'], 'InputAudioContent.file_id'),
            format: format,
            promptCacheBreakpoint: breakpoint,
            sendNullPromptCacheBreakpoint: explicitNull,
          )
        : InputAudioContent.dataUrl(
            requireJsonString(json['audio_url'], 'InputAudioContent.audio_url'),
            format: format,
            promptCacheBreakpoint: breakpoint,
            sendNullPromptCacheBreakpoint: explicitNull,
          );
    try {
      content.toJson();
    } on ArgumentError {
      throw const FormatException(
        'InputAudioContent: invalid source or format',
      );
    }
    return content;
  }

  static final _dataUrlHeader = RegExp(r'^data:([^;,]+);base64,');
  static const _mimeTypes = {
    'audio/wav': 'audio/wav',
    'audio/wave': 'audio/wav',
    'audio/x-wav': 'audio/wav',
    'audio/mpeg': 'audio/mpeg',
    'audio/mp3': 'audio/mpeg',
    'audio/mp4': 'audio/mp4',
    'audio/m4a': 'audio/mp4',
    'audio/x-m4a': 'audio/mp4',
    'audio/webm': 'audio/webm',
    'audio/ogg': 'audio/ogg',
    'audio/pcm': 'audio/pcm',
  };

  @override
  Map<String, dynamic> toJson() {
    final formatJson = format?.toRequestJson();
    if (fileId case final id? when id.isEmpty) {
      throw ArgumentError('An audio file ID must be nonempty');
    }
    if (audioUrl case final url?) {
      final header = _dataUrlHeader.firstMatch(url);
      final mimeType = _mimeTypes[header?.group(1)];
      if (header == null ||
          mimeType == null ||
          url.length > 50 * 1024 * 1024 ||
          !isResponsesBase64(url, offset: header.end) ||
          (mimeType == 'audio/pcm' && format == null) ||
          (format != null && mimeType != format!.type)) {
        throw ArgumentError(
          'Expected a supported base64 audio data URL with matching format',
        );
      }
    }
    return {
      'type': 'input_audio',
      'file_id': ?fileId,
      'audio_url': ?audioUrl,
      'format': ?formatJson,
      if (promptCacheBreakpoint != null || sendNullPromptCacheBreakpoint)
        'prompt_cache_breakpoint': promptCacheBreakpoint?.toJson(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is InputAudioContent &&
      fileId == other.fileId &&
      audioUrl == other.audioUrl &&
      format == other.format &&
      promptCacheBreakpoint == other.promptCacheBreakpoint &&
      (promptCacheBreakpoint != null ||
          sendNullPromptCacheBreakpoint == other.sendNullPromptCacheBreakpoint);

  @override
  int get hashCode => Object.hash(
    fileId,
    audioUrl,
    format,
    promptCacheBreakpoint,
    promptCacheBreakpoint == null && sendNullPromptCacheBreakpoint,
  );

  @override
  String toString() =>
      'InputAudioContent(source: ${fileId == null ? 'inline' : 'file'})';
}

/// Audio echoed by the Responses input-items endpoint.
///
/// Echoed content can omit its source and include future format metadata.
/// Build an [InputAudioContent] for a new audio submission.
@immutable
final class ReturnedInputAudioContent extends InputContent {
  /// Wraps typed echoed content and preserves its original JSON.
  const ReturnedInputAudioContent(this.audio);

  /// The echoed audio content.
  final InputAudioOutputContent audio;

  @override
  Map<String, dynamic> toJson() => audio.toJson();

  @override
  bool operator ==(Object other) =>
      other is ReturnedInputAudioContent && audio == other.audio;

  @override
  int get hashCode => audio.hashCode;

  @override
  String toString() => 'ReturnedInputAudioContent(audio: [REDACTED])';
}

/// A temporary audio buffer reference for a WebSocket create user message.
///
/// Use it on the connection and lane where the buffer was created. Accepted
/// creates consume the buffer. This reference cannot be used over HTTP.
@immutable
final class InputAudioBufferReference extends InputContent {
  /// References a temporarily buffered audio content part.
  const InputAudioBufferReference(this.bufferId);

  /// The ID supplied when creating the buffer.
  final String bufferId;

  /// Parses a WebSocket input reference.
  factory InputAudioBufferReference.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'content_part_buffer_reference' || json.length != 2) {
      throw const FormatException('Expected an audio buffer reference');
    }
    final id = requireJsonString(
      json['buffer_id'],
      'InputAudioBufferReference.buffer_id',
    );
    if (id.isEmpty || id.runes.length > 32) {
      throw const FormatException('Invalid audio buffer ID');
    }
    return InputAudioBufferReference(id);
  }

  @override
  Map<String, dynamic> toJson() {
    if (bufferId.isEmpty || bufferId.runes.length > 32) {
      throw ArgumentError(
        'Audio buffer ID must be between 1 and 32 characters',
      );
    }
    return {'type': 'content_part_buffer_reference', 'buffer_id': bufferId};
  }

  @override
  bool operator ==(Object other) =>
      other is InputAudioBufferReference && bufferId == other.bufferId;

  @override
  int get hashCode => bufferId.hashCode;

  @override
  String toString() => 'InputAudioBufferReference(bufferId: [REDACTED])';
}

/// Validates media placement for direct user-message input.
void validateResponsesMediaInput(
  Object? input, {
  bool allowAudio = true,
  bool allowToolAudio = false,
  bool allowVideo = true,
  bool allowBufferReferences = false,
}) {
  if (input is! List) return;
  for (final item in input) {
    switch (item) {
      case {
            'type':
                'video_metadata_call' ||
                'video_metadata_call_output' ||
                'video_read_call' ||
                'video_read_call_output',
          }
          when !allowVideo:
        throw ArgumentError(
          'Video tool items require a supported Responses endpoint',
        );
      case {'content': final List<dynamic> content}:
        final userMessage =
            item['role'] == 'user' &&
            (item['type'] == null || item['type'] == 'message');
        _validateMediaParts(
          content,
          allowAudio: userMessage && allowAudio,
          allowVideo: userMessage && allowVideo,
          allowBufferReferences: userMessage && allowBufferReferences,
        );
      case {
        'type': 'function_call_output' || 'custom_tool_call_output',
        'output': final List<dynamic> output,
      }:
        if (allowToolAudio) {
          for (final part in output) {
            if (part is Map<String, dynamic> && part['type'] == 'input_audio') {
              InputAudioContent.fromJson(part);
            }
          }
        }
        _validateMediaParts(
          output,
          allowAudio: allowToolAudio,
          allowVideo: false,
          allowBufferReferences: false,
        );
    }
  }
}

void _validateMediaParts(
  List<Object?> parts, {
  required bool allowAudio,
  required bool allowVideo,
  required bool allowBufferReferences,
}) {
  for (final part in parts) {
    if (part case {'type': 'input_video_reference'} when !allowVideo) {
      throw ArgumentError(
        'Video references require a supported Responses user message',
      );
    }
    if (part case {'type': 'input_audio'} when !allowAudio) {
      throw ArgumentError(
        'Audio input requires a supported Responses message or tool result',
      );
    }
    if (part case {
      'type': 'content_part_buffer_reference',
    } when !allowBufferReferences) {
      throw ArgumentError(
        'Audio buffer references require a WebSocket create user message',
      );
    }
  }
}
