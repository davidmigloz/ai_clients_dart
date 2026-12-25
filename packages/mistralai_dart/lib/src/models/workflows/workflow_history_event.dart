import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// One Temporal HistoryEvent and the SSE cursor used to resume its run.
@immutable
class WorkflowHistoryEvent {
  /// Creates a history event.
  const WorkflowHistoryEvent({required this.data, this.eventId, this.retry});

  /// Unwrapped Temporal payload, matching a non-streaming history entry.
  final Map<String, dynamic> data;

  /// Resume cursor from the SSE id field.
  final String? eventId;

  /// Reconnection delay suggested by the server, in milliseconds.
  final int? retry;

  /// Creates an event from its envelope.
  factory WorkflowHistoryEvent.fromJson(Map<String, dynamic> json) =>
      WorkflowHistoryEvent(
        data: json['data'] as Map<String, dynamic>,
        retry: json['retry'] as int?,
        eventId: json['id'] as String?,
      );

  /// Returns the SSE envelope.
  Map<String, dynamic> toJson() => {
    'event': 'history_event',
    'retry': ?retry,
    'id': ?eventId,
    'data': data,
  };

  /// Copies the event, optionally clearing the cursor.
  WorkflowHistoryEvent copyWith({
    Map<String, dynamic>? data,
    Object? retry = unsetCopyWithValue,
    Object? eventId = unsetCopyWithValue,
  }) => WorkflowHistoryEvent(
    retry: retry == unsetCopyWithValue ? this.retry : retry as int?,
    data: data ?? this.data,
    eventId: eventId == unsetCopyWithValue ? this.eventId : eventId as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is WorkflowHistoryEvent &&
      retry == other.retry &&
      eventId == other.eventId &&
      valuesDeepEqual(data, other.data);
  @override
  int get hashCode => Object.hash(retry, eventId, valueDeepHashCode(data));
  @override
  String toString() => 'WorkflowHistoryEvent(eventId: $eventId)';
}
