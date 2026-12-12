import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// Routing options for eligible customer-hosted Responses storage.
final class ResponsesStorageRouting extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates a routing instruction.
  const ResponsesStorageRouting({
    this.routingKey,
    this.sendNullRoutingKey = false,
    super.wire,
  });

  /// Customer-provided routing key.
  final String? routingKey;

  /// Include an explicit null instead of omitting an unset routing key.
  final bool sendNullRoutingKey;

  /// Parses a storage routing object.
  factory ResponsesStorageRouting.fromJson(Map<String, dynamic> json) {
    if (json.keys.any((key) => key != 'routing_key')) {
      throw const FormatException('Unknown Responses storage routing field');
    }
    final raw = snapshotResponsesJson(json, 'ResponsesStorageRouting');
    return ResponsesStorageRouting(
      routingKey: optionalJsonString(
        raw,
        'routing_key',
        'ResponsesStorageRouting',
        nullable: true,
      ),
      sendNullRoutingKey:
          raw.containsKey('routing_key') && raw['routing_key'] == null,
      wire: ResponsesWireSnapshot(raw),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    if (routingKey case final value?
        when value.isEmpty || value.runes.length > 128) {
      throw const FormatException(
        'Responses storage routing key must be 1 to 128 characters',
      );
    }
    return responsesWireJson(
      this,
      () => {
        if (routingKey != null || sendNullRoutingKey) 'routing_key': routingKey,
      },
    );
  }

  @override
  String toString() => 'ResponsesStorageRouting(routingKey: [REDACTED])';
}
