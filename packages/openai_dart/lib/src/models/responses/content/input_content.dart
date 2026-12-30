import 'dart:convert';

import 'package:meta/meta.dart';

import '../../chat/content_part.dart' show ImageDetail;
import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../../common/prompt_cache_breakpoint.dart';
import '../responses_wire_data.dart';
import 'annotation.dart';
import 'logprob.dart';
import 'output_content.dart' show InputAudioOutputContent, OutputTextContent;
import 'responses_audio_format.dart';
import 'responses_video.dart';

part 'input_audio_content.dart';

/// Input content for messages.
///
/// This is a sealed class hierarchy for different input content types.
///
/// ## User/System/Developer Messages
///
/// Use [InputContent.text], [InputContent.imageUrl], [InputContent.imageFile],
/// [InputContent.fileUrl], [InputContent.fileId], [InputContent.fileData], or
/// [InputContent.video] for user, system, and developer messages.
///
/// ## Assistant Messages
///
/// Use [InputContent.assistantText] for assistant message content, as the API
/// expects `output_text` type for assistant messages rather than `input_text`.
sealed class InputContent {
  /// Creates an [InputContent].
  const InputContent();

  /// Creates an [InputTextContent] with the given [text].
  const factory InputContent.text(String text) = InputTextContent;

  /// Creates an [AssistantTextContent] with the given [text].
  const factory InputContent.assistantText(String text) = AssistantTextContent;

  /// Creates an [InputVideoContent] with the given [videoUrl].
  const factory InputContent.video(String videoUrl) = InputVideoContent;

  /// Creates an [InputImageContent] from a URL.
  const factory InputContent.imageUrl(String url, {ImageDetail? detail}) =
      InputImageContent.url;

  /// Creates an [InputImageContent] from a file ID.
  const factory InputContent.imageFile(String id, {ImageDetail? detail}) =
      InputImageContent.file;

  /// Creates an [InputFileContent] from a URL.
  const factory InputContent.fileUrl(
    String url, {
    String? filename,
    FileInputDetail? detail,
  }) = InputFileContent.url;

  /// Creates an [InputFileContent] from a file ID.
  const factory InputContent.fileId(
    String id, {
    String? filename,
    FileInputDetail? detail,
  }) = InputFileContent.file;

  /// Creates an [InputFileContent] from base64-encoded data.
  ///
  /// The [data] should be a base64-encoded string representing the file bytes.
  /// The [mediaType] specifies the MIME type (e.g., `'application/pdf'`).
  /// These are combined into a data URL (`data:<mediaType>;base64,<data>`) as
  /// required by the API.
  const factory InputContent.fileData(
    String data, {
    required String mediaType,
    String? filename,
    FileInputDetail? detail,
  }) = InputFileContent.data;

  /// Creates an [InputContent] from JSON.
  factory InputContent.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'InputContent');
    return switch (type) {
      'input_text' => InputTextContent.fromJson(json),
      'output_text' => AssistantTextContent.fromJson(json),
      'input_image' => InputImageContent.fromJson(json),
      'input_file' => InputFileContent.fromJson(json),
      'input_audio' => InputAudioContent.fromJson(json),
      'content_part_buffer_reference' => InputAudioBufferReference.fromJson(
        json,
      ),
      'input_video' => InputVideoContent.fromJson(json),
      'input_video_reference' => InputVideoReferenceContent.fromJson(json),
      'computer_screenshot' => ComputerScreenshotContent.fromJson(json),
      'encrypted_content' => EncryptedContent.fromJson(json),
      _ => throw const UnsupportedResponsesDiscriminator('InputContent'),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// A hosted or client-side source for the Responses video read tool.
@immutable
final class InputVideoReferenceContent extends InputContent {
  /// Attaches a typed source reference to a user message.
  const InputVideoReferenceContent(this.reference);

  /// The source and its execution mode.
  final ResponsesVideoReference reference;

  /// Reads a submitted or echoed reference.
  factory InputVideoReferenceContent.fromJson(
    Map<String, dynamic> json, {
    bool returned = false,
  }) => InputVideoReferenceContent(
    ResponsesVideoReference.fromJson(json, returned: returned),
  );

  @override
  Map<String, dynamic> toJson() => reference.toJson();

  @override
  bool operator ==(Object other) =>
      other is InputVideoReferenceContent && reference == other.reference;

  @override
  int get hashCode => reference.hashCode;

  @override
  String toString() =>
      'InputVideoReferenceContent(execution: ${reference.execution})';
}

/// Text content for user, system, and developer messages.
///
/// Serializes with `type: 'input_text'`. For assistant messages, use
/// [AssistantTextContent] instead.
@immutable
class InputTextContent extends InputContent {
  /// The text content.
  final String text;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputTextContent].
  const InputTextContent(this.text, {this.promptCacheBreakpoint})
    : rawJson = const {};

  const InputTextContent._received(
    this.text,
    this.promptCacheBreakpoint,
    this.rawJson,
  );

  /// Received metadata, kept separately from the typed request.
  final Map<String, dynamic> rawJson;

  /// Creates an [InputTextContent] from JSON.
  factory InputTextContent.fromJson(Map<String, dynamic> json) {
    const context = 'InputTextContent';
    requireJsonType(json, 'input_text', context);
    return InputTextContent._received(
      requireJsonString(json['text'], 'InputTextContent.text'),
      PromptCacheBreakpointConfig.fromResponse(json['prompt_cache_breakpoint']),
      freezeFiniteJsonObject(json, context),
    );
  }

  /// Original received representation, including unsupported cache markers.
  Map<String, dynamic> toResponseJson() =>
      rawJson.isEmpty ? toJson() : {...rawJson};

  @override
  Map<String, dynamic> toJson() => {
    'type': 'input_text',
    'text': text,
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputTextContent &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          promptCacheBreakpoint == other.promptCacheBreakpoint;

  @override
  int get hashCode => Object.hash(text, promptCacheBreakpoint);

  @override
  String toString() =>
      'InputTextContent(text: $text, promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// Text content for assistant messages.
///
/// Serializes with `type: 'output_text'`, which is required when providing
/// assistant messages as input for multi-turn conversations.
///
/// The API requires assistant message content to use `output_text` type
/// rather than `input_text`.
@immutable
class AssistantTextContent extends InputContent {
  /// The text content.
  final String text;

  /// Creates an [AssistantTextContent].
  const AssistantTextContent(
    this.text, {
    this.annotations,
    this.logprobs,
    this.additionalProperties = const {},
  });

  /// Unknown output fields and explicit nulls.
  final Map<String, dynamic> additionalProperties;

  /// Original output annotations.
  final List<Annotation>? annotations;

  /// Original output token scores.
  final List<LogProb>? logprobs;

  /// Creates an [AssistantTextContent] from JSON.
  factory AssistantTextContent.fromJson(Map<String, dynamic> json) {
    final out = OutputTextContent.fromJson(json);
    return AssistantTextContent(
      out.text,
      additionalProperties: freezeJsonObject(
        Map.of(json)..removeWhere(
          (k, v) =>
              v != null &&
              const {'text', 'type', 'annotations', 'logprobs'}.contains(k),
        ),
      ),
      annotations: out.annotations,
      logprobs: out.logprobs,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'type': 'output_text',
    'text': text,
    'annotations': ?annotations?.map((e) => e.toJson()).toList(),
    'logprobs': ?logprobs?.map((e) => e.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssistantTextContent &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'AssistantTextContent(text: $text)';
}

/// Image content via URL or file ID.
@immutable
class InputImageContent extends InputContent {
  /// The image URL.
  final String? imageUrl;

  /// The file ID (for uploaded files).
  final String? fileId;

  /// Optional detail level.
  final ImageDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputImageContent] with URL or file ID.
  const InputImageContent({
    this.imageUrl,
    this.fileId,
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       assert(
         imageUrl != null || fileId != null,
         'Either imageUrl or fileId must be provided',
       );

  /// Creates an [InputImageContent] from a URL.
  const InputImageContent.url(
    String url, {
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       imageUrl = url,
       fileId = null;

  /// Creates an [InputImageContent] from a file ID.
  const InputImageContent.file(
    String id, {
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       imageUrl = null,
       fileId = id;

  const InputImageContent._received({
    required this.rawJson,
    required this.fileId,
    required this.detail,
    required this.promptCacheBreakpoint,
    required this.imageUrl,
  });

  /// Creates an [InputImageContent] from JSON.
  factory InputImageContent.fromJson(Map<String, dynamic> json) {
    const context = 'InputImageContent';
    requireJsonType(json, 'input_image', context);
    final fileId = optionalJsonString(json, 'file_id', context, nullable: true);
    final imageUrl = optionalJsonString(
      json,
      'image_url',
      context,
      nullable: true,
    );
    return InputImageContent._received(
      imageUrl: imageUrl,
      detail: ImageDetail.values
          .where((v) => v.value == json['detail'])
          .firstOrNull,
      fileId: fileId,
      rawJson: freezeFiniteJsonObject(json, context),
      promptCacheBreakpoint: PromptCacheBreakpointConfig.fromResponse(
        json['prompt_cache_breakpoint'],
      ),
    );
  }

  /// Original received value, including unfamiliar fields excluded from requests.
  final Map<String, dynamic> rawJson;

  /// Replays the original representation. Use [toJson] for the typed request.
  Map<String, dynamic> toResponseJson() =>
      rawJson.isEmpty ? toJson() : {...rawJson};

  @override
  Map<String, dynamic> toJson() {
    if (imageUrl == null && fileId == null) {
      throw const FormatException(
        'InputImageContent.image_url or file_id is required',
      );
    }
    return {
      'type': 'input_image',
      if (imageUrl != null) 'image_url': imageUrl,
      if (fileId != null) 'file_id': fileId,
      if (detail != null) 'detail': detail!.toJson(),
      if (promptCacheBreakpoint != null)
        'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputImageContent &&
          runtimeType == other.runtimeType &&
          imageUrl == other.imageUrl &&
          fileId == other.fileId &&
          detail == other.detail &&
          promptCacheBreakpoint == other.promptCacheBreakpoint;

  @override
  int get hashCode =>
      Object.hash(imageUrl, fileId, detail, promptCacheBreakpoint);

  @override
  String toString() =>
      'InputImageContent(imageUrl: $imageUrl, fileId: $fileId, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// File content via URL, file ID, or base64-encoded data.
@immutable
class InputFileContent extends InputContent {
  /// Fixed content or item discriminator.
  String get type => 'input_file';

  /// The file URL.
  final String? fileUrl;

  /// The file ID.
  final String? fileId;

  /// The file data as a data URL (e.g., `data:application/pdf;base64,<data>`).
  ///
  /// Use [InputContent.fileData] or [InputFileContent.data] to construct this
  /// from a base64-encoded string.
  final String? fileData;

  /// The filename.
  final String? filename;

  /// Optional detail level for file processing.
  final FileInputDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputFileContent].
  const InputFileContent({
    this.fileUrl,
    this.fileId,
    this.fileData,
    this.filename,
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {};

  /// Creates an [InputFileContent] from a URL.
  const InputFileContent.url(
    String url, {
    this.filename,
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       fileUrl = url,
       fileId = null,
       fileData = null;

  /// Creates an [InputFileContent] from a file ID.
  const InputFileContent.file(
    String id, {
    this.filename,
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       fileUrl = null,
       fileId = id,
       fileData = null;

  /// Creates an [InputFileContent] from base64-encoded data.
  ///
  /// The [data] should be a base64-encoded string representing the file bytes.
  /// The [mediaType] specifies the MIME type (e.g., `'application/pdf'`).
  /// These are combined into a data URL (`data:<mediaType>;base64,<data>`) as
  /// required by the API.
  const InputFileContent.data(
    String data, {
    required String mediaType,
    this.filename,
    this.detail,
    this.promptCacheBreakpoint,
  }) : rawJson = const {},
       fileUrl = null,
       fileId = null,
       fileData = 'data:$mediaType;base64,$data';

  const InputFileContent._received({
    required this.rawJson,
    required this.fileId,
    required this.detail,
    required this.promptCacheBreakpoint,
    required this.fileUrl,
    required this.fileData,
    required this.filename,
  });

  /// Creates an [InputFileContent] from JSON.
  factory InputFileContent.fromJson(Map<String, dynamic> json) {
    const context = 'InputFileContent';
    requireJsonType(json, 'input_file', context);
    final fileId = optionalJsonString(json, 'file_id', context, nullable: true);
    return InputFileContent._received(
      fileUrl: optionalJsonString(json, 'file_url', context, nullable: true),
      fileData: optionalJsonString(json, 'file_data', context, nullable: true),
      filename: json['filename'] is String ? json['filename'] as String : null,
      detail: json['detail'] is String
          ? FileInputDetail.fromJson(json['detail'] as String)
          : null,
      fileId: fileId,
      rawJson: freezeFiniteJsonObject(json, context),
      promptCacheBreakpoint: PromptCacheBreakpointConfig.fromResponse(
        json['prompt_cache_breakpoint'],
      ),
    );
  }

  /// Original received value, including unfamiliar fields excluded from requests.
  final Map<String, dynamic> rawJson;

  /// Replays the original representation. Use [toJson] for the typed request.
  Map<String, dynamic> toResponseJson() =>
      rawJson.isEmpty ? toJson() : {...rawJson};

  @override
  Map<String, dynamic> toJson() => {
    'type': 'input_file',
    if (fileUrl != null) 'file_url': fileUrl,
    if (fileId != null) 'file_id': fileId,
    if (fileData != null) 'file_data': fileData,
    if (filename != null) 'filename': filename,
    if (detail != null && detail != FileInputDetail.unknown)
      'detail': detail!.toJson(),
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputFileContent &&
          runtimeType == other.runtimeType &&
          fileUrl == other.fileUrl &&
          fileId == other.fileId &&
          fileData == other.fileData &&
          filename == other.filename &&
          detail == other.detail &&
          promptCacheBreakpoint == other.promptCacheBreakpoint;

  @override
  int get hashCode => Object.hash(
    fileUrl,
    fileId,
    fileData,
    filename,
    detail,
    promptCacheBreakpoint,
  );

  @override
  String toString() =>
      'InputFileContent(fileUrl: $fileUrl, fileId: $fileId, fileData: $fileData, filename: $filename, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';

  /// Replaces selected fields. Null removes an optional value from the copy.
  InputFileContent copyWith({
    Object? fileUrl = unsetCopyWithValue,
    Object? fileId = unsetCopyWithValue,
    Object? fileData = unsetCopyWithValue,
    Object? filename = unsetCopyWithValue,
    Object? detail = unsetCopyWithValue,
    Object? promptCacheBreakpoint = unsetCopyWithValue,
  }) {
    final edited = toResponseJson();
    void replace(String key, Object? value) {
      if (identical(value, unsetCopyWithValue)) return;
      if (value == null) {
        edited.remove(key);
      } else {
        edited[key] = value;
      }
    }

    replace('file_url', fileUrl);
    replace('file_id', fileId);
    replace('file_data', fileData);
    replace(
      'filename',
      identical(filename, unsetCopyWithValue) ? filename : filename as String?,
    );
    if (detail == FileInputDetail.unknown) {
      throw ArgumentError.value(
        detail,
        'detail',
        'Expected a writable file detail',
      );
    }
    if (!identical(detail, unsetCopyWithValue)) {
      replace('detail', (detail as FileInputDetail?)?.toJson());
    }
    if (!identical(promptCacheBreakpoint, unsetCopyWithValue)) {
      replace(
        'prompt_cache_breakpoint',
        (promptCacheBreakpoint as PromptCacheBreakpointConfig?)?.toJson(),
      );
    }
    return InputFileContent.fromJson(edited);
  }
}

/// Video content via URL.
@immutable
class InputVideoContent extends InputContent {
  /// The video URL.
  final String videoUrl;

  /// Creates an [InputVideoContent].
  const InputVideoContent(this.videoUrl);

  /// Creates an [InputVideoContent] from JSON.
  factory InputVideoContent.fromJson(Map<String, dynamic> json) {
    return InputVideoContent(json['video_url'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'input_video',
    'video_url': videoUrl,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputVideoContent &&
          runtimeType == other.runtimeType &&
          videoUrl == other.videoUrl;

  @override
  int get hashCode => videoUrl.hashCode;

  @override
  String toString() => 'InputVideoContent(videoUrl: $videoUrl)';
}

/// A screenshot of a computer, used as input for the computer use tool.
@immutable
class ComputerScreenshotContent extends InputContent {
  /// The URL of the screenshot image.
  final String? imageUrl;

  /// The identifier of an uploaded file that contains the screenshot.
  final String? fileId;

  /// The detail level of the screenshot image to be sent to the model.
  final ImageDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates a [ComputerScreenshotContent] with URL or file ID.
  const ComputerScreenshotContent({
    this.imageUrl,
    this.fileId,
    this.detail,
    this.promptCacheBreakpoint,
  }) : assert(
         imageUrl != null || fileId != null,
         'Either imageUrl or fileId must be provided',
       );

  /// Creates a [ComputerScreenshotContent] from a URL.
  const ComputerScreenshotContent.url(
    String url, {
    this.detail,
    this.promptCacheBreakpoint,
  }) : imageUrl = url,
       fileId = null;

  /// Creates a [ComputerScreenshotContent] from a file ID.
  const ComputerScreenshotContent.file(
    String id, {
    this.detail,
    this.promptCacheBreakpoint,
  }) : imageUrl = null,
       fileId = id;

  /// Creates a [ComputerScreenshotContent] from JSON.
  factory ComputerScreenshotContent.fromJson(Map<String, dynamic> json) {
    return ComputerScreenshotContent(
      imageUrl: json['image_url'] as String?,
      fileId: json['file_id'] as String?,
      detail: json['detail'] != null
          ? ImageDetail.fromJson(json['detail'] as String)
          : null,
      promptCacheBreakpoint: json['prompt_cache_breakpoint'] != null
          ? PromptCacheBreakpointConfig.fromJson(
              json['prompt_cache_breakpoint'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'computer_screenshot',
    if (imageUrl != null) 'image_url': imageUrl,
    if (fileId != null) 'file_id': fileId,
    if (detail != null) 'detail': detail!.toJson(),
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComputerScreenshotContent &&
          runtimeType == other.runtimeType &&
          imageUrl == other.imageUrl &&
          fileId == other.fileId &&
          detail == other.detail &&
          promptCacheBreakpoint == other.promptCacheBreakpoint;

  @override
  int get hashCode =>
      Object.hash(imageUrl, fileId, detail, promptCacheBreakpoint);

  @override
  String toString() =>
      'ComputerScreenshotContent(imageUrl: $imageUrl, fileId: $fileId, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// Opaque encrypted content that the Responses API decrypts inside trusted
/// model execution.
///
/// This belongs to the beta multi-agent protocol
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class EncryptedContent extends InputContent {
  /// Opaque encrypted content.
  final String encryptedContent;

  /// Creates an [EncryptedContent].
  const EncryptedContent(this.encryptedContent);

  /// Creates an [EncryptedContent] from JSON.
  factory EncryptedContent.fromJson(Map<String, dynamic> json) {
    return EncryptedContent(json['encrypted_content'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'encrypted_content',
    'encrypted_content': encryptedContent,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EncryptedContent &&
          runtimeType == other.runtimeType &&
          encryptedContent == other.encryptedContent;

  @override
  int get hashCode => encryptedContent.hashCode;

  @override
  String toString() => 'EncryptedContent(encryptedContent: $encryptedContent)';
}

/// Detail level for file inputs.
///
/// Controls how the model processes file content. Use `auto` to let the
/// system select the detail level; for GPT-5.6 and later models, `auto` uses
/// high-quality rendering, which may increase input token usage. Use `low`
/// for lower-cost rendering, or `high` to render the file at higher quality.
/// Defaults to `auto`.
enum FileInputDetail {
  /// Unknown detail level (fallback for unrecognized values).
  unknown('unknown'),

  /// Auto detail: the system selects the detail level.
  auto('auto'),

  /// High detail: more thorough processing.
  high('high'),

  /// Low detail: default processing.
  low('low');

  /// The JSON value for this detail level.
  final String value;

  const FileInputDetail(this.value);

  /// Creates a [FileInputDetail] from a JSON value.
  factory FileInputDetail.fromJson(String json) {
    return FileInputDetail.values.firstWhere(
      (e) => e.value == json,
      orElse: () => FileInputDetail.unknown,
    );
  }

  /// Converts to JSON.
  String toJson() => value;
}

/// A refusal replayed as assistant message history.
@immutable
final class AssistantRefusalContent extends InputContent {
  /// Creates a refusal.
  const AssistantRefusalContent(this.refusal);

  /// Refusal text.
  final String refusal;
  @override
  Map<String, dynamic> toJson() => {'type': 'refusal', 'refusal': refusal};
  @override
  bool operator ==(Object other) =>
      other is AssistantRefusalContent && other.refusal == refusal;
  @override
  int get hashCode => refusal.hashCode;
}
