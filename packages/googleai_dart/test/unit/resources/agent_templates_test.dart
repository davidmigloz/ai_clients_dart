import 'dart:convert';

import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const parent = 'projects/project/locations/global';
  const version = 'notes@v1';
  final created = DateTime.utc(2026, 12, 25);
  late GoogleAIClient client;
  late AgentTemplatesResource templates;
  late List<http.Request> sent;

  setUp(() {
    sent = [];
    final transport = MockClient((request) async {
      sent.add(request);
      final isTemplate = request.url.pathSegments.contains('templates');
      final record = <String, dynamic>{
        'id': isTemplate ? version : 'agent',
        if (isTemplate) ...{
          'create_time': created.toIso8601String(),
          'environment': {'type': 'remote'},
          'tools': [
            {'type': 'google_search'},
          ],
        } else ...{
          'environment_id': 'assigned',
          'template': version,
        },
        'description': 'Résumé',
      };
      if (request.method == 'DELETE') return http.Response('', 204);
      final listing =
          request.method == 'GET' &&
          request.url.pathSegments.last ==
              (isTemplate ? 'templates' : 'agents');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(
            listing
                ? {
                    if (isTemplate)
                      'agent_templates': [record]
                    else
                      'agents': [record],
                    'next_page_token': 'more',
                  }
                : record,
          ),
        ),
        200,
      );
    });
    client = GoogleAIClient(
      config: const GoogleAIConfig(
        authProvider: ApiKeyProvider('dev', placement: AuthPlacement.header),
        interactionsApiVersion: ApiVersion.v1,
        defaultHeaders: {'api-revision': 'old'},
      ),
      httpClient: transport,
    );
    templates = client.agents.templates;
    addTearDown(transport.close);
    addTearDown(client.close);
  });
  void check(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) {
    final r = sent.removeAt(0);
    expect(r.method, method);
    expect(r.url.pathSegments, [
      'v1beta',
      'agents',
      if (path.isNotEmpty) ...path.split('/'),
    ]);
    expect(r.url.queryParameters, query);
    expect(r.headers['api-revision'], '2026-05-20');
    expect(r.headers['x-goog-api-key'], 'dev');
    if (body != null) {
      expect(r.headers['content-type'], startsWith('application/json'));
      expect(jsonDecode(r.body), body);
    } else {
      expect(r.body, isEmpty);
    }
  }

  test('versioned template lifecycle and pagination', () async {
    final result = await templates.create(
      template: AgentTemplate(
        id: 'notes',
        fromAgent: 'agent',
        createTime: created,
      ),
    );
    check('POST', 'templates', body: {'id': 'notes', 'from_agent': 'agent'});
    expect(result.id, version);
    expect(result.createTime, created);
    expect(result.copyWith(createTime: null).createTime, isNull);
    expect(
      AgentTemplate.fromJson(result.toJson()).tools!.single,
      isA<GoogleSearchTool>(),
    );
    final page = await templates.list(pageSize: 1, pageToken: 'a+b');
    check('GET', 'templates', query: {'page_size': '1', 'page_token': 'a+b'});
    expect(page.nextPageToken, 'more');
    expect(page.agentTemplates!.single.description, 'Résumé');
    expect(
      ListAgentTemplatesResponse.fromJson(
        page.copyWith().toJson(),
      ).agentTemplates!.single.id,
      version,
    );
    expect((await templates.get(version)).environment!.type, 'remote');
    check('GET', 'templates/$version');
    final changed = await templates.update(
      'notes',
      template: AgentTemplate(description: 'new', createTime: created),
      updateMask: 'description',
    );
    check(
      'PATCH',
      'templates/notes',
      query: {'update_mask': 'description'},
      body: {'description': 'new'},
    );
    expect(changed.id, version);
    await templates.delete('notes');
    check('DELETE', 'templates/notes');
    expect(sent, isEmpty);
  });
  test(
    'agent writes separate provisioned IDs and create-only environments',
    () async {
      final agent = await client.agents.create(
        parent: parent,
        agent: const Agent(
          template: version,
          environment: EnvironmentConfigOrId.id('seed'),
          environmentId: 'old',
        ),
      );
      check(
        'POST',
        '',
        query: {'parent': parent},
        body: {'template': version, 'environment': 'seed'},
      );
      expect(agent.environmentId, 'assigned');
      expect(
        Agent.fromJson(agent.toJson()).copyWith().environmentId,
        'assigned',
      );
      expect(agent.copyWith(environmentId: null).environmentId, isNull);
      final list = await client.agents.list(template: version, parent: parent);
      check('GET', '', query: {'template': version, 'parent': parent});
      expect(list.agents!.single.template, version);
      final updated = await client.agents.update(
        'agent',
        agent: agent.copyWith(template: null),
        updateMask: 'description',
      );
      check(
        'PATCH',
        'agent',
        query: {'update_mask': 'description'},
        body: {'description': 'Résumé'},
      );
      expect(updated.id, 'agent');
    },
  );
  test('ambiguous writes and invalid paths fail before dispatch', () async {
    await expectLater(
      templates.update('a', template: const AgentTemplate(id: 'b')),
      throwsArgumentError,
    );
    await expectLater(
      templates.update('a', template: const AgentTemplate(fromAgent: 'b')),
      throwsArgumentError,
    );
    await expectLater(templates.get('..'), throwsArgumentError);
    await expectLater(
      client.agents.update(
        'a',
        agent: const Agent(environment: EnvironmentConfigOrId.id('env')),
      ),
      throwsArgumentError,
    );
    await expectLater(
      client.agents.create(
        agent: const Agent(
          environment: EnvironmentConfigOrId.id('a'),
          baseEnvironment: EnvironmentConfigOrId.id('b'),
        ),
      ),
      throwsArgumentError,
    );
    expect(sent, isEmpty);
  });

  test('new agent features require Developer beta before dispatch', () async {
    for (final config in [
      const GoogleAIConfig(apiVersion: ApiVersion.v1),
      GoogleAIConfig.vertexAI(
        projectId: 'p',
        authProvider: const BearerTokenProvider('oauth'),
      ),
    ]) {
      final transport = MockClient((_) async => fail('unexpected request'));
      final other = GoogleAIClient(config: config, httpClient: transport);
      addTearDown(transport.close);
      addTearDown(other.close);
      await expectLater(other.agents.templates.list(), throwsUnsupportedError);
      await expectLater(
        other.agents.update('id', agent: const Agent()),
        throwsUnsupportedError,
      );
      await expectLater(
        other.agents.list(template: 'a'),
        throwsUnsupportedError,
      );
      await expectLater(
        other.agents.create(agent: const Agent(template: 'a')),
        throwsUnsupportedError,
      );
    }
  });
  test('unknown nested tool and agent settings are archival only', () async {
    for (final json in <Map<String, dynamic>>[
      {
        'agent_config': {'type': 'future', 'extra': true},
      },
      {
        'tools': [
          {'type': 'future', 'extra': true},
        ],
      },
    ]) {
      final template = AgentTemplate.fromJson(json);
      expect(template.copyWith().toJson(), json);
      expect(Agent.fromJson(json).copyWith().toJson(), json);
      await expectLater(
        templates.create(template: template),
        throwsUnsupportedError,
      );
      await expectLater(
        templates.update('a', template: template),
        throwsUnsupportedError,
      );
      await expectLater(
        client.agents.create(agent: Agent.fromJson(json)),
        throwsUnsupportedError,
      );
      await expectLater(
        client.agents.update('a', agent: Agent.fromJson(json)),
        throwsUnsupportedError,
      );
    }
    expect(sent, isEmpty);
  });
}
