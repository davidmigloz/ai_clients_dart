part of 'management.dart';

/// Immutable Admin response for `ProjectSpendLimitDeletedResource`.
final class AdminProjectSpendLimitDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectSpendLimitDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectSpendLimitDeleted.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminProjectSpendLimitDeleted.deleted',
        adminBool,
      )! {
    if (object != 'project.spend_limit.deleted') {
      throw const FormatException(
        'Invalid AdminProjectSpendLimitDeleted.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `OrganizationSpendLimitDeletedResource`.
final class AdminOrganizationSpendLimitDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationSpendLimitDeleted.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationSpendLimitDeleted.object',
        adminString,
      )!,
      deleted = adminRequired(
        json,
        'deleted',
        'AdminOrganizationSpendLimitDeleted.deleted',
        adminBool,
      )! {
    if (object != 'organization.spend_limit.deleted') {
      throw const FormatException(
        'Invalid AdminOrganizationSpendLimitDeleted.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `deleted`.
  final bool deleted;
}

/// Immutable Admin response for `ProjectSpendLimitResource`.
final class AdminProjectSpendLimit extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminProjectSpendLimit.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminProjectSpendLimit.object',
        adminString,
      )!,
      thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminProjectSpendLimit.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminProjectSpendLimit.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminProjectSpendLimit.interval',
        adminString,
      )!,
      enforcement = adminRequired(
        json,
        'enforcement',
        'AdminProjectSpendLimit.enforcement',
        (v, c) => AdminSpendLimitEnforcement.fromJson(adminObject(v, c)),
      )!,
      notificationChannel = adminRequired(
        json,
        'notification_channel',
        'AdminProjectSpendLimit.notificationChannel',
        (v, c) => AdminEmailNotificationChannel.fromJson(adminObject(v, c)),
      )! {
    if (object != 'project.spend_limit') {
      throw const FormatException('Invalid AdminProjectSpendLimit.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`.
  final String currency;

  /// Wire field `interval`.
  final String interval;

  /// Wire field `enforcement`.
  final AdminSpendLimitEnforcement enforcement;

  /// Wire field `notification_channel`.
  final AdminEmailNotificationChannel notificationChannel;
}

/// Immutable Admin response for `SpendLimitEnforcement`.
final class AdminSpendLimitEnforcement extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminSpendLimitEnforcement.fromJson(super.json)
    : status = adminRequired(
        json,
        'status',
        'AdminSpendLimitEnforcement.status',
        adminString,
      )!;

  /// Wire field `status`.
  final String status;
}

/// Immutable Admin response for `EmailNotificationChannel`.
final class AdminEmailNotificationChannel extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminEmailNotificationChannel.fromJson(super.json)
    : type = adminRequired(
        json,
        'type',
        'AdminEmailNotificationChannel.type',
        adminString,
      )!,
      recipients = adminRequired(
        json,
        'recipients',
        'AdminEmailNotificationChannel.recipients',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      subjectPrefix = adminOptional(
        json,
        'subject_prefix',
        'AdminEmailNotificationChannel.subjectPrefix',
        adminString,
        nullable: true,
      ) {
    if (type != 'email') {
      throw const FormatException('Invalid AdminEmailNotificationChannel.type');
    }
  }

  /// Wire field `type`.
  final String type;

  /// Wire field `recipients`.
  final List<String> recipients;

  /// Wire field `subject_prefix`.
  final String? subjectPrefix;
}

/// Immutable Admin response for `OrganizationSpendLimitResource`.
final class AdminOrganizationSpendLimit extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationSpendLimit.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationSpendLimit.object',
        adminString,
      )!,
      thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminOrganizationSpendLimit.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminOrganizationSpendLimit.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminOrganizationSpendLimit.interval',
        adminString,
      )!,
      enforcement = adminRequired(
        json,
        'enforcement',
        'AdminOrganizationSpendLimit.enforcement',
        (v, c) => AdminSpendLimitEnforcement.fromJson(adminObject(v, c)),
      )!,
      notificationChannel = adminRequired(
        json,
        'notification_channel',
        'AdminOrganizationSpendLimit.notificationChannel',
        (v, c) => AdminEmailNotificationChannel.fromJson(adminObject(v, c)),
      )! {
    if (object != 'organization.spend_limit') {
      throw const FormatException('Invalid AdminOrganizationSpendLimit.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`.
  final String currency;

  /// Wire field `interval`.
  final String interval;

  /// Wire field `enforcement`.
  final AdminSpendLimitEnforcement enforcement;

  /// Wire field `notification_channel`.
  final AdminEmailNotificationChannel notificationChannel;
}

/// Validated Admin parameters for `UpdateProjectSpendLimitBody`.
final class AdminUpdateProjectSpendLimitBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateProjectSpendLimitBody({
    required int thresholdAmount,
    required String currency,
    required String interval,
    AdminSpendLimitEmailNotificationChannelParams? notificationChannel,
    bool clearNotificationChannel = false,
  }) => AdminUpdateProjectSpendLimitBody.fromJson({
    'threshold_amount': thresholdAmount,
    'currency': currency,
    'interval': interval,
    if (clearNotificationChannel)
      'notification_channel': null
    else if (notificationChannel != null)
      'notification_channel': notificationChannel.toJson(),
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateProjectSpendLimitBody copyWith({
    int? thresholdAmount,
    String? currency,
    String? interval,
    Object? notificationChannel = unsetCopyWithValue,
    bool? clearNotificationChannel,
  }) => AdminUpdateProjectSpendLimitBody(
    thresholdAmount: thresholdAmount ?? this.thresholdAmount,
    currency: currency ?? this.currency,
    interval: interval ?? this.interval,
    notificationChannel:
        adminCopy<AdminSpendLimitEmailNotificationChannelParams>(
          notificationChannel,
          this.notificationChannel,
          'AdminUpdateProjectSpendLimitBody.notificationChannel',
        ),
    clearNotificationChannel:
        clearNotificationChannel ??
        (identical(notificationChannel, unsetCopyWithValue)
            ? toJson().containsKey('notification_channel') &&
                  this.notificationChannel == null
            : notificationChannel == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateProjectSpendLimitBody.fromJson(Map<String, dynamic> json)
    : thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminUpdateProjectSpendLimitBody.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminUpdateProjectSpendLimitBody.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminUpdateProjectSpendLimitBody.interval',
        adminString,
      )!,
      notificationChannel = adminOptional(
        json,
        'notification_channel',
        'AdminUpdateProjectSpendLimitBody.notificationChannel',
        (v, c) => AdminSpendLimitEmailNotificationChannelParams.fromJson(
          adminObject(v, c),
        ),
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'threshold_amount',
        'currency',
        'interval',
        'notification_channel',
      ].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminUpdateProjectSpendLimitBody field',
      );
    }
    if (thresholdAmount < 1) {
      throw const FormatException(
        'Invalid AdminUpdateProjectSpendLimitBody.thresholdAmount',
      );
    }
    if (!const ['USD'].contains(currency)) {
      throw const FormatException(
        'Invalid AdminUpdateProjectSpendLimitBody.currency',
      );
    }
    if (!const ['month'].contains(interval)) {
      throw const FormatException(
        'Invalid AdminUpdateProjectSpendLimitBody.interval',
      );
    }
  }

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`. Accepts `USD`.
  final String currency;

  /// Wire field `interval`. Accepts `month`.
  final String interval;

  /// Wire field `notification_channel`.
  final AdminSpendLimitEmailNotificationChannelParams? notificationChannel;
}

/// Validated Admin parameters for `SpendLimitEmailNotificationChannelParams`.
final class AdminSpendLimitEmailNotificationChannelParams extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminSpendLimitEmailNotificationChannelParams({
    List<String>? recipients,
    String? subjectPrefix,
    bool clearSubjectPrefix = false,
  }) => AdminSpendLimitEmailNotificationChannelParams.fromJson({
    'type': 'email',
    'recipients': ?recipients,
    if (clearSubjectPrefix)
      'subject_prefix': null
    else
      'subject_prefix': ?subjectPrefix,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminSpendLimitEmailNotificationChannelParams copyWith({
    Object? recipients = unsetCopyWithValue,
    Object? subjectPrefix = unsetCopyWithValue,
    bool? clearSubjectPrefix,
  }) => AdminSpendLimitEmailNotificationChannelParams(
    recipients: adminCopyList<String>(
      recipients,
      this.recipients,
      'AdminSpendLimitEmailNotificationChannelParams.recipients',
    ),
    subjectPrefix: adminCopy<String>(
      subjectPrefix,
      this.subjectPrefix,
      'AdminSpendLimitEmailNotificationChannelParams.subjectPrefix',
    ),
    clearSubjectPrefix:
        clearSubjectPrefix ??
        (identical(subjectPrefix, unsetCopyWithValue)
            ? toJson().containsKey('subject_prefix') &&
                  this.subjectPrefix == null
            : subjectPrefix == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminSpendLimitEmailNotificationChannelParams.fromJson(
    Map<String, dynamic> json,
  ) : type = adminRequired(
        json,
        'type',
        'AdminSpendLimitEmailNotificationChannelParams.type',
        adminString,
      )!,
      recipients = adminOptional(
        json,
        'recipients',
        'AdminSpendLimitEmailNotificationChannelParams.recipients',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      subjectPrefix = adminOptional(
        json,
        'subject_prefix',
        'AdminSpendLimitEmailNotificationChannelParams.subjectPrefix',
        adminString,
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const ['type', 'recipients', 'subject_prefix'].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminSpendLimitEmailNotificationChannelParams field',
      );
    }
    if (type != 'email') {
      throw const FormatException(
        'Invalid AdminSpendLimitEmailNotificationChannelParams.type',
      );
    }
  }

  /// Wire field `type`.
  final String type;

  /// Wire field `recipients`.
  final List<String>? recipients;

  /// Wire field `subject_prefix`.
  final String? subjectPrefix;
}

/// Validated Admin parameters for `UpdateOrganizationSpendLimitBody`.
final class AdminUpdateOrganizationSpendLimitBody extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUpdateOrganizationSpendLimitBody({
    required int thresholdAmount,
    required String currency,
    required String interval,
    AdminSpendLimitEmailNotificationChannelParams? notificationChannel,
    bool clearNotificationChannel = false,
  }) => AdminUpdateOrganizationSpendLimitBody.fromJson({
    'threshold_amount': thresholdAmount,
    'currency': currency,
    'interval': interval,
    if (clearNotificationChannel)
      'notification_channel': null
    else if (notificationChannel != null)
      'notification_channel': notificationChannel.toJson(),
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUpdateOrganizationSpendLimitBody copyWith({
    int? thresholdAmount,
    String? currency,
    String? interval,
    Object? notificationChannel = unsetCopyWithValue,
    bool? clearNotificationChannel,
  }) => AdminUpdateOrganizationSpendLimitBody(
    thresholdAmount: thresholdAmount ?? this.thresholdAmount,
    currency: currency ?? this.currency,
    interval: interval ?? this.interval,
    notificationChannel:
        adminCopy<AdminSpendLimitEmailNotificationChannelParams>(
          notificationChannel,
          this.notificationChannel,
          'AdminUpdateOrganizationSpendLimitBody.notificationChannel',
        ),
    clearNotificationChannel:
        clearNotificationChannel ??
        (identical(notificationChannel, unsetCopyWithValue)
            ? toJson().containsKey('notification_channel') &&
                  this.notificationChannel == null
            : notificationChannel == null),
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUpdateOrganizationSpendLimitBody.fromJson(Map<String, dynamic> json)
    : thresholdAmount = adminRequired(
        json,
        'threshold_amount',
        'AdminUpdateOrganizationSpendLimitBody.thresholdAmount',
        adminInt,
      )!,
      currency = adminRequired(
        json,
        'currency',
        'AdminUpdateOrganizationSpendLimitBody.currency',
        adminString,
      )!,
      interval = adminRequired(
        json,
        'interval',
        'AdminUpdateOrganizationSpendLimitBody.interval',
        adminString,
      )!,
      notificationChannel = adminOptional(
        json,
        'notification_channel',
        'AdminUpdateOrganizationSpendLimitBody.notificationChannel',
        (v, c) => AdminSpendLimitEmailNotificationChannelParams.fromJson(
          adminObject(v, c),
        ),
        nullable: true,
      ),
      super(json) {
    if (json.keys.any(
      (key) => !const [
        'threshold_amount',
        'currency',
        'interval',
        'notification_channel',
      ].contains(key),
    )) {
      throw const FormatException(
        'Unknown AdminUpdateOrganizationSpendLimitBody field',
      );
    }
    if (thresholdAmount < 1) {
      throw const FormatException(
        'Invalid AdminUpdateOrganizationSpendLimitBody.thresholdAmount',
      );
    }
    if (!const ['USD'].contains(currency)) {
      throw const FormatException(
        'Invalid AdminUpdateOrganizationSpendLimitBody.currency',
      );
    }
    if (!const ['month'].contains(interval)) {
      throw const FormatException(
        'Invalid AdminUpdateOrganizationSpendLimitBody.interval',
      );
    }
  }

  /// Wire field `threshold_amount`.
  final int thresholdAmount;

  /// Wire field `currency`. Accepts `USD`.
  final String currency;

  /// Wire field `interval`. Accepts `month`.
  final String interval;

  /// Wire field `notification_channel`.
  final AdminSpendLimitEmailNotificationChannelParams? notificationChannel;
}
