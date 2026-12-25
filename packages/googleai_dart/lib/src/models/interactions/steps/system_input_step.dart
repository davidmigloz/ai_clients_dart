part of 'steps.dart';

/// A system-input step.
///
/// Represents input provided by the developer, typically containing media-only
/// [InteractionContent] items (text, image, audio, document, video).
class SystemInputStep extends InteractionStep {
  /// Tools removed at this point in the conversation.
  final List<InteractionTool>? removedTools;

  /// Tools added at this point in the conversation.
  final List<InteractionTool>? addedTools;

  @override
  String get type => 'system_input';

  /// The content of the system input.
  final List<InteractionContent>? content;

  /// Creates a [SystemInputStep] instance.
  const SystemInputStep({this.removedTools, this.addedTools, this.content});

  /// Creates a [SystemInputStep] from JSON.
  factory SystemInputStep.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'system_input') {
      throw FormatException(
        'Expected type "system_input" but got "${json['type']}"',
      );
    }
    return SystemInputStep(
      removedTools: (json['removed_tools'] as List?)
          ?.map((e) => InteractionTool.fromJson(e as Map<String, dynamic>))
          .toList(),
      addedTools: (json['added_tools'] as List?)
          ?.map((e) => InteractionTool.fromJson(e as Map<String, dynamic>))
          .toList(),
      content: (json['content'] as List<dynamic>?)
          ?.map((e) => InteractionContent.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'removed_tools': ?removedTools?.map((e) => e.toJson()).toList(),
    'added_tools': ?addedTools?.map((e) => e.toJson()).toList(),
    'type': type,
    if (content != null) 'content': content!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  SystemInputStep copyWith({
    Object? removedTools = unsetCopyWithValue,
    Object? addedTools = unsetCopyWithValue,
    Object? content = unsetCopyWithValue,
  }) {
    return SystemInputStep(
      removedTools: removedTools == unsetCopyWithValue
          ? this.removedTools
          : removedTools as List<InteractionTool>?,
      addedTools: addedTools == unsetCopyWithValue
          ? this.addedTools
          : addedTools as List<InteractionTool>?,
      content: content == unsetCopyWithValue
          ? this.content
          : content as List<InteractionContent>?,
    );
  }
}
