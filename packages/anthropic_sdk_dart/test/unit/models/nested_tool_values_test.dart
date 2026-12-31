import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

Map<String, dynamic> _clone(Object value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;

Map<String, dynamic> _nested([int value = 1]) => {
  'arguments': [
    {'a': value, 'b': null},
  ],
};

void main() {
  test('generic nested maps compare by key without logging the schema', () {
    final nested = <Object?, Object?>{'a': 'marker', 'b': null};
    final a = JsonOutputFormat(schema: {'n': nested});
    const b = JsonOutputFormat(
      schema: {
        'n': {'b': null, 'a': 'marker'},
      },
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.toString(), isNot(contains('marker')));
    expect(
      InputSchema(properties: a.schema).toString(),
      isNot(contains('marker')),
    );
    expect(
      a,
      isNot(
        const JsonOutputFormat(
          schema: {
            'n': {'a': 'marker', 'c': null},
          },
        ),
      ),
    );
  });

  test('edited decoded roots preserve schema extras and analytics fields', () {
    final schema = _clone({'remove': true})
      ..clear()
      ..addAll({
        'type': 'object',
        'properties': {
          'n': {
            'enum': [1, 2, null],
          },
        },
        'future': [false],
      });
    final tool = Tool.fromJson({'name': 'test', 'input_schema': schema});
    expect(tool.toJson()['input_schema'], schema);
    expect(CustomToolInputSchema.fromJson(schema).toJson(), schema);
    expect(InputSchema(extra: schema).toJson(), schema);
    expect(CustomToolInputSchema(extra: schema).toJson()['future'], [false]);
    final tags = _clone({'remove': true})
      ..clear()
      ..['ns'] = {'key': 'value'};
    expect(AnalyticsDimensions.fromJson({'tags': tags}).tags, tags);
    final config = _clone({'remove': true})
      ..clear()
      ..addAll({
        'model': 'claude-opus-5',
        'future': [false],
      });
    expect(FallbackConfigV2.fromJson(config).toJson(), config);
    expect(FallbackConfigV2(model: 'claude-opus-5', extra: schema).toJson(), {
      for (final key in schema.keys) key: schema[key],
      'model': 'claude-opus-5',
    });
    final cost = _clone({'remove': true})
      ..clear()
      ..addAll({'currency': 'USD', 'amount': '10'});
    expect(LegacyAnalyticsCostRow.fromJson(cost).cost.currency, 'USD');
  });

  test('edited JSON maps remain usable for tool input and replay', () {
    final edited = _clone({'remove': true})..clear();
    final nested = <Object?, Object?>{'value': edited};
    final source = {
      'type': 'tool_use',
      'id': 'tool_1',
      'name': 'lookup',
      'input': {'nested': nested},
    };
    final empty = ContentBlock.fromJson(source);
    edited['key'] = 1;
    final updated = InputContentBlock.fromJson(source);
    edited.clear();
    expect(empty.toInputBlock().toJson()['input'], {
      'nested': {'value': <String, dynamic>{}},
    });
    expect(updated.toJson()['input'], {
      'nested': {
        'value': {'key': 1},
      },
    });
    nested[1] = 'invalid';
    expect(() => ContentBlock.fromJson(source), throwsA(isA<TypeError>()));
  });

  for (final type in [
    'tool_use',
    'server_tool_use',
    'mcp_tool_use',
    'web_fetch_tool_result',
    'code_execution_tool_result',
    'bash_code_execution_tool_result',
    'text_editor_code_execution_tool_result',
    'tool_search_tool_result',
  ]) {
    test('$type preserves nested values across decoding and replay', () {
      final use = type.endsWith('_use');
      final key = use ? 'input' : 'content';
      final wire = {
        'type': type,
        if (use) ...{
          'id': 'tool_1',
          'name': 'lookup',
          if (type == 'mcp_tool_use') 'server_name': 'example',
        } else
          'tool_use_id': 'tool_1',
        key: _nested(),
      };
      final expected = _clone(wire);
      final source = _clone(wire);
      final block = ContentBlock.fromJson(source);
      final replay = block.toInputBlock();
      final input = InputContentBlock.fromJson(source);
      final independent = ContentBlock.fromJson(_clone(wire));
      expect(block, independent);
      expect({block}, contains(independent));
      expect(replay, input);
      expect(replay.hashCode, input.hashCode);
      final changed = {...wire, key: _nested(2)};
      expect(block, isNot(ContentBlock.fromJson(changed)));
      expect(replay, isNot(InputContentBlock.fromJson(changed)));
      ((source[key] as Map)['arguments'] as List).clear();
      expect(block.toJson(), expected);
      expect(input.toJson(), expected);
      ((block.toJson()[key] as Map)['arguments'] as List).clear();
      expect(replay.toJson(), expected);
    });
  }

  test('structured output and custom tool schema detach nested JSON', () {
    final schema = {
      'type': 'object',
      'properties': {'items': _nested()},
      'required': ['items'],
      'additionalProperties': _nested(),
    };
    final wire = {
      'name': 'custom',
      'input_schema': schema,
      'input_examples': [_nested()],
    };
    final source = _clone(wire);
    final tool = Tool.fromJson(source);
    final output = JsonOutputFormat.fromJson({
      'schema': source['input_schema'],
    });
    expect(tool, Tool.fromJson(_clone(wire)));
    expect(output, JsonOutputFormat(schema: _clone(schema)));
    expect(output.hashCode, JsonOutputFormat(schema: _clone(schema)).hashCode);
    final fields = source['input_schema'] as Map;
    (fields['properties'] as Map).clear();
    (fields['required'] as List).clear();
    (fields['additionalProperties'] as Map).clear();
    ((source['input_examples'] as List).first as Map).clear();
    expect(tool.copyWith().toJson(), wire);
    expect(output.copyWith().schema, schema);
    expect(tool.copyWith(inputExamples: null).inputExamples, isNull);
  });

  for (final type in [
    'bash_20250124',
    'text_editor_20250124',
    'text_editor_20250429',
    'text_editor_20250728',
    'memory_20250818',
    'computer_20251124',
  ]) {
    test(
      '$type examples compare structurally and keep independent storage',
      () {
        final wire = {
          'type': type,
          if (type.startsWith('computer')) ...{
            'display_width_px': 1280,
            'display_height_px': 720,
          },
          'input_examples': [_nested()],
        };
        final source = _clone(wire);
        final tool = BuiltInTool.fromJson(source);
        final other = BuiltInTool.fromJson(_clone(wire));
        expect(tool, other);
        expect(tool.hashCode, other.hashCode);
        ((source['input_examples'] as List).first as Map).clear();
        expect(tool.toJson()['input_examples'], wire['input_examples']);
        expect(tool, isNot(BuiltInTool.fromJson(source)));
      },
    );
  }
  test('registered tool definitions stay frozen after decoding', () {
    final list = ['n'];
    final tool = RunnableMessageTool<int>(
      definition: Tool(
        name: 'lookup',
        inputSchema: InputSchema(
          properties: const {
            'n': {'type': 'integer'},
          },
          required: list,
          extra: {'allOf': list},
        ),
        allowedCallers: const ['direct'],
        inputExamples: [_nested()],
      ),
      decode: (input) => input['n'] as int,
      run: (_, _) => MessageToolResult.text('ok'),
    );
    final snapshot = tool.definition;
    list.clear();
    expect(snapshot.inputSchema.required, ['n']);
    expect(
      () => snapshot.inputSchema.required!.clear(),
      throwsUnsupportedError,
    );
    expect(
      () => (snapshot.inputSchema.properties!['n'] as Map)['type'] = 'string',
      throwsUnsupportedError,
    );
    expect(
      () => (snapshot.inputSchema.extra!['allOf'] as List).clear(),
      throwsUnsupportedError,
    );
    expect(() => snapshot.allowedCallers!.clear(), throwsUnsupportedError);
    expect(() => snapshot.inputExamples!.clear(), throwsUnsupportedError);
    expect(
      () => (snapshot.inputExamples!.first['arguments'] as List).clear(),
      throwsUnsupportedError,
    );
    expect(snapshot.inputSchema.properties!['n'], {'type': 'integer'});
  });

  for (final type in ['advisor_tool_result', 'text', 'future_tool_call']) {
    test('$type preserves unknown nested payloads on replay', () {
      final values = ['marker'];
      final nested = {'type': 'unknown', 'metadata': values};
      final source = {
        'type': type,
        if (type == 'advisor_tool_result') ...{
          'content': nested,
          'tool_use_id': 'tool_1',
        } else if (type == 'text') ...{
          'text': 'hello',
          'citations': [nested],
        } else
          'input': nested,
      };
      final block = ContentBlock.fromJson(source);
      final replay = block.toInputBlock();
      final expected = _clone(source);
      values.clear();
      expect(block.toJson(), expected);
      expect(replay.toJson(), expected);
      expect(block.toString(), isNot(contains('marker')));
      expect(replay.toString(), isNot(contains('marker')));
    });
  }

  for (final type in [
    'agent.tool_use',
    'agent.mcp_tool_use',
    'agent.custom_tool_use',
    'agent.tool_result',
  ]) {
    test('$type snapshots nested event data', () {
      final nested = ['marker'];
      final source = {
        'id': 'evt_1',
        'name': 'tool',
        'type': type,
        'input': {'args': nested},
        'mcp_server_name': 'example',
        'processed_at': '2026-01-01T00:00:00Z',
        'content': [
          {'type': 'text', 'metadata': nested},
        ],
        'tool_use_id': 'id',
      };
      final event = SessionEvent.fromJson(source);
      final expected = _clone(event.toJson());
      expect(jsonEncode(expected), contains('marker'));
      nested.clear();
      expect(event.toJson(), expected);
      expect(event, SessionEvent.fromJson(expected));
      expect(event.toString(), isNot(contains('marker')));
    });
  }

  test(
    'schema, caller, fallback and result values survive source mutation',
    () {
      final values = ['marker'];
      final schema = CustomToolInputSchema.fromJson({
        'properties': {
          'x': {'enum': values},
        },
        'required': values,
        'future': values,
      });
      final fallback = FallbackConfigV2.fromJson({
        'model': 'x',
        'new': {'enum': values},
      });
      final result = ToolResultContent.fromJson({
        'type': 'future_result',
        'content': values,
      });
      final allowed = ['direct'];
      final tool = Tool.fromJson({
        'name': 'test',
        'input_schema': const {'type': 'object'},
        'allowed_callers': allowed,
      });
      final builtIn = BuiltInTool.fromJson({
        'type': 'bash_20250124',
        'allowed_callers': allowed,
      });
      values.clear();
      allowed.clear();
      expect(tool.allowedCallers, ['direct']);
      expect(builtIn.toJson()['allowed_callers'], ['direct']);
      expect(result.toJson()['content'], ['marker']);
      expect((schema.properties!['x'] as Map)['enum'], ['marker']);
      expect(schema.required, ['marker']);
      expect(schema.extra!['future'], ['marker']);
      expect((fallback.extra!['new'] as Map)['enum'], ['marker']);
      expect('$schema $fallback $result', isNot(contains('marker')));
    },
  );
  test('advisor and code execution detach their caller lists', () {
    final callers = ['direct'];
    final advisor = BuiltInTool.fromJson({
      'type': 'advisor_20260301',
      'model': 'claude-opus-5',
      'allowed_callers': callers,
    });
    final code = CodeExecutionTool.fromJson({
      'type': 'code_execution_20260521',
      'allowed_callers': callers,
    });
    callers.clear();
    expect(advisor.toJson()['allowed_callers'], ['direct']);
    expect(code.toJson()['allowed_callers'], ['direct']);
  });

  test('managed tool and message diagnostics summarize unknown content', () {
    final values = ['marker'];
    final nested = {'type': 'unknown', 'metadata': values};
    final models = [
      AgentTool.fromJson(nested),
      AgentToolParams.fromJson(nested),
      AgentToolConfig.fromJson(nested),
      AgentToolConfigParams.fromJson(nested),
      EventParams.fromJson({
        'type': 'user.message',
        'content': [nested],
      }),
      EventParams.fromJson({
        'type': 'system.message',
        'content': [nested],
      }),
    ];
    values.clear();
    for (final model in models) {
      expect(jsonEncode(model), contains('marker'));
      expect(model.toString(), isNot(contains('marker')));
    }
  });
}
