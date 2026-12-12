import 'package:meta/meta.dart';

import 'responses_wire_data.dart';
import 'websocket/websocket_json_helpers.dart';

/// Details about why a response is incomplete.
@immutable
class IncompleteDetails extends ResponsesWireData with ResponsesWireValue {
  /// The reason the response is incomplete.
  final String? reason;

  /// Creates an [IncompleteDetails].
  const IncompleteDetails({super.wire, this.reason});

  /// Creates an [IncompleteDetails] from JSON.
  factory IncompleteDetails.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'IncompleteDetails');
    return IncompleteDetails(
      reason: json['reason'] as String?,
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {if (reason != null) 'reason': reason};

  @override
  String toString() =>
      'IncompleteDetails(reason: ${reason == null ? 'absent' : 'present'})';
}
