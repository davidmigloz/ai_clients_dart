import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

/// Fixture helpers for managed agents API responses.
class ManagedAgentsFixtures {
  ManagedAgentsFixtures._();

  static Map<String, dynamic> agent({
    String id = 'agent_test123',
    int version = 1,
    String name = 'Test Agent',
  }) {
    return {
      'id': id,
      'type': 'agent',
      'version': version,
      'name': name,
      'description': 'A test agent',
      'model': {'id': 'claude-sonnet-4-5', 'type': 'model'},
      'system': 'You are a helpful assistant.',
      'tools': <Map<String, dynamic>>[],
      'mcp_servers': <Map<String, dynamic>>[],
      'skills': <Map<String, dynamic>>[],
      'metadata': <String, String>{},
      'created_at': '2026-04-01T00:00:00Z',
      'updated_at': '2026-04-01T00:00:00Z',
      'archived_at': null,
    };
  }

  static Map<String, dynamic> session({
    String id = 'session_test123',
    String status = 'idle',
    String agentId = 'agent_test123',
  }) {
    return {
      'id': id,
      'type': 'session',
      'status': status,
      'agent': {
        'id': agentId,
        'type': 'agent',
        'version': 1,
        'name': 'Test Agent',
        'model': {'id': 'claude-sonnet-4-5', 'type': 'model'},
        'mcp_servers': <Map<String, dynamic>>[],
        'skills': <Map<String, dynamic>>[],
        'tools': <Map<String, dynamic>>[],
      },
      'environment_id': 'env_test123',
      'title': null,
      'metadata': <String, String>{},
      'resources': <Map<String, dynamic>>[],
      'vault_ids': <String>[],
      'stats': {'active_seconds': 0, 'duration_seconds': 0},
      'usage': {
        'input_tokens': 0,
        'output_tokens': 0,
        'cache_read_input_tokens': 0,
        'cache_creation_input_tokens': 0,
      },
      'created_at': '2026-04-01T00:00:00Z',
      'updated_at': '2026-04-01T00:00:00Z',
      'archived_at': null,
    };
  }

  static Map<String, dynamic> vault({
    String id = 'vault_test123',
    String displayName = 'Test Vault',
  }) {
    return {
      'id': id,
      'type': 'vault',
      'display_name': displayName,
      'metadata': <String, String>{},
      'created_at': '2026-04-01T00:00:00Z',
      'updated_at': '2026-04-01T00:00:00Z',
      'archived_at': null,
    };
  }

  static Map<String, dynamic> credential({
    String id = 'cred_test123',
    String vaultId = 'vault_test123',
  }) {
    return {
      'id': id,
      'type': 'vault_credential',
      'vault_id': vaultId,
      'display_name': 'Test Credential',
      'auth': {
        'type': 'static_bearer',
        'mcp_server_url': 'https://mcp.example.com',
        'token_hint': '****abcd',
      },
      'metadata': <String, String>{},
      'created_at': '2026-04-01T00:00:00Z',
      'updated_at': '2026-04-01T00:00:00Z',
      'archived_at': null,
    };
  }

  static Map<String, dynamic> credentialValidation({
    String credentialId = 'cred_test123',
    String vaultId = 'vault_test123',
    String status = 'valid',
  }) {
    return {
      'type': 'vault_credential_validation',
      'credential_id': credentialId,
      'vault_id': vaultId,
      'status': status,
      'validated_at': '2026-04-01T00:00:00Z',
      'has_refresh_token': true,
      'mcp_probe': {
        'method': 'initialize',
        'http_response': {
          'status_code': 200,
          'content_type': 'application/json',
          'body': '{}',
          'body_truncated': false,
        },
      },
      'refresh': null,
    };
  }

  static Map<String, dynamic> sessionEvent({
    String type = 'user.message',
    String id = 'event_test123',
  }) {
    return {
      'type': type,
      'id': id,
      'content': [
        {'type': 'text', 'text': 'Hello'},
      ],
      'processed_at': '2026-04-01T00:00:00Z',
    };
  }

  static Map<String, dynamic> sessionThread({
    String id = 'sthr_test123',
    String sessionId = 'session_test123',
    String status = 'running',
  }) {
    return {
      'id': id,
      'type': 'session_thread',
      'session_id': sessionId,
      'status': status,
      'agent': {
        'id': 'agent_test123',
        'type': 'agent',
        'version': 1,
        'name': 'Test Agent',
        'model': {'id': 'claude-sonnet-4-5', 'type': 'model'},
        'mcp_servers': <Map<String, dynamic>>[],
        'skills': <Map<String, dynamic>>[],
        'tools': <Map<String, dynamic>>[],
      },
      'parent_thread_id': null,
      'created_at': '2026-04-01T00:00:00Z',
      'updated_at': '2026-04-01T00:00:00Z',
      'archived_at': null,
      'usage': null,
      'stats': null,
    };
  }

  static Map<String, dynamic> sessionThreadCreatedEvent({
    String id = 'event_test_thread',
    String sessionThreadId = 'sthr_test123',
    String agentName = 'Test Agent',
  }) {
    return {
      'type': 'session.thread_created',
      'id': id,
      'agent_name': agentName,
      'session_thread_id': sessionThreadId,
      'processed_at': '2026-04-01T00:00:00Z',
    };
  }
}

void main() {
  test('public tool event subclasses keep permission getter behavior', () {
    final tool = _TypedPermissionOverride();
    expect(tool.evaluatedPermission, AgentEvaluatedPermission.allow);
    expect(tool.toJson()['evaluated_permission'], 'allow');
    expect(tool.copyWith().rawEvaluatedPermission, 'allow');

    final mcp = _RawPermissionOverride();
    expect(mcp.evaluatedPermission, AgentEvaluatedPermission.unknown);
    expect(mcp.toJson()['evaluated_permission'], 'future_permission');
    expect(mcp.copyWith().rawEvaluatedPermission, 'future_permission');
  });

  group('public constructor invariants', () {
    final time = DateTime.utc(2026, 11, 11);

    test('session status cannot disagree with a raw constructor argument', () {
      final session = Session.fromJson(
        ManagedAgentsFixtures.session(status: 'future_session_status'),
      );
      final sessionArgs = <Symbol, Object?>{
        #id: session.id,
        #status: SessionStatus.running,
        #agent: session.agent,
        #environmentId: session.environmentId,
        #title: null,
        #metadata: const <String, String>{},
        #resources: const <SessionResource>[],
        #vaultIds: const <String>[],
        #stats: session.stats,
        #usage: session.usage,
        #createdAt: time,
        #updatedAt: time,
        #archivedAt: null,
      };
      final constructed =
          _withoutPrivateArguments(Session.new, sessionArgs, const {
                #rawStatus: 'terminated',
              })
              as Session;
      expect(constructed.toJson()['status'], 'running');
      expect(session.status, SessionStatus.unknown);
      expect(session.copyWith().rawStatus, 'future_session_status');
      expect(session.copyWith(status: SessionStatus.idle).rawStatus, 'idle');

      final thread = SessionThread.fromJson({
        ...ManagedAgentsFixtures.sessionThread(status: 'future_thread_status'),
        'workflow_run_id': null,
      });
      final threadArgs = <Symbol, Object?>{
        #id: thread.id,
        #sessionId: thread.sessionId,
        #status: SessionStatus.running,
        #agent: thread.agent,
        #parentThreadId: null,
        #createdAt: time,
        #updatedAt: time,
        #archivedAt: null,
        #usage: null,
        #stats: null,
      };
      final constructedThread =
          _withoutPrivateArguments(SessionThread.new, threadArgs, const {
                #rawStatus: 'terminated',
                #includeNullWorkflowRunId: true,
              })
              as SessionThread;
      expect(constructedThread.toJson()['status'], 'running');
      expect(constructedThread.toJson(), isNot(contains('workflow_run_id')));
      expect(thread.status, SessionStatus.unknown);
      expect(thread.copyWith().toJson(), containsPair('workflow_run_id', null));
      expect(thread.copyWith().rawStatus, 'future_thread_status');
    });

    test(
      'tool events accept typed permissions and preserve parsed wire values',
      () {
        final arguments = <Symbol, Object?>{
          #id: 'evt_fixture',
          #name: 'fetch',
          #input: const <String, Object?>{},
          #evaluatedPermission: AgentEvaluatedPermission.allow,
          #processedAt: time,
        };
        final tool =
            _withoutPrivateArguments(AgentToolUseEvent.new, arguments, const {
                  #rawEvaluatedPermission: 'deny',
                })
                as AgentToolUseEvent;
        final mcp =
            _withoutPrivateArguments(
                  AgentMcpToolUseEvent.new,
                  {...arguments, #mcpServerName: 'fixture'},
                  const {#rawEvaluatedPermission: 'deny'},
                )
                as AgentMcpToolUseEvent;
        expect(tool.toJson()['evaluated_permission'], 'allow');
        expect(mcp.toJson()['evaluated_permission'], 'allow');

        final parsedTool = AgentToolUseEvent.fromJson({
          ...tool.toJson(),
          'evaluated_permission': 'future_permission',
        });
        final parsedMcp = AgentMcpToolUseEvent.fromJson({
          ...mcp.toJson(),
          'evaluated_permission': 'future_permission',
        });
        expect(
          parsedTool.evaluatedPermission,
          AgentEvaluatedPermission.unknown,
        );
        expect(parsedMcp.evaluatedPermission, AgentEvaluatedPermission.unknown);
        expect(
          parsedTool.copyWith().rawEvaluatedPermission,
          'future_permission',
        );
        expect(
          parsedMcp.copyWith().rawEvaluatedPermission,
          'future_permission',
        );
        expect(
          parsedTool
              .copyWith(evaluatedPermission: AgentEvaluatedPermission.ask)
              .rawEvaluatedPermission,
          'ask',
        );
        expect(
          parsedMcp.copyWith(evaluatedPermission: null).toJson(),
          isNot(contains('evaluated_permission')),
        );
      },
    );

    test('public event constructors preserve canonical defaults', () {
      final base = <Symbol, Object?>{#id: 'evt_fixture', #processedAt: time};
      final thread = {
        ...base,
        #agentName: 'agent',
        #sessionThreadId: 'sthr_id',
      };
      final idle =
          _withoutPrivateArguments(
                SessionStatusIdleEvent.new,
                {...base, #stopReason: const SessionEndTurn()},
                const {#includeNullStopDetails: true},
              )
              as SessionStatusIdleEvent;
      final threadIdle =
          _withoutPrivateArguments(
                SessionThreadStatusIdleEvent.new,
                {...thread, #stopReason: const SessionEndTurn()},
                const {#includeNullStopDetails: true},
              )
              as SessionThreadStatusIdleEvent;
      final created =
          _withoutPrivateArguments(
                SessionThreadCreatedEvent.new,
                thread,
                const {#includeNullWorkflowRunId: true},
              )
              as SessionThreadCreatedEvent;
      expect(idle.toJson(), isNot(contains('stop_details')));
      expect(threadIdle.toJson(), isNot(contains('stop_details')));
      expect(created.toJson(), isNot(contains('workflow_run_id')));
      expect(
        SessionStatusIdleEvent.fromJson({
          ...idle.toJson(),
          'stop_details': null,
        }).copyWith().toJson(),
        containsPair('stop_details', null),
      );
      expect(
        SessionThreadStatusIdleEvent.fromJson({
          ...threadIdle.toJson(),
          'stop_details': null,
        }).copyWith().toJson(),
        containsPair('stop_details', null),
      );
      expect(
        SessionThreadCreatedEvent.fromJson({
          ...created.toJson(),
          'workflow_run_id': null,
        }).copyWith().toJson(),
        containsPair('workflow_run_id', null),
      );
    });

    test(
      'web fetch response constructor emits its canonical nullable field',
      () {
        final config =
            _withoutPrivateArguments(
                  WebFetchToolConfig.new,
                  const {
                    #enabled: true,
                    #permissionPolicy: AlwaysAllowPolicy(),
                  },
                  const {#includeNullUrlSources: false},
                )
                as WebFetchToolConfig;
        expect(config.toJson(), containsPair('url_sources', null));
        final legacy = WebFetchToolConfig.fromJson(
          config.toJson()..remove('url_sources'),
        );
        expect(legacy.copyWith().toJson(), isNot(contains('url_sources')));
        expect(
          WebFetchToolConfig.fromJson(config.toJson()).copyWith().toJson(),
          containsPair('url_sources', null),
        );
      },
    );
  });

  late MockHttpClient mockHttpClient;
  late AnthropicClient client;

  setUp(() {
    mockHttpClient = MockHttpClient();
    client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('test-api-key'),
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: mockHttpClient,
    );
  });

  tearDown(() {
    client.close();
  });

  test(
    'agent create copies untyped empty collections into its request',
    () async {
      const original = CreateAgentParams(
        name: 'Agent',
        model: ModelParamsId(id: 'claude-sonnet-5'),
        tools: [AgentToolset20260401Params()],
        metadata: {'key': 'value'},
      );
      expect(original.copyWith().toJson(), original.toJson());
      expect(original.copyWith(tools: null).toJson(), isNot(contains('tools')));

      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.agent());
      await client.agents.create(
        original.copyWith(tools: [], mcpServers: [], skills: [], metadata: {}),
      );
      final request = mockHttpClient.lastRequest!;
      final body =
          jsonDecode((request as dynamic).body as String)
              as Map<String, dynamic>;
      expect(body['tools'], isEmpty);
      expect(body['mcp_servers'], isEmpty);
      expect(body['skills'], isEmpty);
      expect(body['metadata'], isEmpty);
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    },
  );

  group('Current Managed Agents configuration', () {
    const beta = 'managed-agents-2026-04-01';
    const arn = 'arn:aws:iam::123456789012:role/AgentRunner';
    const identity = {'type': 'aws_role', 'role_arn': arn};

    test(
      'agent create and update send execution identity and reset explicitly',
      () async {
        mockHttpClient
          ..queueJsonResponse({
            ...ManagedAgentsFixtures.agent(),
            'execution_identity': identity,
          })
          ..queueJsonResponse({
            ...ManagedAgentsFixtures.agent(version: 2),
            'execution_identity': {'type': 'service_account'},
          });
        final agent = await client.agents.create(
          const CreateAgentParams(
            name: 'AWS agent',
            model: ModelParamsId(id: 'claude-sonnet-5-5'),
            executionIdentity: AgentExecutionIdentity.awsRole(arn),
          ),
        );
        expect(agent.executionIdentity?.roleArn, arn);
        expect(agent.toJson()['execution_identity'], identity);
        expect(
          agent.copyWith(executionIdentity: null).executionIdentity,
          isNull,
        );
        final reset = await client.agents.update(
          agent.id,
          const UpdateAgentParams(executionIdentity: null),
        );
        expect(
          reset.executionIdentity,
          const AgentExecutionIdentity.serviceAccount(),
        );
        expect(
          const UpdateAgentParams().toJson(),
          isNot(contains('execution_identity')),
        );
        final create = mockHttpClient.requests.first;
        final update = mockHttpClient.requests.last;
        expect(create.url.path, '/v1/agents');
        expect(update.url.path, '/v1/agents/${agent.id}');
        expect(create.headers['anthropic-beta'], beta);
        expect(update.headers['anthropic-beta'], beta);
        expect(
          (jsonDecode((create as dynamic).body as String)
              as Map<String, dynamic>)['execution_identity'],
          identity,
        );
        expect(jsonDecode((update as dynamic).body as String), {
          'execution_identity': null,
        });
        final unchanged = UpdateAgentParams.fromJson(const {});
        final cleared = UpdateAgentParams.fromJson(const {
          'execution_identity': null,
        });
        expect(unchanged, isNot(cleared));
        expect(cleared.copyWith().toJson(), {'execution_identity': null});
      },
    );

    test(
      'session and thread snapshots carry identity and thread status filters',
      () async {
        final session = ManagedAgentsFixtures.session();
        final sessionAgent = Map<String, dynamic>.of(
          session['agent'] as Map<String, dynamic>,
        );
        session['agent'] = sessionAgent..['execution_identity'] = identity;
        final thread = ManagedAgentsFixtures.sessionThread(
          status: 'future_status',
        );
        final threadAgent = Map<String, dynamic>.of(
          thread['agent'] as Map<String, dynamic>,
        );
        thread['agent'] = threadAgent..['execution_identity'] = identity;
        mockHttpClient
          ..queueJsonResponse(session)
          ..queueJsonResponse({
            'data': [thread],
            'next_page': 'page_next',
          })
          ..queueJsonResponse({
            'data': <Map<String, dynamic>>[],
            'next_page': null,
          });
        final loaded = await client.sessions.retrieve('session_test123');
        final threads = client.sessions.threads(loaded.id);
        const statuses = [SessionStatus.idle, SessionStatus.running];
        final first = await threads.list(limit: 1, statuses: statuses);
        final next = await threads.list(
          limit: 1,
          statuses: statuses,
          page: first.nextPage,
        );

        expect(loaded.agent.executionIdentity?.roleArn, arn);
        expect(
          (first.data.single.agent as SessionThreadAgent)
              .executionIdentity
              ?.roleArn,
          arn,
        );
        expect(first.data.single.status, SessionStatus.unknown);
        expect(first.data.single.toJson()['status'], 'future_status');
        expect(
          first.data.single.copyWith().toJson()['status'],
          'future_status',
        );
        expect(next.data, isEmpty);
        final firstRequest = mockHttpClient.requests[1];
        final nextRequest = mockHttpClient.requests[2];
        expect(firstRequest.url.path, '/v1/sessions/session_test123/threads');
        expect(firstRequest.url.queryParametersAll['statuses[]'], [
          'idle',
          'running',
        ]);
        expect(nextRequest.url.queryParametersAll['statuses[]'], [
          'idle',
          'running',
        ]);
        expect(nextRequest.url.queryParameters['page'], 'page_next');
        for (final request in mockHttpClient.requests) {
          expect(request.headers['anthropic-beta'], beta);
        }
      },
    );

    test(
      'auto permission and web fetch URL sources reach the toolset wire shape',
      () async {
        const sources = ManagedWebFetchUrlSources(
          userInput: ManagedWebFetchUrlSourceFilter.none(shorthand: true),
          clientToolResults: ManagedWebFetchUrlSourceFilter.all(),
          serverToolResults: ManagedWebFetchUrlSourceFilter.only([
            'web_search',
          ]),
        );
        final response = ManagedAgentsFixtures.agent()
          ..['tools'] = [
            {
              'type': 'agent_toolset_20260401',
              'default_config': {
                'type': 'default',
                'enabled': true,
                'permission_policy': {'type': 'always_allow'},
              },
              'configs': [
                {
                  'type': 'web_fetch',
                  'name': 'web_fetch',
                  'enabled': true,
                  'permission_policy': {'type': 'auto'},
                  'url_sources': {
                    ...sources.toJson(),
                    'user_input': {'type': 'none'},
                  },
                },
              ],
            },
          ];
        mockHttpClient.queueJsonResponse(response);
        final agent = await client.agents.create(
          const CreateAgentParams(
            name: 'Restricted fetch',
            model: ModelParamsId(id: 'claude-sonnet-5-5'),
            tools: [
              AgentToolset20260401Params(
                configs: [
                  WebFetchToolConfigParams(
                    permissionPolicy: AutoPolicy(),
                    urlSources: sources,
                  ),
                ],
              ),
            ],
          ),
        );
        final tools = agent.tools.single as AgentToolset20260401;
        final fetch = tools.configs.single as WebFetchToolConfig;
        expect(fetch.permissionPolicy, const AutoPolicy());
        expect(fetch.urlSources!.userInput!.toJson(), {'type': 'none'});
        expect(fetch.urlSources!.serverToolResults!.tools, ['web_search']);
        final request = mockHttpClient.lastRequest!;
        expect(request.headers['anthropic-beta'], beta);
        final body =
            jsonDecode((request as dynamic).body as String)
                as Map<String, dynamic>;
        final tool = (body['tools'] as List).single as Map<String, dynamic>;
        final config = (tool['configs'] as List).single as Map<String, dynamic>;
        expect(config['permission_policy'], {'type': 'auto'});
        expect(config['url_sources'], {
          'user_input': 'none',
          'client_tool_results': {'type': 'all'},
          'server_tool_results': {
            'type': 'only',
            'tools': [
              {'type': 'tool_reference', 'name': 'web_search'},
            ],
          },
        });
      },
    );

    test(
      'web fetch response preserves explicit null and omitted fields',
      () async {
        const nested = {
          'user_input': null,
          'client_tool_results': null,
          'server_tool_results': {'type': 'all'},
        };
        for (final fields in <Map<String, dynamic>>[
          {},
          {'url_sources': null},
          {'url_sources': nested},
        ]) {
          mockHttpClient.queueJsonResponse({
            ...ManagedAgentsFixtures.agent(),
            'tools': [
              {
                'type': 'agent_toolset_20260401',
                'default_config': {
                  'type': 'default',
                  'enabled': true,
                  'permission_policy': {'type': 'always_allow'},
                },
                'configs': [
                  {
                    'type': 'web_fetch',
                    'name': 'web_fetch',
                    'enabled': true,
                    'permission_policy': {'type': 'auto'},
                    ...fields,
                  },
                ],
              },
            ],
          });
        }

        final configs = <WebFetchToolConfig>[];
        for (var index = 0; index < 3; index++) {
          final agent = await client.agents.retrieve('agent_test123');
          final tools = agent.tools.single as AgentToolset20260401;
          configs.add(tools.configs.single as WebFetchToolConfig);
          expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
        }

        expect(configs[0].copyWith().toJson(), isNot(contains('url_sources')));
        expect(
          configs[1].copyWith().toJson(),
          containsPair('url_sources', null),
        );
        final resolved = configs[2].urlSources!;
        expect(resolved.copyWith().toJson(), nested);
        expect(
          configs[2].copyWith(urlSources: null).toJson(),
          containsPair('url_sources', null),
        );

        mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.agent());
        await client.agents.create(
          CreateAgentParams(
            name: 'Replay only the configured URL sources',
            model: const ModelParamsId(id: 'claude-sonnet-5'),
            tools: [
              AgentToolset20260401Params(
                configs: [WebFetchToolConfigParams(urlSources: resolved)],
              ),
            ],
          ),
        );
        final body =
            jsonDecode((mockHttpClient.lastRequest as dynamic).body as String)
                as Map<String, dynamic>;
        final tool = (body['tools'] as List).single as Map<String, dynamic>;
        final config = (tool['configs'] as List).single as Map<String, dynamic>;
        expect(config['url_sources'], {
          'server_tool_results': {'type': 'all'},
        });
      },
    );

    test('invalid URL source filters fail before agent creation', () async {
      const none = ManagedWebFetchUrlSourceFilter.none();
      final invalid = [
        const ManagedWebFetchUrlSources(
          userInput: ManagedWebFetchUrlSourceFilter.only(['fetcher']),
        ),
        const ManagedWebFetchUrlSources(
          clientToolResults: ManagedWebFetchUrlSourceFilter.except([]),
        ),
        const ManagedWebFetchUrlSources(
          clientToolResults: ManagedWebFetchUrlSourceFilter.only([
            'read',
            'read',
          ]),
        ),
        const ManagedWebFetchUrlSources(
          clientToolResults: ManagedWebFetchUrlSourceFilter.only(['']),
        ),
        ManagedWebFetchUrlSources(
          clientToolResults: ManagedWebFetchUrlSourceFilter.only(
            List.generate(129, (index) => 'tool_$index'),
          ),
        ),
        const ManagedWebFetchUrlSources(
          serverToolResults: ManagedWebFetchUrlSourceFilter.except(['read']),
        ),
        const ManagedWebFetchUrlSources(
          userInput: none,
          clientToolResults: none,
          serverToolResults: none,
        ),
      ];
      for (final sources in invalid) {
        await expectLater(
          client.agents.create(
            CreateAgentParams(
              name: 'Invalid source',
              model: const ModelParamsId(id: 'claude-sonnet-5'),
              tools: [
                AgentToolset20260401Params(
                  configs: [WebFetchToolConfigParams(urlSources: sources)],
                ),
              ],
            ),
          ),
          throwsArgumentError,
        );
      }
      expect(mockHttpClient.requests, isEmpty);
    });

    test('unknown session status is rejected as a thread filter', () async {
      await expectLater(
        client.sessions
            .threads('session_test123')
            .list(statuses: [SessionStatus.idle, SessionStatus.unknown]),
        throwsArgumentError,
      );
      expect(mockHttpClient.requests, isEmpty);
    });

    test('tool evaluation parses on event listing and thread SSE', () async {
      const auto = {
        'type': 'auto',
        'evaluated_permission': {'type': 'ask', 'reason_code': 'unknown_risk'},
      };
      const tool = {
        'type': 'agent.tool_use',
        'id': 'evt_tool',
        'processed_at': '2026-11-10T00:00:00.000Z',
        'name': 'web_fetch',
        'input': {'url': 'https://example.com'},
        'evaluated_permission': 'ask',
        'evaluation': auto,
      };
      final mcp = {
        ...tool,
        'type': 'agent.mcp_tool_use',
        'id': 'evt_mcp',
        'mcp_server_name': 'example',
        'evaluated_permission': 'future_permission',
        'evaluation': {
          'type': 'future_policy',
          'detail': {
            'nested': [1],
          },
        },
      };
      mockHttpClient
        ..queueJsonResponse({
          'data': [tool],
          'next_page': null,
        })
        ..queueStreamingResponse([mcp]);
      final listed = await client.sessions.events('session_test123').list();
      final builtIn = listed.data.single as AgentToolUseEvent;
      final streamed =
          await client.sessions
                  .threads('session_test123')
                  .events('sthr_test123')
                  .stream()
                  .single
              as AgentMcpToolUseEvent;
      expect(
        builtIn.evaluation?.autoDecision?.permission,
        AgentEvaluatedPermission.ask,
      );
      expect(builtIn.evaluation?.autoDecision?.reasonCode, 'unknown_risk');
      expect(builtIn.toJson(), tool);
      expect(streamed.evaluatedPermission, AgentEvaluatedPermission.unknown);
      expect(streamed.copyWith().toJson(), mcp);
      expect(streamed.copyWith(evaluation: null).evaluation, isNull);
      expect(
        mockHttpClient.requests.first.url.path,
        '/v1/sessions/session_test123/events',
      );
      expect(
        mockHttpClient.requests.last.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123/stream',
      );
      for (final request in mockHttpClient.requests) {
        expect(request.headers['anthropic-beta'], beta);
      }
    });
  });

  group('Managed Agents v20261001 configuration', () {
    const beta = 'managed-agents-2026-04-01';
    const resolved = {
      'type': 'multiagent_20261001',
      'workflows': {
        'type': 'enabled',
        'inline_agents': {'type': 'enabled'},
        'predefined_agents': [
          {'type': 'agent', 'id': 'agent_worker', 'version': 2},
          {'type': 'agent', 'id': 'agent_pinned', 'version': 1},
          {'type': 'agent', 'id': 'agent_test123', 'version': 1},
        ],
      },
      'subagents': {'type': 'disabled'},
      'advisor': {'type': 'enabled', 'model': 'claude-opus-5-5'},
    };

    test(
      'new workflows can clear predefined agents with an empty literal',
      () async {
        mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.agent());
        await client.agents.create(
          const CreateAgentParams(
            name: 'Agent',
            model: ModelParamsId(id: 'claude-sonnet-5'),
            multiagent: Multiagent20261001Params(
              workflows: MultiagentWorkersParams.enabled(predefinedAgents: []),
            ),
          ),
        );
        final request = mockHttpClient.lastRequest!;
        final body =
            jsonDecode((request as dynamic).body as String)
                as Map<String, dynamic>;
        expect(body['multiagent'], {
          'type': 'multiagent_20261001',
          'workflows': {'type': 'enabled', 'predefined_agents': <Object>[]},
        });
        expect(request.headers['anthropic-beta'], beta);
      },
    );

    test('create resolves workflows, workers, and advisor settings', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.agent(),
        'multiagent': resolved,
      });
      const config = Multiagent20261001Params(
        workflows: MultiagentWorkersParams.enabled(
          inlineAgents: MultiagentInlineAgents.enabled(),
          predefinedAgents: <MultiagentRosterEntryParams>[
            MultiagentRosterEntryAgent(
              agent: AgentParamsId(id: 'agent_worker'),
            ),
            MultiagentRosterEntryAgent(
              agent: AgentParamsObject(id: 'agent_pinned', version: 1),
            ),
            MultiagentSelfParams(),
          ],
        ),
        subagents: MultiagentWorkersParams.disabled(),
        advisor: MultiagentAdvisorSettings.enabled('claude-opus-5-5'),
      );
      final response = await client.agents.create(
        const CreateAgentParams(
          name: 'Coordinator',
          model: ModelParamsId(id: 'claude-sonnet-5-5'),
          multiagent: config,
        ),
      );

      final multiagent = response.multiagent! as Multiagent20261001;
      expect(multiagent.workflows.predefinedAgents!.first.version, 2);
      expect(multiagent.workflows.inlineAgents?.type, 'enabled');
      expect(multiagent.subagents.type, 'disabled');
      expect(multiagent.advisor.model, 'claude-opus-5-5');
      expect(multiagent.toJson(), resolved);
      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents');
      expect(request.headers['anthropic-beta'], beta);
      final body =
          jsonDecode((request as dynamic).body as String)
              as Map<String, dynamic>;
      expect(body['multiagent'], {
        'type': 'multiagent_20261001',
        'workflows': {
          'type': 'enabled',
          'inline_agents': {'type': 'enabled'},
          'predefined_agents': [
            'agent_worker',
            {'type': 'agent', 'id': 'agent_pinned', 'version': 1},
            {'type': 'self'},
          ],
        },
        'subagents': {'type': 'disabled'},
        'advisor': {'type': 'enabled', 'model': 'claude-opus-5-5'},
      });
      final parsed = MultiagentParams.fromJson(config.toJson());
      expect(parsed, config);
      expect(parsed.hashCode, config.hashCode);
    });

    test(
      'update distinguishes omission, null reset and empty roster',
      () async {
        mockHttpClient.queueJsonResponse({
          ...ManagedAgentsFixtures.agent(),
          'multiagent': {
            ...resolved,
            'workflows': {
              'type': 'enabled',
              'inline_agents': {'type': 'enabled'},
              'predefined_agents': <Map<String, dynamic>>[],
            },
            'subagents': {
              'type': 'enabled',
              'inline_agents': {'type': 'enabled'},
              'predefined_agents': <Map<String, dynamic>>[],
            },
          },
        });
        const config = Multiagent20261001Params(
          workflows: null,
          subagents: MultiagentWorkersParams.enabled(
            inlineAgents: null,
            predefinedAgents: <MultiagentRosterEntryParams>[],
          ),
        );
        final response = await client.agents.update(
          'agent_test123',
          const UpdateAgentParams(multiagent: config),
        );
        expect(
          (response.multiagent! as Multiagent20261001)
              .subagents
              .predefinedAgents,
          isEmpty,
        );
        expect(config, MultiagentParams.fromJson(config.toJson()));
        expect(config, config.copyWith());
        final request = mockHttpClient.lastRequest!;
        expect(request.url.path, '/v1/agents/agent_test123');
        expect(request.method, 'POST');
        expect(request.headers['anthropic-beta'], beta);
        expect(jsonDecode((request as dynamic).body as String), {
          'multiagent': {
            'type': 'multiagent_20261001',
            'workflows': null,
            'subagents': {
              'type': 'enabled',
              'inline_agents': null,
              'predefined_agents': <Object>[],
            },
          },
        });
      },
    );

    test(
      'session retrieval decodes resolved worker snapshots and future modes',
      () async {
        final session = ManagedAgentsFixtures.session();
        final mainAgent = session['agent'] as Map<String, dynamic>;
        final worker = Map<String, dynamic>.of(mainAgent)
          ..['id'] = 'agent_worker'
          ..['execution_identity'] = {'type': 'service_account'};
        session['agent'] = {
          ...mainAgent,
          'multiagent': {
            'type': 'multiagent_20261001',
            'workflows': {
              'type': 'enabled',
              'inline_agents': {'type': 'enabled'},
              'predefined_agents': [worker],
            },
            'subagents': {
              'type': 'future_worker_policy',
              'detail': {
                'nested': [1],
              },
            },
            'advisor': {'type': 'disabled'},
          },
        };
        mockHttpClient.queueJsonResponse(session);

        final response = await client.sessions.retrieve('session_test123');

        final multiagent =
            response.agent.multiagent! as SessionMultiagent20261001;
        final workerSnapshot = multiagent.workflows.predefinedAgents!.single;
        expect(workerSnapshot.id, 'agent_worker');
        expect(
          workerSnapshot.executionIdentity,
          const AgentExecutionIdentity.serviceAccount(),
        );
        expect(multiagent.subagents.toJson(), {
          'type': 'future_worker_policy',
          'detail': {
            'nested': [1],
          },
        });
        expect(mockHttpClient.lastRequest!.headers['anthropic-beta'], beta);
        expect(
          mockHttpClient.lastRequest!.url.path,
          '/v1/sessions/session_test123',
        );
      },
    );
  });

  group('AgentsResource', () {
    test('create sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(
        ManagedAgentsFixtures.agent(name: 'My Agent'),
      );

      final agent = await client.agents.create(
        const CreateAgentParams(
          name: 'My Agent',
          model: ModelParamsId(id: 'claude-sonnet-4-5'),
        ),
      );

      expect(agent.id, 'agent_test123');
      expect(agent.name, 'My Agent');
      expect(agent.version, 1);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents');
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
      expect(request.headers['x-api-key'], 'test-api-key');

      final body =
          jsonDecode((request as dynamic).body) as Map<String, dynamic>;
      expect(body['name'], 'My Agent');
      expect(body['model'], 'claude-sonnet-4-5');
    });

    test('list sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.agent()],
        'next_page': null,
      });

      final response = await client.agents.list(limit: 5);

      expect(response.data, hasLength(1));
      expect(response.data.first.id, 'agent_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents');
      expect(request.method, 'GET');
      expect(request.url.queryParameters['limit'], '5');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('retrieve sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.agent());

      final agent = await client.agents.retrieve('agent_test123');

      expect(agent.id, 'agent_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents/agent_test123');
      expect(request.method, 'GET');
    });

    test('retrieve with version sends query parameter', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.agent(version: 3));

      final agent = await client.agents.retrieve('agent_test123', version: 3);

      expect(agent.version, 3);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.queryParameters['version'], '3');
    });

    test('update sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(
        ManagedAgentsFixtures.agent(name: 'Updated Agent', version: 2),
      );

      final agent = await client.agents.update(
        'agent_test123',
        const UpdateAgentParams(version: 1, name: 'Updated Agent'),
      );

      expect(agent.name, 'Updated Agent');
      expect(agent.version, 2);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents/agent_test123');
      expect(request.method, 'POST');
    });

    test('archive sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.agent(),
        'archived_at': '2026-04-01T12:00:00Z',
      });

      final agent = await client.agents.archive('agent_test123');

      expect(agent.archivedAt, isNotNull);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents/agent_test123/archive');
      expect(request.method, 'POST');
    });

    test('listVersions sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [
          ManagedAgentsFixtures.agent(version: 1),
          ManagedAgentsFixtures.agent(version: 2),
        ],
        'next_page': null,
      });

      final response = await client.agents.listVersions('agent_test123');

      expect(response.data, hasLength(2));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/agents/agent_test123/versions');
      expect(request.method, 'GET');
    });
  });

  group('SessionsResource', () {
    test(
      'redacts private mount echoes across all session and deployment writes',
      () async {
        const token = 'fixture-mount/value';
        const repo = GitHubRepositoryResourceParams(
          url: 'https://github.com/example/private',
          authorizationToken: token,
        );
        const mounts = [
          GitHubRepositoryResourceParams(
            url: 'https://github.com/example/public',
          ),
          repo,
        ];
        const agent = AgentParamsId(id: 'agent_fixture');
        for (final send in <Future<Object> Function()>[
          () => client.sessions.create(
            const CreateSessionParams(
              agent: agent,
              environmentId: 'default',
              resources: mounts,
            ),
          ),
          () => client.sessions.resources('sesn_fixture').create(repo),
          () => client.sessions
              .resources('sesn_fixture')
              .update(
                'res_fixture',
                const UpdateSessionResourceParams(authorizationToken: token),
              ),
          () => client.deployments.create(
            const CreateDeploymentParams(
              agent: agent,
              environmentId: 'default',
              resources: mounts,
              name: 'fixture',
              initialEvents: [
                DeploymentUserMessageEventParams(
                  UserMessageEventParams(
                    content: [
                      {'type': 'text', 'text': 'hello'},
                    ],
                  ),
                ),
              ],
            ),
          ),
          () => client.deployments.update(
            'dpl_fixture',
            const UpdateDeploymentParams(resources: mounts),
          ),
        ]) {
          mockHttpClient.queueJsonResponse(
            {
              'type': 'error',
              'error': {
                'type': 'invalid_request_error',
                'message': 'invalid $token',
                'details': {
                  'error_code': 'invalid_request',
                  'echo': 'fixture-mount%2Fvalue',
                },
              },
            },
            statusCode: 400,
            headers: {'request-id': 'req_safe'},
          );
          await expectLater(
            send(),
            throwsA(
              isA<ApiException>()
                  .having((e) => e.requestId, 'request ID', 'req_safe')
                  .having(
                    (e) =>
                        '$e ${e.message} ${e.errorDetails} ${e.responseMetadata?.bodyExcerpt}',
                    'diagnostics',
                    isNot(contains('fixture-mount')),
                  ),
            ),
          );
          expect((mockHttpClient.lastRequest as dynamic).body, contains(token));
          expect(
            mockHttpClient.lastRequest!.headers.toString(),
            isNot(contains(token)),
          );
        }
      },
    );
    test(
      'session creation omits public mount credentials and sends private ones',
      () async {
        const pub = GitHubRepositoryResourceParams(
          url: 'https://github.com/example/public',
        );
        const priv = GitHubRepositoryResourceParams(
          url: 'https://github.com/example/private',
          authorizationToken: 'fixture',
        );
        mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.session());
        await client.sessions.create(
          const CreateSessionParams(
            agent: AgentParamsId(id: 'agent_test123'),
            environmentId: 'env_123',
            resources: [pub, priv],
          ),
        );
        final body =
            jsonDecode((mockHttpClient.lastRequest as dynamic).body as String)
                as Map;
        expect(body['resources'], [
          {'type': 'github_repository', 'url': pub.url},
          {
            'type': 'github_repository',
            'url': priv.url,
            'authorization_token': 'fixture',
          },
        ]);
        mockHttpClient.queueJsonResponse({'next_page': 'cursor'});
        final page = await client.sessions.list();
        expect(page.data, isEmpty);
        expect(page.nextPage, 'cursor');
      },
    );
    test('create sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.session());

      final session = await client.sessions.create(
        const CreateSessionParams(
          agent: AgentParamsId(id: 'agent_test123'),
          environmentId: 'env_123',
        ),
      );

      expect(session.id, 'session_test123');
      expect(session.status, SessionStatus.idle);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions');
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('list sends correct request with query params', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.session()],
      });

      final response = await client.sessions.list(
        agentId: 'agent_test123',
        limit: 10,
      );

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions');
      expect(request.url.queryParameters['agent_id'], 'agent_test123');
      expect(request.url.queryParameters['limit'], '10');
    });

    test('list passes memory_store_id and statuses[] filters', () async {
      mockHttpClient.queueJsonResponse({'data': <Map<String, dynamic>>[]});

      await client.sessions.list(
        memoryStoreId: 'memstore_abc',
        statuses: const [SessionStatus.running, SessionStatus.idle],
      );

      final params = mockHttpClient.lastRequest!.url.queryParametersAll;
      expect(params['memory_store_id'], ['memstore_abc']);
      expect(params['statuses[]'], ['running', 'idle']);
    });

    test('list passes deployment_id filter and sets beta header', () async {
      mockHttpClient.queueJsonResponse({'data': <Map<String, dynamic>>[]});

      await client.sessions.list(deploymentId: 'dpl_123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions');
      expect(request.url.queryParameters['deployment_id'], 'dpl_123');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('retrieve sends correct request', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.session());

      final session = await client.sessions.retrieve('session_test123');

      expect(session.id, 'session_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123');
      expect(request.method, 'GET');
    });

    test('update sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.session(),
        'title': 'Updated Title',
      });

      final session = await client.sessions.update(
        'session_test123',
        const UpdateSessionParams(title: 'Updated Title'),
      );

      expect(session.id, 'session_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123');
      expect(request.method, 'POST');
    });

    test('delete sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'id': 'session_test123',
        'type': 'session_deleted',
      });

      final deleted = await client.sessions.delete('session_test123');

      expect(deleted.id, 'session_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123');
      expect(request.method, 'DELETE');
    });

    test('archive sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.session(),
        'archived_at': '2026-04-01T12:00:00Z',
      });

      final session = await client.sessions.archive('session_test123');

      expect(session.archivedAt, isNotNull);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/archive');
      expect(request.method, 'POST');
    });
  });

  group('SessionEventsResource', () {
    test('list sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.sessionEvent()],
      });

      final response = await client.sessions
          .events('session_test123')
          .list(limit: 20);

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events');
      expect(request.method, 'GET');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('list passes created_at[*] and types[] filters', () async {
      mockHttpClient.queueJsonResponse({'data': <Map<String, dynamic>>[]});

      await client.sessions
          .events('session_test123')
          .list(
            createdAtGt: '2026-04-01T00:00:00Z',
            createdAtLte: '2026-04-30T23:59:59Z',
            types: const ['agent.message', 'user.interrupt'],
          );

      final params = mockHttpClient.lastRequest!.url.queryParametersAll;
      expect(params['created_at[gt]'], ['2026-04-01T00:00:00Z']);
      expect(params['created_at[lte]'], ['2026-04-30T23:59:59Z']);
      expect(params['types[]'], ['agent.message', 'user.interrupt']);
    });

    test('send sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [
          {
            'type': 'user.message',
            'id': 'event_123',
            'content': [
              {'type': 'text', 'text': 'Hello'},
            ],
            'processed_at': '2026-04-01T00:00:00Z',
          },
        ],
      });

      final response = await client.sessions
          .events('session_test123')
          .send(
            const SendSessionEventsParams(
              events: [
                UserMessageEventParams(
                  content: [
                    {'type': 'text', 'text': 'Hello'},
                  ],
                ),
              ],
            ),
          );

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events');
      expect(request.method, 'POST');
    });

    test('stream sends correct request and parses SSE events', () async {
      mockHttpClient.queueStreamingResponse([
        {
          'type': 'user.message',
          'id': 'event_001',
          'content': [
            {'type': 'text', 'text': 'Hello'},
          ],
          'processed_at': '2026-04-01T00:00:00Z',
        },
        {
          'type': 'agent.message',
          'id': 'event_002',
          'content': [
            {'type': 'text', 'text': 'Hi there!'},
          ],
          'processed_at': '2026-04-01T00:00:01Z',
        },
      ]);

      final events = await client.sessions
          .events('session_test123')
          .stream()
          .toList();

      expect(events, hasLength(2));
      expect(events[0], isA<UserMessageEvent>());
      expect((events[0] as UserMessageEvent).id, 'event_001');
      expect(events[1], isA<AgentMessageEvent>());
      expect((events[1] as AgentMessageEvent).id, 'event_002');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events/stream');
      expect(request.method, 'GET');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('stream sends event_deltas[] and parses preview events', () async {
      mockHttpClient.queueStreamingResponse([
        {
          'type': 'event_start',
          'event': {'type': 'agent.message', 'id': 'event_010'},
        },
        {
          'type': 'event_delta',
          'event_id': 'event_010',
          'delta': {
            'type': 'content_delta',
            'content': {'type': 'text', 'text': 'Hi'},
            'index': 0,
          },
        },
      ]);

      final events = await client.sessions
          .events('session_test123')
          .stream(eventDeltas: ['agent.message', 'agent.thinking'])
          .toList();

      expect(events, hasLength(2));
      expect(events[0], isA<EventStartEvent>());
      expect(events[1], isA<EventDeltaEvent>());
      expect((events[1] as EventDeltaEvent).eventId, 'event_010');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events/stream');
      expect(request.url.queryParametersAll['event_deltas[]'], [
        'agent.message',
        'agent.thinking',
      ]);
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });
  });

  group('Managed Agents workflow run events', () {
    const beta = 'managed-agents-2026-04-01';
    const timestamp = '2026-10-21T00:00:00Z';
    const workflowError = {
      'type': 'program_error',
      'message': 'A workflow worker failed.',
    };

    Map<String, dynamic> workflowEvent(
      String type,
      Map<String, dynamic> fields,
    ) => {
      'type': 'workflow_run.$type',
      'id': 'event_$type',
      'processed_at': timestamp,
      'workflow_run_id': 'run_01',
      ...fields,
    };

    test(
      'thread retrieval exposes an inline agent without an id or version',
      () async {
        const inline = {
          'type': 'inline',
          'name': 'workflow-reviewer',
          'description': null,
          'model': {'id': 'claude-sonnet-5', 'speed': 'standard'},
          'system': 'Review the supplied draft.',
          'tools': <Map<String, Object?>>[],
          'mcp_servers': <Map<String, Object?>>[],
          'skills': <Map<String, Object?>>[],
          'execution_identity': {'type': 'service_account'},
        };
        mockHttpClient.queueJsonResponse({
          ...ManagedAgentsFixtures.sessionThread(),
          'agent': inline,
          'workflow_run_id': 'run_01',
        });

        final thread = await client.sessions
            .threads('session_test123')
            .retrieve('sthr_test123');
        final agent = thread.agent as SessionInlineAgent;
        expect(agent.name, 'workflow-reviewer');
        expect(agent.model.id, 'claude-sonnet-5');
        expect(
          agent.executionIdentity,
          const AgentExecutionIdentity.serviceAccount(),
        );
        expect(thread.toJson()['agent'], inline);
        expect(agent.copyWith(system: null).system, isNull);
        expect(
          mockHttpClient.lastRequest?.url.path,
          '/v1/sessions/session_test123/threads/sthr_test123',
        );
        expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
      },
    );

    test(
      'session SSE exposes retrying repository errors and future kinds',
      () async {
        const errors = [
          {
            'type': 'repository_checkout_error',
            'message': 'Could not check out the requested ref.',
            'retry_status': {'type': 'retrying'},
            'repository_url': 'https://github.com/example/test',
          },
          {
            'type': 'compaction_limit_reached_error',
            'message': 'Reached the compaction limit.',
            'retry_status': {'type': 'exhausted'},
          },
          {
            'type': 'future_error',
            'message': 'A new error.',
            'retry_status': {'type': 'new_status', 'backoff_ms': 1000},
            'additional': [1, 2],
          },
        ];
        mockHttpClient.queueStreamingResponse([
          for (final (index, error) in errors.indexed)
            {
              'type': 'session.error',
              'id': 'event_error_$index',
              'processed_at': timestamp,
              'error': error,
            },
        ]);

        final events = await client.sessions
            .events('session_test123')
            .stream()
            .cast<SessionErrorEvent>()
            .toList();
        expect(events.map((event) => event.error), errors);
        final checkout = events[0].errorDetails;
        expect(checkout.kind, SessionErrorKind.repositoryCheckout);
        expect(checkout.repositoryUrl, 'https://github.com/example/test');
        expect(checkout.retryStatus, const RetryStatusRetrying());
        expect(
          events[1].errorDetails.kind,
          SessionErrorKind.compactionLimitReached,
        );
        expect(
          events[1].errorDetails.retryStatus,
          const RetryStatusExhausted(),
        );
        final future = events[2].errorDetails;
        expect(future.type, 'future_error');
        expect(future.kind, SessionErrorKind.unrecognized);
        expect(future.retryStatus, isA<UnknownRetryStatus>());
        expect(future.toJson(), errors.last);
        expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
      },
    );

    test('session event list decodes the workflow lifecycle', () async {
      final wireEvents = [
        workflowEvent('created', {
          'name': 'Review',
          'description': null,
          'phases': [
            {'id': 'phase_01', 'name': 'Draft', 'description': null},
          ],
        }),
        workflowEvent('status_running', {}),
        workflowEvent('phase_started', {'workflow_run_phase_id': 'phase_01'}),
        workflowEvent('phase_ended', {
          'workflow_run_phase_id': 'phase_01',
          'phase_started_id': 'event_phase_started',
        }),
        workflowEvent('status_idle', {}),
        workflowEvent('status_ended', {
          'result': {'type': 'completed'},
        }),
      ];
      mockHttpClient.queueJsonResponse({
        'data': wireEvents,
        'next_page': 'page_next',
      });

      final response = await client.sessions
          .events('session_test123')
          .list(
            page: 'page_current',
            types: [
              'workflow_run.created',
              'workflow_run.status_running',
              'workflow_run.phase_started',
              'workflow_run.phase_ended',
              'workflow_run.status_idle',
              'workflow_run.status_ended',
            ],
          );
      final events = response.data.cast<WorkflowRunEvent>();
      expect(events.map((event) => event.kind), [
        WorkflowRunEventKind.created,
        WorkflowRunEventKind.running,
        WorkflowRunEventKind.phaseStarted,
        WorkflowRunEventKind.phaseEnded,
        WorkflowRunEventKind.idle,
        WorkflowRunEventKind.ended,
      ]);
      expect(events.first.name, 'Review');
      expect(events.first.workflowRunId, 'run_01');
      expect(events.first.phases?.single.name, 'Draft');
      expect(events[2].workflowRunPhaseId, 'phase_01');
      expect(events[3].phaseStartedId, events[2].id);
      expect(events.last.result?.type, 'completed');
      expect(events.map((event) => event.toJson()), wireEvents);
      expect(response.nextPage, 'page_next');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events');
      expect(request.headers['anthropic-beta'], beta);
      expect(request.url.queryParameters['page'], 'page_current');
      expect(request.url.queryParametersAll['types[]'], [
        'workflow_run.created',
        'workflow_run.status_running',
        'workflow_run.phase_started',
        'workflow_run.phase_ended',
        'workflow_run.status_idle',
        'workflow_run.status_ended',
      ]);
    });

    test(
      'thread snapshot retains null or missing workflow references',
      () async {
        mockHttpClient
          ..queueJsonResponse({
            ...ManagedAgentsFixtures.sessionThread(),
            'workflow_run_id': null,
          })
          ..queueJsonResponse(ManagedAgentsFixtures.sessionThread());
        final threads = client.sessions.threads('session_test123');
        final current = await threads.retrieve('sthr_test123');
        final previous = await threads.retrieve('sthr_test123');
        expect(
          current.copyWith().toJson(),
          containsPair('workflow_run_id', null),
        );
        expect(
          previous.copyWith().toJson(),
          isNot(contains('workflow_run_id')),
        );
        for (final request in mockHttpClient.requests) {
          expect(request.headers['anthropic-beta'], beta);
        }
      },
    );

    test(
      'event history and SSE retain null and missing status fields',
      () async {
        const sessionIdle = {
          'type': 'session.status_idle',
          'id': 'event_idle',
          'processed_at': timestamp,
          'stop_reason': {'type': 'end_turn'},
        };
        final threadCreated = ManagedAgentsFixtures.sessionThreadCreatedEvent();
        const threadIdle = {
          'type': 'session.thread_status_idle',
          'id': 'event_thread_idle',
          'processed_at': timestamp,
          'session_thread_id': 'sthr_test123',
          'agent_name': 'Test Agent',
          'stop_reason': {'type': 'end_turn'},
        };

        mockHttpClient
          ..queueJsonResponse({
            'data': [
              {...sessionIdle, 'stop_details': null},
              {...sessionIdle, 'id': 'event_idle_legacy'},
              {...threadCreated, 'workflow_run_id': null},
              {...threadCreated, 'id': 'event_thread_legacy'},
            ],
            'next_page': null,
          })
          ..queueStreamingResponse([
            {...threadIdle, 'stop_details': null},
            {...threadIdle, 'id': 'event_thread_idle_legacy'},
          ]);

        final history = await client.sessions.events('session_test123').list();
        final [current, previous, created, previousCreated] = history.data;
        expect(
          (current as SessionStatusIdleEvent).copyWith().toJson(),
          containsPair('stop_details', null),
        );
        expect(
          (previous as SessionStatusIdleEvent).copyWith().toJson(),
          isNot(contains('stop_details')),
        );
        expect(
          (created as SessionThreadCreatedEvent).copyWith().toJson(),
          containsPair('workflow_run_id', null),
        );
        expect(
          (previousCreated as SessionThreadCreatedEvent).copyWith().toJson(),
          isNot(contains('workflow_run_id')),
        );

        final streamed = await client.sessions
            .threads('session_test123')
            .events('sthr_test123')
            .stream()
            .cast<SessionThreadStatusIdleEvent>()
            .toList();
        expect(
          streamed.first.copyWith().toJson(),
          containsPair('stop_details', null),
        );
        expect(
          streamed.last.copyWith().toJson(),
          isNot(contains('stop_details')),
        );
        for (final request in mockHttpClient.requests) {
          expect(request.headers['anthropic-beta'], beta);
        }
      },
    );

    test(
      'known workflow error still requires the documented message',
      () async {
        mockHttpClient.queueJsonResponse({
          'data': [
            workflowEvent('error', {
              'error': {'type': 'program_error'},
            }),
          ],
          'next_page': null,
        });
        await expectLater(
          client.sessions.events('session_test123').list(),
          throwsFormatException,
        );
        expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
      },
    );

    test('session SSE distinguishes failed starts and ended runs', () async {
      const futureError = {
        'type': 'future_workflow_error',
        'additional_details': {'retry': true},
      };
      final wireEvents = [
        workflowEvent('error', {
          'workflow_run_id': null,
          'id': 'event_failed_start',
          'error': {
            'type': 'max_workflow_runs_error',
            'message': 'Run limit reached.',
          },
        }),
        workflowEvent('error', {'error': workflowError}),
        workflowEvent('status_ended', {
          'result': {'type': 'error', 'error': workflowError},
        }),
        workflowEvent('status_ended', {
          'workflow_run_id': 'run_future',
          'id': 'event_future_terminal',
          'result': {'type': 'new_terminal_result', 'future_detail': 7},
        }),
        workflowEvent('status_ended', {
          'workflow_run_id': 'run_future_error',
          'id': 'event_future_error',
          'result': {'type': 'error', 'error': futureError},
        }),
        workflowEvent('future_event', {'extra': 'preserved'}),
      ];
      mockHttpClient.queueStreamingResponse(wireEvents);

      final events = await client.sessions
          .events('session_test123')
          .stream()
          .toList();
      expect(events, hasLength(6));
      final first = events[0] as WorkflowRunEvent;
      expect(first.workflowRunId, isNull);
      expect(first.error?.type, 'max_workflow_runs_error');
      expect((events[1] as WorkflowRunEvent).workflowRunId, 'run_01');
      final ended = events[2] as WorkflowRunEvent;
      expect(ended.kind, WorkflowRunEventKind.ended);
      expect(ended.result?.error?.message, 'A workflow worker failed.');
      expect(
        (events[3] as WorkflowRunEvent).result?.type,
        'new_terminal_result',
      );
      final future = (events[4] as WorkflowRunEvent).result?.error;
      expect(future?.type, 'future_workflow_error');
      expect(future?.message, isNull);
      expect(future?.toJson(), futureError);
      expect(events.last, isA<UnknownSessionEvent>());
      expect(events.take(5).map((event) => event.toJson()), wireEvents.take(5));
      expect(events.last.toJson()['extra'], 'preserved');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/events/stream');
      expect(request.headers['anthropic-beta'], beta);
    });

    test(
      'thread response and creation event link the owning workflow',
      () async {
        mockHttpClient
          ..queueJsonResponse({
            ...ManagedAgentsFixtures.sessionThread(),
            'workflow_run_id': 'run_01',
          })
          ..queueJsonResponse({
            'data': [
              {
                ...ManagedAgentsFixtures.sessionThreadCreatedEvent(),
                'workflow_run_id': 'run_01',
              },
            ],
            'next_page': null,
          });

        final thread = await client.sessions
            .threads('session_test123')
            .retrieve('sthr_test123');
        expect(thread.workflowRunId, 'run_01');
        expect(thread.toJson()['workflow_run_id'], 'run_01');
        expect(thread.copyWith(workflowRunId: null).workflowRunId, isNull);
        expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
        final response = await client.sessions.events('session_test123').list();
        final created = response.data.single as SessionThreadCreatedEvent;
        expect(created.workflowRunId, 'run_01');
        expect(created.toJson()['workflow_run_id'], 'run_01');
        expect(created.copyWith(workflowRunId: null).workflowRunId, isNull);
      },
    );

    test('session and thread idle events retain refusal details', () async {
      const details = {
        'type': 'refusal',
        'category': 'future_category',
        'explanation': null,
      };
      mockHttpClient
        ..queueJsonResponse({
          'data': [
            {
              'type': 'session.status_idle',
              'id': 'event_session_idle',
              'processed_at': timestamp,
              'stop_reason': {'type': 'refusal'},
              'stop_details': details,
            },
          ],
          'next_page': null,
        })
        ..queueStreamingResponse([
          {
            'type': 'session.thread_status_idle',
            'id': 'event_thread_idle',
            'processed_at': timestamp,
            'session_thread_id': 'sthr_test123',
            'agent_name': 'Test Agent',
            'stop_reason': {'type': 'refusal'},
            'stop_details': details,
          },
        ]);

      final response = await client.sessions.events('session_test123').list();
      final idle = response.data.single as SessionStatusIdleEvent;
      expect(idle.stopReason, const SessionRefusal());
      expect(idle.stopDetails?.category, 'future_category');
      expect(idle.stopDetails?.explanation, isNull);
      expect(idle.toJson()['stop_details'], details);
      expect(idle.copyWith(stopDetails: null).stopDetails, isNull);

      final events = await client.sessions
          .threads('session_test123')
          .events('sthr_test123')
          .stream()
          .toList();
      final threadIdle = events.single as SessionThreadStatusIdleEvent;
      expect(threadIdle.stopReason, const SessionRefusal());
      expect(threadIdle.stopDetails?.category, 'future_category');
      expect(threadIdle.toJson()['stop_details'], details);
      expect(mockHttpClient.lastRequest?.headers['anthropic-beta'], beta);
    });
  });

  group('SessionThreadsResource', () {
    test('retrieve sends correct request', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.sessionThread());

      final thread = await client.sessions
          .threads('session_test123')
          .retrieve('sthr_test123');

      expect(thread.id, 'sthr_test123');
      expect(thread.sessionId, 'session_test123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123',
      );
      expect(request.method, 'GET');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('list sends correct request with query params', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.sessionThread()],
        'next_page': null,
      });

      final response = await client.sessions
          .threads('session_test123')
          .list(limit: 10, page: 'page_abc');

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/threads');
      expect(request.method, 'GET');
      expect(request.url.queryParameters['limit'], '10');
      expect(request.url.queryParameters['page'], 'page_abc');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('archive sends correct request and parses archived_at', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.sessionThread(),
        'archived_at': '2026-04-01T12:00:00Z',
      });

      final thread = await client.sessions
          .threads('session_test123')
          .archive('sthr_test123');

      expect(thread.archivedAt, isNotNull);

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123/archive',
      );
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });
  });

  group('SessionThreadEventsResource', () {
    test('list sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.sessionThreadCreatedEvent()],
        'next_page': null,
      });

      final response = await client.sessions
          .threads('session_test123')
          .events('sthr_test123')
          .list(limit: 20);

      expect(response.data, hasLength(1));
      expect(response.data.first, isA<SessionThreadCreatedEvent>());

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123/events',
      );
      expect(request.method, 'GET');
      expect(request.url.queryParameters['limit'], '20');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('stream sends correct request and parses SSE events', () async {
      mockHttpClient.queueStreamingResponse([
        ManagedAgentsFixtures.sessionThreadCreatedEvent(),
        {
          'type': 'session.thread_status_running',
          'id': 'event_running',
          'agent_name': 'Test Agent',
          'session_thread_id': 'sthr_test123',
          'processed_at': '2026-04-01T00:00:01Z',
        },
      ]);

      final events = await client.sessions
          .threads('session_test123')
          .events('sthr_test123')
          .stream()
          .toList();

      expect(events, hasLength(2));
      expect(events[0], isA<SessionThreadCreatedEvent>());
      expect(events[1], isA<SessionThreadStatusRunningEvent>());

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123/stream',
      );
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('stream sends event_deltas[] and parses preview events', () async {
      mockHttpClient.queueStreamingResponse([
        {
          'type': 'event_start',
          'event': {'type': 'agent.message', 'id': 'event_010'},
        },
        {
          'type': 'event_delta',
          'event_id': 'event_010',
          'delta': {
            'type': 'content_delta',
            'content': {'type': 'text', 'text': 'Hi'},
            'index': 0,
          },
        },
      ]);

      final events = await client.sessions
          .threads('session_test123')
          .events('sthr_test123')
          .stream(eventDeltas: ['agent.message', 'agent.thinking'])
          .toList();

      expect(events, hasLength(2));
      expect(events[0], isA<EventStartEvent>());
      expect(events[1], isA<EventDeltaEvent>());
      expect((events[1] as EventDeltaEvent).eventId, 'event_010');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/threads/sthr_test123/stream',
      );
      expect(request.url.queryParametersAll['event_deltas[]'], [
        'agent.message',
        'agent.thinking',
      ]);
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });
  });

  group('SessionResourcesResource', () {
    test('create sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'type': 'file',
        'id': 'res_123',
        'file_id': 'file_abc',
        'mount_path': '/workspace/data.csv',
        'created_at': '2026-04-01T00:00:00Z',
        'updated_at': '2026-04-01T00:00:00Z',
      });

      final resource = await client.sessions
          .resources('session_test123')
          .create(const FileResourceParams(fileId: 'file_abc'));

      expect(resource, isA<FileResource>());
      expect((resource as FileResource).fileId, 'file_abc');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/resources');
      expect(request.method, 'POST');
    });

    test('list sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [
          {
            'type': 'file',
            'id': 'res_123',
            'file_id': 'file_abc',
            'mount_path': '/workspace/data.csv',
            'created_at': '2026-04-01T00:00:00Z',
            'updated_at': '2026-04-01T00:00:00Z',
          },
        ],
      });

      final response = await client.sessions
          .resources('session_test123')
          .list();

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/sessions/session_test123/resources');
      expect(request.method, 'GET');
    });

    test('retrieve sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse({
        'type': 'file',
        'id': 'res_123',
        'file_id': 'file_abc',
        'mount_path': '/workspace/data.csv',
        'created_at': '2026-04-01T00:00:00Z',
        'updated_at': '2026-04-01T00:00:00Z',
      });

      final resource = await client.sessions
          .resources('session_test123')
          .retrieve('res_123');

      expect(resource, isA<FileResource>());
      expect((resource as FileResource).id, 'res_123');
      expect(resource.fileId, 'file_abc');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/resources/res_123',
      );
      expect(request.method, 'GET');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('update sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse({
        'type': 'github_repository',
        'id': 'res_456',
        'url': 'https://github.com/example/repo',
        'mount_path': '/workspace/repo',
        'created_at': '2026-04-01T00:00:00Z',
        'updated_at': '2026-04-01T00:00:00Z',
      });

      final resource = await client.sessions
          .resources('session_test123')
          .update(
            'res_456',
            const UpdateSessionResourceParams(authorizationToken: 'new-token'),
          );

      expect(resource, isA<GitHubRepositoryResource>());
      expect((resource as GitHubRepositoryResource).id, 'res_456');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/resources/res_456',
      );
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');

      final body =
          jsonDecode((request as dynamic).body) as Map<String, dynamic>;
      expect(body['authorization_token'], 'new-token');
    });

    test('delete sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'id': 'res_123',
        'type': 'session_resource_deleted',
      });

      final deleted = await client.sessions
          .resources('session_test123')
          .delete('res_123');

      expect(deleted.id, 'res_123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/sessions/session_test123/resources/res_123',
      );
      expect(request.method, 'DELETE');
    });
  });

  group('VaultsResource', () {
    test('vault create copies an untyped empty metadata map', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.vault());
      final input = const CreateVaultParams(
        displayName: 'Vault',
        metadata: {'key': 'value'},
      ).copyWith(metadata: {});
      await client.vaults.create(input);
      final request = mockHttpClient.lastRequest!;
      final body =
          jsonDecode((request as dynamic).body as String)
              as Map<String, dynamic>;
      expect(body['metadata'], isEmpty);
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('create sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.vault());

      final vault = await client.vaults.create(
        const CreateVaultParams(displayName: 'Test Vault'),
      );

      expect(vault.id, 'vault_test123');
      expect(vault.displayName, 'Test Vault');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults');
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('list sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.vault()],
      });

      final response = await client.vaults.list(limit: 10);

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults');
      expect(request.url.queryParameters['limit'], '10');
    });

    test('retrieve sends correct request', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.vault());

      final vault = await client.vaults.retrieve('vault_test123');

      expect(vault.id, 'vault_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123');
    });

    test('update sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(
        ManagedAgentsFixtures.vault(displayName: 'Updated Vault'),
      );

      final vault = await client.vaults.update(
        'vault_test123',
        const UpdateVaultParams(displayName: 'Updated Vault'),
      );

      expect(vault.id, 'vault_test123');
      expect(vault.displayName, 'Updated Vault');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123');
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');

      final body =
          jsonDecode((request as dynamic).body) as Map<String, dynamic>;
      expect(body['display_name'], 'Updated Vault');
    });

    test('delete sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'id': 'vault_test123',
        'type': 'vault_deleted',
      });

      final deleted = await client.vaults.delete('vault_test123');

      expect(deleted.id, 'vault_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123');
      expect(request.method, 'DELETE');
    });

    test('archive sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.vault(),
        'archived_at': '2026-04-01T12:00:00Z',
      });

      final vault = await client.vaults.archive('vault_test123');

      expect(vault.archivedAt, isNotNull);

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123/archive');
      expect(request.method, 'POST');
    });
  });

  group('VaultCredentialsResource', () {
    test('credential create copies an untyped empty metadata map', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.credential());
      const input = CreateCredentialParams(
        auth: StaticBearerCreateParams(
          token: 'fixture',
          mcpServerUrl: 'https://mcp.example.com',
        ),
        metadata: {'key': 'value'},
      );
      await client.vaults
          .credentials('vault_test123')
          .create(input.copyWith(metadata: {}));
      final request = mockHttpClient.lastRequest!;
      final body =
          jsonDecode((request as dynamic).body as String)
              as Map<String, dynamic>;
      expect(body['metadata'], isEmpty);
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('validation keeps unknown overall and refresh statuses', () async {
      mockHttpClient.queueJsonResponse({
        ...ManagedAgentsFixtures.credentialValidation(),
        'status': 'future_validation',
        'refresh': {'status': 'future_refresh', 'http_response': null},
      });

      final validation = await client.vaults
          .credentials('vault_test123')
          .validateCredential('cred_test123');
      expect(validation.status, CredentialValidationStatus.unknown);
      expect(validation.rawStatus, 'future_validation');
      expect(validation.refresh?.status, CredentialRefreshStatus.unknown);
      expect(validation.refresh?.rawStatus, 'future_refresh');
      expect(validation.copyWith().toJson()['status'], 'future_validation');
      expect(validation.refresh?.copyWith().toJson(), {
        'status': 'future_refresh',
        'http_response': null,
      });
      expect(
        validation.copyWith(status: CredentialValidationStatus.valid).rawStatus,
        'valid',
      );
      expect(
        mockHttpClient.lastRequest?.headers['anthropic-beta'],
        'managed-agents-2026-04-01',
      );
    });

    test('create sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.credential());

      final credential = await client.vaults
          .credentials('vault_test123')
          .create(
            const CreateCredentialParams(
              auth: StaticBearerCreateParams(
                token: 'secret-token',
                mcpServerUrl: 'https://mcp.example.com',
              ),
            ),
          );

      expect(credential.id, 'cred_test123');
      expect(credential.vaultId, 'vault_test123');

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123/credentials');
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    });

    test('list sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'data': [ManagedAgentsFixtures.credential()],
      });

      final response = await client.vaults.credentials('vault_test123').list();

      expect(response.data, hasLength(1));

      final request = mockHttpClient.lastRequest!;
      expect(request.url.path, '/v1/vaults/vault_test123/credentials');
      expect(request.method, 'GET');
    });

    test('retrieve sends correct request', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.credential());

      final credential = await client.vaults
          .credentials('vault_test123')
          .retrieve('cred_test123');

      expect(credential.id, 'cred_test123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/vaults/vault_test123/credentials/cred_test123',
      );
    });

    test('update sends correct request and parses response', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.credential());

      final credential = await client.vaults
          .credentials('vault_test123')
          .update(
            'cred_test123',
            const UpdateCredentialParams(displayName: 'Updated Credential'),
          );

      expect(credential.id, 'cred_test123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/vaults/vault_test123/credentials/cred_test123',
      );
      expect(request.method, 'POST');
      expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');

      final body =
          jsonDecode((request as dynamic).body) as Map<String, dynamic>;
      expect(body['display_name'], 'Updated Credential');
    });

    test('delete sends correct request', () async {
      mockHttpClient.queueJsonResponse({
        'id': 'cred_test123',
        'type': 'vault_credential_deleted',
      });

      final deleted = await client.vaults
          .credentials('vault_test123')
          .delete('cred_test123');

      expect(deleted.id, 'cred_test123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/vaults/vault_test123/credentials/cred_test123',
      );
      expect(request.method, 'DELETE');
    });

    test('archive sends correct request', () async {
      mockHttpClient.queueJsonResponse(ManagedAgentsFixtures.credential());

      await client.vaults.credentials('vault_test123').archive('cred_test123');

      final request = mockHttpClient.lastRequest!;
      expect(
        request.url.path,
        '/v1/vaults/vault_test123/credentials/cred_test123/archive',
      );
      expect(request.method, 'POST');
    });

    test(
      'validateCredential sends correct request and parses response',
      () async {
        mockHttpClient.queueJsonResponse(
          ManagedAgentsFixtures.credentialValidation(),
        );

        final validation = await client.vaults
            .credentials('vault_test123')
            .validateCredential('cred_test123');

        // Parses the typed result.
        expect(validation.credentialId, 'cred_test123');
        expect(validation.vaultId, 'vault_test123');
        expect(validation.status, CredentialValidationStatus.valid);
        expect(validation.mcpProbe, isA<McpProbe>());

        // The unit test is the real gate for this endpoint (verify is blind to
        // it): assert path, method, beta header, and empty body.
        final request = mockHttpClient.lastRequest!;
        expect(
          request.url.path,
          '/v1/vaults/vault_test123/credentials/cred_test123/mcp_oauth_validate',
        );
        expect(request.method, 'POST');
        expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
        final body =
            jsonDecode((request as dynamic).body) as Map<String, dynamic>;
        expect(body, isEmpty);
      },
    );
  });

  group('UnknownManagedAgentError', () {
    test('fromJson parses type, message, and retryStatus', () {
      final json = {
        'type': 'unknown_error',
        'message': 'Something went wrong',
        'retry_status': {
          'type': 'retrying',
          'retry_at': '2026-04-01T00:01:00Z',
        },
      };

      final error = UnknownManagedAgentError.fromJson(json);

      expect(error.type, 'unknown_error');
      expect(error.message, 'Something went wrong');
      expect(error.retryStatus, isA<RetryStatusRetrying>());
      expect(error.rawJson, json);
    });

    test('toJson round-trips correctly', () {
      final json = {
        'type': 'unknown_error',
        'message': 'Something went wrong',
        'retry_status': {
          'type': 'retrying',
          'retry_at': '2026-04-01T00:01:00Z',
        },
      };

      final error = UnknownManagedAgentError.fromJson(json);
      final output = error.toJson();

      expect(output['type'], 'unknown_error');
      expect(output['message'], 'Something went wrong');
      expect(output['retry_status'], isA<Map<String, dynamic>>());
    });

    test('toJson preserves retry_status fields like retry_at', () {
      final json = {
        'type': 'unknown_error',
        'message': 'Retrying',
        'retry_status': {
          'type': 'retrying',
          'retry_at': '2026-04-01T00:01:00Z',
        },
      };

      final error = UnknownManagedAgentError.fromJson(json);
      final output = error.toJson();

      // retry_status must preserve retry_at — the parsed RetryStatusRetrying
      // only stores 'type', so rawJson is used verbatim.
      final retryStatus = output['retry_status'] as Map<String, dynamic>;
      expect(retryStatus['type'], 'retrying');
      expect(retryStatus['retry_at'], '2026-04-01T00:01:00Z');
    });

    test('toJson reflects copyWith retryStatus while preserving retry_at', () {
      final json = {
        'type': 'unknown_error',
        'message': 'Retrying',
        'retry_status': {
          'type': 'retrying',
          'retry_at': '2026-04-01T00:01:00Z',
        },
      };

      final error = UnknownManagedAgentError.fromJson(json);
      final modified = error.copyWith(retryStatus: const RetryStatusTerminal());
      final output = modified.toJson();

      // The merged retry_status should reflect the new type from copyWith
      // while preserving retry_at from the original rawJson.
      final retryStatus = output['retry_status'] as Map<String, dynamic>;
      expect(retryStatus['type'], 'terminal');
      expect(retryStatus['retry_at'], '2026-04-01T00:01:00Z');
    });

    test('toJson preserves unknown fields from rawJson', () {
      final json = {
        'type': 'unknown_error',
        'message': 'Error',
        'retry_status': {'type': 'terminal'},
        'extra_field': 'preserved',
      };

      final error = UnknownManagedAgentError.fromJson(json);
      final output = error.toJson();

      expect(output['extra_field'], 'preserved');
    });

    test('copyWith creates modified copy', () {
      final error = UnknownManagedAgentError(
        message: 'original',
        retryStatus: const RetryStatusTerminal(),
      );
      final modified = error.copyWith(message: 'updated');

      expect(modified.message, 'updated');
      expect(modified.retryStatus, isA<RetryStatusTerminal>());
      expect(error.message, 'original');
    });

    test('equality includes type and retryStatus', () {
      final a = UnknownManagedAgentError(
        message: 'error',
        retryStatus: const RetryStatusTerminal(),
      );
      final b = UnknownManagedAgentError(
        message: 'error',
        retryStatus: const RetryStatusTerminal(),
      );
      final c = UnknownManagedAgentError(
        message: 'different',
        retryStatus: const RetryStatusTerminal(),
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });
}

Object _withoutPrivateArguments(
  Function constructor,
  Map<Symbol, Object?> arguments,
  Map<Symbol, Object?> privateArguments,
) {
  final Object? result = Function.apply(constructor, const [], arguments);
  for (final MapEntry(:key, :value) in privateArguments.entries) {
    expect(
      () => Function.apply(constructor, const [], {...arguments, key: value}),
      throwsA(isA<NoSuchMethodError>()),
    );
  }
  return result!;
}

final class _TypedPermissionOverride extends AgentToolUseEvent {
  _TypedPermissionOverride()
    : super(
        id: 'toolu_fixture',
        name: 'search',
        input: const {},
        evaluatedPermission: AgentEvaluatedPermission.allow,
        processedAt: DateTime.utc(2026, 11, 11),
      );

  @override
  AgentEvaluatedPermission? get evaluatedPermission {
    final raw = rawEvaluatedPermission;
    return raw == null ? null : AgentEvaluatedPermission.fromJson(raw);
  }
}

final class _RawPermissionOverride extends AgentMcpToolUseEvent {
  _RawPermissionOverride()
    : super(
        id: 'toolu_fixture',
        mcpServerName: 'search_server',
        name: 'search',
        input: const {},
        evaluatedPermission: AgentEvaluatedPermission.allow,
        processedAt: DateTime.utc(2026, 11, 11),
      );

  @override
  String get rawEvaluatedPermission => 'future_permission';
}
