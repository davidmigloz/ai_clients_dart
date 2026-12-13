part of 'webhook_event.dart';

/// Delivery of a triggered or resolved health alert.
@immutable
final class HealthAlertWebhookEvent extends WebhookEvent {
  HealthAlertWebhookEvent._({
    required this.type,
    required this.id,
    required this.createdAt,
    required this.data,
    required this.rawJson,
  });

  @override
  final String type;

  @override
  final String id;

  @override
  final int createdAt;

  @override
  final HealthAlertWebhookData data;

  @override
  final Map<String, dynamic> rawJson;

  @override
  String get object => 'event';

  /// Whether this notification represents resolution of an existing alert.
  bool get isResolved => type == 'health.alert.resolved';

  /// Parses the event envelope without verifying a signature.
  factory HealthAlertWebhookEvent.fromJson(Map<String, dynamic> json) {
    const context = 'HealthAlertWebhookEvent';
    final raw = _snapshotWebhookJson(json, context);
    final type = requireJsonString(raw['type'], '$context.type');
    if (type != 'health.alert.triggered' && type != 'health.alert.resolved') {
      throw const FormatException('Unknown health alert webhook event type');
    }
    _requireEventObject(raw, context, required: true);
    return HealthAlertWebhookEvent._(
      type: type,
      id: requireJsonString(raw['id'], '$context.id'),
      createdAt: requireJsonInt(raw['created_at'], '$context.created_at'),
      data: HealthAlertWebhookData.fromJson(
        requireJsonObject(raw['data'], '$context.data'),
      ),
      rawJson: raw,
    );
  }

  @override
  Map<String, dynamic> _valueJson() => {
    ...rawJson,
    'type': type,
    'id': id,
    'created_at': createdAt,
    'object': object,
    'data': data.toJson(),
  };

  @override
  String toString() => 'HealthAlertWebhookEvent(type: $type, data: [REDACTED])';
}

/// Notification payload containing the immutable health alert ID.
@immutable
final class HealthAlertWebhookData with _WebhookValue {
  HealthAlertWebhookData._(this.id, this.rawJson);

  /// Notification ID accepted by the Admin health alert retrieval endpoint.
  final String id;

  @override
  final Map<String, dynamic> rawJson;

  /// Reads the delivery payload.
  factory HealthAlertWebhookData.fromJson(Map<String, dynamic> json) {
    final raw = _snapshotWebhookJson(json, 'HealthAlertWebhookData');
    return HealthAlertWebhookData._(
      requireJsonString(raw['id'], 'HealthAlertWebhookData.id'),
      raw,
    );
  }

  @override
  Map<String, dynamic> _valueJson() => {...rawJson, 'id': id};

  @override
  String toString() => 'HealthAlertWebhookData(id: [REDACTED])';
}
