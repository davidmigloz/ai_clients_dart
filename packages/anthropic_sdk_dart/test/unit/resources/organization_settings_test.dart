import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const _settings = 'ce-claude-code-managed-settings-2026-10-06';
const _tags = 'ce-project-tags-2026-10-09';
const _ip = 'admin-ip-allowlist-2026-10-22';
const _path = '/claude_code/managed_settings';
const Map<String, dynamic> _config = {
  'type': 'claude_code_managed_settings_configuration',
  'rbac_group_order': ['a', 'b'],
  'rbac_group_order_version': 'v2',
  'mode': {'type': 'rbac_groups'},
  'mode_updated_at': null,
};
const Map<String, dynamic> _group = {
  'type': 'claude_code_rbac_group_managed_settings_summary',
  'rbac_group_id': 'a',
  'rbac_group_status': {'type': 'active'},
  'created_at': _time,
  'updated_at': _time,
};
const Map<String, dynamic> _allowlist = {
  'type': 'ip_allowlist',
  'ip_ranges': ['192.0.2.0/24'],
  'ip_ranges_version': 'v2',
  'enforcement': {
    'type': 'enabled',
    'admin_access': {'type': 'listed_addresses_only'},
  },
};
const Map<String, dynamic> _key = {
  'type': 'project_tag_key',
  'id': 'id',
  'key': 'Cost',
  'created_at': _time,
  'allow_any_value': false,
  'allow_on_chats_and_sessions': true,
  'archived_at': null,
};
const Map<String, dynamic> _value = {
  'type': 'project_tag_value',
  'project_tag_key_id': 'id',
  'value': 'Sales',
  'created_at': _time,
  'archived_at': _time,
};
const Map<String, dynamic> _project = {
  'type': 'project_tags',
  'claude_project_id': 'p',
  'tags': {'Cost': 'Sales'},
};
const Map<String, dynamic> _enrollment = {
  'type': 'academy_enrollment',
  'id': 'e',
  'course_id': 'c',
  'course_title': null,
  'created_at': _time,
  'updated_at': _time,
  'badge_issued_at': null,
  'actor': {'type': 'user_actor', 'user_id': 'u', 'email_address': null},
  'status': {'type': 'completed', 'completed_at': _time},
};
void main() {
  late MockHttpClient transport;
  late OrganizationResource org;
  setUp(() {
    transport = MockHttpClient();
    final client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('fixture-admin-key'),
        workspaceId: 'ignored',
        defaultHeaders: {'Anthropic-Workspace-Id': 'ignored'},
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: transport,
    );
    org = client.organization;
    addTearDown(client.close);
  });
  void check(
    String method,
    String path,
    String? beta, {
    Map<String, dynamic>? body,
    Map<String, String> query = const {},
  }) {
    final req = transport.lastRequest! as http.Request;
    expect(req.method, method);
    expect(req.url.path, '/v1/organizations$path');
    expect(req.url.queryParameters, query);
    expect(req.body.isEmpty ? null : jsonDecode(req.body), body);
    expect(req.headers['anthropic-beta'], beta);
    expect(req.headers['anthropic-workspace-id'], isNull);
    expect(req.headers['x-api-key'], 'fixture-admin-key');
    expect(req.headers['anthropic-version'], '2026-10-21');
  }

  void page(Map<String, dynamic> item) => transport.queueJsonResponse({
    'data': [item],
    'next_page': 'next',
  });

  test(
    'Academy has no fixed beta and retains current and future progress',
    () async {
      page(_enrollment);
      final progress = await org.academy.listEnrollments(
        orderBy: AcademyOrderBy.updatedAt,
        order: ListOrder.desc,
        updatedAtGte: _time,
        updatedAtLt: '2026-12-02T00:00:00Z',
        limit: 1,
        page: 'p',
      );
      check(
        'GET',
        '/academy/enrollments',
        null,
        query: {
          'updated_at[gte]': _time,
          'updated_at[lt]': '2026-12-02T00:00:00Z',
          'order_by': 'updated_at',
          'order': 'desc',
          'page': 'p',
          'limit': '1',
        },
      );
      expect(progress.nextPage, 'next');
      expect(progress.data.single.actor.userId, 'u');
      expect(progress.data.single.status.completedAt, DateTime.parse(_time));
      expect(progress.data.single.toJson(), _enrollment);
      final future = {
        ..._enrollment,
        'status': const {'type': 'new', 'completed_at': true},
        'actor': const {'type': 'anon', 'email_address': 5},
      };
      transport.queueJsonResponse({
        'data': [future],
        'next_page': null,
      });
      final next = await org.academy.listEnrollments(
        page: progress.nextPage,
        limit: 1,
        order: ListOrder.desc,
        updatedAtGte: _time,
        updatedAtLt: '2026-12-02T00:00:00Z',
      );
      check(
        'GET',
        '/academy/enrollments',
        null,
        query: {
          'updated_at[gte]': _time,
          'updated_at[lt]': '2026-12-02T00:00:00Z',
          'order_by': 'updated_at',
          'order': 'desc',
          'page': 'next',
          'limit': '1',
        },
      );
      expect(next.hasMore, isFalse);
      page(_enrollment);
      await org.academy.listEnrollments(
        updatedAtGt: _time,
        updatedAtLte: _time,
        betas: const ['caller'],
      );
      check(
        'GET',
        '/academy/enrollments',
        'caller',
        query: {
          'order_by': 'updated_at',
          'updated_at[gt]': _time,
          'updated_at[lte]': _time,
        },
      );
      expect(next.data.single.status.type, 'new');
      expect(next.data.single.actor.emailAddress, isNull);
      expect(next.data.single.toJson(), future);
    },
  );
  test(
    'order requires version, group documents replace, null clears default',
    () async {
      final settings = org.managedSettings;
      transport.queueJsonResponse(_config);
      final config = await settings.configuration();
      check('GET', '$_path/configuration', _settings);
      expect(config.mode, 'rbac_groups');
      expect(config.modeUpdatedAt, isNull);
      transport.queueJsonResponse(_config);
      await settings.updateConfiguration(
        mode: ManagedSettingsMode.rbacGroups,
        rbacGroupOrder: config.rbacGroupOrder,
        rbacGroupOrderVersion: config.rbacGroupOrderVersion,
        betas: const ['extra', _settings],
      );
      check(
        'POST',
        '$_path/configuration',
        'extra,$_settings',
        body: {
          'mode': {'type': 'rbac_groups'},
          'rbac_group_order': ['a', 'b'],
          'rbac_group_order_version': 'v2',
        },
      );
      page(_group);
      final groups = await settings.listGroups(page: 'c', limit: 2);
      expect(groups.data.single.rbacGroupStatus, 'active');
      check(
        'GET',
        '$_path/rbac_groups',
        _settings,
        query: {'page': 'c', 'limit': '2'},
      );
      const doc = {
        'nested': {'flag': true},
      };
      const full = {..._group, 'settings': doc};
      final detail = {
        ...full,
        'type': 'claude_code_rbac_group_managed_settings',
      };
      transport.queueJsonResponse(detail);
      final result = await settings.retrieveGroup('a/b');
      check('GET', '$_path/rbac_groups/a%2Fb', _settings);
      (result.settings!['nested'] as Map).clear();
      expect(result.settings, doc);
      expect(result, ClaudeCodeRbacGroupManagedSettings.fromJson(detail));
      expect(result.toString(), isNot(contains('nested')));
      transport.queueJsonResponse(detail);
      await settings.setGroup('a', settings: doc);
      check('POST', '$_path/rbac_groups/a', _settings, body: {'settings': doc});
      transport.queueJsonResponse({
        'type': 'claude_code_rbac_group_managed_settings_deleted',
        'rbac_group_id': 'a',
      });
      expect((await settings.deleteGroup('a')).rbacGroupId, 'a');
      check('DELETE', '$_path/rbac_groups/a', _settings);
      const empty = {
        'type': 'claude_code_rbac_group_default_managed_settings',
        'settings': null,
      };
      transport.queueJsonResponse({...empty, 'updated_at': _time});
      final unreadable = await settings.retrieveDefault();
      check('GET', '$_path/rbac_group_default', _settings);
      expect(unreadable.settings, isNull);
      expect(unreadable.updatedAt, isNotNull);
      transport.queueJsonResponse({...empty, 'updated_at': null});
      expect((await settings.updateDefault(settings: null)).updatedAt, isNull);
      check(
        'POST',
        '$_path/rbac_group_default',
        _settings,
        body: {'settings': null},
      );
    },
  );
  test(
    'IP replacement requires version and does not change enforcement',
    () async {
      transport.queueJsonResponse(_allowlist);
      final list = await org.ipAllowlist.retrieve();
      check('GET', '/ip_allowlist', _ip);
      expect(list.enforcement.adminAccess, 'listed_addresses_only');
      expect(list.ipRanges.single, '192.0.2.0/24');
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {'type': 'conflict_error', 'message': 'version changed'},
        },
        statusCode: 409,
        headers: {'request-id': 'conflict'},
      );
      await expectLater(
        org.ipAllowlist.replace(
          ipRanges: const ['2001:db8::/48'],
          ipRangesVersion: list.ipRangesVersion,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.requestId, 'id', 'conflict'),
        ),
      );
      check(
        'POST',
        '/ip_allowlist',
        _ip,
        body: {
          'ip_ranges': ['2001:db8::/48'],
          'ip_ranges_version': 'v2',
        },
      );
      expect(transport.requests, hasLength(2));
      final replaced = {
        ..._allowlist,
        'ip_ranges': const ['2001:db8::/48'],
        'ip_ranges_version': 'v4',
      };
      transport.queueJsonResponse(replaced);
      final result = await org.ipAllowlist.replace(
        ipRanges: const ['2001:db8::/48'],
        ipRangesVersion: 'v3',
      );
      check(
        'POST',
        '/ip_allowlist',
        _ip,
        body: {
          'ip_ranges': ['2001:db8::/48'],
          'ip_ranges_version': 'v3',
        },
      );
      expect(result.ipRangesVersion, 'v4');
      expect(result.toJson(), replaced);
    },
  );
  test(
    'project tags retain archived values, remove by key name and merge by project ID',
    () async {
      final tags = org.projectTags;
      const path = '/apps/project_tag_keys';
      page(_key);
      final keys = await tags.listKeys(
        page: 'p',
        limit: 3,
        includeArchived: false,
      );
      check(
        'GET',
        path,
        _tags,
        query: {'include_archived': 'false', 'limit': '3', 'page': 'p'},
      );
      expect(keys.data.single.allowOnChatsAndSessions, isTrue);
      transport.queueJsonResponse(_key);
      expect((await tags.retrieveKey('a/b')).key, 'Cost');
      check('GET', '$path/a%2Fb', _tags);
      page(_value);
      final values = await tags.listValues(
        'id',
        prefix: 'S+',
        includeArchived: true,
        limit: 2,
        page: 'next',
      );
      check(
        'GET',
        '$path/id/values',
        _tags,
        query: {
          'prefix': 'S+',
          'include_archived': 'true',
          'page': 'next',
          'limit': '2',
        },
      );
      expect(values.data.single.projectTagKeyId, 'id');
      transport.queueJsonResponse(_value);
      expect((await tags.addValue('id', value: 'Sales')).archivedAt, isNotNull);
      check('POST', '$path/id/values', _tags, body: {'value': 'Sales'});
      transport.queueJsonResponse(_project);
      expect((await tags.retrieve('p/q')).tags, {'Cost': 'Sales'});
      check('GET', '/apps/projects/p%2Fq/tags', _tags);
      transport.queueJsonResponse(_project);
      await tags.update('p', tags: const {'Cost': 'Sales', 'Team': null});
      check(
        'POST',
        '/apps/projects/p/tags',
        _tags,
        body: {
          'tags': {'Cost': 'Sales', 'Team': null},
        },
      );
    },
  );
  test('reject inconsistent writes and malformed response envelopes', () async {
    final settings = org.managedSettings;
    expect(
      () => settings.updateConfiguration(rbacGroupOrder: const ['a']),
      throwsArgumentError,
    );
    expect(
      () => settings.updateConfiguration(rbacGroupOrderVersion: 'v'),
      throwsArgumentError,
    );
    expect(
      () => settings.updateConfiguration(
        rbacGroupOrder: const ['a', 'a'],
        rbacGroupOrderVersion: 'v',
      ),
      throwsArgumentError,
    );
    expect(() => org.projectTags.retrieve('..'), throwsArgumentError);
    expect(
      () => org.academy.listEnrollments(
        updatedAtGt: _time,
        orderBy: AcademyOrderBy.createdAt,
      ),
      throwsArgumentError,
    );
    expect(transport.requests, isEmpty);
    expect(
      () =>
          AcademyEnrollment.fromJson({..._enrollment}..remove('course_title')),
      throwsFormatException,
    );
    expect(
      () => IpAllowlist.fromJson({..._allowlist}..['type'] = 'other'),
      throwsFormatException,
    );
    transport.queueJsonResponse({
      'data': [_key],
    });
    await expectLater(
      org.projectTags.listKeys(),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'field',
          contains('next_page'),
        ),
      ),
    );
  });
}
