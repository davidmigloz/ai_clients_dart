import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../tools/tool_caller.dart';
import 'content_block.dart';

/// Unfinished output in the resumption beta. Never execute it or append it
/// to conversation history. Use the complete blocks and continuation token.
@immutable
final class IncompleteContentBlock {
  const IncompleteContentBlock._(this._raw);

  /// Parses one response-only block, preserving future variants verbatim.
  factory IncompleteContentBlock.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type is! String) {
      throw const FormatException('Expected incomplete block type');
    }
    void requireString(String key) {
      if (json[key] is! String) {
        throw FormatException('Invalid incomplete block field: $key');
      }
    }

    switch (type) {
      case 'incomplete_text':
        requireString('text');
        if (!json.containsKey('citations')) {
          throw const FormatException('Missing citations');
        }
      case 'incomplete_thinking':
        requireString('thinking');
      case 'incomplete_tool_use':
      case 'incomplete_mcp_tool_use':
      case 'incomplete_server_tool_use':
        requireString('tool_use_id');
        requireString('partial_json');
        requireString('name');
        if (type == 'incomplete_mcp_tool_use') requireString('server_name');
        if (type == 'incomplete_tool_use' &&
            (!json.containsKey('toolset_name') ||
                (json['toolset_name'] != null &&
                    json['toolset_name'] is! String))) {
          throw const FormatException('Invalid toolset name');
        }
    }
    final block = IncompleteContentBlock._(deepUnmodifiableMap(json));
    if (type == 'incomplete_text') block.citations;
    if (type == 'incomplete_tool_use' || type == 'incomplete_server_tool_use') {
      block.caller;
    }
    return block;
  }

  final Map<String, dynamic> _raw;

  /// Original wire discriminator.
  String get type => _raw['type'] as String;

  /// Text shown before the interruption.
  String? get text => _raw['text'] as String?;

  /// Partial thinking summary.
  String? get thinking => _raw['thinking'] as String?;

  /// Text citations, if supplied.
  List<Citation>? get citations => (_raw['citations'] as List?)
      ?.map((e) => Citation.fromJson(e as Map<String, dynamic>))
      .toList();

  /// Tool name.
  String? get name => _raw['name'] as String?;

  /// Identifier of an unfinished tool call.
  String? get toolUseId => _raw['tool_use_id'] as String?;

  /// Unparsed fragment, which may contain sensitive input.
  String? get partialJson => _raw['partial_json'] as String?;

  /// Toolset of a custom tool.
  String? get toolsetName => _raw['toolset_name'] as String?;

  /// MCP server name.
  String? get serverName => _raw['server_name'] as String?;

  /// Caller metadata for tool use.
  ToolCaller? get caller => _raw['caller'] == null
      ? null
      : ToolCaller.fromJson(_raw['caller'] as Map<String, dynamic>);

  /// Response JSON, including partial tool input.
  Map<String, dynamic> toJson() => Map.of(_raw);
  @override
  bool operator ==(Object other) =>
      other is IncompleteContentBlock && mapsDeepEqual(_raw, other._raw);
  @override
  int get hashCode => mapDeepHashCode(_raw);
}
