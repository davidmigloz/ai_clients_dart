import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  const wait = {'type': 'wait_20261101', 'name': 'wait'};
  final definition = ToolDefinition.builtIn(BuiltInTool.wait());
  final job = ToolDefinition.custom(
    const Tool(name: 'job', inputSchema: InputSchema()),
  );
  const running = ToolResultInputBlock(
    toolUseId: 'a',
    status: ToolResultStatus.running,
  );
  final input = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    maxTokens: 1024,
    tools: [job, definition],
    messages: [
      InputMessage.user('Run a job'),
      InputMessage.assistantBlocks([
        InputContentBlock.toolUse(id: 'a', name: 'job', input: {}),
      ]),
      InputMessage.userBlocks(const [running]),
      InputMessage.assistantBlocks([
        InputContentBlock.toolUse(
          id: 'b',
          name: 'wait',
          input: {'timeout_seconds': 5},
        ),
      ]),
      InputMessage.userBlocks([
        InputContentBlock.toolResultText(
          toolUseId: 'b',
          text: 'A result arrived.',
        ),
        InputContentBlock.toolResultText(
          toolUseId: 'a',
          text: 'Done',
          status: ToolResultStatus.completed,
        ),
      ]),
    ],
  );
  late AnthropicClient client;
  late MockHttpClient transport;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
  });
  Map<String, dynamic> body() {
    final request = transport.lastRequest! as http.Request;
    expect(request.headers['anthropic-beta'], isNull);
    return jsonDecode(request.body) as Map<String, dynamic>;
  }

  test('wait parses through tool definitions and inline replay', () {
    expect(definition.toJson(), wait);
    expect(ToolDefinition.fromJson(wait), definition);
    final raw = {'type': 'tool_definition', 'definition': wait};
    final change =
        ToolChangeReference.fromJson(raw) as ToolChangeInlineDefinition;
    expect(change.definition, definition);
    expect(change.toJson(), raw);
    for (final n in [1, 86400]) {
      final tool = WaitTool(
        maxWaitSeconds: n,
        cacheControl: const CacheControlEphemeral(),
      );
      expect(tool.toJson(), {
        ...wait,
        'max_wait_seconds': n,
        'cache_control': {'type': 'ephemeral'},
      });
      expect(BuiltInTool.fromJson(tool.toJson()), tool);
      expect(
        tool.copyWith(maxWaitSeconds: null, cacheControl: null),
        WaitTool(),
      );
    }
    for (final n in [0, 86401]) {
      expect(() => BuiltInTool.wait(maxWaitSeconds: n), throwsRangeError);
    }
    for (final n in [0, 86401, 1.2, '10', null]) {
      expect(
        () => ToolDefinition.fromJson({...wait, 'max_wait_seconds': n}),
        throwsFormatException,
      );
    }
    expect(
      () => ToolDefinition.fromJson({...wait, 'name': 'job'}),
      throwsFormatException,
    );
  });
  test('legacy and explicit statuses stay distinct and round trip', () {
    const base = {'type': 'tool_result', 'tool_use_id': 'a'};
    for (final status in ToolResultStatus.values) {
      final result = ToolResultInputBlock.text(
        toolUseId: 'a',
        text: 'status',
        status: status,
      );
      expect(result.toJson(), {
        ...base,
        'status': status.name,
        'content': [
          {'type': 'text', 'text': 'status'},
        ],
      });
      expect(InputContentBlock.fromJson(result.toJson()), result);
      expect(result.copyWith(status: null), isNot(result));
      expect(result.copyWith(), result);
    }
    expect(running.copyWith(status: null, isError: false).toJson(), {
      ...base,
      'is_error': false,
    });
    for (final value in [true, false]) {
      expect(
        () => running.copyWith(isError: value).toJson(),
        throwsArgumentError,
      );
    }
    expect(
      () => running.copyWith(toolsetName: 'browser').toJson(),
      throwsArgumentError,
    );
    expect(
      () => running.copyWith(status: ToolResultStatus.failed).toJson(),
      throwsArgumentError,
    );
    for (final data in [
      for (final v in [true, false, null]) {'status': 'running', 'is_error': v},
      {'status': 'failed', 'content': ''},
      {'status': 'running', 'toolset_name': 'browser'},
      {
        'status': 'running',
        'content': [
          {'type': 'tool_reference', 'tool_name': 'job'},
        ],
      },
      {'status': 'new'},
      {'status': null},
      {'is_error': 'false'},
    ]) {
      expect(
        () => InputContentBlock.fromJson({...base, ...data}),
        throwsFormatException,
      );
    }
  });
  test(
    'create, count and stream preserve paired calls without a beta',
    () async {
      transport
        ..queueJsonResponse(MockResponses.message())
        ..queueJsonResponse({'input_tokens': 7})
        ..queueStreamingResponse(MockResponses.streamingEvents());
      await client.messages.create(input);
      final data = body();
      expect((data['tools'] as List).last, wait);
      final messages = data['messages'] as List;
      expect(messages[2], {
        'role': 'user',
        'content': [
          {'type': 'tool_result', 'tool_use_id': 'a', 'status': 'running'},
        ],
      });
      expect(messages[4], {
        'role': 'user',
        'content': [
          {
            'type': 'tool_result',
            'tool_use_id': 'b',
            'content': [
              {'type': 'text', 'text': 'A result arrived.'},
            ],
          },
          {
            'type': 'tool_result',
            'tool_use_id': 'a',
            'content': [
              {'type': 'text', 'text': 'Done'},
            ],
            'status': 'completed',
          },
        ],
      });
      expect(MessageCreateRequest.fromJson(data).toJson(), data);
      await client.messages.countTokens(
        TokenCountRequest.fromMessageCreateRequest(input),
      );
      expect(body()['messages'], messages);
      expect(body()['tools'], data['tools']);
      await client.messages.createStream(input).finalMessage();
      expect(body(), {...data, 'stream': true});
    },
  );
  test('batches leave unsupported async tools for per-item errors', () async {
    transport.queueJsonResponse(MockResponses.messageBatch());
    final batch = MessageBatchCreateRequest(
      requests: [BatchRequestItem(customId: 'item', params: input)],
    );
    await client.messages.batches.create(batch);
    expect(body(), {
      'requests': [
        {'custom_id': 'item', 'params': input.toJson()},
      ],
    });
  });
  test('require wait even after completion and reject running wait', () async {
    for (final invalid in [
      input.copyWith(tools: [job]),
      for (final legacy in [true, false])
        input.copyWith(
          tools: [job, definition, ToolDefinition.builtIn(BuiltInTool.bash())],
          messages: [
            input.messages.first,
            InputMessage.assistantBlocks([
              ToolUseInputBlock(
                id: 'a',
                name: legacy ? 'bash' : 'job',
                input: const {},
                caller: legacy
                    ? null
                    : ToolCaller.server(
                        type: 'code_execution_20260120',
                        toolId: 'code',
                      ),
              ),
            ]),
            input.messages[2],
          ],
        ),
      input.copyWith(
        messages: [
          ...input.messages.take(4),
          InputMessage.userBlocks([running.copyWith(toolUseId: 'b')]),
        ],
      ),
    ]) {
      await expectLater(
        client.messages.create(invalid),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        client.messages.countTokens(
          TokenCountRequest.fromMessageCreateRequest(invalid),
        ),
        throwsA(isA<ValidationException>()),
      );
    }
    expect(transport.requests, isEmpty);
  });
  test(
    'classify calls when defined, and wait availability after the last turn',
    () async {
      final custom = ToolDefinition.custom(
        const Tool(name: 'bash', inputSchema: InputSchema()),
      );
      final builtIn = ToolDefinition.builtIn(BuiltInTool.bash());
      final removeWait = InputMessage.systemBlocks([
        InputContentBlock.toolRemoval(tool: ToolChangeReference.tool('wait')),
      ]);
      final restoreWait = InputMessage.systemBlocks([
        InputContentBlock.toolAddition(tool: ToolChangeReference.tool('wait')),
      ]);
      InputMessage define(ToolDefinition value) => InputMessage.systemBlocks([
        InputContentBlock.toolAddition(
          tool: ToolChangeReference.definition(value),
        ),
      ]);
      MessageCreateRequest changed(
        ToolDefinition initial,
        ToolDefinition replacement,
        List<InputMessage> changes,
      ) => input.copyWith(
        tools: [definition, initial],
        messages: [
          input.messages.first,
          define(replacement),
          InputMessage.assistantBlocks([
            InputContentBlock.toolUse(id: 'a', name: 'bash', input: {}),
          ]),
          input.messages[2],
          ...changes,
        ],
      );
      const flags = ['inline-tools-2026-09-15'];
      transport.queueJsonResponse(MockResponses.message());
      await client.messages.create(
        changed(builtIn, custom, [removeWait, restoreWait]),
        betas: flags,
      );
      expect(transport.requests.single.headers['anthropic-beta'], flags.single);
      for (final invalid in [
        changed(custom, builtIn, []),
        changed(builtIn, custom, [removeWait]),
        changed(builtIn, custom, [
          define(
            ToolDefinition.custom(
              const Tool(name: 'wait', inputSchema: InputSchema()),
            ),
          ),
          restoreWait,
        ]),
      ]) {
        await expectLater(
          client.messages.create(invalid, betas: flags),
          throwsA(isA<ValidationException>()),
        );
      }
      expect(transport.requests, hasLength(1));
    },
  );
  test('a continuation can inherit wait from the thread', () async {
    transport.queueJsonResponse(MockResponses.message());
    await client.messages.create(
      input.copyWith(
        thread: const MessageThreadParam.continueFrom('msg_id'),
        tools: null,
        messages: [input.messages[2]],
      ),
      betas: const ['message-threads-2026-08-12'],
    );
    final request = transport.lastRequest! as http.Request;
    expect(request.body, contains('"status":"running"'));
    expect(request.body, isNot(contains('"tools"')));
  });

  test(
    'runner refuses built-in wait but supports custom tools named wait',
    () async {
      var calls = 0;
      final tool = RunnableMessageTool<int>(
        definition: const Tool(name: 'wait', inputSchema: InputSchema()),
        decode: (_) => 1,
        run: (input, call) {
          calls++;
          return MessageToolResult.text('ok');
        },
      );
      await expectLater(
        client.messages.runTools(input, tools: const []),
        throwsArgumentError,
      );
      expect(transport.requests, isEmpty);
      transport
        ..queueJsonResponse({
          ...MockResponses.message(),
          'stop_reason': 'tool_use',
          'content': [
            {
              'type': 'tool_use',
              'id': 'call',
              'name': 'wait',
              'input': <String, dynamic>{},
            },
          ],
        })
        ..queueJsonResponse(MockResponses.message());
      await client.messages.runTools(
        input.copyWith(tools: null, messages: [input.messages.first]),
        tools: [tool],
        maxIterations: 2,
      );
      expect(calls, 1);
      expect(transport.requests, hasLength(2));
    },
  );
}
