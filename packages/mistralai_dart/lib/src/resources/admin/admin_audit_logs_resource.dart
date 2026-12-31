import '../../models/admin/admin_audit_logs.dart';
import 'admin_transport.dart';

/// Admin audit log retrieval.
class AdminAuditLogsResource {
  /// Creates the audit log resource.
  const AdminAuditLogsResource(this._transport);

  final AdminTransport _transport;

  /// Reads the deprecated v1 audit log. Time-based paging can miss or repeat
  /// records with identical timestamps. Filter by actor to narrow the range.
  @Deprecated(
    'Timestamp paging can skip or repeat events. Await v2 cursor support for exhaustive exports.',
  )
  Future<List<AdminAuditLog>> list({
    List<AdminAuditActorType>? actorType,
    List<AdminAuditEventType>? eventType,
    List<AdminAuditTargetType>? targetType,
    String? actorUserUuid,
    String? actorServiceAccountId,
    String? actorApiKeyId,
    AdminAuditLogSort? sort,
    String? after,
    String? before,
    int? limit,
  }) => _transport.list(
    'GET',
    '/v1/admin/audit-logs',
    AdminAuditLog.fromJson,
    query: {
      'actor_type': ?actorType?.map((value) => value.toJson()).toList(),
      'event_type': ?eventType?.map((value) => value.toJson()).toList(),
      'target_type': ?targetType?.map((value) => value.toJson()).toList(),
      'actor_user_uuid': ?actorUserUuid,
      'actor_service_account_id': ?actorServiceAccountId,
      'actor_api_key_id': ?actorApiKeyId,
      'sort': ?sort?.value,
      'after': ?after,
      'before': ?before,
      'limit': ?limit?.toString(),
    },
  );
}
