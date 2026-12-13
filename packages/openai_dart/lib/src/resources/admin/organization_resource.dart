import '../../client/admin_http.dart';
import '../../models/admin/admin.dart';
import 'workload_identity_resource.dart';

part 'health_alerts_resource.dart';
part 'organization_settings_resource.dart';
part 'spend_alerts_resource.dart';

/// Bounded organization operations, authenticated only by OpenAIAdminClient.
final class AdminOrganizationResource {
  /// Creates a namespace sharing an isolated Admin HTTP policy.
  AdminOrganizationResource(this._http);
  final AdminHttp _http;
  AdminExternalKeysResource? _externalKeys;

  /// Monthly spend notification rules for the organization.
  AdminSpendAlertsResource get spendAlerts {
    _http.ensureOpen();
    return AdminSpendAlertsResource._(
      _http,
      '/organization/spend_alerts',
      'organization.spend_alert',
    );
  }

  AdminExternalStorageResource? _externalStorage;
  AdminProjectsResource? _projects;
  AdminUsageResource? _usage;
  AdminWorkloadIdentityProvidersResource? _workloadIdentityProviders;

  AdminOrganizationProfileResource? _profile;

  /// Read or update the organization profile.
  AdminOrganizationProfileResource get profile {
    _http.ensureOpen();
    return _profile ??= AdminOrganizationProfileResource(_http);
  }

  AdminOrganizationServiceTierSettingsResource? _serviceTierSettings;

  /// Configure organization-wide optional service tiers.
  AdminOrganizationServiceTierSettingsResource get serviceTierSettings {
    _http.ensureOpen();
    return _serviceTierSettings ??=
        AdminOrganizationServiceTierSettingsResource(_http);
  }

  AdminOrganizationApiKeySettingsResource? _apiKeySettings;

  /// Control creation of organization project API keys.
  AdminOrganizationApiKeySettingsResource get apiKeySettings {
    _http.ensureOpen();
    return _apiKeySettings ??= AdminOrganizationApiKeySettingsResource(_http);
  }

  AdminOrganizationTextWatermarkingResource? _textWatermarking;

  /// Configure the default text watermarking model selection.
  AdminOrganizationTextWatermarkingResource get textWatermarking {
    _http.ensureOpen();
    return _textWatermarking ??= AdminOrganizationTextWatermarkingResource(
      _http,
    );
  }

  /// Organization-scoped health rules and alert notifications.
  AdminHealthAlertsResource get health {
    _http.ensureOpen();
    return AdminHealthAlertsResource._(_http, '/organization/health');
  }

  /// External key registration, inspection, validation and removal.
  AdminExternalKeysResource get externalKeys {
    _http.ensureOpen();
    return _externalKeys ??= AdminExternalKeysResource(_http);
  }

  /// Project external storage, including OCI provider configuration.
  AdminExternalStorageResource get externalStorage {
    _http.ensureOpen();
    return _externalStorage ??= AdminExternalStorageResource(_http);
  }

  /// Project API-key updates and service-tier settings.
  AdminProjectsResource get projects {
    _http.ensureOpen();
    return _projects ??= AdminProjectsResource(_http);
  }

  /// Organization usage limited to Decisions aggregation.
  AdminUsageResource get usage {
    _http.ensureOpen();
    return _usage ??= AdminUsageResource(_http);
  }

  /// Workload identity provider and federation rule administration.
  AdminWorkloadIdentityProvidersResource get workloadIdentityProviders {
    _http.ensureOpen();
    return _workloadIdentityProviders ??=
        AdminWorkloadIdentityProvidersResource(_http);
  }
}

/// The five external-key operations; creation registers caller-owned key metadata.
final class AdminExternalKeysResource {
  /// Creates a resource sharing an isolated Admin HTTP policy.
  AdminExternalKeysResource(this._http);
  final AdminHttp _http;

  /// Registers AWS, Azure, GCP or OCI key metadata. Provider validation is explicit.
  Future<ExternalKey> create(
    ExternalKeyParams request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization/external_keys',
      ExternalKey.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns one cursor page. Zero is an accepted limit for this collection.
  Future<ExternalKeyList> list({
    int? limit,
    AdminListOrder? order,
    String? after,
    ExternalKeyPurpose? purpose,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 100);
    _knownOrder(order);
    if (purpose != null && !purpose.isKnown) {
      throw const FormatException('Unsupported external-key purpose.');
    }
    return _http.json(
      'GET',
      '/organization/external_keys',
      ExternalKeyList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (order != null) 'order': order.value,
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (purpose != null) 'purpose': purpose.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves one registered key without validating it implicitly.
  Future<ExternalKey> retrieve(
    String externalKeyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _path(externalKeyId),
    ExternalKey.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Removes a registration and returns the external-key resource, not a deleted marker.
  Future<ExternalKey> delete(
    String externalKeyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'DELETE',
    _path(externalKeyId),
    ExternalKey.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Requests provider validation. This POST deliberately has no body.
  Future<ExternalKeyValidation> validate(
    String externalKeyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'POST',
    '${_path(externalKeyId)}/validate',
    ExternalKeyValidation.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  String _path(String id) {
    _http.ensureOpen();
    return '/organization/external_keys/${adminPathId(id, 'externalKeyId')}';
  }
}

/// The five external-storage operations, including AWS, Azure, GCP and OCI.
final class AdminExternalStorageResource {
  /// Creates a resource sharing an isolated Admin HTTP policy.
  AdminExternalStorageResource(this._http);
  final AdminHttp _http;

  /// Saves a project's storage configuration; inspect/validate status explicitly.
  Future<ExternalStorage> create(
    CreateExternalStorageRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization/external_storage',
      (json) => ExternalStorage.fromJson(json, fromCreate: true),
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns one cursor page; no hidden pagination or project lookup occurs.
  Future<ExternalStorageList> list({
    int? limit,
    AdminListOrder? order,
    String? after,
    String? projectId,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/external_storage',
      ExternalStorageList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (order != null) 'order': order.value,
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (projectId != null)
          'project_id': adminQueryString(projectId, 'projectId'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves a configuration with its provider/status unchanged.
  Future<ExternalStorage> retrieve(
    String externalStorageId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _path(externalStorageId),
    ExternalStorage.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Removes configuration, not cloud data. Removing the last active config
  /// restores organization-default retention. Repeating deletion can finish an
  /// interrupted retention update; the service owns that transition.
  Future<DeletedExternalStorage> delete(
    String externalStorageId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'DELETE',
    _path(externalStorageId),
    DeletedExternalStorage.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Requests validation without synthesizing a pending/validated transition.
  /// This POST has no body and returns the storage resource.
  Future<ExternalStorage> validate(
    String externalStorageId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'POST',
    '${_path(externalStorageId)}/validate',
    ExternalStorage.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  String _path(String id) {
    _http.ensureOpen();
    return '/organization/external_storage/${adminPathId(id, 'externalStorageId')}';
  }
}

/// Bounded project administration; historical project CRUD is outside this API.
final class AdminProjectsResource {
  /// Creates a namespace sharing an isolated Admin HTTP policy.
  AdminProjectsResource(this._http);
  final AdminHttp _http;
  AdminProjectApiKeysResource? _apiKeys;
  AdminProjectServiceTierSettingsResource? _serviceTierSettings;

  AdminProjectTextWatermarkingResource? _projectTextWatermarking;

  /// Monthly spend notification rules for one project.
  AdminSpendAlertsResource spendAlerts(String projectId) {
    _http.ensureOpen();
    final project = adminPathId(projectId, 'projectId');
    return AdminSpendAlertsResource._(
      _http,
      '/organization/projects/$project/spend_alerts',
      'project.spend_alert',
    );
  }

  /// Read or override project text watermarking.
  AdminProjectTextWatermarkingResource get textWatermarking {
    _http.ensureOpen();
    return _projectTextWatermarking ??= AdminProjectTextWatermarkingResource(
      _http,
    );
  }

  /// Project-scoped health rules and alert notifications.
  AdminHealthAlertsResource health(String projectId) {
    _http.ensureOpen();
    final project = adminPathId(projectId, 'projectId');
    return AdminHealthAlertsResource._(
      _http,
      '/organization/projects/$project/health',
    );
  }

  /// Project API keys and service-account key creation.
  AdminProjectApiKeysResource get apiKeys {
    _http.ensureOpen();
    return _apiKeys ??= AdminProjectApiKeysResource(_http);
  }

  /// The project's default tier and allowed additional tiers.
  AdminProjectServiceTierSettingsResource get serviceTierSettings {
    _http.ensureOpen();
    return _serviceTierSettings ??= AdminProjectServiceTierSettingsResource(
      _http,
    );
  }
}

/// Reads and updates a project's service-tier settings.
final class AdminProjectServiceTierSettingsResource {
  /// Creates a resource sharing the Admin HTTP policy.
  AdminProjectServiceTierSettingsResource(this._http);
  final AdminHttp _http;

  /// Retrieves the effective settings for [projectId].
  Future<ProjectServiceTierSettings> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _path(projectId),
    ProjectServiceTierSettings.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates only the fields provided in [request].
  Future<ProjectServiceTierSettings> update(
    String projectId,
    UpdateProjectServiceTierSettingsRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'POST',
    _path(projectId),
    ProjectServiceTierSettings.fromJson,
    body: request.toJson(),
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  String _path(String id) {
    _http.ensureOpen();
    return '/organization/projects/${adminPathId(id, 'projectId')}/service_tier_settings';
  }
}

/// Manages scoped project API keys with an Admin credential.
final class AdminProjectApiKeysResource {
  /// Creates a resource sharing an isolated Admin HTTP policy.
  AdminProjectApiKeysResource(this._http);
  final AdminHttp _http;

  /// Lists one page of keys, optionally including inactive keys.
  Future<AdminIdPage<ProjectApiKey>> list(
    String projectId, {
    int? limit,
    String? after,
    String? status,
    String? ownerProjectAccess,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    if (status != null &&
        !const {'active', 'inactive', 'all'}.contains(status)) {
      throw const FormatException('Unsupported project key status filter');
    }
    if (ownerProjectAccess != null &&
        !const {'active', 'inactive', 'any'}.contains(ownerProjectAccess)) {
      throw const FormatException('Unsupported project key access filter');
    }
    return _http.json(
      'GET',
      _keys(projectId),
      (json) => AdminIdPage.fromJson(
        json,
        ProjectApiKey.fromJson,
        itemId: (key) => key.id,
      ),
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        'status': ?status,
        'owner_project_access': ?ownerProjectAccess,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves key metadata, optionally including disabled keys.
  Future<ProjectApiKey> retrieve(
    String projectId,
    String apiKeyId, {
    bool? includeDisabled,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _key(projectId, apiKeyId),
    ProjectApiKey.fromJson,
    query: {
      if (includeDisabled != null) 'include_disabled': '$includeDisabled',
    },
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Deletes an existing key and returns the receipt.
  Future<AdminDeleted> delete(
    String projectId,
    String apiKeyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'DELETE',
    _key(projectId, apiKeyId),
    (json) =>
        AdminDeleted.fromJson(json, 'organization.project.api_key.deleted'),
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Creates a key for an existing service account. Keep its value private.
  Future<CreatedProjectServiceAccountApiKey> createForServiceAccount(
    String projectId,
    String serviceAccountId,
    CreateProjectServiceAccountApiKeyRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    final project = adminPathId(projectId, 'projectId');
    final owner = adminPathId(serviceAccountId, 'serviceAccountId');
    return _http.json(
      'POST',
      '/organization/projects/$project/service_accounts/$owner/api_keys',
      CreatedProjectServiceAccountApiKey.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  String _keys(String projectId) =>
      '/organization/projects/${adminPathId(projectId, 'projectId')}/api_keys';

  String _key(String projectId, String apiKeyId) =>
      '${_keys(projectId)}/${adminPathId(apiKeyId, 'apiKeyId')}';

  /// Updates scopes, relative expiry, or the monthly spend limit. Empty scopes grants All permissions
  /// within the owner's effective access. Scope strings remain open-ended.
  ///
  /// Expiry is relative to each request; an ordinary HTTP retry reapplies that
  /// horizon. The service enforces expired-key and owner/project restrictions.
  Future<ProjectApiKey> update(
    String projectId,
    String apiKeyId,
    UpdateProjectApiKeyRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      _key(projectId, apiKeyId),
      ProjectApiKey.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Organization Decisions usage. Results are aggregates, not per-request costs.
final class AdminUsageResource {
  /// Creates a resource sharing an isolated Admin HTTP policy.
  AdminUsageResource(this._http);
  final AdminHttp _http;

  /// Returns one bucket page with an inclusive [startTime] and exclusive [endTime].
  ///
  /// Array filters use repeated bare keys, matching OpenAPI form/explode and
  /// Python; Node's bracket-key query dialect is not emitted. Null/empty arrays
  /// are omitted. Pass nextPage as page explicitly; no hidden requests occur.
  /// Default/max bucket counts are 7/31 (day), 24/168 (hour), 60/1440 (minute).
  Future<DecisionsUsagePage> decisions({
    required int startTime,
    int? endTime,
    DecisionsUsageBucketWidth? bucketWidth,
    int? limit,
    String? page,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<DecisionsUsageGroupBy>? groupBy,
    bool? batch,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    if (!startTime.isFinite || (endTime != null && !endTime.isFinite)) {
      throw const FormatException('Invalid usage timestamp.');
    }
    if (bucketWidth != null && !bucketWidth.isKnown) {
      throw const FormatException('Unsupported bucket width.');
    }
    final max = switch (bucketWidth?.value ?? '1d') {
      '1m' => 1440,
      '1h' => 168,
      _ => 31,
    };
    _limit(limit, 1, max);
    final groups = groupBy == null
        ? null
        : List<DecisionsUsageGroupBy>.of(groupBy);
    if (groups != null && groups.any((g) => !g.isKnown)) {
      throw const FormatException('Unsupported usage group.');
    }
    List<String>? strings(List<String>? values) =>
        values == null || values.isEmpty
        ? null
        : [for (final value in values) adminQueryString(value, 'usage filter')];
    final repeated = <String, List<String>>{};
    void add(String key, List<String>? values) {
      if (values != null) repeated[key] = values;
    }

    add('project_ids', strings(projectIds));
    add('user_ids', strings(userIds));
    add('api_key_ids', strings(apiKeyIds));
    add('models', strings(models));
    if (groups != null && groups.isNotEmpty) {
      repeated['group_by'] = [for (final g in groups) g.value];
    }
    return _http.json(
      'GET',
      '/organization/usage/decisions',
      DecisionsUsagePage.fromJson,
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null) 'bucket_width': bucketWidth.value,
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
        if (batch != null) 'batch': '$batch',
      },
      repeated: repeated,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns a page of organization costs grouped by supported billing fields.
  Future<OrganizationReportPage<OrganizationCostResult>> costs({
    required int startTime,
    int? endTime,
    List<String>? projectIds,
    List<String>? apiKeyIds,
    List<String>? lineItems,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 180);
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'line_item',
      'api_key_id',
      'api_source',
      'completion_window',
    });
    return _http.json(
      'GET',
      '/organization/costs',
      (json) => OrganizationReportPage.fromJson(
        json,
        OrganizationCostResult.fromJson,
      ),
      query: _reportQuery(startTime, endTime, limit, page),
      repeated: _reportFilters({
        'project_ids': projectIds,
        'api_key_ids': apiKeyIds,
        'line_items': lineItems,
        'group_by': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Returns completions usage including background completion window groups.
  Future<OrganizationReportPage<OrganizationCompletionUsage>> completions({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    bool? batch,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    final max = switch (bucketWidth ?? '1d') {
      '1m' => 1440,
      '1h' => 168,
      '1d' => 31,
      _ => throw const FormatException(
        'Unsupported completions usage bucket width',
      ),
    };
    _limit(limit, 1, max);
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
      'batch',
      'service_tier',
      'api_source',
      'completion_window',
    });
    return _http.json(
      'GET',
      '/organization/usage/completions',
      (json) => OrganizationReportPage.fromJson(
        json,
        OrganizationCompletionUsage.fromJson,
      ),
      query: {
        ..._reportQuery(startTime, endTime, limit, page),
        'bucket_width': ?bucketWidth,
        if (batch != null) 'batch': '$batch',
      },
      repeated: _reportFilters({
        'project_ids': projectIds,
        'user_ids': userIds,
        'api_key_ids': apiKeyIds,
        'models': models,
        'group_by': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

Map<String, String> _reportQuery(
  int start,
  int? end,
  int? limit,
  String? page,
) {
  if (!start.isFinite || (end != null && !end.isFinite)) {
    throw const FormatException('Invalid report timestamp');
  }
  return {
    'start_time': '$start',
    if (end != null) 'end_time': '$end',
    if (limit != null) 'limit': '$limit',
    if (page != null) 'page': adminQueryString(page, 'page'),
  };
}

Map<String, List<String>> _reportFilters(Map<String, List<String>?> values) => {
  for (final entry in values.entries)
    if (entry.value case final list? when list.isNotEmpty)
      entry.key: [for (final value in list) adminQueryString(value, entry.key)],
};

void _limit(int? value, int min, int max) {
  if (value != null && (!value.isFinite || value < min || value > max)) {
    throw const FormatException('Admin limit out of range.');
  }
}

void _knownOrder(AdminListOrder? order) {
  if (order != null && !order.isKnown) {
    throw const FormatException('Unsupported Admin list order.');
  }
}

void _validateReportGrouping(List<String>? groups, Set<String> supported) {
  if (groups?.any((group) => !supported.contains(group)) ?? false) {
    throw const FormatException('Unsupported report grouping');
  }
}
