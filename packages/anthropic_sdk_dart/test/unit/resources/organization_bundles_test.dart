import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const _beta = 'experimental-claude-tag-2026-10-21';
const _secret = 'fixture-value+/=';
const _hosts = ['api.example.test'];
const _paths = ['/docs'];
const Map<String, dynamic> _common = {'created_at': _time, 'updated_at': _time};
const Map<String, dynamic> _bundle = {
  ..._common,
  'type': 'bundle',
  'id': 'b',
  'display_name': 'Build',
  'description': null,
  'instructions': 'Inspect',
};
const Map<String, dynamic> _plugins = {
  'type': 'bundle_plugins',
  'bundle_id': 'b',
  'plugin_ids': ['plugin_p'],
};
const Map<String, dynamic> _repos = {
  'type': 'bundle_repositories',
  'bundle_id': 'b',
  'repositories': ['org/team'],
  'read_only_repositories': ['org/docs'],
};
const Map<String, dynamic> _cred = {
  ..._common,
  'type': 'bundle_credential',
  'id': 'c',
  'bundle_id': 'b',
  'display_name': 'Read',
  'allowed_hosts': _hosts,
  'path_prefixes': _paths,
  'read_only': false,
  'last_used_at': null,
  'auth': {
    'type': 'bearer',
    'headers': [
      {'name': 'Authorization'},
    ],
  },
};
const Map<String, dynamic> _match = {
  'hosts': _hosts,
  'ports': [443],
  'methods': ['GET', 'OPTIONS'],
  'path_patterns': null,
  'condition': null,
};
const _allow = {'type': 'allow'};
const Map<String, dynamic> _rule = {
  ..._common,
  'type': 'bundle_domain',
  'id': 'd',
  'bundle_id': 'b',
  'match': _match,
  'action': _allow,
  'read_only': false,
};
void main() {
  late MockHttpClient transport;
  late ClaudeTagBundlesResource bundles;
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
    bundles = client.organization.claudeTag.bundles;
    addTearDown(client.close);
  });
  void check(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String> query = const {},
    String beta = _beta,
  }) {
    final req = transport.lastRequest! as http.Request;
    expect(req.method, method);
    expect(req.url.path, '/v1/organizations/claude_tag/bundles$path');
    expect(req.url.queryParameters, query);
    expect(req.body.isEmpty ? null : jsonDecode(req.body), body);
    expect(req.headers['anthropic-beta'], beta);
    expect(req.headers['anthropic-workspace-id'], isNull);
    expect(req.headers['x-api-key'], 'fixture-admin-key');
  }

  void page(Map<String, dynamic> item) => transport.queueJsonResponse({
    'data': [item],
    'next_page': 'next',
  });
  test('bundle metadata, plugins and repository grant replacement', () async {
    transport.queueJsonResponse(_bundle);
    final result = await bundles.create(
      displayName: 'Build',
      instructions: 'Inspect',
    );
    check(
      'POST',
      '',
      body: {'display_name': 'Build', 'instructions': 'Inspect'},
    );
    expect(result.instructions, 'Inspect');
    expect(
      ClaudeTagBundle.fromJson(
        {..._bundle}..remove('instructions'),
      ).instructions,
      isNull,
    );
    transport.queueJsonResponse({..._bundle, 'instructions': null});
    await bundles.update('a/b', description: null, instructions: null);
    check('POST', '/a%2Fb', body: {'description': null, 'instructions': null});
    transport.queueJsonResponse(_plugins);
    expect((await bundles.plugins('b')).pluginIds.single, 'plugin_p');
    check('GET', '/b/plugins');
    transport.queueJsonResponse(_plugins);
    await bundles.updatePlugins('b', pluginIds: const ['plugin_p']);
    check(
      'POST',
      '/b/plugins',
      body: {
        'plugin_ids': ['plugin_p'],
      },
    );
    transport.queueJsonResponse({..._plugins, 'plugin_ids': <String>[]});
    await bundles.updatePlugins('b', pluginIds: null);
    check('POST', '/b/plugins', body: {'plugin_ids': null});
    transport.queueJsonResponse(_repos);
    expect(
      (await bundles.repositories('b')).readOnlyRepositories.single,
      'org/docs',
    );
    check('GET', '/b/repositories');
    transport.queueJsonResponse(_repos);
    await bundles.updateRepositories(
      'b',
      repositories: const ['org/team'],
      readOnlyRepositories: const ['org/docs'],
    );
    check(
      'POST',
      '/b/repositories',
      body: {
        'repositories': ['org/team'],
        'read_only_repositories': ['org/docs'],
      },
    );
    transport.queueJsonResponse({
      ..._repos,
      'read_only_repositories': <String>[],
    });
    await bundles.updateRepositories('b', readOnlyRepositories: null);
    check('POST', '/b/repositories', body: {'read_only_repositories': null});
  });
  test(
    'a failed create is not repeated automatically on server error',
    () async {
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {'type': 'api_error', 'message': 'partial'},
        },
        statusCode: 500,
        headers: {'request-id': 'create'},
      );
      await expectLater(
        bundles.create(displayName: 'Build'),
        throwsA(isA<ApiException>().having((e) => e.requestId, 'id', 'create')),
      );
      expect(transport.requests, hasLength(1));
    },
  );
  test(
    'credential lifecycle sends values but reads only header names',
    () async {
      final credentials = bundles.credentials;
      page(_cred);
      final list = await credentials.list(
        'b',
        page: 'p',
        limit: 1,
        betas: const ['caller'],
      );
      check(
        'GET',
        '/b/credentials',
        query: {'page': 'p', 'limit': '1'},
        beta: 'caller,$_beta',
      );
      expect(list.nextPage, 'next');
      expect(list.data.single.auth.headerNames, ['Authorization']);
      expect(list.data.single.lastUsedAt, isNull);
      transport.queueJsonResponse({
        ..._cred,
        'auth': {'type': 'future', 'issuer': false},
      });
      expect((await credentials.retrieve('b', 'c/x')).auth.type, 'future');
      check('GET', '/b/credentials/c%2Fx');
      final auth = ClaudeTagCredentialParams.bearer(const [
        (name: 'Authorization', value: 'Bearer $_secret'),
      ]);
      expect(auth.toString(), isNot(contains(_secret)));
      transport.queueJsonResponse(_cred);
      await credentials.create(
        'b',
        displayName: 'Read',
        allowedHosts: _hosts,
        pathPrefixes: _paths,
        auth: auth,
      );
      check(
        'POST',
        '/b/credentials',
        body: {
          'display_name': 'Read',
          'allowed_hosts': _hosts,
          'path_prefixes': _paths,
          'auth': {
            'type': 'bearer',
            'headers': [
              {'name': 'Authorization', 'value': 'Bearer $_secret'},
            ],
          },
        },
      );
      transport.queueJsonResponse({
        ..._cred,
        'auth': {'type': 'basic'},
      });
      await credentials.update(
        'b',
        'c',
        pathPrefixes: null,
        auth: ClaudeTagCredentialParams.basic(
          username: 'reader',
          password: _secret,
        ),
      );
      check(
        'POST',
        '/b/credentials/c',
        body: {
          'path_prefixes': null,
          'auth': {'type': 'basic', 'username': 'reader', 'password': _secret},
        },
      );
      transport.queueJsonResponse({
        'type': 'bundle_credential_deleted',
        'bundle_credential_id': 'c',
      });
      expect((await credentials.delete('b', 'c')).bundleCredentialId, 'c');
      check('DELETE', '/b/credentials/c');
    },
  );
  test(
    'service account and JWT values distinguish complete grants from patches',
    () async {
      final credentials = bundles.credentials;
      final jwt = ClaudeTagCredentialParams.updateJwt(
        subject: null,
        scope: null,
        jwtLifetimeSeconds: null,
        privateKey: _secret,
      );
      expect(
        () => credentials.create(
          'b',
          displayName: 'Read',
          allowedHosts: _hosts,
          auth: jwt,
        ),
        throwsArgumentError,
      );
      expect(transport.requests, isEmpty);
      expect(
        ClaudeTagCredentialParams.jwt(
          privateKey: _secret,
          tokenEndpoint: 'https://example.test',
          issuer: 'i',
          audience: 'a',
        ).toJson(),
        {
          'type': 'oauth2_jwt_bearer',
          'private_key': _secret,
          'token_endpoint': 'https://example.test',
          'issuer': 'i',
          'audience': 'a',
        },
      );
      expect(
        ClaudeTagCredentialParams.gcp(key: _secret, scope: 'read').toJson(),
        {'type': 'gcp_service_account_key', 'key': _secret, 'scope': 'read'},
      );
      expect(
        ClaudeTagCredentialParams.updateGcp(
          key: _secret,
          subject: null,
        ).toJson(),
        {'type': 'gcp_service_account_key', 'key': _secret, 'subject': null},
      );
      transport.queueJsonResponse({
        ..._cred,
        'auth': {
          'type': 'oauth2_jwt_bearer',
          'token_endpoint': 'https://example.test',
          'issuer': 'i',
          'audience': 'a',
          'subject': null,
          'scope': null,
          'jwt_lifetime_seconds': 300,
        },
      });
      final updated = await credentials.update('b', 'c', auth: jwt);
      expect(updated.auth.jwtLifetimeSeconds, 300);
      check(
        'POST',
        '/b/credentials/c',
        body: {
          'auth': {
            'type': 'oauth2_jwt_bearer',
            'subject': null,
            'scope': null,
            'jwt_lifetime_seconds': null,
            'private_key': _secret,
          },
        },
      );
    },
  );
  test(
    'reflected write-only values stay out of HTTP diagnostics and logs',
    () async {
      final records = <String>[];
      final listener = Logger.root.onRecord.listen(
        (e) => records.add(e.message),
      );
      addTearDown(listener.cancel);
      final encoded = Uri.encodeComponent(_secret);
      for (final auth in [
        ClaudeTagCredentialParams.bearer(const [
          (name: 'Authorization', value: 'Bearer $_secret'),
        ]),
        ClaudeTagCredentialParams.basic(username: 'reader', password: _secret),
        ClaudeTagCredentialParams.gcp(
          key: jsonEncode({'private_key': _secret}),
          scope: 'read',
        ),
        ClaudeTagCredentialParams.updateJwt(privateKey: _secret),
      ]) {
        transport.queueJsonResponse(
          {
            'type': 'error',
            'error': {
              'type': 'invalid_request_error',
              'message': 'invalid $_secret',
              'details': {'error_code': encoded, 'field': 'auth'},
            },
          },
          statusCode: 400,
          headers: {'request-id': encoded},
        );
        await expectLater(
          bundles.credentials.update('b', 'c', auth: auth),
          throwsA(
            isA<ApiException>().having(
              (e) => [
                e,
                e.requestId,
                e.errorDetails,
                e.errorCode,
                e.responseMetadata?.bodyExcerpt,
                e.responseMetadata?.headers,
              ].toString(),
              'diagnostics',
              allOf(
                isNot(contains(_secret)),
                isNot(contains(encoded)),
                contains('auth'),
              ),
            ),
          ),
        );
      }
      expect(records, isNotEmpty);
      expect(records.join(), isNot(contains(_secret)));
      expect(records.join(), isNot(contains(encoded)));
      for (final key in ['username', 'password']) {
        transport.queueJsonResponse({
          ..._cred,
          'auth': {'type': 'basic', key: _secret},
        });
        await expectLater(
          bundles.credentials.create(
            'b',
            displayName: 'Read',
            allowedHosts: _hosts,
            auth: ClaudeTagCredentialParams.basic(
              username: _secret,
              password: 'fixture-only',
            ),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.toString(),
              'diagnostics',
              isNot(contains(_secret)),
            ),
          ),
        );
      }
      transport.queueJsonResponse({
        ..._cred,
        'auth': {'type': 'basic', 'password': _secret},
      });
      await expectLater(
        bundles.credentials.retrieve('b', 'c'),
        throwsFormatException,
      );
    },
  );
  test('domain matches preserve default vs explicit null on writes', () async {
    final rules = bundles.domains;
    page(_rule);
    final list = await rules.list('b', limit: 1, page: 'p');
    check('GET', '/b/domains', query: {'limit': '1', 'page': 'p'});
    expect(list.nextPage, 'next');
    expect(list.data.single.match.methods, ['GET', 'OPTIONS']);
    transport.queueJsonResponse(_rule);
    expect((await rules.retrieve('b', 'd/x')).action, 'allow');
    check('GET', '/b/domains/d%2Fx');
    transport.queueJsonResponse(_rule);
    await rules.create(
      'b',
      match: ClaudeTagDomainMatchParams(
        hosts: _hosts,
        methods: const [
          ClaudeTagDomainMethod.get,
          ClaudeTagDomainMethod.options,
        ],
      ),
      action: ClaudeTagDomainAction.allow,
    );
    check(
      'POST',
      '/b/domains',
      body: {
        'match': {
          'hosts': _hosts,
          'methods': ['GET', 'OPTIONS'],
        },
        'action': _allow,
      },
    );
    transport.queueJsonResponse({
      ..._rule,
      'action': {'type': 'block'},
    });
    await rules.update(
      'b',
      'd',
      action: ClaudeTagDomainAction.block,
      match: ClaudeTagDomainMatchParams(
        ports: null,
        methods: null,
        pathPatterns: null,
      ),
    );
    check(
      'POST',
      '/b/domains/d',
      body: {
        'match': {'ports': null, 'methods': null, 'path_patterns': null},
        'action': {'type': 'block'},
      },
    );
    transport.queueJsonResponse({
      'type': 'bundle_domain_deleted',
      'bundle_domain_id': 'd',
    });
    expect((await rules.delete('b', 'd')).bundleDomainId, 'd');
    check('DELETE', '/b/domains/d');
    expect(
      () => rules.create(
        'b',
        match: ClaudeTagDomainMatchParams(hosts: const ['*']),
        action: ClaudeTagDomainAction.block,
      ),
      throwsArgumentError,
    );
    expect(
      () => rules.update(
        'b',
        'd',
        action: ClaudeTagDomainAction.allow,
        match: ClaudeTagDomainMatchParams(ports: const [443]),
      ),
      throwsArgumentError,
    );
    expect(
      () => rules.create(
        'b',
        action: ClaudeTagDomainAction.allow,
        match: ClaudeTagDomainMatchParams(hosts: _hosts, ports: null),
      ),
      throwsArgumentError,
    );
  });
}
