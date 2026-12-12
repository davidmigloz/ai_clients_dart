import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// Experimental capabilities for a Responses reasoning model.
final class ExperimentalReasoning extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates the experimental configuration.
  const ExperimentalReasoning({this.persistent, super.wire});

  /// Enables persistent reasoning for the turn.
  final PersistentReasoning? persistent;

  /// Creates a configuration from the wire object.
  factory ExperimentalReasoning.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'ExperimentalReasoning');
    return ExperimentalReasoning(
      persistent: raw.containsKey('persistent')
          ? PersistentReasoning.fromJson(
              requireJsonObject(
                raw['persistent'],
                'ExperimentalReasoning.persistent',
              ),
            )
          : null,
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(
    this,
    () => {if (persistent != null) 'persistent': persistent!.toJson()},
  );
}

/// An experimental turn deadline for persistent reasoning.
final class PersistentReasoning extends ResponsesWireData
    with ResponsesWireValue {
  /// Allows the model to reason for up to 24 hours within one turn.
  const PersistentReasoning.hours24() : deadline = '24h';

  const PersistentReasoning._(this.deadline, {super.wire});

  /// Deadline duration used by the model.
  final String deadline;

  /// Reads the provider's deadline and retains future returned fields.
  factory PersistentReasoning.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'PersistentReasoning');
    return PersistentReasoning._(
      requireJsonString(raw['deadline'], 'PersistentReasoning.deadline'),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, () => {'deadline': deadline});
}

/// Validates the known request contract when the caller enables persistence.
void validatePersistentReasoning(Object? configuration) {
  if (configuration case {
    'experimental': {'persistent': {'deadline': final String deadline}},
  }) {
    if (deadline != '24h') {
      throw ArgumentError(
        'Persistent reasoning currently supports a 24h deadline',
      );
    }
    if (configuration case {'effort': final Object _}) {
      throw ArgumentError(
        'Persistent reasoning requires reasoning effort to be omitted or null',
      );
    }
  }
}
