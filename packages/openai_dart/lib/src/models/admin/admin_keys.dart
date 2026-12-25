part of 'management.dart';

/// Immutable Admin response for `ApiKeyDeleted`.
final class AdminApiKeyDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyDeleted.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminApiKeyDeleted.id', adminString)!,
      object = adminRequired(
        json,
        'object',
        'AdminApiKeyDeleted.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminApiKeyDeleted.deleted',
        adminBool,
      )! {
    if (object != 'organization.admin_api_key.deleted') {
      throw const FormatException('Invalid AdminApiKeyDeleted.object');
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ApiKeyList`.
final class AdminApiKeyList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminApiKeyList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminApiKeyList.data',
        (v, c) => List<AdminApiKey>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminApiKey.fromJson(adminObject(item, c))),
        ),
      )!,
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminApiKeyList.hasMore',
        adminBool,
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminApiKeyList.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminApiKeyList.lastId',
        adminString,
        nullable: true,
      ) {
    if (object != 'list') {
      throw const FormatException('Invalid AdminApiKeyList.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminApiKey> data;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;
}

/// Immutable Admin response for `AdminApiKey`.
final class AdminApiKey extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKey.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminApiKey.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminApiKey.id', adminString)!,
      name = adminOptional(
        json,
        'name',
        'AdminApiKey.name',
        adminString,
        nullable: true,
      ),
      redactedValue = adminRequired(
        json,
        'redacted_value',
        'AdminApiKey.redactedValue',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminApiKey.createdAt',
        adminInt,
      )!,
      expiresAt = adminRequired(
        json,
        'expires_at',
        'AdminApiKey.expiresAt',
        adminInt,
        nullable: true,
      ),
      lastUsedAt = adminOptional(
        json,
        'last_used_at',
        'AdminApiKey.lastUsedAt',
        adminInt,
        nullable: true,
      ),
      owner = adminRequired(
        json,
        'owner',
        'AdminApiKey.owner',
        (v, c) => AdminApiKeyOwner.fromJson(adminObject(v, c)),
      )! {
    if (object != 'organization.admin_api_key') {
      throw const FormatException('Invalid AdminApiKey.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `redacted_value`.
  final String redactedValue;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `expires_at`.
  final int? expiresAt;

  /// Wire field `last_used_at`.
  final int? lastUsedAt;

  /// Wire field `owner`.
  final AdminApiKeyOwner owner;
}

/// Immutable Admin response for `AdminApiKeyOwner`.
final class AdminApiKeyOwner extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyOwner.fromJson(super.json)
    : type = adminOptional(json, 'type', 'AdminApiKeyOwner.type', adminString),
      object = adminOptional(
        json,
        'object',
        'AdminApiKeyOwner.object',
        adminString,
      ),
      id = adminOptional(json, 'id', 'AdminApiKeyOwner.id', adminString),
      name = adminOptional(json, 'name', 'AdminApiKeyOwner.name', adminString),
      createdAt = adminOptional(
        json,
        'created_at',
        'AdminApiKeyOwner.createdAt',
        adminInt,
      ),
      role = adminOptional(json, 'role', 'AdminApiKeyOwner.role', adminString);

  /// Wire field `type`.
  final String? type;

  /// Wire field `object`.
  final String? object;

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int? createdAt;

  /// Wire field `role`.
  final String? role;
}

/// Validated Admin parameters for `ApiKeyCreateRequest`.
final class AdminApiKeyCreateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminApiKeyCreateRequest({
    required String name,
    int? expiresInSeconds,
  }) => AdminApiKeyCreateRequest.fromJson({
    'name': name,
    'expires_in_seconds': ?expiresInSeconds,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminApiKeyCreateRequest copyWith({
    String? name,
    Object? expiresInSeconds = unsetCopyWithValue,
  }) => AdminApiKeyCreateRequest(
    name: name ?? this.name,
    expiresInSeconds: adminCopy<int>(
      expiresInSeconds,
      this.expiresInSeconds,
      'AdminApiKeyCreateRequest.expiresInSeconds',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyCreateRequest.fromJson(Map<String, dynamic> json)
    : name = adminRequired(
        json,
        'name',
        'AdminApiKeyCreateRequest.name',
        adminString,
      )!,
      expiresInSeconds = adminOptional(
        json,
        'expires_in_seconds',
        'AdminApiKeyCreateRequest.expiresInSeconds',
        adminInt,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['name', 'expires_in_seconds'].contains(key),
    )) {
      throw const FormatException('Unknown AdminApiKeyCreateRequest field');
    }
    if (expiresInSeconds case final expiresInSeconds?) {
      if (expiresInSeconds < 1 || expiresInSeconds > 31536000) {
        throw const FormatException(
          'Invalid AdminApiKeyCreateRequest.expiresInSeconds',
        );
      }
    }
  }

  /// Wire field `name`.
  final String name;

  /// Wire field `expires_in_seconds`.
  final int? expiresInSeconds;
}

/// Immutable Admin response for `AdminApiKeyCreateResponse`.
final class AdminApiKeyCreateResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyCreateResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminApiKeyCreateResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminApiKeyCreateResponse.id',
        adminString,
      )!,
      name = adminOptional(
        json,
        'name',
        'AdminApiKeyCreateResponse.name',
        adminString,
        nullable: true,
      ),
      redactedValue = adminRequired(
        json,
        'redacted_value',
        'AdminApiKeyCreateResponse.redactedValue',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminApiKeyCreateResponse.createdAt',
        adminInt,
      )!,
      expiresAt = adminRequired(
        json,
        'expires_at',
        'AdminApiKeyCreateResponse.expiresAt',
        adminInt,
        nullable: true,
      ),
      lastUsedAt = adminOptional(
        json,
        'last_used_at',
        'AdminApiKeyCreateResponse.lastUsedAt',
        adminInt,
        nullable: true,
      ),
      owner = adminRequired(
        json,
        'owner',
        'AdminApiKeyCreateResponse.owner',
        (v, c) => AdminApiKeyCreateResponseOwner.fromJson(adminObject(v, c)),
      )!,
      value = adminRequired(
        json,
        'value',
        'AdminApiKeyCreateResponse.value',
        adminString,
      )! {
    if (object != 'organization.admin_api_key') {
      throw const FormatException('Invalid AdminApiKeyCreateResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `redacted_value`.
  final String redactedValue;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `expires_at`.
  final int? expiresAt;

  /// Wire field `last_used_at`.
  final int? lastUsedAt;

  /// Wire field `owner`.
  final AdminApiKeyCreateResponseOwner owner;

  /// Private value. Never log the serialized record.
  final String value;
}

/// Immutable Admin response for `AdminApiKeyCreateResponseOwner`.
final class AdminApiKeyCreateResponseOwner extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminApiKeyCreateResponseOwner.fromJson(super.json)
    : type = adminOptional(
        json,
        'type',
        'AdminApiKeyCreateResponseOwner.type',
        adminString,
      ),
      object = adminOptional(
        json,
        'object',
        'AdminApiKeyCreateResponseOwner.object',
        adminString,
      ),
      id = adminOptional(
        json,
        'id',
        'AdminApiKeyCreateResponseOwner.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminApiKeyCreateResponseOwner.name',
        adminString,
      ),
      createdAt = adminOptional(
        json,
        'created_at',
        'AdminApiKeyCreateResponseOwner.createdAt',
        adminInt,
      ),
      role = adminOptional(
        json,
        'role',
        'AdminApiKeyCreateResponseOwner.role',
        adminString,
      );

  /// Wire field `type`.
  final String? type;

  /// Wire field `object`.
  final String? object;

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int? createdAt;

  /// Wire field `role`.
  final String? role;
}
