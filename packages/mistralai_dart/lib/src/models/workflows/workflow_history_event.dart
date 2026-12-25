import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// One Temporal HistoryEvent and the SSE cursor used to resume its run.
@immutable
class WorkflowHistoryEvent {
  /// Creates a history event.
  const WorkflowHistoryEvent({required this.data, this.eventId});

  /// Unwrapped Temporal payload, matching a non-streaming history entry.
  final Map<String, dynamic> data;

  /// Resume cursor from the SSE id field.
  final String? eventId;

  /// Creates an event from its envelope.
  factory WorkflowHistoryEvent.fromJson(Map<String, dynamic> json) =>
      WorkflowHistoryEvent(
        data: json['data'] as Map<String, dynamic>,
        eventId: json['id'] as String?,
      );

  /// Returns the SSE envelope.
  Map<String, dynamic> toJson() => {
    'event': 'history_event',
    'id': ?eventId,
    'data': data,
  };

  /// Copies the event, optionally clearing the cursor.
  WorkflowHistoryEvent copyWith({
    Map<String, dynamic>? data,
    Object? eventId = unsetCopyWithValue,
  }) => WorkflowHistoryEvent(
    data: data ?? this.data,
    eventId: eventId == unsetCopyWithValue ? this.eventId : eventId as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is WorkflowHistoryEvent &&
      eventId == other.eventId &&
      valuesDeepEqual(data, other.data);
  @override
  int get hashCode => Object.hash(eventId, valueDeepHashCode(data));
  @override
  String toString() => 'WorkflowHistoryEvent(eventId: $eventId)';
}
