import 'package:meta/meta.dart';

import '../../chat/content_part.dart' show ImageDetail;
import '../../common/copy_with_sentinel.dart';
import '../../common/json_helpers.dart';
import '../../common/prompt_cache_breakpoint.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';
import 'annotation.dart';
import 'input_content.dart' show FileInputDetail;
import 'logprob.dart';
import 'responses_audio_format.dart';
import 'responses_video.dart';

part 'input_audio_output_content.dart';

/// Output content from model.
sealed class OutputContent extends ResponsesWireData with ResponsesWireValue {
  /// Creates an [OutputContent].
  const OutputContent({super.wire});

  /// Creates an [OutputTextContent].
  const factory OutputContent.text({
    required String text,
    List<Annotation>? annotations,
    List<LogProb>? logprobs,
  }) = OutputTextContent;

  /// Creates a [ReasoningTextContent] with the given [text].
  const factory OutputContent.reasoning(String text) = ReasoningTextContent;

  /// Creates a [SummaryTextContent] with the given [text].
  const factory OutputContent.summary(String text) = SummaryTextContent;

  /// Creates a [RefusalContent] with the given [refusal] message.
  const factory OutputContent.refusal(String refusal) = RefusalContent;

  /// Creates an [InputTextOutputContent] with the given [text].
  ///
  /// This type appears in compact output when user messages are preserved.
  const factory OutputContent.inputText(String text) = InputTextOutputContent;

  /// Creates an [OutputContent] from JSON.
  factory OutputContent.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'OutputContent');
    return switch (type) {
      'output_text' => OutputTextContent.fromJson(json),
      'reasoning_text' => ReasoningTextContent.fromJson(json),
      'summary_text' => SummaryTextContent.fromJson(json),
      'refusal' => RefusalContent.fromJson(json),
      'input_text' => InputTextOutputContent.fromJson(json),
      'text' => TextOutputContent.fromJson(json),
      'input_image' => InputImageOutputContent.fromJson(json),
      'computer_screenshot' => ComputerScreenshotOutputContent.fromJson(json),
      'input_file' => InputFileOutputContent.fromJson(json),
      'input_audio' => InputAudioOutputContent.fromJson(json),
      'input_video_reference' => InputVideoReferenceOutputContent.fromJson(
        json,
      ),
      'encrypted_content' => EncryptedOutputContent.fromJson(json),
      _ => UnknownOutputContent.fromJson(json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// An echoed video source in a Responses message.
@immutable
final class InputVideoReferenceOutputContent extends OutputContent {
  /// Wraps the exact returned reference.
  const InputVideoReferenceOutputContent(this.reference, {super.wire});

  /// The source and execution mode when returned.
  final ResponsesVideoReference reference;

  /// Decodes a reference from a returned message.
  factory InputVideoReferenceOutputContent.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'InputVideoReferenceOutputContent');
    return InputVideoReferenceOutputContent(
      ResponsesVideoReference.fromJson(raw, returned: true),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => reference.toJson();

  @override
  String toString() =>
      'InputVideoReferenceOutputContent(execution: ${reference.execution})';
}

/// Text output content.
@immutable
class OutputTextContent extends OutputContent {
  /// The text content.
  final String text;

  /// Optional annotations (citations, etc.).
  final List<Annotation>? annotations;

  /// Optional log probabilities.
  final List<LogProb>? logprobs;

  /// Creates an [OutputTextContent].
  const OutputTextContent({
    super.wire,
    required this.text,
    this.annotations,
    this.logprobs,
  });

  /// Creates an [OutputTextContent] from JSON.
  factory OutputTextContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'OutputTextContent');
    return OutputTextContent(
      text: json['text'] as String,
      annotations: snapshotNullableResponsesList(
        (json['annotations'] as List?)?.map(
          (e) => Annotation.fromJson(e as Map<String, dynamic>),
        ),
      ),
      logprobs: snapshotNullableResponsesList(
        (json['logprobs'] as List?)?.map(
          (e) => LogProb.fromJson(e as Map<String, dynamic>),
        ),
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'output_text');

  Map<String, dynamic> _typedJson() => {
    'text': text,
    if (annotations != null)
      'annotations': annotations!.map((e) => e.toJson()).toList(),
    if (logprobs != null) 'logprobs': logprobs!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  OutputTextContent copyWith({
    String? text,
    Object? annotations = unsetCopyWithValue,
    Object? logprobs = unsetCopyWithValue,
  }) {
    return OutputTextContent(
      text: text ?? this.text,
      annotations: annotations == unsetCopyWithValue
          ? this.annotations
          : snapshotNullableResponsesList(annotations as List<Annotation>?),
      logprobs: logprobs == unsetCopyWithValue
          ? this.logprobs
          : snapshotNullableResponsesList(logprobs as List<LogProb>?),
      wire: editResponsesWire(this, {
        if (text != null) 'text',
        if (!identical(annotations, unsetCopyWithValue)) 'annotations',
        if (!identical(logprobs, unsetCopyWithValue)) 'logprobs',
      }),
    );
  }

  @override
  String toString() =>
      'OutputTextContent(text: $text, annotations: $annotations, logprobs: $logprobs)';
}

/// Reasoning text content from reasoning models.
@immutable
class ReasoningTextContent extends OutputContent {
  /// The reasoning text content.
  final String text;

  /// Creates a [ReasoningTextContent].
  const ReasoningTextContent(this.text, {super.wire});

  /// Creates a [ReasoningTextContent] from JSON.
  factory ReasoningTextContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ReasoningTextContent');
    return ReasoningTextContent(
      json['text'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'reasoning_text');

  Map<String, dynamic> _typedJson() => {'text': text};

  @override
  String toString() => 'ReasoningTextContent(text: $text)';

  /// Replaces the text while retaining provider fields.
  ReasoningTextContent copyWith({String? text}) => ReasoningTextContent(
    text ?? this.text,
    wire: editResponsesWire(this, {if (text != null) 'text'}),
  );
}

/// Summary text content from reasoning models.
@immutable
class SummaryTextContent extends OutputContent {
  /// The summary text from the reasoning output.
  final String text;

  /// Creates a [SummaryTextContent].
  const SummaryTextContent(this.text, {super.wire});

  /// Creates a [SummaryTextContent] from JSON.
  factory SummaryTextContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'SummaryTextContent');
    return SummaryTextContent(
      json['text'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'summary_text');

  Map<String, dynamic> _typedJson() => {'text': text};

  @override
  String toString() => 'SummaryTextContent(text: $text)';
}

/// Refusal content when model declines to respond.
@immutable
class RefusalContent extends OutputContent {
  /// The refusal message.
  final String refusal;

  /// Creates a [RefusalContent].
  const RefusalContent(this.refusal, {super.wire});

  /// Creates a [RefusalContent] from JSON.
  factory RefusalContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'RefusalContent');
    return RefusalContent(
      json['refusal'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'refusal');

  Map<String, dynamic> _typedJson() => {'refusal': refusal};

  @override
  String toString() => 'RefusalContent(refusal: $refusal)';
}

/// Input text content preserved in compact output.
///
/// When a response is compacted via `responses.compact`, user messages
/// may appear in the output with `input_text` type content. This class
/// preserves that type so it round-trips correctly when fed back as input.
@immutable
class InputTextOutputContent extends OutputContent {
  /// The text content.
  final String text;

  /// Optional explicit cache boundary echoed with the text.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputTextOutputContent].
  const InputTextOutputContent(
    this.text, {
    this.promptCacheBreakpoint,
    super.wire,
  });

  /// Creates an [InputTextOutputContent] from JSON.
  factory InputTextOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'InputTextOutputContent');
    return InputTextOutputContent(
      json['text'] as String,
      promptCacheBreakpoint: json['prompt_cache_breakpoint'] == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(
              json['prompt_cache_breakpoint'] as Map<String, dynamic>,
            ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'input_text');

  Map<String, dynamic> _typedJson() => {
    'text': text,
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  /// Copies text and cache controls; explicit null clears the boundary.
  InputTextOutputContent copyWith({
    String? text,
    Object? promptCacheBreakpoint = unsetCopyWithValue,
  }) => InputTextOutputContent(
    text ?? this.text,
    promptCacheBreakpoint: identical(promptCacheBreakpoint, unsetCopyWithValue)
        ? this.promptCacheBreakpoint
        : promptCacheBreakpoint as PromptCacheBreakpointConfig?,
    wire: editResponsesWire(this, {
      if (text != null) 'text',
      if (!identical(promptCacheBreakpoint, unsetCopyWithValue))
        'prompt_cache_breakpoint',
    }),
  );

  @override
  String toString() =>
      'InputTextOutputContent(text: [${text.length} chars], promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// Plain text content.
///
/// Appears in the beta multi-agent protocol's agent message content union
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class TextOutputContent extends OutputContent {
  /// The text content.
  final String text;

  /// Creates a [TextOutputContent].
  const TextOutputContent(this.text, {super.wire});

  /// Creates a [TextOutputContent] from JSON.
  factory TextOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'TextOutputContent');
    return TextOutputContent(
      json['text'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'text');

  Map<String, dynamic> _typedJson() => {'text': text};

  @override
  String toString() => 'TextOutputContent(text: $text)';
}

/// Image content echoed as output.
///
/// Mirrors [InputImageContent] but appears in output contexts such as the
/// beta multi-agent protocol's agent message content union
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class InputImageOutputContent extends OutputContent {
  /// The image URL.
  final String? imageUrl;

  /// The file ID (for uploaded files).
  final String? fileId;

  /// Optional detail level.
  final ImageDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputImageOutputContent].
  const InputImageOutputContent({
    super.wire,
    this.imageUrl,
    this.fileId,
    this.detail,
    this.promptCacheBreakpoint,
  });

  /// Creates an [InputImageOutputContent] from JSON.
  factory InputImageOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'InputImageOutputContent');
    const context = 'InputImageOutputContent';
    requireJsonType(json, 'input_image', context);
    return InputImageOutputContent(
      fileId: optionalJsonString(json, 'file_id', context, nullable: true),
      imageUrl: optionalJsonString(json, 'image_url', context, nullable: true),
      detail: ImageDetail.values
          .where((v) => v.value == json['detail'])
          .firstOrNull,
      promptCacheBreakpoint: PromptCacheBreakpointConfig.fromResponse(
        json['prompt_cache_breakpoint'],
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'input_image');

  Map<String, dynamic> _typedJson() => {
    if (imageUrl != null) 'image_url': imageUrl,
    if (fileId != null) 'file_id': fileId,
    if (detail != null) 'detail': detail!.toJson(),
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  String toString() =>
      'InputImageOutputContent(imageUrl: $imageUrl, fileId: $fileId, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// A screenshot of a computer, echoed as output.
///
/// Mirrors [ComputerScreenshotContent] but appears in output contexts such as
/// the beta multi-agent protocol's agent message content union
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class ComputerScreenshotOutputContent extends OutputContent {
  /// The URL of the screenshot image.
  final String? imageUrl;

  /// The identifier of an uploaded file that contains the screenshot.
  final String? fileId;

  /// The detail level of the screenshot image to be sent to the model.
  final ImageDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates a [ComputerScreenshotOutputContent].
  const ComputerScreenshotOutputContent({
    super.wire,
    this.imageUrl,
    this.fileId,
    this.detail,
    this.promptCacheBreakpoint,
  });

  /// Creates a [ComputerScreenshotOutputContent] from JSON.
  factory ComputerScreenshotOutputContent.fromJson(
    Map<String, dynamic> source,
  ) {
    final json = snapshotResponsesJson(
      source,
      'ComputerScreenshotOutputContent',
    );
    return ComputerScreenshotOutputContent(
      imageUrl: json['image_url'] is String
          ? json['image_url'] as String
          : null,
      fileId: json['file_id'] is String ? json['file_id'] as String : null,
      detail: ImageDetail.values
          .where((v) => v.value == json['detail'])
          .firstOrNull,
      promptCacheBreakpoint: PromptCacheBreakpointConfig.fromResponse(
        json['prompt_cache_breakpoint'],
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'computer_screenshot');

  Map<String, dynamic> _typedJson() => {
    if (imageUrl != null) 'image_url': imageUrl,
    if (fileId != null) 'file_id': fileId,
    if (detail != null) 'detail': detail!.toJson(),
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  String toString() =>
      'ComputerScreenshotOutputContent(imageUrl: $imageUrl, fileId: $fileId, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';
}

/// File content echoed as output.
///
/// Mirrors [InputFileContent] but appears in output contexts such as the
/// beta multi-agent protocol's agent message content union
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class InputFileOutputContent extends OutputContent {
  /// Fixed content or item discriminator.
  String get type => 'input_file';

  /// The file URL.
  final String? fileUrl;

  /// The file ID.
  final String? fileId;

  /// The file data as a data URL (e.g., `data:application/pdf;base64,<data>`).
  final String? fileData;

  /// The filename.
  final String? filename;

  /// Optional detail level for file processing.
  final FileInputDetail? detail;

  /// Cache breakpoint marker for this content block.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates an [InputFileOutputContent].
  const InputFileOutputContent({
    super.wire,
    this.fileUrl,
    this.fileId,
    this.fileData,
    this.filename,
    this.detail,
    this.promptCacheBreakpoint,
  });

  /// Creates an [InputFileOutputContent] from JSON.
  factory InputFileOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'InputFileOutputContent');
    const context = 'InputFileOutputContent';
    requireJsonType(json, 'input_file', context);
    return InputFileOutputContent(
      fileId: optionalJsonString(json, 'file_id', context, nullable: true),
      fileUrl: optionalJsonString(json, 'file_url', context, nullable: true),
      fileData: optionalJsonString(json, 'file_data', context, nullable: true),
      filename: json['filename'] is String ? json['filename'] as String : null,
      detail: json['detail'] is String
          ? FileInputDetail.fromJson(json['detail'] as String)
          : null,
      promptCacheBreakpoint: PromptCacheBreakpointConfig.fromResponse(
        json['prompt_cache_breakpoint'],
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'input_file');

  Map<String, dynamic> _typedJson() => {
    if (fileUrl != null) 'file_url': fileUrl,
    if (fileId != null) 'file_id': fileId,
    if (fileData != null) 'file_data': fileData,
    if (filename != null) 'filename': filename,
    if (detail != null) 'detail': detail!.toJson(),
    if (promptCacheBreakpoint != null)
      'prompt_cache_breakpoint': promptCacheBreakpoint!.toJson(),
  };

  @override
  String toString() =>
      'InputFileOutputContent(fileUrl: $fileUrl, fileId: $fileId, fileData: $fileData, filename: $filename, detail: $detail, promptCacheBreakpoint: $promptCacheBreakpoint)';

  /// Replaces selected fields and preserves unedited response metadata.
  InputFileOutputContent copyWith({
    Object? fileUrl = unsetCopyWithValue,
    Object? fileId = unsetCopyWithValue,
    Object? fileData = unsetCopyWithValue,
    Object? filename = unsetCopyWithValue,
    Object? detail = unsetCopyWithValue,
    Object? promptCacheBreakpoint = unsetCopyWithValue,
  }) => InputFileOutputContent(
    fileUrl: identical(fileUrl, unsetCopyWithValue)
        ? this.fileUrl
        : fileUrl as String?,
    fileId: identical(fileId, unsetCopyWithValue)
        ? this.fileId
        : fileId as String?,
    fileData: identical(fileData, unsetCopyWithValue)
        ? this.fileData
        : fileData as String?,
    filename: identical(filename, unsetCopyWithValue)
        ? this.filename
        : filename as String?,
    detail: identical(detail, unsetCopyWithValue)
        ? this.detail
        : detail as FileInputDetail?,
    promptCacheBreakpoint: identical(promptCacheBreakpoint, unsetCopyWithValue)
        ? this.promptCacheBreakpoint
        : promptCacheBreakpoint as PromptCacheBreakpointConfig?,
    wire: editResponsesWire(this, {
      if (!identical(fileUrl, unsetCopyWithValue)) 'file_url',
      if (!identical(fileId, unsetCopyWithValue)) 'file_id',
      if (!identical(fileData, unsetCopyWithValue)) 'file_data',
      if (!identical(filename, unsetCopyWithValue)) 'filename',
      if (!identical(detail, unsetCopyWithValue)) 'detail',
      if (!identical(promptCacheBreakpoint, unsetCopyWithValue))
        'prompt_cache_breakpoint',
    }),
  );
}

/// Opaque encrypted content, echoed as output.
///
/// Mirrors [EncryptedContent] but appears in output contexts such as the
/// beta multi-agent protocol's agent message content union
/// (`OpenAI-Beta: responses_multi_agent=v1`).
@immutable
class EncryptedOutputContent extends OutputContent {
  /// Opaque encrypted content.
  final String encryptedContent;

  /// Creates an [EncryptedOutputContent].
  const EncryptedOutputContent(this.encryptedContent, {super.wire});

  /// Creates an [EncryptedOutputContent] from JSON.
  factory EncryptedOutputContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'EncryptedOutputContent');
    return EncryptedOutputContent(
      json['encrypted_content'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'encrypted_content');

  Map<String, dynamic> _typedJson() => {'encrypted_content': encryptedContent};

  @override
  String toString() =>
      'EncryptedOutputContent(encryptedContent: $encryptedContent)';
}

/// An opaque output content with a discriminator the SDK cannot interpret.
final class UnknownOutputContent extends OutputContent {
  /// Creates an opaque value from an original wire object.
  factory UnknownOutputContent.fromJson(Map<String, dynamic> json) {
    requireResponsesType(json, 'UnknownOutputContent');
    return UnknownOutputContent._(
      wire: ResponsesWireSnapshot(
        snapshotResponsesJson(json, 'UnknownOutputContent'),
      ),
    );
  }

  UnknownOutputContent._({super.wire});

  /// The original type discriminator.
  String get type => rawJson['type'] as String;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'UnknownOutputContent(${rawJson.length} keys)';
}
