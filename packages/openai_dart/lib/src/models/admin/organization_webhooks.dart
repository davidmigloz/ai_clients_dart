part of 'management.dart';

/// Immutable Admin response for `OrganizationDeletedWebhookEndpointResource`.
final class AdminOrganizationDeletedWebhookEndpoint extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationDeletedWebhookEndpoint.fromJson(super.json)
    : id = adminRequired(
        json,
        'id',
        'AdminOrganizationDeletedWebhookEndpoint.id',
        adminString,
      )!,
      object = adminRequired(
        json,
        'object',
        'AdminOrganizationDeletedWebhookEndpoint.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminOrganizationDeletedWebhookEndpoint.deleted',
        adminBool,
      )! {
    if (object != 'webhook_endpoint.deleted') {
      throw const FormatException(
        'Invalid AdminOrganizationDeletedWebhookEndpoint.object',
      );
    }
    if (!deleted) {
      throw const FormatException(
        'Invalid AdminOrganizationDeletedWebhookEndpoint.deleted',
      );
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `OrganizationWebhookEndpointListResource`.
final class AdminOrganizationWebhookEndpointList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationWebhookEndpointList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationWebhookEndpointList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationWebhookEndpointList.data',
        (v, c) => List<AdminOrganizationWebhookEndpoint>.unmodifiable(
          adminList(v, c).map(
            (item) =>
                AdminOrganizationWebhookEndpoint.fromJson(adminObject(item, c)),
          ),
        ),
      )!,
      firstId = adminRequired(
        json,
        'first_id',
        'AdminOrganizationWebhookEndpointList.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminRequired(
        json,
        'last_id',
        'AdminOrganizationWebhookEndpointList.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminOrganizationWebhookEndpointList.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEndpointList.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminOrganizationWebhookEndpoint> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `OrganizationWebhookEndpointBody`.
final class AdminOrganizationWebhookEndpoint extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationWebhookEndpoint.fromJson(super.json)
    : id = adminRequired(
        json,
        'id',
        'AdminOrganizationWebhookEndpoint.id',
        adminString,
      )!,
      object = adminRequired(
        json,
        'object',
        'AdminOrganizationWebhookEndpoint.object',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminOrganizationWebhookEndpoint.createdAt',
        adminInt,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminOrganizationWebhookEndpoint.name',
        adminString,
      )!,
      url = adminRequired(
        json,
        'url',
        'AdminOrganizationWebhookEndpoint.url',
        adminString,
      )!,
      eventTypes = adminRequired(
        json,
        'event_types',
        'AdminOrganizationWebhookEndpoint.eventTypes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      signingSecretHint = adminRequired(
        json,
        'signing_secret_hint',
        'AdminOrganizationWebhookEndpoint.signingSecretHint',
        adminString,
        nullable: true,
      ),
      updatedAt = adminRequired(
        json,
        'updated_at',
        'AdminOrganizationWebhookEndpoint.updatedAt',
        adminInt,
        nullable: true,
      ) {
    if (object != 'webhook_endpoint') {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEndpoint.object',
      );
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `object`.
  final String object;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `name`.
  final String name;

  /// Wire field `url`.
  final String url;

  /// Wire field `event_types`.
  final List<String> eventTypes;

  /// Wire field `signing_secret_hint`.
  final String? signingSecretHint;

  /// Wire field `updated_at`.
  final int? updatedAt;
}

/// Immutable Admin response for `OrganizationWebhookEventTypeListResource`.
final class AdminOrganizationWebhookEventTypeList extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationWebhookEventTypeList.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationWebhookEventTypeList.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationWebhookEventTypeList.data',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEventTypeList.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<String> data;
}

/// Validated Admin parameters for `OrganizationCreateEndpointBody`.
final class AdminOrganizationCreateEndpointBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminOrganizationCreateEndpointBody({
    required String name,
    required String url,
    required List<String> eventTypes,
  }) => AdminOrganizationCreateEndpointBody.fromJson({
    'name': name,
    'url': url,
    'event_types': eventTypes,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminOrganizationCreateEndpointBody copyWith({
    String? name,
    String? url,
    List<String>? eventTypes,
  }) => AdminOrganizationCreateEndpointBody(
    name: name ?? this.name,
    url: url ?? this.url,
    eventTypes: eventTypes ?? this.eventTypes,
  );

  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationCreateEndpointBody.fromJson(Map<String, dynamic> json)
    : name = adminRequired(
        json,
        'name',
        'AdminOrganizationCreateEndpointBody.name',
        adminString,
      )!,
      url = adminRequired(
        json,
        'url',
        'AdminOrganizationCreateEndpointBody.url',
        adminString,
      )!,
      eventTypes = adminRequired(
        json,
        'event_types',
        'AdminOrganizationCreateEndpointBody.eventTypes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      super(json) {
    if (json.keys.any(
      (key) => !const ['name', 'url', 'event_types'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminOrganizationCreateEndpointBody field',
      );
    }
    if (name.runes.isEmpty || name.runes.length > 256) {
      throw const FormatException(
        'Invalid AdminOrganizationCreateEndpointBody.name',
      );
    }
    if (url.runes.length > 2048 ||
        !RegExp(r'^https://[^/\s?#]+').hasMatch(url)) {
      throw const FormatException(
        'Invalid AdminOrganizationCreateEndpointBody.url',
      );
    }
    if (eventTypes.isEmpty) {
      throw const FormatException(
        'Invalid AdminOrganizationCreateEndpointBody.eventTypes',
      );
    }
    for (final element in eventTypes) {
      if (element.runes.isEmpty) {
        throw const FormatException(
          'Invalid AdminOrganizationCreateEndpointBody.eventTypes',
        );
      }
    }
  }

  /// Wire field `name`.
  final String name;

  /// Wire field `url`.
  final String url;

  /// Wire field `event_types`.
  final List<String> eventTypes;
}

/// Immutable Admin response for `OrganizationWebhookEndpointWithSecretResource`.
final class AdminOrganizationWebhookEndpointWithSecret extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationWebhookEndpointWithSecret.fromJson(super.json)
    : id = adminRequired(
        json,
        'id',
        'AdminOrganizationWebhookEndpointWithSecret.id',
        adminString,
      )!,
      object = adminRequired(
        json,
        'object',
        'AdminOrganizationWebhookEndpointWithSecret.object',
        adminString,
      )!,
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminOrganizationWebhookEndpointWithSecret.createdAt',
        adminInt,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminOrganizationWebhookEndpointWithSecret.name',
        adminString,
      )!,
      url = adminRequired(
        json,
        'url',
        'AdminOrganizationWebhookEndpointWithSecret.url',
        adminString,
      )!,
      eventTypes = adminRequired(
        json,
        'event_types',
        'AdminOrganizationWebhookEndpointWithSecret.eventTypes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      signingSecretHint = adminRequired(
        json,
        'signing_secret_hint',
        'AdminOrganizationWebhookEndpointWithSecret.signingSecretHint',
        adminString,
        nullable: true,
      ),
      updatedAt = adminRequired(
        json,
        'updated_at',
        'AdminOrganizationWebhookEndpointWithSecret.updatedAt',
        adminInt,
        nullable: true,
      ),
      signingSecret = adminRequired(
        json,
        'signing_secret',
        'AdminOrganizationWebhookEndpointWithSecret.signingSecret',
        adminString,
      )! {
    if (object != 'webhook_endpoint') {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEndpointWithSecret.object',
      );
    }
  }

  /// Wire field `id`.
  final String id;

  /// Wire field `object`.
  final String object;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `name`.
  final String name;

  /// Wire field `url`.
  final String url;

  /// Wire field `event_types`.
  final List<String> eventTypes;

  /// Wire field `signing_secret_hint`.
  final String? signingSecretHint;

  /// Wire field `updated_at`.
  final int? updatedAt;

  /// Private value. Never log the serialized record.
  final String signingSecret;
}

/// Validated Admin parameters for `OrganizationUpdateEndpointBody`.
final class AdminOrganizationUpdateEndpointBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminOrganizationUpdateEndpointBody({
    String? name,
    String? url,
    List<String>? eventTypes,
  }) => AdminOrganizationUpdateEndpointBody.fromJson({
    'name': ?name,
    'url': ?url,
    'event_types': ?eventTypes,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminOrganizationUpdateEndpointBody copyWith({
    Object? name = unsetCopyWithValue,
    Object? url = unsetCopyWithValue,
    Object? eventTypes = unsetCopyWithValue,
  }) => AdminOrganizationUpdateEndpointBody(
    name: adminCopy<String>(
      name,
      this.name,
      'AdminOrganizationUpdateEndpointBody.name',
    ),
    url: adminCopy<String>(
      url,
      this.url,
      'AdminOrganizationUpdateEndpointBody.url',
    ),
    eventTypes: adminCopyList<String>(
      eventTypes,
      this.eventTypes,
      'AdminOrganizationUpdateEndpointBody.eventTypes',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationUpdateEndpointBody.fromJson(Map<String, dynamic> json)
    : name = adminOptional(
        json,
        'name',
        'AdminOrganizationUpdateEndpointBody.name',
        adminString,
      ),
      url = adminOptional(
        json,
        'url',
        'AdminOrganizationUpdateEndpointBody.url',
        adminString,
      ),
      eventTypes = adminOptional(
        json,
        'event_types',
        'AdminOrganizationUpdateEndpointBody.eventTypes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['name', 'url', 'event_types'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminOrganizationUpdateEndpointBody field',
      );
    }
    if (name case final name?) {
      if (name.runes.isEmpty || name.runes.length > 256) {
        throw const FormatException(
          'Invalid AdminOrganizationUpdateEndpointBody.name',
        );
      }
    }
    if (url case final url?) {
      if (url.runes.length > 2048 ||
          !RegExp(r'^https://[^/\s?#]+').hasMatch(url)) {
        throw const FormatException(
          'Invalid AdminOrganizationUpdateEndpointBody.url',
        );
      }
    }
    if (eventTypes case final eventTypes?) {
      if (eventTypes.isEmpty) {
        throw const FormatException(
          'Invalid AdminOrganizationUpdateEndpointBody.eventTypes',
        );
      }
      for (final element in eventTypes) {
        if (element.runes.isEmpty) {
          throw const FormatException(
            'Invalid AdminOrganizationUpdateEndpointBody.eventTypes',
          );
        }
      }
    }
  }

  /// Wire field `name`.
  final String? name;

  /// Wire field `url`.
  final String? url;

  /// Wire field `event_types`.
  final List<String>? eventTypes;
}

/// Validated Admin parameters for `OrganizationRotateSecretBody`.
final class AdminOrganizationRotateSecretBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminOrganizationRotateSecretBody({
    bool? keepOldSecretActiveFor24Hours,
  }) => AdminOrganizationRotateSecretBody.fromJson({
    'keep_old_secret_active_for_24_hours': ?keepOldSecretActiveFor24Hours,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminOrganizationRotateSecretBody copyWith({
    Object? keepOldSecretActiveFor24Hours = unsetCopyWithValue,
  }) => AdminOrganizationRotateSecretBody(
    keepOldSecretActiveFor24Hours: adminCopy<bool>(
      keepOldSecretActiveFor24Hours,
      this.keepOldSecretActiveFor24Hours,
      'AdminOrganizationRotateSecretBody.keepOldSecretActiveFor24Hours',
    ),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationRotateSecretBody.fromJson(Map<String, dynamic> json)
    : keepOldSecretActiveFor24Hours = adminOptional(
        json,
        'keep_old_secret_active_for_24_hours',
        'AdminOrganizationRotateSecretBody.keepOldSecretActiveFor24Hours',
        adminBool,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['keep_old_secret_active_for_24_hours'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminOrganizationRotateSecretBody field',
      );
    }
  }

  /// Wire field `keep_old_secret_active_for_24_hours`.
  final bool? keepOldSecretActiveFor24Hours;
}

/// Validated Admin parameters for `OrganizationTestEndpointBody`.
final class AdminOrganizationTestEndpointBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminOrganizationTestEndpointBody({required String eventType}) =>
      AdminOrganizationTestEndpointBody.fromJson({'event_type': eventType});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminOrganizationTestEndpointBody copyWith({String? eventType}) =>
      AdminOrganizationTestEndpointBody(eventType: eventType ?? this.eventType);

  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationTestEndpointBody.fromJson(Map<String, dynamic> json)
    : eventType = adminRequired(
        json,
        'event_type',
        'AdminOrganizationTestEndpointBody.eventType',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['event_type'].contains(key))) {
      throw const FormatException(
        'Unknown AdminOrganizationTestEndpointBody field',
      );
    }
    if (eventType.runes.isEmpty) {
      throw const FormatException(
        'Invalid AdminOrganizationTestEndpointBody.eventType',
      );
    }
  }

  /// Wire field `event_type`.
  final String eventType;
}

/// Immutable Admin response for `OrganizationWebhookEndpointTestResultResource`.
final class AdminOrganizationWebhookEndpointTestResult extends _Record {
  /// True when the destination returned a successful HTTP status.
  bool get receiverSucceeded => statusCode >= 200 && statusCode < 300;

  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationWebhookEndpointTestResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationWebhookEndpointTestResult.object',
        adminString,
      )!,
      webhookEndpointId = adminRequired(
        json,
        'webhook_endpoint_id',
        'AdminOrganizationWebhookEndpointTestResult.webhookEndpointId',
        adminString,
      )!,
      eventType = adminRequired(
        json,
        'event_type',
        'AdminOrganizationWebhookEndpointTestResult.eventType',
        adminString,
      )!,
      statusCode = adminRequired(
        json,
        'status_code',
        'AdminOrganizationWebhookEndpointTestResult.statusCode',
        adminInt,
      )!,
      success = adminRequired(
        json,
        'success',
        'AdminOrganizationWebhookEndpointTestResult.success',
        adminBool,
      )! {
    if (object != 'webhook_endpoint.test') {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEndpointTestResult.object',
      );
    }
    if (!success) {
      throw const FormatException(
        'Invalid AdminOrganizationWebhookEndpointTestResult.success',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `webhook_endpoint_id`.
  final String webhookEndpointId;

  /// Wire field `event_type`.
  final String eventType;

  /// Wire field `status_code`.
  final int statusCode;

  /// Dispatch completed. Inspect statusCode for the receiver response.
  final bool success;
}
