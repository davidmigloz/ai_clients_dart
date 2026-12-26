import 'dart:async';
import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _sandbox =
    'arn:aws:bedrock-agentcore:us-west-2:111122223333:runtime/Example-abcdefghij';
const _time = '2026-12-01T10:00:00Z';
const Map<String, dynamic> _common = {
  'created_at': _time,
  'updated_at': _time,
  'archived_at': null,
  'status': 'idle',
};
const Map<String, dynamic> _agent = {
  'type': 'agent',
  'version': 2,
  'id': 'a',
  'name': 'notes',
  'model': {'id': 'us.anthropic.claude-sonnet-5-5'},
  'system': null,
  'description': null,
  'tools': <Object?>[],
  'skills': <Object?>[],
  'mcp_servers': <Object?>[],
};
const Map<String, dynamic> _snapshot = {
  ..._agent,
  'multiagent': {
    'type': 'coordinator',
    'agents': [_agent],
  },
};
const _role = {'type': 'aws_role', 'role_arn': 'role'};
const _actor = {'type': 'role_actor', 'role_id': 'rid', 'arn': 'caller'};
const _mount = {
  'type': 's3_mount',
  's3_uri': 's3://bucket/notes/',
  'region': 'us-west-2',
  'mount_path': '/mnt/team',
  'mount_as': 'read_only',
};
const Map<String, dynamic> _summary = {
  ..._common,
  'type': 'session',
  'id': 's',
  'title': null,
  'resource_arn': 'session-arn',
  'created_by_me': true,
  'agent': {'id': 'a', 'version': 2},
  'resources': [
    {'type': 'memory_store', 'id': 'resource', 'memory_store_id': 'store'},
  ],
  'usage': {'input_tokens': 4294967297},
};
const Map<String, dynamic> _session = {
  ..._common,
  'type': 'session',
  'id': 's',
  'environment_id': _sandbox,
  'metadata': <String, String>{},
  'agent': _snapshot,
  'title': null,
  'resource_arn': 'session-arn',
  'created_by': _actor,
  'execution_identity': _role,
  'working_directory': '/work',
  'resources': [
    {
      ..._mount,
      'id': 'r',
      'created_at': _time,
      'updated_at': _time,
      'is_output': false,
      'description': null,
      'instructions': null,
    },
  ],
  'outcome_evaluations': <Object?>[],
  'usage': {'input_tokens': 4294967297},
  'stats': <String, dynamic>{},
};
const Map<String, dynamic> _thread = {
  ..._common,
  'type': 'session_thread',
  'id': 't',
  'session_id': 's',
  'parent_thread_id': null,
  'agent': _agent,
  'usage': null,
  'stats': null,
};
const Map<String, dynamic> _message = {
  'type': 'user.message',
  'content': [
    {'type': 'text', 'text': 'hello'},
  ],
};
const Map<String, dynamic> _echo = {..._message, 'id': 'e', 'sent_by': _actor};
const Map<String, dynamic> _error = {
  'id': 'e',
  'type': 'session.error',
  'processed_at': _time,
  'error': {
    'type': 's3_mount_error',
    'message': 'mount failed',
    'path': '/mnt/team',
    'retry_status': {'type': 'exhausted'},
  },
};
const Map<String, dynamic> _terminated = {
  'id': 'end',
  'type': 'session.status_terminated',
  'processed_at': _time,
};

void main() {
  late MockHttpClient transport;
  late AnthropicBedrockAgentsClient client;
  late BedrockSessionsResource sessions;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicBedrockAgentsClient(
      region: 'us-west-2',
      credentials: () => const ClaudeAwsCredentials(
        accessKeyId: 'fixture',
        secretAccessKey: 'test-value',
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
    sessions = client.sessions;
  });
  void check(
    String method,
    String path, {
    Map<String, List<String>> query = const {},
    Map<String, dynamic>? body,
    String beta = 'managed-agents-2026-04-01',
  }) {
    final r = transport.lastRequest! as http.Request;
    expect(r.method, method);
    expect(r.url.origin, 'https://bedrock.us-west-2.amazonaws.com');
    expect(r.url.path, '/anthropic/v1/sessions$path');
    expect(r.url.queryParametersAll, query);
    expect(r.headers['anthropic-beta'], beta);
    expect(r.headers['anthropic-version'], '2026-10-21');
    expect(
      r.headers['authorization'],
      contains('/us-west-2/bedrock/aws4_request'),
    );
    expect(r.body.isEmpty ? null : jsonDecode(r.body), body);
  }

  test(
    'sessions preserve AWS identities and tolerate missing budget',
    () async {
      transport.queueJsonResponse(_session);
      final s = await sessions.create(
        agentId: 'a',
        version: 2,
        environmentId: _sandbox,
        workingDirectory: '/work',
        executionRoleArn: 'role',
        initialEvents: [
          BedrockEventParams.message([BedrockContent.text('hello')]),
        ],
        resources: [
          BedrockResourceParams.s3Mount(
            s3Uri: 's3://bucket/notes/',
            region: 'us-west-2',
            mountPath: '/mnt/team',
            mountAs: MountMode.readOnly,
          ),
          BedrockResourceParams.memory('store', access: MountMode.readOnly),
          BedrockResourceParams.sandbox('/task', isOutput: true),
          BedrockResourceParams.s3Object(
            s3Uri: 's3://bucket/obj',
            region: 'us-west-2',
            mountPath: '/mnt/workspace/obj',
          ),
        ],
      );
      check(
        'POST',
        '',
        body: {
          'agent': {'type': 'agent', 'id': 'a', 'version': 2},
          'environment_id': _sandbox,
          'working_directory': '/work',
          'execution_identity': _role,
          'initial_events': [_message],
          'resources': [
            _mount,
            {
              'type': 'memory_store',
              'memory_store_id': 'store',
              'access': 'read_only',
            },
            {'type': 'sandbox_path', 'path': '/task', 'is_output': true},
            {
              'type': 's3_object',
              's3_uri': 's3://bucket/obj',
              'region': 'us-west-2',
              'mount_path': '/mnt/workspace/obj',
            },
          ],
        },
      );
      expect(s.budget, isNull);
      expect(s.usage.inputTokens, 4294967297);
      expect(s.createdBy?.roleId, 'rid');
      expect(s.executionIdentity?.roleArn, 'role');
      expect(s.resourceArn, 'session-arn');
      expect(s.workingDirectory, '/work');
      expect(s.agent.agents!.single.id, 'a');
      expect(s.resources.single.mountAs, 'read_only');
      expect(s.toJson(), _session);
      transport.queueJsonResponse(_session);
      await sessions.create(
        agentId: 'a',
        environmentId: _sandbox,
        roleArn: 'legacy',
        tools: const [],
        clearSystem: true,
      );
      check(
        'POST',
        '',
        body: {
          'environment_id': _sandbox,
          'role_arn': 'legacy',
          'agent': {
            'type': 'agent_with_overrides',
            'id': 'a',
            'tools': <Object?>[],
            'system': null,
          },
        },
      );
      transport.queueJsonResponse(_session);
      expect(await sessions.retrieve('s/x'), s);
      check('GET', '/s%2Fx');
      transport.queueJsonResponse(_session);
      await sessions.update(
        's',
        title: 'Notes',
        clearBudget: true,
        metadata: const {'key': null},
        mcpServers: const [],
      );
      check(
        'POST',
        '/s',
        body: {
          'title': 'Notes',
          'budget': null,
          'metadata': {'key': null},
          'agent': {'mcp_servers': <Object?>[]},
        },
      );
      transport.queueJsonResponse({..._session, 'archived_at': _time});
      expect((await sessions.archive('s')).archivedAt, DateTime.parse(_time));
      check('POST', '/s/archive');
      transport.queueJsonResponse({'type': 'session_deleted', 'id': 's'});
      expect((await sessions.delete('s')).id, 's');
      check('DELETE', '/s');
    },
  );
  test('session pages carry repeated state filters and both cursors', () async {
    transport.queueJsonResponse({
      'data': [_summary],
      'prev_page': 'p',
      'next_page': 'n',
    });
    final page = await sessions.list(
      statuses: const [SessionStatus.idle, SessionStatus.running],
      createdByMe: false,
      createdAtGt: _time,
      agentId: 'a',
      agentVersion: 2,
      memoryStoreId: 'store',
      order: ListOrder.desc,
      page: 'm',
      limit: 1,
    );
    check(
      'GET',
      '',
      query: {
        'statuses[]': ['idle', 'running'],
        'created_by_me': ['false'],
        'created_at[gt]': [_time],
        'agent_id': ['a'],
        'agent_version': ['2'],
        'memory_store_id': ['store'],
        'order': ['desc'],
        'page': ['m'],
        'limit': ['1'],
      },
    );
    expect(page.prevPage, 'p');
    expect(page.nextPage, 'n');
    expect(page.data.single.usage?.inputTokens, 4294967297);
    expect(page.data.single.resources.single.memoryStoreId, 'store');
  });
  test('threads have independent snapshots and archive lifecycle', () async {
    final threads = sessions.threads('s');
    transport.queueJsonResponse({
      'data': [_thread],
    });
    final page = await threads.list(limit: 1, page: 'p');
    check(
      'GET',
      '/s/threads',
      query: {
        'limit': ['1'],
        'page': ['p'],
      },
    );
    expect(page.data.single.agent.name, 'notes');
    transport.queueJsonResponse(_thread);
    expect(await threads.retrieve('t/x'), page.data.single);
    check('GET', '/s/threads/t%2Fx');
    transport.queueJsonResponse({..._thread, 'archived_at': _time});
    expect((await threads.archive('t')).archivedAt, DateTime.parse(_time));
    check('POST', '/s/threads/t/archive');
  });
  test(
    'input acknowledgments and session and thread history retain Bedrock fields',
    () async {
      final events = sessions.events('s');
      transport.queueJsonResponse({
        'data': [_echo],
      });
      final accepted = await events.send([
        BedrockEventParams.message([BedrockContent.text('hello')]),
      ]);
      check(
        'POST',
        '/s/events',
        body: {
          'events': [_message],
        },
      );
      transport.queueJsonResponse({
        'data': [
          {
            'type': 'user.mcp_elicitation_response',
            'sent_by': null,
            'session_thread_id': 't',
            'processed_at': null,
            'id': 'reply',
            'mcp_elicitation_id': 'ask',
            'response': {'type': 'decline'},
          },
          {
            'type': 'user.interrupt',
            'sent_by': null,
            'session_thread_id': 't',
            'id': 'i',
          },
        ],
      });
      final answers = await events.send([
        BedrockEventParams.elicitation('ask', BedrockMcpDecision.decline),
        BedrockEventParams.control(
          const UserInterruptEventParams(sessionThreadId: 't'),
        ),
      ]);
      check(
        'POST',
        '/s/events',
        body: {
          'events': [
            {
              'type': 'user.mcp_elicitation_response',
              'mcp_elicitation_id': 'ask',
              'response': {'type': 'decline'},
            },
            {'type': 'user.interrupt', 'session_thread_id': 't'},
          ],
        },
      );
      expect(answers.first.elicitationResponse, 'decline');
      expect(accepted.single.sentBy?.roleId, 'rid');
      expect(accepted.single.processedAt, isNull);
      transport.queueJsonResponse({
        'data': [_echo, _error],
        'next_page': 'p',
      });
      final page = await events.list(
        types: const ['session.error', 'user.message'],
        createdAtLte: _time,
        order: ListOrder.asc,
      );
      check(
        'GET',
        '/s/events',
        query: {
          'types[]': ['session.error', 'user.message'],
          'created_at[lte]': [_time],
          'order': ['asc'],
        },
      );
      expect(page.nextPage, 'p');
      expect(page.data.last.error?.retryStatus, isA<RetryStatusExhausted>());
      expect(page.data.last.mountFailure, BedrockMountFailure.mount);
      expect(page.data.last.errorPath, '/mnt/team');
      expect(page.data.last.error?.message, 'mount failed');
      transport.queueJsonResponse({
        'data': [
          {
            'type': 'session.updated',
            'id': 'u',
            'processed_at': _time,
            'agent': _snapshot,
            'budget': null,
            'sent_by': _actor,
          },
          {
            'id': 'r',
            'type': 'agent.tool_result',
            'processed_at': null,
            'tool_use_id': 'tool',
            'is_error': false,
            'content': <Object?>[],
          },
        ],
      });
      final history = await sessions.threads('s').events('t', page: 'p');
      check(
        'GET',
        '/s/threads/t/events',
        query: {
          'page': ['p'],
        },
      );
      expect(history.data.first.updatedAgent?.agents?.single.name, 'notes');
      expect(history.data.first.hasBudget, isTrue);
      expect(history.data.last.toolUseId, 'tool');
      expect(history.data.last.processedAt, isNull);
    },
  );
  test(
    'SSE stays native and stops at terminal events, including thread streams',
    () async {
      const child = {
        'type': 'session.thread_status_terminated',
        'id': 'end',
        'processed_at': _time,
        'session_thread_id': 't',
        'agent_name': 'worker',
      };
      const Map<String, dynamic> ask = {
        'type': 'agent.mcp_elicitation',
        'id': 'ask',
        'processed_at': _time,
        'session_thread_id': null,
        'mcp_tool_use_id': 'm',
        'mcp_server_name': 'gw',
        'request': {
          'type': 'url',
          'message': 'Open',
          'url': 'https://bedrock-agentcore.us-west-2.amazonaws.com/consent',
        },
      };
      transport.queueStreamingResponse([child, ask, _terminated, _error]);
      final events = await sessions
          .events('s')
          .stream(
            eventDeltas: const ['agent.message', 'agent.thinking'],
            betas: const ['extra'],
          )
          .toList();
      check(
        'GET',
        '/s/events/stream',
        query: {
          'event_deltas[]': ['agent.message', 'agent.thinking'],
        },
        beta: 'extra,managed-agents-2026-04-01',
      );
      expect(transport.lastRequest!.headers['accept'], 'text/event-stream');
      expect(events, hasLength(3));
      expect(
        events[1].elicitationUrl,
        'https://bedrock-agentcore.us-west-2.amazonaws.com/consent',
      );
      transport.queueStreamingResponse([_error, child, ask]);
      final thread = await sessions.threads('s').stream('t').toList();
      check('GET', '/s/threads/t/stream');
      expect(thread, hasLength(2));
      expect(thread.first.mountFailure, BedrockMountFailure.mount);
      client.close();
      expect(() => sessions.events('s').stream(), throwsStateError);
    },
  );
  test(
    'preflight checks and scoped failures never resubmit a queued message',
    () async {
      expect(
        () => sessions.create(
          agentId: 'a',
          environmentId: 'env',
          roleArn: 'role',
          executionRoleArn: 'role',
        ),
        throwsArgumentError,
      );
      expect(
        () => sessions.create(
          agentId: 'a',
          environmentId: 'env',
          workingDirectory: '/a/../b',
        ),
        throwsArgumentError,
      );
      expect(
        () => sessions.create(
          agentId: 'a',
          environmentId: 'env',
          initialEvents: [
            BedrockEventParams.elicitation('e', BedrockMcpDecision.cancel),
          ],
        ),
        throwsArgumentError,
      );
      expect(transport.requests, isEmpty);
      transport.queueJsonResponse(
        {'message': 'invalid budget'},
        statusCode: 400,
        headers: {'x-amzn-requestid': 'request'},
      );
      await expectLater(
        sessions.create(
          agentId: 'a',
          environmentId: 'env',
          budget: const BudgetLimit(
            maxListCost: MonetaryAmount(amount: '10', currency: 'USD'),
          ),
        ),
        throwsA(
          isA<ApiException>().having((e) => e.requestId, 'id', 'request'),
        ),
      );
      expect(transport.requests, hasLength(1));
      transport.queueJsonResponse(
        {'message': 'forbidden'},
        statusCode: 403,
        headers: {'x-amzn-requestid': 'stream-id'},
      );
      await expectLater(
        sessions.events('s').stream(),
        emitsError(
          isA<ApiException>().having((e) => e.requestId, 'id', 'stream-id'),
        ),
      );
    },
  );
  test(
    'future variants retain colliding properties and incomplete events fail',
    () {
      const raw = {
        'type': 'future',
        'id': 42,
        'path': false,
        'content': 1,
        'sent_by': 0,
        'processed_at': true,
      };
      final unknown = BedrockSessionEvent.fromJson(raw);
      expect(unknown.event, isA<UnknownSessionEvent>());
      expect(unknown.content, isNull);
      expect(unknown.toJson(), raw);
      expect(BedrockSessionResource.fromJson(raw).toJson(), raw);
      const reply = <String, dynamic>{
        'type': 'user.mcp_elicitation_response',
        'id': 'ack',
        'sent_by': null,
        'session_thread_id': null,
        'processed_at': null,
        'mcp_elicitation_id': 'ask',
        'response': {'type': 'accept'},
      };
      expect(BedrockSessionEvent.fromJson(reply).elicitationResponse, 'accept');
      for (final key in reply.keys) {
        expect(
          () => BedrockSessionEvent.fromJson({...reply}..remove(key)),
          throwsFormatException,
          reason: key,
        );
      }
      final malformed = {...reply, 'response': const <String, dynamic>{}};
      expect(
        () => BedrockSessionEvent.fromJson(malformed),
        throwsFormatException,
      );
      expect(
        () => BedrockSessionEvent.fromJson(const {
          'type': 'session.updated',
          'id': 'u',
          'processed_at': _time,
          'agent': null,
          'sent_by': null,
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'validate event groups, documents, sandbox paths and mount restrictions',
    () {
      final message = BedrockEventParams.message([
        BedrockContent.text('hello'),
      ]);
      final events = sessions.events('s');
      expect(
        () => events.send([
          message,
          BedrockEventParams.elicitation('ask', BedrockMcpDecision.accept),
        ]),
        throwsArgumentError,
      );
      expect(
        () => events.send(List.filled(1001, message)),
        throwsArgumentError,
      );
      expect(
        () => BedrockContent.document(mediaType: 'image/png', base64: 'AQ=='),
        throwsArgumentError,
      );
      expect(BedrockContent.document(base64: 'AQ==').toJson()['source'], {
        'type': 'base64',
        'media_type': 'application/pdf',
        'data': 'AQ==',
      });
      for (final path in ['relative', '/a/../b', '/a/{session_id}', '/a/\n']) {
        expect(() => BedrockResourceParams.sandbox(path), throwsArgumentError);
      }
      for (final path in [
        '/mnt/workspace',
        '/mnt/workspace/o',
        '/mnt/a/../b',
        '/mnt/folder/',
        '/a',
      ]) {
        expect(
          () => BedrockResourceParams.s3Mount(
            s3Uri: 's3://bucket/notes/',
            region: 'us-west-2',
            mountPath: path,
            mountAs: MountMode.readWrite,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => BedrockResourceParams.s3Mount(
          s3Uri: 's3://bucket/notes/',
          region: 'us-west-2',
          mountPath: '/mnt/notes',
          mountAs: MountMode.readOnly,
          isOutput: true,
        ),
        throwsArgumentError,
      );
      expect(transport.requests, isEmpty);
    },
  );
  test('summaries retain unfamiliar attachments without interpreting them', () {
    final fixture = {
      ..._summary,
      'resources': const [
        {'type': 'future', 'id': 42},
      ],
    };
    final result = BedrockSessionListItem.fromJson(fixture);
    expect(result.resources.single.type, 'future');
    expect(result.resources.single.memoryStoreId, isNull);
    expect(result.toJson(), fixture);
  });

  test('cancellation while signing prevents the HTTP request', () async {
    final started = Completer<void>();
    final abort = Completer<void>();
    final delayed = Completer<ClaudeAwsCredentials>();
    final slow = AnthropicBedrockAgentsClient(
      region: 'us-west-2',
      credentials: () {
        started.complete();
        return delayed.future;
      },
      httpClient: transport,
    );
    addTearDown(slow.close);
    final done = slow.sessions
        .threads('s')
        .stream('t', abortTrigger: abort.future)
        .drain<void>();
    await started.future;
    abort.complete();
    await expectLater(
      done.timeout(const Duration(seconds: 3)),
      throwsA(isA<AbortedException>()),
    );
    delayed.complete(
      const ClaudeAwsCredentials(
        accessKeyId: 'fixture',
        secretAccessKey: 'test-value',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(transport.requests, isEmpty);
  });
}
