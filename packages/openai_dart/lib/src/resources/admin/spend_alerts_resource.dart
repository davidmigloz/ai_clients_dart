part of 'organization_resource.dart';

/// Monthly email notifications for an organization or project.
final class AdminSpendAlertsResource {
  AdminSpendAlertsResource._(this._http, this._path, this._object);

  final AdminHttp _http;
  final String _path;
  final String _object;

  SpendAlert _read(Map<String, dynamic> json) =>
      SpendAlert.fromJson(json, expectedObject: _object);

  String _item(String id) => '$_path/${adminPathId(id, 'alertId')}';

  /// Lists one cursor page of alerts.
  Future<AdminIdPage<SpendAlert>> list({
    int? limit,
    String? order,
    String? after,
    String? before,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    if (limit != null && (!limit.isFinite || limit < 0 || limit > 100)) {
      throw const FormatException('Spend alert limit must be 0 to 100');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw const FormatException('Unsupported spend alert order');
    }
    return _http.json(
      'GET',
      _path,
      (json) => AdminIdPage.fromJson(json, _read, requireCursors: true),
      query: {
        if (limit != null) 'limit': '$limit',
        'order': ?order,
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (before != null) 'before': adminQueryString(before, 'before'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves an alert by ID.
  Future<SpendAlert> retrieve(
    String alertId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _item(alertId),
    _read,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Creates an alert in this scope.
  Future<SpendAlert> create(
    SaveSpendAlertRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _save(_path, request, additionalHeaders, abortTrigger);

  /// Replaces the threshold and delivery settings of an existing alert.
  Future<SpendAlert> update(
    String alertId,
    SaveSpendAlertRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _save(_item(alertId), request, additionalHeaders, abortTrigger);

  Future<SpendAlert> _save(
    String path,
    SaveSpendAlertRequest request,
    Map<String, String>? headers,
    Future<void>? abortTrigger,
  ) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      path,
      _read,
      body: request.toJson(),
      additionalHeaders: headers,
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes an alert and returns the receipt.
  Future<AdminDeleted> delete(
    String alertId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'DELETE',
    _item(alertId),
    (json) => AdminDeleted.fromJson(json, '$_object.deleted'),
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );
}
