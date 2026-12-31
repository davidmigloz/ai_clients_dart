@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_admin.dart' as admin;
import 'package:openai_dart/openai_dart_assistants.dart' as history;
import 'package:test/test.dart';

const Map<String, String?> _function = {
  'type': 'function',
  'name': 'f',
  'parameters': null,
  'strict': null,
};
const Map<String, Object> _tools = {
  'type': 'additional_tools',
  'role': 'tool',
  'tools': [_function],
  'id': 'tool-id',
};
const Map<String, Object> _message = {
  'type': 'message',
  'role': 'assistant',
  'id': 'm',
  'status': 'completed',
  'phase': 'commentary',
  'content': [
    {
      'type': 'output_text',
      'text': 'ok',
      'annotations': <Object>[],
      'logprobs': <Object>[],
    },
  ],
};

OpenAIClient _mock(Object Function(http.Request) reply) {
  final client = OpenAIClient(
    config: const OpenAIConfig(authProvider: ApiKeyProvider('mock')),
    httpClient: MockClient(
      (request) async => http.Response(
        jsonEncode(reply(request)),
        200,
        headers: {'content-type': 'application/json'},
      ),
    ),
  );
  addTearDown(client.close);
  return client;
}

void main() {
  late Map<String, dynamic> schemas;
  setUpAll(() async {
    final library = await Isolate.resolvePackageUri(
      Uri.parse('package:openai_dart/openai_dart.dart'),
    );
    final file = File.fromUri(library!.resolve('../specs/openapi.json'));
    final spec = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final components = spec['components'] as Map<String, dynamic>;
    schemas = components['schemas'] as Map<String, dynamic>;
  });

  test('AdditionalTools', () {
    const output = AdditionalToolsOutputItem(
      id: 'tool-id',
      role: MessageRole.tool,
      tools: [FunctionTool(name: 'f')],
    );
    expect(output.toJson(), _tools);
    final roles = (schemas['MessageRole'] as Map)['enum'] as List;
    expect(roles, isNotEmpty);
    for (final role in roles) {
      final record = {..._tools, 'role': role};
      expect(OutputItem.fromJson(record).toJson(), record);
      expect(ConversationItem.fromJson(record).toJson(), record);
      final stored = Item.fromResourceJson(record);
      expect(stored.toJson(), record);
      if (role == 'developer') {
        expect(stored.toInputJson(), record);
      } else {
        expect(stored.toInputJson, throwsFormatException);
        expect(() => Item.fromJson(record), throwsFormatException);
      }
    }
    final returned = {..._tools, 'role': 'developer', 'created_by': 'server'};
    final parsed = Item.fromResourceJson(returned);
    expect(parsed.toJson(), returned);
    expect(parsed.toInputJson(), {..._tools, 'role': 'developer'});
    for (final key in ['role', 'id', 'tools']) {
      expect(
        () =>
            Item.fromResourceJson(Map<String, dynamic>.of(_tools)..remove(key)),
        throwsFormatException,
      );
    }
  });
  test('ItemResource', () async {
    final client = _mock((req) {
      expect(req.url.path, '/v1/responses/r/input_items');
      return {
        'object': 'list',
        'data': [_tools, _message],
        'first_id': 'tool-id',
        'last_id': 'm',
        'has_more': false,
      };
    });
    final page = await client.responses.inputItems.list('r');
    expect(page.data.first.toJson(), _tools);
    expect(page.data.first.toInputJson, throwsFormatException);
    expect(page.data.last.toJson()['phase'], 'commentary');
  });
  test('Item', () {
    expect(() => Item.fromJson(_tools), throwsFormatException);
    expect(
      Item.fromJson({..._tools, 'role': 'developer'}).toInputJson()['tools'],
      [_function],
    );
  });
  test('ItemField', () {
    final compact = ResponseCompaction.fromJson(const {
      'object': 'response.compaction',
      'id': 'cmp',
      'created_at': 1,
      'output': [_message, _tools],
      'safety_identifier': null,
      'usage': {
        'input_tokens': 2,
        'output_tokens': 1,
        'total_tokens': 3,
        'input_tokens_details': {'cached_tokens': 0, 'cache_write_tokens': 0},
        'output_tokens_details': {'reasoning_tokens': 0},
      },
    });
    final message = compact.output.first as MessageOutputItem;
    expect((message.content.single as OutputTextContent).text, 'ok');
    expect(
      (compact.output.last as AdditionalToolsOutputItem).role,
      MessageRole.tool,
    );
    expect(OutputItem.fromJson(_tools), isA<AdditionalToolsOutputItem>());
    expect(OutputItem.fromJson(_tools).toJson(), _tools);
  });
  test('OutputItem', () {
    final value = OutputItem.fromJson(_message);
    expect(value, isA<MessageOutputItem>());
    expect(value.toJson(), _message);
  });
  test('ConversationItem', () {
    expect(ConversationItem.fromJson(_tools).toJson(), _tools);
  });
  test('Message', () {
    expect(ConversationItem.fromJson(_message).toJson(), _message);
    expect(Item.fromResourceJson(_message).toJson()['phase'], 'commentary');
  });
  test('Reasoning', () {
    const json = {
      'summary': 'auto',
      'generate_summary': 'concise',
      'effort': 'high',
    };
    final value = ReasoningConfig.fromJson(json);
    expect(value.toJson(), json);
    expect(value.generateSummary, ReasoningSummary.concise);
    expect(
      value,
      isNot(
        const ReasoningConfig(
          summary: ReasoningSummary.auto,
          effort: ReasoningEffort.high,
        ),
      ),
    );
  });
  test('legacy summary presence and unknown spellings survive replay', () {
    for (final value in [null, 'concise', 'future']) {
      final request = {
        'input': 'hi',
        'model': 'm',
        'reasoning': {'generate_summary': value},
      };
      expect(CreateResponseRequest.fromJson(request).toJson(), request);
    }
    expect(
      () => ReasoningConfig.fromJson(const {'generate_summary': true}),
      throwsFormatException,
    );
    final response = Response.fromJson(const {
      'id': 'r',
      'reasoning': {'summary': 'auto', 'generate_summary': true},
    });
    expect(response.reasoning!.generateSummary, isNull);
    expect(response.reasoning!.summary, ReasoningSummary.auto);
    expect((response.toJson()['reasoning'] as Map)['generate_summary'], isTrue);
  });

  test(
    'stored incompatible ranking extensions remain readable but cannot be sent',
    () {
      final rows = [
        for (final invalid in [
          true,
          null,
          'text',
          {
            'nested': [1],
          },
        ])
          {
            ..._tools,
            'role': 'developer',
            'tools': [
              {
                'type': 'file_search',
                'vector_store_ids': ['vs'],
                'ranking_options': {'ranker': 'auto', 'hybrid_search': invalid},
              },
            ],
          },
        {..._tools, 'role': 'developer'},
      ];
      final page = InputItemList.fromJson({
        'object': 'list',
        'data': rows,
        'first_id': 'tool-id',
        'last_id': 'tool-id',
        'has_more': false,
      });
      expect(page.data.map((item) => item.toJson()), rows);
      expect(page.data.last.toInputJson(), rows.last);
      for (final row in rows.take(rows.length - 1)) {
        final stored = Item.fromResourceJson(row) as AdditionalToolsItemParam;
        final tool = stored.tools.single as FileSearchTool;
        expect(tool.rankingOptions!.ranker, 'auto');
        expect(tool.rankingOptions!.hybridSearch, isNull);
        expect(tool.toRequestJson, throwsFormatException);
        final result = ToolSearchOutputItemParam(tools: [tool]);
        expect(result.toInputJson, throwsFormatException);
        final update = ConfigurationToolUpdate.fromJson({
          'add': [
            {'definition': tool.toJson()},
          ],
        });
        expect(update.toRequestJson, throwsFormatException);
        expect(stored.toInputJson, throwsFormatException);
        expect(ConversationItem.fromJson(row).toJson(), row);
        expect(OutputItem.fromJson(row).toJson(), row);
      }
    },
  );

  test(
    'ranking validation uses the public projection of external implementations',
    () {
      const tool = FileSearchTool(rankingOptions: _ExternalRanker());
      expect(tool.toRequestJson()['ranking_options'], {'ranker': 'auto'});
      const invalid = FileSearchTool(
        rankingOptions: _ExternalRanker(invalid: true),
      );
      expect(invalid.toRequestJson, throwsFormatException);
    },
  );

  test('invalid hybrid weights fail at the codec', () {
    const invalidTool = FileSearchTool(
      rankingOptions: FileSearchRankingOptions(
        hybridSearch: HybridSearchOptions(
          embeddingWeight: double.nan,
          textWeight: double.infinity,
        ),
      ),
    );
    expect(invalidTool.toRequestJson, throwsFormatException);
    for (final invalid in [
      null,
      <String, dynamic>{},
      {'embedding_weight': '1', 'text_weight': 1},
      {'embedding_weight': 1, 'text_weight': double.nan},
    ]) {
      expect(
        () => FileSearchRankingOptions.fromJson({'hybrid_search': invalid}),
        throwsFormatException,
      );
    }
  });
  test('TextResponseFormatJsonSchema', () {
    const json = {
      'type': 'json_schema',
      'name': 'schema',
      'description': 'test',
      'schema': {'type': 'object'},
      'strict': true,
    };
    final format = TextFormat.fromJson(json);
    expect(format, isA<JsonSchemaFormat>());
    expect(format.toJson(), json);
  });
  test('ResponseProperties', () {
    const json = {
      'model': 'm',
      'input': 'hello',
      'tools': [_function],
      'tool_choice': 'auto',
      'background': true,
      'max_tool_calls': 2,
      'previous_response_id': 'r',
      'text': {
        'format': {'type': 'text'},
      },
    };
    expect(CreateResponseRequest.fromJson(json).toJson(), json);
  });
  test('TokenCountsBody', () async {
    final client = _mock((request) {
      expect(jsonDecode(request.body), {
        'model': 'm',
        'input': 'hi',
        'instructions': 'help',
        'parallel_tool_calls': false,
        'personality': 'friendly',
        'tools': [_function],
      });
      return {'object': 'response.input_tokens', 'input_tokens': 2};
    });
    final count = await client.responses.inputTokens.count(
      model: 'm',
      instructions: 'help',
      input: const ResponseInput.text('hi'),
      personality: const Personality.friendly(),
      parallelToolCalls: false,
      tools: [ResponseTool.fromJson(_function)],
    );
    expect(count.inputTokens, 2);
  });
  test('AuditLogEventType', () async {
    final values = ((schemas['AuditLogEventType'] as Map)['enum'] as List)
        .cast<String>();
    expect(values, isNotEmpty);
    final client = admin.OpenAIAdminClient.withApiKey(
      'mock',
      httpClient: MockClient((request) async {
        expect(request.url.queryParametersAll['event_types[]'], values);
        return http.Response(
          '{"object":"list","data":[],"has_more":false,"first_id":null,"last_id":null}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.close);
    await client.organization.auditLogs.list(eventTypes: values);
    expect(
      () => client.organization.auditLogs.list(eventTypes: ['invalid']),
      throwsFormatException,
    );
  });
  test('CreateChatCompletionRequest', () {
    const request = {
      'model': 'model',
      'messages': [
        {'role': 'user', 'content': 'hello'},
      ],
      'temperature': 0.25,
      'parallel_tool_calls': true,
    };
    expect(ChatCompletionCreateRequest.fromJson(request).toJson(), request);
  });
  test('ChatCompletionRequestMessage', () {
    for (final role in [
      'developer',
      'system',
      'user',
      'assistant',
      'tool',
      'function',
    ]) {
      final wire = {
        'role': role,
        'content': 'hi',
        if (role == 'tool') 'tool_call_id': 't',
        if (role == 'function') 'name': 'f',
      };
      expect(ChatMessage.fromJson(wire).toJson(), wire);
    }
  });
  test('ChatCompletionNamedToolChoice', () {
    const wire = {
      'type': 'function',
      'function': {'name': 'f'},
    };
    expect(ToolChoice.fromJson(wire).toJson(), wire);
  });
  test('ChatCompletionNamedToolChoiceCustom', () {
    const wire = {
      'type': 'custom',
      'custom': {'name': 'f'},
    };
    expect(ToolChoice.fromJson(wire).toJson(), wire);
  });
  test('ChatCompletionAllowedToolsChoice', () {
    const wire = {
      'type': 'allowed_tools',
      'allowed_tools': {
        'mode': 'auto',
        'tools': [
          {
            'type': 'function',
            'function': {'name': 'f'},
          },
        ],
      },
    };
    expect(ToolChoice.fromJson(wire).toJson(), wire);
  });
  test('CreateTranscriptionRequest', () async {
    final client = _mock((request) {
      expect(request.body, contains('name="model"'));
      expect(request.body, contains('filename="t.wav"'));
      expect(request.body, contains('name="language"'));
      return {'text': 'hi'};
    });
    await client.audio.transcriptions.create(
      TranscriptionRequest(
        model: 'whisper-1',
        file: Uint8List.fromList([1]),
        filename: 't.wav',
        language: 'en',
      ),
    );
  });
  test('CreateTranslationRequest', () async {
    final client = _mock((request) {
      expect(request.body, contains('name="model"'));
      expect(request.body, contains('filename="t.wav"'));
      expect(request.body, contains('name="temperature"'));
      return {'text': 'hi'};
    });
    await client.audio.translations.create(
      TranslationRequest(
        model: 'whisper-1',
        file: Uint8List.fromList([1]),
        filename: 't.wav',
        temperature: 0.2,
      ),
    );
  });
  test('VadConfig', () {
    const wire = {
      'type': 'server_vad',
      'threshold': 0.4,
      'prefix_padding_ms': 25,
      'silence_duration_ms': 100,
    };
    expect(TranscriptionVadConfig.fromJson(wire).toJson(), wire);
  });
  test('RunObject', () {
    const wire = {
      'object': 'thread.run',
      'id': 'run',
      'assistant_id': 'a',
      'thread_id': 't',
      'created_at': 1,
      'model': 'm',
      'status': 'completed',
      'tools': <Object>[],
      'metadata': <String, String>{},
    };
    expect(
      history.Run.fromJson(const {
        ...wire,
        'last_error': null,
        'required_action': null,
      }).toJson(),
      wire,
    );
  });
  test('CreateVideoJsonBody', () {
    const request = CreateVideoRequest(
      prompt: 'p',
      model: 'sora-2',
      seconds: VideoSeconds.s8,
      size: VideoSize.size1280x720,
      inputReference: VideoInputReference.file('file'),
    );
    expect(request.toJson(), {
      'prompt': 'p',
      'model': 'sora-2',
      'seconds': '8',
      'size': '1280x720',
      'input_reference': {'file_id': 'file'},
    });
  });
  test('CreateVideoEditJsonBody', () {
    expect(const CreateVideoEditRequest(prompt: 'p', videoId: 'v').toJson(), {
      'prompt': 'p',
      'video': {'id': 'v'},
    });
  });
  test('CreateVideoExtendJsonBody', () {
    expect(
      const CreateVideoExtendRequest(
        prompt: 'p',
        videoId: 'v',
        seconds: VideoSeconds.s16,
      ).toJson(),
      {
        'prompt': 'p',
        'video': {'id': 'v'},
        'seconds': '16',
      },
    );
  });
  test('VideoReferenceInputParam', () {
    final edit = const CreateVideoEditRequest(
      prompt: 'p',
      videoId: 'v',
    ).toJson();
    final extend = const CreateVideoExtendRequest(
      prompt: 'p',
      videoId: 'v',
      seconds: VideoSeconds.s4,
    ).toJson();
    expect(edit['video'], {'id': 'v'});
    expect(extend['video'], edit['video']);
  });
  test('VideoCharacterResource', () {
    const wire = {'id': 'v', 'name': 'fixture', 'created_at': 1};
    expect(VideoCharacter.fromJson(wire).toJson(), wire);
  });
}

// Deliberately model a separately implemented interface, like a generated mock.
// ignore: avoid_implementing_value_types
class _ExternalRanker implements FileSearchRankingOptions {
  const _ExternalRanker({this.invalid = false});

  final bool invalid;

  @override
  String get ranker => 'auto';

  @override
  double? get scoreThreshold => null;

  @override
  HybridSearchOptions? get hybridSearch => null;

  @override
  Map<String, dynamic> toJson() => {
    'ranker': ranker,
    if (invalid) 'hybrid_search': true,
  };
}
