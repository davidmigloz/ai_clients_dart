import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';

/// A completed input to the client-side `memory_20250818` tool.
///
/// Decode only after the tool-use block is complete. Decoding validates the
/// shape, not application permissions. Authorize paths and operations before
/// accessing storage. This class never performs I/O.
@immutable
sealed class MemoryCommand {
  MemoryCommand._(this.command, Map<String, dynamic> json)
    : _raw = deepUnmodifiableMap(json);

  /// Parses one memory tool input, preserving future commands and extra keys.
  factory MemoryCommand.fromJson(Map<String, dynamic> json) {
    final command = _text(json, 'command');
    return switch (command) {
      'view' => MemoryViewCommand._(json),
      'create' => MemoryCreateCommand._(json),
      'str_replace' => MemoryReplaceCommand._(json),
      'insert' => MemoryInsertCommand._(json),
      'delete' => MemoryDeleteCommand._(json),
      'rename' => MemoryRenameCommand._(json),
      _ => UnknownMemoryCommand._(command, json),
    };
  }

  /// Command discriminator supplied by Claude.
  final String command;
  final Map<String, dynamic> _raw;

  /// Returns the original input with unmodifiable nested values.
  Map<String, dynamic> toJson() => Map.of(_raw);

  @override
  bool operator ==(Object other) =>
      other is MemoryCommand &&
      runtimeType == other.runtimeType &&
      mapsDeepEqual(_raw, other._raw);

  @override
  int get hashCode => mapDeepHashCode(_raw);

  @override
  String toString() => 'MemoryCommand(${_raw.length} fields)';
}

String _text(Map<String, dynamic> json, String key) => switch (json[key]) {
  final String value => value,
  _ => throw FormatException('Expected memory command string field $key'),
};

/// View a directory or part of a file.
final class MemoryViewCommand extends MemoryCommand {
  MemoryViewCommand._(Map<String, dynamic> json)
    : path = _text(json, 'path'),
      viewRange = switch (json['view_range']) {
        null when !json.containsKey('view_range') => null,
        [final int first, final int last] => List<int>.unmodifiable([
          first,
          last,
        ]),
        _ => throw const FormatException(
          'Expected two integers for view_range',
        ),
      },
      super._('view', json);

  /// Path to inspect.
  final String path;

  /// Optional start and end line numbers.
  final List<int>? viewRange;
}

/// Create a file with initial text.
final class MemoryCreateCommand extends MemoryCommand {
  MemoryCreateCommand._(Map<String, dynamic> json)
    : path = _text(json, 'path'),
      fileText = _text(json, 'file_text'),
      super._('create', json);

  /// Path of the new file.
  final String path;

  /// Initial content.
  final String fileText;
}

/// Replace text in an existing file.
final class MemoryReplaceCommand extends MemoryCommand {
  MemoryReplaceCommand._(Map<String, dynamic> json)
    : path = _text(json, 'path'),
      oldString = _text(json, 'old_str'),
      newString = _text(json, 'new_str'),
      super._('str_replace', json);

  /// Path of the existing file.
  final String path;

  /// Text to find.
  final String oldString;

  /// Replacement text.
  final String newString;
}

/// Insert text in an existing file.
final class MemoryInsertCommand extends MemoryCommand {
  MemoryInsertCommand._(Map<String, dynamic> json)
    : path = _text(json, 'path'),
      insertText = _text(json, 'insert_text'),
      insertLine = switch (json['insert_line']) {
        final int line when line >= 1 => line,
        _ => throw const FormatException('Expected positive insert_line'),
      },
      super._('insert', json);

  /// Path of the existing file.
  final String path;

  /// One-based line number.
  final int insertLine;

  /// Text to insert.
  final String insertText;
}

/// Delete a file or directory.
final class MemoryDeleteCommand extends MemoryCommand {
  MemoryDeleteCommand._(Map<String, dynamic> json)
    : path = _text(json, 'path'),
      super._('delete', json);

  /// Path to delete.
  final String path;
}

/// Rename a file or directory.
final class MemoryRenameCommand extends MemoryCommand {
  MemoryRenameCommand._(Map<String, dynamic> json)
    : oldPath = _text(json, 'old_path'),
      newPath = _text(json, 'new_path'),
      super._('rename', json);

  /// Original path.
  final String oldPath;

  /// Destination path.
  final String newPath;
}

/// A future memory operation. Do not execute it automatically.
final class UnknownMemoryCommand extends MemoryCommand {
  UnknownMemoryCommand._(super.command, super.json) : super._();
}
