part of 'management.dart';

/// Immutable Admin response for `DeletedRoleAssignmentResource`.
final class AdminDeletedRoleAssignment extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminDeletedRoleAssignment.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminDeletedRoleAssignment.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminDeletedRoleAssignment.deleted',
        adminBool,
      )!;

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `RoleDeletedResource`.
final class AdminRoleDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminRoleDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminRoleDeleted.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminRoleDeleted.id', adminString)!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminRoleDeleted.deleted',
        adminBool,
      )! {
    if (object != 'role.deleted') {
      throw const FormatException('Invalid AdminRoleDeleted.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `RoleListResource`.
final class AdminAssignedRoleList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAssignedRoleList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminAssignedRoleList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminAssignedRoleList.data',
        (v, c) => List<AdminAssignedRoleDetails>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminAssignedRoleDetails.fromJson(adminObject(item, c)),
          ),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminAssignedRoleList.hasMore',
        adminBool,
      )!,
      next = adminRequired(
        json,
        'next',
        'AdminAssignedRoleList.next',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminAssignedRoleList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminAssignedRoleDetails> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `next`.
  final String? next;
}

/// Immutable Admin response for `AssignedRoleDetails`.
final class AdminAssignedRoleDetails extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAssignedRoleDetails.fromJson(super.json)
    : id = adminRequired(
        json,
        'id',
        'AdminAssignedRoleDetails.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminAssignedRoleDetails.name',
        adminString,
      )!,
      permissions = adminRequired(
        json,
        'permissions',
        'AdminAssignedRoleDetails.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      resourceType = adminRequired(
        json,
        'resource_type',
        'AdminAssignedRoleDetails.resourceType',
        adminString,
      )!,
      predefinedRole = adminRequired(
        json,
        'predefined_role',
        'AdminAssignedRoleDetails.predefinedRole',
        adminBool,
      )!,
      description = adminRequired(
        json,
        'description',
        'AdminAssignedRoleDetails.description',
        adminString,
        nullable: true,
      ),
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminAssignedRoleDetails.createdAt',
        adminInt,
        nullable: true,
      ),
      updatedAt = adminRequired(
        json,
        'updated_at',
        'AdminAssignedRoleDetails.updatedAt',
        adminInt,
        nullable: true,
      ),
      createdBy = adminRequired(
        json,
        'created_by',
        'AdminAssignedRoleDetails.createdBy',
        adminString,
        nullable: true,
      ),
      createdByUserObj = adminRequired(
        json,
        'created_by_user_obj',
        'AdminAssignedRoleDetails.createdByUserObj',
        (v, c) => adminSnapshot(adminObject(v, c), c),
        nullable: true,
      ),
      metadata = adminRequired(
        json,
        'metadata',
        'AdminAssignedRoleDetails.metadata',
        (v, c) => adminSnapshot(adminObject(v, c), c),
        nullable: true,
      ),
      assignmentSources = adminRequired(
        json,
        'assignment_sources',
        'AdminAssignedRoleDetails.assignmentSources',
        (v, c) =>
            List<AdminAssignedRoleDetailsAssignmentSourceItem>.unmodifiable(
              adminList(v, c).map(
                (item) => AdminAssignedRoleDetailsAssignmentSourceItem.fromJson(
                  adminObject(item, c),
                ),
              ),
            ),
        nullable: true,
      );

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `permissions`.
  final List<String> permissions;

  /// Wire field `resource_type`.
  final String resourceType;

  /// Wire field `predefined_role`.
  final bool predefinedRole;

  /// Wire field `description`.
  final String? description;

  /// Wire field `created_at`.
  final int? createdAt;

  /// Wire field `updated_at`.
  final int? updatedAt;

  /// Wire field `created_by`.
  final String? createdBy;

  /// Wire field `created_by_user_obj`.
  final Map<String, dynamic>? createdByUserObj;

  /// Wire field `metadata`.
  final Map<String, dynamic>? metadata;

  /// Wire field `assignment_sources`.
  final List<AdminAssignedRoleDetailsAssignmentSourceItem>? assignmentSources;
}

/// Immutable Admin response for `AssignedRoleDetailsAssignmentSourceItem`.
final class AdminAssignedRoleDetailsAssignmentSourceItem extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAssignedRoleDetailsAssignmentSourceItem.fromJson(super.json)
    : principalId = adminRequired(
        json,
        'principal_id',
        'AdminAssignedRoleDetailsAssignmentSourceItem.principalId',
        adminString,
      )!,
      principalType = adminRequired(
        json,
        'principal_type',
        'AdminAssignedRoleDetailsAssignmentSourceItem.principalType',
        adminString,
      )!;

  /// Wire field `principal_id`.
  final String principalId;

  /// Wire field `principal_type`.
  final String principalType;
}

/// Immutable Admin response for `PublicRoleListResource`.
final class AdminRoleList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminRoleList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminRoleList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminRoleList.data',
        (v, c) => List<AdminRole>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminRole.fromJson(adminObject(item, c))),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminRoleList.hasMore',
        adminBool,
      )!,
      next = adminRequired(
        json,
        'next',
        'AdminRoleList.next',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminRoleList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminRole> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `next`.
  final String? next;
}

/// Immutable Admin response for `Role`.
final class AdminRole extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminRole.fromJson(super.json)
    : object = adminRequired(json, 'object', 'AdminRole.object', adminString)!,
      id = adminRequired(json, 'id', 'AdminRole.id', adminString)!,
      name = adminRequired(json, 'name', 'AdminRole.name', adminString)!,
      description = adminRequired(
        json,
        'description',
        'AdminRole.description',
        adminString,
        nullable: true,
      ),
      permissions = adminRequired(
        json,
        'permissions',
        'AdminRole.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      resourceType = adminRequired(
        json,
        'resource_type',
        'AdminRole.resourceType',
        adminString,
      )!,
      predefinedRole = adminRequired(
        json,
        'predefined_role',
        'AdminRole.predefinedRole',
        adminBool,
      )! {
    if (object != 'role') {
      throw const FormatException('Invalid AdminRole.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `description`.
  final String? description;

  /// Wire field `permissions`.
  final List<String> permissions;

  /// Wire field `resource_type`.
  final String resourceType;

  /// Wire field `predefined_role`.
  final bool predefinedRole;
}

/// Validated Admin parameters for `PublicAssignOrganizationGroupRoleBody`.
final class AdminAssignOrganizationGroupRoleBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminAssignOrganizationGroupRoleBody({required String roleId}) =>
      AdminAssignOrganizationGroupRoleBody.fromJson({'role_id': roleId});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminAssignOrganizationGroupRoleBody copyWith({String? roleId}) =>
      AdminAssignOrganizationGroupRoleBody(roleId: roleId ?? this.roleId);

  /// Validates the wire fields and snapshots nested data.
  AdminAssignOrganizationGroupRoleBody.fromJson(Map<String, dynamic> json)
    : roleId = adminRequired(
        json,
        'role_id',
        'AdminAssignOrganizationGroupRoleBody.roleId',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['role_id'].contains(key))) {
      throw const FormatException(
        'Unknown AdminAssignOrganizationGroupRoleBody field',
      );
    }
  }

  /// Wire field `role_id`.
  final String roleId;
}

/// Immutable Admin response for `GroupRoleAssignment`.
final class AdminGroupRoleAssignment extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupRoleAssignment.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminGroupRoleAssignment.object',
        adminString,
      )!,
      group = adminRequired(
        json,
        'group',
        'AdminGroupRoleAssignment.group',
        (v, c) => AdminGroup.fromJson(adminObject(v, c)),
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminGroupRoleAssignment.role',
        (v, c) => AdminRole.fromJson(adminObject(v, c)),
      )! {
    if (object != 'group.role') {
      throw const FormatException('Invalid AdminGroupRoleAssignment.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `group`.
  final AdminGroup group;

  /// Wire field `role`.
  final AdminRole role;
}

/// Immutable Admin response for `Group`.
final class AdminGroup extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroup.fromJson(super.json)
    : object = adminRequired(json, 'object', 'AdminGroup.object', adminString)!,
      id = adminRequired(json, 'id', 'AdminGroup.id', adminString)!,
      name = adminRequired(json, 'name', 'AdminGroup.name', adminString)!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminGroup.createdAt',
        adminInt,
      )!,
      scimManaged = adminRequired(
        json,
        'scim_managed',
        'AdminGroup.scimManaged',
        adminBool,
      )! {
    if (object != 'group') {
      throw const FormatException('Invalid AdminGroup.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `scim_managed`.
  final bool scimManaged;
}

/// Validated Admin parameters for `PublicCreateOrganizationRoleBody`.
final class AdminCreateOrganizationRoleBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminCreateOrganizationRoleBody({
    required String roleName,
    required List<String> permissions,
    String? description,
    bool clearDescription = false,
  }) => AdminCreateOrganizationRoleBody.fromJson({
    'role_name': roleName,
    'permissions': permissions,
    if (clearDescription) 'description': null else 'description': ?description,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminCreateOrganizationRoleBody copyWith({
    String? roleName,
    List<String>? permissions,
    Object? description = unsetCopyWithValue,
    bool? clearDescription,
  }) => AdminCreateOrganizationRoleBody(
    roleName: roleName ?? this.roleName,
    permissions: permissions ?? this.permissions,
    description: adminCopy<String>(
      description,
      this.description,
      'AdminCreateOrganizationRoleBody.description',
    ),
    clearDescription:
        clearDescription ??
        (identical(description, unsetCopyWithValue)
            ? toJson().containsKey('description') && this.description == null
            : description == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminCreateOrganizationRoleBody.fromJson(Map<String, dynamic> json)
    : roleName = adminRequired(
        json,
        'role_name',
        'AdminCreateOrganizationRoleBody.roleName',
        adminString,
      )!,
      permissions = adminRequired(
        json,
        'permissions',
        'AdminCreateOrganizationRoleBody.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      description = adminOptional(
        json,
        'description',
        'AdminCreateOrganizationRoleBody.description',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['role_name', 'permissions', 'description'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminCreateOrganizationRoleBody field',
      );
    }
  }

  /// Wire field `role_name`.
  final String roleName;

  /// Wire field `permissions`.
  final List<String> permissions;

  /// Wire field `description`.
  final String? description;
}

/// Validated Admin parameters for `PublicUpdateOrganizationRoleBody`.
final class AdminUpdateOrganizationRoleBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateOrganizationRoleBody({
    List<String>? permissions,
    bool clearPermissions = false,
    String? description,
    bool clearDescription = false,
    String? roleName,
    bool clearRoleName = false,
  }) => AdminUpdateOrganizationRoleBody.fromJson({
    if (clearPermissions) 'permissions': null else 'permissions': ?permissions,
    if (clearDescription) 'description': null else 'description': ?description,
    if (clearRoleName) 'role_name': null else 'role_name': ?roleName,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateOrganizationRoleBody copyWith({
    Object? permissions = unsetCopyWithValue,
    bool? clearPermissions,
    Object? description = unsetCopyWithValue,
    bool? clearDescription,
    Object? roleName = unsetCopyWithValue,
    bool? clearRoleName,
  }) => AdminUpdateOrganizationRoleBody(
    permissions: adminCopyList<String>(
      permissions,
      this.permissions,
      'AdminUpdateOrganizationRoleBody.permissions',
    ),
    clearPermissions:
        clearPermissions ??
        (identical(permissions, unsetCopyWithValue)
            ? toJson().containsKey('permissions') && this.permissions == null
            : permissions == null),
    description: adminCopy<String>(
      description,
      this.description,
      'AdminUpdateOrganizationRoleBody.description',
    ),
    clearDescription:
        clearDescription ??
        (identical(description, unsetCopyWithValue)
            ? toJson().containsKey('description') && this.description == null
            : description == null),
    roleName: adminCopy<String>(
      roleName,
      this.roleName,
      'AdminUpdateOrganizationRoleBody.roleName',
    ),
    clearRoleName:
        clearRoleName ??
        (identical(roleName, unsetCopyWithValue)
            ? toJson().containsKey('role_name') && this.roleName == null
            : roleName == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateOrganizationRoleBody.fromJson(Map<String, dynamic> json)
    : permissions = adminOptional(
        json,
        'permissions',
        'AdminUpdateOrganizationRoleBody.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
        nullable: true,
      ),
      description = adminOptional(
        json,
        'description',
        'AdminUpdateOrganizationRoleBody.description',
        adminString,
        nullable: true,
      ),
      roleName = adminOptional(
        json,
        'role_name',
        'AdminUpdateOrganizationRoleBody.roleName',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['permissions', 'description', 'role_name'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminUpdateOrganizationRoleBody field',
      );
    }
  }

  /// Wire field `permissions`.
  final List<String>? permissions;

  /// Wire field `description`.
  final String? description;

  /// Wire field `role_name`.
  final String? roleName;
}

/// Immutable Admin response for `UserRoleAssignment`.
final class AdminUserRoleAssignment extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserRoleAssignment.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserRoleAssignment.object',
        adminString,
      )!,
      user = adminRequired(
        json,
        'user',
        'AdminUserRoleAssignment.user',
        (v, c) => AdminUser.fromJson(adminObject(v, c)),
      )!,
      role = adminRequired(
        json,
        'role',
        'AdminUserRoleAssignment.role',
        (v, c) => AdminRole.fromJson(adminObject(v, c)),
      )! {
    if (object != 'user.role') {
      throw const FormatException('Invalid AdminUserRoleAssignment.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `user`.
  final AdminUser user;

  /// Wire field `role`.
  final AdminRole role;
}
