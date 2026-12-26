import '../../utils/admin_record.dart';

/// Course progress. New status types remain available through [type].
final class AcademyEnrollmentStatus extends AdminRecord {
  /// Decodes progress including completions without a known date.
  AcademyEnrollmentStatus.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    completedAt = type == 'completed'
        ? switch (readField<String?>(json, 'completed_at')) {
            final String time => DateTime.parse(time),
            null => null,
          }
        : null;
  }

  /// enrolled, in_progress, completed, withdrawn or a future value.
  final String type;

  /// Completion date when known.
  late final DateTime? completedAt;
}

/// The member associated with an enrollment.
final class AcademyEnrollmentActor extends AdminRecord {
  /// Reads a user or retains a future actor type.
  AcademyEnrollmentActor.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    userId = type == 'user_actor' ? readField<String>(json, 'user_id') : null;
    emailAddress = type == 'user_actor'
        ? readField<String?>(json, 'email_address')
        : null;
  }

  /// Actor type.
  final String type;

  /// User identifier for a user actor.
  late final String? userId;

  /// Member email when available.
  late final String? emailAddress;
}

/// IP enforcement and the separate Admin access policy.
final class IpAllowlistEnforcement extends AdminRecord {
  /// Decodes enforcement without inferring access from future states.
  IpAllowlistEnforcement.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    adminAccess = type == 'enabled'
        ? adminTag(readField<Map<String, dynamic>>(json, 'admin_access'))
        : null;
  }

  /// enabled, disabled or a future state.
  final String type;

  /// any_address, listed_addresses_only or a future policy when enabled.
  late final String? adminAccess;
}

/// Mode to select when updating Claude Code managed settings.
enum ManagedSettingsMode {
  /// Use the organization's settings.
  organization('organization'),

  /// Use ordered group settings with a default.
  rbacGroups('rbac_groups');

  const ManagedSettingsMode(this.value);

  /// Wire discriminator.
  final String value;
}

/// Sort Academy enrollments by creation or update time.
enum AcademyOrderBy {
  /// Enrollment creation time.
  createdAt('created_at'),

  /// Last status update.
  updatedAt('updated_at');

  const AcademyOrderBy(this.value);

  /// Query value.
  final String value;
}

/// One member's record in one Claude Academy course.
final class AcademyEnrollment extends AdminRecord {
  /// Decodes a server response and retains future fields.
  AcademyEnrollment.fromJson(Map<String, dynamic> json)
    : super(json, type: 'academy_enrollment') {
    actor = AcademyEnrollmentActor.fromJson(
      readField<Map<String, dynamic>>(json, 'actor'),
    );
    badgeIssuedAt = readField<Object?>(json, 'badge_issued_at') != null
        ? DateTime.parse(readField<String>(json, 'badge_issued_at'))
        : null;
    courseId = readField<String>(json, 'course_id');
    courseTitle = readField<String?>(json, 'course_title');
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    id = readField<String>(json, 'id');
    status = AcademyEnrollmentStatus.fromJson(
      readField<Map<String, dynamic>>(json, 'status'),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// The member whose enrollment this is.
  late final AcademyEnrollmentActor actor;

  /// RFC 3339 timestamp of when the member's badge for the course was issued. Null while the member has no badge.
  late final DateTime? badgeIssuedAt;

  /// ID of the course (`acco_` prefix).
  late final String courseId;

  /// The course's current title, in English. Null when the course is no longer offered to the organization.
  late final String? courseTitle;

  /// RFC 3339 timestamp of when the member first enrolled.
  late final DateTime createdAt;

  /// Tagged ID of the enrollment (`acen_` prefix).
  late final String id;

  /// How far the member got.
  late final AcademyEnrollmentStatus status;

  /// Wire discriminator.
  String get type => 'academy_enrollment';

  /// Updated at.
  late final DateTime updatedAt;
}

/// The organization's IP allowlist.
final class IpAllowlist extends AdminRecord {
  /// Decodes a server response and retains future fields.
  IpAllowlist.fromJson(Map<String, dynamic> json)
    : super(json, type: 'ip_allowlist') {
    enforcement = IpAllowlistEnforcement.fromJson(
      readField<Map<String, dynamic>>(json, 'enforcement'),
    );
    ipRanges = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'ip_ranges'),
    );
    ipRangesVersion = readField<String>(json, 'ip_ranges_version');
  }

  /// Whether the list is enforced.
  late final IpAllowlistEnforcement enforcement;

  /// The allowed ranges in CIDR notation, sorted by their text.
  late final List<String> ipRanges;

  /// An opaque version of `ip_ranges`.
  late final String ipRangesVersion;

  /// Wire discriminator.
  String get type => 'ip_allowlist';
}

/// Claude Code Managed Settings Configuration returned by the Admin API.
final class ClaudeCodeManagedSettingsConfiguration extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeCodeManagedSettingsConfiguration.fromJson(Map<String, dynamic> json)
    : super(json, type: 'claude_code_managed_settings_configuration') {
    mode = adminTag(readField<Map<String, dynamic>>(json, 'mode'));
    modeUpdatedAt = readField<Object?>(json, 'mode_updated_at') != null
        ? DateTime.parse(readField<String>(json, 'mode_updated_at'))
        : null;
    rbacGroupOrder = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'rbac_group_order'),
    );
    rbacGroupOrderVersion = readField<String>(json, 'rbac_group_order_version');
  }

  /// How the organization serves managed settings.
  late final String mode;

  /// When the mode last changed, in RFC 3339 format, or `null` if it never has.
  late final DateTime? modeUpdatedAt;

  /// The ID of every RBAC Group with settings, deleted groups included, highest precedence first.
  late final List<String> rbacGroupOrder;

  /// An opaque version of `rbac_group_order`, which changes whenever the order does.
  late final String rbacGroupOrderVersion;

  /// Wire discriminator.
  String get type => 'claude_code_managed_settings_configuration';
}

/// Claude Code RBAC group Default Managed Settings returned by the Admin API.
final class ClaudeCodeRbacGroupDefaultManagedSettings extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeCodeRbacGroupDefaultManagedSettings.fromJson(Map<String, dynamic> json)
    : super(json, type: 'claude_code_rbac_group_default_managed_settings') {
    readField<Map<String, dynamic>?>(json, 'settings');
    updatedAt = readField<Object?>(json, 'updated_at') != null
        ? DateTime.parse(readField<String>(json, 'updated_at'))
        : null;
  }

  /// The default settings document, or `null` if none are set or the document can no longer be read.
  Map<String, dynamic>? get settings =>
      toJson()['settings'] as Map<String, dynamic>?;

  /// Wire discriminator.
  String get type => 'claude_code_rbac_group_default_managed_settings';

  /// When the default settings last changed, in RFC 3339 format, or `null` if none are set.
  late final DateTime? updatedAt;
}

/// Claude Code RBAC group Managed Settings returned by the Admin API.
final class ClaudeCodeRbacGroupManagedSettings extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeCodeRbacGroupManagedSettings.fromJson(Map<String, dynamic> json)
    : super(json, type: 'claude_code_rbac_group_managed_settings') {
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    rbacGroupId = readField<String>(json, 'rbac_group_id');
    rbacGroupStatus = adminTag(
      readField<Map<String, dynamic>>(json, 'rbac_group_status'),
    );
    readField<Map<String, dynamic>?>(json, 'settings');
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// When the settings document this group uses was first stored, in RFC 3339 format.
  late final DateTime createdAt;

  /// The RBAC Group's ID, prefixed `rbac_group_`.
  late final String rbacGroupId;

  /// Whether the group is still one of the organization's RBAC Groups.
  late final String rbacGroupStatus;

  /// The group's settings document, or `null` if it can no longer be read.
  Map<String, dynamic>? get settings =>
      toJson()['settings'] as Map<String, dynamic>?;

  /// Wire discriminator.
  String get type => 'claude_code_rbac_group_managed_settings';

  /// When this group's settings or its position in the order last changed, in RFC 3339 format.
  late final DateTime updatedAt;
}

/// Claude Code RBAC group Managed Settings Summary returned by the Admin API.
final class ClaudeCodeRbacGroupManagedSettingsSummary extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeCodeRbacGroupManagedSettingsSummary.fromJson(Map<String, dynamic> json)
    : super(json, type: 'claude_code_rbac_group_managed_settings_summary') {
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    rbacGroupId = readField<String>(json, 'rbac_group_id');
    rbacGroupStatus = adminTag(
      readField<Map<String, dynamic>>(json, 'rbac_group_status'),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// When the settings document this group uses was first stored, in RFC 3339 format.
  late final DateTime createdAt;

  /// The RBAC Group's ID, prefixed `rbac_group_`.
  late final String rbacGroupId;

  /// Whether the group is still one of the organization's RBAC Groups.
  late final String rbacGroupStatus;

  /// Wire discriminator.
  String get type => 'claude_code_rbac_group_managed_settings_summary';

  /// When this group's settings or its position in the order last changed, in RFC 3339 format.
  late final DateTime updatedAt;
}

/// Claude Code RBAC group Managed Settings Deleted returned by the Admin API.
final class ClaudeCodeRbacGroupManagedSettingsDeleted extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeCodeRbacGroupManagedSettingsDeleted.fromJson(Map<String, dynamic> json)
    : super(json, type: 'claude_code_rbac_group_managed_settings_deleted') {
    rbacGroupId = readField<String>(json, 'rbac_group_id');
  }

  /// The RBAC Group's ID, prefixed `rbac_group_`.
  late final String rbacGroupId;

  /// Wire discriminator.
  String get type => 'claude_code_rbac_group_managed_settings_deleted';
}

/// One tag key the organization defined in claude.ai.
final class ProjectTagKey extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ProjectTagKey.fromJson(Map<String, dynamic> json)
    : super(json, type: 'project_tag_key') {
    allowAnyValue = readField<bool>(json, 'allow_any_value');
    allowOnChatsAndSessions = readField<bool>(
      json,
      'allow_on_chats_and_sessions',
    );
    archivedAt = readField<Object?>(json, 'archived_at') != null
        ? DateTime.parse(readField<String>(json, 'archived_at'))
        : null;
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    id = readField<String>(json, 'id');
    key = readField<String>(json, 'key');
  }

  /// Whether a project can be given a value that is not on the key's list.
  late final bool allowAnyValue;

  /// Whether the tag key is also allowed on chats and sessions.
  late final bool allowOnChatsAndSessions;

  /// RFC 3339 datetime at which the tag key was archived, or `null` while it is active.
  late final DateTime? archivedAt;

  /// RFC 3339 datetime at which the tag key was created.
  late final DateTime createdAt;

  /// ID of the tag key (prefixed `tkey_`).
  late final String id;

  /// The key's name, as it appears in a project's `tags`.
  late final String key;

  /// Wire discriminator.
  String get type => 'project_tag_key';
}

/// One of a tag key's listed values.
final class ProjectTagValue extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ProjectTagValue.fromJson(Map<String, dynamic> json)
    : super(json, type: 'project_tag_value') {
    archivedAt = readField<Object?>(json, 'archived_at') != null
        ? DateTime.parse(readField<String>(json, 'archived_at'))
        : null;
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    projectTagKeyId = readField<String>(json, 'project_tag_key_id');
    value = readField<String>(json, 'value');
  }

  /// RFC 3339 datetime at which the value was archived, or `null` while it is active.
  late final DateTime? archivedAt;

  /// RFC 3339 datetime at which the tag key first had this value, whether it was added to the list or set on a project.
  late final DateTime createdAt;

  /// ID of the tag key the value belongs to (prefixed `tkey_`).
  late final String projectTagKeyId;

  /// Wire discriminator.
  String get type => 'project_tag_value';

  /// The value's text.
  late final String value;
}

/// A project's tags.
final class ProjectTags extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ProjectTags.fromJson(Map<String, dynamic> json)
    : super(json, type: 'project_tags') {
    claudeProjectId = readField<String>(json, 'claude_project_id');
    tags = Map<String, String>.unmodifiable(
      readField<Map<String, dynamic>>(json, 'tags'),
    );
  }

  /// The project's ID.
  late final String claudeProjectId;

  /// The project's tags.
  late final Map<String, String> tags;

  /// Wire discriminator.
  String get type => 'project_tags';
}
