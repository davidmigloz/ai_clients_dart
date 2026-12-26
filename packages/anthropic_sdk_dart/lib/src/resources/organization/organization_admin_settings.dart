import '../../models/managed_agents/common/list_order.dart';
import '../../models/organization/admin_settings.dart';
import '../../models/organization/organization_page.dart';
import '../../utils/path_segment.dart';
import 'organization_transport.dart';

/// Claude Academy progress for current members. Requires read:academy.
final class OrganizationAcademyResource {
  /// Creates the resource on the organization transport.
  const OrganizationAcademyResource(this._transport);
  final OrganizationTransport _transport;

  /// Lists course enrollments. Keep the same filters when following the cursor.
  /// Update bounds imply updated-at ordering. Lower bounds can overlap the
  /// previous interval, so deduplicate by enrollment ID across polls.
  Future<OrganizationCursorPage<AcademyEnrollment>> listEnrollments({
    String? page,
    int? limit,
    AcademyOrderBy? orderBy,
    ListOrder? order,
    String? updatedAtGte,
    String? updatedAtGt,
    String? updatedAtLte,
    String? updatedAtLt,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    final filtered =
        updatedAtGt != null ||
        updatedAtGte != null ||
        updatedAtLt != null ||
        updatedAtLte != null;
    if (filtered && orderBy == AcademyOrderBy.createdAt) {
      throw ArgumentError('Update bounds require updated-at ordering');
    }
    final sort = filtered ? AcademyOrderBy.updatedAt : orderBy;
    if (order == ListOrder.unknown) {
      throw ArgumentError('Expected asc or desc');
    }
    return _transport.send(
      'GET',
      '/academy/enrollments',
      (json) =>
          OrganizationCursorPage.fromJson(json, AcademyEnrollment.fromJson),
      query: {
        'page': ?page,
        'limit': ?limit?.toString(),
        'order_by': ?sort?.value,
        'order': ?order?.value,
        'updated_at[gte]': ?updatedAtGte,
        'updated_at[gt]': ?updatedAtGt,
        'updated_at[lte]': ?updatedAtLte,
        'updated_at[lt]': ?updatedAtLt,
      },
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

/// Claude Code managed settings for organizations and RBAC groups.
final class OrganizationManagedSettingsResource {
  /// Creates the resource on the organization transport.
  const OrganizationManagedSettingsResource(this._transport);
  final OrganizationTransport _transport;

  /// Reads the mode and precedence order, including its version.
  Future<ClaudeCodeManagedSettingsConfiguration> configuration({
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/claude_code/managed_settings/configuration',
      ClaudeCodeManagedSettingsConfiguration.fromJson,
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Changes mode or order atomically. Use the complete order and version from a fresh read.
  Future<ClaudeCodeManagedSettingsConfiguration> updateConfiguration({
    ManagedSettingsMode? mode,
    List<String>? rbacGroupOrder,
    String? rbacGroupOrderVersion,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if ((rbacGroupOrder == null) != (rbacGroupOrderVersion == null) ||
        mode == null && rbacGroupOrder == null ||
        rbacGroupOrder != null &&
            rbacGroupOrder.toSet().length != rbacGroupOrder.length) {
      throw ArgumentError(
        'Provide a mode or a complete, distinct group order with its version',
      );
    }
    return _transport.send(
      'POST',
      '/claude_code/managed_settings/configuration',
      ClaudeCodeManagedSettingsConfiguration.fromJson,
      body: {
        if (mode != null) 'mode': {'type': mode.value},
        'rbac_group_order': ?rbacGroupOrder,
        'rbac_group_order_version': ?rbacGroupOrderVersion,
      },
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Lists group summaries in decreasing precedence.
  Future<OrganizationCursorPage<ClaudeCodeRbacGroupManagedSettingsSummary>>
  listGroups({
    String? page,
    int? limit,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/claude_code/managed_settings/rbac_groups',
      (json) => OrganizationCursorPage.fromJson(
        json,
        ClaudeCodeRbacGroupManagedSettingsSummary.fromJson,
      ),
      query: {'page': ?page, 'limit': ?limit?.toString()},
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Reads settings for a group. A null document may be unreadable.
  Future<ClaudeCodeRbacGroupManagedSettings> retrieveGroup(
    String groupId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/claude_code/managed_settings/rbac_groups/${encodePathSegment(groupId, 'groupId')}',
      ClaudeCodeRbacGroupManagedSettings.fromJson,
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Creates or replaces the full group settings document.
  Future<ClaudeCodeRbacGroupManagedSettings> setGroup(
    String groupId, {
    required Map<String, dynamic> settings,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/claude_code/managed_settings/rbac_groups/${encodePathSegment(groupId, 'groupId')}',
      ClaudeCodeRbacGroupManagedSettings.fromJson,
      body: {'settings': settings},
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes the settings and removes the group from precedence order.
  Future<ClaudeCodeRbacGroupManagedSettingsDeleted> deleteGroup(
    String groupId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'DELETE',
      '/claude_code/managed_settings/rbac_groups/${encodePathSegment(groupId, 'groupId')}',
      ClaudeCodeRbacGroupManagedSettingsDeleted.fromJson,
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Reads settings for users with no matching group.
  Future<ClaudeCodeRbacGroupDefaultManagedSettings> retrieveDefault({
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/claude_code/managed_settings/rbac_group_default',
      ClaudeCodeRbacGroupDefaultManagedSettings.fromJson,
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Replaces the default settings or clears them with explicit null.
  Future<ClaudeCodeRbacGroupDefaultManagedSettings> updateDefault({
    required Map<String, dynamic>? settings,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/claude_code/managed_settings/rbac_group_default',
      ClaudeCodeRbacGroupDefaultManagedSettings.fromJson,
      body: {'settings': settings},
      requiredBeta: 'ce-claude-code-managed-settings-2026-10-06',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

/// Enterprise IP ranges. Enforcement is managed separately in organization settings.
final class OrganizationIpAllowlistResource {
  /// Creates the resource on the organization transport.
  const OrganizationIpAllowlistResource(this._transport);
  final OrganizationTransport _transport;

  /// Reads the complete list, version and enforcement policy.
  Future<IpAllowlist> retrieve({
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/ip_allowlist',
      IpAllowlist.fromJson,
      requiredBeta: 'admin-ip-allowlist-2026-10-22',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Replaces all ranges. Omissions can lock out other systems. On conflict read again before editing.
  Future<IpAllowlist> replace({
    required List<String> ipRanges,
    required String ipRangesVersion,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/ip_allowlist',
      IpAllowlist.fromJson,
      body: {'ip_ranges': ipRanges, 'ip_ranges_version': ipRangesVersion},
      requiredBeta: 'admin-ip-allowlist-2026-10-22',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

/// Claude project tags. Keys are case-sensitive and distinct from key IDs.
final class OrganizationProjectTagsResource {
  /// Creates the resource on the organization transport.
  const OrganizationProjectTagsResource(this._transport);
  final OrganizationTransport _transport;

  /// Lists tag definitions, optionally including archived keys.
  Future<OrganizationCursorPage<ProjectTagKey>> listKeys({
    String? page,
    int? limit,
    bool? includeArchived,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/apps/project_tag_keys',
      (json) => OrganizationCursorPage.fromJson(json, ProjectTagKey.fromJson),
      query: {
        'page': ?page,
        'limit': ?limit?.toString(),
        'include_archived': ?includeArchived?.toString(),
      },
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Reads a tag definition by ID, including an archived key.
  Future<ProjectTagKey> retrieveKey(
    String keyId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/apps/project_tag_keys/${encodePathSegment(keyId, 'keyId')}',
      ProjectTagKey.fromJson,
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Lists choices for a key that restricts values.
  Future<OrganizationCursorPage<ProjectTagValue>> listValues(
    String keyId, {
    String? page,
    int? limit,
    bool? includeArchived,
    String? prefix,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/apps/project_tag_keys/${encodePathSegment(keyId, 'keyId')}/values',
      (json) => OrganizationCursorPage.fromJson(json, ProjectTagValue.fromJson),
      query: {
        'page': ?page,
        'limit': ?limit?.toString(),
        'include_archived': ?includeArchived?.toString(),
        'prefix': ?prefix,
      },
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Adds a value. An existing archived value remains archived.
  Future<ProjectTagValue> addValue(
    String keyId, {
    required String value,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/apps/project_tag_keys/${encodePathSegment(keyId, 'keyId')}/values',
      ProjectTagValue.fromJson,
      body: {'value': value},
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves all assigned tags, including archived keys.
  Future<ProjectTags> retrieve(
    String projectId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/apps/projects/${encodePathSegment(projectId, 'projectId')}/tags',
      ProjectTags.fromJson,
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Merges changes by key name. Null removes a tag and omitted keys stay unchanged.
  Future<ProjectTags> update(
    String projectId, {
    required Map<String, String?> tags,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/apps/projects/${encodePathSegment(projectId, 'projectId')}/tags',
      ProjectTags.fromJson,
      body: {'tags': tags},
      requiredBeta: 'ce-project-tags-2026-10-09',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}
