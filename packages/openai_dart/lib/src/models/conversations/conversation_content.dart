import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import '../common/prompt_cache_breakpoint.dart';
import '../responses/content/annotation.dart';
import '../responses/content/input_content.dart' show FileInputDetail;
import '../responses/content/logprob.dart';

/// Content within a conversation item.
///
/// This sealed class hierarchy represents the different types of content
/// that can appear in conversation items, including types specific to
/// conversations that aren't available in the Responses API.
sealed class ConversationContent {
  /// Creates a [ConversationContent].
  const ConversationContent();

  /// Creates a [ConversationContent] from JSON.
  factory ConversationContent.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'ConversationContent.type');
    return switch (type) {
      'input_text' => ConversationInputTextContent.fromJson(json),
      'input_image' => ConversationInputImageContent.fromJson(json),
      'input_file' => ConversationInputFileContent.fromJson(json),
      'output_text' => ConversationOutputTextContent.fromJson(json),
      'refusal' => ConversationRefusalContent.fromJson(json),
      'text' => ConversationTextContent.fromJson(json),
      'summary_text' => ConversationSummaryTextContent.fromJson(json),
      'reasoning_text' => ConversationReasoningTextContent.fromJson(json),
      'image_url' => ConversationImageUrlContent.fromJson(json),
      _ => ConversationUnknownContent(type: type, data: freezeJsonObject(json)),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Input text content in a conversation.
@immutable
class ConversationInputTextContent extends ConversationContent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The text content.
  final String text;

  /// Returned `prompt_cache_breakpoint` field when present.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates a [ConversationInputTextContent].
  const ConversationInputTextContent({
    this.promptCacheBreakpoint,
    required this.text,
  }) : rawJson = const {};

  const ConversationInputTextContent._({
    this.promptCacheBreakpoint,
    required this.rawJson,
    required this.text,
  });

  /// Creates a [ConversationInputTextContent] from JSON.
  factory ConversationInputTextContent.fromJson(Map<String, dynamic> source) {
    final json = freezeJsonObject(source);
    return ConversationInputTextContent._(
      rawJson: json,
      promptCacheBreakpoint: json['prompt_cache_breakpoint'] == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(
              requireJsonObject(
                json['prompt_cache_breakpoint'],
                'prompt_cache_breakpoint',
              ),
            ),
      text: requireJsonString(
        json['text'],
        'ConversationInputTextContent.text',
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => rawJson.isNotEmpty
      ? rawJson
      : {
          'prompt_cache_breakpoint': ?promptCacheBreakpoint?.toJson(),
          'type': 'input_text',
          'text': text,
        };

  @override
  bool operator ==(Object other) =>
      other is ConversationInputTextContent &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() => 'ConversationInputTextContent(text: $text)';
}

/// Input image content in a conversation.
@immutable
class ConversationInputImageContent extends ConversationContent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The image URL.
  final String? imageUrl;

  /// The file ID for the image.
  final String? fileId;

  /// The detail level for the image.
  final String? detail;

  /// Returned `prompt_cache_breakpoint` field when present.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Creates a [ConversationInputImageContent].
  const ConversationInputImageContent({
    this.promptCacheBreakpoint,
    this.imageUrl,
    this.fileId,
    this.detail,
  }) : rawJson = const {};

  const ConversationInputImageContent._({
    this.promptCacheBreakpoint,
    required this.rawJson,
    this.imageUrl,
    this.fileId,
    this.detail,
  });

  /// Creates a [ConversationInputImageContent] from JSON.
  factory ConversationInputImageContent.fromJson(Map<String, dynamic> source) {
    final json = freezeJsonObject(source);
    return ConversationInputImageContent._(
      rawJson: json,
      promptCacheBreakpoint: json['prompt_cache_breakpoint'] == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(
              requireJsonObject(
                json['prompt_cache_breakpoint'],
                'prompt_cache_breakpoint',
              ),
            ),
      imageUrl: json['image_url'] as String?,
      fileId: json['file_id'] as String?,
      detail: json['detail'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => rawJson.isNotEmpty
      ? rawJson
      : {
          'prompt_cache_breakpoint': ?promptCacheBreakpoint?.toJson(),
          'type': 'input_image',
          if (imageUrl != null) 'image_url': imageUrl,
          if (fileId != null) 'file_id': fileId,
          if (detail != null) 'detail': detail,
        };

  @override
  bool operator ==(Object other) =>
      other is ConversationInputImageContent &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() =>
      'ConversationInputImageContent(imageUrl: $imageUrl, fileId: $fileId, detail: $detail)';
}

/// Input file content in a conversation.
@immutable
class ConversationInputFileContent extends ConversationContent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The file ID.
  final String? fileId;

  /// The filename.
  final String? filename;

  /// The file data as a data URL (e.g., `data:application/pdf;base64,<data>`).
  final String? fileData;

  /// Returned `prompt_cache_breakpoint` field when present.
  final PromptCacheBreakpointConfig? promptCacheBreakpoint;

  /// Returned `file_url` field when present.
  final String? fileUrl;

  /// Returned `detail` field when present.
  final FileInputDetail? detail;

  /// Creates a [ConversationInputFileContent].
  const ConversationInputFileContent({
    this.detail,
    this.fileUrl,
    this.promptCacheBreakpoint,
    this.fileId,
    this.filename,
    this.fileData,
  }) : rawJson = const {};

  const ConversationInputFileContent._({
    this.detail,
    this.fileUrl,
    this.promptCacheBreakpoint,
    required this.rawJson,
    this.fileId,
    this.filename,
    this.fileData,
  });

  /// Creates a [ConversationInputFileContent] from JSON.
  factory ConversationInputFileContent.fromJson(Map<String, dynamic> source) {
    final json = freezeJsonObject(source);
    return ConversationInputFileContent._(
      rawJson: json,
      detail: json['detail'] is String
          ? FileInputDetail.fromJson(json['detail'] as String)
          : null,
      fileUrl: optionalJsonString(
        json,
        'file_url',
        'ConversationInputFileContent',
        nullable: true,
      ),
      promptCacheBreakpoint: json['prompt_cache_breakpoint'] == null
          ? null
          : PromptCacheBreakpointConfig.fromJson(
              requireJsonObject(
                json['prompt_cache_breakpoint'],
                'prompt_cache_breakpoint',
              ),
            ),
      fileId: json['file_id'] as String?,
      filename: json['filename'] as String?,
      fileData: json['file_data'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => rawJson.isNotEmpty
      ? rawJson
      : {
          'detail': ?detail?.toJson(),
          'file_url': ?fileUrl,
          'prompt_cache_breakpoint': ?promptCacheBreakpoint?.toJson(),
          'type': 'input_file',
          if (fileId != null) 'file_id': fileId,
          if (filename != null) 'filename': filename,
          if (fileData != null) 'file_data': fileData,
        };

  @override
  bool operator ==(Object other) =>
      other is ConversationInputFileContent &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() =>
      'ConversationInputFileContent(fileId: $fileId, filename: $filename)';
}

/// Output text content in a conversation.
@immutable
class ConversationOutputTextContent extends ConversationContent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The text content.
  final String text;

  /// Annotations for the text.
  final List<Annotation>? annotations;

  /// Returned `logprobs` field when present.
  final List<LogProb>? logprobs;

  /// Creates a [ConversationOutputTextContent].
  const ConversationOutputTextContent({
    this.logprobs,
    required this.text,
    this.annotations,
  }) : rawJson = const {};

  const ConversationOutputTextContent._({
    this.logprobs,
    required this.rawJson,
    required this.text,
    this.annotations,
  });

  /// Creates a [ConversationOutputTextContent] from JSON.
  factory ConversationOutputTextContent.fromJson(Map<String, dynamic> source) {
    final json = freezeJsonObject(source);
    return ConversationOutputTextContent._(
      rawJson: json,
      logprobs: json['logprobs'] == null
          ? null
          : responseRows(json['logprobs'], 'logprobs', LogProb.fromJson),
      text: requireJsonString(
        json['text'],
        'ConversationOutputTextContent.text',
      ),
      annotations: json['annotations'] == null
          ? null
          : responseRows(
              json['annotations'],
              'annotations',
              Annotation.fromJson,
            ),
    );
  }

  @override
  Map<String, dynamic> toJson() => rawJson.isNotEmpty
      ? rawJson
      : {
          'logprobs': ?logprobs?.map((e) => e.toJson()).toList(),
          'type': 'output_text',
          'text': text,
          if (annotations != null)
            'annotations': annotations!.map((e) => e.toJson()).toList(),
        };

  @override
  bool operator ==(Object other) =>
      other is ConversationOutputTextContent &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() =>
      'ConversationOutputTextContent(text: $text, annotations: $annotations)';
}

/// Refusal content in a conversation.
@immutable
class ConversationRefusalContent extends ConversationContent {
  /// The refusal message.
  final String refusal;

  /// Creates a [ConversationRefusalContent].
  const ConversationRefusalContent({required this.refusal});

  /// Creates a [ConversationRefusalContent] from JSON.
  factory ConversationRefusalContent.fromJson(Map<String, dynamic> json) {
    return ConversationRefusalContent(refusal: json['refusal'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'refusal', 'refusal': refusal};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationRefusalContent &&
          runtimeType == other.runtimeType &&
          refusal == other.refusal;

  @override
  int get hashCode => refusal.hashCode;

  @override
  String toString() => 'ConversationRefusalContent(refusal: $refusal)';
}

/// Simple text content (used in some conversation contexts).
@immutable
class ConversationTextContent extends ConversationContent {
  /// The text content.
  final String text;

  /// Creates a [ConversationTextContent].
  const ConversationTextContent({required this.text});

  /// Creates a [ConversationTextContent] from JSON.
  factory ConversationTextContent.fromJson(Map<String, dynamic> json) {
    return ConversationTextContent(text: json['text'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'text', 'text': text};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationTextContent &&
          runtimeType == other.runtimeType &&
          text == other.text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'ConversationTextContent(text: $text)';
}

/// Summary text content from reasoning output.
@immutable
class ConversationSummaryTextContent extends ConversationContent {
  /// The summary text.
  final String text;

  /// Creates a [ConversationSummaryTextContent].
  const ConversationSummaryTextContent({required this.text});

  /// Creates a [ConversationSummaryTextContent] from JSON.
  factory ConversationSummaryTextContent.fromJson(Map<String, dynamic> json) {
    return ConversationSummaryTextContent(text: json['text'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'summary_text', 'text': text};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationSummaryTextContent &&
          runtimeType == other.runtimeType &&
          text == other.text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'ConversationSummaryTextContent(text: $text)';
}

/// Reasoning text content from reasoning models.
@immutable
class ConversationReasoningTextContent extends ConversationContent {
  /// The reasoning text.
  final String text;

  /// Creates a [ConversationReasoningTextContent].
  const ConversationReasoningTextContent({required this.text});

  /// Creates a [ConversationReasoningTextContent] from JSON.
  factory ConversationReasoningTextContent.fromJson(Map<String, dynamic> json) {
    return ConversationReasoningTextContent(text: json['text'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'reasoning_text', 'text': text};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationReasoningTextContent &&
          runtimeType == other.runtimeType &&
          text == other.text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'ConversationReasoningTextContent(text: $text)';
}

/// Image URL content for conversation items.
@immutable
class ConversationImageUrlContent extends ConversationContent {
  /// The image URL.
  final String url;

  /// The detail level for the image.
  final String? detail;

  /// Creates a [ConversationImageUrlContent].
  const ConversationImageUrlContent({required this.url, this.detail});

  /// Creates a [ConversationImageUrlContent] from JSON.
  factory ConversationImageUrlContent.fromJson(Map<String, dynamic> json) {
    return ConversationImageUrlContent(
      url: json['url'] as String,
      detail: json['detail'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'image_url',
    'url': url,
    if (detail != null) 'detail': detail,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationImageUrlContent &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          detail == other.detail;

  @override
  int get hashCode => Object.hash(url, detail);

  @override
  String toString() =>
      'ConversationImageUrlContent(url: $url, detail: $detail)';
}

/// Unknown content type (for forward compatibility).
@immutable
class ConversationUnknownContent extends ConversationContent {
  /// The content type.
  final String type;

  /// The raw JSON data.
  final Map<String, dynamic> data;

  /// Creates a [ConversationUnknownContent].
  const ConversationUnknownContent({required this.type, required this.data});

  @override
  Map<String, dynamic> toJson() => data;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationUnknownContent &&
          runtimeType == other.runtimeType &&
          type == other.type;

  @override
  int get hashCode => type.hashCode;

  @override
  String toString() => 'ConversationUnknownContent(type: $type)';
}
