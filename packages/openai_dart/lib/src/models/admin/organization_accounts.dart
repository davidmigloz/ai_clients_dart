part of 'management.dart';

/// Immutable Admin response for `InviteDeleteResponse`.
final class AdminInviteDeleteResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminInviteDeleteResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminInviteDeleteResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminInviteDeleteResponse.id',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminInviteDeleteResponse.deleted',
        adminBool,
      )! {
    if (object != 'organization.invite.deleted') {
      throw const FormatException('Invalid AdminInviteDeleteResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `UserDeleteResponse`.
final class AdminUserDeleteResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserDeleteResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserDeleteResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminUserDeleteResponse.id',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminUserDeleteResponse.deleted',
        adminBool,
      )! {
    if (object != 'organization.user.deleted') {
      throw const FormatException('Invalid AdminUserDeleteResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `OrganizationApiKeyExpiryPolicyResource`.
final class AdminOrganizationApiKeyExpiryPolicy extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationApiKeyExpiryPolicy.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationApiKeyExpiryPolicy.object',
        adminString,
      )!,
      maxExpirySeconds = adminRequired(
        json,
        'max_expiry_seconds',
        'AdminOrganizationApiKeyExpiryPolicy.maxExpirySeconds',
        adminInt,
        nullable: true,
      ) {
    if (object != 'organization.api_key_expiry_policy') {
      throw const FormatException(
        'Invalid AdminOrganizationApiKeyExpiryPolicy.object',
      );
    }
    if (maxExpirySeconds case final maxExpirySeconds?) {
      if (maxExpirySeconds < 1) {
        throw const FormatException(
          'Invalid AdminOrganizationApiKeyExpiryPolicy.maxExpirySeconds',
        );
      }
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `max_expiry_seconds`.
  final int? maxExpirySeconds;
}

/// Immutable Admin response for `OrganizationDataRetention`.
final class AdminOrganizationDataRetention extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationDataRetention.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationDataRetention.object',
        adminString,
      )!,
      type = adminRequired(
        json,
        'type',
        'AdminOrganizationDataRetention.type',
        adminString,
      )! {
    if (object != 'organization.data_retention') {
      throw const FormatException(
        'Invalid AdminOrganizationDataRetention.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `type`.
  final String type;
}

/// Immutable Admin response for `InviteListResponse`.
final class AdminInviteListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminInviteListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminInviteListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminInviteListResponse.data',
        (v, c) => List<AdminInvite>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminInvite.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminInviteListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminInviteListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminInviteListResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException('Invalid AdminInviteListResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminInvite> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `Invite`.
final class AdminInvite extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminInvite.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminInvite.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminInvite.id', adminString)!,
      email = adminRequired(json, 'email', 'AdminInvite.email', adminString)!,
      role = adminRequired(json, 'role', 'AdminInvite.role', adminString)!,
      status = adminRequired(
        json,
        'status',
        'AdminInvite.status',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminInvite.createdAt',
        adminInt,
      )!,
      expiresAt = adminOptional(
        json,
        'expires_at',
        'AdminInvite.expiresAt',
        adminInt,
        nullable: true,
      ),
      acceptedAt = adminOptional(
        json,
        'accepted_at',
        'AdminInvite.acceptedAt',
        adminInt,
        nullable: true,
      ),
      projects = adminRequired(
        json,
        'projects',
        'AdminInvite.projects',
        (v, c) => List<AdminInviteProjectItem>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminInviteProjectItem.fromJson(adminObject(item, c)),
          ),
        ),
      )! {
    if (object != 'organization.invite') {
      throw const FormatException('Invalid AdminInvite.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `email`.
  final String email;

  /// Wire field `role`.
  final String role;

  /// Wire field `status`.
  final String status;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `expires_at`.
  final int? expiresAt;

  /// Wire field `accepted_at`.
  final int? acceptedAt;

  /// Wire field `projects`.
  final List<AdminInviteProjectItem> projects;
}

/// Immutable Admin response for `InviteProjectItem`.
final class AdminInviteProjectItem extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminInviteProjectItem.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminInviteProjectItem.id', adminString)!,
      role = adminRequired(
        json,
        'role',
        'AdminInviteProjectItem.role',
        adminString,
      )!;

  /// Wire field `id`.
  final String id;

  /// Wire field `role`.
  final String role;
}

/// Immutable Admin response for `UserListResponse`.
final class AdminUserListResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserListResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserListResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminUserListResponse.data',
        (v, c) => List<AdminUser>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminUser.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminUserListResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminUserListResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminUserListResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException('Invalid AdminUserListResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminUser> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `User`.
final class AdminUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUser.fromJson(super.json)
    : object = adminRequired(json, 'object', 'AdminUser.object', adminString)!,
      id = adminRequired(json, 'id', 'AdminUser.id', adminString)!,
      name = adminOptional(
        json,
        'name',
        'AdminUser.name',
        adminString,
        nullable: true,
      ),
      email = adminOptional(
        json,
        'email',
        'AdminUser.email',
        adminString,
        nullable: true,
      ),
      role = adminOptional(
        json,
        'role',
        'AdminUser.role',
        adminString,
        nullable: true,
      ),
      addedAt = adminRequired(json, 'added_at', 'AdminUser.addedAt', adminInt)!,
      isDefault = adminOptional(
        json,
        'is_default',
        'AdminUser.isDefault',
        adminBool,
      ),
      created = adminOptional(json, 'created', 'AdminUser.created', adminInt),
      user = adminOptional(
        json,
        'user',
        'AdminUser.user',
        (v, c) => AdminUserUser.fromJson(adminObject(v, c)),
      ),
      isServiceAccount = adminOptional(
        json,
        'is_service_account',
        'AdminUser.isServiceAccount',
        adminBool,
      ),
      isScaleTierAuthorizedPurchaser = adminOptional(
        json,
        'is_scale_tier_authorized_purchaser',
        'AdminUser.isScaleTierAuthorizedPurchaser',
        adminBool,
        nullable: true,
      ),
      isScimManaged = adminOptional(
        json,
        'is_scim_managed',
        'AdminUser.isScimManaged',
        adminBool,
      ),
      apiKeyLastUsedAt = adminOptional(
        json,
        'api_key_last_used_at',
        'AdminUser.apiKeyLastUsedAt',
        adminInt,
        nullable: true,
      ),
      technicalLevel = adminOptional(
        json,
        'technical_level',
        'AdminUser.technicalLevel',
        adminString,
        nullable: true,
      ),
      developerPersona = adminOptional(
        json,
        'developer_persona',
        'AdminUser.developerPersona',
        adminString,
        nullable: true,
      ),
      projects = adminOptional(
        json,
        'projects',
        'AdminUser.projects',
        (v, c) => AdminUserProjects.fromJson(adminObject(v, c)),
        nullable: true,
      ) {
    if (object != 'organization.user') {
      throw const FormatException('Invalid AdminUser.object');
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
  final String? role;

  /// Wire field `added_at`.
  final int addedAt;

  /// Wire field `is_default`.
  final bool? isDefault;

  /// Wire field `created`.
  final int? created;

  /// Wire field `user`.
  final AdminUserUser? user;

  /// Wire field `is_service_account`.
  final bool? isServiceAccount;

  /// Wire field `is_scale_tier_authorized_purchaser`.
  final bool? isScaleTierAuthorizedPurchaser;

  /// Wire field `is_scim_managed`.
  final bool? isScimManaged;

  /// Wire field `api_key_last_used_at`.
  final int? apiKeyLastUsedAt;

  /// Wire field `technical_level`.
  final String? technicalLevel;

  /// Wire field `developer_persona`.
  final String? developerPersona;

  /// Wire field `projects`.
  final AdminUserProjects? projects;
}

/// Immutable Admin response for `UserUser`.
final class AdminUserUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserUser.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserUser.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminUserUser.id', adminString)!,
      email = adminOptional(
        json,
        'email',
        'AdminUserUser.email',
        adminString,
        nullable: true,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminUserUser.name',
        adminString,
        nullable: true,
      ),
      picture = adminOptional(
        json,
        'picture',
        'AdminUserUser.picture',
        adminString,
        nullable: true,
      ),
      enabled = adminOptional(
        json,
        'enabled',
        'AdminUserUser.enabled',
        adminBool,
        nullable: true,
      ),
      banned = adminOptional(
        json,
        'banned',
        'AdminUserUser.banned',
        adminBool,
        nullable: true,
      ),
      bannedAt = adminOptional(
        json,
        'banned_at',
        'AdminUserUser.bannedAt',
        adminInt,
        nullable: true,
      ) {
    if (object != 'user') {
      throw const FormatException('Invalid AdminUserUser.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `email`.
  final String? email;

  /// Wire field `name`.
  final String? name;

  /// Wire field `picture`.
  final String? picture;

  /// Wire field `enabled`.
  final bool? enabled;

  /// Wire field `banned`.
  final bool? banned;

  /// Wire field `banned_at`.
  final int? bannedAt;
}

/// Immutable Admin response for `UserProjects`.
final class AdminUserProjects extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserProjects.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserProjects.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminUserProjects.data',
        (v, c) => List<AdminUserProjectsDataItem>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminUserProjectsDataItem.fromJson(adminObject(item, c)),
          ),
        ),
      )! {
    if (object != 'list') {
      throw const FormatException('Invalid AdminUserProjects.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminUserProjectsDataItem> data;
}

/// Immutable Admin response for `UserProjectsDataItem`.
final class AdminUserProjectsDataItem extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserProjectsDataItem.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminUserProjectsDataItem.id',
        adminString,
        nullable: true,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminUserProjectsDataItem.name',
        adminString,
        nullable: true,
      ),
      role = adminOptional(
        json,
        'role',
        'AdminUserProjectsDataItem.role',
        adminString,
        nullable: true,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `role`.
  final String? role;
}

/// Validated Admin parameters for `UpdateOrganizationDataRetentionBody`.
final class AdminUpdateOrganizationDataRetentionBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateOrganizationDataRetentionBody({
    required String retentionType,
  }) => AdminUpdateOrganizationDataRetentionBody.fromJson({
    'retention_type': retentionType,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateOrganizationDataRetentionBody copyWith({String? retentionType}) =>
      AdminUpdateOrganizationDataRetentionBody(
        retentionType: retentionType ?? this.retentionType,
      );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateOrganizationDataRetentionBody.fromJson(Map<String, dynamic> json)
    : retentionType = adminRequired(
        json,
        'retention_type',
        'AdminUpdateOrganizationDataRetentionBody.retentionType',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['retention_type'].contains(key))) {
      throw const FormatException(
        'Unknown AdminUpdateOrganizationDataRetentionBody field',
      );
    }
    if (!const [
      'zero_data_retention',
      'modified_abuse_monitoring',
      'enhanced_zero_data_retention',
      'enhanced_modified_abuse_monitoring',
    ].contains(retentionType)) {
      throw const FormatException(
        'Invalid AdminUpdateOrganizationDataRetentionBody.retentionType',
      );
    }
  }

  /// Wire field `retention_type`. Accepts `zero_data_retention`, `modified_abuse_monitoring`, `enhanced_zero_data_retention`, `enhanced_modified_abuse_monitoring`.
  final String retentionType;
}

/// Validated Admin parameters for `InviteRequest`.
final class AdminInviteRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminInviteRequest({
    required String email,
    required String role,
    List<AdminInviteRequestProjectItem>? projects,
  }) => AdminInviteRequest.fromJson({
    'email': email,
    'role': role,
    if (projects != null) 'projects': projects.map((e) => e.toJson()).toList(),
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminInviteRequest copyWith({
    String? email,
    String? role,
    Object? projects = unsetCopyWithValue,
  }) => AdminInviteRequest(
    email: email ?? this.email,
    role: role ?? this.role,
    projects: adminCopyList<AdminInviteRequestProjectItem>(
      projects,
      this.projects,
      'AdminInviteRequest.projects',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminInviteRequest.fromJson(Map<String, dynamic> json)
    : email = adminRequired(
        json,
        'email',
        'AdminInviteRequest.email',
        adminString,
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminInviteRequest.role',
        adminString,
      )!,
      projects = adminOptional(
        json,
        'projects',
        'AdminInviteRequest.projects',
        (v, c) => List<AdminInviteRequestProjectItem>.unmodifiable(
          adminList(v, c).map(
            (item) =>
                AdminInviteRequestProjectItem.fromJson(adminObject(item, c)),
          ),
        ),
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['email', 'role', 'projects'].contains(key),
    )) {
      throw const FormatException('Unknown AdminInviteRequest field');
    }
    if (!const ['reader', 'owner'].contains(role)) {
      throw const FormatException('Invalid AdminInviteRequest.role');
    }
  }

  /// Wire field `email`.
  final String email;

  /// Wire field `role`. Accepts `reader`, `owner`.
  final String role;

  /// Wire field `projects`.
  final List<AdminInviteRequestProjectItem>? projects;
}

/// Validated Admin parameters for `InviteRequestProjectItem`.
final class AdminInviteRequestProjectItem extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminInviteRequestProjectItem({
    required String id,
    required String role,
  }) => AdminInviteRequestProjectItem.fromJson({'id': id, 'role': role});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminInviteRequestProjectItem copyWith({String? id, String? role}) =>
      AdminInviteRequestProjectItem(id: id ?? this.id, role: role ?? this.role);

  /// Validates the wire fields and snapshots nested data.
  AdminInviteRequestProjectItem.fromJson(Map<String, dynamic> json)
    : id = adminRequired(
        json,
        'id',
        'AdminInviteRequestProjectItem.id',
        adminString,
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminInviteRequestProjectItem.role',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['id', 'role'].contains(key))) {
      throw const FormatException(
        'Unknown AdminInviteRequestProjectItem field',
      );
    }
    if (!const ['member', 'owner'].contains(role)) {
      throw const FormatException('Invalid AdminInviteRequestProjectItem.role');
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `role`. Accepts `member`, `owner`.
  final String role;
}

/// Validated Admin parameters for `UserRoleUpdateRequest`.
final class AdminUserRoleUpdateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUserRoleUpdateRequest({
    String? role,
    bool clearRole = false,
    String? roleId,
    bool clearRoleId = false,
    String? technicalLevel,
    bool clearTechnicalLevel = false,
    String? developerPersona,
    bool clearDeveloperPersona = false,
  }) => AdminUserRoleUpdateRequest.fromJson({
    if (clearRole) 'role': null else 'role': ?role,
    if (clearRoleId) 'role_id': null else 'role_id': ?roleId,
    if (clearTechnicalLevel)
      'technical_level': null
    else
      'technical_level': ?technicalLevel,
    if (clearDeveloperPersona)
      'developer_persona': null
    else
      'developer_persona': ?developerPersona,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUserRoleUpdateRequest copyWith({
    Object? role = unsetCopyWithValue,
    bool? clearRole,
    Object? roleId = unsetCopyWithValue,
    bool? clearRoleId,
    Object? technicalLevel = unsetCopyWithValue,
    bool? clearTechnicalLevel,
    Object? developerPersona = unsetCopyWithValue,
    bool? clearDeveloperPersona,
  }) => AdminUserRoleUpdateRequest(
    role: adminCopy<String>(role, this.role, 'AdminUserRoleUpdateRequest.role'),
    clearRole:
        clearRole ??
        (identical(role, unsetCopyWithValue)
            ? toJson().containsKey('role') && this.role == null
            : role == null),
    roleId: adminCopy<String>(
      roleId,
      this.roleId,
      'AdminUserRoleUpdateRequest.roleId',
    ),
    clearRoleId:
        clearRoleId ??
        (identical(roleId, unsetCopyWithValue)
            ? toJson().containsKey('role_id') && this.roleId == null
            : roleId == null),
    technicalLevel: adminCopy<String>(
      technicalLevel,
      this.technicalLevel,
      'AdminUserRoleUpdateRequest.technicalLevel',
    ),
    clearTechnicalLevel:
        clearTechnicalLevel ??
        (identical(technicalLevel, unsetCopyWithValue)
            ? toJson().containsKey('technical_level') &&
                  this.technicalLevel == null
            : technicalLevel == null),
    developerPersona: adminCopy<String>(
      developerPersona,
      this.developerPersona,
      'AdminUserRoleUpdateRequest.developerPersona',
    ),
    clearDeveloperPersona:
        clearDeveloperPersona ??
        (identical(developerPersona, unsetCopyWithValue)
            ? toJson().containsKey('developer_persona') &&
                  this.developerPersona == null
            : developerPersona == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUserRoleUpdateRequest.fromJson(Map<String, dynamic> json)
    : role = adminOptional(
        json,
        'role',
        'AdminUserRoleUpdateRequest.role',
        adminString,
        nullable: true,
      ),
      roleId = adminOptional(
        json,
        'role_id',
        'AdminUserRoleUpdateRequest.roleId',
        adminString,
        nullable: true,
      ),
      technicalLevel = adminOptional(
        json,
        'technical_level',
        'AdminUserRoleUpdateRequest.technicalLevel',
        adminString,
        nullable: true,
      ),
      developerPersona = adminOptional(
        json,
        'developer_persona',
        'AdminUserRoleUpdateRequest.developerPersona',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'role',
        'role_id',
        'technical_level',
        'developer_persona',
      ].contains(key),
    )) {
      throw const FormatException('Unknown AdminUserRoleUpdateRequest field');
    }
  }

  /// Wire field `role`.
  final String? role;

  /// Wire field `role_id`.
  final String? roleId;

  /// Wire field `technical_level`.
  final String? technicalLevel;

  /// Wire field `developer_persona`.
  final String? developerPersona;
}
