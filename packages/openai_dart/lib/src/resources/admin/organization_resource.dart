import '../../client/admin_http.dart';
import '../../models/admin/admin.dart';
import 'workload_identity_resource.dart';

part 'health_alerts_resource.dart';
part 'management_resource.dart';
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

  /// Project configuration, memberships and credentials.
  AdminProjectsResource get projects {
    _http.ensureOpen();
    return _projects ??= AdminProjectsResource(_http);
  }

  /// Costs and usage reports for the organization.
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

  /// Operations for `adminApiKeys`.
  AdminOrganizationAdminApiKeysResource get adminApiKeys {
    _http.ensureOpen();
    return AdminOrganizationAdminApiKeysResource._(_http);
  }

  /// Operations for `certificates`.
  AdminOrganizationCertificatesResource get certificates {
    _http.ensureOpen();
    return AdminOrganizationCertificatesResource._(_http);
  }

  /// Operations for `groups`.
  AdminOrganizationGroupsResource get groups {
    _http.ensureOpen();
    return AdminOrganizationGroupsResource._(_http);
  }

  /// Operations for `groupRoles`.
  AdminOrganizationGroupRolesResource get groupRoles {
    _http.ensureOpen();
    return AdminOrganizationGroupRolesResource._(_http);
  }

  /// Operations for `groupUsers`.
  AdminOrganizationGroupUsersResource get groupUsers {
    _http.ensureOpen();
    return AdminOrganizationGroupUsersResource._(_http);
  }

  /// Operations for `invites`.
  AdminOrganizationInvitesResource get invites {
    _http.ensureOpen();
    return AdminOrganizationInvitesResource._(_http);
  }

  /// Operations for `roles`.
  AdminOrganizationRolesResource get roles {
    _http.ensureOpen();
    return AdminOrganizationRolesResource._(_http);
  }

  /// Operations for `spendLimit`.
  AdminOrganizationSpendLimitResource get spendLimit {
    _http.ensureOpen();
    return AdminOrganizationSpendLimitResource._(_http);
  }

  /// Operations for `users`.
  AdminOrganizationUsersResource get users {
    _http.ensureOpen();
    return AdminOrganizationUsersResource._(_http);
  }

  /// Operations for `userRoles`.
  AdminOrganizationUserRolesResource get userRoles {
    _http.ensureOpen();
    return AdminOrganizationUserRolesResource._(_http);
  }

  /// Operations for `webhookEndpoints`.
  AdminOrganizationWebhookEndpointsResource get webhookEndpoints {
    _http.ensureOpen();
    return AdminOrganizationWebhookEndpointsResource._(_http);
  }

  /// Operations for `apiKeyExpiryPolicy`.
  AdminOrganizationApiKeyExpiryPolicyResource get apiKeyExpiryPolicy {
    _http.ensureOpen();
    return AdminOrganizationApiKeyExpiryPolicyResource._(_http);
  }

  /// Operations for `auditLogs`.
  AdminOrganizationAuditLogsResource get auditLogs {
    _http.ensureOpen();
    return AdminOrganizationAuditLogsResource._(_http);
  }

  /// Operations for `dataRetention`.
  AdminOrganizationDataRetentionResource get dataRetention {
    _http.ensureOpen();
    return AdminOrganizationDataRetentionResource._(_http);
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

  /// Operations for `projects.groups`.
  AdminProjectGroupsResource get groups {
    _http.ensureOpen();
    return AdminProjectGroupsResource._(_http);
  }

  /// Operations for `projects.modelPermissions`.
  AdminProjectModelPermissionsResource get modelPermissions {
    _http.ensureOpen();
    return AdminProjectModelPermissionsResource._(_http);
  }

  /// Operations for `projects.serviceAccounts`.
  AdminProjectServiceAccountsResource get serviceAccounts {
    _http.ensureOpen();
    return AdminProjectServiceAccountsResource._(_http);
  }

  /// Operations for `projects.spendLimit`.
  AdminProjectSpendLimitResource get spendLimit {
    _http.ensureOpen();
    return AdminProjectSpendLimitResource._(_http);
  }

  /// Operations for `projects.users`.
  AdminProjectUsersResource get users {
    _http.ensureOpen();
    return AdminProjectUsersResource._(_http);
  }

  /// Operations for `projects.groupRoles`.
  AdminProjectGroupRolesResource get groupRoles {
    _http.ensureOpen();
    return AdminProjectGroupRolesResource._(_http);
  }

  /// Operations for `projects.roles`.
  AdminProjectRolesResource get roles {
    _http.ensureOpen();
    return AdminProjectRolesResource._(_http);
  }

  /// Operations for `projects.userRoles`.
  AdminProjectUserRolesResource get userRoles {
    _http.ensureOpen();
    return AdminProjectUserRolesResource._(_http);
  }

  /// `GET /organization/projects`.
  Future<AdminProjectListResponse> list({
    int? limit,
    String? after,
    bool? includeArchived,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    return _http.json(
      'GET',
      '/organization/projects',
      AdminProjectListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (includeArchived != null) 'include_archived': '$includeArchived',
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}`.
  Future<AdminProject> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}',
      AdminProject.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects`.
  Future<AdminProject> create(
    AdminProjectCreateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects',
      AdminProject.fromJson,
      body: request.toJson(),
      allowCreated: true,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}`.
  Future<AdminProject> update(
    String projectId,
    AdminProjectUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}',
      AdminProject.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/archive`.
  Future<AdminProject> archive(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/archive',
      AdminProject.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// Operations for `projects.apiKeyExpiryPolicy`.
  AdminProjectApiKeyExpiryPolicyResource get apiKeyExpiryPolicy {
    _http.ensureOpen();
    return AdminProjectApiKeyExpiryPolicyResource._(_http);
  }

  /// Operations for `projects.certificates`.
  AdminProjectCertificatesResource get certificates {
    _http.ensureOpen();
    return AdminProjectCertificatesResource._(_http);
  }

  /// Operations for `projects.dataRetention`.
  AdminProjectDataRetentionResource get dataRetention {
    _http.ensureOpen();
    return AdminProjectDataRetentionResource._(_http);
  }

  /// Operations for `projects.hostedToolPermissions`.
  AdminProjectHostedToolPermissionsResource get hostedToolPermissions {
    _http.ensureOpen();
    return AdminProjectHostedToolPermissionsResource._(_http);
  }

  /// Operations for `projects.rateLimits`.
  AdminProjectRateLimitsResource get rateLimits {
    _http.ensureOpen();
    return AdminProjectRateLimitsResource._(_http);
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

/// Organization usage. Results are aggregates, not per-request costs.
final class AdminUsageResource {
  /// Creates a resource sharing an isolated Admin HTTP policy.
  AdminUsageResource(this._http);
  final AdminHttp _http;

  /// Returns one bucket page with an inclusive [startTime] and exclusive [endTime].
  ///
  /// Array filters use repeated bracketed keys as in the official SDKs. Null/empty arrays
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
    _limit(limit, 0, max);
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
      if (values != null) repeated['$key[]'] = values;
    }

    add('project_ids', strings(projectIds));
    add('user_ids', strings(userIds));
    add('api_key_ids', strings(apiKeyIds));
    add('models', strings(models));
    if (groups != null && groups.isNotEmpty) {
      repeated['group_by[]'] = [for (final g in groups) g.value];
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
    String? apiSource,
    String? bucketWidth,
    String? modelFamily,
    List<String>? modelFamilies,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 180);
    _source(apiSource);
    if (bucketWidth != null && bucketWidth != '1d') {
      throw const FormatException('Unsupported cost bucket width');
    }
    if (modelFamily != null && modelFamilies != null ||
        modelFamily == '' ||
        modelFamilies != null &&
            (modelFamilies.isEmpty || modelFamilies.any((e) => e.isEmpty))) {
      throw const FormatException(
        'Specify one nonempty family or a nonempty family list',
      );
    }

    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'line_item',
      'model_family',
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
      query: {
        ..._reportQuery(startTime, endTime, limit, page),
        'api_source': ?apiSource,
        'bucket_width': ?bucketWidth,
        if (modelFamily != null)
          'model_families': adminQueryString(modelFamily, 'modelFamily'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'api_key_ids[]': apiKeyIds,
        'line_items[]': lineItems,
        'model_families[]': modelFamilies,
        'group_by[]': groupBy,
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
    String? apiSource,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _source(apiSource);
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
        mixedUsage: true,
      ),
      query: {
        ..._reportQuery(startTime, endTime, limit, page),
        'bucket_width': ?bucketWidth,
        'api_source': ?apiSource,
        if (batch != null) 'batch': '$batch',
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/audio_speeches`.
  Future<OrganizationReportPage<AdminUsageAudioSpeechesResult>> audioSpeeches({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/audio_speeches',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageAudioSpeechesResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/audio_transcriptions`.
  Future<OrganizationReportPage<AdminUsageAudioTranscriptionsResult>>
  audioTranscriptions({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/audio_transcriptions',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageAudioTranscriptionsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/code_interpreter_sessions`.
  Future<OrganizationReportPage<AdminUsageCodeInterpreterSessionsResult>>
  codeInterpreterSessions({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {'project_id'});
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/code_interpreter_sessions',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageCodeInterpreterSessionsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/embeddings`.
  Future<OrganizationReportPage<AdminUsageEmbeddingsResult>> embeddings({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/embeddings',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageEmbeddingsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/file_search_calls`.
  Future<OrganizationReportPage<AdminUsageFileSearchCallsResult>>
  fileSearchCalls({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? vectorStoreIds,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'vector_store_id',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/file_search_calls',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageFileSearchCallsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'vector_store_ids[]': vectorStoreIds,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/images`.
  Future<OrganizationReportPage<AdminUsageImagesResult>> images({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? sources,
    List<String>? sizes,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(sources, const {
      'image.generation',
      'image.edit',
      'image.variation',
    });
    _validateReportGrouping(sizes, const {
      '256x256',
      '512x512',
      '1024x1024',
      '1792x1792',
      '1024x1792',
    });
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
      'size',
      'source',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/images',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageImagesResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'sources[]': sources,
        'sizes[]': sizes,
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/moderations`.
  Future<OrganizationReportPage<AdminUsageModerationsResult>> moderations({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/moderations',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageModerationsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/vector_stores`.
  Future<OrganizationReportPage<AdminUsageVectorStoresResult>> vectorStores({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(groupBy, const {'project_id'});
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/vector_stores',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageVectorStoresResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'group_by[]': groupBy,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/usage/web_search_calls`.
  Future<OrganizationReportPage<AdminUsageWebSearchCallsResult>>
  webSearchCalls({
    required int startTime,
    int? endTime,
    String? bucketWidth,
    List<String>? projectIds,
    List<String>? userIds,
    List<String>? apiKeyIds,
    List<String>? models,
    List<String>? contextLevels,
    List<String>? groupBy,
    int? limit,
    String? page,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(contextLevels, const {'low', 'medium', 'high'});
    _validateReportGrouping(groupBy, const {
      'project_id',
      'user_id',
      'api_key_id',
      'model',
      'context_level',
      'api_source',
    });
    _usageLimit(bucketWidth, limit);
    return _http.json(
      'GET',
      '/organization/usage/web_search_calls',
      (json) => OrganizationReportPage.fromJson(
        json,
        AdminUsageWebSearchCallsResult.fromJson,
        mixedUsage: true,
      ),
      query: {
        'start_time': '$startTime',
        if (endTime != null) 'end_time': '$endTime',
        if (bucketWidth != null)
          'bucket_width': adminQueryString(bucketWidth, 'bucketWidth'),
        if (limit != null) 'limit': '$limit',
        if (page != null) 'page': adminQueryString(page, 'page'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'user_ids[]': userIds,
        'api_key_ids[]': apiKeyIds,
        'models[]': models,
        'context_levels[]': contextLevels,
        'group_by[]': groupBy,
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

void _source(String? value) {
  if (value != null && !const {'agents_api', 'unlabeled'}.contains(value)) {
    throw const FormatException('Unsupported API source');
  }
}
