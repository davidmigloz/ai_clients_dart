import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _betas = ['mcp-client-2026-09-15'];
const _serverName = 'lookup';
const _serverToken = 'fixture-mcp-token';
const _server = McpConnectorServer(
  name: _serverName,
  url: 'https://tools.example.invalid/mcp',
  authorizationToken: _serverToken,
);
const Map<String, String> _serverJson = {
  'type': 'url',
  'name': _serverName,
  'url': 'https://tools.example.invalid/mcp',
  'authorization_token': _serverToken,
};
const Map<String, Object> _tool = {
  'name': 'query',
  'description': 'Look up an item',
  'input_schema': {
    'type': 'object',
    'properties': {
      'id': {'type': 'string'},
    },
  },
};
const Map<String, Object> _listing = {
  'type': 'mcp_tool_listing',
  'mcp_server_name': _serverName,
  'tools': [_tool],
};
const Map<String, Object> _mcpResult = {
  'type': 'mcp_tool_result',
  'tool_use_id': 'mcp_tool_fixture',
  'is_error': false,
  'content': [
    {
      'type': 'text',
      'text': 'From MCP',
      'citations': [
        {
          'type': 'char_location',
          'cited_text': 'quote',
          'document_index': 0,
          'document_title': 'Tool output',
          'start_char_index': 0,
          'end_char_index': 5,
          'file_id': 'file_response_only',
        },
      ],
    },
  ],
};
const Map<String, Object> _mcpUse = {
  'type': 'mcp_tool_use',
  'id': 'mcp_tool_fixture',
  'name': 'query',
  'server_name': _serverName,
  'input': {'id': 'item'},
};

MessageCreateRequest _request() => MessageCreateRequest(
  model: 'claude-sonnet-5-5',
  maxTokens: 64,
  messages: [InputMessage.user('What can you look up?')],
  mcpServers: const [_server],
  tools: [
    ToolDefinition.builtIn(
      BuiltInTool.mcpConnector(
        serverName: _serverName,
        defaultConfig: const McpConnectorToolSettings(enabled: false),
        configs: const {
          'query': McpConnectorToolSettings(enabled: true, deferLoading: false),
        },
      ),
    ),
  ],
);

Map<String, dynamic> _body(http.BaseRequest request) =>
    jsonDecode((request as http.Request).body) as Map<String, dynamic>;

void main() {
  late MockHttpClient transport;
  late AnthropicClient client;

  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('fixture-claude-key'),
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
  });
  test('vault credentials stay on the wire and out of diagnostics', () async {
    const url = 'https://vault-marker.example.invalid/mcp';
    const create = CreateCredentialParams(
      auth: McpOauthCreateParams(
        accessToken: 'vault-marker-access',
        mcpServerUrl: url,
        refresh: McpOauthRefreshParams(
          clientId: 'client',
          refreshToken: 'vault-marker-refresh',
          tokenEndpoint: 'https://vault-marker.example.invalid/auth',
          tokenEndpointAuth: TokenEndpointAuthBasicParam(
            clientSecret: 'vault-marker-client',
          ),
        ),
      ),
    );
    const update = UpdateCredentialParams(
      auth: McpOauthUpdateParams(
        accessToken: 'vault-marker-new',
        refresh: McpOauthRefreshUpdateParams(
          refreshToken: 'vault-marker-rotated',
          tokenEndpointAuth: TokenEndpointAuthPostUpdateParam(
            clientSecret: 'vault-marker-post',
          ),
        ),
      ),
    );
    const bearer = CreateCredentialParams(
      auth: StaticBearerCreateParams(
        token: 'vault-marker-bearer',
        mcpServerUrl: url,
      ),
    );
    const rotate = UpdateCredentialParams(
      auth: StaticBearerUpdateParams(token: 'vault-marker-next'),
    );
    const env = UpdateCredentialParams(
      auth: EnvironmentVariableUpdateParams(secretValue: 'vault-marker-env'),
    );
    final credentials = client.vaults.credentials('vault_fixture');
    for (final params in <Object>[create, update, bearer, rotate, env]) {
      final wire = jsonEncode(params);
      final values = RegExp(
        r'"([^"]*vault-marker[^"]*)"',
      ).allMatches(wire).map((m) => m[1]).toList();
      expect(values, isNotEmpty);
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {
            'type': 'invalid_request_error',
            'message': 'invalid ${values.join(' ')}',
            'details': {'error_code': 'bad_value', 'echo': values},
          },
        },
        statusCode: 400,
        headers: {'request-id': 'req_safe'},
      );
      final send = params is CreateCredentialParams
          ? credentials.create(params)
          : credentials.update(
              'cred_fixture',
              params as UpdateCredentialParams,
            );
      await expectLater(
        send,
        throwsA(
          isA<ApiException>()
              .having((e) => e.requestId, 'ID', 'req_safe')
              .having(
                (e) =>
                    '$e ${e.message} ${e.errorDetails} ${e.responseMetadata?.bodyExcerpt}',
                'diagnostic',
                isNot(contains('vault-marker')),
              ),
        ),
      );
      expect(_body(transport.lastRequest!), jsonDecode(wire));
      expect(params.toString(), isNot(contains('vault-marker')));
    }
  });

  test('Managed Agents protect configured MCP URLs in diagnostics', () async {
    const url = 'https://marker.example.invalid/mcp';
    const servers = [URLMCPServerParams(name: 'search', url: url)];
    expect(servers.toString(), isNot(contains('marker')));
    for (final send in <Future<Object> Function()>[
      () => client.agents.create(
        const CreateAgentParams(
          name: 'agent',
          model: ModelParamsId(id: 'claude-sonnet-5'),
          mcpServers: servers,
        ),
      ),
      () => client.agents.update(
        'agent',
        const UpdateAgentParams(mcpServers: servers),
      ),
      () => client.sessions.update(
        'session',
        const UpdateSessionParams(
          agent: SessionAgentUpdate(mcpServers: servers),
        ),
      ),
    ]) {
      transport.queueJsonResponse({
        'type': 'error',
        'error': {'type': 'invalid_request_error', 'message': 'invalid $url'},
      }, statusCode: 400);
      await expectLater(
        send(),
        throwsA(
          isA<ApiException>().having(
            (e) => '$e ${e.responseMetadata?.bodyExcerpt}',
            'diagnostic',
            isNot(contains('marker')),
          ),
        ),
      );
      expect(jsonEncode(_body(transport.lastRequest!)), contains(url));
    }
  });

  const url = 'https://tools.example.invalid/mcp';
  final definition = ToolDefinition.fromJson({
    'type': 'mcp_20250819',
    'name': 'mcp',
    'authorization_token': _serverToken,
    'server_definition': {'type': 'url', 'url': url},
  });
  final addition = InputContentBlock.toolAddition(
    tool: ToolChangeReference.definition(definition),
  );
  for (final (label, request) in [
    ('connector', _request()),
    for (final (label, message) in [
      ('inline', InputMessage.systemBlocks([addition])),
      (
        'compaction',
        InputMessage.assistantBlocks([
          InputContentBlock.compaction(
            content: 'ok',
            toolChanges: [addition.toJson()],
          ),
        ]),
      ),
    ])
      (
        label,
        MessageCreateRequest(
          model: 'claude-sonnet-5-5',
          maxTokens: 64,
          messages: [message],
        ),
      ),
  ]) {
    test('MCP $label credentials stay out of HTTP errors', () async {
      for (final send in <Future<Object> Function()>[
        () => client.messages.create(request, betas: _betas),
        () => client.messages.countTokens(
          TokenCountRequest.fromMessageCreateRequest(request),
          betas: _betas,
        ),
        () => client.messages.batches.create(
          MessageBatchCreateRequest(
            requests: [BatchRequestItem(customId: 'item', params: request)],
          ),
          betas: const ['message-batches-2024-09-24', ..._betas],
        ),
        () => client.messages.createStream(request, betas: _betas).toList(),
      ]) {
        transport.queueJsonResponse({
          'type': 'error',
          'error': {
            'type': 'invalid_request_error',
            'message': 'invalid $_serverToken $url',
            'details': {'error_code': 'bad_value', 'echo': _serverToken},
          },
        }, statusCode: 400);
        await expectLater(
          send(),
          throwsA(
            isA<ApiException>().having(
              (e) => '$e ${e.errorDetails} ${e.responseMetadata?.bodyExcerpt}',
              'diagnostic',
              allOf(isNot(contains(_serverToken)), isNot(contains(url))),
            ),
          ),
        );
        expect(
          jsonEncode(_body(transport.lastRequest!)),
          allOf(contains(_serverToken), contains(url)),
        );
      }
    });
  }

  test(
    'current connector configuration reaches create and countTokens',
    () async {
      transport
        ..queueJsonResponse(MockResponses.message())
        ..queueJsonResponse({'input_tokens': 7});
      final request = _request();
      await client.messages.create(request, betas: _betas);
      final tokenRequest = TokenCountRequest.fromMessageCreateRequest(request);
      final result = await client.messages.countTokens(
        tokenRequest,
        betas: _betas,
      );
      expect(result.inputTokens, 7);
      expect(transport.requests.map((request) => request.url.path), [
        '/v1/messages',
        '/v1/messages/count_tokens',
      ]);
      for (final sent in transport.requests) {
        expect(sent.headers['anthropic-beta'], _betas.single);
        expect(sent.url.queryParameters, isEmpty);
        final body = _body(sent);
        expect(body['mcp_servers'], [_serverJson]);
        expect(body['tools'], [
          {
            'type': 'mcp_toolset',
            'mcp_server_name': _serverName,
            'default_config': {'enabled': false},
            'configs': {
              'query': {'enabled': true, 'defer_loading': false},
            },
          },
        ]);
      }
      expect(request.toString(), isNot(contains(_serverToken)));
      expect(tokenRequest.toString(), isNot(contains(_serverToken)));
    },
  );

  test('MCP server configuration reaches the batch create path', () async {
    transport.queueJsonResponse(MockResponses.messageBatch());
    const batchBetas = ['message-batches-2024-09-24', ..._betas];
    final batch = await client.messages.batches.create(
      MessageBatchCreateRequest(
        requests: [BatchRequestItem(customId: 'mcp', params: _request())],
      ),
      betas: batchBetas,
    );
    expect(batch.id, isNotEmpty);
    final sent = transport.requests.single;
    expect(sent.url.path, '/v1/messages/batches');
    expect(sent.headers['anthropic-beta'], batchBetas.join(','));
    final body = _body(sent);
    expect(body['requests'], [
      {'custom_id': 'mcp', 'params': _request().toJson()},
    ]);
    expect(jsonEncode(body), contains('mcp_servers'));
  });

  test('copyWith keeps omitted lists and distinguishes empty from null', () {
    final request = _request().copyWith(stopSequences: ['done']);
    expect(request.copyWith().toJson(), request.toJson());
    expect(request.copyWith(tools: []).toJson()['tools'], isEmpty);
    expect(
      request.copyWith(stopSequences: []).toJson()['stop_sequences'],
      isEmpty,
    );
    expect(request.copyWith(tools: null).toJson(), isNot(contains('tools')));
    expect(
      request.copyWith(stopSequences: null).toJson(),
      isNot(contains('stop_sequences')),
    );

    final count = TokenCountRequest.fromMessageCreateRequest(request);
    expect(count.copyWith().toJson(), count.toJson());
    expect(count.copyWith(tools: []).toJson()['tools'], isEmpty);
    expect(count.copyWith(tools: null).toJson(), isNot(contains('tools')));
    expect(const ContextManagementConfig().copyWith(edits: []).edits, isEmpty);
    final response = Message.fromJson(MockResponses.message());
    expect(
      response.copyWith(inputTransformations: []).inputTransformations,
      isEmpty,
    );
    expect(
      () => request.copyWith(tools: ['not a tool definition']),
      throwsA(isA<TypeError>()),
    );
  });

  const beta = 'mcp-client-2026-11-21';
  const image = {
    'type': 'image',
    'source': {'type': 'base64', 'media_type': 'image/png', 'data': 'cGl4ZWw='},
  };
  final mixed = {
    ..._mcpResult,
    'content': [
      {'type': 'text', 'text': 'first'},
      image,
      {'type': 'text', 'text': 'last'},
    ],
  };
  List<InputMessage> imageTurn({bool raw = false}) => [
    InputMessage.user('Run a lookup'),
    InputMessage.assistantBlocks([
      InputContentBlock.fromJson(_mcpUse),
      if (raw)
        UnknownInputContentBlock(raw: mixed)
      else
        InputContentBlock.fromJson(mixed),
    ]),
    InputMessage.user('Explain the image'),
  ];

  for (final stream in [false, true]) {
    for (final raw in [false, true]) {
      test('late MCP image fails locally (stream $stream, raw $raw)', () async {
        transport
          ..queueJsonResponse(MockResponses.message(id: 'msg_first'))
          ..queueJsonResponse(MockResponses.message(id: 'msg_second'))
          ..queueStreamingResponse(MockResponses.streamingEvents())
          ..queueJsonResponse(MockResponses.message());
        final thread = client.messages.createThread(
          _request(),
          betas: const ['custom'],
          replayOnThreadError: true,
        );
        await thread.send();
        final before = thread.messages;
        final additions = imageTurn(raw: raw);
        final turn = stream
            ? thread.stream(messages: additions).finalMessage()
            : thread.send(messages: additions);
        await expectLater(
          turn,
          throwsA(
            isA<ValidationException>().having(
              (e) => e.fieldErrors,
              'field',
              contains('anthropic-beta'),
            ),
          ),
        );
        expect(transport.requests, hasLength(1));
        expect(thread.messages, before);
        expect(thread.previousMessageId, 'msg_first');

        final fork = thread.fork();
        await thread.send(messages: [InputMessage.user('Text only')]);
        final second = transport.requests[1];
        expect(_body(second)['thread'], {
          'type': 'continue',
          'previous_message_id': 'msg_first',
        });
        expect(
          second.headers['anthropic-beta'],
          'custom,message-threads-2026-08-12',
        );
        await fork.stream(messages: additions).finalMessage();
        expect(_body(transport.requests[2])['thread'], {'type': 'create'});
        await fork.send(messages: [InputMessage.user('More')]);
        for (final request in transport.requests.skip(2)) {
          expect(
            request.headers['anthropic-beta'],
            'custom,message-threads-2026-08-12,$beta',
          );
        }
      });
    }
  }

  test(
    'preselected image beta allows staged images on a continuation',
    () async {
      transport
        ..queueStreamingResponse(MockResponses.streamingEvents())
        ..queueJsonResponse(MockResponses.message());
      final thread = client.messages.createThread(
        _request(),
        betas: const ['custom', beta],
      );
      await thread.stream().finalMessage();
      thread.append(imageTurn());
      await thread.send();
      expect(transport.requests, hasLength(2));
      expect(
        (_body(transport.lastRequest!)['thread'] as Map)['type'],
        'continue',
      );
      for (final request in transport.requests) {
        expect(
          request.headers['anthropic-beta'],
          'custom,$beta,message-threads-2026-08-12',
        );
      }
    },
  );

  test('server history cannot change the continuation beta set', () async {
    transport
      ..queueJsonResponse(
        MockResponses.message()..['content'] = [_mcpUse, mixed],
      )
      ..queueJsonResponse(MockResponses.message());
    final thread = client.messages.createThread(
      _request(),
      betas: const ['custom'],
    );
    await thread.send();
    await thread.send(messages: [InputMessage.user('Text only')]);
    expect(transport.requests, hasLength(2));
    for (final request in transport.requests) {
      expect(
        request.headers['anthropic-beta'],
        'custom,message-threads-2026-08-12',
      );
    }
  });

  test(
    'thread retains inferred image beta during resume and streamed continuation',
    () async {
      transport
        ..queueJsonResponse({
          ...MockResponses.message(
            id: 'msg_pause',
            stopReason: 'max_tokens',
            text: 'start',
          ),
          'stop_details': {
            'type': 'max_tokens',
            'resumption': {'type': 'available', 'token': 'tok'},
          },
        })
        ..queueJsonResponse(MockResponses.message())
        ..queueStreamingResponse(MockResponses.streamingEvents());
      final request = _request();
      final thread = client.messages.createThread(
        request.copyWith(
          resumption: const Resumption.enabled(),
          messages: [
            ...request.messages,
            InputMessage.assistantBlocks([
              InputContentBlock.fromJson(_mcpUse),
              InputContentBlock.fromJson(mixed),
            ]),
            InputMessage.user('Next'),
          ],
        ),
        betas: const ['custom'],
      );
      await thread.send();
      await thread.send();
      await thread.stream(messages: [InputMessage.user('More')]).drain<void>();
      expect(transport.requests, hasLength(3));
      expect(_body(transport.requests[1])['messages'], isEmpty);
      expect(_body(transport.requests[1])['resumption'], {
        'type': 'enabled',
        'token': 'tok',
      });
      for (final sent in transport.requests) {
        expect(
          sent.headers['anthropic-beta'],
          'custom,message-threads-2026-08-12,$beta,resumption-2026-10-08',
        );
      }
    },
  );
  test(
    'rejected image input leaves existing thread and forks usable',
    () async {
      transport
        ..queueJsonResponse(MockResponses.message())
        ..queueStreamingResponse(MockResponses.streamingEvents());
      final thread = client.messages.createThread(_request(), betas: _betas);
      await expectLater(
        thread.send(
          messages: [
            InputMessage.assistantBlocks([InputContentBlock.fromJson(mixed)]),
            InputMessage.user('Next'),
          ],
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(transport.requests, isEmpty);
      final fork = thread.fork();
      await thread.send();
      await fork.stream().drain<void>();
      for (final request in transport.requests) {
        expect(
          request.headers['anthropic-beta'],
          'mcp-client-2026-09-15,message-threads-2026-08-12',
        );
      }
    },
  );

  test('input preserves transformations, cache control and ordered bytes', () {
    final data = {
      ...mixed,
      'content': [
        {
          'type': 'text',
          'text': 'first',
          'cache_control': {'type': 'ephemeral'},
        },
        {
          ...image,
          'transformations': {'oversized_image': 'error'},
        },
      ],
    };
    final result = InputContentBlock.fromJson(data) as MCPToolResultInputBlock;
    expect(result.textContent, isNull);
    expect(result.copyWith().toJson(), data);
    expect(result.copyWith(), result);
    expect(result.copyWith(content: null).items, isNull);
    expect(result.toString(), isNot(contains('cGl4ZWw=')));
    expect(
      MCPToolResultInputBlock.withItems(
        toolUseId: result.toolUseId,
        items: result.items!,
        isError: false,
      ),
      result,
    );
    expect(
      (result.items!.last as MCPResultInputImage).transformations,
      isNotNull,
    );
    expect(result.content!.toJson(), [
      {'type': 'text', 'text': 'first'},
      image,
    ]);
  });
  test('malformed nested MCP images fail the streaming result', () async {
    transport.queueStreamingResponse([
      {
        'type': 'message_start',
        'message': {
          ...MockResponses.message(),
          'content': <Object>[],
          'stop_reason': null,
        },
      },
      {
        'type': 'content_block_start',
        'index': 0,
        'content_block': {
          ...mixed,
          'content': [
            {
              'type': 'image',
              'source': {'type': 'file', 'file_id': 'unsupported'},
            },
          ],
        },
      },
      {'type': 'content_block_stop', 'index': 0},
      {'type': 'message_stop'},
    ]);
    await expectLater(
      client.messages
          .createStream(_request(), betas: const [beta])
          .finalMessage(),
      throwsFormatException,
    );
  });

  test('reject invalid image sources and unexpected item tags', () {
    for (final item in [
      {
        'type': 'image',
        'source': {'type': 'url', 'url': 'private'},
      },
      {
        'type': 'image',
        'source': {'type': 'file', 'file_id': 'file'},
      },
      {
        'type': 'image',
        'source': {'type': 'base64', 'data': 'private'},
      },
      {'type': 'unknown', 'text': 'not text'},
      null,
    ]) {
      final data = {
        ...mixed,
        'content': [item],
      };
      expect(() => ContentBlock.fromJson(data), throwsFormatException);
      expect(() => InputContentBlock.fromJson(data), throwsFormatException);
    }
  });
  for (final streamed in [false, true]) {
    test(
      'mixed MCP on create, stream and replay with count, SSE=$streamed',
      () async {
        final response = MockResponses.message()
          ..['content'] = [_listing, _mcpUse, mixed];
        if (streamed) {
          transport.queueStreamingResponse([
            {
              'type': 'message_start',
              'message': {
                ...response,
                'content': <Object>[],
                'stop_reason': null,
              },
            },
            for (final (index, block) in [
              _listing,
              _mcpUse,
              mixed,
            ].indexed) ...[
              {
                'type': 'content_block_start',
                'index': index,
                'content_block': block,
              },
              {'type': 'content_block_stop', 'index': index},
            ],
            {
              'type': 'message_delta',
              'delta': {'stop_reason': 'end_turn', 'stop_sequence': null},
              'usage': {'output_tokens': 3},
            },
            {'type': 'message_stop'},
          ]);
        } else {
          transport.queueJsonResponse(response);
        }
        transport
          ..queueJsonResponse(MockResponses.message())
          ..queueJsonResponse({'input_tokens': 7});
        final request = _request();
        final reply = streamed
            ? await client.messages
                  .createStream(request, betas: const [beta])
                  .finalMessage()
            : await client.messages.create(request, betas: const [beta]);
        expect(transport.requests.single.headers['anthropic-beta'], beta);
        final result = reply.content.last as MCPToolResultBlock;
        expect(result.toJson(), mixed);
        final items = (result.content as MCPToolResultMixedContent).items;
        expect((items.first as MCPResultText).block.text, 'first');
        expect((items[1] as MCPResultImage).source.data, 'cGl4ZWw=');
        expect((items.last as MCPResultText).block.text, 'last');
        expect(result.toString(), isNot(contains('cGl4ZWw=')));
        final next = request.copyWith(
          messages: [
            ...request.messages,
            reply.toInputMessage(),
            InputMessage.user('Next'),
          ],
        );
        await client.messages.create(next, betas: const ['custom', beta]);
        await client.messages.countTokens(
          TokenCountRequest.fromMessageCreateRequest(next),
          betas: const ['custom'],
        );
        for (final sent in transport.requests.skip(1)) {
          expect(sent.headers['anthropic-beta'], 'custom,$beta');
          expect((_body(sent)['messages'] as List)[1], {
            'role': 'assistant',
            'content': [_listing, _mcpUse, mixed],
          });
        }
        for (final betas in [
          _betas,
          const [beta, 'mcp-client-2025-11-20'],
        ]) {
          await expectLater(
            client.messages.create(next, betas: betas),
            throwsA(isA<ValidationException>()),
          );
        }
        expect(transport.requests, hasLength(3));
      },
    );
  }

  for (final streamed in [false, true]) {
    test(
      'replays the tool list and request-safe citations (SSE=$streamed)',
      () async {
        final response = MockResponses.message()
          ..['content'] = [_listing, _mcpUse, _mcpResult];
        if (streamed) {
          transport.queueStreamingResponse([
            {
              'type': 'message_start',
              'message': {
                ...response,
                'content': <Object>[],
                'stop_reason': null,
              },
            },
            for (final (index, block) in [
              _listing,
              _mcpUse,
              _mcpResult,
            ].indexed) ...[
              {
                'type': 'content_block_start',
                'index': index,
                'content_block': block,
              },
              {'type': 'content_block_stop', 'index': index},
            ],
            {
              'type': 'message_delta',
              'delta': {'stop_reason': 'end_turn', 'stop_sequence': null},
              'usage': {'output_tokens': 2},
            },
            {'type': 'message_stop'},
          ]);
        } else {
          transport.queueJsonResponse(response);
        }
        transport.queueJsonResponse(MockResponses.message());
        final request = _request();
        final reply = streamed
            ? await client.messages
                  .createStream(request, betas: _betas)
                  .finalMessage()
            : await client.messages.create(request, betas: _betas);
        final listing = reply.content.first as McpToolListingBlock;
        expect(listing.serverName, _serverName);
        expect(listing.tools.single.toJson(), _tool);
        expect(reply.content.last.toJson(), _mcpResult);
        final followUp = request.copyWith(
          messages: [
            ...request.messages,
            reply.toInputMessage(),
            InputMessage.user('Use the lookup tool.'),
          ],
          tools: [
            ToolDefinition.builtIn(
              BuiltInTool.mcpConnector(
                serverName: _serverName,
                tools: listing.tools,
              ),
            ),
          ],
        );
        await client.messages.create(followUp, betas: _betas);
        final sent = transport.requests.last;
        final body = _body(sent);
        expect(sent.headers['anthropic-beta'], _betas.single);
        expect(body['tools'], [
          {
            'type': 'mcp_toolset',
            'mcp_server_name': _serverName,
            'tools': [_tool],
          },
        ]);
        final messages = body['messages'] as List<Object?>;
        final assistant = messages[1]! as Map<String, dynamic>;
        final blocks = assistant['content'] as List<Object?>;
        expect(blocks.first, _listing);
        expect(blocks[1], _mcpUse);
        final serialized = jsonEncode(blocks.last);
        expect(serialized, contains('char_location'));
        expect(serialized, contains('quote'));
        expect(serialized, isNot(contains('file_id')));
      },
    );
  }

  test('copies of connector models clear or retain optional configuration', () {
    expect(_server.copyWith(), _server);
    expect(
      _server.copyWith(authorizationToken: null).toJson(),
      isNot(contains('authorization_token')),
    );
    final listed = McpListedTool.fromJson(_tool);
    expect(listed.copyWith(), listed);
    expect(
      listed.copyWith(description: null).toJson(),
      isNot(contains('description')),
    );
    final toolset = McpConnectorToolset(
      serverName: _serverName,
      tools: [listed],
      configs: const {'query': McpConnectorToolSettings(enabled: true)},
    );
    expect(toolset.copyWith(), toolset);
    expect(toolset.copyWith(configs: {}).toJson()['configs'], isEmpty);
    expect(toolset.copyWith(tools: []).toJson()['tools'], isEmpty);
    expect(toolset.copyWith(tools: null).toJson(), isNot(contains('tools')));
    expect(
      const McpConnectorToolSettings(enabled: true).copyWith(enabled: null),
      const McpConnectorToolSettings(),
    );
  });

  test(
    'listing retains an explicit nullable description in replay and pinning',
    () async {
      final nullable = {..._tool, 'description': null};
      final response = MockResponses.message()
        ..['content'] = [
          {
            ..._listing,
            'tools': [nullable],
          },
        ];
      transport
        ..queueJsonResponse(response)
        ..queueJsonResponse(MockResponses.message())
        ..queueJsonResponse(MockResponses.message());
      final request = _request();
      final first = await client.messages.create(request, betas: _betas);
      final listing = first.content.single as McpToolListingBlock;
      expect(listing.tools.single.toJson(), nullable);
      expect(listing.tools.single.copyWith().toJson(), nullable);
      expect(listing.tools.single.description, isNull);
      expect(listing.tools.single.hasDescription, isTrue);
      await client.messages.create(
        request.copyWith(
          messages: [
            ...request.messages,
            first.toInputMessage(),
            InputMessage.user('Continue'),
          ],
        ),
        betas: _betas,
      );
      final replay = _body(transport.requests[1]);
      expect(replay['tools'], request.toJson()['tools']);
      final assistant =
          (replay['messages'] as List<Object?>)[1]! as Map<String, dynamic>;
      expect(assistant['content'], [
        {
          ..._listing,
          'tools': [nullable],
        },
      ]);
      await client.messages.create(
        request.copyWith(
          tools: [
            ToolDefinition.builtIn(
              BuiltInTool.mcpConnector(
                serverName: _serverName,
                tools: listing.tools,
              ),
            ),
          ],
        ),
        betas: _betas,
      );
      final pinned = _body(transport.requests.last);
      expect(pinned['messages'], request.toJson()['messages']);
      expect(pinned['tools'], [
        {
          'type': 'mcp_toolset',
          'mcp_server_name': _serverName,
          'tools': [nullable],
        },
      ]);
    },
  );

  test(
    'request MCP text blocks keep nested cache controls when copied and sent',
    () async {
      const raw = {
        'type': 'mcp_tool_result',
        'tool_use_id': 'mcp_tool_fixture',
        'content': [
          {
            'type': 'text',
            'text': 'Cached tool output',
            'cache_control': {'type': 'ephemeral', 'ttl': '1h'},
          },
        ],
      };
      final block = InputContentBlock.fromJson(raw) as MCPToolResultInputBlock;
      expect(block.toJson(), raw);
      expect(block.copyWith().toJson(), raw);
      expect(block.copyWith(), block);
      expect(block.copyWith().hashCode, block.hashCode);
      expect(block.textContent?.single.cacheControl?.toJson(), {
        'type': 'ephemeral',
        'ttl': '1h',
      });
      final built = MCPToolResultInputBlock.withTextContent(
        toolUseId: block.toolUseId,
        textContent: block.textContent!,
      );
      expect(built.toJson(), raw);
      transport.queueJsonResponse(MockResponses.message());
      await client.messages.create(
        _request().copyWith(
          messages: [
            InputMessage.user('Call the lookup tool.'),
            InputMessage.assistantBlocks([
              InputContentBlock.fromJson(_mcpUse),
              built,
            ]),
            InputMessage.user('Continue.'),
          ],
        ),
        betas: _betas,
      );
      final messages =
          _body(transport.requests.single)['messages'] as List<Object?>;
      final assistant = messages[1]! as Map<String, dynamic>;
      expect(assistant['content'], [_mcpUse, raw]);
    },
  );

  test('legacy MCP allowlist copies accept untyped empty lists', () {
    const config = McpToolConfig(allowedTools: ['query']);
    expect(
      config.copyWith(allowedTools: []).toJson()['allowed_tools'],
      isEmpty,
    );
    expect(
      config.copyWith(allowedTools: null).toJson(),
      isNot(contains('allowed_tools')),
    );
  });

  test(
    'DTOs preserve legacy omissions, round trips and nullable copy behavior',
    () {
      final request = _request();
      final parsed = MessageCreateRequest.fromJson(request.toJson());
      expect(parsed, request);
      expect(parsed.hashCode, request.hashCode);
      expect(request.copyWith(mcpServers: []).toJson()['mcp_servers'], isEmpty);
      expect(
        request.copyWith(mcpServers: null).toJson(),
        isNot(contains('mcp_servers')),
      );
      final tokenRequest = TokenCountRequest.fromMessageCreateRequest(request);
      final parsedCount = TokenCountRequest.fromJson(tokenRequest.toJson());
      expect(parsedCount, tokenRequest);
      expect(parsedCount.hashCode, tokenRequest.hashCode);
      expect(
        tokenRequest.copyWith(mcpServers: []).toJson()['mcp_servers'],
        isEmpty,
      );
      expect(
        tokenRequest.copyWith(mcpServers: null).toJson(),
        isNot(contains('mcp_servers')),
      );

      final batch = MessageBatchCreateRequest(
        requests: [BatchRequestItem(customId: 'mcp', params: request)],
      );
      expect(MessageBatchCreateRequest.fromJson(batch.toJson()), batch);
      expect(
        () => McpConnectorServer.fromJson(const {
          'type': 'url',
          'name': _serverName,
        }),
        throwsFormatException,
      );
      expect(
        () => ContentBlock.fromJson({..._listing, 'tools': null}),
        throwsFormatException,
      );
    },
  );
}
