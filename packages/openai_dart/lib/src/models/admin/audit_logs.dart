part of 'management.dart';

/// Immutable Admin response for `ListAuditLogsResponse`.
final class AdminListAuditLogsResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminListAuditLogsResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminListAuditLogsResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminListAuditLogsResponse.data',
        (v, c) => List<AdminAuditLog>.unmodifiable(
          adminList(
            v,
            c,
          ).map((item) => AdminAuditLog.fromJson(adminObject(item, c))),
        ),
      )!,
      firstId = adminOptional(
        json,
        'first_id',
        'AdminListAuditLogsResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminOptional(
        json,
        'last_id',
        'AdminListAuditLogsResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminListAuditLogsResponse.hasMore',
        adminBool,
      )! {
    if (object != 'list') {
      throw const FormatException('Invalid AdminListAuditLogsResponse.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminAuditLog> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;
}

/// Immutable Admin response for `AuditLog`.
final class AdminAuditLog extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLog.fromJson(super.json)
    : id = adminRequired(json, 'id', 'AdminAuditLog.id', adminString)!,
      type = adminRequired(json, 'type', 'AdminAuditLog.type', adminString)!,
      effectiveAt = adminRequired(
        json,
        'effective_at',
        'AdminAuditLog.effectiveAt',
        adminInt,
      )!,
      project = adminOptional(
        json,
        'project',
        'AdminAuditLog.project',
        (v, c) => AdminAuditLogProject.fromJson(adminObject(v, c)),
      ),
      actor = adminOptional(
        json,
        'actor',
        'AdminAuditLog.actor',
        (v, c) => AdminAuditLogActor.fromJson(adminObject(v, c)),
        nullable: true,
      ),
      apiKeyCreated = adminOptional(
        json,
        'api_key.created',
        'AdminAuditLog.apiKeyCreated',
        (v, c) => AdminAuditLogApiKeyCreated.fromJson(adminObject(v, c)),
      ),
      apiKeyUpdated = adminOptional(
        json,
        'api_key.updated',
        'AdminAuditLog.apiKeyUpdated',
        (v, c) => AdminAuditLogApiKeyUpdated.fromJson(adminObject(v, c)),
      ),
      apiKeyDeleted = adminOptional(
        json,
        'api_key.deleted',
        'AdminAuditLog.apiKeyDeleted',
        (v, c) => AdminAuditLogApiKeyDeleted.fromJson(adminObject(v, c)),
      ),
      checkpointPermissionCreated = adminOptional(
        json,
        'checkpoint.permission.created',
        'AdminAuditLog.checkpointPermissionCreated',
        (v, c) => AdminAuditLogCheckpointPermissionCreated.fromJson(
          adminObject(v, c),
        ),
      ),
      checkpointPermissionDeleted = adminOptional(
        json,
        'checkpoint.permission.deleted',
        'AdminAuditLog.checkpointPermissionDeleted',
        (v, c) => AdminAuditLogCheckpointPermissionDeleted.fromJson(
          adminObject(v, c),
        ),
      ),
      externalKeyRegistered = adminOptional(
        json,
        'external_key.registered',
        'AdminAuditLog.externalKeyRegistered',
        (v, c) =>
            AdminAuditLogExternalKeyRegistered.fromJson(adminObject(v, c)),
      ),
      externalKeyRemoved = adminOptional(
        json,
        'external_key.removed',
        'AdminAuditLog.externalKeyRemoved',
        (v, c) => AdminAuditLogExternalKeyRemoved.fromJson(adminObject(v, c)),
      ),
      externalStorageRegistered = adminOptional(
        json,
        'external_storage.registered',
        'AdminAuditLog.externalStorageRegistered',
        (v, c) =>
            AdminAuditLogExternalStorageRegistered.fromJson(adminObject(v, c)),
      ),
      externalStorageRemoved = adminOptional(
        json,
        'external_storage.removed',
        'AdminAuditLog.externalStorageRemoved',
        (v, c) =>
            AdminAuditLogExternalStorageRemoved.fromJson(adminObject(v, c)),
      ),
      groupCreated = adminOptional(
        json,
        'group.created',
        'AdminAuditLog.groupCreated',
        (v, c) => AdminAuditLogGroupCreated.fromJson(adminObject(v, c)),
      ),
      groupUpdated = adminOptional(
        json,
        'group.updated',
        'AdminAuditLog.groupUpdated',
        (v, c) => AdminAuditLogGroupUpdated.fromJson(adminObject(v, c)),
      ),
      groupDeleted = adminOptional(
        json,
        'group.deleted',
        'AdminAuditLog.groupDeleted',
        (v, c) => AdminAuditLogGroupDeleted.fromJson(adminObject(v, c)),
      ),
      scimEnabled = adminOptional(
        json,
        'scim.enabled',
        'AdminAuditLog.scimEnabled',
        (v, c) => AdminAuditLogScimEnabled.fromJson(adminObject(v, c)),
      ),
      scimDisabled = adminOptional(
        json,
        'scim.disabled',
        'AdminAuditLog.scimDisabled',
        (v, c) => AdminAuditLogScimDisabled.fromJson(adminObject(v, c)),
      ),
      inviteSent = adminOptional(
        json,
        'invite.sent',
        'AdminAuditLog.inviteSent',
        (v, c) => AdminAuditLogInviteSent.fromJson(adminObject(v, c)),
      ),
      inviteAccepted = adminOptional(
        json,
        'invite.accepted',
        'AdminAuditLog.inviteAccepted',
        (v, c) => AdminAuditLogInviteAccepted.fromJson(adminObject(v, c)),
      ),
      inviteDeleted = adminOptional(
        json,
        'invite.deleted',
        'AdminAuditLog.inviteDeleted',
        (v, c) => AdminAuditLogInviteDeleted.fromJson(adminObject(v, c)),
      ),
      ipAllowlistCreated = adminOptional(
        json,
        'ip_allowlist.created',
        'AdminAuditLog.ipAllowlistCreated',
        (v, c) => AdminAuditLogIpAllowlistCreated.fromJson(adminObject(v, c)),
      ),
      ipAllowlistUpdated = adminOptional(
        json,
        'ip_allowlist.updated',
        'AdminAuditLog.ipAllowlistUpdated',
        (v, c) => AdminAuditLogIpAllowlistUpdated.fromJson(adminObject(v, c)),
      ),
      ipAllowlistDeleted = adminOptional(
        json,
        'ip_allowlist.deleted',
        'AdminAuditLog.ipAllowlistDeleted',
        (v, c) => AdminAuditLogIpAllowlistDeleted.fromJson(adminObject(v, c)),
      ),
      ipAllowlistConfigActivated = adminOptional(
        json,
        'ip_allowlist.config.activated',
        'AdminAuditLog.ipAllowlistConfigActivated',
        (v, c) =>
            AdminAuditLogIpAllowlistConfigActivated.fromJson(adminObject(v, c)),
      ),
      ipAllowlistConfigDeactivated = adminOptional(
        json,
        'ip_allowlist.config.deactivated',
        'AdminAuditLog.ipAllowlistConfigDeactivated',
        (v, c) => AdminAuditLogIpAllowlistConfigDeactivated.fromJson(
          adminObject(v, c),
        ),
      ),
      loginSucceeded = adminOptional(
        json,
        'login.succeeded',
        'AdminAuditLog.loginSucceeded',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      ),
      loginFailed = adminOptional(
        json,
        'login.failed',
        'AdminAuditLog.loginFailed',
        (v, c) => AdminAuditLogLoginFailed.fromJson(adminObject(v, c)),
      ),
      logoutSucceeded = adminOptional(
        json,
        'logout.succeeded',
        'AdminAuditLog.logoutSucceeded',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      ),
      logoutFailed = adminOptional(
        json,
        'logout.failed',
        'AdminAuditLog.logoutFailed',
        (v, c) => AdminAuditLogLogoutFailed.fromJson(adminObject(v, c)),
      ),
      organizationUpdated = adminOptional(
        json,
        'organization.updated',
        'AdminAuditLog.organizationUpdated',
        (v, c) => AdminAuditLogOrganizationUpdated.fromJson(adminObject(v, c)),
      ),
      projectCreated = adminOptional(
        json,
        'project.created',
        'AdminAuditLog.projectCreated',
        (v, c) => AdminAuditLogProjectCreated.fromJson(adminObject(v, c)),
      ),
      projectUpdated = adminOptional(
        json,
        'project.updated',
        'AdminAuditLog.projectUpdated',
        (v, c) => AdminAuditLogProjectUpdated.fromJson(adminObject(v, c)),
      ),
      projectArchived = adminOptional(
        json,
        'project.archived',
        'AdminAuditLog.projectArchived',
        (v, c) => AdminAuditLogProjectArchived.fromJson(adminObject(v, c)),
      ),
      projectDeleted = adminOptional(
        json,
        'project.deleted',
        'AdminAuditLog.projectDeleted',
        (v, c) => AdminAuditLogProjectDeleted.fromJson(adminObject(v, c)),
      ),
      rateLimitUpdated = adminOptional(
        json,
        'rate_limit.updated',
        'AdminAuditLog.rateLimitUpdated',
        (v, c) => AdminAuditLogRateLimitUpdated.fromJson(adminObject(v, c)),
      ),
      rateLimitDeleted = adminOptional(
        json,
        'rate_limit.deleted',
        'AdminAuditLog.rateLimitDeleted',
        (v, c) => AdminAuditLogRateLimitDeleted.fromJson(adminObject(v, c)),
      ),
      roleCreated = adminOptional(
        json,
        'role.created',
        'AdminAuditLog.roleCreated',
        (v, c) => AdminAuditLogRoleCreated.fromJson(adminObject(v, c)),
      ),
      roleUpdated = adminOptional(
        json,
        'role.updated',
        'AdminAuditLog.roleUpdated',
        (v, c) => AdminAuditLogRoleUpdated.fromJson(adminObject(v, c)),
      ),
      roleDeleted = adminOptional(
        json,
        'role.deleted',
        'AdminAuditLog.roleDeleted',
        (v, c) => AdminAuditLogRoleDeleted.fromJson(adminObject(v, c)),
      ),
      roleAssignmentCreated = adminOptional(
        json,
        'role.assignment.created',
        'AdminAuditLog.roleAssignmentCreated',
        (v, c) =>
            AdminAuditLogRoleAssignmentCreated.fromJson(adminObject(v, c)),
      ),
      roleAssignmentDeleted = adminOptional(
        json,
        'role.assignment.deleted',
        'AdminAuditLog.roleAssignmentDeleted',
        (v, c) =>
            AdminAuditLogRoleAssignmentDeleted.fromJson(adminObject(v, c)),
      ),
      roleBoundToResource = adminOptional(
        json,
        'role.bound_to_resource',
        'AdminAuditLog.roleBoundToResource',
        (v, c) => AdminAuditLogRoleBoundTo.fromJson(adminObject(v, c)),
      ),
      roleUnboundFromResource = adminOptional(
        json,
        'role.unbound_from_resource',
        'AdminAuditLog.roleUnboundFromResource',
        (v, c) => AdminAuditLogRoleUnboundFrom.fromJson(adminObject(v, c)),
      ),
      serviceAccountCreated = adminOptional(
        json,
        'service_account.created',
        'AdminAuditLog.serviceAccountCreated',
        (v, c) =>
            AdminAuditLogServiceAccountCreated.fromJson(adminObject(v, c)),
      ),
      serviceAccountUpdated = adminOptional(
        json,
        'service_account.updated',
        'AdminAuditLog.serviceAccountUpdated',
        (v, c) =>
            AdminAuditLogServiceAccountUpdated.fromJson(adminObject(v, c)),
      ),
      serviceAccountDeleted = adminOptional(
        json,
        'service_account.deleted',
        'AdminAuditLog.serviceAccountDeleted',
        (v, c) =>
            AdminAuditLogServiceAccountDeleted.fromJson(adminObject(v, c)),
      ),
      workloadIdentityProviderCreated = adminOptional(
        json,
        'workload_identity_provider.created',
        'AdminAuditLog.workloadIdentityProviderCreated',
        (v, c) => AdminAuditLogWorkloadIdentityProviderCreated.fromJson(
          adminObject(v, c),
        ),
      ),
      workloadIdentityProviderUpdated = adminOptional(
        json,
        'workload_identity_provider.updated',
        'AdminAuditLog.workloadIdentityProviderUpdated',
        (v, c) => AdminAuditLogWorkloadIdentityProviderUpdated.fromJson(
          adminObject(v, c),
        ),
      ),
      workloadIdentityProviderDeleted = adminOptional(
        json,
        'workload_identity_provider.deleted',
        'AdminAuditLog.workloadIdentityProviderDeleted',
        (v, c) => AdminAuditLogWorkloadIdentityProviderDeleted.fromJson(
          adminObject(v, c),
        ),
      ),
      workloadIdentityProviderMappingCreated = adminOptional(
        json,
        'workload_identity_provider_mapping.created',
        'AdminAuditLog.workloadIdentityProviderMappingCreated',
        (v, c) => AdminAuditLogWorkloadIdentityProviderMappingCreated.fromJson(
          adminObject(v, c),
        ),
      ),
      workloadIdentityProviderMappingUpdated = adminOptional(
        json,
        'workload_identity_provider_mapping.updated',
        'AdminAuditLog.workloadIdentityProviderMappingUpdated',
        (v, c) => AdminAuditLogWorkloadIdentityProviderMappingUpdated.fromJson(
          adminObject(v, c),
        ),
      ),
      workloadIdentityProviderMappingDeleted = adminOptional(
        json,
        'workload_identity_provider_mapping.deleted',
        'AdminAuditLog.workloadIdentityProviderMappingDeleted',
        (v, c) => AdminAuditLogWorkloadIdentityProviderMappingDeleted.fromJson(
          adminObject(v, c),
        ),
      ),
      userAdded = adminOptional(
        json,
        'user.added',
        'AdminAuditLog.userAdded',
        (v, c) => AdminAuditLogUserAdded.fromJson(adminObject(v, c)),
      ),
      userUpdated = adminOptional(
        json,
        'user.updated',
        'AdminAuditLog.userUpdated',
        (v, c) => AdminAuditLogUserUpdated.fromJson(adminObject(v, c)),
      ),
      userDeleted = adminOptional(
        json,
        'user.deleted',
        'AdminAuditLog.userDeleted',
        (v, c) => AdminAuditLogUserDeleted.fromJson(adminObject(v, c)),
      ),
      certificateCreated = adminOptional(
        json,
        'certificate.created',
        'AdminAuditLog.certificateCreated',
        (v, c) => AdminAuditLogCertificateCreated.fromJson(adminObject(v, c)),
      ),
      certificateUpdated = adminOptional(
        json,
        'certificate.updated',
        'AdminAuditLog.certificateUpdated',
        (v, c) => AdminAuditLogCertificateUpdated.fromJson(adminObject(v, c)),
      ),
      certificateDeleted = adminOptional(
        json,
        'certificate.deleted',
        'AdminAuditLog.certificateDeleted',
        (v, c) => AdminAuditLogCertificateDeleted.fromJson(adminObject(v, c)),
      ),
      certificatesActivated = adminOptional(
        json,
        'certificates.activated',
        'AdminAuditLog.certificatesActivated',
        (v, c) =>
            AdminAuditLogCertificatesActivated.fromJson(adminObject(v, c)),
      ),
      certificatesDeactivated = adminOptional(
        json,
        'certificates.deactivated',
        'AdminAuditLog.certificatesDeactivated',
        (v, c) =>
            AdminAuditLogCertificatesDeactivated.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String id;

  /// Wire field `type`.
  final String type;

  /// Wire field `effective_at`.
  final int effectiveAt;

  /// Wire field `project`.
  final AdminAuditLogProject? project;

  /// Wire field `actor`.
  final AdminAuditLogActor? actor;

  /// Wire field `api_key.created`.
  final AdminAuditLogApiKeyCreated? apiKeyCreated;

  /// Wire field `api_key.updated`.
  final AdminAuditLogApiKeyUpdated? apiKeyUpdated;

  /// Wire field `api_key.deleted`.
  final AdminAuditLogApiKeyDeleted? apiKeyDeleted;

  /// Wire field `checkpoint.permission.created`.
  final AdminAuditLogCheckpointPermissionCreated? checkpointPermissionCreated;

  /// Wire field `checkpoint.permission.deleted`.
  final AdminAuditLogCheckpointPermissionDeleted? checkpointPermissionDeleted;

  /// Wire field `external_key.registered`.
  final AdminAuditLogExternalKeyRegistered? externalKeyRegistered;

  /// Wire field `external_key.removed`.
  final AdminAuditLogExternalKeyRemoved? externalKeyRemoved;

  /// Wire field `external_storage.registered`.
  final AdminAuditLogExternalStorageRegistered? externalStorageRegistered;

  /// Wire field `external_storage.removed`.
  final AdminAuditLogExternalStorageRemoved? externalStorageRemoved;

  /// Wire field `group.created`.
  final AdminAuditLogGroupCreated? groupCreated;

  /// Wire field `group.updated`.
  final AdminAuditLogGroupUpdated? groupUpdated;

  /// Wire field `group.deleted`.
  final AdminAuditLogGroupDeleted? groupDeleted;

  /// Wire field `scim.enabled`.
  final AdminAuditLogScimEnabled? scimEnabled;

  /// Wire field `scim.disabled`.
  final AdminAuditLogScimDisabled? scimDisabled;

  /// Wire field `invite.sent`.
  final AdminAuditLogInviteSent? inviteSent;

  /// Wire field `invite.accepted`.
  final AdminAuditLogInviteAccepted? inviteAccepted;

  /// Wire field `invite.deleted`.
  final AdminAuditLogInviteDeleted? inviteDeleted;

  /// Wire field `ip_allowlist.created`.
  final AdminAuditLogIpAllowlistCreated? ipAllowlistCreated;

  /// Wire field `ip_allowlist.updated`.
  final AdminAuditLogIpAllowlistUpdated? ipAllowlistUpdated;

  /// Wire field `ip_allowlist.deleted`.
  final AdminAuditLogIpAllowlistDeleted? ipAllowlistDeleted;

  /// Wire field `ip_allowlist.config.activated`.
  final AdminAuditLogIpAllowlistConfigActivated? ipAllowlistConfigActivated;

  /// Wire field `ip_allowlist.config.deactivated`.
  final AdminAuditLogIpAllowlistConfigDeactivated? ipAllowlistConfigDeactivated;

  /// Wire field `login.succeeded`.
  final Map<String, dynamic>? loginSucceeded;

  /// Wire field `login.failed`.
  final AdminAuditLogLoginFailed? loginFailed;

  /// Wire field `logout.succeeded`.
  final Map<String, dynamic>? logoutSucceeded;

  /// Wire field `logout.failed`.
  final AdminAuditLogLogoutFailed? logoutFailed;

  /// Wire field `organization.updated`.
  final AdminAuditLogOrganizationUpdated? organizationUpdated;

  /// Wire field `project.created`.
  final AdminAuditLogProjectCreated? projectCreated;

  /// Wire field `project.updated`.
  final AdminAuditLogProjectUpdated? projectUpdated;

  /// Wire field `project.archived`.
  final AdminAuditLogProjectArchived? projectArchived;

  /// Wire field `project.deleted`.
  final AdminAuditLogProjectDeleted? projectDeleted;

  /// Wire field `rate_limit.updated`.
  final AdminAuditLogRateLimitUpdated? rateLimitUpdated;

  /// Wire field `rate_limit.deleted`.
  final AdminAuditLogRateLimitDeleted? rateLimitDeleted;

  /// Wire field `role.created`.
  final AdminAuditLogRoleCreated? roleCreated;

  /// Wire field `role.updated`.
  final AdminAuditLogRoleUpdated? roleUpdated;

  /// Wire field `role.deleted`.
  final AdminAuditLogRoleDeleted? roleDeleted;

  /// Wire field `role.assignment.created`.
  final AdminAuditLogRoleAssignmentCreated? roleAssignmentCreated;

  /// Wire field `role.assignment.deleted`.
  final AdminAuditLogRoleAssignmentDeleted? roleAssignmentDeleted;

  /// Wire field `role.bound_to_resource`.
  final AdminAuditLogRoleBoundTo? roleBoundToResource;

  /// Wire field `role.unbound_from_resource`.
  final AdminAuditLogRoleUnboundFrom? roleUnboundFromResource;

  /// Wire field `service_account.created`.
  final AdminAuditLogServiceAccountCreated? serviceAccountCreated;

  /// Wire field `service_account.updated`.
  final AdminAuditLogServiceAccountUpdated? serviceAccountUpdated;

  /// Wire field `service_account.deleted`.
  final AdminAuditLogServiceAccountDeleted? serviceAccountDeleted;

  /// Wire field `workload_identity_provider.created`.
  final AdminAuditLogWorkloadIdentityProviderCreated?
  workloadIdentityProviderCreated;

  /// Wire field `workload_identity_provider.updated`.
  final AdminAuditLogWorkloadIdentityProviderUpdated?
  workloadIdentityProviderUpdated;

  /// Wire field `workload_identity_provider.deleted`.
  final AdminAuditLogWorkloadIdentityProviderDeleted?
  workloadIdentityProviderDeleted;

  /// Wire field `workload_identity_provider_mapping.created`.
  final AdminAuditLogWorkloadIdentityProviderMappingCreated?
  workloadIdentityProviderMappingCreated;

  /// Wire field `workload_identity_provider_mapping.updated`.
  final AdminAuditLogWorkloadIdentityProviderMappingUpdated?
  workloadIdentityProviderMappingUpdated;

  /// Wire field `workload_identity_provider_mapping.deleted`.
  final AdminAuditLogWorkloadIdentityProviderMappingDeleted?
  workloadIdentityProviderMappingDeleted;

  /// Wire field `user.added`.
  final AdminAuditLogUserAdded? userAdded;

  /// Wire field `user.updated`.
  final AdminAuditLogUserUpdated? userUpdated;

  /// Wire field `user.deleted`.
  final AdminAuditLogUserDeleted? userDeleted;

  /// Wire field `certificate.created`.
  final AdminAuditLogCertificateCreated? certificateCreated;

  /// Wire field `certificate.updated`.
  final AdminAuditLogCertificateUpdated? certificateUpdated;

  /// Wire field `certificate.deleted`.
  final AdminAuditLogCertificateDeleted? certificateDeleted;

  /// Wire field `certificates.activated`.
  final AdminAuditLogCertificatesActivated? certificatesActivated;

  /// Wire field `certificates.deactivated`.
  final AdminAuditLogCertificatesDeactivated? certificatesDeactivated;
}

/// Immutable Admin response for `AuditLogProject`.
final class AdminAuditLogProject extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProject.fromJson(super.json)
    : id = adminOptional(json, 'id', 'AdminAuditLogProject.id', adminString),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogProject.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogActor`.
final class AdminAuditLogActor extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogActor.fromJson(super.json)
    : type = adminOptional(
        json,
        'type',
        'AdminAuditLogActor.type',
        adminString,
      ),
      session = adminOptional(
        json,
        'session',
        'AdminAuditLogActor.session',
        (v, c) => AdminAuditLogActorSession.fromJson(adminObject(v, c)),
      ),
      apiKey = adminOptional(
        json,
        'api_key',
        'AdminAuditLogActor.apiKey',
        (v, c) => AdminAuditLogActorApiKey.fromJson(adminObject(v, c)),
      );

  /// Wire field `type`.
  final String? type;

  /// Wire field `session`.
  final AdminAuditLogActorSession? session;

  /// Wire field `api_key`.
  final AdminAuditLogActorApiKey? apiKey;
}

/// Immutable Admin response for `AuditLogActorSession`.
final class AdminAuditLogActorSession extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogActorSession.fromJson(super.json)
    : user = adminOptional(
        json,
        'user',
        'AdminAuditLogActorSession.user',
        (v, c) => AdminAuditLogActorUser.fromJson(adminObject(v, c)),
      ),
      ipAddress = adminOptional(
        json,
        'ip_address',
        'AdminAuditLogActorSession.ipAddress',
        adminString,
      );

  /// Wire field `user`.
  final AdminAuditLogActorUser? user;

  /// Wire field `ip_address`.
  final String? ipAddress;
}

/// Immutable Admin response for `AuditLogActorUser`.
final class AdminAuditLogActorUser extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogActorUser.fromJson(super.json)
    : id = adminOptional(json, 'id', 'AdminAuditLogActorUser.id', adminString),
      email = adminOptional(
        json,
        'email',
        'AdminAuditLogActorUser.email',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `email`.
  final String? email;
}

/// Immutable Admin response for `AuditLogActorApiKey`.
final class AdminAuditLogActorApiKey extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogActorApiKey.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogActorApiKey.id',
        adminString,
      ),
      type = adminOptional(
        json,
        'type',
        'AdminAuditLogActorApiKey.type',
        adminString,
      ),
      user = adminOptional(
        json,
        'user',
        'AdminAuditLogActorApiKey.user',
        (v, c) => AdminAuditLogActorUser.fromJson(adminObject(v, c)),
      ),
      serviceAccount = adminOptional(
        json,
        'service_account',
        'AdminAuditLogActorApiKey.serviceAccount',
        (v, c) => AdminAuditLogActorServiceAccount.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `type`.
  final String? type;

  /// Wire field `user`.
  final AdminAuditLogActorUser? user;

  /// Wire field `service_account`.
  final AdminAuditLogActorServiceAccount? serviceAccount;
}

/// Immutable Admin response for `AuditLogActorServiceAccount`.
final class AdminAuditLogActorServiceAccount extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogActorServiceAccount.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogActorServiceAccount.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogApiKeyCreated`.
final class AdminAuditLogApiKeyCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogApiKeyCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogApiKeyCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogApiKeyCreated.data',
        (v, c) => AdminAuditLogApiKeyCreatedData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogApiKeyCreatedData? data;
}

/// Immutable Admin response for `AuditLogApiKeyCreatedData`.
final class AdminAuditLogApiKeyCreatedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogApiKeyCreatedData.fromJson(super.json)
    : scopes = adminOptional(
        json,
        'scopes',
        'AdminAuditLogApiKeyCreatedData.scopes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      );

  /// Wire field `scopes`.
  final List<String>? scopes;
}

/// Immutable Admin response for `AuditLogApiKeyUpdated`.
final class AdminAuditLogApiKeyUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogApiKeyUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogApiKeyUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogApiKeyUpdated.changesRequested',
        (v, c) => AdminAuditLogApiKeyUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogApiKeyUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogApiKeyUpdatedChangesRequested`.
final class AdminAuditLogApiKeyUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogApiKeyUpdatedChangesRequested.fromJson(super.json)
    : scopes = adminOptional(
        json,
        'scopes',
        'AdminAuditLogApiKeyUpdatedChangesRequested.scopes',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      expiresInSeconds = adminOptional(
        json,
        'expires_in_seconds',
        'AdminAuditLogApiKeyUpdatedChangesRequested.expiresInSeconds',
        adminInt,
      );

  /// Wire field `scopes`.
  final List<String>? scopes;

  /// Wire field `expires_in_seconds`.
  final int? expiresInSeconds;
}

/// Immutable Admin response for `AuditLogApiKeyDeleted`.
final class AdminAuditLogApiKeyDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogApiKeyDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogApiKeyDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogCheckpointPermissionCreated`.
final class AdminAuditLogCheckpointPermissionCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCheckpointPermissionCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCheckpointPermissionCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogCheckpointPermissionCreated.data',
        (v, c) => AdminAuditLogCheckpointPermissionCreatedData.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogCheckpointPermissionCreatedData? data;
}

/// Immutable Admin response for `AuditLogCheckpointPermissionCreatedData`.
final class AdminAuditLogCheckpointPermissionCreatedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCheckpointPermissionCreatedData.fromJson(super.json)
    : projectId = adminOptional(
        json,
        'project_id',
        'AdminAuditLogCheckpointPermissionCreatedData.projectId',
        adminString,
      ),
      fineTunedModelCheckpoint = adminOptional(
        json,
        'fine_tuned_model_checkpoint',
        'AdminAuditLogCheckpointPermissionCreatedData.fineTunedModelCheckpoint',
        adminString,
      );

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `fine_tuned_model_checkpoint`.
  final String? fineTunedModelCheckpoint;
}

/// Immutable Admin response for `AuditLogCheckpointPermissionDeleted`.
final class AdminAuditLogCheckpointPermissionDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCheckpointPermissionDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCheckpointPermissionDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogExternalKeyRegistered`.
final class AdminAuditLogExternalKeyRegistered extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogExternalKeyRegistered.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogExternalKeyRegistered.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogExternalKeyRegistered.data',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final Map<String, dynamic>? data;
}

/// Immutable Admin response for `AuditLogExternalKeyRemoved`.
final class AdminAuditLogExternalKeyRemoved extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogExternalKeyRemoved.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogExternalKeyRemoved.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogExternalStorageRegistered`.
final class AdminAuditLogExternalStorageRegistered extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogExternalStorageRegistered.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogExternalStorageRegistered.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogExternalStorageRegistered.data',
        (v, c) => AdminAuditLogExternalStorageRegisteredData.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogExternalStorageRegisteredData? data;
}

/// Immutable Admin response for `AuditLogExternalStorageRegisteredData`.
final class AdminAuditLogExternalStorageRegisteredData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogExternalStorageRegisteredData.fromJson(super.json)
    : provider = adminOptional(
        json,
        'provider',
        'AdminAuditLogExternalStorageRegisteredData.provider',
        (v, c) => ExternalStorageProvider.fromJson(adminObject(v, c)),
      ),
      geography = adminOptional(
        json,
        'geography',
        'AdminAuditLogExternalStorageRegisteredData.geography',
        adminString,
      );

  /// Wire field `provider`.
  final ExternalStorageProvider? provider;

  /// Wire field `geography`.
  final String? geography;
}

/// Immutable Admin response for `AuditLogExternalStorageRemoved`.
final class AdminAuditLogExternalStorageRemoved extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogExternalStorageRemoved.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogExternalStorageRemoved.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogGroupCreated`.
final class AdminAuditLogGroupCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogGroupCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogGroupCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogGroupCreated.data',
        (v, c) => AdminAuditLogGroupCreatedData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogGroupCreatedData? data;
}

/// Immutable Admin response for `AuditLogGroupCreatedData`.
final class AdminAuditLogGroupCreatedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogGroupCreatedData.fromJson(super.json)
    : groupName = adminOptional(
        json,
        'group_name',
        'AdminAuditLogGroupCreatedData.groupName',
        adminString,
      );

  /// Wire field `group_name`.
  final String? groupName;
}

/// Immutable Admin response for `AuditLogGroupUpdated`.
final class AdminAuditLogGroupUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogGroupUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogGroupUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogGroupUpdated.changesRequested',
        (v, c) => AdminAuditLogGroupUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogGroupUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogGroupUpdatedChangesRequested`.
final class AdminAuditLogGroupUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogGroupUpdatedChangesRequested.fromJson(super.json)
    : groupName = adminOptional(
        json,
        'group_name',
        'AdminAuditLogGroupUpdatedChangesRequested.groupName',
        adminString,
      );

  /// Wire field `group_name`.
  final String? groupName;
}

/// Immutable Admin response for `AuditLogGroupDeleted`.
final class AdminAuditLogGroupDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogGroupDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogGroupDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogScimEnabled`.
final class AdminAuditLogScimEnabled extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogScimEnabled.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogScimEnabled.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogScimDisabled`.
final class AdminAuditLogScimDisabled extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogScimDisabled.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogScimDisabled.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogInviteSent`.
final class AdminAuditLogInviteSent extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogInviteSent.fromJson(super.json)
    : id = adminOptional(json, 'id', 'AdminAuditLogInviteSent.id', adminString),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogInviteSent.data',
        (v, c) => AdminAuditLogInviteSentData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogInviteSentData? data;
}

/// Immutable Admin response for `AuditLogInviteSentData`.
final class AdminAuditLogInviteSentData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogInviteSentData.fromJson(super.json)
    : email = adminOptional(
        json,
        'email',
        'AdminAuditLogInviteSentData.email',
        adminString,
      ),
      role = adminOptional(
        json,
        'role',
        'AdminAuditLogInviteSentData.role',
        adminString,
      );

  /// Wire field `email`.
  final String? email;

  /// Wire field `role`.
  final String? role;
}

/// Immutable Admin response for `AuditLogInviteAccepted`.
final class AdminAuditLogInviteAccepted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogInviteAccepted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogInviteAccepted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogInviteDeleted`.
final class AdminAuditLogInviteDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogInviteDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogInviteDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogIpAllowlistCreated`.
final class AdminAuditLogIpAllowlistCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogIpAllowlistCreated.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogIpAllowlistCreated.name',
        adminString,
      ),
      allowedIps = adminOptional(
        json,
        'allowed_ips',
        'AdminAuditLogIpAllowlistCreated.allowedIps',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `allowed_ips`.
  final List<String>? allowedIps;
}

/// Immutable Admin response for `AuditLogIpAllowlistUpdated`.
final class AdminAuditLogIpAllowlistUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogIpAllowlistUpdated.id',
        adminString,
      ),
      allowedIps = adminOptional(
        json,
        'allowed_ips',
        'AdminAuditLogIpAllowlistUpdated.allowedIps',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `allowed_ips`.
  final List<String>? allowedIps;
}

/// Immutable Admin response for `AuditLogIpAllowlistDeleted`.
final class AdminAuditLogIpAllowlistDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogIpAllowlistDeleted.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogIpAllowlistDeleted.name',
        adminString,
      ),
      allowedIps = adminOptional(
        json,
        'allowed_ips',
        'AdminAuditLogIpAllowlistDeleted.allowedIps',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `allowed_ips`.
  final List<String>? allowedIps;
}

/// Immutable Admin response for `AuditLogIpAllowlistConfigActivated`.
final class AdminAuditLogIpAllowlistConfigActivated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistConfigActivated.fromJson(super.json)
    : configs = adminOptional(
        json,
        'configs',
        'AdminAuditLogIpAllowlistConfigActivated.configs',
        (v, c) =>
            List<
              AdminAuditLogIpAllowlistConfigActivatedConfigItem
            >.unmodifiable(
              adminList(v, c).map(
                (item) =>
                    AdminAuditLogIpAllowlistConfigActivatedConfigItem.fromJson(
                      adminObject(item, c),
                    ),
              ),
            ),
      );

  /// Wire field `configs`.
  final List<AdminAuditLogIpAllowlistConfigActivatedConfigItem>? configs;
}

/// Immutable Admin response for `AuditLogIpAllowlistConfigActivatedConfigItem`.
final class AdminAuditLogIpAllowlistConfigActivatedConfigItem extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistConfigActivatedConfigItem.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogIpAllowlistConfigActivatedConfigItem.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogIpAllowlistConfigActivatedConfigItem.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogIpAllowlistConfigDeactivated`.
final class AdminAuditLogIpAllowlistConfigDeactivated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistConfigDeactivated.fromJson(super.json)
    : configs = adminOptional(
        json,
        'configs',
        'AdminAuditLogIpAllowlistConfigDeactivated.configs',
        (v, c) =>
            List<
              AdminAuditLogIpAllowlistConfigDeactivatedConfigItem
            >.unmodifiable(
              adminList(v, c).map(
                (item) =>
                    AdminAuditLogIpAllowlistConfigDeactivatedConfigItem.fromJson(
                      adminObject(item, c),
                    ),
              ),
            ),
      );

  /// Wire field `configs`.
  final List<AdminAuditLogIpAllowlistConfigDeactivatedConfigItem>? configs;
}

/// Immutable Admin response for `AuditLogIpAllowlistConfigDeactivatedConfigItem`.
final class AdminAuditLogIpAllowlistConfigDeactivatedConfigItem
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogIpAllowlistConfigDeactivatedConfigItem.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogIpAllowlistConfigDeactivatedConfigItem.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogIpAllowlistConfigDeactivatedConfigItem.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogLoginFailed`.
final class AdminAuditLogLoginFailed extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogLoginFailed.fromJson(super.json)
    : errorCode = adminOptional(
        json,
        'error_code',
        'AdminAuditLogLoginFailed.errorCode',
        adminString,
      ),
      errorMessage = adminOptional(
        json,
        'error_message',
        'AdminAuditLogLoginFailed.errorMessage',
        adminString,
      );

  /// Wire field `error_code`.
  final String? errorCode;

  /// Wire field `error_message`.
  final String? errorMessage;
}

/// Immutable Admin response for `AuditLogLogoutFailed`.
final class AdminAuditLogLogoutFailed extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogLogoutFailed.fromJson(super.json)
    : errorCode = adminOptional(
        json,
        'error_code',
        'AdminAuditLogLogoutFailed.errorCode',
        adminString,
      ),
      errorMessage = adminOptional(
        json,
        'error_message',
        'AdminAuditLogLogoutFailed.errorMessage',
        adminString,
      );

  /// Wire field `error_code`.
  final String? errorCode;

  /// Wire field `error_message`.
  final String? errorMessage;
}

/// Immutable Admin response for `AuditLogOrganizationUpdated`.
final class AdminAuditLogOrganizationUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogOrganizationUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogOrganizationUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogOrganizationUpdated.changesRequested',
        (v, c) => AdminAuditLogOrganizationUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogOrganizationUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogOrganizationUpdatedChangesRequested`.
final class AdminAuditLogOrganizationUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogOrganizationUpdatedChangesRequested.fromJson(super.json)
    : title = adminOptional(
        json,
        'title',
        'AdminAuditLogOrganizationUpdatedChangesRequested.title',
        adminString,
      ),
      description = adminOptional(
        json,
        'description',
        'AdminAuditLogOrganizationUpdatedChangesRequested.description',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogOrganizationUpdatedChangesRequested.name',
        adminString,
      ),
      threadsUiVisibility = adminOptional(
        json,
        'threads_ui_visibility',
        'AdminAuditLogOrganizationUpdatedChangesRequested.threadsUiVisibility',
        adminString,
      ),
      usageDashboardVisibility = adminOptional(
        json,
        'usage_dashboard_visibility',
        'AdminAuditLogOrganizationUpdatedChangesRequested.usageDashboardVisibility',
        adminString,
      ),
      apiCallLogging = adminOptional(
        json,
        'api_call_logging',
        'AdminAuditLogOrganizationUpdatedChangesRequested.apiCallLogging',
        adminString,
      ),
      apiCallLoggingProjectIds = adminOptional(
        json,
        'api_call_logging_project_ids',
        'AdminAuditLogOrganizationUpdatedChangesRequested.apiCallLoggingProjectIds',
        adminString,
      );

  /// Wire field `title`.
  final String? title;

  /// Wire field `description`.
  final String? description;

  /// Wire field `name`.
  final String? name;

  /// Wire field `threads_ui_visibility`.
  final String? threadsUiVisibility;

  /// Wire field `usage_dashboard_visibility`.
  final String? usageDashboardVisibility;

  /// Wire field `api_call_logging`.
  final String? apiCallLogging;

  /// Wire field `api_call_logging_project_ids`.
  final String? apiCallLoggingProjectIds;
}

/// Immutable Admin response for `AuditLogProjectCreated`.
final class AdminAuditLogProjectCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogProjectCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogProjectCreated.data',
        (v, c) => AdminAuditLogProjectCreatedData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogProjectCreatedData? data;
}

/// Immutable Admin response for `AuditLogProjectCreatedData`.
final class AdminAuditLogProjectCreatedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectCreatedData.fromJson(super.json)
    : name = adminOptional(
        json,
        'name',
        'AdminAuditLogProjectCreatedData.name',
        adminString,
      ),
      title = adminOptional(
        json,
        'title',
        'AdminAuditLogProjectCreatedData.title',
        adminString,
      );

  /// Wire field `name`.
  final String? name;

  /// Wire field `title`.
  final String? title;
}

/// Immutable Admin response for `AuditLogProjectUpdated`.
final class AdminAuditLogProjectUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogProjectUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogProjectUpdated.changesRequested',
        (v, c) => AdminAuditLogProjectUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogProjectUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogProjectUpdatedChangesRequested`.
final class AdminAuditLogProjectUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectUpdatedChangesRequested.fromJson(super.json)
    : title = adminOptional(
        json,
        'title',
        'AdminAuditLogProjectUpdatedChangesRequested.title',
        adminString,
      );

  /// Wire field `title`.
  final String? title;
}

/// Immutable Admin response for `AuditLogProjectArchived`.
final class AdminAuditLogProjectArchived extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectArchived.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogProjectArchived.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogProjectDeleted`.
final class AdminAuditLogProjectDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogProjectDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogProjectDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogRateLimitUpdated`.
final class AdminAuditLogRateLimitUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRateLimitUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRateLimitUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogRateLimitUpdated.changesRequested',
        (v, c) => AdminAuditLogRateLimitUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogRateLimitUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogRateLimitUpdatedChangesRequested`.
final class AdminAuditLogRateLimitUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRateLimitUpdatedChangesRequested.fromJson(super.json)
    : maxRequestsPer1Minute = adminOptional(
        json,
        'max_requests_per_1_minute',
        'AdminAuditLogRateLimitUpdatedChangesRequested.maxRequestsPer1Minute',
        adminInt,
      ),
      maxTokensPer1Minute = adminOptional(
        json,
        'max_tokens_per_1_minute',
        'AdminAuditLogRateLimitUpdatedChangesRequested.maxTokensPer1Minute',
        adminInt,
      ),
      maxImagesPer1Minute = adminOptional(
        json,
        'max_images_per_1_minute',
        'AdminAuditLogRateLimitUpdatedChangesRequested.maxImagesPer1Minute',
        adminInt,
      ),
      maxAudioMegabytesPer1Minute = adminOptional(
        json,
        'max_audio_megabytes_per_1_minute',
        'AdminAuditLogRateLimitUpdatedChangesRequested.maxAudioMegabytesPer1Minute',
        adminInt,
      ),
      maxRequestsPer1Day = adminOptional(
        json,
        'max_requests_per_1_day',
        'AdminAuditLogRateLimitUpdatedChangesRequested.maxRequestsPer1Day',
        adminInt,
      ),
      batch1DayMaxInputTokens = adminOptional(
        json,
        'batch_1_day_max_input_tokens',
        'AdminAuditLogRateLimitUpdatedChangesRequested.batch1DayMaxInputTokens',
        adminInt,
      );

  /// Wire field `max_requests_per_1_minute`.
  final int? maxRequestsPer1Minute;

  /// Wire field `max_tokens_per_1_minute`.
  final int? maxTokensPer1Minute;

  /// Wire field `max_images_per_1_minute`.
  final int? maxImagesPer1Minute;

  /// Wire field `max_audio_megabytes_per_1_minute`.
  final int? maxAudioMegabytesPer1Minute;

  /// Wire field `max_requests_per_1_day`.
  final int? maxRequestsPer1Day;

  /// Wire field `batch_1_day_max_input_tokens`.
  final int? batch1DayMaxInputTokens;
}

/// Immutable Admin response for `AuditLogRateLimitDeleted`.
final class AdminAuditLogRateLimitDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRateLimitDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRateLimitDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogRoleCreated`.
final class AdminAuditLogRoleCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleCreated.id',
        adminString,
      ),
      roleName = adminOptional(
        json,
        'role_name',
        'AdminAuditLogRoleCreated.roleName',
        adminString,
      ),
      permissions = adminOptional(
        json,
        'permissions',
        'AdminAuditLogRoleCreated.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleCreated.resourceType',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleCreated.resourceId',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `role_name`.
  final String? roleName;

  /// Wire field `permissions`.
  final List<String>? permissions;

  /// Wire field `resource_type`.
  final String? resourceType;

  /// Wire field `resource_id`.
  final String? resourceId;
}

/// Immutable Admin response for `AuditLogRoleUpdated`.
final class AdminAuditLogRoleUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogRoleUpdated.changesRequested',
        (v, c) => AdminAuditLogRoleUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogRoleUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogRoleUpdatedChangesRequested`.
final class AdminAuditLogRoleUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleUpdatedChangesRequested.fromJson(super.json)
    : roleName = adminOptional(
        json,
        'role_name',
        'AdminAuditLogRoleUpdatedChangesRequested.roleName',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleUpdatedChangesRequested.resourceId',
        adminString,
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleUpdatedChangesRequested.resourceType',
        adminString,
      ),
      permissionsAdded = adminOptional(
        json,
        'permissions_added',
        'AdminAuditLogRoleUpdatedChangesRequested.permissionsAdded',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      permissionsRemoved = adminOptional(
        json,
        'permissions_removed',
        'AdminAuditLogRoleUpdatedChangesRequested.permissionsRemoved',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      description = adminOptional(
        json,
        'description',
        'AdminAuditLogRoleUpdatedChangesRequested.description',
        adminString,
      ),
      metadata = adminOptional(
        json,
        'metadata',
        'AdminAuditLogRoleUpdatedChangesRequested.metadata',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `role_name`.
  final String? roleName;

  /// Wire field `resource_id`.
  final String? resourceId;

  /// Wire field `resource_type`.
  final String? resourceType;

  /// Wire field `permissions_added`.
  final List<String>? permissionsAdded;

  /// Wire field `permissions_removed`.
  final List<String>? permissionsRemoved;

  /// Wire field `description`.
  final String? description;

  /// Wire field `metadata`.
  final Map<String, dynamic>? metadata;
}

/// Immutable Admin response for `AuditLogRoleDeleted`.
final class AdminAuditLogRoleDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogRoleAssignmentCreated`.
final class AdminAuditLogRoleAssignmentCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleAssignmentCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleAssignmentCreated.id',
        adminString,
      ),
      principalId = adminOptional(
        json,
        'principal_id',
        'AdminAuditLogRoleAssignmentCreated.principalId',
        adminString,
      ),
      principalType = adminOptional(
        json,
        'principal_type',
        'AdminAuditLogRoleAssignmentCreated.principalType',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleAssignmentCreated.resourceId',
        adminString,
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleAssignmentCreated.resourceType',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `principal_id`.
  final String? principalId;

  /// Wire field `principal_type`.
  final String? principalType;

  /// Wire field `resource_id`.
  final String? resourceId;

  /// Wire field `resource_type`.
  final String? resourceType;
}

/// Immutable Admin response for `AuditLogRoleAssignmentDeleted`.
final class AdminAuditLogRoleAssignmentDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleAssignmentDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleAssignmentDeleted.id',
        adminString,
      ),
      principalId = adminOptional(
        json,
        'principal_id',
        'AdminAuditLogRoleAssignmentDeleted.principalId',
        adminString,
      ),
      principalType = adminOptional(
        json,
        'principal_type',
        'AdminAuditLogRoleAssignmentDeleted.principalType',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleAssignmentDeleted.resourceId',
        adminString,
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleAssignmentDeleted.resourceType',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `principal_id`.
  final String? principalId;

  /// Wire field `principal_type`.
  final String? principalType;

  /// Wire field `resource_id`.
  final String? resourceId;

  /// Wire field `resource_type`.
  final String? resourceType;
}

/// Immutable Admin response for `AuditLogRoleBoundToResource`.
final class AdminAuditLogRoleBoundTo extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleBoundTo.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleBoundTo.id',
        adminString,
      ),
      roleId = adminOptional(
        json,
        'role_id',
        'AdminAuditLogRoleBoundTo.roleId',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleBoundTo.resourceId',
        adminString,
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleBoundTo.resourceType',
        adminString,
      ),
      permissions = adminOptional(
        json,
        'permissions',
        'AdminAuditLogRoleBoundTo.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      workspaceId = adminOptional(
        json,
        'workspace_id',
        'AdminAuditLogRoleBoundTo.workspaceId',
        adminString,
      ),
      connectorId = adminOptional(
        json,
        'connector_id',
        'AdminAuditLogRoleBoundTo.connectorId',
        adminString,
      ),
      connectorName = adminOptional(
        json,
        'connector_name',
        'AdminAuditLogRoleBoundTo.connectorName',
        adminString,
      ),
      enabled = adminOptional(
        json,
        'enabled',
        'AdminAuditLogRoleBoundTo.enabled',
        adminBool,
      ),
      source = adminOptional(
        json,
        'source',
        'AdminAuditLogRoleBoundTo.source',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `role_id`.
  final String? roleId;

  /// Wire field `resource_id`.
  final String? resourceId;

  /// Wire field `resource_type`.
  final String? resourceType;

  /// Wire field `permissions`.
  final List<String>? permissions;

  /// Wire field `workspace_id`.
  final String? workspaceId;

  /// Wire field `connector_id`.
  final String? connectorId;

  /// Wire field `connector_name`.
  final String? connectorName;

  /// Wire field `enabled`.
  final bool? enabled;

  /// Wire field `source`.
  final String? source;
}

/// Immutable Admin response for `AuditLogRoleUnboundFromResource`.
final class AdminAuditLogRoleUnboundFrom extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogRoleUnboundFrom.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogRoleUnboundFrom.id',
        adminString,
      ),
      roleId = adminOptional(
        json,
        'role_id',
        'AdminAuditLogRoleUnboundFrom.roleId',
        adminString,
      ),
      resourceId = adminOptional(
        json,
        'resource_id',
        'AdminAuditLogRoleUnboundFrom.resourceId',
        adminString,
      ),
      resourceType = adminOptional(
        json,
        'resource_type',
        'AdminAuditLogRoleUnboundFrom.resourceType',
        adminString,
      ),
      permissions = adminOptional(
        json,
        'permissions',
        'AdminAuditLogRoleUnboundFrom.permissions',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      ),
      workspaceId = adminOptional(
        json,
        'workspace_id',
        'AdminAuditLogRoleUnboundFrom.workspaceId',
        adminString,
      ),
      connectorId = adminOptional(
        json,
        'connector_id',
        'AdminAuditLogRoleUnboundFrom.connectorId',
        adminString,
      ),
      connectorName = adminOptional(
        json,
        'connector_name',
        'AdminAuditLogRoleUnboundFrom.connectorName',
        adminString,
      ),
      enabled = adminOptional(
        json,
        'enabled',
        'AdminAuditLogRoleUnboundFrom.enabled',
        adminBool,
      ),
      source = adminOptional(
        json,
        'source',
        'AdminAuditLogRoleUnboundFrom.source',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `role_id`.
  final String? roleId;

  /// Wire field `resource_id`.
  final String? resourceId;

  /// Wire field `resource_type`.
  final String? resourceType;

  /// Wire field `permissions`.
  final List<String>? permissions;

  /// Wire field `workspace_id`.
  final String? workspaceId;

  /// Wire field `connector_id`.
  final String? connectorId;

  /// Wire field `connector_name`.
  final String? connectorName;

  /// Wire field `enabled`.
  final bool? enabled;

  /// Wire field `source`.
  final String? source;
}

/// Immutable Admin response for `AuditLogServiceAccountCreated`.
final class AdminAuditLogServiceAccountCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogServiceAccountCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogServiceAccountCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogServiceAccountCreated.data',
        (v, c) =>
            AdminAuditLogServiceAccountCreatedData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogServiceAccountCreatedData? data;
}

/// Immutable Admin response for `AuditLogServiceAccountCreatedData`.
final class AdminAuditLogServiceAccountCreatedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogServiceAccountCreatedData.fromJson(super.json)
    : role = adminOptional(
        json,
        'role',
        'AdminAuditLogServiceAccountCreatedData.role',
        adminString,
      );

  /// Wire field `role`.
  final String? role;
}

/// Immutable Admin response for `AuditLogServiceAccountUpdated`.
final class AdminAuditLogServiceAccountUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogServiceAccountUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogServiceAccountUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogServiceAccountUpdated.changesRequested',
        (v, c) => AdminAuditLogServiceAccountUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogServiceAccountUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogServiceAccountUpdatedChangesRequested`.
final class AdminAuditLogServiceAccountUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogServiceAccountUpdatedChangesRequested.fromJson(super.json)
    : role = adminOptional(
        json,
        'role',
        'AdminAuditLogServiceAccountUpdatedChangesRequested.role',
        adminString,
      );

  /// Wire field `role`.
  final String? role;
}

/// Immutable Admin response for `AuditLogServiceAccountDeleted`.
final class AdminAuditLogServiceAccountDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogServiceAccountDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogServiceAccountDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderCreated`.
final class AdminAuditLogWorkloadIdentityProviderCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderCreated.id',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogWorkloadIdentityProviderCreated.data',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final Map<String, dynamic>? data;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderUpdated`.
final class AdminAuditLogWorkloadIdentityProviderUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogWorkloadIdentityProviderUpdated.changesRequested',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final Map<String, dynamic>? changesRequested;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderDeleted`.
final class AdminAuditLogWorkloadIdentityProviderDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderDeleted.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogWorkloadIdentityProviderDeleted.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderMappingCreated`.
final class AdminAuditLogWorkloadIdentityProviderMappingCreated
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderMappingCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderMappingCreated.id',
        adminString,
      ),
      identityProviderId = adminOptional(
        json,
        'identity_provider_id',
        'AdminAuditLogWorkloadIdentityProviderMappingCreated.identityProviderId',
        adminString,
      ),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogWorkloadIdentityProviderMappingCreated.data',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `identity_provider_id`.
  final String? identityProviderId;

  /// Wire field `data`.
  final Map<String, dynamic>? data;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderMappingUpdated`.
final class AdminAuditLogWorkloadIdentityProviderMappingUpdated
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderMappingUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderMappingUpdated.id',
        adminString,
      ),
      identityProviderId = adminOptional(
        json,
        'identity_provider_id',
        'AdminAuditLogWorkloadIdentityProviderMappingUpdated.identityProviderId',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogWorkloadIdentityProviderMappingUpdated.changesRequested',
        (v, c) => adminSnapshot(adminObject(v, c), c),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `identity_provider_id`.
  final String? identityProviderId;

  /// Wire field `changes_requested`.
  final Map<String, dynamic>? changesRequested;
}

/// Immutable Admin response for `AuditLogWorkloadIdentityProviderMappingDeleted`.
final class AdminAuditLogWorkloadIdentityProviderMappingDeleted
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogWorkloadIdentityProviderMappingDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogWorkloadIdentityProviderMappingDeleted.id',
        adminString,
      ),
      identityProviderId = adminOptional(
        json,
        'identity_provider_id',
        'AdminAuditLogWorkloadIdentityProviderMappingDeleted.identityProviderId',
        adminString,
      ),
      projectId = adminOptional(
        json,
        'project_id',
        'AdminAuditLogWorkloadIdentityProviderMappingDeleted.projectId',
        adminString,
      ),
      serviceAccountId = adminOptional(
        json,
        'service_account_id',
        'AdminAuditLogWorkloadIdentityProviderMappingDeleted.serviceAccountId',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `identity_provider_id`.
  final String? identityProviderId;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `service_account_id`.
  final String? serviceAccountId;
}

/// Immutable Admin response for `AuditLogUserAdded`.
final class AdminAuditLogUserAdded extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogUserAdded.fromJson(super.json)
    : id = adminOptional(json, 'id', 'AdminAuditLogUserAdded.id', adminString),
      data = adminOptional(
        json,
        'data',
        'AdminAuditLogUserAdded.data',
        (v, c) => AdminAuditLogUserAddedData.fromJson(adminObject(v, c)),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `data`.
  final AdminAuditLogUserAddedData? data;
}

/// Immutable Admin response for `AuditLogUserAddedData`.
final class AdminAuditLogUserAddedData extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogUserAddedData.fromJson(super.json)
    : role = adminOptional(
        json,
        'role',
        'AdminAuditLogUserAddedData.role',
        adminString,
      );

  /// Wire field `role`.
  final String? role;
}

/// Immutable Admin response for `AuditLogUserUpdated`.
final class AdminAuditLogUserUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogUserUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogUserUpdated.id',
        adminString,
      ),
      changesRequested = adminOptional(
        json,
        'changes_requested',
        'AdminAuditLogUserUpdated.changesRequested',
        (v, c) => AdminAuditLogUserUpdatedChangesRequested.fromJson(
          adminObject(v, c),
        ),
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `changes_requested`.
  final AdminAuditLogUserUpdatedChangesRequested? changesRequested;
}

/// Immutable Admin response for `AuditLogUserUpdatedChangesRequested`.
final class AdminAuditLogUserUpdatedChangesRequested extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogUserUpdatedChangesRequested.fromJson(super.json)
    : role = adminOptional(
        json,
        'role',
        'AdminAuditLogUserUpdatedChangesRequested.role',
        adminString,
      );

  /// Wire field `role`.
  final String? role;
}

/// Immutable Admin response for `AuditLogUserDeleted`.
final class AdminAuditLogUserDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogUserDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogUserDeleted.id',
        adminString,
      );

  /// Wire field `id`.
  final String? id;
}

/// Immutable Admin response for `AuditLogCertificateCreated`.
final class AdminAuditLogCertificateCreated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificateCreated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCertificateCreated.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogCertificateCreated.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogCertificateUpdated`.
final class AdminAuditLogCertificateUpdated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificateUpdated.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCertificateUpdated.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogCertificateUpdated.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogCertificateDeleted`.
final class AdminAuditLogCertificateDeleted extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificateDeleted.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCertificateDeleted.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogCertificateDeleted.name',
        adminString,
      ),
      certificate = adminOptional(
        json,
        'certificate',
        'AdminAuditLogCertificateDeleted.certificate',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `certificate`.
  final String? certificate;
}

/// Immutable Admin response for `AuditLogCertificatesActivated`.
final class AdminAuditLogCertificatesActivated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificatesActivated.fromJson(super.json)
    : certificates = adminOptional(
        json,
        'certificates',
        'AdminAuditLogCertificatesActivated.certificates',
        (v, c) =>
            List<
              AdminAuditLogCertificatesActivatedCertificateItem
            >.unmodifiable(
              adminList(v, c).map(
                (item) =>
                    AdminAuditLogCertificatesActivatedCertificateItem.fromJson(
                      adminObject(item, c),
                    ),
              ),
            ),
      );

  /// Wire field `certificates`.
  final List<AdminAuditLogCertificatesActivatedCertificateItem>? certificates;
}

/// Immutable Admin response for `AuditLogCertificatesActivatedCertificateItem`.
final class AdminAuditLogCertificatesActivatedCertificateItem extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificatesActivatedCertificateItem.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCertificatesActivatedCertificateItem.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogCertificatesActivatedCertificateItem.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `AuditLogCertificatesDeactivated`.
final class AdminAuditLogCertificatesDeactivated extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificatesDeactivated.fromJson(super.json)
    : certificates = adminOptional(
        json,
        'certificates',
        'AdminAuditLogCertificatesDeactivated.certificates',
        (v, c) =>
            List<
              AdminAuditLogCertificatesDeactivatedCertificateItem
            >.unmodifiable(
              adminList(v, c).map(
                (item) =>
                    AdminAuditLogCertificatesDeactivatedCertificateItem.fromJson(
                      adminObject(item, c),
                    ),
              ),
            ),
      );

  /// Wire field `certificates`.
  final List<AdminAuditLogCertificatesDeactivatedCertificateItem>? certificates;
}

/// Immutable Admin response for `AuditLogCertificatesDeactivatedCertificateItem`.
final class AdminAuditLogCertificatesDeactivatedCertificateItem
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminAuditLogCertificatesDeactivatedCertificateItem.fromJson(super.json)
    : id = adminOptional(
        json,
        'id',
        'AdminAuditLogCertificatesDeactivatedCertificateItem.id',
        adminString,
      ),
      name = adminOptional(
        json,
        'name',
        'AdminAuditLogCertificatesDeactivatedCertificateItem.name',
        adminString,
      );

  /// Wire field `id`.
  final String? id;

  /// Wire field `name`.
  final String? name;
}
