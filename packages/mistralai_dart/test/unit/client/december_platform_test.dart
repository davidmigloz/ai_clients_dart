import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

void main() {
  late List<http.Request> calls;
  late MistralAdminClient admin;
  late MistralClient client;
  Object? response;
  setUp(() {
    calls = [];
    response = null;
    final mock = MockClient((request) async {
      calls.add(request);
      return response == null
          ? http.Response('', 204)
          : http.Response(jsonEncode(response), 200);
    });
    admin = MistralAdminClient.withApiKey('admin', httpClient: mock);
    client = MistralClient.withApiKey('workspace', httpClient: mock);
  });
  tearDown(() {
    client.close();
    admin.close();
  });

  test(
    'spending cap, limits, usage and exemptions use the isolated Admin transport',
    () async {
      final spending = admin.spending;
      const page = {'page': 1, 'page_size': 20, 'total': 0};
      const audit = {
        'locked': false,
        'set_by_actor_type': 'HUMAN',
        'set_by_actor_metadata': {'name': 'user'},
        'starts_at': 'now',
        'updated_at': 'now',
      };
      const limit = {
        ...audit,
        'id': 'id',
        'scope': 'org',
        'amount': 100,
        'target': {'type': 'organization'},
        'anchor': 'calendar',
        'anchor_at': null,
        'currency': 'EUR',
        'email_admins': false,
        'email_user': true,
        'group_kind': null,
        'period': 'month',
        'period_count': 1,
        'product': 'all',
        'resets_at': null,
        'subject_id': null,
        'used': 1.5,
      };
      const exemption = {
        ...audit,
        'id': 'e',
        'target': {'type': 'user', 'id': 'u'},
      };
      response = {
        ...page,
        'seats': <Object>[],
        'api_amount': null,
        'currency': 'EUR',
        'removed_seats_used': null,
        'resets_at': 'later',
        'unassigned_seats': null,
        'merged': true,
        'vibe_amount': null,
      };
      final budgets = await spending.listSeatBudgets(userIds: ['a', 'b']);
      expect(budgets.merged, isTrue);
      expect(
        () => AdminSeatBudgets.fromJson({...budgets.toJson(), 'merged': null}),
        throwsA(isA<TypeError>()),
      );
      expect(budgets.copyWith().toJson()['merged'], isTrue);
      expect(budgets.copyWith(merged: false), isNot(budgets));
      expect(
        AdminSeatBudgets.fromJson(budgets.toJson()..remove('merged')).merged,
        isFalse,
      );
      expect(calls.last.url.queryParametersAll['user_id'], ['a', 'b']);
      response = {
        'limits': {
          'completion': {
            'monthly_limit_reached': false,
            'no_monthly_limit': false,
            'total_usage': 2,
            'usage': 1,
            'usage_limit': 100,
            'vibe_usage': 1,
          },
          'currency': 'EUR',
          'last_payment_failure': false,
          'last_payment_failure_protection': true,
        },
      };
      final cap = await spending.getCap();
      expect(SpendingCap.fromJson(cap.toJson()), cap.copyWith());
      expect(calls.last.body, isEmpty);
      expect(calls.last.url.queryParameters, isEmpty);
      await spending.updateCap(
        request: const UpdateSpendingCapRequest(amount: 100),
      );
      expect(jsonDecode(calls.last.body), {'amount': 100});
      response = limit;
      final created = await spending.createLimit(
        request: const CreateAdminLimitRequest(
          amount: 100,
          period: 'month',
          target: SpendingLimitTarget(type: 'organization'),
        ),
      );
      expect(jsonDecode(calls.last.body), {
        'amount': 100,
        'period': 'month',
        'target': {'type': 'organization'},
      });
      expect(created.toJson(), limit);
      expect(await spending.getLimit(limitId: 'a/b'), created);
      await spending.updateLimit(
        limitId: 'id',
        request: const UpdateAdminLimitRequest(emailAdmins: false),
      );
      expect(jsonDecode(calls.last.body), {'email_admins': false});
      response = {
        ...page,
        'limits': [limit],
      };
      final listed = await spending.listLimits(scope: 'org', pageSize: 20);
      expect(calls.last.url.queryParameters, {
        'scope': 'org',
        'page_size': '20',
      });
      response = {
        'limits': [limit],
      };
      expect(
        (await spending.listAppliedLimits(userId: 'u')).limits,
        listed.limits,
      );
      expect(calls.last.url.queryParameters, {'user_id': 'u'});
      response = {...page, 'users': <Object>[]};
      await spending.listUserUsage(limitId: 'id', userIds: ['u']);
      response = {...page, 'api_keys': <Object>[]};
      await spending.listApiKeyUsage(limitId: 'id', apiKeyIds: ['one', 'two']);
      expect(calls.last.url.queryParametersAll['api_key_id'], ['one', 'two']);
      response = {
        'limit_id': 'id',
        'used': null,
        'resets_at': null,
        'currency': 'EUR',
      };
      expect((await spending.getSpend(limitId: 'id')).used, isNull);
      response = exemption;
      final free = await spending.createExemption(
        request: const CreateAdminExemptionRequest(
          target: SpendingExemptionTarget(type: 'user', id: 'u'),
        ),
      );
      expect(await spending.getExemption(exemptionId: 'e'), free);
      response = {
        ...page,
        'exemptions': [exemption],
      };
      expect((await spending.listExemptions()).exemptions, [free]);
      response = null;
      await spending.deleteExemption(exemptionId: 'e');
      await spending.deleteLimit(limitId: 'id');
      expect(calls.map((r) => '${r.method} ${r.url.path}'), [
        'GET /v1/admin/budget/seats',
        'GET /v1/admin/spending-cap',
        'POST /v1/admin/spending-cap',
        'POST /v1/admin/spending-limits',
        'GET /v1/admin/spending-limits/a%2Fb',
        'PATCH /v1/admin/spending-limits/id',
        'GET /v1/admin/spending-limits',
        'GET /v1/admin/spending-limits/applied',
        'GET /v1/admin/spending-limits/id/users',
        'GET /v1/admin/spending-limits/id/api-keys',
        'GET /v1/admin/spending-limits/id/spend',
        'POST /v1/admin/spending-limits/exemptions',
        'GET /v1/admin/spending-limits/exemptions/e',
        'GET /v1/admin/spending-limits/exemptions',
        'DELETE /v1/admin/spending-limits/exemptions/e',
        'DELETE /v1/admin/spending-limits/id',
      ]);
      for (final r in calls) {
        expect(r.headers['x-api-key'], 'admin');
        expect(r.headers['authorization'], isNull);
      }
    },
  );

  test('missing group scope or anchor fails before dispatch', () {
    expect(
      const SpendingLimitTarget(type: 'user_group', id: 'group').toJson,
      throwsArgumentError,
    );
    expect(
      const CreateAdminLimitRequest(
        amount: 1,
        period: 'week',
        anchor: 'start',
        target: SpendingLimitTarget(type: 'every_user'),
      ).toJson,
      throwsArgumentError,
    );
    expect(
      const UpdateServiceAccountRequest(roleIds: []).toJson,
      throwsArgumentError,
    );
  });
  test('users cursor, single creation and historical key responses', () async {
    response = {
      'invites': <Object>[],
      'members': <Object>[],
      'page': null,
      'page_size': null,
      'total': null,
      'next_cursor': 'next',
    };
    expect((await admin.users.list(cursor: 'a+b')).nextCursor, 'next');
    expect(calls.last.url.queryParameters, {'cursor': 'a+b'});
    response = {
      'uuid': 'u',
      'created_at': 'now',
      'email': 'a@example.test',
      'first_name': null,
      'last_name': null,
      'name': null,
      'oid_id': null,
      'raw_role': 'MEMBER',
      'raw_roles': ['MEMBER'],
      'role': 'Member',
      'roles': ['Member'],
      'role_names': ['member'],
    };
    final user = await admin.users.createSingle(
      request: const CreateAdminUserRequest(
        email: 'a@example.test',
        firstName: 'A',
        lastName: 'B',
      ),
    );
    expect(calls.last.method, 'POST');
    expect(calls.last.headers['x-api-key'], 'admin');
    expect(calls.last.headers['authorization'], isNull);
    expect(user.roleNames, ['member']);
    expect(calls.last.url.path, '/v1/admin/users/single');
    expect(jsonDecode(calls.last.body), isA<Map<String, dynamic>>());
    final key = AdminCreatedApiKey.fromJson(const {
      'key_id': 'k',
      'key': 'secret',
      'created_at': null,
      'expiration_date': null,
      'name': null,
      'hidden_key': '***',
    });
    expect(key.actions.delete, isNull);
    final missingSecret = key.toJson()..['key'] = null;
    expect(
      () => AdminCreatedApiKey.fromJson(missingSecret),
      throwsFormatException,
    );
    final legacy = {...missingSecret, 'actions': const <String, dynamic>{}};
    final restored = AdminCreatedApiKey.fromJson(legacy);
    expect(restored.key, isNull);
    expect(restored.toJson(), legacy);
    expect(AdminCreatedApiKey.fromJson(restored.toJson()), restored);
    expect(key.toString(), isNot(contains('secret')));
    const summary = {
      'key_id': 'k',
      'created_at': null,
      'created_by': null,
      'expiration_date': null,
      'name': null,
      'hidden_key': '***',
      'last_used': null,
      'workspace_id': null,
      'workspace_name': null,
      'product': null,
      'service_account_id': null,
      'user_id': null,
    };
    expect(AdminApiKeySummary.fromJson(summary).toJson(), summary);
  });

  test(
    'service account state, dashboard limits and workspace key self-revocation',
    () async {
      const account = {
        'id': 'a',
        'name': 'A',
        'customer_id': 'c',
        'organization_id': 'o',
        'workspace_id': 'w',
        'created_at': 'now',
        'updated_at': 'now',
        'deleted_at': null,
        'description': null,
        'role_ids': ['r'],
        'kind': 'agent',
        'owner_type': 'user',
        'owner_id': 'u',
        'suspended_at': 'now',
      };
      response = {
        'items': [account],
      };
      await client.serviceAccounts.list(kind: 'agent');
      expect(calls.last.url.queryParameters, {
        'offset': '0',
        'limit': '100',
        'kind': 'agent',
      });
      response = {
        'items': [
          {...account, 'kind': 'app', 'role_ids': null},
        ],
      };
      final apps = await client.serviceAccounts.list(kind: 'app');
      expect(calls.last.url.queryParameters['kind'], 'app');
      expect(apps.items.single.kind, 'app');
      expect(apps.items.single.roleIds, isNull);
      final active = <String, dynamic>{
        ...account,
        'kind': 'service',
        'suspended_at': null,
        'owner_id': null,
        'owner_type': null,
      };
      expect(ServiceAccount.fromJson(active).toJson(), active);
      response = account;
      final suspended = await client.serviceAccounts.suspend(
        serviceAccountId: 'a',
      );
      expect(suspended.suspendedAt, 'now');
      expect(calls.last.method, 'POST');
      expect(calls.last.headers['authorization'], 'Bearer workspace');
      expect(calls.last.headers['x-api-key'], isNull);
      expect(calls.last.url.path, '/v1/service-accounts/a/suspend');
      await client.serviceAccounts.resume(serviceAccountId: 'a');
      expect(calls.last.method, 'POST');
      expect(calls.last.headers['authorization'], 'Bearer workspace');
      expect(calls.last.headers['x-api-key'], isNull);
      expect(calls.last.url.path, '/v1/service-accounts/a/resume');
      await client.serviceAccounts.update(
        serviceAccountId: 'a',
        request: const UpdateServiceAccountRequest(roleIds: ['r']),
      );
      expect(jsonDecode(calls.last.body), {
        'role_ids': ['r'],
      });
      response = {
        'api_keys': <Object>[],
        'blocked': {'api': null, 'vibe': null},
        'user': null,
      };
      expect((await client.billing.getMySpendingLimits()).toJson(), response);
      expect(calls.last.url.path, '/v1/billing/spending-limits/me');
      expect(calls.last.method, 'GET');
      expect(calls.last.headers['x-api-key'], 'workspace');
      expect(calls.last.headers['authorization'], isNull);
      response = null;
      await client.apiKeys.selfRevoke();
      expect(calls.last.url.path, '/v1/api-keys/self-revoke');
      expect(calls.last.method, 'POST');
      expect(calls.last.headers['authorization'], 'Bearer workspace');
      expect(calls.last.body, isEmpty);
    },
  );
  test(
    'gateway confines paths, distinguishes upstream failures and streams MCP',
    () async {
      final raw = MistralClient.withApiKey(
        'workspace',
        baseUrl: 'https://example.test/proxy/?hidden=true',
        defaultHeaders: {'x-proxy-secret': 'example'},
        httpClient: MockClient((r) async {
          calls.add(r);
          return http.Response(
            'error',
            403,
            headers: {
              'proxy-status': r.method == 'GET'
                  ? 'origin; error=denied'
                  : 'proxy; details="a,b", connectors-gateway; error=denied; status-code=123; details="a,b;c"',
            },
          );
        }),
      );
      addTearDown(raw.close);
      final gateway = raw.connectors.gateway(
        connectorIdOrName: 'my service',
        credentialsName: 'test',
      );
      for (final path in [
        '..',
        '../outside',
        '%2e%2e',
        '//other.test',
        r'a\b',
      ]) {
        await expectLater(
          gateway.send('GET', pathSegments: [path]),
          throwsArgumentError,
        );
      }
      await expectLater(
        gateway.send('GET', headers: {'Host': 'other.test'}),
        throwsArgumentError,
      );
      expect(calls, isEmpty);
      final response = await gateway.send(
        'GET',
        pathSegments: ['tasks'],
        query: {
          'tag': ['a', 'b'],
        },
      );
      expect(await response.stream.bytesToString(), 'error');
      expect(
        calls.single.url.path,
        '/proxy/v1/connectors-gateway/my%20service/http/tasks',
      );
      expect(calls.single.url.queryParametersAll, {
        'tag': ['a', 'b'],
      });
      expect(calls.single.headers['x-proxy-secret'], isNull);
      expect(calls.single.headers['authorization'], 'Bearer workspace');
      expect(calls.single.headers['x-credentials-name'], 'test');
      expect(calls.single.followRedirects, isFalse);
      await expectLater(
        gateway.sendMcp('POST', body: utf8.encode('{}')),
        throwsA(
          isA<ConnectorGatewayException>()
              .having((e) => e.details, 'details', 'a,b;c')
              .having((e) => e.proxyStatusCode, 'status', 123),
        ),
      );
      expect(calls.last.url.path, endsWith('/mcp'));
    },
  );

  test('SDK-only connector codes, credentials, grant and budget windows', () {
    expect(
      ConnectorErrorCode.fromJson('service_account_share_not_supported'),
      ConnectorErrorCode.serviceAccountShareNotSupported,
    );
    expect(
      ConnectorErrorCode.fromJson('shared_credentials_ambiguous'),
      ConnectorErrorCode.sharedCredentialsAmbiguous,
    );
    final config = AuthenticationConfiguration.fromJson(const {
      'name': 'test',
      'scope': 'workspace',
      'authentication_type': 'linear_app',
      'scopes_outdated': true,
    });
    expect(config.scopesOutdated, isTrue);
    expect(config.authenticationType, OutboundAuthenticationType.linearApp);
    final grant = OAuthAuthorizationCodeConnectorAuthMethod.fromJson(const {
      'token_endpoint_auth_method': 'client_secret_basic',
      'auth_data': {'client_id': 'id'},
    });
    expect(grant.toJson()['token_endpoint_auth_method'], 'client_secret_basic');
    expect(
      grant
          .copyWith(
            tokenEndpointAuthMethod:
                ConnectorOAuthTokenAuthMethod.privateKeyJwt,
          )
          .toJson,
      throwsArgumentError,
    );
    final detail = BillingBudgetDetail.fromJson(const {
      'reset_at': 'now',
      'usage_percentage': 0,
      'initial_budget': 100,
      'included': true,
      'windows': [
        {
          'name': '5h',
          'amount': 100,
          'resets_at': null,
          'used': 1,
          'usage_percentage': 1,
          'counts_for': 'user',
          'included': true,
        },
      ],
    });
    expect(detail.windows!.single.included, isTrue);
    expect(BillingBudgetDetail.fromJson(detail.toJson()), detail);
  });
  test('single-user validation does not restrict bulk creation', () async {
    const req = CreateAdminUserRequest(
      email: 'a@example.test',
      firstName: 'A',
      lastName: 'B',
      subscriptionTypes: [AdminPlanType.api],
    );
    await expectLater(
      () => admin.users.createSingle(request: req),
      throwsArgumentError,
    );
    await expectLater(
      () => admin.users.createSingle(
        request: req.copyWith(
          subscriptionTypes: null,
          roleNames: const ['member', 'member'],
        ),
      ),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
    expect(req.toJson()['subscription_types'], ['API']);
    expect(
      const CreateAdminLimitRequest(
        amount: 2,
        period: 'none',
        periodCount: 1,
        target: SpendingLimitTarget(type: 'every_user'),
      ).toJson,
      throwsArgumentError,
    );
    expect(
      const CreateAdminLimitRequest(
        amount: 2,
        period: 'month',
        product: 'all',
        target: SpendingLimitTarget(type: 'every_api_key'),
      ).toJson,
      throwsArgumentError,
    );
  });
  test(
    'malformed proxy members stop parsing and status codes are decimal',
    () async {
      var status = 'bad member, connectors-gateway; error=denied';
      final raw = MistralClient.withApiKey(
        'workspace',
        httpClient: MockClient(
          (_) async =>
              http.Response('', 400, headers: {'proxy-status': status}),
        ),
      );
      addTearDown(raw.close);
      final gateway = raw.connectors.gateway(connectorIdOrName: 'test');
      await (await gateway.send('GET')).stream.drain<void>();
      status = 'connectors-gateway; error=denied; status-code=0x10';
      await expectLater(
        gateway.send('GET'),
        throwsA(
          isA<ConnectorGatewayException>().having(
            (e) => e.proxyStatusCode,
            'status',
            isNull,
          ),
        ),
      );
    },
  );
  for (final timeout in [false, true]) {
    test(
      'gateway cleans up late responses after ${timeout ? "timeout" : "cancellation"}',
      () async {
        final transport = _PendingClient();
        final raw = MistralClient(
          config: MistralConfig(
            timeout: Duration(milliseconds: timeout ? 100 : 5000),
          ),
          httpClient: transport,
        );
        addTearDown(raw.close);
        final abort = async.Completer<void>();
        final result = raw.connectors
            .gateway(connectorIdOrName: 'test')
            .sendMcp('GET', abortTrigger: abort.future);
        final request = await transport.started.future;
        if (!timeout) abort.complete();
        await expectLater(
          result,
          throwsA(
            timeout
                ? isA<async.TimeoutException>()
                : isA<http.RequestAbortedException>(),
          ),
        );
        await request.abortTrigger;
        final canceled = async.Completer<void>();
        final stream = async.StreamController<List<int>>(
          onCancel: canceled.complete,
        );
        transport.response.complete(http.StreamedResponse(stream.stream, 200));
        await canceled.future.timeout(const Duration(seconds: 2));
        await stream.close();
        expect(transport.closed, isFalse);
      },
    );
  }
}

class _PendingClient extends http.BaseClient {
  final started = async.Completer<http.AbortableRequest>();
  final response = async.Completer<http.StreamedResponse>();
  bool closed = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    started.complete(request as http.AbortableRequest);
    return response.future;
  }

  @override
  void close() {
    closed = true;
  }
}
