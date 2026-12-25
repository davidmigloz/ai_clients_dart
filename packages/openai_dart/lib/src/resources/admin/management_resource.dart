part of 'organization_resource.dart';

void _usageLimit(String? width, int? limit) {
  _limit(limit, 1, switch (width ?? '1d') {
    '1m' => 1440,
    '1h' => 168,
    '1d' => 31,
    _ => throw const FormatException('Invalid usage bucket width'),
  });
}

/// Admin operations for `adminApiKeys`.
final class AdminOrganizationAdminApiKeysResource {
  AdminOrganizationAdminApiKeysResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/admin_api_keys/{key_id}`.
  Future<AdminApiKeyDeleted> delete(
    String keyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/admin_api_keys/${adminPathId(keyId, 'keyId')}',
      AdminApiKeyDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/admin_api_keys`.
  Future<AdminApiKeyList> list({
    String? after,
    AdminListOrder? order,
    int? limit,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _knownOrder(order);
    if (limit != null && limit < 1) {
      throw const FormatException('Invalid limit');
    }
    return _http.json(
      'GET',
      '/organization/admin_api_keys',
      AdminApiKeyList.fromJson,
      query: {
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
        if (limit != null) 'limit': '$limit',
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/admin_api_keys/{key_id}`.
  Future<AdminApiKey> retrieve(
    String keyId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/admin_api_keys/${adminPathId(keyId, 'keyId')}',
      AdminApiKey.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/admin_api_keys`.
  Future<AdminApiKeyCreateResponse> create(
    AdminApiKeyCreateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/admin_api_keys',
      AdminApiKeyCreateResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `certificates`.
final class AdminOrganizationCertificatesResource {
  AdminOrganizationCertificatesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/certificates/{certificate_id}`.
  Future<AdminDeleteCertificateResponse> delete(
    String certificateId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/certificates/${adminPathId(certificateId, 'certificateId')}',
      AdminDeleteCertificateResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/certificates`.
  Future<AdminListCertificatesResponse> list({
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/certificates',
      AdminListCertificatesResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/certificates/{certificate_id}`.
  Future<AdminCertificate> retrieve(
    String certificateId, {
    List<String>? include,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _validateReportGrouping(include, const {'content'});
    return _http.json(
      'GET',
      '/organization/certificates/${adminPathId(certificateId, 'certificateId')}',
      AdminCertificate.fromJson,
      repeated: _reportFilters({'include[]': include}),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/certificates`.
  Future<AdminCertificate> create(
    AdminUploadCertificateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/certificates',
      AdminCertificate.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/certificates/activate`.
  Future<AdminOrganizationCertificateActivationResponse> activate(
    AdminToggleCertificatesRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/certificates/activate',
      AdminOrganizationCertificateActivationResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/certificates/deactivate`.
  Future<AdminOrganizationCertificateDeactivationResponse> deactivate(
    AdminToggleCertificatesRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/certificates/deactivate',
      AdminOrganizationCertificateDeactivationResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/certificates/{certificate_id}`.
  Future<AdminCertificate> update(
    String certificateId,
    AdminModifyCertificateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/certificates/${adminPathId(certificateId, 'certificateId')}',
      AdminCertificate.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `groups`.
final class AdminOrganizationGroupsResource {
  AdminOrganizationGroupsResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/groups/{group_id}`.
  Future<AdminGroupDeleted> delete(
    String groupId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/groups/${adminPathId(groupId, 'groupId')}',
      AdminGroupDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups`.
  Future<AdminGroupList> list({
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/groups',
      AdminGroupList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups/{group_id}`.
  Future<AdminGroupResponse> retrieve(
    String groupId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/groups/${adminPathId(groupId, 'groupId')}',
      AdminGroupResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/groups`.
  Future<AdminGroupResponse> create(
    AdminCreateGroupBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/groups',
      AdminGroupResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/groups/{group_id}`.
  Future<AdminGroupResourceWithSuccess> update(
    String groupId,
    AdminUpdateGroupBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/groups/${adminPathId(groupId, 'groupId')}',
      AdminGroupResourceWithSuccess.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `groupRoles`.
final class AdminOrganizationGroupRolesResource {
  AdminOrganizationGroupRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/groups/{group_id}/roles/{role_id}`.
  Future<AdminDeletedRoleAssignment> unassign(
    String groupId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminDeletedRoleAssignment.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups/{group_id}/roles`.
  Future<AdminAssignedRoleList> list(
    String groupId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/roles',
      AdminAssignedRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups/{group_id}/roles/{role_id}`.
  Future<AdminAssignedRoleDetails> retrieve(
    String groupId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminAssignedRoleDetails.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/groups/{group_id}/roles`.
  Future<AdminGroupRoleAssignment> assign(
    String groupId,
    AdminAssignOrganizationGroupRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/roles',
      AdminGroupRoleAssignment.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `groupUsers`.
final class AdminOrganizationGroupUsersResource {
  AdminOrganizationGroupUsersResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/groups/{group_id}/users/{user_id}`.
  Future<AdminGroupUserDeleted> remove(
    String groupId,
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/users/${adminPathId(userId, 'userId')}',
      AdminGroupUserDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups/{group_id}/users`.
  Future<AdminUserList> list(
    String groupId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/users',
      AdminUserList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/groups/{group_id}/users/{user_id}`.
  Future<AdminGroupMemberUser> retrieve(
    String groupId,
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/users/${adminPathId(userId, 'userId')}',
      AdminGroupMemberUser.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/groups/{group_id}/users`.
  Future<AdminGroupUserAssignment> add(
    String groupId,
    AdminCreateGroupUserBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/groups/${adminPathId(groupId, 'groupId')}/users',
      AdminGroupUserAssignment.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `invites`.
final class AdminOrganizationInvitesResource {
  AdminOrganizationInvitesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/invites/{invite_id}`.
  Future<AdminInviteDeleteResponse> delete(
    String inviteId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/invites/${adminPathId(inviteId, 'inviteId')}',
      AdminInviteDeleteResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/invites`.
  Future<AdminInviteListResponse> list({
    int? limit,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    return _http.json(
      'GET',
      '/organization/invites',
      AdminInviteListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/invites/{invite_id}`.
  Future<AdminInvite> retrieve(
    String inviteId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/invites/${adminPathId(inviteId, 'inviteId')}',
      AdminInvite.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/invites`.
  Future<AdminInvite> create(
    AdminInviteRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/invites',
      AdminInvite.fromJson,
      body: request.toJson(),
      allowCreated: true,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.groups`.
final class AdminProjectGroupsResource {
  AdminProjectGroupsResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/projects/{project_id}/groups/{group_id}`.
  Future<AdminProjectGroupDeleted> remove(
    String projectId,
    String groupId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}',
      AdminProjectGroupDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/groups`.
  Future<AdminProjectGroupList> list(
    String projectId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 100);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/groups',
      AdminProjectGroupList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/groups/{group_id}`.
  Future<AdminProjectGroup> retrieve(
    String projectId,
    String groupId, {
    String? groupType,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    if (groupType != null &&
        !const ['group', 'tenant_group'].contains(groupType)) {
      throw const FormatException('Invalid groupType');
    }
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}',
      AdminProjectGroup.fromJson,
      query: {
        if (groupType != null)
          'group_type': adminQueryString(groupType, 'groupType'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/groups`.
  Future<AdminProjectGroup> add(
    String projectId,
    AdminInviteProjectGroupBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/groups',
      AdminProjectGroup.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.modelPermissions`.
final class AdminProjectModelPermissionsResource {
  AdminProjectModelPermissionsResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/projects/{project_id}/model_permissions`.
  Future<AdminProjectModelPermissionsDeleteResponse> delete(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/model_permissions',
      AdminProjectModelPermissionsDeleteResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/model_permissions`.
  Future<AdminProjectModelPermissions> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/model_permissions',
      AdminProjectModelPermissions.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/model_permissions`.
  Future<AdminProjectModelPermissions> update(
    String projectId,
    AdminProjectModelPermissionsUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/model_permissions',
      AdminProjectModelPermissions.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.serviceAccounts`.
final class AdminProjectServiceAccountsResource {
  AdminProjectServiceAccountsResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/projects/{project_id}/service_accounts/{service_account_id}`.
  Future<AdminProjectServiceAccountDeleteResponse> delete(
    String projectId,
    String serviceAccountId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/service_accounts/${adminPathId(serviceAccountId, 'serviceAccountId')}',
      AdminProjectServiceAccountDeleteResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/service_accounts`.
  Future<AdminProjectServiceAccountListResponse> list(
    String projectId, {
    int? limit,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/service_accounts',
      AdminProjectServiceAccountListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/service_accounts/{service_account_id}`.
  Future<AdminProjectServiceAccount> retrieve(
    String projectId,
    String serviceAccountId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/service_accounts/${adminPathId(serviceAccountId, 'serviceAccountId')}',
      AdminProjectServiceAccount.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/service_accounts`.
  Future<AdminProjectServiceAccountCreateResponse> create(
    String projectId,
    AdminProjectServiceAccountCreateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/service_accounts',
      AdminProjectServiceAccountCreateResponse.fromJson,
      body: request.toJson(),
      allowCreated: true,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/service_accounts/{service_account_id}`.
  Future<AdminProjectServiceAccount> update(
    String projectId,
    String serviceAccountId,
    AdminUpdateProjectServiceAccountBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/service_accounts/${adminPathId(serviceAccountId, 'serviceAccountId')}',
      AdminProjectServiceAccount.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.spendLimit`.
final class AdminProjectSpendLimitResource {
  AdminProjectSpendLimitResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/projects/{project_id}/spend_limit`.
  Future<AdminProjectSpendLimitDeleted> delete(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/spend_limit',
      AdminProjectSpendLimitDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/spend_limit`.
  Future<AdminProjectSpendLimit> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/spend_limit',
      AdminProjectSpendLimit.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/spend_limit`.
  Future<AdminProjectSpendLimit> update(
    String projectId,
    AdminUpdateProjectSpendLimitBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/spend_limit',
      AdminProjectSpendLimit.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.users`.
final class AdminProjectUsersResource {
  AdminProjectUsersResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/projects/{project_id}/users/{user_id}`.
  Future<AdminProjectUserDeleteResponse> delete(
    String projectId,
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}',
      AdminProjectUserDeleteResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/users`.
  Future<AdminProjectUserListResponse> list(
    String projectId, {
    int? limit,
    String? after,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/users',
      AdminProjectUserListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/projects/{project_id}/users/{user_id}`.
  Future<AdminProjectUser> retrieve(
    String projectId,
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}',
      AdminProjectUser.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/users`.
  Future<AdminProjectUser> create(
    String projectId,
    AdminProjectUserCreateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/users',
      AdminProjectUser.fromJson,
      body: request.toJson(),
      allowCreated: true,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/users/{user_id}`.
  Future<AdminProjectUser> update(
    String projectId,
    String userId,
    AdminProjectUserUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}',
      AdminProjectUser.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `roles`.
final class AdminOrganizationRolesResource {
  AdminOrganizationRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/roles/{role_id}`.
  Future<AdminRoleDeleted> delete(
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/roles/${adminPathId(roleId, 'roleId')}',
      AdminRoleDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/roles`.
  Future<AdminRoleList> list({
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/roles',
      AdminRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/roles/{role_id}`.
  Future<AdminRole> retrieve(
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/roles/${adminPathId(roleId, 'roleId')}',
      AdminRole.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/roles`.
  Future<AdminRole> create(
    AdminCreateOrganizationRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/roles',
      AdminRole.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/roles/{role_id}`.
  Future<AdminRole> update(
    String roleId,
    AdminUpdateOrganizationRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/roles/${adminPathId(roleId, 'roleId')}',
      AdminRole.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `spendLimit`.
final class AdminOrganizationSpendLimitResource {
  AdminOrganizationSpendLimitResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/spend_limit`.
  Future<AdminOrganizationSpendLimitDeleted> delete({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/spend_limit',
      AdminOrganizationSpendLimitDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/spend_limit`.
  Future<AdminOrganizationSpendLimit> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/spend_limit',
      AdminOrganizationSpendLimit.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/spend_limit`.
  Future<AdminOrganizationSpendLimit> update(
    AdminUpdateOrganizationSpendLimitBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/spend_limit',
      AdminOrganizationSpendLimit.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `users`.
final class AdminOrganizationUsersResource {
  AdminOrganizationUsersResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/users/{user_id}`.
  Future<AdminUserDeleteResponse> delete(
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/users/${adminPathId(userId, 'userId')}',
      AdminUserDeleteResponse.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/users`.
  Future<AdminUserListResponse> list({
    int? limit,
    String? after,
    List<String>? emails,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    return _http.json(
      'GET',
      '/organization/users',
      AdminUserListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
      },
      repeated: _reportFilters({'emails[]': emails}),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/users/{user_id}`.
  Future<AdminUser> retrieve(
    String userId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/users/${adminPathId(userId, 'userId')}',
      AdminUser.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/users/{user_id}`.
  Future<AdminUser> update(
    String userId,
    AdminUserRoleUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/users/${adminPathId(userId, 'userId')}',
      AdminUser.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `userRoles`.
final class AdminOrganizationUserRolesResource {
  AdminOrganizationUserRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/users/{user_id}/roles/{role_id}`.
  Future<AdminDeletedRoleAssignment> unassign(
    String userId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/users/${adminPathId(userId, 'userId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminDeletedRoleAssignment.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/users/{user_id}/roles`.
  Future<AdminAssignedRoleList> list(
    String userId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/users/${adminPathId(userId, 'userId')}/roles',
      AdminAssignedRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/users/{user_id}/roles/{role_id}`.
  Future<AdminAssignedRoleDetails> retrieve(
    String userId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/users/${adminPathId(userId, 'userId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminAssignedRoleDetails.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/users/{user_id}/roles`.
  Future<AdminUserRoleAssignment> assign(
    String userId,
    AdminAssignOrganizationGroupRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/users/${adminPathId(userId, 'userId')}/roles',
      AdminUserRoleAssignment.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `webhookEndpoints`.
final class AdminOrganizationWebhookEndpointsResource {
  AdminOrganizationWebhookEndpointsResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /organization/webhook_endpoints/{webhook_endpoint_id}`.
  Future<AdminOrganizationDeletedWebhookEndpoint> delete(
    String webhookEndpointId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/organization/webhook_endpoints/${adminPathId(webhookEndpointId, 'webhookEndpointId')}',
      AdminOrganizationDeletedWebhookEndpoint.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/webhook_endpoints`.
  Future<AdminOrganizationWebhookEndpointList> list({
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/webhook_endpoints',
      AdminOrganizationWebhookEndpointList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/webhook_endpoints/{webhook_endpoint_id}`.
  Future<AdminOrganizationWebhookEndpoint> retrieve(
    String webhookEndpointId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/webhook_endpoints/${adminPathId(webhookEndpointId, 'webhookEndpointId')}',
      AdminOrganizationWebhookEndpoint.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /organization/webhook_event_types`.
  Future<AdminOrganizationWebhookEventTypeList> listEventTypes({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/webhook_event_types',
      AdminOrganizationWebhookEventTypeList.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/webhook_endpoints`.
  Future<AdminOrganizationWebhookEndpointWithSecret> create(
    AdminOrganizationCreateEndpointBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/webhook_endpoints',
      AdminOrganizationWebhookEndpointWithSecret.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/webhook_endpoints/{webhook_endpoint_id}`.
  Future<AdminOrganizationWebhookEndpoint> update(
    String webhookEndpointId, {
    AdminOrganizationUpdateEndpointBody? request,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/webhook_endpoints/${adminPathId(webhookEndpointId, 'webhookEndpointId')}',
      AdminOrganizationWebhookEndpoint.fromJson,
      body: request?.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/webhook_endpoints/{webhook_endpoint_id}/rotate_secret`.
  Future<AdminOrganizationWebhookEndpointWithSecret> rotateSecret(
    String webhookEndpointId, {
    AdminOrganizationRotateSecretBody? request,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/webhook_endpoints/${adminPathId(webhookEndpointId, 'webhookEndpointId')}/rotate_secret',
      AdminOrganizationWebhookEndpointWithSecret.fromJson,
      body: request?.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/webhook_endpoints/{webhook_endpoint_id}/test`.
  Future<AdminOrganizationWebhookEndpointTestResult> test(
    String webhookEndpointId,
    AdminOrganizationTestEndpointBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/webhook_endpoints/${adminPathId(webhookEndpointId, 'webhookEndpointId')}/test',
      AdminOrganizationWebhookEndpointTestResult.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.groupRoles`.
final class AdminProjectGroupRolesResource {
  AdminProjectGroupRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /projects/{project_id}/groups/{group_id}/roles/{role_id}`.
  Future<AdminDeletedRoleAssignment> unassign(
    String projectId,
    String groupId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminDeletedRoleAssignment.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/groups/{group_id}/roles`.
  Future<AdminAssignedRoleList> list(
    String projectId,
    String groupId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}/roles',
      AdminAssignedRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/groups/{group_id}/roles/{role_id}`.
  Future<AdminAssignedRoleDetails> retrieve(
    String projectId,
    String groupId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminAssignedRoleDetails.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /projects/{project_id}/groups/{group_id}/roles`.
  Future<AdminGroupRoleAssignment> assign(
    String projectId,
    String groupId,
    AdminAssignOrganizationGroupRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/projects/${adminPathId(projectId, 'projectId')}/groups/${adminPathId(groupId, 'groupId')}/roles',
      AdminGroupRoleAssignment.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.roles`.
final class AdminProjectRolesResource {
  AdminProjectRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /projects/{project_id}/roles/{role_id}`.
  Future<AdminRoleDeleted> delete(
    String projectId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/projects/${adminPathId(projectId, 'projectId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminRoleDeleted.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/roles`.
  Future<AdminRoleList> list(
    String projectId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/roles',
      AdminRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/roles/{role_id}`.
  Future<AdminRole> retrieve(
    String projectId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminRole.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /projects/{project_id}/roles`.
  Future<AdminRole> create(
    String projectId,
    AdminCreateOrganizationRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/projects/${adminPathId(projectId, 'projectId')}/roles',
      AdminRole.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /projects/{project_id}/roles/{role_id}`.
  Future<AdminRole> update(
    String projectId,
    String roleId,
    AdminUpdateOrganizationRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/projects/${adminPathId(projectId, 'projectId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminRole.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.userRoles`.
final class AdminProjectUserRolesResource {
  AdminProjectUserRolesResource._(this._http);
  final AdminHttp _http;

  /// `DELETE /projects/{project_id}/users/{user_id}/roles/{role_id}`.
  Future<AdminDeletedRoleAssignment> unassign(
    String projectId,
    String userId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'DELETE',
      '/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminDeletedRoleAssignment.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/users/{user_id}/roles`.
  Future<AdminAssignedRoleList> list(
    String projectId,
    String userId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 0, 1000);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}/roles',
      AdminAssignedRoleList.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `GET /projects/{project_id}/users/{user_id}/roles/{role_id}`.
  Future<AdminAssignedRoleDetails> retrieve(
    String projectId,
    String userId,
    String roleId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}/roles/${adminPathId(roleId, 'roleId')}',
      AdminAssignedRoleDetails.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /projects/{project_id}/users/{user_id}/roles`.
  Future<AdminUserRoleAssignment> assign(
    String projectId,
    String userId,
    AdminAssignOrganizationGroupRoleBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/projects/${adminPathId(projectId, 'projectId')}/users/${adminPathId(userId, 'userId')}/roles',
      AdminUserRoleAssignment.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `apiKeyExpiryPolicy`.
final class AdminOrganizationApiKeyExpiryPolicyResource {
  AdminOrganizationApiKeyExpiryPolicyResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/api_key_expiry_policy`.
  Future<AdminOrganizationApiKeyExpiryPolicy> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/api_key_expiry_policy',
      AdminOrganizationApiKeyExpiryPolicy.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `auditLogs`.
final class AdminOrganizationAuditLogsResource {
  AdminOrganizationAuditLogsResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/audit_logs`.
  Future<AdminListAuditLogsResponse> list({
    int? effectiveAtGt,
    int? effectiveAtGte,
    int? effectiveAtLt,
    int? effectiveAtLte,
    List<String>? projectIds,
    List<String>? eventTypes,
    List<String>? actorIds,
    List<String>? actorEmails,
    List<String>? resourceIds,
    bool? tenantOnly,
    int? limit,
    String? after,
    String? before,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    if (eventTypes != null &&
        eventTypes.any((event) => !_auditTypes.contains(event))) {
      throw const FormatException('Unknown audit log event type');
    }
    return _http.json(
      'GET',
      '/organization/audit_logs',
      AdminListAuditLogsResponse.fromJson,
      query: {
        if (effectiveAtGt != null) 'effective_at[gt]': '$effectiveAtGt',
        if (effectiveAtGte != null) 'effective_at[gte]': '$effectiveAtGte',
        if (effectiveAtLt != null) 'effective_at[lt]': '$effectiveAtLt',
        if (effectiveAtLte != null) 'effective_at[lte]': '$effectiveAtLte',
        if (tenantOnly != null) 'tenant_only': '$tenantOnly',
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (before != null) 'before': adminQueryString(before, 'before'),
      },
      repeated: _reportFilters({
        'project_ids[]': projectIds,
        'event_types[]': eventTypes,
        'actor_ids[]': actorIds,
        'actor_emails[]': actorEmails,
        'resource_ids[]': resourceIds,
      }),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `dataRetention`.
final class AdminOrganizationDataRetentionResource {
  AdminOrganizationDataRetentionResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/data_retention`.
  Future<AdminOrganizationDataRetention> retrieve({
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/data_retention',
      AdminOrganizationDataRetention.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/data_retention`.
  Future<AdminOrganizationDataRetention> update(
    AdminUpdateOrganizationDataRetentionBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/data_retention',
      AdminOrganizationDataRetention.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.apiKeyExpiryPolicy`.
final class AdminProjectApiKeyExpiryPolicyResource {
  AdminProjectApiKeyExpiryPolicyResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/projects/{project_id}/api_key_expiry_policy`.
  Future<AdminProjectApiKeyExpiryPolicy> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/api_key_expiry_policy',
      AdminProjectApiKeyExpiryPolicy.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.certificates`.
final class AdminProjectCertificatesResource {
  AdminProjectCertificatesResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/projects/{project_id}/certificates`.
  Future<AdminListProjectCertificatesResponse> list(
    String projectId, {
    int? limit,
    String? after,
    AdminListOrder? order,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    _limit(limit, 1, 100);
    _knownOrder(order);
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/certificates',
      AdminListProjectCertificatesResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (order != null) 'order': order.value,
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/certificates/activate`.
  Future<AdminOrganizationProjectCertificateActivationResponse> activate(
    String projectId,
    AdminToggleCertificatesRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/certificates/activate',
      AdminOrganizationProjectCertificateActivationResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/certificates/deactivate`.
  Future<AdminOrganizationProjectCertificateDeactivationResponse> deactivate(
    String projectId,
    AdminToggleCertificatesRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/certificates/deactivate',
      AdminOrganizationProjectCertificateDeactivationResponse.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.dataRetention`.
final class AdminProjectDataRetentionResource {
  AdminProjectDataRetentionResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/projects/{project_id}/data_retention`.
  Future<AdminProjectDataRetention> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/data_retention',
      AdminProjectDataRetention.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/data_retention`.
  Future<AdminProjectDataRetention> update(
    String projectId,
    AdminUpdateProjectDataRetentionBody request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/data_retention',
      AdminProjectDataRetention.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.hostedToolPermissions`.
final class AdminProjectHostedToolPermissionsResource {
  AdminProjectHostedToolPermissionsResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/projects/{project_id}/hosted_tool_permissions`.
  Future<AdminProjectHostedToolPermissions> retrieve(
    String projectId, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/hosted_tool_permissions',
      AdminProjectHostedToolPermissions.fromJson,
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/hosted_tool_permissions`.
  Future<AdminProjectHostedToolPermissions> update(
    String projectId,
    AdminProjectHostedToolPermissionsUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/hosted_tool_permissions',
      AdminProjectHostedToolPermissions.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

/// Admin operations for `projects.rateLimits`.
final class AdminProjectRateLimitsResource {
  AdminProjectRateLimitsResource._(this._http);
  final AdminHttp _http;

  /// `GET /organization/projects/{project_id}/rate_limits`.
  Future<AdminProjectRateLimitListResponse> list(
    String projectId, {
    int? limit,
    String? after,
    String? before,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();
    if (limit != null && limit < 1) {
      throw const FormatException('Invalid limit');
    }
    return _http.json(
      'GET',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/rate_limits',
      AdminProjectRateLimitListResponse.fromJson,
      query: {
        if (limit != null) 'limit': '$limit',
        if (after != null) 'after': adminQueryString(after, 'after'),
        if (before != null) 'before': adminQueryString(before, 'before'),
      },
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }

  /// `POST /organization/projects/{project_id}/rate_limits/{rate_limit_id}`.
  Future<AdminProjectRateLimit> update(
    String projectId,
    String rateLimitId,
    AdminProjectRateLimitUpdateRequest request, {
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
  }) {
    _http.ensureOpen();

    return _http.json(
      'POST',
      '/organization/projects/${adminPathId(projectId, 'projectId')}/rate_limits/${adminPathId(rateLimitId, 'rateLimitId')}',
      AdminProjectRateLimit.fromJson,
      body: request.toJson(),
      additionalHeaders: additionalHeaders,
      abortTrigger: abortTrigger,
    );
  }
}

// AuditLogEventType is closed for queries. Returned event names stay open.
const _auditTypes = {
  'api_key.created',
  'api_key.updated',
  'api_key.deleted',
  'certificate.created',
  'certificate.updated',
  'certificate.deleted',
  'certificates.activated',
  'certificates.deactivated',
  'checkpoint.permission.created',
  'checkpoint.permission.deleted',
  'external_key.registered',
  'external_key.removed',
  'external_storage.registered',
  'external_storage.removed',
  'group.created',
  'group.updated',
  'group.deleted',
  'invite.sent',
  'invite.accepted',
  'invite.deleted',
  'ip_allowlist.created',
  'ip_allowlist.updated',
  'ip_allowlist.deleted',
  'ip_allowlist.config.activated',
  'ip_allowlist.config.deactivated',
  'login.succeeded',
  'login.failed',
  'logout.succeeded',
  'logout.failed',
  'organization.updated',
  'project.created',
  'project.updated',
  'project.archived',
  'project.deleted',
  'rate_limit.updated',
  'rate_limit.deleted',
  'resource.deleted',
  'tunnel.created',
  'tunnel.updated',
  'tunnel.deleted',
  'workload_identity_provider.created',
  'workload_identity_provider.updated',
  'workload_identity_provider.deleted',
  'workload_identity_provider_mapping.created',
  'workload_identity_provider_mapping.updated',
  'workload_identity_provider_mapping.deleted',
  'role.created',
  'role.updated',
  'role.deleted',
  'role.assignment.created',
  'role.assignment.deleted',
  'role.bound_to_resource',
  'role.unbound_from_resource',
  'scim.enabled',
  'scim.disabled',
  'service_account.created',
  'service_account.updated',
  'service_account.deleted',
  'user.added',
  'user.updated',
  'user.deleted',
  'tenant.metadata.updated',
  'tenant.microsoft_entra_mapping.upserted',
  'tenant.microsoft_entra_mapping.deleted',
  'tenant.workload_identity.provider.created',
  'tenant.workload_identity.provider.updated',
  'tenant.workload_identity.provider.archived',
  'tenant.workload_identity.mapping.created',
  'tenant.workload_identity.mapping.updated',
  'tenant.workload_identity.mapping.archived',
  'tenant.workload_identity.binding.created',
  'tenant.workload_identity.principal.provisioned',
  'tenant.workload_identity.access_token.issued',
  'tenant.admin_api_key.created',
  'tenant.admin_api_key.updated',
  'tenant.admin_api_key.deleted',
  'tenant.project_api_key.created',
  'tenant.trusted_access.business_verification.started',
  'tenant.trusted_access.application.submitted',
  'tenant.chatgpt_access_token.revoked',
  'tenant.migration.completed',
  'tenant.sso.migrated',
  'tenant.domains.migrated',
  'tenant.sso_connection.created',
  'tenant.sso_connection.updated',
  'tenant.sso_connection.deleted',
  'tenant.sso_connection.setup.started',
  'tenant.policy.created',
  'tenant.policy.updated',
  'tenant.policy.deleted',
  'tenant.policy.attached',
  'tenant.policy.detached',
  'tenant.principal_authentication_policy.resolved',
  'tenant.scim.setup.started',
  'tenant.scim.deletion.requested',
  'tenant.scim.directory.created',
  'tenant.product_access_policy.updated',
  'tenant.resource_share_grant.created',
  'tenant.resource_share_grant.updated',
  'tenant.resource_share_grant.accepted',
  'tenant.resource_share_grant.declined',
  'tenant.resource_share_grant.revoked',
  'tenant.resource_share_grant.deleted',
  'tenant.service_account.updated',
  'tenant.service_account.deleted',
  'tenant.service_account.token.revoked',
  'tenant.billing.overage_limit.updated',
  'tenant.billing.alerts.updated',
  'tenant.billing.info.updated',
  'tenant.usage_limit.workspace.updated',
  'tenant.usage_limit.group.updated',
  'tenant.usage_limit.user.updated',
  'tenant.usage_limit.increase_request.updated',
  'tenant.usage_limit.increase_request.resolved',
  'tenant.group.created',
  'tenant.group.updated',
  'tenant.group.deleted',
  'tenant.group.member.added',
  'tenant.group.member.removed',
  'tenant.migration_rollout.status.updated',
  'tenant.migration_rollout.tier.updated',
  'tenant.role.metadata.updated',
  'tenant.custom_role.created',
  'tenant.custom_role.updated',
  'tenant.custom_role.deleted',
  'tenant.role_assignment.created',
  'tenant.role_assignment.deleted',
  'tenant.resource_role_assignment.created',
  'tenant.resource_role_assignment.deleted',
  'tenant.resource_access.updated',
  'tenant.resource_access.deleted',
  'tenant.ads_account.onboarding.redemption',
  'tenant.session_policy.created',
  'tenant.session_policy.updated',
  'tenant.session_policy.deleted',
  'tenant.session_revocation.started',
  'tenant.third_party_app_policy.updated',
  'tenant.user.added',
  'tenant.user.updated',
  'tenant.user.removed',
  'tenant.user.looked_up',
  'tenant.user.invited',
  'tenant.membership.revoked',
  'tenant.api_organization_invite.upserted',
  'tenant.api_organization_invite.deleted',
  'tenant.chatgpt_workspace_invite.upserted',
  'tenant.membership.accepted',
  'tenant.membership.declined',
  'tenant.workspace_invite_email_settings.updated',
};
