import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart'
    show HealthAlertWebhookEvent, WebhookEvent, WebhookEventType;
import 'package:openai_dart/openai_dart_admin.dart';
import 'package:test/test.dart';

void main() {
  for (final project in [false, true]) {
    test(
      'six public health operations use the correct scope (project=$project)',
      () async {
        final requests = <http.Request>[];
        final client = OpenAIAdminClient.withApiKey(
          'synthetic-admin',
          httpClient: MockClient((req) async {
            requests.add(req);
            expect(req.headers['authorization'], 'Bearer synthetic-admin');
            final value = switch (req.url.pathSegments.last) {
              'notification-fixture' => _notification,
              'alert_rules' when req.method == 'GET' => {
                'object': 'page',
                'data': [_rule],
                'has_more': false,
                'next': null,
              },
              'rule-fixture' when req.method == 'DELETE' => {
                'object': 'health.alert_rule.deleted',
                'id': 'rule-fixture',
                'deleted': true,
              },
              _ => _rule,
            };
            return _json(value);
          }),
        );
        addTearDown(client.close);
        final org = client.organization;
        final scope = project
            ? org.projects.health('project-fixture')
            : org.health;
        final rule = await scope.create(
          CreateHealthAlertRuleRequest(
            name: 'Fixture errors',
            condition: HealthAlertCondition.errorRate(
              threshold: 0.1,
              windowSeconds: 300,
              statusClass: '5xx',
            ),
            notifications: HealthAlertNotifications(webhookEnabled: true),
          ),
        );
        expect(rule.notifications.webhookEnabled, isTrue);
        expect(rule.condition.threshold, 0.1);
        expect(
          (await scope.list(
            enabled: true,
            limit: 3,
            page: 'cursor',
          )).data.single.id,
          rule.id,
        );
        expect((await scope.retrieve(rule.id)).version, 2);
        expect(
          (await scope.update(
            rule.id,
            UpdateHealthAlertRuleRequest(
              expectedVersion: rule.version,
              enabled: false,
            ),
          )).name,
          'Fixture errors',
        );
        final alert = await scope.retrieveAlert('notification-fixture');
        expect(alert.window, (startedAt: 1, endedAt: 300));
        expect(alert.measurement.errorCount, 5);
        expect(
          (await scope.delete(rule.id, expectedVersion: rule.version)).deleted,
          isTrue,
        );
        final path = project
            ? '/v1/organization/projects/project-fixture/health'
            : '/v1/organization/health';
        expect(requests.map((req) => '${req.method} ${req.url.path}'), [
          'POST $path/alert_rules',
          'GET $path/alert_rules',
          'GET $path/alert_rules/rule-fixture',
          'POST $path/alert_rules/rule-fixture',
          'GET $path/alerts/notification-fixture',
          'DELETE $path/alert_rules/rule-fixture',
        ]);
        expect(requests[1].url.queryParameters, {
          'limit': '3',
          'enabled': 'true',
          'page': 'cursor',
        });
        expect(requests.last.url.queryParameters, {'expected_version': '2'});
        expect(jsonDecode(requests[3].body), {
          'expected_version': 2,
          'enabled': false,
        });
      },
    );
  }

  test(
    'cost and completion-window reports retain open billing metadata',
    () async {
      final client = OpenAIAdminClient.withApiKey(
        'synthetic-admin',
        httpClient: MockClient((req) async {
          expect(req.url.queryParametersAll['group_by[]'], [
            'project_id',
            'completion_window',
          ]);
          final results = req.url.path == '/v1/organization/costs'
              ? _cost
              : _usage;
          return _json({
            'object': 'page',
            'has_more': true,
            'next_page': 'next-fixture',
            'data': [
              {
                'object': 'bucket',
                'start_time': 1,
                'end_time': 2,
                'results': [results],
              },
            ],
          });
        }),
      );
      addTearDown(client.close);
      final usage = client.organization.usage;
      final cost = await usage.costs(
        startTime: 1,
        groupBy: const ['project_id', 'completion_window'],
      );
      final billed = cost.data.single.results.single;
      expect(billed.model, 'model-capacity');
      expect(billed.tokenType, 'future-category');
      expect(billed.amount, (value: 1.25, currency: 'usd'));
      expect(billed.completionWindow, '8h');
      final completions = await usage.completions(
        startTime: 1,
        groupBy: const ['project_id', 'completion_window'],
      );
      final totals = completions.data.single.results.single;
      expect(completions.nextPage, 'next-fixture');
      expect(totals.completionWindow, 'unlabeled');
      expect(totals.inputTokens, 12);
      expect(totals.toJson(), _usage);
    },
  );

  test('public health requests reject malformed options before sending', () {
    final client = OpenAIAdminClient.withApiKey(
      'synthetic-admin',
      httpClient: MockClient((_) async => throw StateError('unexpected HTTP')),
    );
    addTearDown(client.close);
    final health = client.organization.health;
    expect(() => health.list(type: 'invalid'), throwsFormatException);
    expect(
      () => health.create(
        CreateHealthAlertRuleRequest.fromJson(const {
          'name': 'fixture',
          'condition': {
            'type': 'error_rate',
            'threshold': 0.1,
            'window_seconds': 301,
          },
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => health.update(
        'fixture',
        UpdateHealthAlertRuleRequest.fromJson(const {
          'expected_version': 1,
          'notifications': {
            'webhook': {'enabled': null},
          },
        }),
      ),
      throwsFormatException,
    );
  });

  test('required response fields are decoded at the HTTP boundary', () async {
    final client = OpenAIAdminClient.withApiKey(
      'synthetic-admin',
      httpClient: MockClient((_) async => _json({'object': 'page'})),
    );
    addTearDown(client.close);
    await expectLater(
      client.organization.health.list(),
      throwsA(isA<Exception>()),
    );
  });

  test('health webhook deliveries retain alert ID and future metadata', () {
    for (final type in [
      WebhookEventType.healthAlertTriggered,
      WebhookEventType.healthAlertResolved,
    ]) {
      final wire = {
        'object': 'event',
        'type': type.value,
        'id': 'delivery-fixture',
        'created_at': 7,
        'data': {'id': 'notification-fixture', 'future': true},
      };
      final event = WebhookEvent.fromJson(wire) as HealthAlertWebhookEvent;
      expect(event.data.id, 'notification-fixture');
      expect(event.isResolved, type == WebhookEventType.healthAlertResolved);
      expect(event.toJson(), wire);
      expect(event.toString(), isNot(contains('notification-fixture')));
    }
  });
}

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

const Map<String, Object?> _notification = {
  'id': 'notification-fixture',
  'object': 'health.alert',
  'type': 'triggered',
  'alert_rule_id': 'rule-fixture',
  'occurred_at': 300,
  'created_at': 301,
  'dimensions': {
    'project_id': 'project-fixture',
    'model': null,
    'service_tier': null,
  },
  'window': {'started_at': 1, 'ended_at': 300},
  'measurement': {
    'type': 'error_rate',
    'value': 0.2,
    'threshold': 0.1,
    'request_count': 25,
    'error_count': 5,
  },
};

const Map<String, Object?> _rule = {
  'id': 'rule-fixture',
  'object': 'health.alert_rule',
  'organization_id': 'org-fixture',
  'name': 'Fixture errors',
  'enabled': true,
  'condition': {
    'type': 'error_rate',
    'threshold': 0.1,
    'window_seconds': 300,
    'status_class': '5xx',
    'status_codes': null,
  },
  'filters': {
    'project_ids': <String>[],
    'models': <String>[],
    'service_tiers': <String>[],
    'observability_tags': <String>[],
  },
  'notifications': {
    'webhook': {'enabled': true},
    'email': {
      'enabled': false,
      'org_owners': false,
      'project_owners': false,
      'addresses': <String>[],
    },
  },
  'version': 2,
  'created_at': 1,
  'updated_at': 2,
};

const Map<String, Object?> _cost = {
  'object': 'organization.costs.result',
  'amount': {'value': 1.25, 'currency': 'usd'},
  'project_id': 'project-fixture',
  'line_item': 'fixture line item',
  'model': 'model-capacity',
  'token_type': 'future-category',
  'completion_window': '8h',
};

const Map<String, Object?> _usage = {
  'object': 'organization.usage.completions.result',
  'input_tokens': 12,
  'output_tokens': 4,
  'num_model_requests': 1,
  'project_id': 'project-fixture',
  'completion_window': 'unlabeled',
};
