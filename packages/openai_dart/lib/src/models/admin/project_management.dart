part of 'management.dart';

/// Immutable Admin response for `ProjectGroupDeletedResource`.
final class AdminProjectGroupDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectGroupDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectGroupDeleted.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminProjectGroupDeleted.deleted',
        adminBool,
      )! {
    if (object != 'project.group.deleted') {
      throw const FormatException('Invalid AdminProjectGroupDeleted.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ProjectModelPermissionsDeleteResponse`.
final class AdminProjectModelPermissionsDeleteResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectModelPermissionsDeleteResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectModelPermissionsDeleteResponse.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminProjectModelPermissionsDeleteResponse.deleted',
        adminBool,
      )! {
    if (object != 'project.model_permissions.deleted') {
      throw const FormatException(
        'Invalid AdminProjectModelPermissionsDeleteResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ProjectServiceAccountDeleteResponse`.
final class AdminProjectServiceAccountDeleteResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccountDeleteResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectServiceAccountDeleteResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminProjectServiceAccountDeleteResponse.id',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminProjectServiceAccountDeleteResponse.deleted',
        adminBool,
      )! {
    if (object != 'organization.project.service_account.deleted') {
      throw const FormatException(
        'Invalid AdminProjectServiceAccountDeleteResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ProjectUserDeleteResponse`.
final class AdminProjectUserDeleteResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectUserDeleteResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectUserDeleteResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminProjectUserDeleteResponse.id',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminProjectUserDeleteResponse.deleted',
        adminBool,
      )! {
    if (object != 'organization.project.user.deleted') {
      throw const FormatException(
        'Invalid AdminProjectUserDeleteResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ProjectListResponse`.
final class AdminProjectListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminProjectListResponse.data',
        (v, c) => List<AdminProject>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminProject.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminProjectListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminProjectListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminProjectListResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException('Invalid AdminProjectListResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminProject> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `Project`.
final class AdminProject extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProject.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminProject.id', adminString)!,
      object = adminRequired(
        json,
        'object',
        'AdminProject.object',
        adminString,
      )!,
      name = adminOptional(
        json,
        'name',
        'AdminProject.name',
        adminString,
        nullable: true,
      ),
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminProject.createdAt',
        adminInt,
      )!,
      archivedAt = adminOptional(
        json,
        'archived_at',
        'AdminProject.archivedAt',
        adminInt,
        nullable: true,
      ),
      status = adminOptional(
        json,
        'status',
        'AdminProject.status',
        adminString,
        nullable: true,
      ),
      externalKeyId = adminOptional(
        json,
        'external_key_id',
        'AdminProject.externalKeyId',
        adminString,
        nullable: true,
      ),
      residency = adminOptional(
        json,
        'residency',
        'AdminProject.residency',
        adminString,
      ),
      accessPrograms = adminOptional(
        json,
        'access_programs',
        'AdminProject.accessPrograms',
        (v, c) => AdminProjectAccessPrograms.fromJson(adminObject(v, c)),
      ) {
    if (object != 'organization.project') {
      throw const FormatException('Invalid AdminProject.object');
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `object`.
  final String object;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `archived_at`.
  final int? archivedAt;

  /// Wire field `status`.
  final String? status;

  /// Wire field `external_key_id`.
  final String? externalKeyId;

  /// Wire field `residency`.
  final String? residency;

  /// Wire field `access_programs`.
  final AdminProjectAccessPrograms? accessPrograms;
}

/// Immutable Admin response for `PublicProjectAccessPrograms`.
final class AdminProjectAccessPrograms extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectAccessPrograms.fromJson(super.json)
    : cyber = adminRequired(
        json,
        'cyber',
        'AdminProjectAccessPrograms.cyber',
        adminString,
      )!;

  /// Wire field `cyber`.
  final String cyber;
}

/// Immutable Admin response for `ProjectApiKeyExpiryPolicyResource`.
final class AdminProjectApiKeyExpiryPolicy extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectApiKeyExpiryPolicy.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectApiKeyExpiryPolicy.object',
        adminString,
      )!,
      maxExpirySeconds = adminRequired(
        json,
        'max_expiry_seconds',
        'AdminProjectApiKeyExpiryPolicy.maxExpirySeconds',
        adminInt,
        nullable: true,
      ),
      effectiveMaxExpirySeconds = adminRequired(
        json,
        'effective_max_expiry_seconds',
        'AdminProjectApiKeyExpiryPolicy.effectiveMaxExpirySeconds',
        (v, c) => AdminEffectiveApiKeyExpiryLimit.fromJson(adminObject(v, c)),
        nullable: true,
      ) {
    if (object != 'project.api_key_expiry_policy') {
      throw const FormatException(
        'Invalid AdminProjectApiKeyExpiryPolicy.object',
      );
    }
    if (maxExpirySeconds case final maxExpirySeconds?) {
      if (maxExpirySeconds < 1) {
        throw const FormatException(
          'Invalid AdminProjectApiKeyExpiryPolicy.maxExpirySeconds',
        );
      }
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `max_expiry_seconds`.
  final int? maxExpirySeconds;

  /// Wire field `effective_max_expiry_seconds`.
  final AdminEffectiveApiKeyExpiryLimit? effectiveMaxExpirySeconds;
}

/// Immutable Admin response for `EffectiveApiKeyExpiryLimit`.
final class AdminEffectiveApiKeyExpiryLimit extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminEffectiveApiKeyExpiryLimit.fromJson(super.json)
    : value = adminRequired(
        json,
        'value',
        'AdminEffectiveApiKeyExpiryLimit.value',
        adminInt,
      )!,
      source = adminRequired(
        json,
        'source',
        'AdminEffectiveApiKeyExpiryLimit.source',
        adminString,
      )! {
    if (value < 1) {
      throw const FormatException(
        'Invalid AdminEffectiveApiKeyExpiryLimit.value',
      );
    }
  }

  /// Wire field `value`.
  final int value;

  /// Wire field `source`.
  final String source;
}

/// Immutable Admin response for `ProjectDataRetention`.
final class AdminProjectDataRetention extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectDataRetention.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectDataRetention.object',
        adminString,
      )!,
      type = adminRequired(
        json,
        'type',
        'AdminProjectDataRetention.type',
        adminString,
      )! {
    if (object != 'project.data_retention') {
      throw const FormatException('Invalid AdminProjectDataRetention.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `type`.
  final String type;
}

/// Immutable Admin response for `ProjectGroupListResource`.
final class AdminProjectGroupList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectGroupList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectGroupList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminProjectGroupList.data',
        (v, c) => List<AdminProjectGroup>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminProjectGroup.fromJson(adminObject(item, c))),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminProjectGroupList.hasMore',
        adminBool,
      )!,
      next = adminRequired(
        json,
        'next',
        'AdminProjectGroupList.next',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminProjectGroupList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminProjectGroup> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `next`.
  final String? next;
}

/// Immutable Admin response for `ProjectGroup`.
final class AdminProjectGroup extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectGroup.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectGroup.object',
        adminString,
      )!,
      projectId = adminRequired(
        json,
        'project_id',
        'AdminProjectGroup.projectId',
        adminString,
      )!,
      groupId = adminRequired(
        json,
        'group_id',
        'AdminProjectGroup.groupId',
        adminString,
      )!,
      groupName = adminRequired(
        json,
        'group_name',
        'AdminProjectGroup.groupName',
        adminString,
      )!,
      groupType = adminRequired(
        json,
        'group_type',
        'AdminProjectGroup.groupType',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminProjectGroup.createdAt',
        adminInt,
      )! {
    if (object != 'project.group') {
      throw const FormatException('Invalid AdminProjectGroup.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `project_id`.
  final String projectId;

  /// Wire field `group_id`.
  final String groupId;

  /// Wire field `group_name`.
  final String groupName;

  /// Wire field `group_type`.
  final String groupType;

  /// Wire field `created_at`.
  final int createdAt;
}

/// Immutable Admin response for `ProjectHostedToolPermissions`.
final class AdminProjectHostedToolPermissions extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectHostedToolPermissions.fromJson(super.json)
    : fileSearch = adminRequired(
        json,
        'file_search',
        'AdminProjectHostedToolPermissions.fileSearch',
        (v, c) => AdminHostedToolPermission.fromJson(adminObject(v, c)),
      )!,
      webSearch = adminRequired(
        json,
        'web_search',
        'AdminProjectHostedToolPermissions.webSearch',
        (v, c) => AdminHostedToolPermission.fromJson(adminObject(v, c)),
      )!,
      imageGeneration = adminRequired(
        json,
        'image_generation',
        'AdminProjectHostedToolPermissions.imageGeneration',
        (v, c) => AdminHostedToolPermission.fromJson(adminObject(v, c)),
      )!,
      mcp = adminRequired(
        json,
        'mcp',
        'AdminProjectHostedToolPermissions.mcp',
        (v, c) => AdminHostedToolPermission.fromJson(adminObject(v, c)),
      )!,
      codeInterpreter = adminRequired(
        json,
        'code_interpreter',
        'AdminProjectHostedToolPermissions.codeInterpreter',
        (v, c) => AdminHostedToolPermission.fromJson(adminObject(v, c)),
      )!;

  /// Wire field `file_search`.
  final AdminHostedToolPermission fileSearch;

  /// Wire field `web_search`.
  final AdminHostedToolPermission webSearch;

  /// Wire field `image_generation`.
  final AdminHostedToolPermission imageGeneration;

  /// Wire field `mcp`.
  final AdminHostedToolPermission mcp;

  /// Wire field `code_interpreter`.
  final AdminHostedToolPermission codeInterpreter;
}

/// Immutable Admin response for `HostedToolPermission`.
final class AdminHostedToolPermission extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminHostedToolPermission.fromJson(super.json)
    : enabled = adminRequired(
        json,
        'enabled',
        'AdminHostedToolPermission.enabled',
        adminBool,
      )!;

  /// Wire field `enabled`.
  final bool enabled;
}

/// Immutable Admin response for `ProjectModelPermissions`.
final class AdminProjectModelPermissions extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectModelPermissions.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectModelPermissions.object',
        adminString,
      )!,
      mode = adminRequired(
        json,
        'mode',
        'AdminProjectModelPermissions.mode',
        adminString,
      )!,
      modelIds = adminRequired(
        json,
        'model_ids',
        'AdminProjectModelPermissions.modelIds',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )! {
    if (object != 'project.model_permissions') {
      throw const FormatException(
        'Invalid AdminProjectModelPermissions.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `mode`.
  final String mode;

  /// Wire field `model_ids`.
  final List<String> modelIds;
}

/// Immutable Admin response for `ProjectRateLimitListResponse`.
final class AdminProjectRateLimitListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectRateLimitListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectRateLimitListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminProjectRateLimitListResponse.data',
        (v, c) => List<AdminProjectRateLimit>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminProjectRateLimit.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminProjectRateLimitListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminProjectRateLimitListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminProjectRateLimitListResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminProjectRateLimitListResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminProjectRateLimit> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `ProjectRateLimit`.
final class AdminProjectRateLimit extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectRateLimit.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectRateLimit.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminProjectRateLimit.id', adminString)!,
      model = adminRequired(
        json,
        'model',
        'AdminProjectRateLimit.model',
        adminString,
      )!,
      maxRequestsPer1Minute = adminRequired(
        json,
        'max_requests_per_1_minute',
        'AdminProjectRateLimit.maxRequestsPer1Minute',
        adminInt,
      )!,
      maxTokensPer1Minute = adminRequired(
        json,
        'max_tokens_per_1_minute',
        'AdminProjectRateLimit.maxTokensPer1Minute',
        adminInt,
      )!,
      maxImagesPer1Minute = adminOptional(
        json,
        'max_images_per_1_minute',
        'AdminProjectRateLimit.maxImagesPer1Minute',
        adminInt,
      ),
      maxAudioMegabytesPer1Minute = adminOptional(
        json,
        'max_audio_megabytes_per_1_minute',
        'AdminProjectRateLimit.maxAudioMegabytesPer1Minute',
        adminInt,
      ),
      maxRequestsPer1Day = adminOptional(
        json,
        'max_requests_per_1_day',
        'AdminProjectRateLimit.maxRequestsPer1Day',
        adminInt,
      ),
      batch1DayMaxInputTokens = adminOptional(
        json,
        'batch_1_day_max_input_tokens',
        'AdminProjectRateLimit.batch1DayMaxInputTokens',
        adminInt,
      ) {
    if (object != 'project.rate_limit') {
      throw const FormatException('Invalid AdminProjectRateLimit.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `model`.
  final String model;

  /// Wire field `max_requests_per_1_minute`.
  final int maxRequestsPer1Minute;

  /// Wire field `max_tokens_per_1_minute`.
  final int maxTokensPer1Minute;

  /// Wire field `max_images_per_1_minute`.
  final int? maxImagesPer1Minute;

  /// Wire field `max_audio_megabytes_per_1_minute`.
  final int? maxAudioMegabytesPer1Minute;

  /// Wire field `max_requests_per_1_day`.
  final int? maxRequestsPer1Day;

  /// Wire field `batch_1_day_max_input_tokens`.
  final int? batch1DayMaxInputTokens;
}

/// Immutable Admin response for `ProjectServiceAccountListResponse`.
final class AdminProjectServiceAccountListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccountListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectServiceAccountListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminProjectServiceAccountListResponse.data',
        (v, c) => List<AdminProjectServiceAccount>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminProjectServiceAccount.fromJson(adminObject(item, c)),
          ),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminProjectServiceAccountListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminProjectServiceAccountListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminProjectServiceAccountListResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminProjectServiceAccountListResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminProjectServiceAccount> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `ProjectServiceAccount`.
final class AdminProjectServiceAccount extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccount.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectServiceAccount.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminProjectServiceAccount.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminProjectServiceAccount.name',
        adminString,
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminProjectServiceAccount.role',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminProjectServiceAccount.createdAt',
        adminInt,
      )! {
    if (object != 'organization.project.service_account') {
      throw const FormatException('Invalid AdminProjectServiceAccount.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `role`.
  final String role;

  /// Wire field `created_at`.
  final int createdAt;
}

/// Immutable Admin response for `ProjectUserListResponse`.
final class AdminProjectUserListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectUserListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectUserListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminProjectUserListResponse.data',
        (v, c) => List<AdminProjectUser>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminProjectUser.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminProjectUserListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminProjectUserListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminProjectUserListResponse.hasMore',
        adminBool,
      )!;

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminProjectUser> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `ProjectUser`.
final class AdminProjectUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectUser.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectUser.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminProjectUser.id', adminString)!,
      name = adminOptional(
        json,
        'name',
        'AdminProjectUser.name',
        adminString,
        nullable: true,
      ),
      email = adminOptional(
        json,
        'email',
        'AdminProjectUser.email',
        adminString,
        nullable: true,
      ),
      role = adminRequired(json, 'role', 'AdminProjectUser.role', adminString)!,
      addedAt = adminRequired(
        json,
        'added_at',
        'AdminProjectUser.addedAt',
        adminInt,
      )! {
    if (object != 'organization.project.user') {
      throw const FormatException('Invalid AdminProjectUser.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `email`.
  final String? email;

  /// Wire field `role`.
  final String role;

  /// Wire field `added_at`.
  final int addedAt;
}

/// Validated Admin parameters for `ProjectCreateRequest`.
final class AdminProjectCreateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectCreateRequest({
    required String name,
    String? geography,
    bool clearGeography = false,
    String? residency,
    bool clearResidency = false,
    String? externalKeyId,
    bool clearExternalKeyId = false,
  }) => AdminProjectCreateRequest.fromJson({
    'name': name,
    if (clearGeography) 'geography': null else 'geography': ?geography,
    if (clearResidency) 'residency': null else 'residency': ?residency,
    if (clearExternalKeyId)
      'external_key_id': null
    else
      'external_key_id': ?externalKeyId,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectCreateRequest copyWith({
    String? name,
    Object? geography = unsetCopyWithValue,
    bool? clearGeography,
    Object? residency = unsetCopyWithValue,
    bool? clearResidency,
    Object? externalKeyId = unsetCopyWithValue,
    bool? clearExternalKeyId,
  }) => AdminProjectCreateRequest(
    name: name ?? this.name,
    geography: adminCopy<String>(
      geography,
      this.geography,
      'AdminProjectCreateRequest.geography',
    ),
    clearGeography:
        clearGeography ??
        (identical(geography, unsetCopyWithValue)
            ? toJson().containsKey('geography') && this.geography == null
            : geography == null),
    residency: adminCopy<String>(
      residency,
      this.residency,
      'AdminProjectCreateRequest.residency',
    ),
    clearResidency:
        clearResidency ??
        (identical(residency, unsetCopyWithValue)
            ? toJson().containsKey('residency') && this.residency == null
            : residency == null),
    externalKeyId: adminCopy<String>(
      externalKeyId,
      this.externalKeyId,
      'AdminProjectCreateRequest.externalKeyId',
    ),
    clearExternalKeyId:
        clearExternalKeyId ??
        (identical(externalKeyId, unsetCopyWithValue)
            ? toJson().containsKey('external_key_id') &&
                  this.externalKeyId == null
            : externalKeyId == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectCreateRequest.fromJson(Map<String, dynamic> json)
    : name = adminRequired(
        json,
        'name',
        'AdminProjectCreateRequest.name',
        adminString,
      )!,
      geography = adminOptional(
        json,
        'geography',
        'AdminProjectCreateRequest.geography',
        adminString,
        nullable: true,
      ),
      residency = adminOptional(
        json,
        'residency',
        'AdminProjectCreateRequest.residency',
        adminString,
        nullable: true,
      ),
      externalKeyId = adminOptional(
        json,
        'external_key_id',
        'AdminProjectCreateRequest.externalKeyId',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'name',
        'geography',
        'residency',
        'external_key_id',
      ].contains(key),
    )) {
      throw const FormatException('Unknown AdminProjectCreateRequest field');
    }
    if (residency case final residency?) {
      if (!const [
        'GLOBAL',
        'US_STORAGE_PROCESSING',
        'EU_STORAGE_PROCESSING',
        'JP_STORAGE',
        'JP_STORAGE_PROCESSING',
        'KR_STORAGE',
        'CA_STORAGE',
        'SG_STORAGE',
        'IN_STORAGE',
        'IN_STORAGE_PROCESSING',
        'AU_STORAGE',
        'AU_STORAGE_PROCESSING',
        'GB_STORAGE',
        'AE_STORAGE',
        'AE_STORAGE_PROCESSING',
      ].contains(residency)) {
        throw const FormatException(
          'Invalid AdminProjectCreateRequest.residency',
        );
      }
    }
    if (json.containsKey('geography') && json.containsKey('residency')) {
      throw const FormatException('Use one project residency setting');
    }
  }

  /// Wire field `name`.
  final String name;

  /// Wire field `geography`.
  final String? geography;

  /// Wire field `residency`. Accepts `GLOBAL`, `US_STORAGE_PROCESSING`, `EU_STORAGE_PROCESSING`, `JP_STORAGE`, `JP_STORAGE_PROCESSING`, `KR_STORAGE`, `CA_STORAGE`, `SG_STORAGE`, `IN_STORAGE`, `IN_STORAGE_PROCESSING`, `AU_STORAGE`, `AU_STORAGE_PROCESSING`, `GB_STORAGE`, `AE_STORAGE`, `AE_STORAGE_PROCESSING`.
  final String? residency;

  /// Wire field `external_key_id`.
  final String? externalKeyId;
}

/// Validated Admin parameters for `ProjectUpdateRequest`.
final class AdminProjectUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectUpdateRequest({
    AdminUpdateProjectAccessProgramsParam? accessPrograms,
    String? name,
    bool clearName = false,
    String? externalKeyId,
    bool clearExternalKeyId = false,
    String? geography,
    bool clearGeography = false,
  }) => AdminProjectUpdateRequest.fromJson({
    if (accessPrograms != null) 'access_programs': accessPrograms.toJson(),
    if (clearName) 'name': null else 'name': ?name,
    if (clearExternalKeyId)
      'external_key_id': null
    else
      'external_key_id': ?externalKeyId,
    if (clearGeography) 'geography': null else 'geography': ?geography,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectUpdateRequest copyWith({
    Object? accessPrograms = unsetCopyWithValue,
    Object? name = unsetCopyWithValue,
    bool? clearName,
    Object? externalKeyId = unsetCopyWithValue,
    bool? clearExternalKeyId,
    Object? geography = unsetCopyWithValue,
    bool? clearGeography,
  }) => AdminProjectUpdateRequest(
    accessPrograms: adminCopy<AdminUpdateProjectAccessProgramsParam>(
      accessPrograms,
      this.accessPrograms,
      'AdminProjectUpdateRequest.accessPrograms',
    ),
    name: adminCopy<String>(name, this.name, 'AdminProjectUpdateRequest.name'),
    clearName:
        clearName ??
        (identical(name, unsetCopyWithValue)
            ? toJson().containsKey('name') && this.name == null
            : name == null),
    externalKeyId: adminCopy<String>(
      externalKeyId,
      this.externalKeyId,
      'AdminProjectUpdateRequest.externalKeyId',
    ),
    clearExternalKeyId:
        clearExternalKeyId ??
        (identical(externalKeyId, unsetCopyWithValue)
            ? toJson().containsKey('external_key_id') &&
                  this.externalKeyId == null
            : externalKeyId == null),
    geography: adminCopy<String>(
      geography,
      this.geography,
      'AdminProjectUpdateRequest.geography',
    ),
    clearGeography:
        clearGeography ??
        (identical(geography, unsetCopyWithValue)
            ? toJson().containsKey('geography') && this.geography == null
            : geography == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectUpdateRequest.fromJson(Map<String, dynamic> json)
    : accessPrograms = adminOptional(
        json,
        'access_programs',
        'AdminProjectUpdateRequest.accessPrograms',
        (v, c) =>
            AdminUpdateProjectAccessProgramsParam.fromJson(adminObject(v, c)),
      ),
      name = adminOptional(
        json,
        'name',
        'AdminProjectUpdateRequest.name',
        adminString,
        nullable: true,
      ),
      externalKeyId = adminOptional(
        json,
        'external_key_id',
        'AdminProjectUpdateRequest.externalKeyId',
        adminString,
        nullable: true,
      ),
      geography = adminOptional(
        json,
        'geography',
        'AdminProjectUpdateRequest.geography',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'access_programs',
        'name',
        'external_key_id',
        'geography',
      ].contains(key),
    )) {
      throw const FormatException('Unknown AdminProjectUpdateRequest field');
    }
    if (json.containsKey('access_programs') &&
        json.containsKey('external_key_id')) {
      throw const FormatException('Update access and external key separately');
    }
  }

  /// Wire field `access_programs`.
  final AdminUpdateProjectAccessProgramsParam? accessPrograms;

  /// Wire field `name`.
  final String? name;

  /// Wire field `external_key_id`.
  final String? externalKeyId;

  /// Wire field `geography`.
  final String? geography;
}

/// Validated Admin parameters for `UpdateProjectAccessProgramsParam`.
final class AdminUpdateProjectAccessProgramsParam extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateProjectAccessProgramsParam({String? cyber}) =>
      AdminUpdateProjectAccessProgramsParam.fromJson({'cyber': ?cyber});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateProjectAccessProgramsParam copyWith({
    Object? cyber = unsetCopyWithValue,
  }) => AdminUpdateProjectAccessProgramsParam(
    cyber: adminCopy<String>(
      cyber,
      this.cyber,
      'AdminUpdateProjectAccessProgramsParam.cyber',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateProjectAccessProgramsParam.fromJson(Map<String, dynamic> json)
    : cyber = adminOptional(
        json,
        'cyber',
        'AdminUpdateProjectAccessProgramsParam.cyber',
        adminString,
      ),
      super(json) {
    if (json.keys.any((key) => !const ['cyber'].contains(key))) {
      throw const FormatException(
        'Unknown AdminUpdateProjectAccessProgramsParam field',
      );
    }
    if (cyber case final cyber?) {
      if (!const ['standard', 'daybreak_blue'].contains(cyber)) {
        throw const FormatException(
          'Invalid AdminUpdateProjectAccessProgramsParam.cyber',
        );
      }
    }
  }

  /// Wire field `cyber`. Accepts `standard`, `daybreak_blue`.
  final String? cyber;
}

/// Validated Admin parameters for `UpdateProjectDataRetentionBody`.
final class AdminUpdateProjectDataRetentionBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateProjectDataRetentionBody({
    required String retentionType,
  }) => AdminUpdateProjectDataRetentionBody.fromJson({
    'retention_type': retentionType,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateProjectDataRetentionBody copyWith({String? retentionType}) =>
      AdminUpdateProjectDataRetentionBody(
        retentionType: retentionType ?? this.retentionType,
      );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateProjectDataRetentionBody.fromJson(Map<String, dynamic> json)
    : retentionType = adminRequired(
        json,
        'retention_type',
        'AdminUpdateProjectDataRetentionBody.retentionType',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['retention_type'].contains(key))) {
      throw const FormatException(
        'Unknown AdminUpdateProjectDataRetentionBody field',
      );
    }
    if (!const [
      'organization_default',
      'none',
      'zero_data_retention',
      'modified_abuse_monitoring',
      'enhanced_zero_data_retention',
      'enhanced_modified_abuse_monitoring',
    ].contains(retentionType)) {
      throw const FormatException(
        'Invalid AdminUpdateProjectDataRetentionBody.retentionType',
      );
    }
  }

  /// Wire field `retention_type`. Accepts `organization_default`, `none`, `zero_data_retention`, `modified_abuse_monitoring`, `enhanced_zero_data_retention`, `enhanced_modified_abuse_monitoring`.
  final String retentionType;
}

/// Validated Admin parameters for `InviteProjectGroupBody`.
final class AdminInviteProjectGroupBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminInviteProjectGroupBody({
    required String groupId,
    required String role,
  }) =>
      AdminInviteProjectGroupBody.fromJson({'group_id': groupId, 'role': role});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminInviteProjectGroupBody copyWith({String? groupId, String? role}) =>
      AdminInviteProjectGroupBody(
        groupId: groupId ?? this.groupId,
        role: role ?? this.role,
      );

  /// Validates the wire fields and snapshots nested data.
  AdminInviteProjectGroupBody.fromJson(Map<String, dynamic> json)
    : groupId = adminRequired(
        json,
        'group_id',
        'AdminInviteProjectGroupBody.groupId',
        adminString,
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminInviteProjectGroupBody.role',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['group_id', 'role'].contains(key))) {
      throw const FormatException('Unknown AdminInviteProjectGroupBody field');
    }
  }

  /// Wire field `group_id`.
  final String groupId;

  /// Wire field `role`.
  final String role;
}

/// Validated Admin parameters for `ProjectHostedToolPermissionsUpdateRequest`.
final class AdminProjectHostedToolPermissionsUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectHostedToolPermissionsUpdateRequest({
    AdminHostedToolPermissionUpdate? fileSearch,
    bool clearFileSearch = false,
    AdminHostedToolPermissionUpdate? webSearch,
    bool clearWebSearch = false,
    AdminHostedToolPermissionUpdate? imageGeneration,
    bool clearImageGeneration = false,
    AdminHostedToolPermissionUpdate? mcp,
    bool clearMcp = false,
    AdminHostedToolPermissionUpdate? codeInterpreter,
    bool clearCodeInterpreter = false,
  }) => AdminProjectHostedToolPermissionsUpdateRequest.fromJson({
    if (clearFileSearch)
      'file_search': null
    else if (fileSearch != null)
      'file_search': fileSearch.toJson(),
    if (clearWebSearch)
      'web_search': null
    else if (webSearch != null)
      'web_search': webSearch.toJson(),
    if (clearImageGeneration)
      'image_generation': null
    else if (imageGeneration != null)
      'image_generation': imageGeneration.toJson(),
    if (clearMcp) 'mcp': null else if (mcp != null) 'mcp': mcp.toJson(),
    if (clearCodeInterpreter)
      'code_interpreter': null
    else if (codeInterpreter != null)
      'code_interpreter': codeInterpreter.toJson(),
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectHostedToolPermissionsUpdateRequest copyWith({
    Object? fileSearch = unsetCopyWithValue,
    bool? clearFileSearch,
    Object? webSearch = unsetCopyWithValue,
    bool? clearWebSearch,
    Object? imageGeneration = unsetCopyWithValue,
    bool? clearImageGeneration,
    Object? mcp = unsetCopyWithValue,
    bool? clearMcp,
    Object? codeInterpreter = unsetCopyWithValue,
    bool? clearCodeInterpreter,
  }) => AdminProjectHostedToolPermissionsUpdateRequest(
    fileSearch: adminCopy<AdminHostedToolPermissionUpdate>(
      fileSearch,
      this.fileSearch,
      'AdminProjectHostedToolPermissionsUpdateRequest.fileSearch',
    ),
    clearFileSearch:
        clearFileSearch ??
        (identical(fileSearch, unsetCopyWithValue)
            ? toJson().containsKey('file_search') && this.fileSearch == null
            : fileSearch == null),
    webSearch: adminCopy<AdminHostedToolPermissionUpdate>(
      webSearch,
      this.webSearch,
      'AdminProjectHostedToolPermissionsUpdateRequest.webSearch',
    ),
    clearWebSearch:
        clearWebSearch ??
        (identical(webSearch, unsetCopyWithValue)
            ? toJson().containsKey('web_search') && this.webSearch == null
            : webSearch == null),
    imageGeneration: adminCopy<AdminHostedToolPermissionUpdate>(
      imageGeneration,
      this.imageGeneration,
      'AdminProjectHostedToolPermissionsUpdateRequest.imageGeneration',
    ),
    clearImageGeneration:
        clearImageGeneration ??
        (identical(imageGeneration, unsetCopyWithValue)
            ? toJson().containsKey('image_generation') &&
                  this.imageGeneration == null
            : imageGeneration == null),
    mcp: adminCopy<AdminHostedToolPermissionUpdate>(
      mcp,
      this.mcp,
      'AdminProjectHostedToolPermissionsUpdateRequest.mcp',
    ),
    clearMcp:
        clearMcp ??
        (identical(mcp, unsetCopyWithValue)
            ? toJson().containsKey('mcp') && this.mcp == null
            : mcp == null),
    codeInterpreter: adminCopy<AdminHostedToolPermissionUpdate>(
      codeInterpreter,
      this.codeInterpreter,
      'AdminProjectHostedToolPermissionsUpdateRequest.codeInterpreter',
    ),
    clearCodeInterpreter:
        clearCodeInterpreter ??
        (identical(codeInterpreter, unsetCopyWithValue)
            ? toJson().containsKey('code_interpreter') &&
                  this.codeInterpreter == null
            : codeInterpreter == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectHostedToolPermissionsUpdateRequest.fromJson(
    Map<String, dynamic> json,
  ) : fileSearch = adminOptional(
        json,
        'file_search',
        'AdminProjectHostedToolPermissionsUpdateRequest.fileSearch',
        (v, c) => AdminHostedToolPermissionUpdate.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      webSearch = adminOptional(
        json,
        'web_search',
        'AdminProjectHostedToolPermissionsUpdateRequest.webSearch',
        (v, c) => AdminHostedToolPermissionUpdate.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      imageGeneration = adminOptional(
        json,
        'image_generation',
        'AdminProjectHostedToolPermissionsUpdateRequest.imageGeneration',
        (v, c) => AdminHostedToolPermissionUpdate.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      mcp = adminOptional(
        json,
        'mcp',
        'AdminProjectHostedToolPermissionsUpdateRequest.mcp',
        (v, c) => AdminHostedToolPermissionUpdate.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      codeInterpreter = adminOptional(
        json,
        'code_interpreter',
        'AdminProjectHostedToolPermissionsUpdateRequest.codeInterpreter',
        (v, c) => AdminHostedToolPermissionUpdate.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'file_search',
        'web_search',
        'image_generation',
        'mcp',
        'code_interpreter',
      ].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminProjectHostedToolPermissionsUpdateRequest field',
      );
    }
  }

  /// Wire field `file_search`.
  final AdminHostedToolPermissionUpdate? fileSearch;

  /// Wire field `web_search`.
  final AdminHostedToolPermissionUpdate? webSearch;

  /// Wire field `image_generation`.
  final AdminHostedToolPermissionUpdate? imageGeneration;

  /// Wire field `mcp`.
  final AdminHostedToolPermissionUpdate? mcp;

  /// Wire field `code_interpreter`.
  final AdminHostedToolPermissionUpdate? codeInterpreter;
}

/// Validated Admin parameters for `HostedToolPermissionUpdate`.
final class AdminHostedToolPermissionUpdate extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminHostedToolPermissionUpdate({required bool enabled}) =>
      AdminHostedToolPermissionUpdate.fromJson({'enabled': enabled});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminHostedToolPermissionUpdate copyWith({bool? enabled}) =>
      AdminHostedToolPermissionUpdate(enabled: enabled ?? this.enabled);

  /// Validates the wire fields and snapshots nested data.
  AdminHostedToolPermissionUpdate.fromJson(Map<String, dynamic> json)
    : enabled = adminRequired(
        json,
        'enabled',
        'AdminHostedToolPermissionUpdate.enabled',
        adminBool,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['enabled'].contains(key))) {
      throw const FormatException(
        'Unknown AdminHostedToolPermissionUpdate field',
      );
    }
  }

  /// Wire field `enabled`.
  final bool enabled;
}

/// Validated Admin parameters for `ProjectModelPermissionsUpdateRequest`.
final class AdminProjectModelPermissionsUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectModelPermissionsUpdateRequest({
    required String mode,
    required List<String> modelIds,
  }) => AdminProjectModelPermissionsUpdateRequest.fromJson({
    'mode': mode,
    'model_ids': modelIds,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectModelPermissionsUpdateRequest copyWith({
    String? mode,
    List<String>? modelIds,
  }) => AdminProjectModelPermissionsUpdateRequest(
    mode: mode ?? this.mode,
    modelIds: modelIds ?? this.modelIds,
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectModelPermissionsUpdateRequest.fromJson(Map<String, dynamic> json)
    : mode = adminRequired(
        json,
        'mode',
        'AdminProjectModelPermissionsUpdateRequest.mode',
        adminString,
      )!,
      modelIds = adminRequired(
        json,
        'model_ids',
        'AdminProjectModelPermissionsUpdateRequest.modelIds',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['mode', 'model_ids'].contains(key))) {
      throw const FormatException(
        'Unknown AdminProjectModelPermissionsUpdateRequest field',
      );
    }
    if (!const ['allow_list', 'deny_list'].contains(mode)) {
      throw const FormatException(
        'Invalid AdminProjectModelPermissionsUpdateRequest.mode',
      );
    }
  }

  /// Wire field `mode`. Accepts `allow_list`, `deny_list`.
  final String mode;

  /// Wire field `model_ids`.
  final List<String> modelIds;
}

/// Validated Admin parameters for `ProjectRateLimitUpdateRequest`.
final class AdminProjectRateLimitUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectRateLimitUpdateRequest({
    int? maxRequestsPer1Minute,
    int? maxTokensPer1Minute,
    int? maxImagesPer1Minute,
    int? maxAudioMegabytesPer1Minute,
    int? maxRequestsPer1Day,
    int? batch1DayMaxInputTokens,
  }) => AdminProjectRateLimitUpdateRequest.fromJson({
    'max_requests_per_1_minute': ?maxRequestsPer1Minute,
    'max_tokens_per_1_minute': ?maxTokensPer1Minute,
    'max_images_per_1_minute': ?maxImagesPer1Minute,
    'max_audio_megabytes_per_1_minute': ?maxAudioMegabytesPer1Minute,
    'max_requests_per_1_day': ?maxRequestsPer1Day,
    'batch_1_day_max_input_tokens': ?batch1DayMaxInputTokens,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectRateLimitUpdateRequest copyWith({
    Object? maxRequestsPer1Minute = unsetCopyWithValue,
    Object? maxTokensPer1Minute = unsetCopyWithValue,
    Object? maxImagesPer1Minute = unsetCopyWithValue,
    Object? maxAudioMegabytesPer1Minute = unsetCopyWithValue,
    Object? maxRequestsPer1Day = unsetCopyWithValue,
    Object? batch1DayMaxInputTokens = unsetCopyWithValue,
  }) => AdminProjectRateLimitUpdateRequest(
    maxRequestsPer1Minute: adminCopy<int>(
      maxRequestsPer1Minute,
      this.maxRequestsPer1Minute,
      'AdminProjectRateLimitUpdateRequest.maxRequestsPer1Minute',
    ),
    maxTokensPer1Minute: adminCopy<int>(
      maxTokensPer1Minute,
      this.maxTokensPer1Minute,
      'AdminProjectRateLimitUpdateRequest.maxTokensPer1Minute',
    ),
    maxImagesPer1Minute: adminCopy<int>(
      maxImagesPer1Minute,
      this.maxImagesPer1Minute,
      'AdminProjectRateLimitUpdateRequest.maxImagesPer1Minute',
    ),
    maxAudioMegabytesPer1Minute: adminCopy<int>(
      maxAudioMegabytesPer1Minute,
      this.maxAudioMegabytesPer1Minute,
      'AdminProjectRateLimitUpdateRequest.maxAudioMegabytesPer1Minute',
    ),
    maxRequestsPer1Day: adminCopy<int>(
      maxRequestsPer1Day,
      this.maxRequestsPer1Day,
      'AdminProjectRateLimitUpdateRequest.maxRequestsPer1Day',
    ),
    batch1DayMaxInputTokens: adminCopy<int>(
      batch1DayMaxInputTokens,
      this.batch1DayMaxInputTokens,
      'AdminProjectRateLimitUpdateRequest.batch1DayMaxInputTokens',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectRateLimitUpdateRequest.fromJson(Map<String, dynamic> json)
    : maxRequestsPer1Minute = adminOptional(
        json,
        'max_requests_per_1_minute',
        'AdminProjectRateLimitUpdateRequest.maxRequestsPer1Minute',
        adminInt,
      ),
      maxTokensPer1Minute = adminOptional(
        json,
        'max_tokens_per_1_minute',
        'AdminProjectRateLimitUpdateRequest.maxTokensPer1Minute',
        adminInt,
      ),
      maxImagesPer1Minute = adminOptional(
        json,
        'max_images_per_1_minute',
        'AdminProjectRateLimitUpdateRequest.maxImagesPer1Minute',
        adminInt,
      ),
      maxAudioMegabytesPer1Minute = adminOptional(
        json,
        'max_audio_megabytes_per_1_minute',
        'AdminProjectRateLimitUpdateRequest.maxAudioMegabytesPer1Minute',
        adminInt,
      ),
      maxRequestsPer1Day = adminOptional(
        json,
        'max_requests_per_1_day',
        'AdminProjectRateLimitUpdateRequest.maxRequestsPer1Day',
        adminInt,
      ),
      batch1DayMaxInputTokens = adminOptional(
        json,
        'batch_1_day_max_input_tokens',
        'AdminProjectRateLimitUpdateRequest.batch1DayMaxInputTokens',
        adminInt,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'max_requests_per_1_minute',
        'max_tokens_per_1_minute',
        'max_images_per_1_minute',
        'max_audio_megabytes_per_1_minute',
        'max_requests_per_1_day',
        'batch_1_day_max_input_tokens',
      ].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminProjectRateLimitUpdateRequest field',
      );
    }
  }

  /// Wire field `max_requests_per_1_minute`.
  final int? maxRequestsPer1Minute;

  /// Wire field `max_tokens_per_1_minute`.
  final int? maxTokensPer1Minute;

  /// Wire field `max_images_per_1_minute`.
  final int? maxImagesPer1Minute;

  /// Wire field `max_audio_megabytes_per_1_minute`.
  final int? maxAudioMegabytesPer1Minute;

  /// Wire field `max_requests_per_1_day`.
  final int? maxRequestsPer1Day;

  /// Wire field `batch_1_day_max_input_tokens`.
  final int? batch1DayMaxInputTokens;
}

/// Validated Admin parameters for `ProjectServiceAccountCreateRequest`.
final class AdminProjectServiceAccountCreateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectServiceAccountCreateRequest({
    AdminCreateSpendLimitParams? spendLimit,
    bool clearSpendLimit = false,
    required String name,
    bool? createServiceAccountOnly,
    bool clearCreateServiceAccountOnly = false,
    int? expiresInSeconds,
    bool clearExpiresInSeconds = false,
  }) => AdminProjectServiceAccountCreateRequest.fromJson({
    if (clearSpendLimit)
      'spend_limit': null
    else if (spendLimit != null)
      'spend_limit': spendLimit.toJson(),
    'name': name,
    if (clearCreateServiceAccountOnly)
      'create_service_account_only': null
    else
      'create_service_account_only': ?createServiceAccountOnly,
    if (clearExpiresInSeconds)
      'expires_in_seconds': null
    else
      'expires_in_seconds': ?expiresInSeconds,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectServiceAccountCreateRequest copyWith({
    Object? spendLimit = unsetCopyWithValue,
    bool? clearSpendLimit,
    String? name,
    Object? createServiceAccountOnly = unsetCopyWithValue,
    bool? clearCreateServiceAccountOnly,
    Object? expiresInSeconds = unsetCopyWithValue,
    bool? clearExpiresInSeconds,
  }) => AdminProjectServiceAccountCreateRequest(
    spendLimit: adminCopy<AdminCreateSpendLimitParams>(
      spendLimit,
      this.spendLimit,
      'AdminProjectServiceAccountCreateRequest.spendLimit',
    ),
    clearSpendLimit:
        clearSpendLimit ??
        (identical(spendLimit, unsetCopyWithValue)
            ? toJson().containsKey('spend_limit') && this.spendLimit == null
            : spendLimit == null),
    name: name ?? this.name,
    createServiceAccountOnly: adminCopy<bool>(
      createServiceAccountOnly,
      this.createServiceAccountOnly,
      'AdminProjectServiceAccountCreateRequest.createServiceAccountOnly',
    ),
    clearCreateServiceAccountOnly:
        clearCreateServiceAccountOnly ??
        (identical(createServiceAccountOnly, unsetCopyWithValue)
            ? toJson().containsKey('create_service_account_only') &&
                  this.createServiceAccountOnly == null
            : createServiceAccountOnly == null),
    expiresInSeconds: adminCopy<int>(
      expiresInSeconds,
      this.expiresInSeconds,
      'AdminProjectServiceAccountCreateRequest.expiresInSeconds',
    ),
    clearExpiresInSeconds:
        clearExpiresInSeconds ??
        (identical(expiresInSeconds, unsetCopyWithValue)
            ? toJson().containsKey('expires_in_seconds') &&
                  this.expiresInSeconds == null
            : expiresInSeconds == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccountCreateRequest.fromJson(Map<String, dynamic> json)
    : spendLimit = adminOptional(
        json,
        'spend_limit',
        'AdminProjectServiceAccountCreateRequest.spendLimit',
        (v, c) => AdminCreateSpendLimitParams.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      name = adminRequired(
        json,
        'name',
        'AdminProjectServiceAccountCreateRequest.name',
        adminString,
      )!,
      createServiceAccountOnly = adminOptional(
        json,
        'create_service_account_only',
        'AdminProjectServiceAccountCreateRequest.createServiceAccountOnly',
        adminBool,
        nullable: true,
      ),
      expiresInSeconds = adminOptional(
        json,
        'expires_in_seconds',
        'AdminProjectServiceAccountCreateRequest.expiresInSeconds',
        adminInt,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'spend_limit',
        'name',
        'create_service_account_only',
        'expires_in_seconds',
      ].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminProjectServiceAccountCreateRequest field',
      );
    }
    if (expiresInSeconds case final expiresInSeconds?) {
      if (expiresInSeconds < 1 || expiresInSeconds > 31536000) {
        throw const FormatException(
          'Invalid AdminProjectServiceAccountCreateRequest.expiresInSeconds',
        );
      }
    }
    if (createServiceAccountOnly == true &&
        (expiresInSeconds != null || spendLimit != null)) {
      throw const FormatException('Key settings require a service account key');
    }
  }

  /// Wire field `spend_limit`.
  final AdminCreateSpendLimitParams? spendLimit;

  /// Wire field `name`.
  final String name;

  /// Wire field `create_service_account_only`.
  final bool? createServiceAccountOnly;

  /// Wire field `expires_in_seconds`.
  final int? expiresInSeconds;
}

/// Validated Admin parameters for `CreateSpendLimitParams`.
final class AdminCreateSpendLimitParams extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminCreateSpendLimitParams({required int thresholdAmount}) =>
      AdminCreateSpendLimitParams.fromJson({
        'threshold_amount': thresholdAmount,
        'currency': 'USD',
        'interval': 'month',
      });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminCreateSpendLimitParams copyWith({int? thresholdAmount}) =>
      AdminCreateSpendLimitParams(
        thresholdAmount: thresholdAmount ?? this.thresholdAmount,
      );

  /// Validates the wire fields and snapshots nested data.
  AdminCreateSpendLimitParams.fromJson(Map<String, dynamic> json)
    : thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminCreateSpendLimitParams.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminCreateSpendLimitParams.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminCreateSpendLimitParams.interval',
        adminString,
      )!,
      super(json) {
    if (json.keys.any(
      (key) =>
          !const ['threshold_amount', 'currency', 'interval'].contains(key),
    )) {
      throw const FormatException('Unknown AdminCreateSpendLimitParams field');
    }
    if (thresholdAmount < 1) {
      throw const FormatException(
        'Invalid AdminCreateSpendLimitParams.thresholdAmount',
      );
    }
    if (currency != 'USD') {
      throw const FormatException(
        'Invalid AdminCreateSpendLimitParams.currency',
      );
    }
    if (interval != 'month') {
      throw const FormatException(
        'Invalid AdminCreateSpendLimitParams.interval',
      );
    }
  }

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`.
  final String currency;

  /// Wire field `interval`.
  final String interval;
}

/// Immutable Admin response for `ProjectServiceAccountCreateResponse`.
final class AdminProjectServiceAccountCreateResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccountCreateResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectServiceAccountCreateResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminProjectServiceAccountCreateResponse.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminProjectServiceAccountCreateResponse.name',
        adminString,
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminProjectServiceAccountCreateResponse.role',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminProjectServiceAccountCreateResponse.createdAt',
        adminInt,
      )!,
      apiKey = adminRequired(
        json,
        'api_key',
        'AdminProjectServiceAccountCreateResponse.apiKey',
        (v, c) => AdminProjectServiceAccountApiKey.fromJson(adminObject(v, c)),
        nullable: true,
      ) {
    if (object != 'organization.project.service_account') {
      throw const FormatException(
        'Invalid AdminProjectServiceAccountCreateResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `role`.
  final String role;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `api_key`.
  final AdminProjectServiceAccountApiKey? apiKey;
}

/// Immutable Admin response for `ProjectServiceAccountApiKey`.
final class AdminProjectServiceAccountApiKey extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectServiceAccountApiKey.fromJson(super.json)
    : spendLimit = adminOptional(
        json,
        'spend_limit',
        'AdminProjectServiceAccountApiKey.spendLimit',
        (v, c) => AdminApiKeySpendLimitBody.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      object = adminRequired(
        json,
        'object',
        'AdminProjectServiceAccountApiKey.object',
        adminString,
      )!,
      value = adminRequired(
        json,
        'value',
        'AdminProjectServiceAccountApiKey.value',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminProjectServiceAccountApiKey.name',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminProjectServiceAccountApiKey.createdAt',
        adminInt,
      )!,
      expiresAt = adminOptional(
        json,
        'expires_at',
        'AdminProjectServiceAccountApiKey.expiresAt',
        adminInt,
        nullable: true,
      ),
      id = adminRequired(
        json,
        'id',
        'AdminProjectServiceAccountApiKey.id',
        adminString,
      )! {
    if (object != 'organization.project.service_account.api_key') {
      throw const FormatException(
        'Invalid AdminProjectServiceAccountApiKey.object',
      );
    }
  }

  /// Wire field `spend_limit`.
  final AdminApiKeySpendLimitBody? spendLimit;

  /// Wire field `object`.
  final String object;

  /// Private value. Never log the serialized record.
  final String value;

  /// Wire field `name`.
  final String name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `expires_at`.
  final int? expiresAt;

  /// Wire field `id`.
  final String id;
}

/// Immutable Admin response for `ApiKeySpendLimitBody`.
final class AdminApiKeySpendLimitBody extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeySpendLimitBody.fromJson(super.json)
    : thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminApiKeySpendLimitBody.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminApiKeySpendLimitBody.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminApiKeySpendLimitBody.interval',
        adminString,
      )!,
      enforcement = adminRequired(
        json,
        'enforcement',
        'AdminApiKeySpendLimitBody.enforcement',
        (v, c) =>
            AdminApiKeySpendLimitEnforcementBody.fromJson(adminObject(v, c)),
      )! {
    if (currency != 'USD') {
      throw const FormatException('Invalid AdminApiKeySpendLimitBody.currency');
    }
    if (interval != 'month') {
      throw const FormatException('Invalid AdminApiKeySpendLimitBody.interval');
    }
  }

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`.
  final String currency;

  /// Wire field `interval`.
  final String interval;

  /// Wire field `enforcement`.
  final AdminApiKeySpendLimitEnforcementBody enforcement;
}

/// Immutable Admin response for `ApiKeySpendLimitEnforcementBody`.
final class AdminApiKeySpendLimitEnforcementBody extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeySpendLimitEnforcementBody.fromJson(super.json)
    : status = adminRequired(
        json,
        'status',
        'AdminApiKeySpendLimitEnforcementBody.status',
        adminString,
      )!;

  /// Wire field `status`.
  final String status;
}

/// Validated Admin parameters for `UpdateProjectServiceAccountBody`.
final class AdminUpdateProjectServiceAccountBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateProjectServiceAccountBody({String? name, String? role}) =>
      AdminUpdateProjectServiceAccountBody.fromJson({
        'name': ?name,
        'role': ?role,
      });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateProjectServiceAccountBody copyWith({
    Object? name = unsetCopyWithValue,
    Object? role = unsetCopyWithValue,
  }) => AdminUpdateProjectServiceAccountBody(
    name: adminCopy<String>(
      name,
      this.name,
      'AdminUpdateProjectServiceAccountBody.name',
    ),
    role: adminCopy<String>(
      role,
      this.role,
      'AdminUpdateProjectServiceAccountBody.role',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateProjectServiceAccountBody.fromJson(Map<String, dynamic> json)
    : name = adminOptional(
        json,
        'name',
        'AdminUpdateProjectServiceAccountBody.name',
        adminString,
      ),
      role = adminOptional(
        json,
        'role',
        'AdminUpdateProjectServiceAccountBody.role',
        adminString,
      ),
      super(json) {
    if (json.keys.any((key) => !const ['name', 'role'].contains(key))) {
      throw const FormatException(
        'Unknown AdminUpdateProjectServiceAccountBody field',
      );
    }
    if (role case final role?) {
      if (!const ['member', 'owner'].contains(role)) {
        throw const FormatException(
          'Invalid AdminUpdateProjectServiceAccountBody.role',
        );
      }
    }
  }

  /// Wire field `name`.
  final String? name;

  /// Wire field `role`. Accepts `member`, `owner`.
  final String? role;
}

/// Validated Admin parameters for `ProjectUserCreateRequest`.
final class AdminProjectUserCreateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectUserCreateRequest({
    String? userId,
    bool clearUserId = false,
    String? email,
    bool clearEmail = false,
    required String role,
  }) => AdminProjectUserCreateRequest.fromJson({
    if (clearUserId) 'user_id': null else 'user_id': ?userId,
    if (clearEmail) 'email': null else 'email': ?email,
    'role': role,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectUserCreateRequest copyWith({
    Object? userId = unsetCopyWithValue,
    bool? clearUserId,
    Object? email = unsetCopyWithValue,
    bool? clearEmail,
    String? role,
  }) => AdminProjectUserCreateRequest(
    userId: adminCopy<String>(
      userId,
      this.userId,
      'AdminProjectUserCreateRequest.userId',
    ),
    clearUserId:
        clearUserId ??
        (identical(userId, unsetCopyWithValue)
            ? toJson().containsKey('user_id') && this.userId == null
            : userId == null),
    email: adminCopy<String>(
      email,
      this.email,
      'AdminProjectUserCreateRequest.email',
    ),
    clearEmail:
        clearEmail ??
        (identical(email, unsetCopyWithValue)
            ? toJson().containsKey('email') && this.email == null
            : email == null),
    role: role ?? this.role,
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectUserCreateRequest.fromJson(Map<String, dynamic> json)
    : userId = adminOptional(
        json,
        'user_id',
        'AdminProjectUserCreateRequest.userId',
        adminString,
        nullable: true,
      ),
      email = adminOptional(
        json,
        'email',
        'AdminProjectUserCreateRequest.email',
        adminString,
        nullable: true,
      ),
      role = adminRequired(
        json,
        'role',
        'AdminProjectUserCreateRequest.role',
        adminString,
      )!,
      super(json) {
    if (json.keys.any(
      (key) => !const ['user_id', 'email', 'role'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminProjectUserCreateRequest field',
      );
    }
    if ((email == null) == (userId == null)) {
      throw const FormatException('Supply a user ID or email');
    }
  }

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `email`.
  final String? email;

  /// Wire field `role`.
  final String role;
}

/// Validated Admin parameters for `ProjectUserUpdateRequest`.
final class AdminProjectUserUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminProjectUserUpdateRequest({
    String? role,
    bool clearRole = false,
  }) => AdminProjectUserUpdateRequest.fromJson({
    if (clearRole) 'role': null else 'role': ?role,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminProjectUserUpdateRequest copyWith({
    Object? role = unsetCopyWithValue,
    bool? clearRole,
  }) => AdminProjectUserUpdateRequest(
    role: adminCopy<String>(
      role,
      this.role,
      'AdminProjectUserUpdateRequest.role',
    ),
    clearRole:
        clearRole ??
        (identical(role, unsetCopyWithValue)
            ? toJson().containsKey('role') && this.role == null
            : role == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminProjectUserUpdateRequest.fromJson(Map<String, dynamic> json)
    : role = adminOptional(
        json,
        'role',
        'AdminProjectUserUpdateRequest.role',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any((key) => !const ['role'].contains(key))) {
      throw const FormatException(
        'Unknown AdminProjectUserUpdateRequest field',
      );
    }
  }

  /// Wire field `role`.
  final String? role;
}
