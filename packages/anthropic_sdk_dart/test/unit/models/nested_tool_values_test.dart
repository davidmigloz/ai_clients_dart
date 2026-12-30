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
}
