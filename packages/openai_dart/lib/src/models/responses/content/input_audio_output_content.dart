part of 'output_content.dart';

/// An audio input echoed as returned message content.
@immutable
final class InputAudioOutputContent extends OutputContent {
  /// Creates an echoed audio content value.
  const InputAudioOutputContent({
    this.audioUrl,
    this.fileId,
    this.format,
    this.promptCacheBreakpoint,
    super.wire,
  });

  /// The echoed base64 audio data URL, when returned.
  final String? audioUrl;

  /// The uploaded audio file ID, when returned.
  final String? fileId;

  /// The format reported by the server, when returned.
  final ResponsesAudioFormat? format;

  /// The echoed cache breakpoint, when returned.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Reads echoed input audio and retains the original JSON for replay.
  factory InputAudioOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'InputAudioOutputContent');
    return InputAudioOutputContent(
      audioUrl: json['audio_url'] as String?,
      fileId: json['file_id'] as String?,
      format: switch (json['format']) {
        final Map<String, dynamic> format => ResponsesAudioFormat.fromJson(
          format,
        ),
        null => null,
        _ => throw const FormatException('Invalid echoed audio format'),
      },
      promptCacheBreakpoint: switch (json['prompt_cache_breakpoint']) {
        final Map<String, dynamic> config =>
          PromptCacheBreakpointConfig.fromJson(config),
        null => null,
        _ => throw const FormatException(
          'Invalid echoed audio cache breakpoint',
        ),
      },
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {
      'audio_url': ?audioUrl,
      'file_id': ?fileId,
      if (format != null) 'format': format!.toJson(),
      if (promptCacheBreakpoint != null)
        'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
    },
    type: 'input_audio',
  );

  @override
  String toString() => 'InputAudioOutputContent(audio: [REDACTED])';

  /// Copies this value, retaining fields that are omitted.
  InputAudioOutputContent copyWith({
    Object? audioUrl = unsetCopyWithValue,
    Object? fileId = unsetCopyWithValue,
    Object? format = unsetCopyWithValue,
    Object? promptCacheBreakpoint = unsetCopyWithValue,
  }) => InputAudioOutputContent(
    audioUrl: identical(audioUrl, unsetCopyWithValue)
        ? this.audioUrl
        : audioUrl as String?,
    fileId: identical(fileId, unsetCopyWithValue)
        ? this.fileId
        : fileId as String?,
    format: identical(format, unsetCopyWithValue)
        ? this.format
        : format as ResponsesAudioFormat?,
    promptCacheBreakpoint: identical(promptCacheBreakpoint, unsetCopyWithValue)
        ? this.promptCacheBreakpoint
        : promptCacheBreakpoint as PromptCacheBreakpointConfig?,
    wire: editResponsesWire(this, {
      if (!identical(audioUrl, unsetCopyWithValue)) 'audio_url',
      if (!identical(fileId, unsetCopyWithValue)) 'file_id',
      if (!identical(format, unsetCopyWithValue)) 'format',
      if (!identical(promptCacheBreakpoint, unsetCopyWithValue))
        'prompt_cache_breakpoint',
    }),
  );
}
