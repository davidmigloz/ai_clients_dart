import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart_admin.dart';
import 'package:test/test.dart';

void main() {
  void check(
    String method,
    String path,
    Future<Object> Function(AdminOrganizationResource) send, {
    required Map<String, dynamic> response,
    Map<String, dynamic>? body,
    Map<String, List<String>> query = const {},
    int status = 200,
  }) {
    test('$method $path', () async {
      var count = 0;
      final client = OpenAIAdminClient.withApiKey(
        'synthetic-admin',
        httpClient: MockClient((request) async {
          count++;
          expect(request.method, method);
          expect(request.url.path, '/v1$path');
          expect(request.url.queryParametersAll, query);
          expect(request.headers['authorization'], 'Bearer synthetic-admin');
          expect(request.followRedirects, isFalse);
          if (body == null) {
            expect(request.bodyBytes, isEmpty);
          } else {
            expect(jsonDecode(request.body), body);
          }
          return http.Response(
            jsonEncode(response),
            status,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.close);
      final result = await send(client.organization);
      expect(count, 1);
      expect(jsonDecode(jsonEncode(result)), response);
      expect(result.toString(), contains('REDACTED'));
    });
  }

  check(
    'DELETE',
    '/organization/admin_api_keys/key_id',
    (org) => org.adminApiKeys.delete('key_id'),
    response: {
      'id': 'ok',
      'object': 'organization.admin_api_key.deleted',
      'deleted': false,
    },
  );
  check(
    'DELETE',
    '/organization/certificates/certificate_id',
    (org) => org.certificates.delete('certificate_id'),
    response: {'object': 'certificate.deleted', 'id': 'ok'},
  );
  check(
    'DELETE',
    '/organization/groups/group_id',
    (org) => org.groups.delete('group_id'),
    response: {'object': 'group.deleted', 'id': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/groups/group_id/roles/role_id',
    (org) => org.groupRoles.unassign('group_id', 'role_id'),
    response: {'object': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/groups/group_id/users/user_id',
    (org) => org.groupUsers.remove('group_id', 'user_id'),
    response: {'object': 'group.user.deleted', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/invites/invite_id',
    (org) => org.invites.delete('invite_id'),
    response: {
      'object': 'organization.invite.deleted',
      'id': 'ok',
      'deleted': false,
    },
  );
  check(
    'DELETE',
    '/organization/projects/project_id/groups/group_id',
    (org) => org.projects.groups.remove('project_id', 'group_id'),
    response: {'object': 'project.group.deleted', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/projects/project_id/model_permissions',
    (org) => org.projects.modelPermissions.delete('project_id'),
    response: {'object': 'project.model_permissions.deleted', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/projects/project_id/service_accounts/service_account_id',
    (org) =>
        org.projects.serviceAccounts.delete('project_id', 'service_account_id'),
    response: {
      'object': 'organization.project.service_account.deleted',
      'id': 'ok',
      'deleted': false,
    },
  );
  check(
    'DELETE',
    '/organization/projects/project_id/spend_limit',
    (org) => org.projects.spendLimit.delete('project_id'),
    response: {'object': 'project.spend_limit.deleted', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/projects/project_id/users/user_id',
    (org) => org.projects.users.delete('project_id', 'user_id'),
    response: {
      'object': 'organization.project.user.deleted',
      'id': 'ok',
      'deleted': false,
    },
  );
  check(
    'DELETE',
    '/organization/roles/role_id',
    (org) => org.roles.delete('role_id'),
    response: {'object': 'role.deleted', 'id': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/spend_limit',
    (org) => org.spendLimit.delete(),
    response: {'object': 'organization.spend_limit.deleted', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/users/user_id',
    (org) => org.users.delete('user_id'),
    response: {
      'object': 'organization.user.deleted',
      'id': 'ok',
      'deleted': false,
    },
  );
  check(
    'DELETE',
    '/organization/users/user_id/roles/role_id',
    (org) => org.userRoles.unassign('user_id', 'role_id'),
    response: {'object': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/organization/webhook_endpoints/webhook_endpoint_id',
    (org) => org.webhookEndpoints.delete('webhook_endpoint_id'),
    response: {
      'id': 'ok',
      'object': 'webhook_endpoint.deleted',
      'deleted': true,
    },
  );
  check(
    'DELETE',
    '/projects/project_id/groups/group_id/roles/role_id',
    (org) =>
        org.projects.groupRoles.unassign('project_id', 'group_id', 'role_id'),
    response: {'object': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/projects/project_id/roles/role_id',
    (org) => org.projects.roles.delete('project_id', 'role_id'),
    response: {'object': 'role.deleted', 'id': 'ok', 'deleted': false},
  );
  check(
    'DELETE',
    '/projects/project_id/users/user_id/roles/role_id',
    (org) =>
        org.projects.userRoles.unassign('project_id', 'user_id', 'role_id'),
    response: {'object': 'ok', 'deleted': false},
  );
  check(
    'GET',
    '/organization/admin_api_keys',
    (org) => org.adminApiKeys.list(
      after: 'cursor',
      order: AdminListOrder.asc,
      limit: 1,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'organization.admin_api_key',
          'redacted_value': 'ok',
          'created_at': 1,
          'expires_at': null,
          'id': 'ok',
          'owner': <String, dynamic>{},
        },
      ],
      'has_more': false,
    },
    query: {
      'after': ['cursor'],
      'order': ['asc'],
      'limit': ['1'],
    },
  );
  check(
    'GET',
    '/organization/admin_api_keys/key_id',
    (org) => org.adminApiKeys.retrieve('key_id'),
    response: {
      'object': 'organization.admin_api_key',
      'redacted_value': 'ok',
      'created_at': 1,
      'expires_at': null,
      'id': 'ok',
      'owner': <String, dynamic>{},
    },
  );
  check(
    'GET',
    '/organization/api_key_expiry_policy',
    (org) => org.apiKeyExpiryPolicy.retrieve(),
    response: {
      'object': 'organization.api_key_expiry_policy',
      'max_expiry_seconds': null,
    },
  );
  check(
    'GET',
    '/organization/audit_logs',
    (org) => org.auditLogs.list(
      effectiveAtGt: 1,
      effectiveAtGte: 1,
      effectiveAtLt: 1,
      effectiveAtLte: 1,
      projectIds: ['a', 'b'],
      eventTypes: ['api_key.created'],
      actorIds: ['a', 'b'],
      actorEmails: ['a', 'b'],
      resourceIds: ['a', 'b'],
      tenantOnly: false,
      limit: 1,
      after: 'cursor',
      before: 'cursor',
    ),
    response: {
      'object': 'list',
      'data': [
        {'id': 'ok', 'type': 'api_key.created', 'effective_at': 1},
      ],
      'has_more': false,
    },
    query: {
      'effective_at[gt]': ['1'],
      'effective_at[gte]': ['1'],
      'effective_at[lt]': ['1'],
      'effective_at[lte]': ['1'],
      'project_ids[]': ['a', 'b'],
      'event_types[]': ['api_key.created'],
      'actor_ids[]': ['a', 'b'],
      'actor_emails[]': ['a', 'b'],
      'resource_ids[]': ['a', 'b'],
      'tenant_only': ['false'],
      'limit': ['1'],
      'after': ['cursor'],
      'before': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/certificates',
    (org) => org.certificates.list(
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'organization.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
      'has_more': false,
      'first_id': null,
      'last_id': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/certificates/certificate_id',
    (org) => org.certificates.retrieve('certificate_id', include: ['content']),
    response: {
      'object': 'certificate',
      'id': 'ok',
      'name': null,
      'created_at': 1,
      'certificate_details': <String, dynamic>{},
    },
    query: {
      'include[]': ['content'],
    },
  );
  check(
    'GET',
    '/organization/data_retention',
    (org) => org.dataRetention.retrieve(),
    response: {
      'object': 'organization.data_retention',
      'type': 'zero_data_retention',
    },
  );
  check(
    'GET',
    '/organization/groups',
    (org) =>
        org.groups.list(limit: 1, after: 'cursor', order: AdminListOrder.asc),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'name': 'ok',
          'created_at': 1,
          'is_scim_managed': false,
          'group_type': 'group',
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/groups/group_id',
    (org) => org.groups.retrieve('group_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'created_at': 1,
      'is_scim_managed': false,
      'group_type': 'group',
    },
  );
  check(
    'GET',
    '/organization/groups/group_id/roles',
    (org) => org.groupRoles.list(
      'group_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'name': 'ok',
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
          'description': null,
          'created_at': null,
          'updated_at': null,
          'created_by': null,
          'created_by_user_obj': null,
          'metadata': null,
          'assignment_sources': null,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/groups/group_id/roles/role_id',
    (org) => org.groupRoles.retrieve('group_id', 'role_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
      'description': null,
      'created_at': null,
      'updated_at': null,
      'created_by': null,
      'created_by_user_obj': null,
      'metadata': null,
      'assignment_sources': null,
    },
  );
  check(
    'GET',
    '/organization/groups/group_id/users',
    (org) => org.groupUsers.list(
      'group_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {'id': 'ok', 'name': 'ok', 'email': null},
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/groups/group_id/users/user_id',
    (org) => org.groupUsers.retrieve('group_id', 'user_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'email': null,
      'picture': null,
      'is_service_account': null,
      'user_type': 'user',
    },
  );
  check(
    'GET',
    '/organization/invites',
    (org) => org.invites.list(limit: 1, after: 'cursor'),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'organization.invite',
          'id': 'ok',
          'email': 'ok',
          'role': 'owner',
          'status': 'accepted',
          'created_at': 1,
          'projects': [
            {'id': 'ok', 'role': 'member'},
          ],
        },
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/invites/invite_id',
    (org) => org.invites.retrieve('invite_id'),
    response: {
      'object': 'organization.invite',
      'id': 'ok',
      'email': 'ok',
      'role': 'owner',
      'status': 'accepted',
      'created_at': 1,
      'projects': [
        {'id': 'ok', 'role': 'member'},
      ],
    },
  );
  check(
    'GET',
    '/organization/projects',
    (org) =>
        org.projects.list(limit: 1, after: 'cursor', includeArchived: false),
    response: {
      'object': 'list',
      'data': [
        {'id': 'ok', 'object': 'organization.project', 'created_at': 1},
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'include_archived': ['false'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id',
    (org) => org.projects.retrieve('project_id'),
    response: {'id': 'ok', 'object': 'organization.project', 'created_at': 1},
  );
  check(
    'GET',
    '/organization/projects/project_id/api_key_expiry_policy',
    (org) => org.projects.apiKeyExpiryPolicy.retrieve('project_id'),
    response: {
      'object': 'project.api_key_expiry_policy',
      'max_expiry_seconds': null,
      'effective_max_expiry_seconds': null,
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/certificates',
    (org) => org.projects.certificates.list(
      'project_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'organization.project.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
      'has_more': false,
      'first_id': null,
      'last_id': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/data_retention',
    (org) => org.projects.dataRetention.retrieve('project_id'),
    response: {
      'object': 'project.data_retention',
      'type': 'organization_default',
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/groups',
    (org) => org.projects.groups.list(
      'project_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'project.group',
          'project_id': 'ok',
          'group_id': 'ok',
          'group_name': 'ok',
          'group_type': 'group',
          'created_at': 1,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/groups/group_id',
    (org) => org.projects.groups.retrieve(
      'project_id',
      'group_id',
      groupType: 'group',
    ),
    response: {
      'object': 'project.group',
      'project_id': 'ok',
      'group_id': 'ok',
      'group_name': 'ok',
      'group_type': 'group',
      'created_at': 1,
    },
    query: {
      'group_type': ['group'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/hosted_tool_permissions',
    (org) => org.projects.hostedToolPermissions.retrieve('project_id'),
    response: {
      'file_search': {'enabled': false},
      'web_search': {'enabled': false},
      'image_generation': {'enabled': false},
      'mcp': {'enabled': false},
      'code_interpreter': {'enabled': false},
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/model_permissions',
    (org) => org.projects.modelPermissions.retrieve('project_id'),
    response: {
      'object': 'project.model_permissions',
      'mode': 'allow_list',
      'model_ids': ['ok'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/rate_limits',
    (org) => org.projects.rateLimits.list(
      'project_id',
      limit: 1,
      after: 'cursor',
      before: 'cursor',
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'project.rate_limit',
          'id': 'ok',
          'model': 'ok',
          'max_requests_per_1_minute': 1,
          'max_tokens_per_1_minute': 1,
        },
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'before': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/service_accounts',
    (org) => org.projects.serviceAccounts.list(
      'project_id',
      limit: 1,
      after: 'cursor',
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'organization.project.service_account',
          'id': 'ok',
          'name': 'ok',
          'role': 'owner',
          'created_at': 1,
        },
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/service_accounts/service_account_id',
    (org) => org.projects.serviceAccounts.retrieve(
      'project_id',
      'service_account_id',
    ),
    response: {
      'object': 'organization.project.service_account',
      'id': 'ok',
      'name': 'ok',
      'role': 'owner',
      'created_at': 1,
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/spend_limit',
    (org) => org.projects.spendLimit.retrieve('project_id'),
    response: {
      'object': 'project.spend_limit',
      'threshold_amount': 1,
      'currency': 'ok',
      'interval': 'ok',
      'enforcement': {'status': 'ok'},
      'notification_channel': {
        'type': 'email',
        'recipients': ['ok'],
      },
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/users',
    (org) => org.projects.users.list('project_id', limit: 1, after: 'cursor'),
    response: {
      'object': 'ok',
      'data': [
        {
          'object': 'organization.project.user',
          'id': 'ok',
          'role': 'ok',
          'added_at': 1,
        },
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/projects/project_id/users/user_id',
    (org) => org.projects.users.retrieve('project_id', 'user_id'),
    response: {
      'object': 'organization.project.user',
      'id': 'ok',
      'role': 'ok',
      'added_at': 1,
    },
  );
  check(
    'GET',
    '/organization/roles',
    (org) =>
        org.roles.list(limit: 1, after: 'cursor', order: AdminListOrder.asc),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'role',
          'id': 'ok',
          'name': 'ok',
          'description': null,
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/roles/role_id',
    (org) => org.roles.retrieve('role_id'),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
  );
  check(
    'GET',
    '/organization/spend_limit',
    (org) => org.spendLimit.retrieve(),
    response: {
      'object': 'organization.spend_limit',
      'threshold_amount': 1,
      'currency': 'ok',
      'interval': 'ok',
      'enforcement': {'status': 'ok'},
      'notification_channel': {
        'type': 'email',
        'recipients': ['ok'],
      },
    },
  );
  check(
    'GET',
    '/organization/usage/audio_speeches',
    (org) => org.usage.audioSpeeches(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.audio_speeches.result',
              'characters': 1,
              'num_model_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/audio_transcriptions',
    (org) => org.usage.audioTranscriptions(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.audio_transcriptions.result',
              'seconds': 1,
              'num_model_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/code_interpreter_sessions',
    (org) => org.usage.codeInterpreterSessions(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.code_interpreter_sessions.result',
              'num_sessions': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/embeddings',
    (org) => org.usage.embeddings(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.embeddings.result',
              'input_tokens': 1,
              'num_model_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/file_search_calls',
    (org) => org.usage.fileSearchCalls(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      vectorStoreIds: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.file_searches.result',
              'num_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'vector_store_ids[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/images',
    (org) => org.usage.images(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      sources: ['image.generation'],
      sizes: ['256x256'],
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.images.result',
              'images': 1,
              'num_model_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'sources[]': ['image.generation'],
      'sizes[]': ['256x256'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/moderations',
    (org) => org.usage.moderations(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.moderations.result',
              'input_tokens': 1,
              'num_model_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/vector_stores',
    (org) => org.usage.vectorStores(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.vector_stores.result',
              'usage_bytes': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/usage/web_search_calls',
    (org) => org.usage.webSearchCalls(
      startTime: 1,
      endTime: 1,
      bucketWidth: '1m',
      projectIds: ['a', 'b'],
      userIds: ['a', 'b'],
      apiKeyIds: ['a', 'b'],
      models: ['a', 'b'],
      contextLevels: ['low'],
      groupBy: ['project_id'],
      limit: 1,
      page: 'cursor',
    ),
    response: {
      'object': 'page',
      'has_more': false,
      'next_page': null,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'results': [
            {
              'object': 'organization.usage.web_searches.result',
              'num_model_requests': 1,
              'num_requests': 1,
            },
          ],
        },
      ],
    },
    query: {
      'start_time': ['1'],
      'end_time': ['1'],
      'bucket_width': ['1m'],
      'project_ids[]': ['a', 'b'],
      'user_ids[]': ['a', 'b'],
      'api_key_ids[]': ['a', 'b'],
      'models[]': ['a', 'b'],
      'context_levels[]': ['low'],
      'group_by[]': ['project_id'],
      'limit': ['1'],
      'page': ['cursor'],
    },
  );
  check(
    'GET',
    '/organization/users',
    (org) => org.users.list(limit: 1, after: 'cursor', emails: ['a', 'b']),
    response: {
      'object': 'list',
      'data': [
        {'object': 'organization.user', 'id': 'ok', 'added_at': 1},
      ],
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'emails[]': ['a', 'b'],
    },
  );
  check(
    'GET',
    '/organization/users/user_id',
    (org) => org.users.retrieve('user_id'),
    response: {'object': 'organization.user', 'id': 'ok', 'added_at': 1},
  );
  check(
    'GET',
    '/organization/users/user_id/roles',
    (org) => org.userRoles.list(
      'user_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'name': 'ok',
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
          'description': null,
          'created_at': null,
          'updated_at': null,
          'created_by': null,
          'created_by_user_obj': null,
          'metadata': null,
          'assignment_sources': null,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/users/user_id/roles/role_id',
    (org) => org.userRoles.retrieve('user_id', 'role_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
      'description': null,
      'created_at': null,
      'updated_at': null,
      'created_by': null,
      'created_by_user_obj': null,
      'metadata': null,
      'assignment_sources': null,
    },
  );
  check(
    'GET',
    '/organization/webhook_endpoints',
    (org) => org.webhookEndpoints.list(
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'object': 'webhook_endpoint',
          'created_at': 1,
          'name': 'ok',
          'url': 'https://example.test/a',
          'event_types': ['ok'],
          'signing_secret_hint': null,
          'updated_at': null,
        },
      ],
      'first_id': null,
      'last_id': null,
      'has_more': false,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/organization/webhook_endpoints/webhook_endpoint_id',
    (org) => org.webhookEndpoints.retrieve('webhook_endpoint_id'),
    response: {
      'id': 'ok',
      'object': 'webhook_endpoint',
      'created_at': 1,
      'name': 'ok',
      'url': 'https://example.test/a',
      'event_types': ['ok'],
      'signing_secret_hint': null,
      'updated_at': null,
    },
  );
  check(
    'GET',
    '/organization/webhook_event_types',
    (org) => org.webhookEndpoints.listEventTypes(),
    response: {
      'object': 'list',
      'data': ['ok'],
    },
  );
  check(
    'GET',
    '/projects/project_id/groups/group_id/roles',
    (org) => org.projects.groupRoles.list(
      'project_id',
      'group_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'name': 'ok',
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
          'description': null,
          'created_at': null,
          'updated_at': null,
          'created_by': null,
          'created_by_user_obj': null,
          'metadata': null,
          'assignment_sources': null,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/projects/project_id/groups/group_id/roles/role_id',
    (org) =>
        org.projects.groupRoles.retrieve('project_id', 'group_id', 'role_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
      'description': null,
      'created_at': null,
      'updated_at': null,
      'created_by': null,
      'created_by_user_obj': null,
      'metadata': null,
      'assignment_sources': null,
    },
  );
  check(
    'GET',
    '/projects/project_id/roles',
    (org) => org.projects.roles.list(
      'project_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'object': 'role',
          'id': 'ok',
          'name': 'ok',
          'description': null,
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/projects/project_id/roles/role_id',
    (org) => org.projects.roles.retrieve('project_id', 'role_id'),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
  );
  check(
    'GET',
    '/projects/project_id/users/user_id/roles',
    (org) => org.projects.userRoles.list(
      'project_id',
      'user_id',
      limit: 1,
      after: 'cursor',
      order: AdminListOrder.asc,
    ),
    response: {
      'object': 'list',
      'data': [
        {
          'id': 'ok',
          'name': 'ok',
          'permissions': ['ok'],
          'resource_type': 'ok',
          'predefined_role': false,
          'description': null,
          'created_at': null,
          'updated_at': null,
          'created_by': null,
          'created_by_user_obj': null,
          'metadata': null,
          'assignment_sources': null,
        },
      ],
      'has_more': false,
      'next': null,
    },
    query: {
      'limit': ['1'],
      'after': ['cursor'],
      'order': ['asc'],
    },
  );
  check(
    'GET',
    '/projects/project_id/users/user_id/roles/role_id',
    (org) =>
        org.projects.userRoles.retrieve('project_id', 'user_id', 'role_id'),
    response: {
      'id': 'ok',
      'name': 'ok',
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
      'description': null,
      'created_at': null,
      'updated_at': null,
      'created_by': null,
      'created_by_user_obj': null,
      'metadata': null,
      'assignment_sources': null,
    },
  );
  check(
    'POST',
    '/organization/admin_api_keys',
    (org) => org.adminApiKeys.create(
      AdminApiKeyCreateRequest.fromJson(const {'name': 'ok'}).copyWith(),
    ),
    response: {
      'object': 'organization.admin_api_key',
      'redacted_value': 'ok',
      'created_at': 1,
      'expires_at': null,
      'id': 'ok',
      'owner': <String, dynamic>{},
      'value': 'ok',
    },
    body: {'name': 'ok'},
  );
  check(
    'POST',
    '/organization/certificates',
    (org) => org.certificates.create(
      AdminUploadCertificateRequest.fromJson(const {
        'certificate': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'certificate',
      'id': 'ok',
      'name': null,
      'created_at': 1,
      'certificate_details': <String, dynamic>{},
    },
    body: {'certificate': 'ok'},
  );
  check(
    'POST',
    '/organization/certificates/activate',
    (org) => org.certificates.activate(
      AdminToggleCertificatesRequest.fromJson(const {
        'certificate_ids': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'organization.certificate.activation',
      'data': [
        {
          'object': 'organization.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
    },
    body: {
      'certificate_ids': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/certificates/deactivate',
    (org) => org.certificates.deactivate(
      AdminToggleCertificatesRequest.fromJson(const {
        'certificate_ids': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'organization.certificate.deactivation',
      'data': [
        {
          'object': 'organization.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
    },
    body: {
      'certificate_ids': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/certificates/certificate_id',
    (org) => org.certificates.update(
      'certificate_id',
      AdminModifyCertificateRequest.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'certificate',
      'id': 'ok',
      'name': null,
      'created_at': 1,
      'certificate_details': <String, dynamic>{},
    },
    body: {},
  );
  check(
    'POST',
    '/organization/data_retention',
    (org) => org.dataRetention.update(
      AdminUpdateOrganizationDataRetentionBody.fromJson(const {
        'retention_type': 'zero_data_retention',
      }).copyWith(),
    ),
    response: {
      'object': 'organization.data_retention',
      'type': 'zero_data_retention',
    },
    body: {'retention_type': 'zero_data_retention'},
  );
  check(
    'POST',
    '/organization/groups',
    (org) => org.groups.create(
      AdminCreateGroupBody.fromJson(const {'name': 'ok'}).copyWith(),
    ),
    response: {
      'id': 'ok',
      'name': 'ok',
      'created_at': 1,
      'is_scim_managed': false,
      'group_type': 'group',
    },
    body: {'name': 'ok'},
  );
  check(
    'POST',
    '/organization/groups/group_id',
    (org) => org.groups.update(
      'group_id',
      AdminUpdateGroupBody.fromJson(const {'name': 'ok'}).copyWith(),
    ),
    response: {
      'id': 'ok',
      'name': 'ok',
      'created_at': 1,
      'is_scim_managed': false,
    },
    body: {'name': 'ok'},
  );
  check(
    'POST',
    '/organization/groups/group_id/roles',
    (org) => org.groupRoles.assign(
      'group_id',
      AdminAssignOrganizationGroupRoleBody.fromJson(const {
        'role_id': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'group.role',
      'group': {
        'object': 'group',
        'id': 'ok',
        'name': 'ok',
        'created_at': 1,
        'scim_managed': false,
      },
      'role': {
        'object': 'role',
        'id': 'ok',
        'name': 'ok',
        'description': null,
        'permissions': ['ok'],
        'resource_type': 'ok',
        'predefined_role': false,
      },
    },
    body: {'role_id': 'ok'},
  );
  check(
    'POST',
    '/organization/groups/group_id/users',
    (org) => org.groupUsers.add(
      'group_id',
      AdminCreateGroupUserBody.fromJson(const {'user_id': 'ok'}).copyWith(),
    ),
    response: {'object': 'group.user', 'user_id': 'ok', 'group_id': 'ok'},
    body: {'user_id': 'ok'},
  );
  check(
    'POST',
    '/organization/invites',
    (org) => org.invites.create(
      AdminInviteRequest.fromJson(const {
        'email': 'ok',
        'role': 'reader',
      }).copyWith(),
    ),
    response: {
      'object': 'organization.invite',
      'id': 'ok',
      'email': 'ok',
      'role': 'owner',
      'status': 'accepted',
      'created_at': 1,
      'projects': [
        {'id': 'ok', 'role': 'member'},
      ],
    },
    status: 201,
    body: {'email': 'ok', 'role': 'reader'},
  );
  check(
    'POST',
    '/organization/projects',
    (org) => org.projects.create(
      AdminProjectCreateRequest.fromJson(const {'name': 'ok'}).copyWith(),
    ),
    response: {'id': 'ok', 'object': 'organization.project', 'created_at': 1},
    status: 201,
    body: {'name': 'ok'},
  );
  check(
    'POST',
    '/organization/projects/project_id',
    (org) => org.projects.update(
      'project_id',
      AdminProjectUpdateRequest.fromJson(const {}).copyWith(),
    ),
    response: {'id': 'ok', 'object': 'organization.project', 'created_at': 1},
    body: {},
  );
  check(
    'POST',
    '/organization/projects/project_id/archive',
    (org) => org.projects.archive('project_id'),
    response: {'id': 'ok', 'object': 'organization.project', 'created_at': 1},
  );
  check(
    'POST',
    '/organization/projects/project_id/certificates/activate',
    (org) => org.projects.certificates.activate(
      'project_id',
      AdminToggleCertificatesRequest.fromJson(const {
        'certificate_ids': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'organization.project.certificate.activation',
      'data': [
        {
          'object': 'organization.project.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
    },
    body: {
      'certificate_ids': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/projects/project_id/certificates/deactivate',
    (org) => org.projects.certificates.deactivate(
      'project_id',
      AdminToggleCertificatesRequest.fromJson(const {
        'certificate_ids': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'organization.project.certificate.deactivation',
      'data': [
        {
          'object': 'organization.project.certificate',
          'id': 'ok',
          'name': null,
          'created_at': 1,
          'certificate_details': <String, dynamic>{},
          'active': false,
        },
      ],
    },
    body: {
      'certificate_ids': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/projects/project_id/data_retention',
    (org) => org.projects.dataRetention.update(
      'project_id',
      AdminUpdateProjectDataRetentionBody.fromJson(const {
        'retention_type': 'organization_default',
      }).copyWith(),
    ),
    response: {
      'object': 'project.data_retention',
      'type': 'organization_default',
    },
    body: {'retention_type': 'organization_default'},
  );
  check(
    'POST',
    '/organization/projects/project_id/groups',
    (org) => org.projects.groups.add(
      'project_id',
      AdminInviteProjectGroupBody.fromJson(const {
        'group_id': 'ok',
        'role': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'project.group',
      'project_id': 'ok',
      'group_id': 'ok',
      'group_name': 'ok',
      'group_type': 'group',
      'created_at': 1,
    },
    body: {'group_id': 'ok', 'role': 'ok'},
  );
  check(
    'POST',
    '/organization/projects/project_id/hosted_tool_permissions',
    (org) => org.projects.hostedToolPermissions.update(
      'project_id',
      AdminProjectHostedToolPermissionsUpdateRequest.fromJson(
        const {},
      ).copyWith(),
    ),
    response: {
      'file_search': {'enabled': false},
      'web_search': {'enabled': false},
      'image_generation': {'enabled': false},
      'mcp': {'enabled': false},
      'code_interpreter': {'enabled': false},
    },
    body: {},
  );
  check(
    'POST',
    '/organization/projects/project_id/model_permissions',
    (org) => org.projects.modelPermissions.update(
      'project_id',
      AdminProjectModelPermissionsUpdateRequest.fromJson(const {
        'mode': 'allow_list',
        'model_ids': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'project.model_permissions',
      'mode': 'allow_list',
      'model_ids': ['ok'],
    },
    body: {
      'mode': 'allow_list',
      'model_ids': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/projects/project_id/rate_limits/rate_limit_id',
    (org) => org.projects.rateLimits.update(
      'project_id',
      'rate_limit_id',
      AdminProjectRateLimitUpdateRequest.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'project.rate_limit',
      'id': 'ok',
      'model': 'ok',
      'max_requests_per_1_minute': 1,
      'max_tokens_per_1_minute': 1,
    },
    body: {},
  );
  check(
    'POST',
    '/organization/projects/project_id/service_accounts',
    (org) => org.projects.serviceAccounts.create(
      'project_id',
      AdminProjectServiceAccountCreateRequest.fromJson(const {
        'name': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'organization.project.service_account',
      'id': 'ok',
      'name': 'ok',
      'role': 'member',
      'created_at': 1,
      'api_key': null,
    },
    status: 201,
    body: {'name': 'ok'},
  );
  check(
    'POST',
    '/organization/projects/project_id/service_accounts/service_account_id',
    (org) => org.projects.serviceAccounts.update(
      'project_id',
      'service_account_id',
      AdminUpdateProjectServiceAccountBody.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'organization.project.service_account',
      'id': 'ok',
      'name': 'ok',
      'role': 'owner',
      'created_at': 1,
    },
    body: {},
  );
  check(
    'POST',
    '/organization/projects/project_id/spend_limit',
    (org) => org.projects.spendLimit.update(
      'project_id',
      AdminUpdateProjectSpendLimitBody.fromJson(const {
        'threshold_amount': 1,
        'currency': 'USD',
        'interval': 'month',
      }).copyWith(),
    ),
    response: {
      'object': 'project.spend_limit',
      'threshold_amount': 1,
      'currency': 'ok',
      'interval': 'ok',
      'enforcement': {'status': 'ok'},
      'notification_channel': {
        'type': 'email',
        'recipients': ['ok'],
      },
    },
    body: {'threshold_amount': 1, 'currency': 'USD', 'interval': 'month'},
  );
  check(
    'POST',
    '/organization/projects/project_id/users',
    (org) => org.projects.users.create(
      'project_id',
      AdminProjectUserCreateRequest.fromJson(const {
        'role': 'member',
        'user_id': 'user',
      }).copyWith(),
    ),
    response: {
      'object': 'organization.project.user',
      'id': 'ok',
      'role': 'ok',
      'added_at': 1,
    },
    status: 201,
    body: {'role': 'member', 'user_id': 'user'},
  );
  check(
    'POST',
    '/organization/projects/project_id/users/user_id',
    (org) => org.projects.users.update(
      'project_id',
      'user_id',
      AdminProjectUserUpdateRequest.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'organization.project.user',
      'id': 'ok',
      'role': 'ok',
      'added_at': 1,
    },
    body: {},
  );
  check(
    'POST',
    '/organization/roles',
    (org) => org.roles.create(
      AdminCreateOrganizationRoleBody.fromJson(const {
        'role_name': 'ok',
        'permissions': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
    body: {
      'role_name': 'ok',
      'permissions': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/roles/role_id',
    (org) => org.roles.update(
      'role_id',
      AdminUpdateOrganizationRoleBody.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
    body: {},
  );
  check(
    'POST',
    '/organization/spend_limit',
    (org) => org.spendLimit.update(
      AdminUpdateOrganizationSpendLimitBody.fromJson(const {
        'threshold_amount': 1,
        'currency': 'USD',
        'interval': 'month',
      }).copyWith(),
    ),
    response: {
      'object': 'organization.spend_limit',
      'threshold_amount': 1,
      'currency': 'ok',
      'interval': 'ok',
      'enforcement': {'status': 'ok'},
      'notification_channel': {
        'type': 'email',
        'recipients': ['ok'],
      },
    },
    body: {'threshold_amount': 1, 'currency': 'USD', 'interval': 'month'},
  );
  check(
    'POST',
    '/organization/users/user_id',
    (org) => org.users.update(
      'user_id',
      AdminUserRoleUpdateRequest.fromJson(const {}).copyWith(),
    ),
    response: {'object': 'organization.user', 'id': 'ok', 'added_at': 1},
    body: {},
  );
  check(
    'POST',
    '/organization/users/user_id/roles',
    (org) => org.userRoles.assign(
      'user_id',
      AdminAssignOrganizationGroupRoleBody.fromJson(const {
        'role_id': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'user.role',
      'user': {'object': 'organization.user', 'id': 'ok', 'added_at': 1},
      'role': {
        'object': 'role',
        'id': 'ok',
        'name': 'ok',
        'description': null,
        'permissions': ['ok'],
        'resource_type': 'ok',
        'predefined_role': false,
      },
    },
    body: {'role_id': 'ok'},
  );
  check(
    'POST',
    '/organization/webhook_endpoints',
    (org) => org.webhookEndpoints.create(
      AdminOrganizationCreateEndpointBody.fromJson(const {
        'name': 'ok',
        'url': 'https://example.test/a',
        'event_types': ['ok'],
      }).copyWith(),
    ),
    response: {
      'id': 'ok',
      'object': 'webhook_endpoint',
      'created_at': 1,
      'name': 'ok',
      'url': 'https://example.test/a',
      'event_types': ['ok'],
      'signing_secret_hint': null,
      'updated_at': null,
      'signing_secret': 'ok',
    },
    body: {
      'name': 'ok',
      'url': 'https://example.test/a',
      'event_types': ['ok'],
    },
  );
  check(
    'POST',
    '/organization/webhook_endpoints/webhook_endpoint_id',
    (org) => org.webhookEndpoints.update(
      'webhook_endpoint_id',
      request: AdminOrganizationUpdateEndpointBody.fromJson(
        const {},
      ).copyWith(),
    ),
    response: {
      'id': 'ok',
      'object': 'webhook_endpoint',
      'created_at': 1,
      'name': 'ok',
      'url': 'https://example.test/a',
      'event_types': ['ok'],
      'signing_secret_hint': null,
      'updated_at': null,
    },
    body: {},
  );
  check(
    'POST',
    '/organization/webhook_endpoints/webhook_endpoint_id/rotate_secret',
    (org) => org.webhookEndpoints.rotateSecret(
      'webhook_endpoint_id',
      request: AdminOrganizationRotateSecretBody.fromJson(const {}).copyWith(),
    ),
    response: {
      'id': 'ok',
      'object': 'webhook_endpoint',
      'created_at': 1,
      'name': 'ok',
      'url': 'https://example.test/a',
      'event_types': ['ok'],
      'signing_secret_hint': null,
      'updated_at': null,
      'signing_secret': 'ok',
    },
    body: {},
  );
  check(
    'POST',
    '/organization/webhook_endpoints/webhook_endpoint_id/test',
    (org) => org.webhookEndpoints.test(
      'webhook_endpoint_id',
      AdminOrganizationTestEndpointBody.fromJson(const {
        'event_type': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'webhook_endpoint.test',
      'webhook_endpoint_id': 'ok',
      'event_type': 'ok',
      'status_code': 1,
      'success': true,
    },
    body: {'event_type': 'ok'},
  );
  check(
    'POST',
    '/projects/project_id/groups/group_id/roles',
    (org) => org.projects.groupRoles.assign(
      'project_id',
      'group_id',
      AdminAssignOrganizationGroupRoleBody.fromJson(const {
        'role_id': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'group.role',
      'group': {
        'object': 'group',
        'id': 'ok',
        'name': 'ok',
        'created_at': 1,
        'scim_managed': false,
      },
      'role': {
        'object': 'role',
        'id': 'ok',
        'name': 'ok',
        'description': null,
        'permissions': ['ok'],
        'resource_type': 'ok',
        'predefined_role': false,
      },
    },
    body: {'role_id': 'ok'},
  );
  check(
    'POST',
    '/projects/project_id/roles',
    (org) => org.projects.roles.create(
      'project_id',
      AdminCreateOrganizationRoleBody.fromJson(const {
        'role_name': 'ok',
        'permissions': ['ok'],
      }).copyWith(),
    ),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
    body: {
      'role_name': 'ok',
      'permissions': ['ok'],
    },
  );
  check(
    'POST',
    '/projects/project_id/roles/role_id',
    (org) => org.projects.roles.update(
      'project_id',
      'role_id',
      AdminUpdateOrganizationRoleBody.fromJson(const {}).copyWith(),
    ),
    response: {
      'object': 'role',
      'id': 'ok',
      'name': 'ok',
      'description': null,
      'permissions': ['ok'],
      'resource_type': 'ok',
      'predefined_role': false,
    },
    body: {},
  );
  check(
    'POST',
    '/projects/project_id/users/user_id/roles',
    (org) => org.projects.userRoles.assign(
      'project_id',
      'user_id',
      AdminAssignOrganizationGroupRoleBody.fromJson(const {
        'role_id': 'ok',
      }).copyWith(),
    ),
    response: {
      'object': 'user.role',
      'user': {'object': 'organization.user', 'id': 'ok', 'added_at': 1},
      'role': {
        'object': 'role',
        'id': 'ok',
        'name': 'ok',
        'description': null,
        'permissions': ['ok'],
        'resource_type': 'ok',
        'predefined_role': false,
      },
    },
    body: {'role_id': 'ok'},
  );
}
