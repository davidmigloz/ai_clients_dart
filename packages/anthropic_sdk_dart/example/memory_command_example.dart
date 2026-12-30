import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Decode a completed call to MemoryTool() offline, without opening files.
void main() {
  final call = ToolUseBlock.fromJson(const {
    'type': 'tool_use',
    'name': 'memory',
    'id': 'tool_1',
    'input': {
      'command': 'view',
      'path': '/memories/notes.txt',
      'view_range': [1, 10],
    },
  });
  // Only process a completed call to the memory tool you registered.
  if (call.name != 'memory' || call.toolsetName != null) return;
  final command = MemoryCommand.fromJson(call.input);
  // This demo recognizes one exact virtual path. It never uses model input
  // as a filesystem path or executes a write.
  if (command case MemoryViewCommand(
    path: '/memories/notes.txt',
    :final viewRange,
  )) {
    stdout.writeln('Requested line range: $viewRange');
  } else {
    stdout.writeln('Unsupported command or path');
  }
}
