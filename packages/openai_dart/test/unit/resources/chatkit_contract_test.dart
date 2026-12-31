import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object> _session = {
  'object': 'chatkit.session',
  'id': 'cs',
  'expires_at': 100,
  'client_secret': 'private-fixture',
  'workflow': {
    'id': 'wf',
    'version': null,
    'state_variables': null,
    'tracing': {'enabled': false},
  },
  'user': 'u',
  'status': 'active',
  'max_requests_per_1_minute': 5,
  'rate_limits': {'max_requests_per_1_minute': 5},
  'chatkit_configuration': {
    'history': {'enabled': true, 'recent_threads': null},
    'automatic_thread_titling': {'enabled': false},
    'file_upload': {'enabled': true, 'max_file_size': null, 'max_files': null},
  },
};
const Map<String, Object?> _thread = {
  'id': 't',
  'user': 'u',
  'title': null,
  'created_at': 1,
  'object': 'chatkit.thread',
  'status': {'type': 'locked', 'reason': null},
};
const _request = CreateChatSessionRequest(
  user: 'u',
  workflow: WorkflowParam(id: 'wf', stateVariables: {'k': true}),
  expiresAfter: 600,
);
const Map<String, Object> _item = {
  'id': 'i',
  'type': 'chatkit.widget',
  'object': 'chatkit.thread_item',
  'thread_id': 't',
  'created_at': 1,
};
const Map<String, String?> _task = {
  'type': 'custom',
  'heading': null,
  'summary': 'example',
};
Map<String, dynamic> _page(List<Object> values) => {
  'object': 'list',
  'data': values,
  'first_id': null,
  'last_id': null,
  'has_more': false,
};

OpenAIClient _client(Object Function(http.Request) reply) {
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('fake'),
      logLevel: Level.FINEST,
      baseUrl: 'https://example.invalid/proxy/v1',
    ),
    httpClient: MockClient((request) async {
      expect(request.headers['openai-beta'], 'chatkit_beta=v1');
      expect(request.headers['authorization'], 'Bearer fake');
      expect(request.url.pathSegments.take(3), ['proxy', 'v1', 'chatkit']);
      final value = reply(request);
      return value is http.Response
          ? value
          : http.Response.bytes(utf8.encode(jsonEncode(value)), 200);
    }),
  );
  addTearDown(client.close);
  return client;
}

class _ConflictingAuth implements AuthProvider {
  _ConflictingAuth({this.fail = false});
  final bool fail;
  @override
  Map<String, String> getHeaders() {
    if (fail) throw StateError('sensitive-provider');
    return {
      'OpenAI-Beta': 'unrelated',
      'CONTENT-TYPE': 'text/plain; charset=iso-8859-1',
      'aCCept': 'text/plain',
    };
  }
}

void main() {
  test('ChatKit projections keep nested extensions and future metadata', () {
    final fields = <String, dynamic>{
      'future': [1],
    };
    final wire = {
      ..._session,
      'status': 'suspended',
      'extra': fields,
      'workflow': {
        'id': 'w',
        'version': 23,
        'state_variables': null,
        'tracing': {'enabled': true, 'ext': true},
      },
    };
    final model = ChatSession.fromJson(wire);
    expect(model.status, ChatSessionStatus.unknown);
    expect(model.unrecognizedStatus, 'suspended');
    expect(model.workflow.version, isNull);
    expect(model.copyWith().toJson(), wire);
    fields.clear();
    expect(
      (model.additionalProperties['extra'] as Map).clear,
      throwsUnsupportedError,
    );
    final edited = model.copyWith(
      status: ChatSessionStatus.active,
      workflow: model.workflow.copyWith(version: null),
    );
    expect(edited.unrecognizedStatus, isNull);
    expect((edited.toJson()['workflow'] as Map)['version'], isNull);
    expect(edited.toString(), isNot(contains('private-fixture')));
    for (final key in [
      'id',
      'client_secret',
      'workflow',
      'expires_at',
      'status',
    ]) {
      expect(
        () => ChatSession.fromJson({...wire, key: null}),
        throwsFormatException,
        reason: key,
      );
    }
    final row = {
      ..._thread,
      'title': 42,
      'ext': true,
      'status': {'type': 'archived', 'reason': 42},
    };
    final thread = ChatkitThread.fromJson(row);
    expect(thread.copyWith().toJson(), row);
    expect(thread.title, isNull);
    expect(thread.copyWith(title: 'edited').toJson()['title'], 'edited');
    expect(thread.status.copyWith(reason: 'ok').toJson()['reason'], 'ok');
    final upload = ChatSessionFileUpload.fromJson(const {
      'enabled': true,
      'max_files': 'lots',
      'max_file_size': null,
    });
    expect(upload.maxFiles, isNull);
    expect(upload.copyWith().toJson()['max_files'], 'lots');
    expect(upload.copyWith(maxFiles: 3).toJson()['max_files'], 3);
  });

  test(
    'ChatKit pages require usable continuations and report row positions',
    () {
      for (final parse in <Object Function(Map<String, dynamic>)>[
        ChatkitThreadList.fromJson,
        ThreadItemList.fromJson,
      ]) {
        for (final token in <Object?>[null, '', '  ', 3]) {
          expect(
            () => parse(
              _page([])
                ..['has_more'] = true
                ..['last_id'] = token,
            ),
            throwsFormatException,
          );
        }
        expect(
          () => parse(
            _page([
              {'id': 12},
            ]),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'field',
              contains('data[0]'),
            ),
          ),
        );
      }
      final wire = _page([_thread])..['ext'] = true;
      expect(ChatkitThreadList.fromJson(wire).copyWith().toJson(), wire);
      final old = ThreadItem.fromJson(const {
        'id': 'i',
        'type': 'future',
        'thread_id': 1,
        'created_at': 'n/a',
      });
      expect(old.threadId, isNull);
      expect(old.createdAt, isNull);
      expect(old.toJson()['created_at'], 'n/a');
    },
  );

  test(
    'Private UTF-8 session headers win over configured and refreshed values',
    () async {
      final client = OpenAIClient(
        config: OpenAIConfig(authProvider: _ConflictingAuth()),
        httpClient: MockClient((request) async {
          expect(request.headers['openai-beta'], 'chatkit_beta=v1');
          expect(request.headers['content-type'], 'application/json');
          expect(request.headers['accept'], 'application/json');
          expect(
            (jsonDecode(utf8.decode(request.bodyBytes)) as Map)['user'],
            '私',
          );
          return http.Response(jsonEncode(_session), 200);
        }),
      );
      addTearDown(client.close);
      await client.chatkit.sessions.create(
        const CreateChatSessionRequest(
          user: '私',
          workflow: WorkflowParam(id: 'wf'),
        ),
      );
    },
  );
  test(
    'Private header construction does not print failing provider data',
    () async {
      final client = OpenAIClient(
        config: OpenAIConfig(authProvider: _ConflictingAuth(fail: true)),
        httpClient: MockClient((_) async => fail('no dispatch')),
      );
      addTearDown(client.close);
      await expectLater(
        client.chatkit.threads.list(),
        throwsA(
          predicate<Object>(
            (e) => !e.toString().contains('sensitive-provider'),
          ),
        ),
      );
    },
  );
  test(
    'Decoded page collections are immutable and compare by row and cursor',
    () {
      final page = ChatkitThreadList.fromJson(_page([_thread]));
      expect(page.data.clear, throwsUnsupportedError);
      expect(
        page,
        isNot(
          ChatkitThreadList.fromJson(
            _page([_thread])
              ..['has_more'] = true
              ..['last_id'] = 't',
          ),
        ),
      );
      final rows = ThreadItemList.fromJson(
        _page([
          {'id': 'one', 'type': 'user_message'},
        ]),
      );
      expect(rows.data.clear, throwsUnsupportedError);
      expect(
        rows,
        isNot(
          ThreadItemList.fromJson(
            _page([
              {'id': 'two', 'type': 'user_message'},
            ]),
          ),
        ),
      );
      expect(
        ChatkitThreadStatus.locked(reason: 'ab'),
        isNot(ChatkitThreadStatus.locked(reason: 'cd')),
      );
    },
  );

  test('Nested request overrides do not force unrelated switches', () {
    const request = CreateChatSessionRequest(
      user: 'u',
      workflow: WorkflowParam(id: 'w', tracing: TracingParam()),
      rateLimits: RateLimitsParam(),
      chatkitConfiguration: ChatkitConfigurationParam(
        history: HistoryParam(recentThreads: 2),
        fileUpload: FileUploadParam(maxFiles: 3),
        automaticThreadTitling: AutomaticThreadTitlingParam(),
      ),
    );
    expect(request.toJson(), {
      'user': 'u',
      'workflow': {'id': 'w', 'tracing': <String, Object>{}},
      'rate_limits': <String, Object>{},
      'chatkit_configuration': {
        'history': {'recent_threads': 2},
        'file_upload': {'max_files': 3},
        'automatic_thread_titling': <String, Object>{},
      },
    });
  });
  test('Required nullable response keys cannot silently disappear', () {
    expect(
      () => ChatkitWorkflow.fromJson(const {
        'id': 'w',
        'state_variables': null,
        'version': null,
        'tracing': null,
      }),
      throwsFormatException,
    );
    expect(
      () => ChatkitWorkflow.fromJson(const {
        'id': 'w',
        'tracing': {'enabled': false},
      }),
      throwsFormatException,
    );
    expect(
      () => ChatkitThread.fromJson(Map.of(_thread)..remove('title')),
      throwsFormatException,
    );
    expect(
      () => ChatkitThreadStatus.fromJson(const {'type': 'locked'}),
      throwsFormatException,
    );
    expect(
      () => ChatSessionHistory.fromJson(const {'enabled': true}),
      throwsFormatException,
    );
    expect(
      () => ChatSessionFileUpload.fromJson(const {'enabled': true}),
      throwsFormatException,
    );
    for (final key in ['first_id', 'last_id']) {
      expect(
        () => ChatkitThreadList.fromJson(_page([])..remove(key)),
        throwsFormatException,
      );
      expect(
        () => ThreadItemList.fromJson(_page([])..remove(key)),
        throwsFormatException,
      );
    }
  });

  setUp(() {
    final previous = hierarchicalLoggingEnabled;
    hierarchicalLoggingEnabled = true;
    addTearDown(() {
      hierarchicalLoggingEnabled = previous;
    });
  });
  test(
    'Session expiry uses an anchored duration and logs exclude the secret',
    () async {
      final records = <String>[];
      final subscription = Logger.root.onRecord.listen(
        (r) => records.add(r.message),
      );
      addTearDown(subscription.cancel);
      var sends = 0;
      final sessions = _client((r) {
        sends++;
        expect(r.method, 'POST');
        if (sends == 1) {
          expect(r.url.pathSegments.last, 'sessions');
          expect(jsonDecode(r.body), {
            'workflow': {
              'id': 'wf',
              'state_variables': {'k': true},
            },
            'user': 'u',
            'expires_after': {'anchor': 'created_at', 'seconds': 600},
          });
          return _session;
        }
        expect(r.url.pathSegments.skip(3), ['sessions', 'cs/?', 'cancel']);
        expect(r.bodyBytes, isEmpty);
        return Map.of(_session)..['status'] = 'cancelled';
      }).chatkit.sessions;
      final value = await sessions.create(_request);
      expect(value.toJson(), _session);
      expect(value.toString(), isNot(contains('private-fixture')));
      expect((await sessions.cancel('cs/?')).isCancelled, isTrue);
      expect(sends, 2);
      expect(records.join(), isNot(contains('private-fixture')));
    },
  );
  test(
    'Thread user filter, zero limit and opaque IDs survive encodings',
    () async {
      final threads = _client((r) {
        if (r.url.pathSegments.length == 4) {
          expect(r.url.queryParameters, {
            'user': 'a+b @',
            'limit': '0',
            'after': 'a',
            'order': 'asc',
          });
          return _page([_thread]);
        }
        expect(r.url.pathSegments.last, 'a/#b');
        if (r.method == 'GET') return _thread;
        expect(r.method, 'DELETE');
        return {'object': 'chatkit.thread.deleted', 'id': 't', 'deleted': true};
      }).chatkit.threads;
      final page = await threads.list(
        user: 'a+b @',
        limit: 0,
        after: 'a',
        order: 'asc',
      );
      expect(page.data.single.status.isLocked, isTrue);
      expect((await threads.retrieve('a/#b')).toJson(), _thread);
      expect((await threads.delete('a/#b')).deleted, isTrue);
    },
  );
  test(
    'All six item shapes decode, retain unknown fields and protect nested snapshots',
    () async {
      final content = [
        {'type': 'quoted_text', 'text': '私'},
      ];
      final raw = [
        {..._item, 'widget': 'definition', 'extra': true},
        {
          ..._item,
          'type': 'chatkit.user_message',
          'content': content,
          'attachments': <Object>[],
          'inference_options': {
            'model': null,
            'tool_choice': {'id': 'tool'},
          },
        },
        {
          ..._item,
          'type': 'chatkit.assistant_message',
          'content': [
            {
              'type': 'output_text',
              'text': 'answer',
              'annotations': [
                {
                  'type': 'url',
                  'source': {'type': 'url', 'url': 'link'},
                },
              ],
            },
          ],
        },
        {
          ..._item,
          'type': 'chatkit.client_tool_call',
          'status': 'completed',
          'call_id': 'call',
          'name': 'name',
          'arguments': '{}',
          'output': null,
        },
        {
          ..._item,
          'type': 'chatkit.task',
          'task_type': 'thought',
          'summary': null,
          'heading': null,
        },
        {
          ..._item,
          'type': 'chatkit.task_group',
          'tasks': [_task],
        },
        {..._item, 'type': 'chatkit.future'},
      ];
      final threads = _client((r) {
        expect(r.url.pathSegments.skip(3), ['threads', 't/?', 'items']);
        expect(r.url.queryParameters, {
          'limit': '100',
          'order': 'desc',
          'before': 'a',
        });
        return _page(raw);
      }).chatkit.threads;
      final page = await threads.items.list(
        't/?',
        limit: 100,
        before: 'a',
        order: 'desc',
      );
      expect(page.toJson(), _page(raw));
      final rows = page.data;
      expect(rows[0].isWidgetMessage, isTrue);
      expect((rows[0] as ChatkitWidget).widget, 'definition');
      expect((rows[1] as ChatkitUserMessage).content.single.text, '私');
      expect((rows[1] as ChatkitUserMessage).inferenceOptions?.toolId, 'tool');
      expect(
        (rows[2] as ChatkitAssistantMessage)
            .content
            .single
            .annotations
            .single
            .url,
        'link',
      );
      expect((rows[3] as ChatkitClientToolCall).callId, 'call');
      expect((rows[4] as ChatkitTask).task.type, 'thought');
      expect((rows[5] as ChatkitTaskGroup).tasks.single.summary, 'example');
      expect(rows[6].type, 'chatkit.future');
      expect(() => rows[1].json.clear(), throwsUnsupportedError);
      expect(
        ThreadItem.fromJson(const {
          'id': 'i',
          'type': 'user_message',
        }).isUserMessage,
        isTrue,
      );
    },
  );
  test(
    'Rejects malformed items, workflow data and invalid pagination before dispatch',
    () async {
      final client = _client((_) => fail('unexpected request'));
      expect(() => ThreadItem.fromJson(_item), throwsFormatException);
      for (final seconds in [0, 601]) {
        await expectLater(
          client.chatkit.sessions.create(
            CreateChatSessionRequest(
              user: 'u',
              workflow: _request.workflow,
              expiresAfter: seconds,
            ),
          ),
          throwsFormatException,
        );
      }
      await expectLater(
        client.chatkit.sessions.create(
          const CreateChatSessionRequest(
            user: 'u',
            workflow: WorkflowParam(id: 'w', stateVariables: {'k': null}),
          ),
        ),
        throwsFormatException,
      );
      await expectLater(
        client.chatkit.threads.list(user: ''),
        throwsFormatException,
      );
      await expectLater(
        client.chatkit.threads.items.list('t', limit: 101),
        throwsRangeError,
      );
      await expectLater(
        client.chatkit.threads.delete('..'),
        throwsFormatException,
      );
      await expectLater(
        client.chatkit.sessions.create(
          _request,
          abortTrigger: Future<void>.value(),
        ),
        throwsA(isA<AbortedException>()),
      );
    },
  );
  test(
    'Malformed payloads cannot print secrets and closed clients fail locally',
    () async {
      final client = _client((_) => http.Response('private-fixture', 200));
      final sessions = client.chatkit.sessions;
      await expectLater(
        sessions.create(_request),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'diagnostics',
            isNot(contains('private-fixture')),
          ),
        ),
      );
      client.close();
      await expectLater(sessions.create(_request), throwsStateError);
    },
  );
}
