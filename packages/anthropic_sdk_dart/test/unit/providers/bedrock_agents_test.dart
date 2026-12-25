import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const Map<String, dynamic> _summary = {
  'type': 'agent',
  'version': 2,
  'id': 'a',
  'name': 'notes',
  'model': {'id': 'model'},
  'created_at': _time,
  'updated_at': _time,
  'archived_at': null,
  'resource_arn': 'agent-arn',
};
const _gateway = {
  'type': 'aws_agentcore_gateway',
  'name': 'gw',
  'gateway_arn': 'gateway-arn',
};
const _sandbox = {'type': 'sandbox_path', 'path': '/skills'};
const _mount = {
  'type': 's3_mount',
  's3_uri': 's3://bucket/skills',
  'region': 'us-west-2',
  'mount_path': '/mount',
};
const Map<String, dynamic> _default = {
  'enabled': true,
  'permission_policy': {'type': 'always_ask'},
};
const Map<String, dynamic> _memory = {
  'type': 'memory_toolset_20261030',
  'default_config': _default,
  'configs': [
    {..._default, 'type': 'memory_read', 'name': 'memory_read'},
  ],
};
const Map<String, dynamic> _agent = {
  ..._summary,
  'description': null,
  'system': null,
  'metadata': {'topic': 'notes'},
  'tools': [_memory],
  'skills': [_sandbox, _mount],
  'mcp_servers': [_gateway],
  'created_by': {
    'type': 'iam_user_actor',
    'iam_user_id': 'uid',
    'arn': 'caller-arn',
  },
  'execution_identity': {'type': 'aws_role', 'role_arn': 'role'},
  'multiagent': {
    'type': 'coordinator',
    'agents': [
      {'type': 'agent', 'id': 'worker', 'version': 1},
    ],
  },
};

void main() {
  late MockHttpClient transport;
  late BedrockAgentsResource agents;
  setUp(() {
    transport = MockHttpClient();
    final client = AnthropicBedrockAgentsClient(
      region: 'us-west-2',
      credentials: () => const ClaudeAwsCredentials(
        accessKeyId: 'fixture',
        secretAccessKey: 'test-value',
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
    agents = client.agents;
  });
  void check(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
    String beta = 'managed-agents-2026-04-01',
  }) {
    final r = transport.lastRequest! as http.Request;
    expect(r.method, method);
    expect(r.url.origin, 'https://bedrock.us-west-2.amazonaws.com');
    expect(r.url.path, '/anthropic/v1/agents$path');
    expect(r.url.queryParameters, query);
    expect(r.headers['anthropic-beta'], beta);
    expect(r.headers['anthropic-version'], '2026-10-21');
    expect(
      r.headers['authorization'],
      contains('/us-west-2/bedrock/aws4_request'),
    );
    expect(r.body.isEmpty ? null : jsonDecode(r.body), body);
  }

  test(
    'create signs the AWS role, tools, gateway, skills and coordinator',
    () async {
      transport.queueJsonResponse(_agent);
      final result = await agents.create(
        name: 'notes',
        model: const ModelParamsConfig(
          id: 'model',
          effort: EffortParamsLevel(EffortLevel.high),
        ),
        executionRoleArn: 'role',
        tools: [
          BedrockToolParams(const MCPToolsetParams(mcpServerName: 'gw')),
          BedrockToolParams.memory(
            defaultConfig: const AgentToolsetDefaultConfigParams(
              enabled: true,
              permissionPolicy: AlwaysAskPolicy(),
            ),
            configs: [
              BedrockMemoryToolParams(
                BedrockMemoryTool.read,
                enabled: true,
                permissionPolicy: const AlwaysAskPolicy(),
              ),
            ],
          ),
        ],
        mcpServers: [BedrockGateway(name: 'gw', gatewayArn: 'gateway-arn')],
        skills: [
          BedrockSkill.sandbox('/skills'),
          BedrockSkill.s3(
            s3Uri: 's3://bucket/skills',
            region: 'us-west-2',
            mountPath: '/mount',
          ),
        ],
        multiagent: const MultiagentCoordinatorParams(
          agents: [MultiagentSelfParams()],
        ),
        betas: const ['caller'],
      );
      check(
        'POST',
        '',
        beta: 'caller,managed-agents-2026-04-01',
        body: {
          'name': 'notes',
          'model': {'id': 'model', 'effort': 'high'},
          'execution_identity': {'type': 'aws_role', 'role_arn': 'role'},
          'tools': [
            {'type': 'mcp_toolset', 'mcp_server_name': 'gw'},
            _memory,
          ],
          'mcp_servers': [_gateway],
          'skills': [_sandbox, _mount],
          'multiagent': {
            'type': 'coordinator',
            'agents': [
              {'type': 'self'},
            ],
          },
        },
      );
      expect(result.resourceArn, 'agent-arn');
      expect(result.executionIdentity?.roleArn, 'role');
      expect(result.createdBy?.iamUserId, 'uid');
      expect(result.tools.single.memoryConfigs!.single.name, 'memory_read');
      expect(
        result.tools.single.memoryDefaults!.permissionPolicy,
        isA<AlwaysAskPolicy>(),
      );
      expect(result.skills.last.mountPath, '/mount');
      expect(result.mcpServers.single.gatewayArn, 'gateway-arn');
      expect(result.multiagent, isA<MultiagentCoordinator>());
      expect(result.toJson(), _agent);
    },
  );
  test(
    'updates distinguish clearing from omission and retain older response fields',
    () async {
      transport.queueJsonResponse(
        Map<String, dynamic>.of(_agent)..remove('execution_identity'),
      );
      final agent = await agents.retrieve('x/y', version: 2);
      expect(agent.executionIdentity, isNull);
      check('GET', '/x%2Fy', query: {'version': '2'});
      transport.queueJsonResponse(_agent);
      await agents.update(
        'a',
        version: 2,
        metadata: const {'key': null},
        clearSystem: true,
        clearMultiagent: true,
        skills: const [],
        model: const ModelParamsId(id: 'new'),
      );
      check(
        'POST',
        '/a',
        body: {
          'version': 2,
          'model': 'new',
          'metadata': {'key': null},
          'system': null,
          'multiagent': null,
          'skills': <Object?>[],
        },
      );
      transport.queueJsonResponse({..._agent, 'archived_at': _time});
      expect((await agents.archive('a')).archivedAt, DateTime.parse(_time));
      check('POST', '/a/archive');
    },
  );
  test(
    'list and versions decode summaries, optional continuation and failure',
    () async {
      transport.queueJsonResponse({
        'data': [_summary],
        'next_page': 'next',
      });
      final page = await agents.list(
        createdAtGte: _time,
        createdAtLte: _time,
        includeArchived: true,
        limit: 1,
        page: 'p',
      );
      check(
        'GET',
        '',
        query: {
          'created_at[gte]': _time,
          'created_at[lte]': _time,
          'include_archived': 'true',
          'limit': '1',
          'page': 'p',
        },
      );
      expect(page.nextPage, 'next');
      expect(page.data.single.modelId, 'model');
      transport.queueJsonResponse({
        'data': [_summary],
      });
      expect(
        (await agents.versions('a', limit: 1, page: 'v')).nextPage,
        isNull,
      );
      check('GET', '/a/versions', query: {'page': 'v', 'limit': '1'});
      transport.queueJsonResponse(
        {'message': 'stale version'},
        statusCode: 400,
        headers: {'request-id': 'req'},
      );
      await expectLater(
        agents.update('a', version: 1),
        throwsA(isA<ApiException>().having((e) => e.requestId, 'id', 'req')),
      );
    },
  );
  test('reject requests outside the Bedrock contract before dispatch', () {
    expect(
      () => agents.create(
        name: 'a',
        model: const ModelParamsId(id: 'm'),
        executionRoleArn: '',
      ),
      throwsArgumentError,
    );
    expect(
      () => agents.update(
        'a',
        model: const ModelParamsConfig(id: 'm', inferenceGeo: 'us'),
      ),
      throwsArgumentError,
    );
    expect(
      () => agents.update('a', clearSystem: true, system: 'prompt'),
      throwsArgumentError,
    );
    expect(
      () => agents.update(
        'a',
        multiagent: const MultiagentCoordinatorParams(
          agents: [MultiagentSelfParams(), MultiagentSelfParams()],
        ),
      ),
      throwsArgumentError,
    );
    expect(
      () => BedrockToolParams(
        const AgentToolset20260401Params(configs: [WebFetchToolConfigParams()]),
      ),
      throwsArgumentError,
    );
    expect(
      () => agents.update(
        'a',
        mcpServers: [BedrockGateway(name: 'gw', gatewayArn: 'gateway-arn')],
        tools: const [],
      ),
      throwsArgumentError,
    );
    expect(transport.requests, isEmpty);
  });
  test(
    'reject malformed replies and retain future tool and skill variants',
    () {
      expect(
        () => BedrockAgent.fromJson(
          Map<String, dynamic>.of(_agent)..['type'] = 'session',
        ),
        throwsFormatException,
      );
      expect(
        () => BedrockSkill.fromJson(const {'type': 's3_mount'}),
        throwsFormatException,
      );
      final json = {
        ..._agent,
        'tools': [
          {'type': 'future', 'extra': true},
        ],
        'skills': [
          {'type': 'future', 'extra': true},
        ],
      };
      final result = BedrockAgent.fromJson(json);
      expect(result.toJson(), json);
      expect(result.tools.single.tool, isA<UnknownAgentTool>());
      expect(
        () => agents.update('a', skills: result.skills),
        throwsArgumentError,
      );
    },
  );
}
