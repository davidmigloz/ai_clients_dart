import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const beta = 'ce-connectors-2026-09-16';
const Map<String, dynamic> directory = {
  'type': 'directory_connector',
  'id': 'dir',
  'name': null,
  'description': null,
  'url': null,
  'directory_url': null,
};
const Map<String, dynamic> installed = {
  'type': 'connector',
  'id': 'live',
  'created_at': _time,
  'updated_at': _time,
  'url': null,
  'name': null,
  'managed_auth': true,
  'enabled': true,
  'tool_policies': [
    {'max_permission': 'ask', 'tool_name': '*'},
  ],
  'created_by': {'type': 'system_actor', 'service': 'agents'},
  'updated_by': null,
  'installation_source': 'directory',
  'directory_connector': directory,
};
const Map<String, dynamic> member = {
  'type': 'user_actor',
  'user_id': 'user',
  'name': null,
  'email_address': null,
};
const Map<String, dynamic> resolution = {
  'status': 'approved',
  'resolution_id': 'r',
  'resolved_by': {'type': 'api_actor', 'api_key_id': 'k'},
  'resolved_at': _time,
};
const Map<String, dynamic> pending = {
  'type': 'connector_request',
  'status': 'pending',
  'blocked': false,
  'connector_id': null,
  'directory_connector': directory,
  'created_at': _time,
  'latest_requested_at': _time,
  'resolved_at': null,
  'resolved_by': null,
  'resolution_id': null,
};
const Map<String, dynamic> block = {
  'type': 'connector_request_block',
  'created_at': _time,
  'directory_connector': directory,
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
      ),
      httpClient: transport,
    );
    org = client.organization;
    addTearDown(client.close);
  });
  void check(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic> query = const {},
    String selector = beta,
  }) {
    final req = transport.lastRequest! as http.Request;
    expect(req.method, method);
    expect(req.url.path, '/v1/organizations$path');
    expect(
      req.url.queryParametersAll,
      query.map((k, v) => MapEntry(k, v is String ? [v] : v)),
    );
    expect(req.body.isEmpty ? null : jsonDecode(req.body), body);
    expect(req.headers['anthropic-beta'], selector);
    expect(req.headers['anthropic-workspace-id'], isNull);
    expect(req.headers['x-api-key'], 'fixture-admin-key');
  }

  void page(Map<String, dynamic> item) => transport.queueJsonResponse({
    'data': [item],
    'next_page': 'next',
  });

  test(
    'installations use connector IDs and preserve repeated filters',
    () async {
      final connectors = org.connectors;
      page(installed);
      final results = await connectors.list(
        organizationId: 'o',
        page: 'cursor',
        limit: 1,
        installationSource: ConnectorInstallationSource.directory,
        enabled: true,
        directoryConnectorIds: const ['d', 'e'],
        createdAtGte: _time,
        createdAtLt: _time,
        betas: const ['caller', beta],
      );
      check(
        'GET',
        '/connectors',
        selector: 'caller,$beta',
        query: {
          'organization_id': 'o',
          'page': 'cursor',
          'limit': '1',
          'installation_source': 'directory',
          'enabled': 'true',
          'directory_connector_ids[]': ['d', 'e'],
          'created_at[gte]': _time,
          'created_at[lt]': _time,
        },
      );
      final connector = results.data.single;
      expect(connector.createdBy?.service, 'agents');
      expect(connector.toolPolicies.single.maxPermission, 'ask');
      expect(connector.directoryConnector?.id, 'dir');
      expect(connector.toJson(), installed);
      expect(results.nextPage, 'next');
      transport.queueJsonResponse({
        ...installed,
        'updated_by': {'type': 'future', 'user_id': 123},
      });
      final future = await connectors.retrieve('a/b', organizationId: 'o');
      check('GET', '/connectors/a%2Fb', query: {'organization_id': 'o'});
      expect(future.updatedBy?.type, 'future');
      expect(future.updatedBy?.toJson()['user_id'], 123);
      page({
        'type': 'connector_rbac_role',
        'connector_id': 'live',
        'rbac_role_id': 'role',
        'granted_via': null,
        'permission': 'ask',
      });
      final roles = await connectors.listRbacRoles(
        connector.id,
        organizationId: 'o',
        page: 'p',
        limit: 10,
      );
      check(
        'GET',
        '/connectors/live/rbac_roles',
        query: {'organization_id': 'o', 'page': 'p', 'limit': '10'},
      );
      expect(roles.data.single.rbacRoleId, 'role');
    },
  );
  test(
    'directory requests, requester filters, approval and denial with block',
    () async {
      final requests = org.connectorRequests;
      page(pending);
      final first = await requests.list(
        status: const [
          ConnectorRequestStatus.pending,
          ConnectorRequestStatus.denied,
        ],
        actorIds: const ['a', 'b'],
        directoryConnectorIds: const ['dir', 'other'],
        limit: 2,
        page: 'p',
        organizationId: 'o',
      );
      check(
        'GET',
        '/connector_requests',
        query: {
          'status[]': ['pending', 'denied'],
          'actor_ids[]': ['a', 'b'],
          'directory_connector_ids[]': ['dir', 'other'],
          'page': 'p',
          'limit': '2',
          'organization_id': 'o',
        },
      );
      expect(first.data.single.connectorId, isNull);
      final id = first.data.single.directoryConnector.id;
      transport.queueJsonResponse(pending);
      expect(
        (await requests.retrieve(id, organizationId: 'o')).blocked,
        isFalse,
      );
      check('GET', '/connector_requests/dir', query: {'organization_id': 'o'});
      page({
        ...resolution,
        'type': 'connector_request_requester',
        'actor': member,
        'created_at': _time,
        'directory_connector_id': 'dir',
      });
      final pageOfMembers = await requests.listRequesters(
        id,
        page: 'p',
        limit: 2,
        status: const [ConnectorRequestStatus.approved],
        actorIds: const ['a', 'b'],
        resolutionIds: const ['r', 's'],
        organizationId: 'o',
      );
      check(
        'GET',
        '/connector_requests/dir/requesters',
        query: {
          'page': 'p',
          'limit': '2',
          'status[]': ['approved'],
          'actor_ids[]': ['a', 'b'],
          'resolution_ids[]': ['r', 's'],
          'organization_id': 'o',
        },
      );
      expect(pageOfMembers.data.single.actor.userId, 'user');
      expect(pageOfMembers.data.single.resolvedBy?.apiKeyId, 'k');
      transport.queueJsonResponse({
        ...pending,
        ...resolution,
        'connector_id': 'live',
      });
      expect((await requests.approve(id)).connectorId, 'live');
      check('POST', '/connector_requests/dir/approve');
      transport.queueJsonResponse({
        ...pending,
        ...resolution,
        'status': 'denied',
        'blocked': true,
      });
      expect((await requests.deny('a/b', block: true)).blocked, isTrue);
      check('POST', '/connector_requests/a%2Fb/deny', body: {'block': true});
    },
  );
  test(
    'block lifecycle has independent paths and never sends organization on writes',
    () async {
      final blocks = org.connectorRequestBlocks;
      page(block);
      expect(
        (await blocks.list(page: 'p', organizationId: 'o', limit: 2)).nextPage,
        'next',
      );
      check(
        'GET',
        '/connector_request_blocks',
        query: {'page': 'p', 'limit': '2', 'organization_id': 'o'},
      );
      transport.queueJsonResponse(block);
      expect(
        (await blocks.retrieve(
          'dir',
          organizationId: 'o',
        )).directoryConnector.id,
        'dir',
      );
      check(
        'GET',
        '/connector_request_blocks/dir',
        query: {'organization_id': 'o'},
      );
      transport.queueJsonResponse(block);
      await blocks.create('dir');
      check('POST', '/connector_request_blocks/dir');
      transport.queueJsonResponse({
        'type': 'connector_request_block_deleted',
        'directory_connector_id': 'dir',
      });
      expect((await blocks.delete('dir')).directoryConnectorId, 'dir');
      check('DELETE', '/connector_request_blocks/dir');
    },
  );
  test(
    'global read selectors cannot silently retarget connector writes',
    () async {
      for (final base in [true, false]) {
        final client = AnthropicClient(
          config: AnthropicConfig(
            baseUrl: base
                ? 'https://example.test?organization_id=org'
                : 'https://example.test',
            authProvider: const ApiKeyProvider('fixture-admin-key'),
            defaultQueryParams: base
                ? const {}
                : const {'organization_id': 'org'},
          ),
          httpClient: transport,
        );
        addTearDown(client.close);
        final target = client.organization;
        page(installed);
        await target.connectors.list();
        check('GET', '/connectors', query: {'organization_id': 'org'});
        final before = transport.requests.length;
        expect(
          () => target.connectorRequests.approve('dir'),
          throwsArgumentError,
        );
        expect(() => target.connectorRequests.deny('dir'), throwsArgumentError);
        expect(
          () => target.connectorRequestBlocks.create('dir'),
          throwsArgumentError,
        );
        expect(
          () => target.connectorRequestBlocks.delete('dir'),
          throwsArgumentError,
        );
        expect(transport.requests, hasLength(before));
      }
    },
  );
  test('reject malformed replies and retain IDs on partial failures', () async {
    expect(() => org.connectorRequests.approve('..'), throwsArgumentError);
    expect(transport.requests, isEmpty);
    for (final (code, call) in <(String, Future<Object> Function())>[
      ('block_not_removed', () => org.connectorRequests.approve('dir')),
      (
        'block_not_recorded',
        () => org.connectorRequests.deny('dir', block: true),
      ),
      ('block_not_recorded', () => org.connectorRequestBlocks.create('dir')),
    ]) {
      final before = transport.requests.length;
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {
            'type': 'api_error',
            'message': 'partial',
            'details': {'error_code': code},
          },
        },
        statusCode: 503,
        headers: {'request-id': 'request-$before'},
      );
      await expectLater(
        call(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.requestId, 'id', 'request-$before')
              .having((e) => e.errorCode, 'code', code),
        ),
      );
      expect(transport.requests, hasLength(before + 1));
    }
    transport.queueJsonResponse({...installed}..remove('created_by'));
    await expectLater(org.connectors.retrieve('live'), throwsFormatException);
    transport.queueJsonResponse(block);
    await expectLater(
      org.connectorRequestBlocks.delete('dir'),
      throwsFormatException,
    );
  });
}
