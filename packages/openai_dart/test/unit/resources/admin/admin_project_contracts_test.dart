import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart_admin.dart';
import 'package:openai_dart/src/utils/admin_redaction.dart';
import 'package:test/test.dart';

void main() {
  test('project keys send status, disabled and monthly cap options', () async {
    final requests = <http.Request>[];
    final client = _client((request) {
      requests.add(request);
      final path = request.url.path;
      if (path.contains('/service_accounts/')) {
        return {
          'object': 'organization.project.service_account.api_key',
          'id': 'created',
          'name': 'Fixture',
          'value': 'synthetic-once-value',
          'created_at': 7,
          'spend_limit': _limit,
        };
      }
      if (path.endsWith('/api_keys')) {
        return {
          'object': 'list',
          'data': [_key],
          'has_more': !request.url.queryParameters.containsKey('after'),
        };
      }
      if (request.method == 'DELETE') {
        return {
          'object': 'organization.project.api_key.deleted',
          'id': 'fixture',
          'deleted': true,
        };
      }
      return _key;
    });
    final keys = client.organization.projects.apiKeys;
    final page = await keys.list(
      'project',
      status: 'all',
      ownerProjectAccess: 'any',
    );
    expect(page.data.single.status, 'inactive');
    expect(page.data.single.spendLimit?.enforcementStatus, 'enforcing');
    expect(page.data.single.toJson(), _key);
    expect(requests.last.url.queryParameters, {
      'status': 'all',
      'owner_project_access': 'any',
    });
    expect(page.lastId, isNull);
    expect(page.nextAfter, 'fixture');
    expect(
      (await keys.list(
        'project',
        after: page.nextAfter,
        status: 'all',
        ownerProjectAccess: 'any',
      )).hasMore,
      isFalse,
    );
    expect(requests.last.url.queryParameters, {
      'after': 'fixture',
      'status': 'all',
      'owner_project_access': 'any',
    });
    await keys.retrieve('project', 'fixture', includeDisabled: true);
    expect(requests.last.url.queryParameters, {'include_disabled': 'true'});

    await keys.update(
      'project',
      'fixture',
      UpdateProjectApiKeyRequest(
        spendLimit: ProjectKeySpendLimit(thresholdAmount: 125),
      ),
    );
    expect(jsonDecode(requests.last.body), {
      'spend_limit': {
        'threshold_amount': 125,
        'currency': 'USD',
        'interval': 'month',
      },
    });
    await keys.update(
      'project',
      'fixture',
      UpdateProjectApiKeyRequest(clearSpendLimit: true),
    );
    expect(jsonDecode(requests.last.body), {'spend_limit': null});
    expect((await keys.delete('project', 'fixture')).deleted, isTrue);

    final created = await keys.createForServiceAccount(
      'project',
      'owner',
      CreateProjectServiceAccountApiKeyRequest(
        spendLimit: ProjectKeySpendLimit(thresholdAmount: 125),
      ),
    );
    expect(
      requests.last.url.path,
      endsWith('/projects/project/service_accounts/owner/api_keys'),
    );
    expect(created.value, 'synthetic-once-value');
    expect(created.toString(), isNot(contains(created.value)));
    expect(requests.every(isAdminRequest), isTrue);
  });

  for (final project in [false, true]) {
    test('monthly spend alert lifecycle with project scope $project', () async {
      final requests = <http.Request>[];
      final scope = project ? 'project' : 'organization';
      final object = '$scope.spend_alert';
      final request = SaveSpendAlertRequest(
        thresholdAmount: 10000,
        email: SpendAlertEmail(
          recipients: const ['billing@example.invalid'],
          hasSubjectPrefix: true,
        ),
      );
      final alert = {'object': object, 'id': 'alert', ...request.toJson()};
      final client = _client((req) {
        requests.add(req);
        if (req.method == 'DELETE') {
          return {'object': '$object.deleted', 'id': 'alert', 'deleted': true};
        }
        if (req.method == 'GET' && req.url.path.endsWith('/spend_alerts')) {
          return {
            'object': 'list',
            'data': [alert],
            'has_more': true,
            'first_id': 'alert',
            'last_id': 'alert',
          };
        }
        return alert;
      });
      final alerts = project
          ? client.organization.projects.spendAlerts('fixture')
          : client.organization.spendAlerts;
      final created = await alerts.create(request);
      expect(jsonDecode(requests.last.body), request.toJson());
      expect(created.email.toJson()['subject_prefix'], isNull);
      final listed = await alerts.list(order: 'desc', after: 'previous/+');
      expect(listed.lastId, 'alert');
      expect(requests.last.url.queryParameters, {
        'order': 'desc',
        'after': 'previous/+',
      });
      await alerts.retrieve('alert');
      await alerts.update('alert', request);
      expect((await alerts.delete('alert')).deleted, isTrue);
      final path = project
          ? '/organization/projects/fixture/spend_alerts'
          : '/organization/spend_alerts';
      expect(requests.map((req) => req.url.path), [
        '/v1$path',
        '/v1$path',
        '/v1$path/alert',
        '/v1$path/alert',
        '/v1$path/alert',
      ]);
      expect(requests.every(isAdminRequest), isTrue);
    });
  }

  test(
    'custom HTTPS storage keeps the full signing secret on create only',
    () async {
      final requests = <http.Request>[];
      final client = _client((req) {
        requests.add(req);
        return {
          'object': 'organization.external_storage',
          'id': 'storage',
          'project_id': 'project',
          'geography': 'global',
          'status': 'enabled',
          'created_at': 1,
          'provider': {
            'type': 'custom_endpoint',
            'endpoint_url': 'https://storage.example.invalid/objects',
            'signing_secret_hint': 'hint-fixture',
            if (req.method == 'POST')
              'signing_secret': 'synthetic-signing-value',
          },
        };
      });
      final storage = client.organization.externalStorage;
      final provider = CustomEndpointStorageProviderParams(
        endpointUrl: 'https://storage.example.invalid/objects',
        geography: 'global',
      );
      final response = await storage.create(
        CreateExternalStorageRequest(projectId: 'project', provider: provider),
      );
      final created = response.provider as CreatedCustomEndpointStorageProvider;
      expect(created.signingSecret, 'synthetic-signing-value');
      expect(created.toString(), isNot(contains(created.signingSecret)));
      expect(response.toString(), isNot(contains(created.signingSecret)));
      expect(jsonDecode(requests.single.body), {
        'project_id': 'project',
        'provider': provider.toJson(),
      });
      final fetched =
          (await storage.retrieve('storage')).provider
              as CustomEndpointStorageProvider;
      expect(fetched.signingSecretHint, 'hint-fixture');
      expect(fetched.toJson(), isNot(contains('signing_secret')));
      expect(requests.every(isAdminRequest), isTrue);
      for (final url in [
        'http://example.invalid',
        'https://user@example.invalid',
        'https://@example.invalid',
        'https://example.invalid:99999',
        'https://example.invalid?',
        'https://example.invalid#',
        'https://example.invalid/a b',
      ]) {
        expect(
          () => CustomEndpointStorageProviderParams(endpointUrl: url),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'custom storage credentials stay private in verbose HTTP diagnostics',
    () async {
      const credential = 'synthetic-signing-value-private';
      final records = <String>[];
      final previousHierarchy = hierarchicalLoggingEnabled;
      hierarchicalLoggingEnabled = true;
      final logger = Logger('OpenAIAdminClient');
      final previous = logger.level;
      final subscription = logger.onRecord.listen(
        (record) => records.add(record.message),
      );
      var calls = 0;
      final client = OpenAIAdminClient(
        config: OpenAIAdminConfig(
          authProvider: const ApiKeyProvider('synthetic-admin'),
          logLevel: Level.FINEST,
        ),
        httpClient: MockClient(
          (req) async => ++calls == 1
              ? http.Response(
                  jsonEncode({
                    'object': 'organization.external_storage',
                    'id': 'storage',
                    'project_id': 'project',
                    'geography': 'global',
                    'status': 'enabled',
                    'created_at': 1,
                    'provider': {
                      'type': 'custom_endpoint',
                      'endpoint_url': 'https://storage.example.invalid',
                      'signing_secret_hint': 'hint-fixture',
                      'signing_secret': credential,
                    },
                  }),
                  200,
                  headers: {'content-type': 'application/json'},
                )
              : http.Response(
                  jsonEncode({
                    'error': {'message': credential},
                  }),
                  400,
                  headers: {'content-type': 'application/json'},
                ),
        ),
      );
      addTearDown(() async {
        client.close();
        await subscription.cancel();
        logger.level = previous;
        hierarchicalLoggingEnabled = previousHierarchy;
      });
      final request = CreateExternalStorageRequest(
        projectId: 'project',
        provider: CustomEndpointStorageProviderParams(
          endpointUrl: 'https://storage.example.invalid',
        ),
      );
      final storage = client.organization.externalStorage;
      expect(
        (await storage.create(request)).provider,
        isA<CreatedCustomEndpointStorageProvider>(),
      );
      await expectLater(
        storage.create(request),
        throwsA(
          isA<ApiException>().having(
            (error) => error.toString(),
            'diagnostic',
            isNot(contains(credential)),
          ),
        ),
      );
      expect(records, isNotEmpty);
      expect(records.join(), isNot(contains(credential)));
    },
  );
}

OpenAIAdminClient _client(Map<String, Object?> Function(http.Request) reply) {
  final client = OpenAIAdminClient.withApiKey(
    'synthetic-admin',
    httpClient: MockClient(
      (req) async => http.Response(jsonEncode(reply(req)), 200),
    ),
  );
  addTearDown(client.close);
  return client;
}

const Map<String, Object?> _limit = {
  'threshold_amount': 125,
  'currency': 'USD',
  'interval': 'month',
  'enforcement': {'status': 'enforcing'},
};

const Map<String, Object?> _key = {
  'object': 'organization.project.api_key',
  'id': 'fixture',
  'name': 'Fixture',
  'redacted_value': 'redacted',
  'created_at': 1,
  'last_used_at': null,
  'owner_project_access': 'active',
  'status': 'inactive',
  'deleted_at': null,
  'spend_limit': _limit,
  'owner': {
    'type': 'service_account',
    'service_account': {
      'id': 'owner',
      'name': 'Fixture',
      'created_at': 1,
      'role': 'member',
    },
  },
};
