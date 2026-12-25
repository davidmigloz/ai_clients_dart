import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart_admin.dart';
import 'package:test/test.dart';

AdminOrganizationResource _org(http.Response Function(http.Request) reply) {
  final admin = OpenAIAdminClient.withApiKey(
    'synthetic',
    httpClient: MockClient((request) async => reply(request)),
  );
  addTearDown(admin.close);
  return admin.organization;
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test(
    'Read saved and effective expiry limits including inherited policy and explicit null',
    () async {
      final org = _org(
        (req) => _json({
          'object': 'project.api_key_expiry_policy',
          'max_expiry_seconds': null,
          'effective_max_expiry_seconds': {
            'value': 3600,
            'source': 'organization',
          },
        }),
      );
      final policy = await org.projects.apiKeyExpiryPolicy.retrieve('p');
      expect(policy.maxExpirySeconds, isNull);
      expect(policy.effectiveMaxExpirySeconds!.source, 'organization');
      expect(policy.effectiveMaxExpirySeconds!.value, 3600);
      expect(
        () => AdminProjectApiKeyExpiryPolicy.fromJson(
          {...policy.toJson()}..remove('max_expiry_seconds'),
        ),
        throwsFormatException,
      );
      expect(
        () => AdminApiKeyCreateRequest(name: 'n', expiresInSeconds: 0),
        throwsFormatException,
      );
      expect(
        () => AdminProjectServiceAccountCreateRequest(
          name: 'n',
          createServiceAccountOnly: true,
          expiresInSeconds: 1,
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'Project access can read managed values but only accepts writable programs',
    () async {
      final org = _org((req) {
        expect(jsonDecode(req.body), {
          'access_programs': {'cyber': 'daybreak_blue'},
        });
        return _json({
          'id': 'p',
          'object': 'organization.project',
          'created_at': 1,
          'access_programs': {'cyber': 'organization_managed'},
          'future': [1],
        });
      });
      final programs = AdminUpdateProjectAccessProgramsParam(
        cyber: 'daybreak_blue',
      );
      final project = await org.projects.update(
        'p',
        AdminProjectUpdateRequest(accessPrograms: programs),
      );
      expect(project.accessPrograms!.cyber, 'organization_managed');
      expect(project.toJson()['future'], [1]);
      expect(() => project.toJson()['id'] = 'changed', throwsUnsupportedError);
      expect(
        () => programs.copyWith(cyber: 'daybreak_red'),
        throwsFormatException,
      );
      expect(
        () => AdminProjectUpdateRequest(
          accessPrograms: programs,
          clearExternalKeyId: true,
        ),
        throwsFormatException,
      );
      expect(
        () => AdminProjectCreateRequest(
          name: 'p',
          geography: 'us',
          residency: 'GLOBAL',
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'Limits distinguish retaining a channel from resetting it to owner only',
    () {
      final limit = AdminUpdateOrganizationSpendLimitBody(
        thresholdAmount: 100,
        currency: 'USD',
        interval: 'month',
      );
      expect(limit.toJson(), isNot(contains('notification_channel')));
      final reset = limit.copyWith(notificationChannel: null);
      expect(reset.copyWith().toJson(), {
        ...limit.toJson(),
        'notification_channel': null,
      });
      expect(reset.copyWith(clearNotificationChannel: false), limit);
      expect(() => limit.copyWith(thresholdAmount: 0), throwsFormatException);
      expect(() => limit.copyWith(currency: 'EUR'), throwsFormatException);
    },
  );
  test(
    'Webhook rotation can omit its body and a dispatched test can fail at destination',
    () async {
      final org = _org((req) {
        expect(req.url.path, contains('webhook_endpoints/a%2Fb/'));
        if (req.url.path.endsWith('rotate_secret')) {
          expect(req.bodyBytes, isEmpty);
          return _json({
            'object': 'webhook_endpoint',
            'name': 'private',
            'url': 'https://example.test',
            'id': 'a/b',
            'created_at': 1,
            'updated_at': null,
            'signing_secret_hint': null,
            'signing_secret': 'private-secret',
            'event_types': ['future'],
          });
        }
        return _json({
          'object': 'webhook_endpoint.test',
          'webhook_endpoint_id': 'a/b',
          'event_type': 'future',
          'success': true,
          'status_code': 502,
        });
      });
      final endpoints = org.webhookEndpoints;
      final rotated = await endpoints.rotateSecret('a/b');
      expect(rotated.signingSecret, 'private-secret');
      expect(rotated.toString(), isNot(contains('private')));
      final result = await endpoints.test(
        'a/b',
        AdminOrganizationTestEndpointBody(eventType: 'future'),
      );
      expect(result.success, isTrue);
      expect(result.receiverSucceeded, isFalse);
      expect(
        () => AdminOrganizationCreateEndpointBody(
          name: 'x',
          url: 'http://example.test',
          eventTypes: const ['x'],
        ),
        throwsFormatException,
      );
      expect(
        () => AdminOrganizationUpdateEndpointBody(eventTypes: const []),
        throwsFormatException,
      );
    },
  );
  test(
    'Reports handle list costs, family lists, single family and source filters',
    () async {
      var count = 0;
      final usage = _org((req) {
        final query = req.url.queryParametersAll;
        expect(query['api_source'], ['agents_api']);
        switch (count++) {
          case 0:
            expect(query['model_families[]'], ['a', 'b']);
          case 1:
            expect(query['model_families'], ['a']);
            expect(query['page'], ['cursor']);
          default:
            expect(req.url.path, endsWith('/completions'));
        }
        return _json({
          'object': 'page',
          'has_more': true,
          'next_page': 'cursor',
          'data': count == 3
              ? <Object>[]
              : [
                  {
                    'object': 'bucket',
                    'start_time': 1,
                    'end_time': 2,
                    'results': [
                      {
                        'object': 'organization.costs.result',
                        'amount': {'value': -1, 'currency': 'usd'},
                        'list_amount': count == 1
                            ? {'value': -2, 'currency': 'usd'}
                            : null,
                        'line_item': null,
                        'project_id': null,
                        'model_family': 'a',
                      },
                    ],
                  },
                ],
        });
      }).usage;
      final first = await usage.costs(
        startTime: 1,
        apiSource: 'agents_api',
        modelFamilies: ['a', 'b'],
        groupBy: ['model_family'],
      );
      final row = first.data.single.results.single;
      expect(row.listAmount!.value, -2);
      expect(row.modelFamily, 'a');
      final second = await usage.costs(
        startTime: 1,
        apiSource: 'agents_api',
        modelFamily: 'a',
        page: first.nextPage,
      );
      expect(second.data.single.results.single.listAmount, isNull);
      await usage.completions(startTime: 1, apiSource: 'agents_api');
      for (final invalid in [
        <String>[],
        [''],
      ]) {
        expect(
          () => usage.costs(startTime: 1, modelFamilies: invalid),
          throwsFormatException,
        );
      }
      expect(
        () => usage.completions(startTime: 1, apiSource: 'unknown'),
        throwsFormatException,
      );
      expect(
        () => usage.images(startTime: 1, bucketWidth: '1h', limit: 169),
        throwsFormatException,
      );
      expect(count, 3);
    },
  );
  test(
    'Reject bad paths, unexpected status, malformed nested rows and post-close use',
    () async {
      final org = _org(
        (req) => req.url.path.endsWith('groups')
            ? _json({
                'object': 'list',
                'data': [1],
                'has_more': false,
                'next': null,
              })
            : _json({
                'object': 'organization.api_key_expiry_policy',
                'max_expiry_seconds': null,
              }, 201),
      );
      expect(() => org.projects.archive('..'), throwsFormatException);
      await expectLater(
        org.apiKeyExpiryPolicy.retrieve(),
        throwsA(isA<ParseException>()),
      );
      await expectLater(org.groups.list(), throwsA(isA<ParseException>()));
      final client = OpenAIAdminClient.withApiKey(
        'synthetic',
        httpClient: MockClient((_) async => fail('unexpected request')),
      );
      final users = client.organization.users;
      client.close();
      expect(users.list, throwsStateError);
    },
  );
}
