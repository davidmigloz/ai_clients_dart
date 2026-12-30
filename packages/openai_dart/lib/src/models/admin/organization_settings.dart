import 'admin_json.dart';
import 'project_service_tiers.dart';

/// The organization profile visible to its administrators.
final class OrganizationProfile extends AdminJsonValue {
  /// Creates profile data with the required nullable values.
  const OrganizationProfile({
    required this.id,
    required this.createdAt,
    required this.title,
    required this.name,
    required this.description,
    required this.personal,
  });

  /// The fixed resource discriminator.
  String get object => 'organization';

  /// The organization ID.
  final String id;

  /// Creation time in Unix seconds.
  final int createdAt;

  /// The display name, when set.
  final String? title;

  /// The organization slug, when set.
  final String? name;

  /// The description, when set.
  final String? description;

  /// Whether this is a personal organization.
  final bool personal;

  /// Decodes the organization response.
  factory OrganizationProfile.fromJson(Map<String, dynamic> json) {
    const context = 'OrganizationProfile';
    adminTag(json, 'object', 'organization', context);
    return OrganizationProfile(
      id: adminString(json['id'], '$context.id'),
      createdAt: adminInt(json['created_at'], '$context.created_at'),
      title: adminRequired(
        json,
        'title',
        '$context.title',
        adminString,
        nullable: true,
      ),
      name: adminRequired(
        json,
        'name',
        '$context.name',
        adminString,
        nullable: true,
      ),
      description: adminRequired(
        json,
        'description',
        '$context.description',
        adminString,
        nullable: true,
      ),
      personal: adminBool(json['personal'], '$context.personal'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'id': id,
    'created_at': createdAt,
    'title': title,
    'name': name,
    'description': description,
    'personal': personal,
  };
}

/// Updates the supplied organization profile fields.
final class UpdateOrganizationProfileRequest extends AdminJsonValue {
  /// Creates a partial organization update.
  const UpdateOrganizationProfileRequest({this.title, this.description});

  /// New display name.
  final String? title;

  /// The new description.
  final String? description;

  /// Parses the optional, nonnullable update fields.
  factory UpdateOrganizationProfileRequest.fromJson(
    Map<String, dynamic> json,
  ) => UpdateOrganizationProfileRequest(
    title: adminOptional(
      json,
      'title',
      'Organization update.title',
      adminString,
    ),
    description: adminOptional(
      json,
      'description',
      'Organization update.description',
      adminString,
    ),
  );

  @override
  void validate() {
    if (title == null && description == null) {
      throw const FormatException(
        'Set at least one organization profile field',
      );
    }
    if (title case final value?) {
      adminLength(value, 'Organization update.title', min: 1, max: 96);
      if (value.trim().isEmpty) {
        throw const FormatException(
          'Organization update.title must contain a non-whitespace character',
        );
      }
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'title': ?title,
    'description': ?description,
  };
}

/// The optional service tiers available across projects in an organization.
final class OrganizationServiceTierSettings extends AdminJsonValue {
  /// Creates the returned organization settings.
  const OrganizationServiceTierSettings({required this.enabledTiers});

  /// The fixed resource discriminator.
  String get object => 'organization.service_tier_settings';

  /// Organization-wide allowed tiers. An empty selection allows Standard only.
  final ProjectEnabledServiceTiers enabledTiers;

  /// Reads the organization service-tier policy.
  factory OrganizationServiceTierSettings.fromJson(Map<String, dynamic> json) {
    adminTag(
      json,
      'object',
      'organization.service_tier_settings',
      'OrganizationServiceTierSettings',
    );
    return OrganizationServiceTierSettings(
      enabledTiers: ProjectEnabledServiceTiers.fromJson(json['enabled_tiers']),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'enabled_tiers': enabledTiers.toJson(),
  };
}

/// Updates the organization-wide set of optional service tiers.
final class UpdateOrganizationServiceTierSettingsRequest
    extends AdminJsonValue {
  /// Creates a replacement for the organization policy.
  const UpdateOrganizationServiceTierSettingsRequest({
    required this.enabledTiers,
  });

  /// The tiers to enable.
  final ProjectEnabledServiceTiers enabledTiers;

  /// Reads the replacement tier policy.
  factory UpdateOrganizationServiceTierSettingsRequest.fromJson(
    Map<String, dynamic> json,
  ) => UpdateOrganizationServiceTierSettingsRequest(
    enabledTiers: ProjectEnabledServiceTiers.fromJson(json['enabled_tiers']),
  );

  @override
  void validate() => enabledTiers.validate();

  @override
  Map<String, dynamic> toJson() => {'enabled_tiers': enabledTiers.toJson()};
}

/// Effective permission to create user-owned project or service account keys.
final class OrganizationApiKeyCreationSettings extends AdminJsonValue {
  /// Creates the complete effective policy.
  const OrganizationApiKeyCreationSettings({
    required this.userOwnedProjectKeysAllowed,
    required this.serviceAccountKeysAllowed,
  });

  /// Whether users can create user-owned project keys.
  final bool userOwnedProjectKeysAllowed;

  /// Whether service account keys can be created.
  final bool serviceAccountKeysAllowed;

  /// Reads both required creation policies.
  factory OrganizationApiKeyCreationSettings.fromJson(
    Map<String, dynamic> json,
  ) => OrganizationApiKeyCreationSettings(
    userOwnedProjectKeysAllowed: _keyAllowance(
      json['user_owned_project_keys'],
      'user_owned_project_keys',
    ),
    serviceAccountKeysAllowed: _keyAllowance(
      json['service_account_keys'],
      'service_account_keys',
    ),
  );

  @override
  Map<String, dynamic> toJson() => {
    'user_owned_project_keys': {'allowed': userOwnedProjectKeysAllowed},
    'service_account_keys': {'allowed': serviceAccountKeysAllowed},
  };
}

/// The organization API-key governance response.
final class OrganizationApiKeySettings extends AdminJsonValue {
  /// Creates the policy response.
  const OrganizationApiKeySettings({required this.creation});

  /// The fixed resource discriminator.
  String get object => 'organization.api_key_settings';

  /// Effective creation policy, or null when governance is unavailable.
  final OrganizationApiKeyCreationSettings? creation;

  /// Reads the required nullable policy field.
  factory OrganizationApiKeySettings.fromJson(Map<String, dynamic> json) {
    const context = 'OrganizationApiKeySettings';
    adminTag(json, 'object', 'organization.api_key_settings', context);
    return OrganizationApiKeySettings(
      creation: adminRequired(
        json,
        'creation',
        '$context.creation',
        (value, context) => OrganizationApiKeyCreationSettings.fromJson(
          adminObject(value, context),
        ),
        nullable: true,
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'creation': creation?.toJson(),
  };

  /// Copies this value, retaining fields that are omitted.
  OrganizationApiKeySettings copyWith({
    Object? creation = unsetCopyWithValue,
  }) => OrganizationApiKeySettings(
    creation: identical(creation, unsetCopyWithValue)
        ? this.creation
        : creation as OrganizationApiKeyCreationSettings?,
  );
}

/// Updates which kinds of API keys may be created.
final class UpdateOrganizationApiKeySettingsRequest extends AdminJsonValue {
  /// Creates a partial key-creation policy update.
  const UpdateOrganizationApiKeySettingsRequest({
    this.userOwnedProjectKeysAllowed,
    this.serviceAccountKeysAllowed,
  });

  /// Set to false to disallow new user-owned project keys.
  final bool? userOwnedProjectKeysAllowed;

  /// Set to false to disallow new service account keys.
  final bool? serviceAccountKeysAllowed;

  /// Reads a partial update without turning omission into false.
  factory UpdateOrganizationApiKeySettingsRequest.fromJson(
    Map<String, dynamic> json,
  ) {
    final creation = adminObject(
      json['creation'],
      'Organization key update.creation',
    );
    return UpdateOrganizationApiKeySettingsRequest(
      userOwnedProjectKeysAllowed: adminOptional(
        creation,
        'user_owned_project_keys',
        'user_owned_project_keys',
        _keyAllowance,
      ),
      serviceAccountKeysAllowed: adminOptional(
        creation,
        'service_account_keys',
        'service_account_keys',
        _keyAllowance,
      ),
    );
  }

  @override
  void validate() {
    if (userOwnedProjectKeysAllowed == null &&
        serviceAccountKeysAllowed == null) {
      throw const FormatException(
        'Set at least one API-key creation permission',
      );
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'creation': {
      if (userOwnedProjectKeysAllowed case final allowed?)
        'user_owned_project_keys': {'allowed': allowed},
      if (serviceAccountKeysAllowed case final allowed?)
        'service_account_keys': {'allowed': allowed},
    },
  };
}

bool _keyAllowance(Object? value, String context) =>
    adminBool(adminObject(value, context)['allowed'], '$context.allowed');

/// The source of a project's effective text watermarking settings.
final class ProjectTextWatermarkingSource extends AdminJsonValue {
  const ProjectTextWatermarkingSource._(this.value);

  /// The project inherits its organization's default.
  static const organizationDefault = ProjectTextWatermarkingSource._(
    'organization_default',
  );

  /// The project has its own override.
  static const projectOverride = ProjectTextWatermarkingSource._(
    'project_override',
  );

  /// The exact provider string.
  final String value;

  /// Parses a known or future source.
  factory ProjectTextWatermarkingSource.fromJson(Object? json) =>
      switch (adminString(json, 'ProjectTextWatermarkingSource')) {
        'organization_default' => organizationDefault,
        'project_override' => projectOverride,
        final future => ProjectTextWatermarkingSource._(future),
      };

  @override
  String toJson() => value;

  @override
  void validate() {
    if (this != organizationDefault && this != projectOverride) {
      throw const FormatException('Unsupported project watermarking source');
    }
  }
}

/// The organization default for text watermarking.
final class OrganizationTextWatermarkingSettings extends AdminJsonValue {
  /// Creates a snapshot of the effective model selection.
  OrganizationTextWatermarkingSettings({
    required Iterable<String> enabledModelIds,
  }) : enabledModelIds = List.unmodifiable(enabledModelIds);

  /// The fixed resource discriminator.
  String get object => 'organization.text_watermarking';

  /// Model selection IDs that watermark text.
  final List<String> enabledModelIds;

  /// Reads the effective model selection.
  factory OrganizationTextWatermarkingSettings.fromJson(
    Map<String, dynamic> json,
  ) {
    const context = 'OrganizationTextWatermarkingSettings';
    adminTag(json, 'object', 'organization.text_watermarking', context);
    return OrganizationTextWatermarkingSettings(
      enabledModelIds: _modelList(
        json['enabled_model_ids'],
        '$context.enabled_model_ids',
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'enabled_model_ids': enabledModelIds,
  };

  /// Copies this value, retaining fields that are omitted.
  OrganizationTextWatermarkingSettings copyWith({
    List<String>? enabledModelIds,
  }) => OrganizationTextWatermarkingSettings(
    enabledModelIds: enabledModelIds ?? this.enabledModelIds,
  );
}

/// The effective text watermarking configuration of a project.
final class ProjectTextWatermarkingSettings extends AdminJsonValue {
  /// Creates a detached snapshot of the effective project policy.
  ProjectTextWatermarkingSettings({
    required this.source,
    required Iterable<String> enabledModelIds,
  }) : enabledModelIds = List.unmodifiable(enabledModelIds);

  /// The fixed resource discriminator.
  String get object => 'project.text_watermarking';

  /// Whether these model selections are inherited or overridden.
  final ProjectTextWatermarkingSource source;

  /// Effective model selection IDs.
  final List<String> enabledModelIds;

  /// Reads the effective project policy.
  factory ProjectTextWatermarkingSettings.fromJson(Map<String, dynamic> json) {
    const context = 'ProjectTextWatermarkingSettings';
    adminTag(json, 'object', 'project.text_watermarking', context);
    return ProjectTextWatermarkingSettings(
      source: ProjectTextWatermarkingSource.fromJson(json['source']),
      enabledModelIds: _modelList(
        json['enabled_model_ids'],
        '$context.enabled_model_ids',
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'source': source.toJson(),
    'enabled_model_ids': enabledModelIds,
  };

  /// Copies this value, retaining fields that are omitted.
  ProjectTextWatermarkingSettings copyWith({
    ProjectTextWatermarkingSource? source,
    List<String>? enabledModelIds,
  }) => ProjectTextWatermarkingSettings(
    source: source ?? this.source,
    enabledModelIds: enabledModelIds ?? this.enabledModelIds,
  );
}

/// Replaces the organization default for text watermarking.
final class UpdateOrganizationTextWatermarkingRequest extends AdminJsonValue {
  /// An empty list disables watermarking; omission leaves the model list intact.
  UpdateOrganizationTextWatermarkingRequest({Iterable<String>? enabledModelIds})
    : enabledModelIds = enabledModelIds == null
          ? null
          : List.unmodifiable(enabledModelIds);

  /// Replacement model IDs, when provided.
  final List<String>? enabledModelIds;

  /// Reads the optional replacement model list.
  factory UpdateOrganizationTextWatermarkingRequest.fromJson(
    Map<String, dynamic> json,
  ) => UpdateOrganizationTextWatermarkingRequest(
    enabledModelIds: adminOptional(
      json,
      'enabled_model_ids',
      'Organization watermarking update',
      _modelList,
    ),
  );

  @override
  void validate() => _validateModelCount(enabledModelIds);

  @override
  Map<String, dynamic> toJson() => {'enabled_model_ids': ?enabledModelIds};

  /// Copies this value, retaining fields that are omitted.
  UpdateOrganizationTextWatermarkingRequest copyWith({
    Object? enabledModelIds = unsetCopyWithValue,
  }) => UpdateOrganizationTextWatermarkingRequest(
    enabledModelIds: identical(enabledModelIds, unsetCopyWithValue)
        ? this.enabledModelIds
        : copyListValue<String>(enabledModelIds),
  );
}

/// Configures a project override or restores inheritance.
final class UpdateProjectTextWatermarkingRequest extends AdminJsonValue {
  /// Creates an update; an explicit model list without source implies an override.
  UpdateProjectTextWatermarkingRequest({
    this.source,
    Iterable<String>? enabledModelIds,
  }) : enabledModelIds = enabledModelIds == null
           ? null
           : List.unmodifiable(enabledModelIds);

  /// Restores the organization default.
  const UpdateProjectTextWatermarkingRequest.inherit()
    : source = ProjectTextWatermarkingSource.organizationDefault,
      enabledModelIds = null;

  /// Override or inheritance setting, when explicitly supplied.
  final ProjectTextWatermarkingSource? source;

  /// An empty list disables watermarking for the project.
  final List<String>? enabledModelIds;

  /// Reads the optional source and replacement model list.
  factory UpdateProjectTextWatermarkingRequest.fromJson(
    Map<String, dynamic> json,
  ) => UpdateProjectTextWatermarkingRequest(
    source: adminOptional(
      json,
      'source',
      'Project watermarking update.source',
      (value, _) => ProjectTextWatermarkingSource.fromJson(value),
    ),
    enabledModelIds: adminOptional(
      json,
      'enabled_model_ids',
      'Project watermarking update',
      _modelList,
    ),
  );

  @override
  void validate() {
    source?.validate();
    if (source == ProjectTextWatermarkingSource.organizationDefault &&
            enabledModelIds != null ||
        source == ProjectTextWatermarkingSource.projectOverride &&
            enabledModelIds == null) {
      throw const FormatException(
        'A project watermarking override needs a model list; inheritance omits it',
      );
    }
    _validateModelCount(enabledModelIds);
  }

  @override
  Map<String, dynamic> toJson() => {
    if (source != null) 'source': source!.toJson(),
    'enabled_model_ids': ?enabledModelIds,
  };

  /// Copies this value, retaining fields that are omitted.
  UpdateProjectTextWatermarkingRequest copyWith({
    Object? source = unsetCopyWithValue,
    Object? enabledModelIds = unsetCopyWithValue,
  }) => UpdateProjectTextWatermarkingRequest(
    source: identical(source, unsetCopyWithValue)
        ? this.source
        : source as ProjectTextWatermarkingSource?,
    enabledModelIds: identical(enabledModelIds, unsetCopyWithValue)
        ? this.enabledModelIds
        : copyListValue<String>(enabledModelIds),
  );
}

List<String> _modelList(Object? value, String context) => adminList(
  value,
  context,
).map((item) => adminString(item, context)).toList();

void _validateModelCount(List<String>? modelIds) {
  if (modelIds != null && modelIds.toSet().length > 100) {
    throw const FormatException(
      'Watermarking accepts at most 100 distinct model IDs',
    );
  }
}
