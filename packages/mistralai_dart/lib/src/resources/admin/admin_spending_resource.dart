import '../../models/admin/admin_spending.dart';
import 'admin_transport.dart';

/// Organization limits, tracked usage and monthly spending cap.
class AdminSpendingResource {
  /// Creates the Admin spending resource.
  const AdminSpendingResource(this._transport);
  final AdminTransport _transport;

  /// List Seat Budgets.
  Future<AdminSeatBudgets> listSeatBudgets({
    List<String>? userIds,
    int? page,
    int? pageSize,
  }) => _transport.json(
    'GET',
    '/v1/admin/budget/seats',
    AdminSeatBudgets.fromJson,
    query: {
      'user_id': ?userIds,
      'page': ?page?.toString(),
      'page_size': ?pageSize?.toString(),
    },
  );

  /// Get Admin Spending Cap.
  Future<SpendingCap> getCap() =>
      _transport.json('GET', '/v1/admin/spending-cap', SpendingCap.fromJson);

  /// Update Admin Spending Cap.
  Future<SpendingCap> updateCap({required UpdateSpendingCapRequest request}) =>
      _transport.json(
        'POST',
        '/v1/admin/spending-cap',
        SpendingCap.fromJson,
        body: request.toJson(),
      );

  /// List Spending Limits.
  Future<AdminSpendingLimits> listLimits({
    String? scope,
    String? subjectId,
    int? page,
    int? pageSize,
  }) => _transport.json(
    'GET',
    '/v1/admin/spending-limits',
    AdminSpendingLimits.fromJson,
    query: {
      'scope': ?scope,
      'subject_id': ?subjectId,
      'page': ?page?.toString(),
      'page_size': ?pageSize?.toString(),
    },
  );

  /// Create Spending Limit.
  Future<AdminSpendingLimit> createLimit({
    required CreateAdminLimitRequest request,
  }) => _transport.json(
    'POST',
    '/v1/admin/spending-limits',
    AdminSpendingLimit.fromJson,
    body: request.toJson(),
  );

  /// Get Applied Spending Limits.
  Future<AppliedSpendingLimits> listAppliedLimits({required String userId}) =>
      _transport.json(
        'GET',
        '/v1/admin/spending-limits/applied',
        AppliedSpendingLimits.fromJson,
        query: {'user_id': userId},
      );

  /// List Spending Limit Exemptions.
  Future<AdminSpendingExemptions> listExemptions({int? page, int? pageSize}) =>
      _transport.json(
        'GET',
        '/v1/admin/spending-limits/exemptions',
        AdminSpendingExemptions.fromJson,
        query: {'page': ?page?.toString(), 'page_size': ?pageSize?.toString()},
      );

  /// Create Spending Limit Exemption.
  Future<AdminSpendingExemption> createExemption({
    required CreateAdminExemptionRequest request,
  }) => _transport.json(
    'POST',
    '/v1/admin/spending-limits/exemptions',
    AdminSpendingExemption.fromJson,
    body: request.toJson(),
  );

  /// Delete Spending Limit Exemption.
  Future<void> deleteExemption({
    required String exemptionId,
  }) => _transport.empty(
    'DELETE',
    '/v1/admin/spending-limits/exemptions/${Uri.encodeComponent(exemptionId)}',
  );

  /// Get Spending Limit Exemption.
  Future<AdminSpendingExemption> getExemption({
    required String exemptionId,
  }) => _transport.json(
    'GET',
    '/v1/admin/spending-limits/exemptions/${Uri.encodeComponent(exemptionId)}',
    AdminSpendingExemption.fromJson,
  );

  /// Delete Spending Limit.
  Future<void> deleteLimit({required String limitId}) => _transport.empty(
    'DELETE',
    '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}',
  );

  /// Get Spending Limit.
  Future<AdminSpendingLimit> getLimit({required String limitId}) =>
      _transport.json(
        'GET',
        '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}',
        AdminSpendingLimit.fromJson,
      );

  /// Update Spending Limit.
  Future<AdminSpendingLimit> updateLimit({
    required String limitId,
    required UpdateAdminLimitRequest request,
  }) => _transport.json(
    'PATCH',
    '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}',
    AdminSpendingLimit.fromJson,
    body: request.toJson(),
  );

  /// Get Spending Limit Api Keys.
  Future<AdminApiKeysUsage> listApiKeyUsage({
    required String limitId,
    List<String>? apiKeyIds,
    int? page,
    int? pageSize,
  }) => _transport.json(
    'GET',
    '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}/api-keys',
    AdminApiKeysUsage.fromJson,
    query: {
      'api_key_id': ?apiKeyIds,
      'page': ?page?.toString(),
      'page_size': ?pageSize?.toString(),
    },
  );

  /// Get Spending Limit Spend.
  Future<AdminLimitSpend> getSpend({required String limitId}) =>
      _transport.json(
        'GET',
        '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}/spend',
        AdminLimitSpend.fromJson,
      );

  /// Get Spending Limit Users.
  Future<AdminUsersUsage> listUserUsage({
    required String limitId,
    List<String>? userIds,
    int? page,
    int? pageSize,
  }) => _transport.json(
    'GET',
    '/v1/admin/spending-limits/${Uri.encodeComponent(limitId)}/users',
    AdminUsersUsage.fromJson,
    query: {
      'user_id': ?userIds,
      'page': ?page?.toString(),
      'page_size': ?pageSize?.toString(),
    },
  );
}
