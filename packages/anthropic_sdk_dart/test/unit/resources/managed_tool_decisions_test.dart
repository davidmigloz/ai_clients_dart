import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';
import 'deployments_resource_test.dart' show DeploymentFixtures;
import 'managed_agents_resource_test.dart' show ManagedAgentsFixtures;

void main() {
  late MockHttpClient transport;
  late AnthropicClient client;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
  });
  Map<String, dynamic> sent(int index) {
    final request = transport.requests[index] as http.Request;
    expect(request.headers['anthropic-beta'], 'managed-agents-2026-04-01');
    return jsonDecode(request.body) as Map<String, dynamic>;
  }

  const enabled = {'type': 'enabled'};
  const disabled = {'type': 'disabled'};
  const session = CreateSessionParams(
    agent: AgentParamsId(id: 'agent'),
    environmentId: 'env',
    asyncTools: SessionAsyncToolsParams.enabled,
  );
  const deployment = CreateDeploymentParams(
    agent: AgentParamsId(id: 'agent'),
    environmentId: 'env',
    name: 'test',
    initialEvents: [
      DeploymentUserMessageEventParams(
        UserMessageEventParams(
          content: [
            {'type': 'text', 'text': 'Hi'},
          ],
        ),
      ),
    ],
    asyncTools: SessionAsyncToolsParams.enabled,
  );
  const update = UpdateDeploymentParams(
    asyncTools: SessionAsyncToolsParams.disabled,
  );
  test('toggle async tools on creation and future deployment runs', () async {
    final data = ManagedAgentsFixtures.session();
    (data['usage'] as Map)['input_tokens'] = 4294967296;
    transport
      ..queueJsonResponse({...data, 'async_tools': enabled})
      ..queueJsonResponse({
        ...DeploymentFixtures.deployment(),
        'async_tools': enabled,
      })
      ..queueJsonResponse({
        ...DeploymentFixtures.deployment(),
        'async_tools': disabled,
      })
      ..queueJsonResponse({
        'data': [
          data,
          {
            ...data,
            'async_tools': {'type': 'future', 'extra': true},
          },
        ],
      });
    final created = await client.sessions.create(session);
    expect(sent(0)['async_tools'], enabled);
    expect(created.asyncTools?.enabled, isTrue);
    expect(created.usage.inputTokens, 4294967296);
    expect(created.copyWith().toJson()['async_tools'], enabled);
    expect(
      created.copyWith(asyncTools: null).toJson(),
      isNot(contains('async_tools')),
    );
    final deployed = await client.deployments.create(deployment);
    expect(deployed.asyncTools?.enabled, isTrue);
    expect(sent(1)['async_tools'], enabled);
    final changed = await client.deployments.update(deployed.id, update);
    expect(changed.asyncTools?.enabled, isFalse);
    expect(changed.copyWith().toJson()['async_tools'], disabled);
    expect(sent(2), {'async_tools': disabled});
    final listed = await client.sessions.list();
    expect(listed.data.first.asyncTools, isNull);
    expect(listed.data.last.asyncTools?.enabled, isNull);
    expect(listed.data.last.toJson()['async_tools'], {
      'type': 'future',
      'extra': true,
    });
  });
  test('request omission, wrong type and clear are distinct', () {
    expect(UpdateDeploymentParams.fromJson(update.toJson()), update);
    expect(CreateSessionParams.fromJson(session.toJson()), session);
    expect(CreateDeploymentParams.fromJson(deployment.toJson()), deployment);
    for (final data in [
      session.copyWith(asyncTools: null).toJson(),
      deployment.copyWith(asyncTools: null).toJson(),
      update.copyWith(asyncTools: null).toJson(),
    ]) {
      expect(data, isNot(contains('async_tools')));
    }
    for (final invalid in [
      null,
      {'type': 'future'},
      true,
    ]) {
      expect(
        () => UpdateDeploymentParams.fromJson({'async_tools': invalid}),
        throwsFormatException,
      );
      expect(
        () => CreateSessionParams.fromJson({
          ...session.toJson(),
          'async_tools': invalid,
        }),
        throwsFormatException,
      );
      expect(
        () => CreateDeploymentParams.fromJson({
          ...deployment.toJson(),
          'async_tools': invalid,
        }),
        throwsFormatException,
      );
    }
  });
  test('custom policies reach create, update and version history', () async {
    const tool = CustomToolParams(
      name: 'job',
      description: 'Build',
      inputSchema: CustomToolInputSchema(),
      permissionPolicy: AlwaysAskPolicy(),
    );
    const raw = {
      'type': 'custom',
      'name': 'job',
      'description': 'Build',
      'input_schema': {'type': 'object'},
      'permission_policy': {'type': 'always_ask'},
    };
    final data = {
      ...ManagedAgentsFixtures.agent(),
      'tools': [raw],
    };
    transport
      ..queueJsonResponse(data)
      ..queueJsonResponse(data)
      ..queueJsonResponse({
        'data': [data],
      });
    final created = await client.agents.create(
      const CreateAgentParams(
        name: 'builder',
        model: ModelParamsId(id: 'claude-sonnet-5-6'),
        tools: [tool],
      ),
    );
    final changed = await client.agents.update(
      created.id,
      const UpdateAgentParams(tools: [tool]),
    );
    final versions = await client.agents.listVersions(created.id);
    for (final item in [created, changed, versions.data.single]) {
      final custom = item.tools.single as CustomTool;
      expect(custom.permissionPolicy, isA<AlwaysAskPolicy>());
      expect(custom.copyWith().toJson(), raw);
      expect(
        custom.copyWith(permissionPolicy: null).toJson(),
        isNot(contains('permission_policy')),
      );
    }
    expect(sent(0)['tools'], [raw]);
    expect(sent(1)['tools'], [raw]);
    final clear = tool.copyWith(permissionPolicy: null);
    expect(clear.toJson(), {...raw, 'permission_policy': null});
    expect(AgentToolParams.fromJson(clear.toJson()), clear);
    final omitted = clear.copyWith(hasPermissionPolicy: false);
    expect(omitted.toJson(), isNot(contains('permission_policy')));
    expect(omitted, isNot(clear));
    expect(AgentToolParams.fromJson(raw), tool);
  });
  const base = {
    'type': 'agent.custom_tool_use',
    'id': 'evt',
    'name': 'job',
    'input': {'text': 'secret'},
    'processed_at': '2026-12-01T10:00:00.000Z',
  };
  test('custom factories reject other tools and missing discriminators', () {
    for (final tag in [null, 'agent.tool_use']) {
      final event = <String, dynamic>{...base, 'evaluated_permission': 'allow'}
        ..remove('type');
      if (tag != null) event['type'] = tag;
      expect(
        () => AgentCustomToolUseEvent.fromJson(event),
        throwsFormatException,
      );
      final tool = {
        'type': ?tag,
        'name': 'job',
        'description': 'Run',
        'input_schema': {'type': 'object'},
      };
      expect(() => CustomTool.fromJson(tool), throwsFormatException);
      expect(() => CustomToolParams.fromJson(tool), throwsFormatException);
    }
  });

  test('reject invalid confirmations before sending', () async {
    const allow = UserToolConfirmationEventParams(
      toolUseId: 'evt',
      result: UserToolConfirmationResult.allow,
    );
    expect(allow.toJson(), {
      'type': 'user.tool_confirmation',
      'result': 'allow',
      'tool_use_id': 'evt',
    });
    final deny = allow.copyWith(
      result: UserToolConfirmationResult.deny,
      denyMessage: 'No',
    );
    expect(UserToolConfirmationEventParams.fromJson(deny.toJson()), deny);
    expect(
      () => UserToolConfirmationEventParams.fromJson({
        ...deny.toJson(),
        'type': 'other',
      }),
      throwsFormatException,
    );
    for (final invalid in [
      allow.copyWith(denyMessage: 'No'),
      allow.copyWith(result: UserToolConfirmationResult.unknown),
    ]) {
      await expectLater(
        client.sessions
            .events('session')
            .send(SendSessionEventsParams(events: [invalid])),
        throwsArgumentError,
      );
    }
    expect(transport.requests, isEmpty);
  });

  test('never infer allow for missing, denied or unknown decisions', () async {
    const auto = {
      'type': 'auto',
      'evaluated_permission': {'type': 'ask', 'reason_code': 'unknown_risk'},
    };
    final events = [
      base,
      {...base, 'evaluated_permission': 'allow'},
      {...base, 'evaluated_permission': 'deny'},
      {...base, 'evaluated_permission': 'future'},
      {
        ...base,
        'evaluated_permission': 'ask',
        'evaluation': auto,
        'session_thread_id': 'thread',
      },
    ];
    transport
      ..queueJsonResponse({'data': events})
      ..queueStreamingResponse([events.last])
      ..queueStreamingResponse([events.last]);
    final page = await client.sessions.events('session').list();
    final calls = page.data.cast<AgentCustomToolUseEvent>();
    expect(calls.map((e) => e.evaluatedPermission), [
      null,
      AgentEvaluatedPermission.allow,
      AgentEvaluatedPermission.deny,
      AgentEvaluatedPermission.unknown,
      AgentEvaluatedPermission.ask,
    ]);
    expect(calls.map((e) => e.copyWith().toJson()), events);
    for (final event in [
      await client.sessions.events('session').stream().single,
      await client.sessions.threads('session').events('thread').stream().single,
    ]) {
      final use = event as AgentCustomToolUseEvent;
      expect(use.toJson(), events.last);
      expect(use.evaluation?.autoDecision?.reasonCode, 'unknown_risk');
      expect(use.toString(), isNot(contains('secret')));
      expect(
        use
            .copyWith(evaluation: null, evaluatedPermission: null)
            .rawEvaluatedPermission,
        isNull,
      );
    }
  });
  test(
    'media failures retain block zero and the source event across streams',
    () async {
      const kinds = {
        'media_download_failed_error': SessionErrorKind.mediaDownloadFailed,
        'media_processing_failed_error': SessionErrorKind.mediaProcessingFailed,
        'image_dimensions_too_large_error':
            SessionErrorKind.imageDimensionsTooLarge,
        'file_not_found_error': SessionErrorKind.fileNotFound,
        'media_rejected_error': SessionErrorKind.mediaRejected,
        'other_error': SessionErrorKind.unrecognized,
      };
      final events = [
        for (final type in kinds.keys)
          {
            'type': 'session.error',
            'id': 'err',
            'processed_at': base['processed_at'],
            'error': {
              'type': type,
              'retry_status': {'type': 'terminal'},
              'message': 'failed',
              'event_id': 'src',
              'content_index': 0,
            },
          },
      ];
      transport
        ..queueStreamingResponse(events)
        ..queueStreamingResponse(events);
      for (final stream in [
        client.sessions.events('session').stream(),
        client.sessions.threads('session').events('thread').stream(),
      ]) {
        final results = await stream.cast<SessionErrorEvent>().toList();
        expect(results.map((e) => e.toJson()), events);
        expect(results.map((e) => e.errorDetails.kind), kinds.values);
        for (final event in results) {
          expect(event.errorDetails.contentIndex, 0);
          expect(event.errorDetails.eventId, 'src');
        }
      }
    },
  );
}
