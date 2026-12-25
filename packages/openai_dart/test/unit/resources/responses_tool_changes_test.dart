import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, String?> _audio = {
  'type': 'input_audio',
  'file_id': 'file-private',
  'prompt_cache_breakpoint': null,
};
const List<Map<String, String?>> _output = [
  {'type': 'input_text', 'text': 'Recording'},
  _audio,
];
const Map<String, Object> _function = {
  'type': 'function_call_output',
  'name': 'record',
  'output': _output,
};
const Map<String, Object> _custom = {
  'type': 'custom_tool_call_output',
  'call_id': 'call-1',
  'status': 'completed',
  'output': _output,
};
const Map<String, Object> _change = {
  'type': 'configuration_update',
  'tools': {
    'add': [
      {
        'definition': {
          'type': 'apply_patch',
          'allowed_callers': ['direct'],
        },
      },
      {
        'reference': {
          'type': 'function',
          'name': 'record',
          'namespace': 'media',
        },
      },
    ],
    'remove': [
      {'type': 'mcp', 'server_label': 'storage', 'name': 'delete'},
    ],
  },
};
const Map<String, Object> _result = {
  ..._function,
  'status': 'completed',
  'id': 'result',
  'created_by': 'agent',
};
const Map<String, Object> _stored = {..._change, 'id': 'update'};
const List<Map<String, Object>> _requestItems = [_change, _function, _custom];
final _update = ConfigurationToolUpdate.incremental(
  add: [
    ConfigurationToolEntry.definition(
      ApplyPatchTool(allowedCallers: const [CallableToolAllowedCaller.direct]),
    ),
    ConfigurationToolEntry.reference(
      ConfigurationToolRef.function('record', namespace: 'media'),
    ),
  ],
  remove: [ConfigurationToolRef.mcp('storage', name: 'delete')],
);
const _content = FunctionCallOutputContent([
  InputContent.text('Recording'),
  InputAudioContent.file('file-private', sendNullPromptCacheBreakpoint: true),
]);
final _items = <Item>[
  ConfigurationUpdateItem(tools: _update),
  const FunctionCallOutputItem(name: 'record', output: _content),
  const CustomToolCallOutputInputItem(
    callId: 'call-1',
    output: _content,
    status: FunctionCallStatus.completed,
  ),
];

void main() {
  test(
    'patch calls dispatch across output, stored history and continuation',
    () {
      for (final operation in ['create_file', 'update_file', 'delete_file']) {
        final call = ApplyPatchItem.call(
          id: 'ap',
          callId: 'c',
          operation: operation,
          path: 'readme',
          diff: operation == 'delete_file' ? null : '+example',
        );
        final result = ApplyPatchItem.result(
          callId: call.callId,
          id: 'apr',
          succeeded: false,
          output: 'declined',
        );
        for (final item in [call, result]) {
          expect(
            (OutputItem.fromJson(item.toJson()) as ApplyPatchOutputItem).item,
            item,
          );
          expect(
            (ConversationItem.fromJson(item.toJson())
                    as ConversationApplyPatchItem)
                .item,
            item,
          );
          expect(Item.fromResourceJson(item.toJson()), item);
          expect(Item.fromJson(item.toJson()), item);
        }
        expect(call.path, 'readme');
        expect(result.status, 'failed');
      }
      expect(
        () => ApplyPatchItem.call(
          callId: 'c',
          operation: 'update_file',
          path: 'x',
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'replace clears, snapshots inputs, round-trips references and copies',
    () {
      final refs = [
        ConfigurationToolRef.custom('record', namespace: 'audio'),
        ConfigurationToolRef.namespace('files'),
        ConfigurationToolRef.mcp('files'),
        ConfigurationToolRef.hosted('web_search_preview_2025_03_11'),
      ];
      final entries = refs.map(ConfigurationToolEntry.reference).toList();
      final replace = ConfigurationToolUpdate.replace(entries);
      entries.clear();
      expect(replace.replace, hasLength(4));
      expect(ConfigurationToolUpdate.fromJson(replace.toJson()), replace);
      expect(
        ConfigurationToolUpdate.fromJson(replace.toJson()).hashCode,
        replace.hashCode,
      );
      expect(ConfigurationToolUpdate.replace(const []).toJson(), {
        'replace': <Object?>[],
      });
      expect(_update.add!.first.definition, isA<ApplyPatchTool>());
      expect(_items.first.toJson(), _change);
      final request = ConfigurationUpdateItem.fromJson(_change);
      expect(request.copyWith().tools, _update);
      expect(request.copyWith(tools: null).tools, isNull);
      final stored =
          ConversationItem.fromJson(_stored)
              as ConversationConfigurationUpdateItem;
      expect(stored.toConfigurationUpdateItem().tools, _update);
      expect(stored.copyWith(tools: null).tools, isNull);
      final live = LiveInputResponseConfigurationUpdateItemParam.fromJson(
        _change,
      );
      expect(live.tools, _update);
      expect(live.copyWith(tools: replace).tools, replace);
      expect(live.copyWith(clearTools: true).hasTools, isFalse);
    },
  );
  test('closed tool variants reject invalid combinations', () {
    for (final json in <Map<String, dynamic>>[
      {},
      {'replace': <Object?>[], 'add': <Object?>[]},
      {'add': null},
      {
        'remove': [
          {'type': 'clock', 'name': 'wrong'},
        ],
      },
      {
        'add': [
          {
            'definition': {'type': 'clock'},
            'reference': {'type': 'clock'},
          },
        ],
      },
      {
        'remove': [
          {'type': 'function'},
        ],
      },
      {
        'remove': [
          {'type': 'mcp', 'server_label': '1bad'},
        ],
      },
      {
        'remove': [
          {'type': 'unknown'},
        ],
      },
      {
        'replace': [
          {
            'definition': {
              'type': 'apply_patch',
              'allowed_callers': <Object?>[],
            },
          },
        ],
      },
      {
        'add': [
          {
            'reference': {'type': 'clock'},
          },
        ],
        'remove': [
          {'type': 'clock'},
        ],
      },
    ]) {
      expect(
        () => ConfigurationToolUpdate.fromJson(json),
        throwsFormatException,
        reason: '$json',
      );
    }
  });
  for (final beta in [false, true]) {
    for (final stream in [false, true]) {
      test(
        'HTTP create and stored input with mixed audio beta=$beta stream=$stream',
        () async {
          final response = {
            'id': 'resp',
            'object': 'response',
            'created_at': 1,
            'status': 'completed',
            'output': [
              _stored,
              _result,
              {..._custom, 'id': 'custom'},
            ],
          };
          final client = OpenAIClient.withApiKey(
            'test',
            httpClient: MockClient((req) async {
              expect(
                req.headers['OpenAI-Beta'],
                beta ? 'responses_multi_agent=v1' : null,
              );
              if (req.method == 'GET') {
                expect(req.url.path, '/v1/responses/resp/input_items');
                return http.Response(
                  jsonEncode({
                    'object': 'list',
                    'data': response['output'],
                    'has_more': false,
                  }),
                  200,
                );
              }
              final body = jsonDecode(req.body) as Map<String, dynamic>;
              expect(body['input'], _requestItems);
              expect(body['stream'], stream ? true : null);
              return stream
                  ? http.Response(
                      'data: ${jsonEncode({'type': 'response.completed', 'sequence_number': 1, 'response': response})}\n\n',
                      200,
                      headers: {'content-type': 'text/event-stream'},
                    )
                  : http.Response(jsonEncode(response), 200);
            }),
          );
          addTearDown(client.close);
          final request = CreateResponseRequest(
            model: 'fixture',
            input: ResponseInput.items(_items),
          );
          final result = stream
              ? (await client.responses.createStream(request, beta: beta).single
                        as ResponseCompletedEvent)
                    .response
              : await client.responses.create(request, beta: beta);
          expect(
            (result.output.first as ConfigurationUpdateOutputItem).update.tools,
            _update,
          );
          expect(
            (result.output[1] as FunctionResultOutputItem).result.name,
            'record',
          );
          expect(result.output.last, isA<CustomToolCallOutputItem>());
          expect(result.output.map((i) => i.toJson()), response['output']);
          final page = await client.responses.inputItems.list(
            result.id,
            beta: beta,
          );
          final update = page.data.first as ConfigurationUpdateItemResponse;
          expect(update.toConfigurationUpdateItem().tools, _update);
          expect(update.copyWith(tools: null).tools, isNull);
          final item = page.data[1] as FunctionCallOutputItem;
          expect(item.copyWith(callId: 'call').copyWith(callId: null), item);
          expect(item.copyWith(name: null).name, isNull);
          expect(
            (item.output as FunctionCallOutputContent).content.last,
            isA<ReturnedInputAudioContent>(),
          );
          expect(page.data.last.toJson(), {..._custom, 'id': 'custom'});
          expect(page.data.toString(), isNot(contains('file-private')));
        },
      );
    }
    test('count and compact accept audio tool results beta=$beta', () async {
      final client = OpenAIClient.withApiKey(
        'test',
        httpClient: MockClient((req) async {
          expect((jsonDecode(req.body) as Map)['input'], _requestItems);
          if (req.url.path.endsWith('/input_tokens')) {
            return http.Response(
              jsonEncode({
                'input_tokens': 2,
                'object': 'response.input_tokens',
              }),
              200,
            );
          }
          expect(req.url.path, '/v1/responses/compact');
          return http.Response(
            jsonEncode({
              'object': 'response.compaction',
              'id': 'cmp',
              'created_at': 1,
              'output': [_stored, _result],
              'usage': {
                'input_tokens': 2,
                'output_tokens': 1,
                'total_tokens': 3,
              },
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final input = ResponseInput.items(_items);
      await client.responses.inputTokens.count(input: input, beta: beta);
      final result = await client.responses.compact(
        CompactResponseRequest(model: 'fixture', input: input),
        beta: beta,
      );
      expect(result.output.last.toJson(), _result);
    });
  }
  test(
    'returned audio keeps future fields, writable endpoints validate before sending',
    () async {
      final output = [
        {
          ..._audio,
          'format': {'type': 'audio/future', 'future': true},
        },
      ];
      final item = FunctionCallOutputItem.fromJson({
        ..._function,
        'output': output,
      });
      expect(item.output.toJson(), output);
      final stored =
          ConversationItem.fromJson({..._result, 'output': output})
              as ConversationFunctionCallOutputItem;
      expect(stored.typedOutput.toJson(), output);
      expect(stored.toString(), isNot(contains('file-private')));
      final client = OpenAIClient.withApiKey(
        'test',
        httpClient: MockClient((_) async => fail('unexpected request')),
      );
      addTearDown(client.close);
      await expectLater(
        client.responses.create(
          CreateResponseRequest(
            model: 'fixture',
            input: ResponseInput.items([item]),
          ),
        ),
        throwsFormatException,
      );
      await expectLater(
        client.conversations.items.create(
          'conv',
          ItemsCreateRequest(items: _items),
        ),
        throwsArgumentError,
      );
      expect(
        () => ResponsesSteerInput.fromJson(const [_function]),
        throwsFormatException,
      );
      expect(
        () => FunctionCallOutput.fromJson([
          {..._audio, 'audio_url': 'private'},
        ]),
        throwsFormatException,
      );
      expect(
        () => FunctionCallOutput.fromJson([
          {'type': 'input_audio'},
        ]),
        throwsFormatException,
      );
    },
  );
}
