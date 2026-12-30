import 'admin_json.dart';

abstract class _HealthValue extends AdminJsonValue {
  _HealthValue(Map<String, dynamic> json, String context)
    : rawJson = adminSnapshot(json, context);

  /// The immutable original fields, including future response metadata.
  final Map<String, dynamic> rawJson;

  @override
  Map<String, dynamic> toJson() => {...rawJson};
}

/// A condition for an organization or project health alert.
final class HealthAlertCondition extends _HealthValue {
  HealthAlertCondition._(Map<String, dynamic> json)
    : super(json, 'HealthAlertCondition');

  /// Alerts when the selected HTTP error rate exceeds [threshold].
  factory HealthAlertCondition.errorRate({
    required double threshold,
    required int windowSeconds,
    String? statusClass,
    List<int>? statusCodes,
  }) => HealthAlertCondition._({
    'type': 'error_rate',
    'threshold': threshold,
    'window_seconds': windowSeconds,
    'status_class': ?statusClass,
    'status_codes': ?statusCodes,
  })..validate();

  /// Alerts when the prompt cache hit rate falls below [threshold].
  factory HealthAlertCondition.promptCacheHitRate({
    required double threshold,
  }) => HealthAlertCondition._({
    'type': 'prompt_cache_hit_rate',
    'threshold': threshold,
  })..validate();

  /// Alerts on sustained requests/minute or tokens/minute utilization.
  factory HealthAlertCondition.rateLimitUtilization({
    required String metric,
    double? threshold,
    int? consecutiveMinutes,
  }) => HealthAlertCondition._({
    'type': 'rate_limit_utilization',
    'metric': metric,
    'threshold': ?threshold,
    'consecutive_minutes': ?consecutiveMinutes,
  })..validate();

  /// Alerts when too many eligible requests fall back to another service tier.
  factory HealthAlertCondition.serviceTierFallbackRate({
    required double threshold,
    String? sourceTier,
  }) => HealthAlertCondition._({
    'type': 'service_tier_fallback_rate',
    'threshold': threshold,
    'source_tier': ?sourceTier,
  })..validate();

  /// Parses a known or future returned condition, preserving exact JSON.
  factory HealthAlertCondition.fromJson(Map<String, dynamic> json) {
    adminString(json['type'], 'Health alert condition.type');
    return HealthAlertCondition._(json);
  }

  /// The condition discriminator.
  String get type =>
      adminString(rawJson['type'], 'Health alert condition.type');

  /// Fraction triggering an alert, if explicitly set or returned.
  double? get threshold => _healthNumber(rawJson['threshold'], 'threshold');

  /// Error-rate window length in seconds.
  int? get windowSeconds =>
      _healthInt(rawJson['window_seconds'], 'window_seconds');

  /// Rate limit metric, such as `rpm` or `tpm`.
  String? get metric => _healthString(rawJson['metric'], 'metric');

  /// Sustained utilization delay in minutes.
  int? get consecutiveMinutes =>
      _healthInt(rawJson['consecutive_minutes'], 'consecutive_minutes');

  /// HTTP failure class used by the error-rate rule.
  String? get statusClass =>
      _healthString(rawJson['status_class'], 'status_class');

  /// HTTP codes monitored by an error-rate rule.
  List<int>? get statusCodes =>
      _healthList(rawJson['status_codes'], 'status_codes', adminInt);

  /// Service tier used as the fallback source.
  String? get sourceTier =>
      _healthString(rawJson['source_tier'], 'source_tier');

  @override
  void validate() {
    final value = threshold;
    if (value != null && (value < 0 || value > 1)) {
      throw const FormatException(
        'Health alert threshold must be between 0 and 1',
      );
    }
    if (type != 'rate_limit_utilization' && value == null) {
      throw const FormatException(
        'Health alert condition requires a threshold',
      );
    }
    switch (type) {
      case 'error_rate':
        final seconds = windowSeconds;
        if (!const {300, 900, 1800}.contains(seconds)) {
          throw const FormatException(
            'Health alert error window must be 300, 900 or 1800 seconds',
          );
        }
        final codes = statusCodes;
        if (codes != null &&
            (codes.isEmpty ||
                codes.length > 100 ||
                codes.any((code) => code < 400 || code > 599))) {
          throw const FormatException(
            'Health alert status code filter is out of range',
          );
        }
        adminOptional(rawJson, 'status_class', 'status_class', adminString);
        if (statusClass != null &&
            !const {'all', '4xx', '5xx'}.contains(statusClass)) {
          throw const FormatException(
            'Unsupported health alert HTTP status class',
          );
        }
      case 'rate_limit_utilization':
        if (metric != 'rpm' && metric != 'tpm') {
          throw const FormatException(
            'Unsupported health alert rate limit metric',
          );
        }
        if (consecutiveMinutes case final minutes?
            when minutes < 1 || minutes > 60) {
          throw const FormatException(
            'Health alert consecutive minutes must be 1 to 60',
          );
        }
      case 'service_tier_fallback_rate':
        if (sourceTier != null && sourceTier != 'fast') {
          throw const FormatException(
            'Unsupported health alert fallback source tier',
          );
        }
      case 'prompt_cache_hit_rate':
        break;
      default:
        throw const FormatException(
          'Unsupported writable health alert condition',
        );
    }
  }
}

/// Filter dimensions for health alert rules.
final class HealthAlertFilters extends _HealthValue {
  /// Creates filters with provided lists. An empty list is explicit.
  HealthAlertFilters({
    List<String>? projectIds,
    List<String>? models,
    List<String>? serviceTiers,
    List<String>? observabilityTags,
  }) : super({
         'project_ids': ?projectIds,
         'models': ?models,
         'service_tiers': ?serviceTiers,
         'observability_tags': ?observabilityTags,
       }, 'HealthAlertFilters');

  /// Reads filters, including explicit nulls returned in a wire object.
  HealthAlertFilters.fromJson(Map<String, dynamic> json)
    : super(json, 'HealthAlertFilters');

  /// Projects in scope.
  List<String>? get projectIds =>
      _healthStrings(rawJson['project_ids'], 'project_ids');

  /// Models in scope.
  List<String>? get models => _healthStrings(rawJson['models'], 'models');

  /// Service tiers in scope.
  List<String>? get serviceTiers =>
      _healthStrings(rawJson['service_tiers'], 'service_tiers');

  /// Observability tags in scope.
  List<String>? get observabilityTags =>
      _healthStrings(rawJson['observability_tags'], 'observability_tags');

  @override
  void validate() {
    _healthStringBounds(projectIds, 'project_ids', 200, 1, 128);
    _healthStringBounds(models, 'models', 64, 1, 256);
    _healthStringBounds(observabilityTags, 'observability_tags', 64, 1, 64);
    if ((serviceTiers?.length ?? 0) > 16) {
      throw const FormatException(
        'Health alert accepts at most 16 service tiers',
      );
    }
    if (serviceTiers?.any(
          (tier) =>
              !const {'default', 'priority', 'flex', 'scale'}.contains(tier),
        ) ??
        false) {
      throw const FormatException('Unsupported health alert service tier');
    }
    adminOptional(
      rawJson,
      'observability_tags',
      'observability_tags',
      adminList,
    );
    final pattern = RegExp(r'^[a-z0-9][a-z0-9._-]{0,63}$');
    if (observabilityTags?.any(
          (tag) => pattern.matchAsPrefix(tag)?.end != tag.length,
        ) ??
        false) {
      throw const FormatException('Invalid health alert observability tag');
    }
  }
}

/// Email recipients and enablement for health alerts.
final class HealthAlertEmailNotifications extends _HealthValue {
  /// Creates an email routing configuration.
  HealthAlertEmailNotifications({
    bool? enabled,
    bool? organizationOwners,
    bool? projectOwners,
    List<String>? addresses,
  }) : super({
         'enabled': ?enabled,
         'org_owners': ?organizationOwners,
         'project_owners': ?projectOwners,
         'addresses': ?addresses,
       }, 'HealthAlertEmailNotifications');

  /// Reads email settings.
  HealthAlertEmailNotifications.fromJson(Map<String, dynamic> json)
    : super(json, 'HealthAlertEmailNotifications');

  /// Whether this alert rule sends email.
  bool? get enabled => _healthBool(rawJson['enabled'], 'enabled');

  /// Include organization owners as recipients.
  bool? get organizationOwners =>
      _healthBool(rawJson['org_owners'], 'org_owners');

  /// Include project owners as recipients.
  bool? get projectOwners =>
      _healthBool(rawJson['project_owners'], 'project_owners');

  /// Explicit addresses configured for this rule.
  List<String>? get addresses =>
      _healthStrings(rawJson['addresses'], 'addresses');

  @override
  void validate() {
    for (final key in ['enabled', 'org_owners', 'project_owners']) {
      adminOptional(rawJson, key, key, adminBool);
    }
    adminOptional(rawJson, 'addresses', 'addresses', adminList);
    _healthStringBounds(addresses, 'addresses', 20, 3, 320);
  }
}

/// Delivery channels selected by a health rule.
final class HealthAlertNotifications extends _HealthValue {
  /// Creates delivery preferences.
  HealthAlertNotifications({
    bool? webhookEnabled,
    HealthAlertEmailNotifications? email,
  }) : super({
         if (webhookEnabled != null) 'webhook': {'enabled': webhookEnabled},
         if (email != null) 'email': email.toJson(),
       }, 'HealthAlertNotifications');

  /// Reads delivery preferences.
  HealthAlertNotifications.fromJson(Map<String, dynamic> json)
    : super(json, 'HealthAlertNotifications');

  /// Whether webhook delivery is enabled.
  bool? get webhookEnabled => _healthBool(
    _healthObject(rawJson['webhook'], 'webhook')?['enabled'],
    'webhook.enabled',
  );

  /// Email routing settings when supplied.
  HealthAlertEmailNotifications? get email {
    final value = _healthObject(rawJson['email'], 'email');
    return value == null ? null : HealthAlertEmailNotifications.fromJson(value);
  }

  @override
  void validate() {
    final webhook = adminOptional(rawJson, 'webhook', 'webhook', adminObject);
    if (webhook != null) {
      adminOptional(webhook, 'enabled', 'webhook.enabled', adminBool);
    }
    adminOptional(rawJson, 'email', 'email', adminObject);
    email?.validate();
  }

  /// Replaces selected settings. Removal flags omit keys from the request.
  HealthAlertNotifications copyWith({
    bool? webhookEnabled,
    bool removeWebhookEnabled = false,
    HealthAlertEmailNotifications? email,
    bool removeEmail = false,
  }) {
    final edited = toJson();
    if (removeWebhookEnabled) {
      edited.remove('webhook');
    } else if (webhookEnabled != null) {
      edited['webhook'] = {
        if (rawJson['webhook'] case final Map<String, dynamic> original)
          ...original,
        'enabled': webhookEnabled,
      };
    }
    if (removeEmail) {
      edited.remove('email');
    } else if (email != null) {
      edited['email'] = email.toJson();
    }
    return HealthAlertNotifications.fromJson(edited);
  }
}

/// Creates an organization or project health alert rule.
final class CreateHealthAlertRuleRequest extends _HealthValue {
  /// Configures a named alert rule.
  CreateHealthAlertRuleRequest({
    required String name,
    required HealthAlertCondition condition,
    bool? enabled,
    HealthAlertFilters? filters,
    HealthAlertNotifications? notifications,
  }) : super({
         'name': name,
         'condition': condition.toJson(),
         'enabled': ?enabled,
         if (filters != null) 'filters': filters.toJson(),
         if (notifications != null) 'notifications': notifications.toJson(),
       }, 'CreateHealthAlertRuleRequest');

  /// Reads a create payload with nullable fields preserved.
  CreateHealthAlertRuleRequest.fromJson(Map<String, dynamic> json)
    : super(json, 'CreateHealthAlertRuleRequest');

  @override
  void validate() {
    adminLength(
      adminString(rawJson['name'], 'Health alert rule name'),
      'Health alert rule name',
      min: 1,
      max: 256,
    );
    HealthAlertCondition.fromJson(
      adminObject(rawJson['condition'], 'Health alert condition'),
    ).validate();
    _validateOptionalRuleFields(rawJson);
  }

  /// Replaces selected settings. Removal flags omit keys from the request.
  CreateHealthAlertRuleRequest copyWith({
    String? name,
    HealthAlertCondition? condition,
    bool? enabled,
    bool removeEnabled = false,
    HealthAlertFilters? filters,
    bool removeFilters = false,
    HealthAlertNotifications? notifications,
    bool removeNotifications = false,
  }) {
    final edited = toJson();
    if (name != null) {
      edited['name'] = name;
    }
    if (condition != null) {
      edited['condition'] = condition.toJson();
    }
    if (removeEnabled) {
      edited.remove('enabled');
    } else if (enabled != null) {
      edited['enabled'] = enabled;
    }
    if (removeFilters) {
      edited.remove('filters');
    } else if (filters != null) {
      edited['filters'] = filters.toJson();
    }
    if (removeNotifications) {
      edited.remove('notifications');
    } else if (notifications != null) {
      edited['notifications'] = notifications.toJson();
    }
    return CreateHealthAlertRuleRequest.fromJson(edited);
  }
}

/// Updates a health rule conditionally on the last known version.
final class UpdateHealthAlertRuleRequest extends _HealthValue {
  /// Changes only supplied fields.
  UpdateHealthAlertRuleRequest({
    required int expectedVersion,
    String? name,
    bool? enabled,
    HealthAlertCondition? condition,
    HealthAlertFilters? filters,
    HealthAlertNotifications? notifications,
  }) : super({
         'expected_version': expectedVersion,
         'name': ?name,
         'enabled': ?enabled,
         if (condition != null) 'condition': condition.toJson(),
         if (filters != null) 'filters': filters.toJson(),
         if (notifications != null) 'notifications': notifications.toJson(),
       }, 'UpdateHealthAlertRuleRequest');

  /// Parses a conditional update.
  UpdateHealthAlertRuleRequest.fromJson(Map<String, dynamic> json)
    : super(json, 'UpdateHealthAlertRuleRequest');

  @override
  void validate() {
    if (adminInt(rawJson['expected_version'], 'Health alert rule version') <
        1) {
      throw const FormatException(
        'Health alert rule expected version must be positive',
      );
    }
    if (rawJson.containsKey('name')) {
      adminLength(
        adminString(rawJson['name'], 'Health alert rule name'),
        'Health alert rule name',
        min: 1,
        max: 256,
      );
    }
    if (rawJson.containsKey('condition')) {
      HealthAlertCondition.fromJson(
        adminObject(rawJson['condition'], 'Health alert condition'),
      ).validate();
    }
    for (final key in ['enabled', 'filters', 'notifications']) {
      if (rawJson.containsKey(key) && rawJson[key] == null) {
        throw FormatException('Health alert update $key cannot be null');
      }
    }
    _validateOptionalRuleFields(rawJson);
  }

  /// Replaces selected settings. Removal flags omit keys from the request.
  UpdateHealthAlertRuleRequest copyWith({
    int? expectedVersion,
    String? name,
    bool removeName = false,
    bool? enabled,
    bool removeEnabled = false,
    HealthAlertCondition? condition,
    bool removeCondition = false,
    HealthAlertFilters? filters,
    bool removeFilters = false,
    HealthAlertNotifications? notifications,
    bool removeNotifications = false,
  }) {
    final edited = toJson();
    if (expectedVersion != null) {
      edited['expected_version'] = expectedVersion;
    }
    if (removeName) {
      edited.remove('name');
    } else if (name != null) {
      edited['name'] = name;
    }
    if (removeEnabled) {
      edited.remove('enabled');
    } else if (enabled != null) {
      edited['enabled'] = enabled;
    }
    if (removeCondition) {
      edited.remove('condition');
    } else if (condition != null) {
      edited['condition'] = condition.toJson();
    }
    if (removeFilters) {
      edited.remove('filters');
    } else if (filters != null) {
      edited['filters'] = filters.toJson();
    }
    if (removeNotifications) {
      edited.remove('notifications');
    } else if (notifications != null) {
      edited['notifications'] = notifications.toJson();
    }
    return UpdateHealthAlertRuleRequest.fromJson(edited);
  }
}

void _validateOptionalRuleFields(Map<String, dynamic> json) {
  _healthBool(json['enabled'], 'enabled');
  if (_healthObject(json['filters'], 'filters') case final value?) {
    HealthAlertFilters.fromJson(value).validate();
  }
  if (_healthObject(json['notifications'], 'notifications') case final value?) {
    HealthAlertNotifications.fromJson(value).validate();
  }
}

/// A versioned health alert rule.
final class HealthAlertRule extends _HealthValue {
  HealthAlertRule._(Map<String, dynamic> json) : super(json, 'HealthAlertRule');

  /// Reads the server's canonical rule.
  factory HealthAlertRule.fromJson(Map<String, dynamic> json) {
    adminTag(json, 'object', 'health.alert_rule', 'HealthAlertRule');
    return HealthAlertRule._(json).._validateResponse();
  }

  void _validateResponse() {
    id;
    organizationId;
    name;
    enabled;
    version;
    createdAt;
    updatedAt;
    final conditionJson = condition.rawJson;
    final required = switch (condition.type) {
      'error_rate' => [
        'threshold',
        'window_seconds',
        'status_class',
        'status_codes',
      ],
      'prompt_cache_hit_rate' => ['threshold'],
      'rate_limit_utilization' => [
        'metric',
        'threshold',
        'consecutive_minutes',
      ],
      'service_tier_fallback_rate' => ['threshold', 'source_tier'],
      _ => <String>[],
    };
    _healthRequiredKeys(
      conditionJson,
      required,
      nullable: const {'status_codes'},
    );
    condition
      ..threshold
      ..windowSeconds
      ..statusClass
      ..statusCodes
      ..metric
      ..consecutiveMinutes
      ..sourceTier;
    for (final key in [
      'project_ids',
      'models',
      'service_tiers',
      'observability_tags',
    ]) {
      adminList(
        filters.rawJson[key],
        key,
      ).forEach((value) => adminString(value, key));
    }
    final channels = notifications;
    adminBool(channels.webhookEnabled, 'webhook.enabled');
    final settings = channels.email;
    if (settings == null) {
      throw const FormatException('Health alert rule requires email settings');
    }
    adminBool(settings.enabled, 'email.enabled');
    adminBool(settings.organizationOwners, 'email.org_owners');
    adminBool(settings.projectOwners, 'email.project_owners');
    adminList(settings.addresses, 'email.addresses');
  }

  /// Rule ID.
  String get id => adminString(rawJson['id'], 'HealthAlertRule.id');

  /// Organization owning the rule.
  String get organizationId => adminString(
    rawJson['organization_id'],
    'HealthAlertRule.organization_id',
  );

  /// Rule display name.
  String get name => adminString(rawJson['name'], 'HealthAlertRule.name');

  /// Whether the rule is active.
  bool get enabled => adminBool(rawJson['enabled'], 'HealthAlertRule.enabled');

  /// Current rule version for conditional update and deletion.
  int get version => adminInt(rawJson['version'], 'HealthAlertRule.version');

  /// The condition that triggers this rule.
  HealthAlertCondition get condition => HealthAlertCondition.fromJson(
    adminObject(rawJson['condition'], 'HealthAlertRule.condition'),
  );

  /// Effective alert filters.
  HealthAlertFilters get filters => HealthAlertFilters.fromJson(
    adminObject(rawJson['filters'], 'HealthAlertRule.filters'),
  );

  /// Effective delivery settings.
  HealthAlertNotifications get notifications =>
      HealthAlertNotifications.fromJson(
        adminObject(rawJson['notifications'], 'HealthAlertRule.notifications'),
      );

  /// Creation time in Unix seconds.
  int get createdAt =>
      adminInt(rawJson['created_at'], 'HealthAlertRule.created_at');

  /// Last update time in Unix seconds.
  int get updatedAt =>
      adminInt(rawJson['updated_at'], 'HealthAlertRule.updated_at');
}

/// One cursor page of alert rules.
final class HealthAlertRulePage extends _HealthValue {
  /// Reads a page from the service.
  HealthAlertRulePage.fromJson(Map<String, dynamic> json)
    : super(json, 'HealthAlertRulePage') {
    adminTag(rawJson, 'object', 'page', 'HealthAlertRulePage');
    data;
    hasMore;
    adminRequired(
      rawJson,
      'next',
      'Health alert rule page.next',
      adminString,
      nullable: true,
    );
  }

  /// Rules in the page.
  List<HealthAlertRule> get data => _healthList(
    adminList(rawJson['data'], 'Health alert rule page.data'),
    'data',
    (value, context) => HealthAlertRule.fromJson(adminObject(value, context)),
  )!;

  /// Pass this value as `page` to continue.
  String? get next => _healthString(rawJson['next'], 'next');

  /// Whether another page exists.
  bool get hasMore =>
      adminBool(rawJson['has_more'], 'HealthAlertRulePage.has_more');
}

/// Result of a conditional health alert rule deletion.
final class DeletedHealthAlertRule extends _HealthValue {
  /// Reads the deletion receipt.
  DeletedHealthAlertRule.fromJson(Map<String, dynamic> json)
    : super(json, 'DeletedHealthAlertRule') {
    adminTag(
      rawJson,
      'object',
      'health.alert_rule.deleted',
      'DeletedHealthAlertRule',
    );
    id;
    deleted;
  }

  /// The affected rule ID.
  String get id => adminString(rawJson['id'], 'DeletedHealthAlertRule.id');

  /// Whether the rule was deleted.
  bool get deleted =>
      adminBool(rawJson['deleted'], 'DeletedHealthAlertRule.deleted');
}

/// A measured notification emitted when a rule triggers or resolves.
final class HealthAlert extends _HealthValue {
  /// Reads the immutable notification reported by the Admin API.
  HealthAlert.fromJson(Map<String, dynamic> json) : super(json, 'HealthAlert') {
    final object = adminString(rawJson['object'], 'HealthAlert.object');
    if (object != 'health.alert' && object != 'service_health.alert') {
      throw const FormatException('Unsupported health alert notification');
    }
    id;
    alertRuleId;
    type;
    createdAt;
    occurredAt;
    for (final key in ['project_id', 'model', 'service_tier']) {
      adminRequired(dimensions, key, key, adminString, nullable: true);
    }
    adminOptional(
      dimensions,
      'observability_tag',
      'observability_tag',
      adminString,
    );
    adminOptional(dimensions, 'http_status', 'http_status', adminInt);
    groupBy;
    window;
    measurement;
  }

  /// Notification ID, distinct from the rule or webhook delivery ID.
  String get id => adminString(rawJson['id'], 'HealthAlert.id');

  /// Rule that produced the notification.
  String get alertRuleId =>
      adminString(rawJson['alert_rule_id'], 'HealthAlert.alert_rule_id');

  /// Transition type, usually `triggered` or `resolved`.
  String get type => adminString(rawJson['type'], 'HealthAlert.type');

  /// Creation time in Unix seconds.
  int get createdAt =>
      adminInt(rawJson['created_at'], 'HealthAlert.created_at');

  /// Time of the transition in Unix seconds.
  int get occurredAt =>
      adminInt(rawJson['occurred_at'], 'HealthAlert.occurred_at');

  /// Dimensions selected for the alert, when provided.
  List<String>? get groupBy => _healthStrings(rawJson['group_by'], 'group_by');

  /// Affected project, model, and other dimensions supplied by the service.
  Map<String, dynamic> get dimensions =>
      adminObject(rawJson['dimensions'], 'HealthAlert.dimensions');

  /// Window start/end in Unix seconds.
  ({int startedAt, int endedAt}) get window {
    final value = adminObject(rawJson['window'], 'HealthAlert.window');
    return (
      startedAt: adminInt(value['started_at'], 'HealthAlert.window.started_at'),
      endedAt: adminInt(value['ended_at'], 'HealthAlert.window.ended_at'),
    );
  }

  /// Values and counts at the time of the transition.
  HealthAlertMeasurement get measurement => HealthAlertMeasurement.fromJson(
    adminObject(rawJson['measurement'], 'HealthAlert.measurement'),
  );
}

/// One measured value plus condition-specific measurements.
final class HealthAlertMeasurement extends _HealthValue {
  /// Reads a measurement and retains type-specific and future keys.
  HealthAlertMeasurement.fromJson(Map<String, dynamic> json)
    : super(json, 'HealthAlertMeasurement') {
    _healthRequiredKeys(rawJson, const ['value', 'threshold']);
    final required = switch (type) {
      'error_rate' => ['request_count', 'error_count'],
      'prompt_cache_hit_rate' => [
        'input_token_count',
        'cached_input_token_count',
      ],
      'rate_limit_utilization' => [
        'metric',
        'rate_limit_scope',
        'consecutive_minutes',
      ],
      'service_tier_fallback_rate' => [
        'source_tier',
        'eligible_attempt_count',
        'fallback_count',
      ],
      _ => <String>[],
    };
    _healthRequiredKeys(rawJson, required);
    value;
    threshold;
    requestCount;
    errorCount;
    inputTokenCount;
    cachedInputTokenCount;
    metric;
    rateLimitScope;
    consecutiveMinutes;
    sourceTier;
    eligibleAttemptCount;
    fallbackCount;
  }

  /// Measurement discriminator.
  String get type =>
      adminString(rawJson['type'], 'HealthAlertMeasurement.type');

  /// Observed fractional rate or utilization.
  double get value => _requiredHealthNumber(rawJson['value'], 'value');

  /// Configured alert threshold.
  double get threshold =>
      _requiredHealthNumber(rawJson['threshold'], 'threshold');

  /// Number of requests contributing to an error-rate measurement.
  int? get requestCount =>
      _healthInt(rawJson['request_count'], 'request_count');

  /// Number of errors in an error-rate measurement.
  int? get errorCount => _healthInt(rawJson['error_count'], 'error_count');

  /// Number of input tokens in a prompt-cache measurement.
  int? get inputTokenCount =>
      _healthInt(rawJson['input_token_count'], 'input_token_count');

  /// Number of cached input tokens in a prompt-cache measurement.
  int? get cachedInputTokenCount => _healthInt(
    rawJson['cached_input_token_count'],
    'cached_input_token_count',
  );

  /// Metric unit for a rate-limit measurement.
  String? get metric => _healthString(rawJson['metric'], 'metric');

  /// Rate limit scope reported during a utilization alert.
  String? get rateLimitScope =>
      _healthString(rawJson['rate_limit_scope'], 'rate_limit_scope');

  /// Time the utilization threshold was sustained.
  int? get consecutiveMinutes =>
      _healthInt(rawJson['consecutive_minutes'], 'consecutive_minutes');

  /// Source tier in the fallback measurement.
  String? get sourceTier =>
      _healthString(rawJson['source_tier'], 'source_tier');

  /// Eligible source-tier requests.
  int? get eligibleAttemptCount =>
      _healthInt(rawJson['eligible_attempt_count'], 'eligible_attempt_count');

  /// Requests that fell back to another tier.
  int? get fallbackCount =>
      _healthInt(rawJson['fallback_count'], 'fallback_count');
}

String? _healthString(Object? value, String field) =>
    value == null ? null : adminString(value, field);
int? _healthInt(Object? value, String field) =>
    value == null ? null : adminInt(value, field);
bool? _healthBool(Object? value, String field) =>
    value == null ? null : adminBool(value, field);
Map<String, dynamic>? _healthObject(Object? value, String field) =>
    value == null ? null : adminObject(value, field);
double? _healthNumber(Object? value, String field) {
  if (value == null) return null;
  if (value is! num || !value.isFinite) {
    throw FormatException('Health alert $field must be numeric');
  }
  return value.toDouble();
}

List<T>? _healthList<T>(
  Object? value,
  String field,
  T Function(Object?, String) parse,
) => value == null
    ? null
    : List.unmodifiable(
        adminList(value, field).map((Object? element) => parse(element, field)),
      );
List<String>? _healthStrings(Object? value, String field) =>
    _healthList(value, field, adminString);
void _healthStringBounds(
  List<String>? values,
  String field,
  int count,
  int min,
  int max,
) {
  if (values == null) return;
  if (values.length > count) {
    throw FormatException('Health alert $field has too many elements');
  }
  for (final value in values) {
    adminLength(value, field, min: min, max: max);
  }
}

void _healthRequiredKeys(
  Map<String, dynamic> json,
  List<String> keys, {
  Set<String> nullable = const {},
}) {
  for (final key in keys) {
    if (!json.containsKey(key) ||
        (json[key] == null && !nullable.contains(key))) {
      throw FormatException('Missing health alert field $key');
    }
  }
}

double _requiredHealthNumber(Object? value, String field) =>
    _healthNumber(value, field) ??
    (throw FormatException('Health alert $field cannot be null'));
