import 'package:meta/meta.dart';

import 'input_content.dart';
import 'output_content.dart';

/// A content part that can appear inside a response-side `Message`.
///
/// Per the spec's `Message.content` union, response messages may carry
/// input content (`input_text`, `input_image`, `input_file`, `input_video`),
/// plain text (`text`) and output content (`output_text`, `reasoning_text`, `summary_text`,
/// `refusal`). Stored or compacted history echoes prior user messages whose
/// parts are `input_*`, while the model's own messages emit `output_*`.
///
/// Both [InputContent] and [OutputContent] sealed hierarchies implement this
/// interface so [MessageOutputItem.content] can hold either.
abstract interface class MessageContentPart {
  /// Decodes the response union shared by reasoning summaries and part events.
  /// Messages additionally permit video. Request unions have narrower codecs.
  static MessageContentPart fromJson(
    Map<String, dynamic> json, {
    bool allowVideo = false,
  }) {
    final type = json['type'];
    return switch (type) {
      'text' => TextContent(json['text'] as String),
      'input_text' ||
      'input_image' ||
      'input_file' => InputContent.fromJson(json),
      'input_video' when allowVideo => InputContent.fromJson(json),
      'output_text' ||
      'reasoning_text' ||
      'summary_text' ||
      'refusal' => OutputContent.fromJson(json),
      _ => throw const FormatException('Unexpected response content type'),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Plain text returned with the distinct `text` discriminator.
@immutable
final class TextContent implements MessageContentPart {
  /// Creates a plain text part.
  const TextContent(this.text);

  /// The original text.
  final String text;

  @override
  Map<String, dynamic> toJson() => {'type': 'text', 'text': text};

  @override
  bool operator ==(Object other) => other is TextContent && text == other.text;

  @override
  int get hashCode => text.hashCode;
}
