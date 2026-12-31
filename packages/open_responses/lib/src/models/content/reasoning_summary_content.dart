import 'package:meta/meta.dart';

import 'input_content.dart';
import 'message_content_part.dart';
import 'output_content.dart';

/// Content within a reasoning summary.
@immutable
class ReasoningSummaryContent {
  /// The text of a textual part. Empty for images, files and refusals.
  /// Inspect [part] to distinguish these from an empty string.
  final String text;

  final MessageContentPart? _part;

  /// The typed response part, including its original discriminator.
  MessageContentPart get part => _part ?? SummaryTextContent(text: text);

  /// Creates a summary text part suitable for replay.
  const ReasoningSummaryContent({required this.text}) : _part = null;

  ReasoningSummaryContent._(MessageContentPart value)
    : _part = value,
      text = switch (value) {
        TextContent(:final text) ||
        OutputTextContent(:final text) ||
        InputTextContent(:final text) ||
        ReasoningTextContent(:final text) => text,
        _ => '',
      };

  /// Decodes a returned summary. Older providers may omit the summary text tag.
  factory ReasoningSummaryContent.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('type') || json['type'] == 'summary_text') {
      return ReasoningSummaryContent(text: json['text'] as String);
    }
    return ReasoningSummaryContent._(MessageContentPart.fromJson(json));
  }

  /// Converts to JSON without changing the returned part's type.
  Map<String, dynamic> toJson() => part.toJson();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReasoningSummaryContent &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          _part == other._part;

  @override
  int get hashCode => Object.hash(text, _part);

  @override
  String toString() => 'ReasoningSummaryContent(text: $text)';
}
