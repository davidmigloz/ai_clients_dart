import 'admin_json.dart';

/// Writable monthly API-key hard spend limit in USD cents.
final class ProjectKeySpendLimit extends AdminJsonValue {
  /// Configures the positive monthly threshold.
  ProjectKeySpendLimit({required this.thresholdAmount}) {
    validate();
  }

  /// Amount in USD cents.
  final int thresholdAmount;

  /// Reads a writable limit.
  factory ProjectKeySpendLimit.fromJson(Map<String, dynamic> json) {
    adminTag(json, 'currency', 'USD', 'ProjectKeySpendLimit');
    adminTag(json, 'interval', 'month', 'ProjectKeySpendLimit');
    return ProjectKeySpendLimit(
      thresholdAmount: adminInt(
        json['threshold_amount'],
        'Project key spend threshold',
      ),
    );
  }

  @override
  void validate() {
    if (adminInt(thresholdAmount, 'Project key spend threshold') < 1) {
      throw const FormatException(
        'Project key spend threshold must be positive',
      );
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'threshold_amount': thresholdAmount,
    'currency': 'USD',
    'interval': 'month',
  };

  /// Copies this value, retaining fields that are omitted.
  ProjectKeySpendLimit copyWith({int? thresholdAmount}) => ProjectKeySpendLimit(
    thresholdAmount: thresholdAmount ?? this.thresholdAmount,
  );
}

/// The reported limit and its current enforcement state.
final class ProjectKeySpendLimitStatus extends AdminJsonValue {
  /// Reads the limit without closing the returned enforcement enum.
  ProjectKeySpendLimitStatus.fromJson(Map<String, dynamic> json)
    : _json = adminSnapshot(json, 'ProjectKeySpendLimitStatus'),
      thresholdAmount = adminInt(
        json['threshold_amount'],
        'Project key spend threshold',
      ),
      currency = adminString(json['currency'], 'Project key spend currency'),
      interval = adminString(json['interval'], 'Project key spend interval'),
      enforcementStatus = adminString(
        adminObject(
          json['enforcement'],
          'Project key spend enforcement',
        )['status'],
        'Project key spend enforcement status',
      );

  final Map<String, dynamic> _json;

  /// Configured amount in cents.
  final int thresholdAmount;

  /// Currency reported by the service.
  final String currency;

  /// Evaluation interval.
  final String interval;

  /// The current status, commonly `enforcing` or `inactive`.
  final String enforcementStatus;

  @override
  Map<String, dynamic> toJson() => {..._json};
}

/// Creates an API key owned by an existing project service account.
final class CreateProjectServiceAccountApiKeyRequest extends AdminJsonValue {
  /// Captures key settings and the optional monthly limit.
  CreateProjectServiceAccountApiKeyRequest({
    this.name,
    List<String>? scopes,
    this.expiresInSeconds,
    this.clearExpiresInSeconds = false,
    this.spendLimit,
    this.clearSpendLimit = false,
  }) : scopes = scopes == null ? null : List.unmodifiable(scopes) {
    validate();
  }

  /// Display name.
  final String? name;

  /// Restrictions to apply to the key.
  final List<String>? scopes;

  /// Relative lifetime in seconds.
  final int? expiresInSeconds;

  /// Sends explicit null for the lifetime.
  final bool clearExpiresInSeconds;

  /// Hard cap for monthly spend.
  final ProjectKeySpendLimit? spendLimit;

  /// Sends explicit null for the limit.
  final bool clearSpendLimit;

  @override
  void validate() {
    if ((clearExpiresInSeconds && expiresInSeconds != null) ||
        (clearSpendLimit && spendLimit != null)) {
      throw const FormatException(
        'Cannot supply and clear the same key setting',
      );
    }
    final expiry = expiresInSeconds;
    if (!clearExpiresInSeconds &&
        expiry != null &&
        (!expiry.isFinite || expiry < 1 || expiry > 31536000)) {
      throw const FormatException('Service account key expiry is out of range');
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'name': ?name,
    'scopes': ?scopes,
    if (clearExpiresInSeconds)
      'expires_in_seconds': null
    else
      'expires_in_seconds': ?expiresInSeconds,
    if (clearSpendLimit)
      'spend_limit': null
    else
      'spend_limit': ?spendLimit?.toJson(),
  };

  /// Copies this value, retaining fields that are omitted.
  CreateProjectServiceAccountApiKeyRequest copyWith({
    Object? name = unsetCopyWithValue,
    Object? scopes = unsetCopyWithValue,
    Object? expiresInSeconds = unsetCopyWithValue,
    bool? clearExpiresInSeconds,
    Object? spendLimit = unsetCopyWithValue,
    bool? clearSpendLimit,
  }) => CreateProjectServiceAccountApiKeyRequest(
    name: identical(name, unsetCopyWithValue) ? this.name : name as String?,
    scopes: identical(scopes, unsetCopyWithValue)
        ? this.scopes
        : copyListValue<String>(scopes),
    expiresInSeconds:
        clearExpiresInSeconds == true &&
            identical(expiresInSeconds, unsetCopyWithValue)
        ? null
        : identical(expiresInSeconds, unsetCopyWithValue)
        ? this.expiresInSeconds
        : expiresInSeconds as int?,
    clearExpiresInSeconds:
        clearExpiresInSeconds ??
        (identical(expiresInSeconds, unsetCopyWithValue)
            ? this.clearExpiresInSeconds
            : expiresInSeconds == null),
    spendLimit:
        clearSpendLimit == true && identical(spendLimit, unsetCopyWithValue)
        ? null
        : identical(spendLimit, unsetCopyWithValue)
        ? this.spendLimit
        : spendLimit as ProjectKeySpendLimit?,
    clearSpendLimit:
        clearSpendLimit ??
        (identical(spendLimit, unsetCopyWithValue)
            ? this.clearSpendLimit
            : spendLimit == null),
  );
}

/// A newly created service-account key. The value is visible only at creation.
final class CreatedProjectServiceAccountApiKey extends AdminJsonValue {
  /// Decodes the created key and protects automatic diagnostics.
  CreatedProjectServiceAccountApiKey.fromJson(Map<String, dynamic> json)
    : _json = adminSnapshot(json, 'CreatedProjectServiceAccountApiKey'),
      id = adminString(json['id'], 'Created key ID'),
      name = adminString(json['name'], 'Created key name'),
      value = adminString(json['value'], 'Created key value'),
      createdAt = adminInt(json['created_at'], 'Created key timestamp'),
      expiresAt = adminOptional(
        json,
        'expires_at',
        'Created key expires_at',
        adminInt,
        nullable: true,
      ),
      spendLimit = adminOptional(
        json,
        'spend_limit',
        'Created key spend limit',
        (value, context) =>
            ProjectKeySpendLimitStatus.fromJson(adminObject(value, context)),
        nullable: true,
      ) {
    adminTag(
      json,
      'object',
      'organization.project.service_account.api_key',
      'CreatedProjectServiceAccountApiKey',
    );
  }

  final Map<String, dynamic> _json;

  /// Key ID.
  final String id;

  /// Display name.
  final String name;

  /// The full credential. Store it securely.
  final String value;

  /// Key creation time in Unix seconds.
  final int createdAt;

  /// Expiration time in Unix seconds, when supplied.
  final int? expiresAt;

  /// Enforced monthly cap, when configured.
  final ProjectKeySpendLimitStatus? spendLimit;

  @override
  Map<String, dynamic> toJson() => {..._json};
}

/// Email delivery configuration for a monthly spend alert.
final class SpendAlertEmail extends AdminJsonValue {
  /// Configures the addresses and optional subject prefix.
  SpendAlertEmail({
    required List<String> recipients,
    this.subjectPrefix,
    bool hasSubjectPrefix = false,
  }) : recipients = List.unmodifiable(recipients),
       hasSubjectPrefix = hasSubjectPrefix || subjectPrefix != null;

  /// Reads the email channel.
  factory SpendAlertEmail.fromJson(Map<String, dynamic> json) {
    adminTag(json, 'type', 'email', 'SpendAlertEmail');
    return SpendAlertEmail(
      recipients: [
        for (final item in adminList(
          json['recipients'],
          'Spend alert recipients',
        ))
          adminString(item, 'Spend alert recipient'),
      ],
      subjectPrefix: adminOptional(
        json,
        'subject_prefix',
        'Spend alert subject prefix',
        adminString,
        nullable: true,
      ),
      hasSubjectPrefix: json.containsKey('subject_prefix'),
    );
  }

  /// Recipient addresses.
  final List<String> recipients;

  /// Optional prefix applied to notification subjects.
  final String? subjectPrefix;

  /// Whether the prefix is present, including explicit null.
  final bool hasSubjectPrefix;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'email',
    'recipients': recipients,
    if (hasSubjectPrefix) 'subject_prefix': subjectPrefix,
  };

  /// Copies this value, retaining fields that are omitted.
  SpendAlertEmail copyWith({
    List<String>? recipients,
    Object? subjectPrefix = unsetCopyWithValue,
    bool? hasSubjectPrefix,
  }) => SpendAlertEmail(
    recipients: recipients ?? this.recipients,
    subjectPrefix: identical(subjectPrefix, unsetCopyWithValue)
        ? this.subjectPrefix
        : subjectPrefix as String?,
    hasSubjectPrefix:
        hasSubjectPrefix ??
        (identical(subjectPrefix, unsetCopyWithValue)
            ? this.hasSubjectPrefix
            : subjectPrefix == null),
  );
}

/// Sets or replaces a monthly spend notification.
final class SaveSpendAlertRequest extends AdminJsonValue {
  /// Sets the threshold in cents and the email channel.
  SaveSpendAlertRequest({required this.thresholdAmount, required this.email}) {
    validate();
  }

  /// Threshold in USD cents.
  final int thresholdAmount;

  /// Notification delivery channel.
  final SpendAlertEmail email;

  @override
  void validate() {
    if (adminInt(thresholdAmount, 'Spend alert threshold') < 0) {
      throw const FormatException('Spend alert threshold must be nonnegative');
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'threshold_amount': thresholdAmount,
    'currency': 'USD',
    'interval': 'month',
    'notification_channel': email.toJson(),
  };

  /// Copies this value, retaining fields that are omitted.
  SaveSpendAlertRequest copyWith({
    int? thresholdAmount,
    SpendAlertEmail? email,
  }) => SaveSpendAlertRequest(
    thresholdAmount: thresholdAmount ?? this.thresholdAmount,
    email: email ?? this.email,
  );
}

/// An organization or project spend alert.
final class SpendAlert extends AdminJsonValue {
  /// Reads an alert and validates its scope when provided.
  SpendAlert.fromJson(Map<String, dynamic> json, {String? expectedObject})
    : _json = adminSnapshot(json, 'SpendAlert'),
      id = adminString(json['id'], 'Spend alert ID'),
      object = adminString(json['object'], 'Spend alert object'),
      thresholdAmount = adminInt(
        json['threshold_amount'],
        'Spend alert threshold',
      ),
      currency = adminString(json['currency'], 'Spend alert currency'),
      interval = adminString(json['interval'], 'Spend alert interval'),
      email = SpendAlertEmail.fromJson(
        adminObject(
          json['notification_channel'],
          'Spend alert notification channel',
        ),
      ) {
    if (!const {
          'organization.spend_alert',
          'project.spend_alert',
        }.contains(object) ||
        (expectedObject != null && expectedObject != object)) {
      throw const FormatException('Unexpected spend alert scope');
    }
  }

  final Map<String, dynamic> _json;

  /// Alert ID.
  final String id;

  /// Result discriminator including its scope.
  final String object;

  /// Threshold in cents.
  final int thresholdAmount;

  /// Threshold currency.
  final String currency;

  /// Evaluation period.
  final String interval;

  /// Configured email notification channel.
  final SpendAlertEmail email;

  @override
  Map<String, dynamic> toJson() => {..._json};
}

/// One page of Admin items using first/last ID cursors.
final class AdminIdPage<T extends AdminJsonValue> extends AdminJsonValue {
  /// Reads a list page. Some endpoints omit cursors when no IDs are available.
  AdminIdPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) read, {
    bool requireCursors = false,
    String Function(T)? itemId,
  }) : _json = adminSnapshot(json, 'AdminIdPage'),
       data = List.unmodifiable(
         adminList(
           json['data'],
           'Admin page data',
         ).map((Object? row) => read(adminObject(row, 'Admin page row'))),
       ),
       firstId = _readCursor(json, 'first_id', requireCursors),
       lastId = _readCursor(json, 'last_id', requireCursors),
       hasMore = adminBool(json['has_more'], 'Admin page has_more') {
    adminTag(json, 'object', 'list', 'AdminIdPage');
    nextAfter = hasMore
        ? lastId ?? (data.isEmpty ? null : itemId?.call(data.last))
        : null;
  }

  final Map<String, dynamic> _json;

  /// Items in the page.
  final List<T> data;

  /// First item ID for reverse paging.
  final String? firstId;

  /// The last ID returned in the page metadata.
  final String? lastId;

  /// Use as the next after cursor with the same filters, when available.
  late final String? nextAfter;

  /// Whether another page exists.
  final bool hasMore;

  @override
  Map<String, dynamic> toJson() => {..._json};
}

String? _readCursor(Map<String, dynamic> json, String key, bool required) =>
    required
    ? adminRequired(json, key, key, adminString, nullable: true)
    : adminOptional(json, key, key, adminString, nullable: true);

/// Confirmation that an Admin resource was deleted.
final class AdminDeleted extends AdminJsonValue {
  /// Reads an acknowledgement with the expected object tag.
  AdminDeleted.fromJson(Map<String, dynamic> json, this.object)
    : id = adminString(json['id'], 'Deleted Admin item ID'),
      deleted = adminBool(json['deleted'], 'Admin item deleted') {
    adminTag(json, 'object', object, 'AdminDeleted');
  }

  /// Deletion response discriminator.
  final String object;

  /// ID of the resource.
  final String id;

  /// Whether deletion succeeded.
  final bool deleted;

  @override
  Map<String, dynamic> toJson() => {
    'object': object,
    'id': id,
    'deleted': deleted,
  };
}
