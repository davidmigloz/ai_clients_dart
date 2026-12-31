import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('typed function history omits unknown optional status', () {
    for (final status in ['future', 'completed', 'in_progress', 'incomplete']) {
      final call = <String, dynamic>{
        'type': 'function_call',
        'id': 'i',
        'call_id': 'c',
        'name': 'f',
        'arguments': '{}',
      };
      final raw = {...call, 'status': status, 'created_by': 'agent'};
      final item = Item.fromResourceJson(raw) as FunctionCallItem;
      expect(item.status, ItemStatus.fromJson(status));
      final expected = {...call, if (status != 'future') 'status': status};
      expect(item.toInputJson(), expected);
      expect(ItemsCreateRequest(items: [item]).toJson(), {
        'items': [expected],
      });
      expect(ResponseInput.fromOutputItems([raw]).toJson(), [raw]);
    }
  });

  test(
    'MCP descriptor snapshots allow provider JSON, typed inputs require objects',
    () {
      for (final beta in [true, false]) {
        final record = <String, dynamic>{
          'type': 'mcp_list_tools',
          'id': 'mcp',
          'server_label': 'x',
          if (beta) 'agent': {'agent_name': 'worker'},
        };
        const valid = {
          'name': 'f',
          'input_schema': {'type': 'object'},
          'annotations': null,
        };
        for (final bad in [
          {...valid, 'input_schema': null},
          {...valid, 'input_schema': false},
          {
            ...valid,
            'input_schema': ['private'],
          },
          {...valid, 'annotations': 1},
        ]) {
          final raw = {
            ...record,
            'tools': [valid, bad],
          };
          final item = Item.fromResourceJson(raw);
          expect(item.toJson(), raw);
          expect(ResponseInput.fromOutputItems([raw]).toJson(), [raw]);
          expect(ResponseInput.items([item]).toJson, throwsFormatException);
          expect(
            ItemsCreateRequest(items: [item]).toJson,
            throwsFormatException,
          );
          expect(item.toJson(), raw);
        }
        final raw = {
          ...record,
          'tools': [
            valid,
            {
              ...valid,
              'annotations': {'readOnlyHint': true},
            },
          ],
        };
        expect(Item.fromJson(raw).toInputJson(), raw);
      }
    },
  );

  test(
    'computer output replays metadata and projects only writable checks',
    () {
      final source = <String, dynamic>{
        'type': 'computer_call_output',
        'id': 'i',
        'call_id': 'call',
        'status': 'completed',
        'output': {'type': 'computer_screenshot', 'file_id': 'file_x'},
        'created_by': {'agent': 'x'},
        'extension': 1,
      };
      for (final check in <Map<String, dynamic>>[
        {'id': 's', 'message': null, 'code': null},
        {
          'id': 's',
          'message': {'text': 'info'},
        },
        {'id': 's', 'extra': 1},
      ]) {
        final row = {
          ...source,
          'acknowledged_safety_checks': [check],
        };
        final item =
            Item.fromResourceJson(row) as ComputerCallOutputResourceItem;
        expect(item.createdBy, isNull);
        expect(item.copyWith().toJson(), row);
        expect(ConversationItem.fromJson(row).toJson(), row);
        expect(item.copyWith(createdBy: 's').toJson()['created_by'], 's');
        expect(item.toInputJson(), isNot(contains('created_by')));
        expect(item.toInputJson()['acknowledged_safety_checks'], [
          {'id': 's'},
        ]);
        expect(
          item.acknowledgedSafetyChecks!.single
              .copyWith(message: null)
              .toJson(),
          Map.of(check)..remove('message'),
        );
      }
    },
  );

  test('stored safety checks require IDs and a screenshot result', () {
    final input = {
      'type': 'computer_call',
      'id': 'i',
      'call_id': 'call',
      'status': 'completed',
      'pending_safety_checks': [<String, dynamic>{}],
      'actions': [
        {'type': 'wait'},
      ],
    };
    final result = {
      'type': 'computer_call_output',
      'id': 'i',
      'call_id': 'call',
      'status': 'completed',
      'output': {'type': 'other'},
    };
    for (final row in [
      input,
      result,
      {
        ...result,
        'output': {'type': 'computer_screenshot'},
        'acknowledged_safety_checks': [<String, dynamic>{}],
      },
    ]) {
      for (final read in [ConversationItem.fromJson, Item.fromResourceJson]) {
        expect(() => read(row), throwsFormatException);
      }
    }
  });
  test(
    'unfamiliar attribution remains immutable and can be explicitly cleared',
    () {
      for (final t in ['function_call', 'custom_tool_call']) {
        final actor = {'agent': 'x'};
        final row = {
          'type': t,
          'id': 'i',
          'call_id': 'call',
          'name': 'f',
          if (t == 'function_call') 'arguments': '{}' else 'input': 'x',
          'status': 'completed',
          'created_by': actor,
        };
        final item = Item.fromResourceJson(row);
        final conversation = ConversationItem.fromJson(row);
        actor.clear();
        expect(item.toJson()['created_by'], {'agent': 'x'});
        expect(conversation.toJson()['created_by'], {'agent': 'x'});
        final cleared = item is FunctionCallItem
            ? item.copyWith(createdBy: null)
            : (item as CustomToolCallInputItem).copyWith(createdBy: null);
        expect(cleared.toJson(), isNot(contains('created_by')));
      }
    },
  );

  test('legacy definitions are bounded snapshots without tool-only strict', () {
    final p = {'type': 'object'};
    final req = ChatCompletionCreateRequest.fromJson({
      'model': 'm',
      'messages': const [
        {'role': 'user', 'content': 'hello'},
      ],
      'functions': [
        {'name': 'f', 'parameters': p},
      ],
    });
    p['type'] = 'number';
    expect(req.functions!.single.parameters!['type'], 'object');
    for (final functions in [
      <FunctionDefinition>[],
      List.filled(129, const FunctionDefinition(name: 'a')),
      [const FunctionDefinition(name: 'f', strict: true)],
    ]) {
      expect(
        () => req.copyWith(functions: functions).toJson(),
        throwsFormatException,
      );
      expect(
        () => ChatCompletionCreateRequest.fromJson({
          ...req.toJson(),
          'functions': functions.map((f) => f.toJson()).toList(),
        }),
        throwsFormatException,
      );
    }
  });
  test(
    'stream legacy names validate every fragment including empty finishes',
    () {
      String? collect(List<Map<String, dynamic>> parts) {
        final acc = ChatStreamAccumulator();
        for (final (i, delta) in parts.indexed) {
          acc.add(
            ChatStreamEvent.fromJson({
              'id': 'chat',
              'model': 'm',
              'created': 1,
              'object': 'chat.completion.chunk',
              'choices': [
                {
                  'index': 0,
                  'finish_reason': i == parts.length - 1
                      ? 'function_call'
                      : null,
                  'delta': {'role': 'assistant', 'function_call': delta},
                },
              ],
            }),
          );
        }
        return acc.toChatCompletion().choices.single.message.functionCall?.name;
      }

      expect(
        collect([
          {'name': '', 'arguments': '{'},
          {'name': 'two', 'arguments': '}'},
        ]),
        'two',
      );
      expect(() => collect([{}]), throwsStateError);
      expect(
        () => collect([
          {'name': 'one', 'arguments': '{'},
          {'name': 42, 'arguments': '}'},
        ]),
        throwsFormatException,
      );
    },
  );
  test(
    'endpoint chooses the logprob shape despite overlapping extension keys',
    () {
      expect(
        CompletionChoice.fromJson(const {
          'text': 'a',
          'index': 0,
          'logprobs': {
            'tokens': ['a'],
            'content': null,
          },
        }).logprobs!.tokens,
        ['a'],
      );
      expect(
        ChatChoice.fromJson(const {
          'message': {'role': 'assistant', 'content': 'ok'},
          'index': 0,
          'logprobs': {'tokens': 42},
        }).toJson()['logprobs'],
        {'tokens': 42},
      );
    },
  );
  test(
    'message extensions, unknown enums and cleared phases survive replay',
    () {
      for (final phase in ['future', null]) {
        final m = {
          'type': 'message',
          'id': 'm',
          'role': 'future',
          'phase': phase,
          'status': 'future',
          'content': <Object>[],
          'vendor': 1,
        };
        final c = ConversationItem.fromJson(m) as ConversationMessageItem;
        final r = Item.fromResourceJson(m);
        expect(c.toJson(), m);
        expect(r.toJson(), m);
        expect(c.content.clear, throwsUnsupportedError);
        m['vendor'] = 42;
        expect(c.toJson()['vendor'], 1);
        expect(r.toJson()['vendor'], 1);
      }
    },
  );
  test(
    'known nested history payloads require tool definitions and results',
    () {
      for (final m in <Map<String, dynamic>>[
        {
          'type': 'mcp_list_tools',
          'id': 'i',
          'server_label': 'x',
          'tools': [<String, dynamic>{}],
        },
        {
          'type': 'code_interpreter_call',
          'id': 'i',
          'container_id': 'x',
          'outputs': [
            {'type': 'logs'},
          ],
          'status': 'completed',
          'code': null,
        },
        {
          'type': 'code_interpreter_call',
          'id': 'i',
          'container_id': 'x',
          'outputs': [
            {'type': 'image'},
          ],
          'status': 'completed',
          'code': null,
        },
      ]) {
        expect(() => ConversationItem.fromJson(m), throwsFormatException);
      }
      expect(
        () => Item.fromResourceJson({
          'type': 'computer_call_output',
          'id': 'i',
          'call_id': 'c',
          'status': 'completed',
        }),
        throwsFormatException,
      );
    },
  );

  test(
    'partial legacy calls accumulate independently and require arguments',
    () {
      final accumulator = ChatStreamAccumulator();
      for (final part in ['{', '}']) {
        accumulator.add(
          ChatStreamEvent.fromJson({
            'id': 'chat',
            'model': 'm',
            'created': 1,
            'object': 'chat.completion.chunk',
            'choices': [
              for (final index in [0, 1])
                {
                  'index': index,
                  'finish_reason': part == '}' ? 'function_call' : null,
                  'delta': {
                    'function_call': {
                      if (part == '{') 'name': 'f$index',
                      'arguments': part,
                    },
                  },
                },
            ],
          }),
        );
      }
      final messages = accumulator.toChatCompletion().choices;
      expect(messages.first.message.functionCall!.name, 'f0');
      expect(messages.last.message.functionCall!.arguments, '{}');
      expect(
        () => AssistantMessage.fromJson(const {
          'function_call': {'name': 'f'},
        }),
        throwsFormatException,
      );
      const request = {
        'model': 'm',
        'messages': [
          {'role': 'user', 'content': 'hello'},
        ],
        'functions': [
          {'name': 'f'},
        ],
        'function_call': {'name': 'f'},
      };
      expect(
        ChatCompletionCreateRequest.fromJson(request).copyWith().toJson(),
        request,
      );
    },
  );
  test('typed replay distinguishes returned and writable history', () {
    for (final input in [
      {
        'type': 'mcp_approval_response',
        'id': null,
        'approval_request_id': 'r',
        'approve': false,
      },
      {'type': 'compaction', 'id': null, 'encrypted_content': 'x'},
    ]) {
      expect(Item.fromJson(input).toJson(), input);
      expect(() => Item.fromResourceJson(input), throwsFormatException);
    }
    const custom = {
      'type': 'custom_tool_call',
      'id': 'i',
      'call_id': 'c',
      'name': 'f',
      'input': 'arg',
      'created_by': 'agent',
      'status': 'completed',
    };
    final item = Item.fromResourceJson(custom);
    expect(item.toJson(), custom);
    expect(
      item.toInputJson(),
      Map.of(custom)
        ..remove('created_by')
        ..remove('status'),
    );
    expect(
      () => Item.fromResourceJson(const {'role': 'user', 'content': 'hello'}),
      throwsFormatException,
    );
    expect(
      () =>
          MessageItem.user(const [AssistantRefusalContent('x')]).toInputJson(),
      throwsFormatException,
    );
    for (final type in [
      'mcp_approval_request',
      'mcp_call',
      'mcp_list_tools',
      'code_interpreter_call',
      'image_generation_call',
    ]) {
      expect(
        () => ConversationItem.fromJson({'type': type, 'id': 'id'}),
        throwsFormatException,
      );
    }
    const search = {
      'type': 'file_search_call',
      'id': 'i',
      'queries': ['q'],
      'results': null,
      'status': 'searching',
    };
    expect(ConversationItem.fromJson(search).toJson(), search);
  });
  test(
    'nested counters, chat bytes and provider token extensions are immutable',
    () {
      const usage = {
        'input_tokens': 1,
        'output_tokens': 1,
        'total_tokens': 2,
        'output_tokens_details': {'new_count': 1},
        'input_tokens_details': {
          'cache_write_tokens_details': {
            'ttl_30m_tokens': 1,
            'ttl_12h_tokens': 0,
            'ext': true,
          },
        },
      };
      expect(ResponseUsage.fromJson(usage).copyWith().toJson(), usage);
      const token = {
        'token': 'a',
        'logprob': -1,
        'bytes': null,
        'future': true,
      };
      const lp = {
        'tokens': 42,
        'content': [
          {
            ...token,
            'top_logprobs': [token],
          },
        ],
      };
      expect(Logprobs.fromJson(lp).copyWith().toJson(), lp);
      final bytes = [1];
      final parsed = TokenLogprob.fromJson({...token, 'bytes': bytes});
      bytes.clear();
      expect(parsed.bytes, [1]);
      expect(() => parsed.bytes!.clear(), throwsUnsupportedError);
    },
  );

  test(
    'both legacy transports retain parallel token arrays and nullable entries',
    () async {
      const scores = {
        'text_offset': [0],
        'tokens': ['ok'],
        'token_logprobs': [null],
        'top_logprobs': [
          {'ok': -0.2},
        ],
        'extra': [1],
      };
      const json = {
        'id': 'g',
        'object': 'text_completion',
        'model': 'm',
        'created': 1,
        'choices': [
          {'index': 0, 'text': 'ok', 'finish_reason': null, 'logprobs': scores},
        ],
      };
      final client = OpenAIClient(
        config: const OpenAIConfig(baseUrl: 'https://fixture.invalid/v1'),
        httpClient: MockClient((request) async {
          final stream = (jsonDecode(request.body) as Map)['stream'] == true;
          return stream
              ? http.Response(
                  'data: ${jsonEncode(json)}\n\ndata: [DONE]\n\n',
                  200,
                  headers: {'content-type': 'text/event-stream'},
                )
              : http.Response(
                  jsonEncode(json),
                  200,
                  headers: {'content-type': 'application/json'},
                );
        }),
      );
      addTearDown(client.close);
      final request = CompletionRequest.fromJson(const {
        'model': 'm',
        'prompt': null,
      });
      expect(request.toJson(), containsPair('prompt', null));
      for (final result in [
        await client.completions.create(request),
        await client.completions.createStream(request).single,
      ]) {
        expect(result.toJson(), json);
        final parsed = result.choices.single.logprobs!;
        expect(parsed.tokenLogprobs, [null]);
        expect(parsed.tokens, ['ok']);
        expect(parsed.textOffset, [0]);
        expect(parsed.topLogprobs!.single!['ok'], -0.2);
        expect(
          () => parsed.topLogprobs!.single!.clear(),
          throwsUnsupportedError,
        );
        expect(parsed.copyWith().toJson(), scores);
      }
      expect(() => Completion.fromJson(const {}), throwsFormatException);
      expect(
        () => Logprobs.fromJson(const {
          'tokens': [1],
        }),
        throwsFormatException,
      );
    },
  );
  test('multipart chat roles preserve types and edited content wins', () {
    for (final role in ['system', 'developer', 'tool', 'assistant']) {
      final input = {
        'role': role,
        'content': [
          {'type': 'text', 'text': 'one'},
          {'type': 'text', 'text': 'two'},
        ],
        if (role == 'tool') 'tool_call_id': 'call',
      };
      final parsed = ChatMessage.fromJson(input);
      expect(parsed.toJson(), input);
      if (parsed is AssistantMessage) {
        expect(parsed.toApiJson(), input);
        expect(parsed.copyWith(content: 'edit').toJson()['content'], 'edit');
        expect(parsed.copyWith().toJson(), input);
      }
    }
    const refusal = {
      'role': 'assistant',
      'content': [
        {'type': 'refusal', 'refusal': 'declined'},
      ],
    };
    expect(AssistantMessage.fromJson(refusal).toApiJson(), refusal);
    expect(() => SystemMessage.fromJson(refusal), throwsFormatException);
    const call = {
      'role': 'assistant',
      'content': null,
      'function_call': {'name': 'f', 'arguments': '{}'},
    };
    final parsed = AssistantMessage.fromJson(call);
    expect(parsed.toResponseJson(), call);
    expect(parsed.copyWith().functionCall!.name, 'f');
    expect(
      parsed.copyWith(functionCall: null).toApiJson(),
      isNot(contains('function_call')),
    );
    const result = {'role': 'function', 'name': 'f', 'content': null};
    expect(ChatMessage.fromJson(result).toJson(), result);
  });
  test('conversation history retains typed tools and nested content', () {
    for (final row in <Map<String, dynamic>>[
      {
        'type': 'mcp_call',
        'server_label': 'x',
        'name': 'op',
        'arguments': '{}',
      },
      {
        'type': 'mcp_approval_request',
        'server_label': 'x',
        'name': 'op',
        'arguments': '{}',
      },
      {
        'type': 'mcp_approval_response',
        'approval_request_id': 'a',
        'request_id': 'b',
        'approve': false,
        'reason': 'do not',
      },
      {
        'type': 'computer_call',
        'call_id': 'call',
        'pending_safety_checks': <Object>[],
        'status': 'completed',
        'actions': [
          {'type': 'wait'},
        ],
      },
      {
        'type': 'code_interpreter_call',
        'code': null,
        'outputs': null,
        'container_id': 'cntr',
        'status': 'completed',
      },
      {
        'type': 'message',
        'role': 'user',
        'status': 'completed',
        'content': [
          {'type': 'input_file', 'file_url': 'https://example.com/doc.pdf'},
        ],
      },
      {
        'type': 'message',
        'role': 'assistant',
        'status': 'completed',
        'content': [
          {
            'type': 'output_text',
            'text': 'y',
            'annotations': <Object>[],
            'logprobs': <Object>[],
          },
        ],
      },
      {'type': 'program', 'code': 'log(2)', 'call_id': 'c', 'fingerprint': 'f'},

      {
        'type': 'mcp_call',
        'server_label': 'x',
        'name': 'op',
        'arguments': '{}',
        'error': {'type': 'mcp_protocol_error', 'code': 404, 'message': 'gone'},
      },
      {
        'type': 'mcp_list_tools',
        'server_label': 'x',
        'tools': <Object>[],
        'error': 'failed',
      },
      {
        'type': 'image_generation_call',
        'action': 'generate',
        'size': '1024x1024',
        'quality': 'high',
        'background': 'opaque',
        'status': 'completed',
        'result': null,
      },
    ]) {
      final input = {'id': 'i', ...row};
      final parsed = ConversationItem.fromJson(input);
      expect(parsed, isNot(isA<ConversationUnknownItem>()));
      expect(parsed.toJson(), input);
      if (parsed is ConversationMcpApprovalResponseItem) {
        expect(parsed.approve, isFalse);
      }
      if (parsed is ConversationComputerCallItem) {
        expect(parsed.actions, hasLength(1));
      }
      if (parsed is ConversationCodeInterpreterCallItem) {
        expect(parsed.containerId, 'cntr');
      }
    }
    final file =
        ConversationContent.fromJson(const {
              'type': 'input_file',
              'file_url': 'https://example.com/doc.pdf',
              'detail': 'high',
            })
            as ConversationInputFileContent;
    expect(file.fileUrl, 'https://example.com/doc.pdf');
    expect(file.detail, FileInputDetail.high);
  });
  test('input resources and writable history distinguish optional IDs', () {
    for (final row in <Map<String, dynamic>>[
      {
        'type': 'file_search_call',
        'queries': ['test'],
        'status': 'completed',
      },
      {'type': 'compaction', 'encrypted_content': 'opaque'},
      {
        'type': 'code_interpreter_call',
        'container_id': 'cntr',
        'code': null,
        'outputs': null,
        'status': 'completed',
      },
      {'type': 'mcp_list_tools', 'server_label': 'x', 'tools': <Object>[]},
      {
        'type': 'mcp_call',
        'server_label': 'x',
        'name': 'op',
        'arguments': '{}',
      },
      {
        'type': 'mcp_approval_request',
        'server_label': 'x',
        'name': 'op',
        'arguments': '{}',
      },
      {
        'type': 'mcp_approval_response',
        'approval_request_id': 'a',
        'request_id': 'b',
        'approve': false,
        'reason': 'do not',
      },
      {
        'type': 'message',
        'role': 'assistant',
        'status': 'completed',
        'content': [
          {
            'type': 'output_text',
            'text': 'y',
            'annotations': <Object>[],
            'logprobs': <Object>[],
          },
        ],
      },
      {
        'type': 'message',
        'role': 'assistant',
        'status': 'completed',
        'content': [
          {'type': 'refusal', 'refusal': 'declined'},
        ],
      },
      {
        'type': 'function_call',
        'call_id': 'call',
        'status': 'completed',
        'name': 'f',
        'arguments': '{}',
        'created_by': 'agent-1',
      },
    ]) {
      final input = {'id': 'i', ...row};
      final resource = InputItemList.fromJson({
        'object': 'list',
        'data': [input],
        'has_more': false,
      }).data.single;
      expect(resource.toJson(), input);
      expect(ResponseInput.fromJson([input]).toJson(), [
        Map.of(input)..remove('created_by'),
      ]);
      if (resource is ToolHistoryItem) {
        expect(resource.output, isA<OutputItem>());
      }
    }
    const approval = {
      'type': 'mcp_approval_response',
      'approval_request_id': 'r',
      'approve': false,
    };
    expect((Item.fromJson(approval) as ToolHistoryItem).approve, isFalse);
    expect(() => Item.fromResourceJson(approval), throwsFormatException);
    const message = {'role': 'user', 'content': 'hello'};
    expect(Item.fromJson(message).toJson(), message);
    expect(
      () => Item.fromJson(const {
        'type': 'mcp_approval_response',
        'approval_request_id': 'r',
      }),
      throwsFormatException,
    );
  });
  test('incompatible response metadata and future enums survive copies', () {
    const json = {
      'created': 1,
      'quality': 'future',
      'model': 42,
      'output_format': 'custom',
      'background': 'new',
      'extension': [1],
    };
    final image = ImageResponse.fromJson(json);
    expect(image.model, isNull);
    expect(image.copyWith().toJson(), json);
    expect(
      image.copyWith(quality: ImageQuality.high, model: null).toJson(),
      isNot(contains('model')),
    );
    expect(
      image.copyWith(quality: ImageQuality.high).toJson()['quality'],
      'high',
    );
    const usage = {
      'input_tokens': 1,
      'output_tokens': 2,
      'total_tokens': 3,
      'future': [1],
    };
    expect(ResponseUsage.fromJson(usage).copyWith().toJson(), usage);
    expect(
      () =>
          ResponseUsage.fromJson(const {'input_tokens': 0, 'output_tokens': 1}),
      throwsFormatException,
    );
  });
  test('moderation keeps null flags and future keys', () {
    final keys = [
      'hate',
      'hate/threatening',
      'harassment',
      'harassment/threatening',
      'illicit',
      'illicit/violent',
      'self-harm',
      'self-harm/intent',
      'self-harm/instructions',
      'sexual',
      'sexual/minors',
      'violence',
      'violence/graphic',
      'new-type',
    ];

    final json = {
      for (final key in keys) key: key.startsWith('illicit') ? null : false,
    };
    expect(ModerationCategories.fromJson(json).toJson(), json);
  });
}
