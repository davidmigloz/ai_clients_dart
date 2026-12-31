import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';

/// Request-level cache diagnostics parameters (Beta).
///
/// Opts a request into prompt-cache diagnostics, optionally anchoring the
/// diagnosis to the immediately preceding turn so the API can report which
/// portion of the cached prefix missed.
///
/// Available on the Claude API without a beta header.
///
/// ```dart
/// final response = await client.messages.create(
///   MessageCreateRequest(
///     model: 'claude-sonnet-4-6',
///     maxTokens: 1024,
///     diagnostics: DiagnosticsParam(previousMessageId: 'msg_123'),
///     messages: [InputMessage.user('Continue the conversation.')],
///   ),
/// );
/// ```
@immutable
class DiagnosticsParam {
  /// Identifier of the previous message in the conversation.
  ///
  /// When set, the API anchors cache diagnostics to this prior turn. Maximum
  /// length 256 characters.
  final String? previousMessageId;

  /// Creates a [DiagnosticsParam].
  const DiagnosticsParam({this.previousMessageId}) : firstTurn = false;

  /// Requests cache diagnostics without an earlier message to compare.
  const DiagnosticsParam.firstTurn()
    : previousMessageId = null,
      firstTurn = true;

  /// Whether to send an explicit null previous message identifier.
  final bool firstTurn;

  /// Creates a [DiagnosticsParam] from JSON.
  factory DiagnosticsParam.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('previous_message_id') &&
        json['previous_message_id'] == null) {
      return const DiagnosticsParam.firstTurn();
    }
    return DiagnosticsParam(
      previousMessageId: json['previous_message_id'] as String?,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (previousMessageId != null || firstTurn)
      'previous_message_id': previousMessageId,
  };

  /// Creates a copy with replaced values.
  DiagnosticsParam copyWith({Object? previousMessageId = unsetCopyWithValue}) {
    if (previousMessageId == unsetCopyWithValue) return this;
    return DiagnosticsParam(previousMessageId: previousMessageId as String?);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiagnosticsParam &&
          runtimeType == other.runtimeType &&
          firstTurn == other.firstTurn &&
          previousMessageId == other.previousMessageId;

  @override
  int get hashCode => Object.hash(firstTurn, previousMessageId);

  @override
  String toString() =>
      'DiagnosticsParam(firstTurn: $firstTurn, previousMessageId: $previousMessageId)';
}
