part of 'management.dart';

/// Immutable Admin response for `GroupDeletedResource`.
final class AdminGroupDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminGroupDeleted.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminGroupDeleted.id', adminString)!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminGroupDeleted.deleted',
        adminBool,
      )! {
    if (object != 'group.deleted') {
      throw const FormatException('Invalid AdminGroupDeleted.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `GroupUserDeletedResource`.
final class AdminGroupUserDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupUserDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminGroupUserDeleted.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminGroupUserDeleted.deleted',
        adminBool,
      )! {
    if (object != 'group.user.deleted') {
      throw const FormatException('Invalid AdminGroupUserDeleted.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `GroupListResource`.
final class AdminGroupList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminGroupList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminGroupList.data',
        (v, c) => List<AdminGroupResponse>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminGroupResponse.fromJson(adminObject(item, c))),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminGroupList.hasMore',
        adminBool,
      )!,
      next = adminRequired(
        json,
        'next',
        'AdminGroupList.next',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminGroupList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminGroupResponse> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `next`.
  final String? next;
}

/// Immutable Admin response for `GroupResponse`.
final class AdminGroupResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupResponse.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminGroupResponse.id', adminString)!,
      name = adminRequired(
        json,
        'name',
        'AdminGroupResponse.name',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminGroupResponse.createdAt',
        adminInt,
      )!,
      isScimManaged = adminRequired(
        json,
        'is_scim_managed',
        'AdminGroupResponse.isScimManaged',
        adminBool,
      )!,
      groupType = adminRequired(
        json,
        'group_type',
        'AdminGroupResponse.groupType',
        adminString,
      )!;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `is_scim_managed`.
  final bool isScimManaged;

  /// Wire field `group_type`.
  final String groupType;
}

/// Immutable Admin response for `UserListResource`.
final class AdminUserList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUserList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUserList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminUserList.data',
        (v, c) => List<AdminGroupUser>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminGroupUser.fromJson(adminObject(item, c))),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminUserList.hasMore',
        adminBool,
      )!,
      next = adminRequired(
        json,
        'next',
        'AdminUserList.next',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminUserList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminGroupUser> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `next`.
  final String? next;
}

/// Immutable Admin response for `GroupUser`.
final class AdminGroupUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupUser.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminGroupUser.id', adminString)!,
      name = adminRequired(json, 'name', 'AdminGroupUser.name', adminString)!,
      email = adminRequired(
        json,
        'email',
        'AdminGroupUser.email',
        adminString,
        nullable: true,
      );

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `email`.
  final String? email;
}

/// Immutable Admin response for `GroupMemberUser`.
final class AdminGroupMemberUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupMemberUser.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminGroupMemberUser.id', adminString)!,
      name = adminRequired(
        json,
        'name',
        'AdminGroupMemberUser.name',
        adminString,
      )!,
      email = adminRequired(
        json,
        'email',
        'AdminGroupMemberUser.email',
        adminString,
        nullable: true,
      ),
      picture = adminRequired(
        json,
        'picture',
        'AdminGroupMemberUser.picture',
        adminString,
        nullable: true,
      ),
      isServiceAccount = adminRequired(
        json,
        'is_service_account',
        'AdminGroupMemberUser.isServiceAccount',
        adminBool,
        nullable: true,
      ),
      userType = adminRequired(
        json,
        'user_type',
        'AdminGroupMemberUser.userType',
        adminString,
      )!;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `email`.
  final String? email;

  /// Wire field `picture`.
  final String? picture;

  /// Wire field `is_service_account`.
  final bool? isServiceAccount;

  /// Wire field `user_type`.
  final String userType;
}

/// Validated Admin parameters for `CreateGroupBody`.
final class AdminCreateGroupBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminCreateGroupBody({required String name}) =>
      AdminCreateGroupBody.fromJson({'name': name});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminCreateGroupBody copyWith({String? name}) =>
      AdminCreateGroupBody(name: name ?? this.name);

  /// Validates the wire fields and snapshots nested data.
  AdminCreateGroupBody.fromJson(Map<String, dynamic> json)
    : name = adminRequired(
        json,
        'name',
        'AdminCreateGroupBody.name',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['name'].contains(key))) {
      throw const FormatException('Unknown AdminCreateGroupBody field');
    }
    if (name.runes.isEmpty || name.runes.length > 255) {
      throw const FormatException('Invalid AdminCreateGroupBody.name');
    }
  }

  /// Wire field `name`.
  final String name;
}

/// Validated Admin parameters for `UpdateGroupBody`.
final class AdminUpdateGroupBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateGroupBody({required String name}) =>
      AdminUpdateGroupBody.fromJson({'name': name});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateGroupBody copyWith({String? name}) =>
      AdminUpdateGroupBody(name: name ?? this.name);

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateGroupBody.fromJson(Map<String, dynamic> json)
    : name = adminRequired(
        json,
        'name',
        'AdminUpdateGroupBody.name',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['name'].contains(key))) {
      throw const FormatException('Unknown AdminUpdateGroupBody field');
    }
    if (name.runes.isEmpty || name.runes.length > 255) {
      throw const FormatException('Invalid AdminUpdateGroupBody.name');
    }
  }

  /// Wire field `name`.
  final String name;
}

/// Immutable Admin response for `GroupResourceWithSuccess`.
final class AdminGroupResourceWithSuccess extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupResourceWithSuccess.fromJson(super.json)
    : id = adminRequired(
        json,
        'id',
        'AdminGroupResourceWithSuccess.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminGroupResourceWithSuccess.name',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminGroupResourceWithSuccess.createdAt',
        adminInt,
      )!,
      isScimManaged = adminRequired(
        json,
        'is_scim_managed',
        'AdminGroupResourceWithSuccess.isScimManaged',
        adminBool,
      )!;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `is_scim_managed`.
  final bool isScimManaged;
}

/// Validated Admin parameters for `CreateGroupUserBody`.
final class AdminCreateGroupUserBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminCreateGroupUserBody({required String userId}) =>
      AdminCreateGroupUserBody.fromJson({'user_id': userId});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminCreateGroupUserBody copyWith({String? userId}) =>
      AdminCreateGroupUserBody(userId: userId ?? this.userId);

  /// Validates the wire fields and snapshots nested data.
  AdminCreateGroupUserBody.fromJson(Map<String, dynamic> json)
    : userId = adminRequired(
        json,
        'user_id',
        'AdminCreateGroupUserBody.userId',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['user_id'].contains(key))) {
      throw const FormatException('Unknown AdminCreateGroupUserBody field');
    }
  }

  /// Wire field `user_id`.
  final String userId;
}

/// Immutable Admin response for `GroupUserAssignment`.
final class AdminGroupUserAssignment extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminGroupUserAssignment.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminGroupUserAssignment.object',
        adminString,
      )!,
      userId = adminRequired(
        json,
        'user_id',
        'AdminGroupUserAssignment.userId',
        adminString,
      )!,
      groupId = adminRequired(
        json,
        'group_id',
        'AdminGroupUserAssignment.groupId',
        adminString,
      )! {
    if (object != 'group.user') {
      throw const FormatException('Invalid AdminGroupUserAssignment.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `user_id`.
  final String userId;

  /// Wire field `group_id`.
  final String groupId;
}
