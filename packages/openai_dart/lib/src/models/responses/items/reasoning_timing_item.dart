import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// The four timing records emitted during persistent reasoning.
enum ReasoningTimingItemType {
  /// The server set or updated the deadline for the turn.
  reasoningDeadline('reasoning_deadline'),

  /// The server informed the model of the current time.
  currentTimeReminder('current_time_reminder'),

  /// The model called the hosted clock.
  clockCall('clock_call'),

  /// The hosted clock returned a UTC timestamp.
  clockCallOutput('clock_call_output');

  const ReasoningTimingItemType(this.value);

  /// The JSON discriminator.
  final String value;

  /// Reads the exact supported record type.
  factory ReasoningTimingItemType.fromJson(Object? value) => switch (value) {
    'reasoning_deadline' => reasoningDeadline,
    'current_time_reminder' => currentTimeReminder,
    'clock_call' => clockCall,
    'clock_call_output' => clockCallOutput,
    _ => throw const UnsupportedResponsesDiscriminator(
      'ReasoningTimingItemType',
    ),
  };
}

/// A hosted timing record. Preserve it when replaying stateless history.
final class ReasoningTimingItem extends ResponsesWireData
    with ResponsesWireValue {
  const ReasoningTimingItem._({
    required this.type,
    required this.id,
    required this.timestamp,
    required this.reason,
    required this.callId,
    super.wire,
  });

  /// The record discriminator.
  final ReasoningTimingItemType type;

  /// Server-issued ID, preserved for replay.
  final String id;

  /// Exact UTC timestamp, including fractional seconds, when supplied.
  final String? timestamp;

  /// Deadline transition such as `activated`, `turn_start`, or `updated`.
  final String? reason;

  /// Correlation ID on a clock tool call and its output.
  final String? callId;

  /// Deadline in UTC on a [ReasoningTimingItemType.reasoningDeadline] record.
  DateTime? get deadline =>
      type == ReasoningTimingItemType.reasoningDeadline ? timeUtc : null;

  /// Parsed UTC time. Use [timestamp] for lossless wire replay.
  DateTime? get timeUtc =>
      timestamp == null ? null : DateTime.parse(timestamp!);

  /// Creates a timing record by decoding the exact provider payload.
  factory ReasoningTimingItem.fromJson(Map<String, dynamic> json) {
    const context = 'ReasoningTimingItem';
    final raw = snapshotResponsesJson(json, context);
    final type = ReasoningTimingItemType.fromJson(raw['type']);
    final timeKey = switch (type) {
      ReasoningTimingItemType.reasoningDeadline => 'deadline',
      ReasoningTimingItemType.currentTimeReminder => 'current_time',
      ReasoningTimingItemType.clockCallOutput => 'output',
      ReasoningTimingItemType.clockCall => null,
    };
    final timestamp = timeKey == null
        ? null
        : requireJsonString(raw[timeKey], '$context.$timeKey');
    if (timestamp != null &&
        (!(timestamp.endsWith('Z') || timestamp.endsWith('+00:00')) ||
            DateTime.tryParse(timestamp) == null)) {
      throw const FormatException(
        'Timing record must contain a valid UTC timestamp',
      );
    }
    return ReasoningTimingItem._(
      type: type,
      id: requireJsonString(raw['id'], '$context.id'),
      timestamp: timestamp,
      reason: type == ReasoningTimingItemType.reasoningDeadline
          ? requireJsonString(raw['reason'], '$context.reason')
          : null,
      callId: switch (type) {
        ReasoningTimingItemType.clockCall ||
        ReasoningTimingItemType.clockCallOutput => requireJsonString(
          raw['call_id'],
          '$context.call_id',
        ),
        _ => null,
      },
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'ReasoningTimingItem(type: $type)';
}
