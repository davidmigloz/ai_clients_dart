part of 'organization_resource.dart';

/// Read or update the organization profile.
final class AdminOrganizationProfileResource {
  /// Creates this resource using the client's isolated Admin transport.
  AdminOrganizationProfileResource(this._http);

  final AdminHttp _http;

  /// Retrieves effective settings.
  Future<OrganizationProfile> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    '/organization',
    OrganizationProfile.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates the settings with [request].
  Future<OrganizationProfile> update(
    UpdateOrganizationProfileRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization',
      OrganizationProfile.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Configure organization-wide optional service tiers.
final class AdminOrganizationServiceTierSettingsResource {
  /// Creates this resource using the client's isolated Admin transport.
  AdminOrganizationServiceTierSettingsResource(this._http);

  final AdminHttp _http;

  /// Retrieves effective settings.
  Future<OrganizationServiceTierSettings> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    '/organization/service_tier_settings',
    OrganizationServiceTierSettings.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates the settings with [request].
  Future<OrganizationServiceTierSettings> update(
    UpdateOrganizationServiceTierSettingsRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization/service_tier_settings',
      OrganizationServiceTierSettings.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Control creation of organization project API keys.
final class AdminOrganizationApiKeySettingsResource {
  /// Creates this resource using the client's isolated Admin transport.
  AdminOrganizationApiKeySettingsResource(this._http);

  final AdminHttp _http;

  /// Retrieves effective settings.
  Future<OrganizationApiKeySettings> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    '/organization/api_key_settings',
    OrganizationApiKeySettings.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates the settings with [request].
  Future<OrganizationApiKeySettings> update(
    UpdateOrganizationApiKeySettingsRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization/api_key_settings',
      OrganizationApiKeySettings.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Configure the default text watermarking model selection.
final class AdminOrganizationTextWatermarkingResource {
  /// Creates this resource using the client's isolated Admin transport.
  AdminOrganizationTextWatermarkingResource(this._http);

  final AdminHttp _http;

  /// Retrieves effective settings.
  Future<OrganizationTextWatermarkingSettings> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    '/organization/text_watermarking',
    OrganizationTextWatermarkingSettings.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates the settings with [request].
  Future<OrganizationTextWatermarkingSettings> update(
    UpdateOrganizationTextWatermarkingRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      '/organization/text_watermarking',
      OrganizationTextWatermarkingSettings.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Read or override project text watermarking.
final class AdminProjectTextWatermarkingResource {
  /// Creates this resource using the client's isolated Admin transport.
  AdminProjectTextWatermarkingResource(this._http);

  final AdminHttp _http;

  /// Retrieves effective settings.
  Future<ProjectTextWatermarkingSettings> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) => _http.json(
    'GET',
    _path(projectId),
    ProjectTextWatermarkingSettings.fromJson,
    additionalHeaders: additionalHeaders,
    abortTrigger: abortTrigger,
  );

  /// Updates the settings with [request].
  Future<ProjectTextWatermarkingSettings> update(
    String projectId,
    UpdateProjectTextWatermarkingRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    request.validate();
    return _http.json(
      'POST',
      _path(projectId),
      ProjectTextWatermarkingSettings.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  String _path(String projectId) {
    _http.ensureOpen();
    return "/organization/projects/${adminPathId(projectId, 'projectId')}/text_watermarking";
  }
}
