import 'dart:convert';

import 'package:meta/meta.dart';

import '../../../utils/organization_parsing.dart';
import '../../../utils/webhook_signatures.dart';
import '../../beta_timestamp.dart';
import '../../common/equality_helpers.dart';
import '../../organization/organization_webhook.dart';

part 'user_profile_events.dart';

enum _EventKeys {
  legacy,
  named,
  both;

  factory _EventKeys.read(Map<String, dynamic> json, String key) =>
      !json.containsKey(key)
      ? legacy
      : json.containsKey('id')
      ? both
      : named;
  Map<String, dynamic> encode(String key, String id) => {
    if (this != named) 'id': id,
    if (this != legacy) key: id,
  };
}

String _resourceId(Map<String, dynamic> json, String key) {
  final id = json.containsKey(key) ? json[key] : json['id'];
  if (id is! String ||
      id.isEmpty ||
      (json.containsKey('id') && json['id'] != id)) {
    throw FormatException('Missing or inconsistent webhook identifier ($key)');
  }
  return id;
}

/// A webhook event delivered to a configured endpoint (Beta).
///
/// Verify and parse an inbound delivery with [WebhookEvent.unwrap]. The
/// typed payload is available via [data].
@immutable
class WebhookEvent {
  /// Object type. Always 'event'.
  final String type;

  /// Unique identifier for this event.
  final String id;

  /// When the event was created.
  final BetaTimestamp createdAt;

  /// The typed event payload.
  final WebhookEventData data;

  /// Creates a [WebhookEvent].
  const WebhookEvent({
    this.type = 'event',
    required this.id,
    required this.createdAt,
    required this.data,
  });

  /// Creates a [WebhookEvent] from JSON.
  factory WebhookEvent.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'event') {
      throw const FormatException('Expected webhook envelope type event');
    }
    return WebhookEvent(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      data: WebhookEventData.fromJson(json['data'] as Map<String, dynamic>),
    );
  }

  /// Verifies the signature of the original UTF-8 [payload], then parses it.
  ///
  /// Supply the untouched HTTP body and the endpoint's signing secret. The
  /// delivery timestamp must be within five minutes of the trusted local
  /// [receivedAt] time, which defaults to now. Throws [FormatException] for
  /// missing or invalid signatures or event payloads. Deduplicate deliveries by
  /// the event [id].
  factory WebhookEvent.unwrap(
    String payload, {
    required Map<String, String> headers,
    required String signingSecret,
    DateTime? receivedAt,
  }) {
    verifyWebhookSignature(
      payload,
      headers,
      signingSecret,
      receivedAt ?? DateTime.now(),
    );
    return WebhookEvent.parseUnverified(payload);
  }

  /// Parses a webhook body after the caller has verified its signature.
  /// Throws [FormatException] if the payload is invalid.
  factory WebhookEvent.parseUnverified(String payload) {
    final json = jsonDecode(payload);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Expected a webhook event object');
    }
    try {
      return WebhookEvent.fromJson(json);
    } on TypeError {
      throw const FormatException('Invalid webhook event fields');
    }
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'type': type,
    'id': id,
    'created_at': createdAt.toUtc().toIso8601String(),
    'data': data.toJson(),
  };

  /// Creates a copy with replaced values.
  WebhookEvent copyWith({
    String? type,
    String? id,
    BetaTimestamp? createdAt,
    WebhookEventData? data,
  }) {
    return WebhookEvent(
      type: type ?? this.type,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      data: data ?? this.data,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookEvent &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          id == other.id &&
          createdAt == other.createdAt &&
          data == other.data;

  @override
  int get hashCode => Object.hash(type, id, createdAt, data);

  @override
  String toString() =>
      'WebhookEvent(type: $type, id: $id, createdAt: $createdAt, data: $data)';
}

/// Payload data for a [WebhookEvent], discriminated by `type`.
///
/// Variants:
/// - [WebhookSessionArchivedEventData] — `session.archived`.
/// - [WebhookSessionBudgetReachedEventData] — `session.budget_reached`.
/// - [WebhookSessionCreatedEventData] — `session.created`.
/// - [WebhookSessionDeletedEventData] — `session.deleted`.
/// - [WebhookSessionIdledEventData] — `session.idled`.
/// - [WebhookSessionOutcomeEvaluationEndedEventData] — `session.outcome_evaluation_ended`.
/// - [WebhookSessionPendingEventData] — `session.pending`.
/// - [WebhookSessionRequiresActionEventData] — `session.requires_action`.
/// - [WebhookSessionRunningEventData] — `session.running`.
/// - [WebhookSessionStatusIdledEventData] — `session.status_idled`.
/// - [WebhookSessionStatusRescheduledEventData] — `session.status_rescheduled`.
/// - [WebhookSessionStatusRunStartedEventData] — `session.status_run_started`.
/// - [WebhookSessionStatusTerminatedEventData] — `session.status_terminated`.
/// - [WebhookSessionThreadCreatedEventData] — `session.thread_created`.
/// - [WebhookSessionThreadIdledEventData] — `session.thread_idled`.
/// - [WebhookSessionThreadTerminatedEventData] — `session.thread_terminated`.
/// - [WebhookSessionUpdatedEventData] — `session.updated`.
/// - [WebhookVaultCreatedEventData] — `vault.created`.
/// - [WebhookVaultArchivedEventData] — `vault.archived`.
/// - [WebhookVaultDeletedEventData] — `vault.deleted`.
/// - [WebhookVaultCredentialCreatedEventData] — `vault_credential.created`.
/// - [WebhookVaultCredentialArchivedEventData] — `vault_credential.archived`.
/// - [WebhookVaultCredentialDeletedEventData] — `vault_credential.deleted`.
/// - [WebhookVaultCredentialRefreshFailedEventData] — `vault_credential.refresh_failed`.
/// - [WebhookAgentCreatedEventData] — `agent.created`.
/// - [WebhookAgentUpdatedEventData] — `agent.updated`.
/// - [WebhookAgentDeletedEventData] — `agent.deleted`.
/// - [WebhookAgentArchivedEventData] — `agent.archived`.
/// - [WebhookDeploymentCreatedEventData] — `deployment.created`.
/// - [WebhookDeploymentUpdatedEventData] — `deployment.updated`.
/// - [WebhookDeploymentDeletedEventData] — `deployment.deleted`.
/// - [WebhookDeploymentArchivedEventData] — `deployment.archived`.
/// - [WebhookDeploymentPausedEventData] — `deployment.paused`.
/// - [WebhookDeploymentUnpausedEventData] — `deployment.unpaused`.
/// - [WebhookDeploymentRunStartedEventData] — `deployment_run.started`.
/// - [WebhookDeploymentRunSucceededEventData] — `deployment_run.succeeded`.
/// - [WebhookDeploymentRunFailedEventData] — `deployment_run.failed`.
/// - [WebhookEnvironmentArchivedEventData] — `environment.archived`.
/// - [WebhookEnvironmentCreatedEventData] — `environment.created`.
/// - [WebhookEnvironmentDeletedEventData] — `environment.deleted`.
/// - [WebhookEnvironmentUpdatedEventData] — `environment.updated`.
/// - [WebhookMemoryStoreArchivedEventData] — `memory_store.archived`.
/// - [WebhookMemoryStoreCreatedEventData] — `memory_store.created`.
/// - [WebhookMemoryStoreDeletedEventData] — `memory_store.deleted`.
/// - [WebhookExternalResourceEventData] — key or storage failure and recovery.
/// - [WebhookUserProfileEventData] — user-profile enforcement and program events.
/// - [UnknownWebhookEventData] — unrecognized event-data type, for forward
///   compatibility.
sealed class WebhookEventData {
  const WebhookEventData();

  /// Creates a [WebhookEventData] from JSON.
  ///
  /// Dispatches on the `type` discriminator; unrecognized values fall back to
  /// [UnknownWebhookEventData].
  factory WebhookEventData.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type is! String || type.trim().isEmpty) {
      throw const FormatException('Expected a webhook data type');
    }
    return switch (type) {
      'session.archived' => WebhookSessionArchivedEventData.fromJson(json),
      'session.budget_reached' => WebhookSessionBudgetReachedEventData.fromJson(
        json,
      ),
      'session.created' => WebhookSessionCreatedEventData.fromJson(json),
      'session.deleted' => WebhookSessionDeletedEventData.fromJson(json),
      'session.idled' => WebhookSessionIdledEventData.fromJson(json),
      'session.outcome_evaluation_ended' =>
        WebhookSessionOutcomeEvaluationEndedEventData.fromJson(json),
      'session.pending' => WebhookSessionPendingEventData.fromJson(json),
      'session.requires_action' =>
        WebhookSessionRequiresActionEventData.fromJson(json),
      'session.running' => WebhookSessionRunningEventData.fromJson(json),
      'session.status_idled' => WebhookSessionStatusIdledEventData.fromJson(
        json,
      ),
      'session.status_rescheduled' =>
        WebhookSessionStatusRescheduledEventData.fromJson(json),
      'session.status_run_started' =>
        WebhookSessionStatusRunStartedEventData.fromJson(json),
      'session.status_terminated' =>
        WebhookSessionStatusTerminatedEventData.fromJson(json),
      'session.thread_created' => WebhookSessionThreadCreatedEventData.fromJson(
        json,
      ),
      'session.thread_idled' => WebhookSessionThreadIdledEventData.fromJson(
        json,
      ),
      'session.thread_terminated' =>
        WebhookSessionThreadTerminatedEventData.fromJson(json),
      'session.updated' => WebhookSessionUpdatedEventData.fromJson(json),
      'vault.created' => WebhookVaultCreatedEventData.fromJson(json),
      'vault.archived' => WebhookVaultArchivedEventData.fromJson(json),
      'vault.deleted' => WebhookVaultDeletedEventData.fromJson(json),
      'vault_credential.created' =>
        WebhookVaultCredentialCreatedEventData.fromJson(json),
      'vault_credential.archived' =>
        WebhookVaultCredentialArchivedEventData.fromJson(json),
      'vault_credential.deleted' =>
        WebhookVaultCredentialDeletedEventData.fromJson(json),
      'vault_credential.refresh_failed' =>
        WebhookVaultCredentialRefreshFailedEventData.fromJson(json),
      'agent.created' => WebhookAgentCreatedEventData.fromJson(json),
      'agent.updated' => WebhookAgentUpdatedEventData.fromJson(json),
      'agent.deleted' => WebhookAgentDeletedEventData.fromJson(json),
      'agent.archived' => WebhookAgentArchivedEventData.fromJson(json),
      'deployment.created' => WebhookDeploymentCreatedEventData.fromJson(json),
      'deployment.updated' => WebhookDeploymentUpdatedEventData.fromJson(json),
      'deployment.deleted' => WebhookDeploymentDeletedEventData.fromJson(json),
      'deployment.archived' => WebhookDeploymentArchivedEventData.fromJson(
        json,
      ),
      'deployment.paused' => WebhookDeploymentPausedEventData.fromJson(json),
      'deployment.unpaused' => WebhookDeploymentUnpausedEventData.fromJson(
        json,
      ),
      'deployment_run.started' => WebhookDeploymentRunStartedEventData.fromJson(
        json,
      ),
      'deployment_run.succeeded' =>
        WebhookDeploymentRunSucceededEventData.fromJson(json),
      'deployment_run.failed' => WebhookDeploymentRunFailedEventData.fromJson(
        json,
      ),
      'environment.archived' => WebhookEnvironmentArchivedEventData.fromJson(
        json,
      ),
      'environment.created' => WebhookEnvironmentCreatedEventData.fromJson(
        json,
      ),
      'environment.deleted' => WebhookEnvironmentDeletedEventData.fromJson(
        json,
      ),
      'environment.updated' => WebhookEnvironmentUpdatedEventData.fromJson(
        json,
      ),
      'memory_store.archived' => WebhookMemoryStoreArchivedEventData.fromJson(
        json,
      ),
      'memory_store.created' => WebhookMemoryStoreCreatedEventData.fromJson(
        json,
      ),
      'memory_store.deleted' => WebhookMemoryStoreDeletedEventData.fromJson(
        json,
      ),
      'external_key.failed' ||
      'external_key.recovered' ||
      'external_storage.failed' ||
      'external_storage.recovered' => WebhookExternalResourceEventData.fromJson(
        json,
      ),
      'user_profile.enforcement_action_opened' ||
      'user_profile.enforcement_action_resolved' ||
      'user_profile.program_status_updated' =>
        WebhookUserProfileEventData.fromJson(json),
      _ => UnknownWebhookEventData(rawJson: json),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Webhook event data signalling a session was archived.
@immutable
class WebhookSessionArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'session.archived'.
  String get type => 'session.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionArchivedEventData].
  const WebhookSessionArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionArchivedEventData] from JSON.
  factory WebhookSessionArchivedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.archived') {
      throw const FormatException('Expected session.archived webhook data');
    }
    return WebhookSessionArchivedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session's tracked list cost reached its
/// budget.
@immutable
class WebhookSessionBudgetReachedEventData extends WebhookEventData {
  /// The event-data type, always 'session.budget_reached'.
  String get type => 'session.budget_reached';

  /// ID of the session that triggered the event.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionBudgetReachedEventData].
  const WebhookSessionBudgetReachedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionBudgetReachedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionBudgetReachedEventData] from JSON.
  factory WebhookSessionBudgetReachedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.budget_reached') {
      throw const FormatException(
        'Expected session.budget_reached webhook data',
      );
    }
    return WebhookSessionBudgetReachedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionBudgetReachedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionBudgetReachedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionBudgetReachedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionBudgetReachedEventData(id: $id, '
      'organizationId: $organizationId, workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session was created.
@immutable
class WebhookSessionCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'session.created'.
  String get type => 'session.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionCreatedEventData].
  const WebhookSessionCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionCreatedEventData] from JSON.
  factory WebhookSessionCreatedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.created') {
      throw const FormatException('Expected session.created webhook data');
    }
    return WebhookSessionCreatedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session was updated.
@immutable
class WebhookSessionUpdatedEventData extends WebhookEventData {
  /// The event-data type, always 'session.updated'.
  String get type => 'session.updated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionUpdatedEventData].
  const WebhookSessionUpdatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionUpdatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionUpdatedEventData] from JSON.
  factory WebhookSessionUpdatedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.updated') {
      throw const FormatException('Expected session.updated webhook data');
    }
    return WebhookSessionUpdatedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionUpdatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionUpdatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionUpdatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionUpdatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session was deleted.
@immutable
class WebhookSessionDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'session.deleted'.
  String get type => 'session.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionDeletedEventData].
  const WebhookSessionDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionDeletedEventData] from JSON.
  factory WebhookSessionDeletedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.deleted') {
      throw const FormatException('Expected session.deleted webhook data');
    }
    return WebhookSessionDeletedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session went idle.
@immutable
class WebhookSessionIdledEventData extends WebhookEventData {
  /// The event-data type, always 'session.idled'.
  String get type => 'session.idled';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionIdledEventData].
  const WebhookSessionIdledEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionIdledEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionIdledEventData] from JSON.
  factory WebhookSessionIdledEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.idled') {
      throw const FormatException('Expected session.idled webhook data');
    }
    return WebhookSessionIdledEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionIdledEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionIdledEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionIdledEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionIdledEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an outcome evaluation finished for a session.
@immutable
class WebhookSessionOutcomeEvaluationEndedEventData extends WebhookEventData {
  /// The event-data type, always 'session.outcome_evaluation_ended'.
  String get type => 'session.outcome_evaluation_ended';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionOutcomeEvaluationEndedEventData].
  const WebhookSessionOutcomeEvaluationEndedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionOutcomeEvaluationEndedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionOutcomeEvaluationEndedEventData] from JSON.
  factory WebhookSessionOutcomeEvaluationEndedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.outcome_evaluation_ended') {
      throw const FormatException(
        'Expected session.outcome_evaluation_ended webhook data',
      );
    }
    return WebhookSessionOutcomeEvaluationEndedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionOutcomeEvaluationEndedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionOutcomeEvaluationEndedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionOutcomeEvaluationEndedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionOutcomeEvaluationEndedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session became pending.
@immutable
class WebhookSessionPendingEventData extends WebhookEventData {
  /// The event-data type, always 'session.pending'.
  String get type => 'session.pending';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionPendingEventData].
  const WebhookSessionPendingEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionPendingEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionPendingEventData] from JSON.
  factory WebhookSessionPendingEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.pending') {
      throw const FormatException('Expected session.pending webhook data');
    }
    return WebhookSessionPendingEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionPendingEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionPendingEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionPendingEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionPendingEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session requires action.
@immutable
class WebhookSessionRequiresActionEventData extends WebhookEventData {
  /// The event-data type, always 'session.requires_action'.
  String get type => 'session.requires_action';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionRequiresActionEventData].
  const WebhookSessionRequiresActionEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionRequiresActionEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionRequiresActionEventData] from JSON.
  factory WebhookSessionRequiresActionEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.requires_action') {
      throw const FormatException(
        'Expected session.requires_action webhook data',
      );
    }
    return WebhookSessionRequiresActionEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionRequiresActionEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionRequiresActionEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionRequiresActionEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionRequiresActionEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session started running.
@immutable
class WebhookSessionRunningEventData extends WebhookEventData {
  /// The event-data type, always 'session.running'.
  String get type => 'session.running';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionRunningEventData].
  const WebhookSessionRunningEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionRunningEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionRunningEventData] from JSON.
  factory WebhookSessionRunningEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'session.running') {
      throw const FormatException('Expected session.running webhook data');
    }
    return WebhookSessionRunningEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionRunningEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionRunningEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionRunningEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionRunningEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session run status changed to idled.
@immutable
class WebhookSessionStatusIdledEventData extends WebhookEventData {
  /// The event-data type, always 'session.status_idled'.
  String get type => 'session.status_idled';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionStatusIdledEventData].
  const WebhookSessionStatusIdledEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionStatusIdledEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionStatusIdledEventData] from JSON.
  factory WebhookSessionStatusIdledEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.status_idled') {
      throw const FormatException('Expected session.status_idled webhook data');
    }
    return WebhookSessionStatusIdledEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionStatusIdledEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionStatusIdledEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionStatusIdledEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionStatusIdledEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session run status changed to rescheduled.
@immutable
class WebhookSessionStatusRescheduledEventData extends WebhookEventData {
  /// The event-data type, always 'session.status_rescheduled'.
  String get type => 'session.status_rescheduled';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionStatusRescheduledEventData].
  const WebhookSessionStatusRescheduledEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionStatusRescheduledEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionStatusRescheduledEventData] from JSON.
  factory WebhookSessionStatusRescheduledEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.status_rescheduled') {
      throw const FormatException(
        'Expected session.status_rescheduled webhook data',
      );
    }
    return WebhookSessionStatusRescheduledEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionStatusRescheduledEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionStatusRescheduledEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionStatusRescheduledEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionStatusRescheduledEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session run status changed to run-started.
@immutable
class WebhookSessionStatusRunStartedEventData extends WebhookEventData {
  /// The event-data type, always 'session.status_run_started'.
  String get type => 'session.status_run_started';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionStatusRunStartedEventData].
  const WebhookSessionStatusRunStartedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionStatusRunStartedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionStatusRunStartedEventData] from JSON.
  factory WebhookSessionStatusRunStartedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.status_run_started') {
      throw const FormatException(
        'Expected session.status_run_started webhook data',
      );
    }
    return WebhookSessionStatusRunStartedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionStatusRunStartedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionStatusRunStartedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionStatusRunStartedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionStatusRunStartedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session run status changed to terminated.
@immutable
class WebhookSessionStatusTerminatedEventData extends WebhookEventData {
  /// The event-data type, always 'session.status_terminated'.
  String get type => 'session.status_terminated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookSessionStatusTerminatedEventData].
  const WebhookSessionStatusTerminatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionStatusTerminatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookSessionStatusTerminatedEventData] from JSON.
  factory WebhookSessionStatusTerminatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.status_terminated') {
      throw const FormatException(
        'Expected session.status_terminated webhook data',
      );
    }
    return WebhookSessionStatusTerminatedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionStatusTerminatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookSessionStatusTerminatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionStatusTerminatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookSessionStatusTerminatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a session thread was created.
@immutable
class WebhookSessionThreadCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'session.thread_created'.
  String get type => 'session.thread_created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the session thread this event refers to.
  final String sessionThreadId;

  /// Creates a [WebhookSessionThreadCreatedEventData].
  const WebhookSessionThreadCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionThreadCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  });

  /// Creates a [WebhookSessionThreadCreatedEventData] from JSON.
  factory WebhookSessionThreadCreatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.thread_created') {
      throw const FormatException(
        'Expected session.thread_created webhook data',
      );
    }
    return WebhookSessionThreadCreatedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      sessionThreadId: json['session_thread_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'session_thread_id': sessionThreadId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionThreadCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? sessionThreadId,
  }) {
    return WebhookSessionThreadCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      sessionThreadId: sessionThreadId ?? this.sessionThreadId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionThreadCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          sessionThreadId == other.sessionThreadId;

  @override
  int get hashCode =>
      Object.hash(id, organizationId, workspaceId, sessionThreadId);

  @override
  String toString() =>
      'WebhookSessionThreadCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, sessionThreadId: $sessionThreadId)';
}

/// Webhook event data signalling a session thread went idle.
@immutable
class WebhookSessionThreadIdledEventData extends WebhookEventData {
  /// The event-data type, always 'session.thread_idled'.
  String get type => 'session.thread_idled';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the session thread this event refers to.
  final String sessionThreadId;

  /// Creates a [WebhookSessionThreadIdledEventData].
  const WebhookSessionThreadIdledEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionThreadIdledEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  });

  /// Creates a [WebhookSessionThreadIdledEventData] from JSON.
  factory WebhookSessionThreadIdledEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.thread_idled') {
      throw const FormatException('Expected session.thread_idled webhook data');
    }
    return WebhookSessionThreadIdledEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      sessionThreadId: json['session_thread_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'session_thread_id': sessionThreadId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionThreadIdledEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? sessionThreadId,
  }) {
    return WebhookSessionThreadIdledEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      sessionThreadId: sessionThreadId ?? this.sessionThreadId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionThreadIdledEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          sessionThreadId == other.sessionThreadId;

  @override
  int get hashCode =>
      Object.hash(id, organizationId, workspaceId, sessionThreadId);

  @override
  String toString() =>
      'WebhookSessionThreadIdledEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, sessionThreadId: $sessionThreadId)';
}

/// Webhook event data signalling a session thread was terminated.
@immutable
class WebhookSessionThreadTerminatedEventData extends WebhookEventData {
  /// The event-data type, always 'session.thread_terminated'.
  String get type => 'session.thread_terminated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get sessionId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the session thread this event refers to.
  final String sessionThreadId;

  /// Creates a [WebhookSessionThreadTerminatedEventData].
  const WebhookSessionThreadTerminatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  }) : _keys = _EventKeys.legacy;

  const WebhookSessionThreadTerminatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.sessionThreadId,
  });

  /// Creates a [WebhookSessionThreadTerminatedEventData] from JSON.
  factory WebhookSessionThreadTerminatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.thread_terminated') {
      throw const FormatException(
        'Expected session.thread_terminated webhook data',
      );
    }
    return WebhookSessionThreadTerminatedEventData._(
      _EventKeys.read(json, 'session_id'),
      id: _resourceId(json, 'session_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      sessionThreadId: json['session_thread_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('session_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'session_thread_id': sessionThreadId,
  };

  /// Creates a copy with replaced values.
  WebhookSessionThreadTerminatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? sessionThreadId,
  }) {
    return WebhookSessionThreadTerminatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      sessionThreadId: sessionThreadId ?? this.sessionThreadId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookSessionThreadTerminatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          sessionThreadId == other.sessionThreadId;

  @override
  int get hashCode =>
      Object.hash(id, organizationId, workspaceId, sessionThreadId);

  @override
  String toString() =>
      'WebhookSessionThreadTerminatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, sessionThreadId: $sessionThreadId)';
}

/// Webhook event data signalling a vault was created.
@immutable
class WebhookVaultCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'vault.created'.
  String get type => 'vault.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookVaultCreatedEventData].
  const WebhookVaultCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookVaultCreatedEventData] from JSON.
  factory WebhookVaultCreatedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'vault.created') {
      throw const FormatException('Expected vault.created webhook data');
    }
    return WebhookVaultCreatedEventData._(
      _EventKeys.read(json, 'vault_id'),
      id: _resourceId(json, 'vault_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookVaultCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookVaultCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a vault was archived.
@immutable
class WebhookVaultArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'vault.archived'.
  String get type => 'vault.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookVaultArchivedEventData].
  const WebhookVaultArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookVaultArchivedEventData] from JSON.
  factory WebhookVaultArchivedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'vault.archived') {
      throw const FormatException('Expected vault.archived webhook data');
    }
    return WebhookVaultArchivedEventData._(
      _EventKeys.read(json, 'vault_id'),
      id: _resourceId(json, 'vault_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookVaultArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookVaultArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a vault was deleted.
@immutable
class WebhookVaultDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'vault.deleted'.
  String get type => 'vault.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookVaultDeletedEventData].
  const WebhookVaultDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookVaultDeletedEventData] from JSON.
  factory WebhookVaultDeletedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'vault.deleted') {
      throw const FormatException('Expected vault.deleted webhook data');
    }
    return WebhookVaultDeletedEventData._(
      _EventKeys.read(json, 'vault_id'),
      id: _resourceId(json, 'vault_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookVaultDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookVaultDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a vault credential was created.
@immutable
class WebhookVaultCredentialCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'vault_credential.created'.
  String get type => 'vault_credential.created';

  /// ID of the credential this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultCredentialId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the vault the credential belongs to.
  final String vaultId;

  /// Creates a [WebhookVaultCredentialCreatedEventData].
  const WebhookVaultCredentialCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultCredentialCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  });

  /// Creates a [WebhookVaultCredentialCreatedEventData] from JSON.
  factory WebhookVaultCredentialCreatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'vault_credential.created') {
      throw const FormatException(
        'Expected vault_credential.created webhook data',
      );
    }
    return WebhookVaultCredentialCreatedEventData._(
      _EventKeys.read(json, 'vault_credential_id'),
      id: _resourceId(json, 'vault_credential_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      vaultId: json['vault_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_credential_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'vault_id': vaultId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultCredentialCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? vaultId,
  }) {
    return WebhookVaultCredentialCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      vaultId: vaultId ?? this.vaultId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultCredentialCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          vaultId == other.vaultId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId, vaultId);

  @override
  String toString() =>
      'WebhookVaultCredentialCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, vaultId: $vaultId)';
}

/// Webhook event data signalling a vault credential was archived.
@immutable
class WebhookVaultCredentialArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'vault_credential.archived'.
  String get type => 'vault_credential.archived';

  /// ID of the credential this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultCredentialId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the vault the credential belongs to.
  final String vaultId;

  /// Creates a [WebhookVaultCredentialArchivedEventData].
  const WebhookVaultCredentialArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultCredentialArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  });

  /// Creates a [WebhookVaultCredentialArchivedEventData] from JSON.
  factory WebhookVaultCredentialArchivedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'vault_credential.archived') {
      throw const FormatException(
        'Expected vault_credential.archived webhook data',
      );
    }
    return WebhookVaultCredentialArchivedEventData._(
      _EventKeys.read(json, 'vault_credential_id'),
      id: _resourceId(json, 'vault_credential_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      vaultId: json['vault_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_credential_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'vault_id': vaultId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultCredentialArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? vaultId,
  }) {
    return WebhookVaultCredentialArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      vaultId: vaultId ?? this.vaultId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultCredentialArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          vaultId == other.vaultId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId, vaultId);

  @override
  String toString() =>
      'WebhookVaultCredentialArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, vaultId: $vaultId)';
}

/// Webhook event data signalling a vault credential was deleted.
@immutable
class WebhookVaultCredentialDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'vault_credential.deleted'.
  String get type => 'vault_credential.deleted';

  /// ID of the credential this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultCredentialId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the vault the credential belongs to.
  final String vaultId;

  /// Creates a [WebhookVaultCredentialDeletedEventData].
  const WebhookVaultCredentialDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultCredentialDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  });

  /// Creates a [WebhookVaultCredentialDeletedEventData] from JSON.
  factory WebhookVaultCredentialDeletedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'vault_credential.deleted') {
      throw const FormatException(
        'Expected vault_credential.deleted webhook data',
      );
    }
    return WebhookVaultCredentialDeletedEventData._(
      _EventKeys.read(json, 'vault_credential_id'),
      id: _resourceId(json, 'vault_credential_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      vaultId: json['vault_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_credential_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'vault_id': vaultId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultCredentialDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? vaultId,
  }) {
    return WebhookVaultCredentialDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      vaultId: vaultId ?? this.vaultId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultCredentialDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          vaultId == other.vaultId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId, vaultId);

  @override
  String toString() =>
      'WebhookVaultCredentialDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, vaultId: $vaultId)';
}

/// Webhook event data signalling a vault credential refresh failed.
@immutable
class WebhookVaultCredentialRefreshFailedEventData extends WebhookEventData {
  /// The event-data type, always 'vault_credential.refresh_failed'.
  String get type => 'vault_credential.refresh_failed';

  /// ID of the credential this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get vaultCredentialId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// ID of the vault the credential belongs to.
  final String vaultId;

  /// Creates a [WebhookVaultCredentialRefreshFailedEventData].
  const WebhookVaultCredentialRefreshFailedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  }) : _keys = _EventKeys.legacy;

  const WebhookVaultCredentialRefreshFailedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
    required this.vaultId,
  });

  /// Creates a [WebhookVaultCredentialRefreshFailedEventData] from JSON.
  factory WebhookVaultCredentialRefreshFailedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'vault_credential.refresh_failed') {
      throw const FormatException(
        'Expected vault_credential.refresh_failed webhook data',
      );
    }
    return WebhookVaultCredentialRefreshFailedEventData._(
      _EventKeys.read(json, 'vault_credential_id'),
      id: _resourceId(json, 'vault_credential_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
      vaultId: json['vault_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('vault_credential_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
    'vault_id': vaultId,
  };

  /// Creates a copy with replaced values.
  WebhookVaultCredentialRefreshFailedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
    String? vaultId,
  }) {
    return WebhookVaultCredentialRefreshFailedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
      vaultId: vaultId ?? this.vaultId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookVaultCredentialRefreshFailedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId &&
          vaultId == other.vaultId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId, vaultId);

  @override
  String toString() =>
      'WebhookVaultCredentialRefreshFailedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId, vaultId: $vaultId)';
}

/// Webhook event data signalling an agent was created.
@immutable
class WebhookAgentCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'agent.created'.
  String get type => 'agent.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get agentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookAgentCreatedEventData].
  const WebhookAgentCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookAgentCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookAgentCreatedEventData] from JSON.
  factory WebhookAgentCreatedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'agent.created') {
      throw const FormatException('Expected agent.created webhook data');
    }
    return WebhookAgentCreatedEventData._(
      _EventKeys.read(json, 'agent_id'),
      id: _resourceId(json, 'agent_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('agent_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookAgentCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookAgentCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookAgentCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookAgentCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an agent was updated.
@immutable
class WebhookAgentUpdatedEventData extends WebhookEventData {
  /// The event-data type, always 'agent.updated'.
  String get type => 'agent.updated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get agentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookAgentUpdatedEventData].
  const WebhookAgentUpdatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookAgentUpdatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookAgentUpdatedEventData] from JSON.
  factory WebhookAgentUpdatedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'agent.updated') {
      throw const FormatException('Expected agent.updated webhook data');
    }
    return WebhookAgentUpdatedEventData._(
      _EventKeys.read(json, 'agent_id'),
      id: _resourceId(json, 'agent_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('agent_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookAgentUpdatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookAgentUpdatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookAgentUpdatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookAgentUpdatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an agent was deleted.
@immutable
class WebhookAgentDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'agent.deleted'.
  String get type => 'agent.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get agentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookAgentDeletedEventData].
  const WebhookAgentDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookAgentDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookAgentDeletedEventData] from JSON.
  factory WebhookAgentDeletedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'agent.deleted') {
      throw const FormatException('Expected agent.deleted webhook data');
    }
    return WebhookAgentDeletedEventData._(
      _EventKeys.read(json, 'agent_id'),
      id: _resourceId(json, 'agent_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('agent_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookAgentDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookAgentDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookAgentDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookAgentDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an agent was archived.
@immutable
class WebhookAgentArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'agent.archived'.
  String get type => 'agent.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get agentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookAgentArchivedEventData].
  const WebhookAgentArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookAgentArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookAgentArchivedEventData] from JSON.
  factory WebhookAgentArchivedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'agent.archived') {
      throw const FormatException('Expected agent.archived webhook data');
    }
    return WebhookAgentArchivedEventData._(
      _EventKeys.read(json, 'agent_id'),
      id: _resourceId(json, 'agent_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('agent_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookAgentArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookAgentArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookAgentArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookAgentArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was created.
@immutable
class WebhookDeploymentCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.created'.
  String get type => 'deployment.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentCreatedEventData].
  const WebhookDeploymentCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentCreatedEventData] from JSON.
  factory WebhookDeploymentCreatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment.created') {
      throw const FormatException('Expected deployment.created webhook data');
    }
    return WebhookDeploymentCreatedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was updated.
@immutable
class WebhookDeploymentUpdatedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.updated'.
  String get type => 'deployment.updated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentUpdatedEventData].
  const WebhookDeploymentUpdatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentUpdatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentUpdatedEventData] from JSON.
  factory WebhookDeploymentUpdatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment.updated') {
      throw const FormatException('Expected deployment.updated webhook data');
    }
    return WebhookDeploymentUpdatedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentUpdatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentUpdatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentUpdatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentUpdatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was deleted.
@immutable
class WebhookDeploymentDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.deleted'.
  String get type => 'deployment.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentDeletedEventData].
  const WebhookDeploymentDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentDeletedEventData] from JSON.
  factory WebhookDeploymentDeletedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment.deleted') {
      throw const FormatException('Expected deployment.deleted webhook data');
    }
    return WebhookDeploymentDeletedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was archived.
@immutable
class WebhookDeploymentArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.archived'.
  String get type => 'deployment.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentArchivedEventData].
  const WebhookDeploymentArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentArchivedEventData] from JSON.
  factory WebhookDeploymentArchivedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment.archived') {
      throw const FormatException('Expected deployment.archived webhook data');
    }
    return WebhookDeploymentArchivedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was paused.
@immutable
class WebhookDeploymentPausedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.paused'.
  String get type => 'deployment.paused';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentPausedEventData].
  const WebhookDeploymentPausedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentPausedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentPausedEventData] from JSON.
  factory WebhookDeploymentPausedEventData.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'deployment.paused') {
      throw const FormatException('Expected deployment.paused webhook data');
    }
    return WebhookDeploymentPausedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentPausedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentPausedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentPausedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentPausedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment was unpaused.
@immutable
class WebhookDeploymentUnpausedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment.unpaused'.
  String get type => 'deployment.unpaused';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentUnpausedEventData].
  const WebhookDeploymentUnpausedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentUnpausedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentUnpausedEventData] from JSON.
  factory WebhookDeploymentUnpausedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment.unpaused') {
      throw const FormatException('Expected deployment.unpaused webhook data');
    }
    return WebhookDeploymentUnpausedEventData._(
      _EventKeys.read(json, 'deployment_id'),
      id: _resourceId(json, 'deployment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentUnpausedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentUnpausedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentUnpausedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentUnpausedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment run started.
@immutable
class WebhookDeploymentRunStartedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment_run.started'.
  String get type => 'deployment_run.started';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentRunId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentRunStartedEventData].
  const WebhookDeploymentRunStartedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentRunStartedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentRunStartedEventData] from JSON.
  factory WebhookDeploymentRunStartedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment_run.started') {
      throw const FormatException(
        'Expected deployment_run.started webhook data',
      );
    }
    return WebhookDeploymentRunStartedEventData._(
      _EventKeys.read(json, 'deployment_run_id'),
      id: _resourceId(json, 'deployment_run_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_run_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentRunStartedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentRunStartedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentRunStartedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentRunStartedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment run succeeded.
@immutable
class WebhookDeploymentRunSucceededEventData extends WebhookEventData {
  /// The event-data type, always 'deployment_run.succeeded'.
  String get type => 'deployment_run.succeeded';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentRunId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentRunSucceededEventData].
  const WebhookDeploymentRunSucceededEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentRunSucceededEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentRunSucceededEventData] from JSON.
  factory WebhookDeploymentRunSucceededEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment_run.succeeded') {
      throw const FormatException(
        'Expected deployment_run.succeeded webhook data',
      );
    }
    return WebhookDeploymentRunSucceededEventData._(
      _EventKeys.read(json, 'deployment_run_id'),
      id: _resourceId(json, 'deployment_run_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_run_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentRunSucceededEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentRunSucceededEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentRunSucceededEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentRunSucceededEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a deployment run failed.
@immutable
class WebhookDeploymentRunFailedEventData extends WebhookEventData {
  /// The event-data type, always 'deployment_run.failed'.
  String get type => 'deployment_run.failed';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get deploymentRunId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookDeploymentRunFailedEventData].
  const WebhookDeploymentRunFailedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookDeploymentRunFailedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookDeploymentRunFailedEventData] from JSON.
  factory WebhookDeploymentRunFailedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'deployment_run.failed') {
      throw const FormatException(
        'Expected deployment_run.failed webhook data',
      );
    }
    return WebhookDeploymentRunFailedEventData._(
      _EventKeys.read(json, 'deployment_run_id'),
      id: _resourceId(json, 'deployment_run_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('deployment_run_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookDeploymentRunFailedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookDeploymentRunFailedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookDeploymentRunFailedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookDeploymentRunFailedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an environment was archived.
@immutable
class WebhookEnvironmentArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'environment.archived'.
  String get type => 'environment.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get environmentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookEnvironmentArchivedEventData].
  const WebhookEnvironmentArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookEnvironmentArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookEnvironmentArchivedEventData] from JSON.
  factory WebhookEnvironmentArchivedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'environment.archived') {
      throw const FormatException('Expected environment.archived webhook data');
    }
    return WebhookEnvironmentArchivedEventData._(
      _EventKeys.read(json, 'environment_id'),
      id: _resourceId(json, 'environment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('environment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookEnvironmentArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookEnvironmentArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookEnvironmentArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookEnvironmentArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an environment was created.
@immutable
class WebhookEnvironmentCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'environment.created'.
  String get type => 'environment.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get environmentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookEnvironmentCreatedEventData].
  const WebhookEnvironmentCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookEnvironmentCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookEnvironmentCreatedEventData] from JSON.
  factory WebhookEnvironmentCreatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'environment.created') {
      throw const FormatException('Expected environment.created webhook data');
    }
    return WebhookEnvironmentCreatedEventData._(
      _EventKeys.read(json, 'environment_id'),
      id: _resourceId(json, 'environment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('environment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookEnvironmentCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookEnvironmentCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookEnvironmentCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookEnvironmentCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an environment was deleted.
@immutable
class WebhookEnvironmentDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'environment.deleted'.
  String get type => 'environment.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get environmentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookEnvironmentDeletedEventData].
  const WebhookEnvironmentDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookEnvironmentDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookEnvironmentDeletedEventData] from JSON.
  factory WebhookEnvironmentDeletedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'environment.deleted') {
      throw const FormatException('Expected environment.deleted webhook data');
    }
    return WebhookEnvironmentDeletedEventData._(
      _EventKeys.read(json, 'environment_id'),
      id: _resourceId(json, 'environment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('environment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookEnvironmentDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookEnvironmentDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookEnvironmentDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookEnvironmentDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling an environment was updated.
@immutable
class WebhookEnvironmentUpdatedEventData extends WebhookEventData {
  /// The event-data type, always 'environment.updated'.
  String get type => 'environment.updated';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get environmentId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookEnvironmentUpdatedEventData].
  const WebhookEnvironmentUpdatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookEnvironmentUpdatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookEnvironmentUpdatedEventData] from JSON.
  factory WebhookEnvironmentUpdatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'environment.updated') {
      throw const FormatException('Expected environment.updated webhook data');
    }
    return WebhookEnvironmentUpdatedEventData._(
      _EventKeys.read(json, 'environment_id'),
      id: _resourceId(json, 'environment_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('environment_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookEnvironmentUpdatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookEnvironmentUpdatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookEnvironmentUpdatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookEnvironmentUpdatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a memory store was archived.
@immutable
class WebhookMemoryStoreArchivedEventData extends WebhookEventData {
  /// The event-data type, always 'memory_store.archived'.
  String get type => 'memory_store.archived';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get memoryStoreId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookMemoryStoreArchivedEventData].
  const WebhookMemoryStoreArchivedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookMemoryStoreArchivedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookMemoryStoreArchivedEventData] from JSON.
  factory WebhookMemoryStoreArchivedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'memory_store.archived') {
      throw const FormatException(
        'Expected memory_store.archived webhook data',
      );
    }
    return WebhookMemoryStoreArchivedEventData._(
      _EventKeys.read(json, 'memory_store_id'),
      id: _resourceId(json, 'memory_store_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('memory_store_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookMemoryStoreArchivedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookMemoryStoreArchivedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookMemoryStoreArchivedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookMemoryStoreArchivedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a memory store was created.
@immutable
class WebhookMemoryStoreCreatedEventData extends WebhookEventData {
  /// The event-data type, always 'memory_store.created'.
  String get type => 'memory_store.created';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get memoryStoreId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookMemoryStoreCreatedEventData].
  const WebhookMemoryStoreCreatedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookMemoryStoreCreatedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookMemoryStoreCreatedEventData] from JSON.
  factory WebhookMemoryStoreCreatedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'memory_store.created') {
      throw const FormatException('Expected memory_store.created webhook data');
    }
    return WebhookMemoryStoreCreatedEventData._(
      _EventKeys.read(json, 'memory_store_id'),
      id: _resourceId(json, 'memory_store_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('memory_store_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookMemoryStoreCreatedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookMemoryStoreCreatedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookMemoryStoreCreatedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookMemoryStoreCreatedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Webhook event data signalling a memory store was deleted.
@immutable
class WebhookMemoryStoreDeletedEventData extends WebhookEventData {
  /// The event-data type, always 'memory_store.deleted'.
  String get type => 'memory_store.deleted';

  /// ID of the resource this event concerns.
  final String id;

  /// ID of the affected resource, falling back to the historical `id`.
  String get memoryStoreId => id;

  final _EventKeys _keys;

  /// ID of the organization that owns the resource.
  final String organizationId;

  /// ID of the workspace that owns the resource.
  final String workspaceId;

  /// Creates a [WebhookMemoryStoreDeletedEventData].
  const WebhookMemoryStoreDeletedEventData({
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  }) : _keys = _EventKeys.legacy;

  const WebhookMemoryStoreDeletedEventData._(
    this._keys, {
    required this.id,
    required this.organizationId,
    required this.workspaceId,
  });

  /// Creates a [WebhookMemoryStoreDeletedEventData] from JSON.
  factory WebhookMemoryStoreDeletedEventData.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'memory_store.deleted') {
      throw const FormatException('Expected memory_store.deleted webhook data');
    }
    return WebhookMemoryStoreDeletedEventData._(
      _EventKeys.read(json, 'memory_store_id'),
      id: _resourceId(json, 'memory_store_id'),
      organizationId: json['organization_id'] as String,
      workspaceId: json['workspace_id'] as String,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode('memory_store_id', id),
    'organization_id': organizationId,
    'workspace_id': workspaceId,
  };

  /// Creates a copy with replaced values.
  WebhookMemoryStoreDeletedEventData copyWith({
    String? id,
    String? organizationId,
    String? workspaceId,
  }) {
    return WebhookMemoryStoreDeletedEventData._(
      _keys,
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      workspaceId: workspaceId ?? this.workspaceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WebhookMemoryStoreDeletedEventData &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          organizationId == other.organizationId &&
          workspaceId == other.workspaceId;

  @override
  int get hashCode => Object.hash(id, organizationId, workspaceId);

  @override
  String toString() =>
      'WebhookMemoryStoreDeletedEventData(id: $id, organizationId: $organizationId, '
      'workspaceId: $workspaceId)';
}

/// Organization webhook for an external key or storage failure or recovery.
@immutable
final class WebhookExternalResourceEventData extends WebhookEventData {
  const WebhookExternalResourceEventData._(
    this.event,
    this.id,
    this.organizationId,
    this._keys,
  );

  /// Reads a key or storage event, including historical ID-only examples.
  factory WebhookExternalResourceEventData.fromJson(Map<String, dynamic> json) {
    final event = OrganizationWebhookEventType.values.firstWhere(
      (event) =>
          event.value == json['type'] && event.value.startsWith('external_'),
      orElse: () =>
          throw const FormatException('Expected an external resource event'),
    );
    final key = _key(event);
    return WebhookExternalResourceEventData._(
      event,
      _resourceId(json, key),
      requiredOrganizationField<String>(
        json,
        'organization_id',
        'WebhookExternalResourceEventData',
      ),
      _EventKeys.read(json, key),
    );
  }

  /// The typed event name.
  final OrganizationWebhookEventType event;

  /// Wire discriminator.
  String get type => event.value;

  /// Affected resource ID, distinct from the event's delivery ID.
  final String id;

  /// Organization that owns the resource.
  final String organizationId;

  /// ID of the key for a key event.
  String? get externalKeyId => _key(event) == 'external_key_id' ? id : null;

  /// ID of the storage resource for a storage event.
  String? get externalStorageId =>
      _key(event) == 'external_storage_id' ? id : null;

  final _EventKeys _keys;
  static String _key(OrganizationWebhookEventType event) =>
      event.value.startsWith('external_key.')
      ? 'external_key_id'
      : 'external_storage_id';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    ..._keys.encode(_key(event), id),
    'organization_id': organizationId,
  };

  @override
  bool operator ==(Object other) =>
      other is WebhookExternalResourceEventData &&
      event == other.event &&
      id == other.id &&
      organizationId == other.organizationId;

  @override
  int get hashCode => Object.hash(event, id, organizationId);
}

/// Unrecognized webhook event-data type — preserves raw JSON for forward
/// compatibility.
@immutable
class UnknownWebhookEventData extends WebhookEventData {
  /// The raw JSON.
  final Map<String, dynamic> rawJson;

  /// Creates an [UnknownWebhookEventData].
  const UnknownWebhookEventData({required this.rawJson});

  @override
  Map<String, dynamic> toJson() => rawJson;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownWebhookEventData &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(rawJson, other.rawJson);

  @override
  int get hashCode => mapDeepHashCode(rawJson);

  @override
  String toString() => 'UnknownWebhookEventData(fields: ${rawJson.length})';
}
