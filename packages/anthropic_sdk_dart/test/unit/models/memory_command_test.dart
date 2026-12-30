import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  const path = '/memories/marker';
  const cases = <Map<String, dynamic>>[
    {
      'command': 'view',
      'path': path,
      'view_range': [1, -1],
    },
    {'command': 'create', 'path': path, 'file_text': 'new'},
    {
      'command': 'insert',
      'path': path,
      'insert_line': 1,
      'insert_text': 'line',
    },
    {'command': 'str_replace', 'path': path, 'old_str': 'old', 'new_str': ''},
    {'command': 'delete', 'path': path},
    {'command': 'rename', 'old_path': path, 'new_path': 'next'},
    {
      'command': 'future',
      'extra': {
        'a': [1],
      },
    },
  ];
  for (final wire in cases) {
    test('decode and replay ${wire["command"]}', () {
      final block =
          ContentBlock.fromJson({
                'type': 'tool_use',
                'name': 'memory',
                'id': 'tool_1',
                'input': wire,
              })
              as ToolUseBlock;
      final command = MemoryCommand.fromJson(block.input);
      final replay = block.toInputBlock() as ToolUseInputBlock;
      final other = MemoryCommand.fromJson(replay.input);
      block.input.clear();
      expect(command, other);
      expect(command.hashCode, other.hashCode);
      expect(command.toJson(), wire);
      expect(command.command, wire['command']);
      expect(command.toString(), isNot(contains('marker')));
      final fields = switch (command) {
        MemoryViewCommand(:final path, :final viewRange) => {
          'path': path,
          'view_range': viewRange,
        },
        MemoryCreateCommand(:final path, :final fileText) => {
          'path': path,
          'file_text': fileText,
        },
        MemoryInsertCommand(
          :final path,
          :final insertLine,
          :final insertText,
        ) =>
          {'path': path, 'insert_line': insertLine, 'insert_text': insertText},
        MemoryReplaceCommand(:final path, :final oldString, :final newString) =>
          {'path': path, 'old_str': oldString, 'new_str': newString},
        MemoryDeleteCommand(:final path) => {'path': path},
        MemoryRenameCommand(:final oldPath, :final newPath) => {
          'old_path': oldPath,
          'new_path': newPath,
        },
        UnknownMemoryCommand() => {'extra': command.toJson()['extra']},
      };
      expect({'command': command.command, ...fields}, wire);
    });
  }
  test('view preserves new fields, snapshots ranges and accepts omission', () {
    final range = [1, 4];
    final wire = {
      'command': 'view',
      'path': path,
      'view_range': range,
      'new': range,
    };
    final command = MemoryCommand.fromJson(wire) as MemoryViewCommand;
    final expected = jsonEncode(wire);
    range.clear();
    expect(jsonEncode(command), expected);
    expect(() => command.viewRange!.clear(), throwsUnsupportedError);
    expect(
      () => (command.toJson()['new'] as List).clear(),
      throwsUnsupportedError,
    );
    final entire =
        MemoryCommand.fromJson(const {'command': 'view', 'path': path})
            as MemoryViewCommand;
    expect(entire.viewRange, isNull);
    expect(command, isNot(entire));
  });
  test('invalid known commands fail without printing input', () {
    for (final wire in <Map<String, dynamic>>[
      {},
      {'command': 42},
      for (final range in [
        null,
        [1],
        [1, 2, 3],
        [1, 'marker'],
      ])
        {'command': 'view', 'path': path, 'view_range': range},
      for (final line in [0, -1, '1']) {...cases[2], 'insert_line': line},
      for (final item in cases.take(6))
        {...item}..remove(item['command'] == 'rename' ? 'new_path' : 'path'),
    ]) {
      expect(
        () => MemoryCommand.fromJson(wire),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'diagnostic',
            isNot(contains('marker')),
          ),
        ),
      );
    }
  });
  for (final (type, name) in [
    ('bash_20241022', 'bash'),
    ('text_editor_20241022', 'str_replace_editor'),
  ]) {
    test('legacy $type requires its constant name', () {
      for (final wire in <Map<String, dynamic>>[
        {'type': type},
        for (final bad in [null, 1, 'other']) {'type': type, 'name': bad},
      ]) {
        expect(() => ToolDefinition.fromJson(wire), throwsFormatException);
        expect(() => BuiltInTool.fromJson(wire), throwsFormatException);
        final parse = type == 'bash_20241022'
            ? BashTool.fromJson
            : TextEditorTool20250124.fromJson;
        expect(() => parse(wire), throwsFormatException);
      }
    });
    test('legacy $type survives public tool dispatch', () {
      final wire = {
        'type': type,
        'name': name,
        'strict': true,
        'allowed_callers': ['direct'],
        'input_examples': [
          {'arg': 1},
        ],
      };
      final definition = ToolDefinition.fromJson(wire);
      expect(definition.toJson(), wire);
      expect(BuiltInTool.fromJson(wire), isA<BuiltInTool>());
      expect(definition, ToolDefinition.fromJson(definition.toJson()));
    });
  }
}
