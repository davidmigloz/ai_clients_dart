import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object> _tool = {
  'type': 'mcp',
  'server_label': 'docs',
  'tunnel_id': 'tunnel_test',
  'authorization': 'secret-token',
  'headers': {'X-Key': 'secret-header'},
  'server_description': 'private docs',
};
const _input = {'model': 'test', 'input': 'hello'};

void main() {
  test(
    'open allowed entries retain partial MCP definitions without forcing them',
    () {
      for (final value in [
        {'type': 'mcp'},
        {'type': 'mcp', 'name': 'read'},
        {'type': 'mcp', 'server_label': 'docs', 'name': 42},
      ]) {
        final allowed = {
          'type': 'allowed_tools',
          'mode': 'auto',
          'tools': [value],
        };
        final choice =
            ResponseToolChoice.fromJson(allowed)
                as ResponseToolChoiceAllowedTools;
        expect(choice.tools.single, isA<SpecificToolDefinition>());
        expect(choice.toJson(), allowed);
        expect(() => ResponseToolChoice.fromJson(value), throwsFormatException);
        final returned = Response.fromJson({..._minimal, 'tool_choice': value});
        expect(returned.toolChoice, isNull);
        expect(returned.rawJson['tool_choice'], value);
        expect(returned.copyWith(model: 'test').toJson()['tool_choice'], value);
      }
    },
  );
  test(
    'malformed successful bodies never attach tool data to JSON errors',
    () async {
      final records = _record();
      final client = _client(
        (_) async => http.Response(
          '{"tools":[{"type":"mcp","authorization":"secret-token"',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final failure = throwsA(
        isA<FormatException>()
            .having((e) => e.source, 'source', isNull)
            .having(
              (e) => e.toString(),
              'diagnostics',
              isNot(contains('secret-token')),
            ),
      );
      await expectLater(client.responses.create(_request), failure);
      await expectLater(client.responses.retrieve('r'), failure);
      await expectLater(client.responses.list(), failure);
      await expectLater(client.responses.cancel('r'), failure);
      await expectLater(client.responses.inputItems.list('r'), failure);
      await expectLater(
        client.responses.inputTokens.count(tools: _request.tools),
        failure,
      );
      await expectLater(
        client.responses.compact(
          CompactResponseRequest(model: 'test', tools: _request.tools),
        ),
        failure,
      );
      await expectLater(client.conversations.retrieve('c'), failure);
      await expectLater(client.conversations.items.list('c'), failure);
      expect(records.join(), isNot(contains('secret-token')));
    },
  );
  test(
    'forced MCP and hosted choices round-trip alone and in allowed lists',
    () {
      for (final raw in [
        {'type': 'mcp', 'server_label': 'docs'},
        {'type': 'mcp', 'server_label': 'docs', 'name': null},
        {'type': 'mcp', 'server_label': 'docs', 'name': 'lookup'},
      ]) {
        final choice =
            ResponseToolChoice.fromJson(raw) as ResponseToolChoiceMcp;
        expect(choice.copyWith().toJson(), raw);
        expect(choice.hashCode, choice.copyWith().hashCode);
        expect(
          choice.copyWith(name: null),
          ResponseToolChoice.mcp(serverLabel: 'docs'),
        );
        final body = {..._input, 'tool_choice': raw};
        expect(CreateResponseRequest.fromJson(body).toJson(), body);
        expect(
          Response.fromJson({..._minimal, 'tool_choice': raw}).toolChoice,
          choice,
        );
      }
      for (final type in [
        'file_search',
        'computer',
        'computer_use',
        'computer_use_preview',
        'image_generation',
        'code_interpreter',
      ]) {
        final choice = ResponseToolChoice.hosted(type);
        expect(ResponseToolChoice.fromJson(choice.toJson()), choice);
        expect(choice.copyWith().hashCode, choice.hashCode);
      }
      const allowed = {
        'type': 'allowed_tools',
        'tools': [
          {'type': 'mcp', 'server_label': 'docs'},
          {'type': 'image_generation'},
          {'type': 'function', 'name': 'lookup'},
          {
            'type': 'hosted_future',
            'options': [1, 2],
          },
        ],
        'mode': 'required',
      };
      final parsed =
          ResponseToolChoice.fromJson(allowed)
              as ResponseToolChoiceAllowedTools;
      expect(parsed.tools[0], isA<ResponseToolChoiceMcp>());
      expect(parsed.tools[1], isA<ResponseToolChoiceHosted>());
      expect(parsed.tools[2], isA<SpecificFunctionChoice>());
      expect(parsed.tools[3], isA<SpecificToolDefinition>());
      expect(parsed.copyWith().toJson(), allowed);
      expect(parsed, ResponseToolChoice.fromJson(parsed.toJson()));
      expect(
        () => parsed.copyWith(mode: ToolChoiceMode.none).toJson(),
        throwsArgumentError,
      );
      expect(
        () => ResponseToolChoice.fromJson({...allowed, 'mode': null}),
        throwsFormatException,
      );
      expect(
        () => ResponseToolChoice.fromJson({'type': 'mcp'}),
        throwsFormatException,
      );
      expect(
        () => ResponseToolChoiceMcp.fromJson(const {
          'type': 'custom',
          'server_label': 'docs',
        }),
        throwsFormatException,
      );
      expect(
        () => ResponseToolChoice.hosted('mcp').toJson(),
        throwsArgumentError,
      );
    },
  );
  test('MCP direct parsing validates tool type and closed policies', () {
    for (final value in [
      {..._tool, 'type': 'function'},
      {..._tool, 'type': null},
      {..._tool, 'require_approval': 'sometimes'},
    ]) {
      expect(() => McpTool.fromJson(value), throwsFormatException);
    }
    expect(
      () =>
          McpTool.fromJson(_tool).copyWith(requireApproval: 'future').toJson(),
      throwsArgumentError,
    );
    final raw = {
      ..._minimal,
      'tools': [
        {..._tool, 'require_approval': 'future'},
      ],
    };
    final parsed = Response.fromJson(raw);
    expect(parsed.tools, isNull);
    expect(parsed.toJson(), raw);
  });
  test(
    'MCP credentials and permissions are captured before stream subscription',
    () async {
      final names = ['read'];
      final headers = {'X-Key': 'initial'};
      final tool = McpTool(
        serverLabel: 'docs',
        tunnelId: 'test',
        headers: headers,
        allowedTools: names,
        approvalFilter: McpApprovalFilter(
          never: McpToolFilter(toolNames: names),
        ),
      );
      final client = _client((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['tools'], [
          {
            'type': 'mcp',
            'server_label': 'docs',
            'tunnel_id': 'test',
            'headers': {'X-Key': 'initial'},
            'allowed_tools': ['read'],
            'require_approval': {
              'never': {
                'tool_names': ['read'],
              },
            },
          },
        ]);
        return http.Response('data: [DONE]\n\n', 200);
      });
      final stream = client.responses.createStream(
        _request.copyWith(tools: [tool]),
      );
      final exported = tool.toJson();
      (exported['headers'] as Map<String, String>).clear();
      (exported['allowed_tools'] as List<String>).clear();
      expect(headers, isNotEmpty);
      expect(names, isNotEmpty);
      names.add('delete');
      headers['X-Key'] = 'other';
      await stream.drain<void>();
    },
  );
  test(
    'retrieved and inherited MCP credentials are private in verbose logs',
    () async {
      final records = _record();
      final client = _client((request) async {
        final body = const JsonEncoder.withIndent(' ').convert({
          ..._minimal,
          'tools': [_tool],
        });
        return http.Response(body, 200);
      });
      final retrieved = await client.responses.retrieve('resp');
      expect(
        (retrieved.tools!.single as McpTool).authorization,
        'secret-token',
      );
      await client.responses.create(_request.copyWith(tools: null));
      expect(records, isNotEmpty);
      expect(records.join(), isNot(contains('secret-token')));
      expect(records.join(), isNot(contains('secret-header')));
    },
  );
  test(
    'returned settings expose only complete projections and support edits',
    () {
      final raw = {
        ..._minimal,
        'tools': [_tool],
        'tool_choice': 'auto',
        'text': {
          'format': {'type': 'text'},
        },
      };
      final result = Response.fromJson(raw);
      expect(result.tools?.single, isA<McpTool>());
      expect(result.toolChoice, isA<ResponseToolChoiceAuto>());
      expect(result.text?.format, isNotNull);
      expect(
        result
            .copyWith(
              tools: result.tools,
              text: result.text,
              toolChoice: result.toolChoice,
            )
            .toJson(),
        raw,
      );
      expect(
        result.copyWith(tools: null, text: null, toolChoice: null).toJson(),
        _minimal,
      );
      for (final next in [
        {'type': 'future'},
        {..._tool, 'future': true},
        {'type': 'function', 'name': 5},
      ]) {
        final unknown = {
          ...raw,
          'tools': [_tool, next],
          'tool_choice': 'future',
          'text': {'future': true},
        };
        final response = Response.fromJson(unknown);
        expect(response.tools, isNull);
        expect(response.toolChoice, isNull);
        expect(response.text, isNull);
        expect(response.copyWith(model: 'test').toJson(), {
          ...unknown,
          'model': 'test',
        });
      }
    },
  );

  test('both conversation reference forms survive round trip', () {
    for (final value in <Object>[
      'conv_1',
      {'id': 'conv_2'},
    ]) {
      final body = {..._input, 'conversation': value};
      expect(CreateResponseRequest.fromJson(body).copyWith().toJson(), body);
    }
  });
  test('explicit MCP credentials and server description survive', () {
    expect(ResponseTool.fromJson(_tool).toJson(), _tool);
  });
  test('filtered selection and approval survive', () {
    final body = {
      ..._tool,
      'allowed_tools': {'read_only': false},
      'require_approval': {
        'always': {
          'tool_names': ['write'],
        },
      },
    };
    expect(ResponseTool.fromJson(body).toJson(), body);
  });
  test(
    'conversation object edits retain extensions and protect identifiers',
    () {
      final extra = ['secret-info'];
      final param = ConversationParam.fromJson({
        'id': 'secret-id',
        'future': extra,
      });
      extra.clear();
      expect(param.toString(), isNot(contains('secret')));
      expect(param.copyWith(id: 'next').toJson(), {
        'id': 'next',
        'future': ['secret-info'],
      });
      expect(param.copyWith(), param);
      expect(param.copyWith().hashCode, param.hashCode);
      expect(
        const ConversationParam.id('a'),
        isNot(const ConversationParam.reference('a')),
      );
      expect(
        const ConversationParam.reference('a'),
        ConversationParam.fromJson(const {'id': 'a'}),
      );
      expect(
        () => ConversationParam.fromJson(const {'id': 5}),
        throwsFormatException,
      );
      final parsed = Response.fromJson(_reply);
      expect(parsed.completedAt, 1.25);
      expect(parsed.conversation?.id, 'secret-id');
      expect(parsed.maxToolCalls, 2);
      expect(parsed.topLogprobs, 0);
      expect(parsed.copyWith(model: 'b').toJson(), {..._reply, 'model': 'b'});
      expect(
        parsed
            .copyWith(
              conversation: null,
              completedAt: null,
              maxToolCalls: null,
              topLogprobs: null,
            )
            .toJson(),
        _minimal,
      );
      expect(
        parsed
            .copyWith(conversation: parsed.conversation?.copyWith(id: 'b'))
            .toJson()['conversation'],
        {'id': 'b', 'future': true},
      );
      expect(parsed.conversation.toString(), isNot(contains('secret')));
      final unknown = {
        ..._minimal,
        'conversation': ['future'],
        'completed_at': null,
        'top_logprobs': 'future',
      };
      final future = Response.fromJson(unknown);
      expect(future.conversation, isNull);
      expect(future.topLogprobs, isNull);
      expect(future.copyWith().toJson(), unknown);
    },
  );
  test(
    'MCP filters own decoded values, compare by value and reject widening',
    () {
      final names = ['read'];
      final headers = {'X-Test': 'secret'};
      final tool = McpTool.fromJson({
        ..._tool,
        'headers': headers,
        'allowed_tools': {'tool_names': names},
        'require_approval': const {
          'never': {'read_only': true},
        },
        'allowed_callers': const ['direct'],
      });
      names.clear();
      headers.clear();
      expect(tool.headers, {'X-Test': 'secret'});
      expect(tool.allowedToolsFilter?.toolNames, ['read']);
      expect(() => tool.headers!.clear(), throwsUnsupportedError);
      expect(
        () => tool.allowedToolsFilter!.toolNames!.clear(),
        throwsUnsupportedError,
      );
      expect(tool, McpTool.fromJson(tool.toJson()));
      expect(tool.hashCode, tool.copyWith().hashCode);
      expect(
        tool.copyWith(headers: null, authorization: null).toJson().keys,
        isNot(contains('authorization')),
      );
      expect(
        tool.copyWith(
          approvalFilter: tool.approvalFilter!.copyWith(never: null),
        ),
        isNot(tool),
      );
      expect(
        tool.copyWith(
          allowedToolsFilter: tool.allowedToolsFilter!.copyWith(
            readOnly: false,
          ),
        ),
        isNot(tool),
      );
      expect(
        () => tool.copyWith(allowedTools: ['write']).toJson(),
        throwsArgumentError,
      );
      expect(
        () => tool.copyWith(requireApproval: 'never').toJson(),
        throwsArgumentError,
      );
      expect(
        tool
            .copyWith(allowedToolsFilter: null, allowedTools: ['read'])
            .toJson()['allowed_tools'],
        ['read'],
      );
      for (final invalid in [
        {
          'headers': {'secret': false},
        },
        {'authorization': 42},
        {'server_description': false},
        {
          'allowed_tools': [1],
        },
        {
          'allowed_tools': {'tool_names': null},
        },
        {
          'require_approval': {
            'never': {'unknown': true},
          },
        },
        {
          'require_approval': {'always': null},
        },
        {
          'require_approval': {'future': <String, Object>{}},
        },
        {
          'allowed_callers': ['unknown'],
        },
        {'allowed_callers': <String>[]},
      ]) {
        expect(
          () => McpTool.fromJson({..._tool, ...invalid}),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'conflicting references fail locally including extras and WebSocket',
    () async {
      var sends = 0;
      final client = _client((_) async {
        sends++;
        return http.Response('{}', 400);
      });
      final invalid = _request.copyWith(previousResponseId: 'prev');
      expect(
        () => CreateResponseRequest.fromJson(const {
          ..._input,
          'conversation': 'c',
          'previous_response_id': 'r',
        }),
        throwsFormatException,
      );
      expect(
        () => ResponsesCreateEvent(request: invalid).toJson(),
        throwsArgumentError,
      );
      expect(() => client.responses.createStream(invalid), throwsArgumentError);
      await expectLater(
        client.responses.create(
          _request,
          extraBody: {'previous_response_id': 'r'},
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.responses.inputTokens.count(
          previousResponseId: 'r',
          conversationParam: _request.conversation,
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.responses.inputTokens.count(
          conversation: {'id': 'c'},
          conversationParam: _request.conversation,
        ),
        throwsArgumentError,
      );
      expect(
        invalid.copyWith(conversation: null).toJson()['previous_response_id'],
        'prev',
      );
      expect(sends, 0);
    },
  );
  test('WebSocket create and terminal events share typed reference codecs', () {
    final frame = const ResponsesCreateEvent(
      request: _request,
      streamId: 'lane',
    ).toJson();
    expect(frame['conversation'], 'secret-id');
    expect(ResponsesCreateEvent.fromJson(frame).request, _request);
    final event =
        ResponsesServerEvent.fromJson(const {..._event, 'stream_id': 'lane'})
            as ResponsesStreamEvent;
    expect(
      (event.event as ResponseCompletedEvent).response.conversation?.id,
      'secret-id',
    );
  });
  for (final beta in [false, true]) {
    test('HTTP create, SSE, retrieval and token count beta=$beta', () async {
      final records = _record();
      var sends = 0;
      final client = _client((request) async {
        sends++;
        expect(request.url.queryParameters['beta'], beta ? 'true' : null);
        expect(request.headers['authorization'], 'Bearer synthetic');
        expect(request.headers.containsKey('x-key'), isFalse);
        if (request.method == 'GET') {
          expect(request.url.path, '/v1/responses/resp');
          return http.Response(jsonEncode(_reply), 200);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path.endsWith('input_tokens')) {
          expect(
            body['conversation'],
            sends == 4 ? 'secret-id' : {'id': 'secret-id'},
          );
          return http.Response('{"input_tokens":10}', 200);
        }
        expect(request.url.path, '/v1/responses');
        expect(body['conversation'], 'secret-id');
        expect(body['tools'], [_tool]);
        if (body['stream'] == true) {
          return http.Response(
            'data: ${jsonEncode(_event)}\n\n',
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }
        return http.Response(jsonEncode(_reply), 200);
      });
      final result = await client.responses.create(_request, beta: beta);
      expect(result.conversation?.id, 'secret-id');
      final stream = ResponseStreamAccumulator();
      await client.responses
          .createStream(_request, beta: beta)
          .forEach(stream.add);
      expect(stream.response, result);
      expect(await client.responses.retrieve('resp', beta: beta), result);
      await client.responses.inputTokens.count(
        conversationParam: _request.conversation,
        tools: _request.tools,
        beta: beta,
      );
      await client.responses.inputTokens.count(
        conversation: {'id': 'secret-id'},
        beta: beta,
      );
      expect(sends, 5);
      expect(records, isNotEmpty);
      expect(records.join(), isNot(contains('secret-token')));
      expect(records.join(), isNot(contains('secret-header')));
    });
  }
  test(
    'authentication values stay private through HTTP and SSE errors',
    () async {
      final records = _record();
      final client = _client(
        (_) async => http.Response('{"error":{"message":"secret-token"}}', 400),
      );
      final failure = throwsA(
        isA<ApiException>().having(
          (e) => e.toString(),
          'diagnostics',
          isNot(contains('secret-token')),
        ),
      );
      await expectLater(client.responses.create(_request), failure);
      await expectLater(
        client.responses.createStream(_request).drain<void>(),
        failure,
      );
      await expectLater(
        client.responses.compact(
          CompactResponseRequest(model: 'test', tools: _request.tools),
        ),
        failure,
      );
      expect(records.join(), isNot(contains('secret-token')));
      expect(_request.tools.toString(), isNot(contains('secret')));
      expect(_request.toString(), isNot(contains('secret')));
    },
  );
  test('factory supports both filter branches and traditional calls', () {
    final tool = ResponseTool.mcp(
      serverLabel: 'docs',
      serverUrl: 'https://secret.test',
      authorization: 'secret-token',
      headers: const {'X-Key': 'secret-header'},
      serverDescription: 'private',
      allowedToolsFilter: const McpToolFilter(readOnly: true),
      approvalFilter: const McpApprovalFilter(
        always: McpToolFilter(toolNames: ['read']),
      ),
    );
    expect(McpTool.fromJson(tool.toJson()), tool);
    expect(tool.toString(), isNot(contains('secret')));
    const old = McpTool(
      serverLabel: 'docs',
      tunnelId: 't',
      allowedTools: ['read'],
      requireApproval: 'always',
    );
    expect(McpTool.fromJson(old.toJson()), old);
  });
}

const Map<String, Object> _minimal = {
  'id': 'resp',
  'status': 'completed',
  'output': <Object>[],
};
const Map<String, Object> _reply = {
  ..._minimal,
  'conversation': {'id': 'secret-id', 'future': true},
  'completed_at': 1.25,
  'max_tool_calls': 2,
  'top_logprobs': 0,
};
const Map<String, Object> _event = {
  'type': 'response.completed',
  'response': _reply,
  'sequence_number': 1,
};
const _request = CreateResponseRequest(
  model: 'test',
  input: ResponseInput.text('hello'),
  conversation: ConversationParam.id('secret-id'),
  tools: [
    McpTool(
      serverLabel: 'docs',
      tunnelId: 'tunnel_test',
      authorization: 'secret-token',
      headers: {'X-Key': 'secret-header'},
      serverDescription: 'private docs',
    ),
  ],
);

OpenAIClient _client(Future<http.Response> Function(http.Request) handler) {
  final old = hierarchicalLoggingEnabled;
  hierarchicalLoggingEnabled = true;
  addTearDown(() {
    hierarchicalLoggingEnabled = old;
  });
  final transport = MockClient(handler);
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('synthetic'),
      baseUrl: 'https://fixture.invalid/v1',
      retryPolicy: RetryPolicy(maxRetries: 0),
      logLevel: Level.FINEST,
    ),
    httpClient: transport,
  );
  addTearDown(client.close);
  addTearDown(transport.close);
  return client;
}

List<String> _record() {
  final records = <String>[];
  final old = Logger.root.level;
  Logger.root.level = Level.ALL;
  final tap = Logger.root.onRecord.listen(
    (r) => records.add('${r.message} ${r.error}'),
  );
  addTearDown(() async {
    Logger.root.level = old;
    await tap.cancel();
  });
  return records;
}
