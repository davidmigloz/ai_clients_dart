part of 'organization_resource.dart';

/// Health alert rules and immutable notifications for one Admin scope.
final class AdminHealthAlertsResource {
  AdminHealthAlertsResource._(this._http, this._path);
  final AdminHttp _http;
  final String _path;

  /// Creates a rule in the selected scope.
  Future<HealthAlertRule> create(
    CreateHealthAlertRuleRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '$_path/alert_rules',
      HealthAlertRule.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves an alert rule.
  Future<HealthAlertRule> retrieve(
    String ruleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _rulePath(ruleId),
    HealthAlertRule.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Returns a cursor page of alert rules.
  Future<HealthAlertRulePage> list({
    String? type,
    bool? enabled,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    if (type != null &&
        !const {
          'error_rate',
          'prompt_cache_hit_rate',
          'rate_limit_utilization',
          'service_tier_fallback_rate',
        }.contains(type)) {
      throw const FormatException('Unsupported health alert condition filter');
    }
    return _http.json(
      'GET',
      '$_path/alert_rules',
      HealthAlertRulePage.fromJson,
      query: {
        if (type != null) 'type': adminQueryString(type, 'type'),
        if (enabled != null) 'enabled': '$enabled',
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Changes a rule using the last version returned by the service.
  Future<HealthAlertRule> update(
    String ruleId,
    UpdateHealthAlertRuleRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      _rulePath(ruleId),
      HealthAlertRule.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes an alert rule if its version has not changed.
  Future<DeletedHealthAlertRule> delete(
    String ruleId, {
    required int expectedVersion,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    if (expectedVersion < 1) {
      throw const FormatException(
        'Health alert rule expected version must be positive',
      );
    }
    return _http.json(
      'DELETE',
      _rulePath(ruleId),
      DeletedHealthAlertRule.fromJson,
      query: {'expected_version': '$expectedVersion'},
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves an immutable trigger/resolution notification by webhook data ID.
  Future<HealthAlert> retrieveAlert(
    String alertId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    '$_path/alerts/${adminPathId(alertId, 'alertId')}',
    HealthAlert.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  String _rulePath(String id) =>
      '$_path/alert_rules/${adminPathId(id, 'ruleId')}';
}
