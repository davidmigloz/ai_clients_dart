import 'package:meta/meta.dart';

import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';

/// Tool choice mode for allowed tools.
enum ToolChoiceMode {
  /// No tool should be called.
  none('none'),

  /// Model automatically decides whether to call tools.
  auto('auto'),

  /// Model must call at least one tool.
  required('required');

  /// The JSON value for this mode.
  final String value;

  const ToolChoiceMode(this.value);

  /// Creates a [ToolChoiceMode] from a JSON value.
  factory ToolChoiceMode.fromJson(String json) {
    return ToolChoiceMode.values.firstWhere(
      (e) => e.value == json,
      orElse: () => throw FormatException('Unknown ToolChoiceMode: $json'),
    );
  }

  /// Converts to JSON value.
  String toJson() => value;
}

/// A specific tool that can be selected.
sealed class SpecificToolChoice {
  /// Creates a [SpecificToolChoice].
  const SpecificToolChoice();

  /// Creates a [SpecificToolChoice] from JSON.
  factory SpecificToolChoice.fromJson(Map<String, dynamic> json) {
    // Allowed entries are open objects. Preserve extension keys instead
    // of projecting them onto a narrower named choice.
    if (json['type'] == 'function' &&
        json.length == 2 &&
        json['name'] is String) {
      return SpecificFunctionChoice.fromJson(json);
    }
    if (json['type'] == 'mcp' &&
        json['server_label'] is String &&
        (json['name'] == null || json['name'] is String) &&
        json.keys.every(const {'type', 'server_label', 'name'}.contains)) {
      return ResponseToolChoiceMcp.fromJson(json);
    }
    if (json.length == 1 && _hostedTypes.contains(json['type'])) {
      return ResponseToolChoiceHosted.fromJson(json);
    }
    return SpecificToolDefinition.fromJson(json);
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// A specific function that can be selected.
@immutable
class SpecificFunctionChoice extends SpecificToolChoice {
  /// The name of the function.
  final String name;

  /// Creates a [SpecificFunctionChoice].
  const SpecificFunctionChoice({required this.name});

  /// Creates a [SpecificFunctionChoice] from JSON.
  factory SpecificFunctionChoice.fromJson(Map<String, dynamic> json) {
    return SpecificFunctionChoice(name: json['name'] as String);
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'function', 'name': name};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpecificFunctionChoice &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'SpecificFunctionChoice(name: $name)';
}

/// Tool choice specification.
///
/// Controls how the model selects which tools to use.
/// Variants are [ResponseToolChoiceNone], [ResponseToolChoiceAuto],
/// [ResponseToolChoiceRequired], [ResponseToolChoiceFunction],
/// [ResponseToolChoiceCustom], [ResponseToolChoiceMcp], [ResponseToolChoiceHosted],
/// [ResponseToolChoiceAllowedTools], [ResponseToolChoiceWebSearch],
/// [ResponseToolChoiceApplyPatch], [ResponseToolChoiceShell], and [ResponseToolChoiceProgrammatic]. Web search
/// selects GA or an explicit preview.
sealed class ResponseToolChoice {
  /// Creates a [ResponseToolChoice].
  const ResponseToolChoice();

  /// Creates a [ResponseToolChoice] from JSON.
  factory ResponseToolChoice.fromJson(Object json) {
    if (json is String) {
      return switch (json) {
        'none' => const ResponseToolChoiceNone(),
        'auto' => const ResponseToolChoiceAuto(),
        'required' => const ResponseToolChoiceRequired(),
        _ => throw FormatException('Unknown ResponseToolChoice string: $json'),
      };
    }

    if (json is Map<String, dynamic>) {
      final type = requireJsonString(json['type'], 'ResponseToolChoice.type');
      return switch (type) {
        'function' => ResponseToolChoiceFunction.fromJson(json),
        'mcp' => ResponseToolChoiceMcp.fromJson(json),
        _ when _hostedTypes.contains(type) => ResponseToolChoiceHosted.fromJson(
          json,
        ),
        'custom' => ResponseToolChoiceCustom.fromJson(json),
        'allowed_tools' => ResponseToolChoiceAllowedTools.fromJson(json),
        'apply_patch' => ResponseToolChoiceApplyPatch.fromJson(json),
        'shell' => ResponseToolChoiceShell.fromJson(json),
        'web_search' ||
        'web_search_preview' ||
        'web_search_preview_2025_03_11' => ResponseToolChoiceWebSearch.fromJson(
          json,
        ),
        'programmatic_tool_calling' => ResponseToolChoiceProgrammatic.fromJson(
          json,
        ),
        _ => throw FormatException('Unknown ResponseToolChoice type: $type'),
      };
    }

    throw FormatException('Invalid ResponseToolChoice format: $json');
  }

  /// Creates a "none" choice - no tools should be called.
  static const ResponseToolChoiceNone none = ResponseToolChoiceNone();

  /// Creates an "auto" choice - model decides whether to call tools.
  static const ResponseToolChoiceAuto auto = ResponseToolChoiceAuto();

  /// Creates a "required" choice - model must call at least one tool.
  static const ResponseToolChoiceRequired required =
      ResponseToolChoiceRequired();

  /// Creates a function choice - model must call the specified function.
  static ResponseToolChoiceFunction function({required String name}) =>
      ResponseToolChoiceFunction(name: name);

  /// Forces the model to call the named custom tool.
  static ResponseToolChoiceCustom custom({required String name}) =>
      ResponseToolChoiceCustom(name: name);

  /// Selects an MCP server, optionally restricting the call to one tool.
  static ResponseToolChoiceMcp mcp({
    required String serverLabel,
    String? name,
  }) => ResponseToolChoiceMcp(serverLabel: serverLabel, name: name);

  /// Selects a hosted tool other than web search.
  static ResponseToolChoiceHosted hosted(String type) =>
      ResponseToolChoiceHosted(type: type);

  /// Selects GA web search, or an explicitly requested preview type.
  static ResponseToolChoiceWebSearch webSearch({String type = 'web_search'}) =>
      ResponseToolChoiceWebSearch(type: type);

  /// Requires the patch tool.
  static ResponseToolChoiceApplyPatch applyPatch() =>
      const ResponseToolChoiceApplyPatch();

  /// Forces a shell tool call when a tool call is required.
  static ResponseToolChoiceShell shell() => const ResponseToolChoiceShell();

  /// Converts to JSON.
  Object toJson();
}

/// Selects the apply_patch tool, following the canonical specific-apply_patch choice.
@immutable
class ResponseToolChoiceApplyPatch extends ResponseToolChoice {
  /// Creates a apply_patch choice.
  const ResponseToolChoiceApplyPatch();

  /// Creates a apply_patch choice from JSON.
  factory ResponseToolChoiceApplyPatch.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(
      json['type'],
      'ResponseToolChoiceApplyPatch.type',
    );
    if (type != 'apply_patch') {
      throw const FormatException(
        'ResponseToolChoiceApplyPatch.type: expected apply_patch',
      );
    }
    return const ResponseToolChoiceApplyPatch();
  }

  /// The fixed tool discriminator.
  String get type => 'apply_patch';

  /// Creates an identical apply_patch choice.
  ResponseToolChoiceApplyPatch copyWith() =>
      const ResponseToolChoiceApplyPatch();

  @override
  Map<String, dynamic> toJson() => {'type': type};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceApplyPatch &&
          runtimeType == other.runtimeType &&
          type == other.type;

  @override
  int get hashCode => Object.hash(runtimeType, type);

  @override
  String toString() => 'ResponseToolChoiceApplyPatch(type: $type)';
}

/// Selects the shell tool, following the canonical specific-shell choice.
@immutable
class ResponseToolChoiceShell extends ResponseToolChoice {
  /// Creates a shell choice.
  const ResponseToolChoiceShell();

  /// Creates a shell choice from JSON.
  factory ResponseToolChoiceShell.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(
      json['type'],
      'ResponseToolChoiceShell.type',
    );
    if (type != 'shell') {
      throw const FormatException(
        'ResponseToolChoiceShell.type: expected shell',
      );
    }
    return const ResponseToolChoiceShell();
  }

  /// The fixed tool discriminator.
  String get type => 'shell';

  /// Creates an identical shell choice.
  ResponseToolChoiceShell copyWith() => const ResponseToolChoiceShell();

  @override
  Map<String, dynamic> toJson() => {'type': type};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceShell &&
          runtimeType == other.runtimeType &&
          type == other.type;

  @override
  int get hashCode => Object.hash(runtimeType, type);

  @override
  String toString() => 'ResponseToolChoiceShell(type: $type)';
}

/// Selects hosted web search, preserving explicit preview choices.
///
/// The GA choice follows the official web-search guide, which leads the
/// canonical hosted-tool choice enum. Preview choices retain their wire values.
@immutable
class ResponseToolChoiceWebSearch extends ResponseToolChoice {
  /// The chosen type: `web_search`, `web_search_preview`, or
  /// `web_search_preview_2025_03_11`.
  final String type;

  /// Creates a web search choice.
  const ResponseToolChoiceWebSearch({this.type = 'web_search'});

  /// Creates a web search choice from JSON.
  factory ResponseToolChoiceWebSearch.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(
      json['type'],
      'ResponseToolChoiceWebSearch.type',
    );
    if (!_isWebSearchChoice(type)) {
      throw const FormatException(
        'ResponseToolChoiceWebSearch.type: unsupported web search choice',
      );
    }
    return ResponseToolChoiceWebSearch(type: type);
  }

  @override
  Object toJson() {
    if (!_isWebSearchChoice(type)) {
      throw ArgumentError.value(type, 'type', 'Unsupported web search choice');
    }
    return {'type': type};
  }

  /// Copies the selected type.
  ResponseToolChoiceWebSearch copyWith({String? type}) =>
      ResponseToolChoiceWebSearch(type: type ?? this.type);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceWebSearch &&
          runtimeType == other.runtimeType &&
          type == other.type;

  @override
  int get hashCode => type.hashCode;

  @override
  String toString() => 'ResponseToolChoiceWebSearch(type: $type)';
}

bool _isWebSearchChoice(String type) => const {
  'web_search',
  'web_search_preview',
  'web_search_preview_2025_03_11',
}.contains(type);

/// No tool should be called.
@immutable
class ResponseToolChoiceNone extends ResponseToolChoice {
  /// Creates a [ResponseToolChoiceNone].
  const ResponseToolChoiceNone();

  @override
  Object toJson() => 'none';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceNone && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ResponseToolChoiceNone()';
}

/// Model automatically decides whether to call tools.
@immutable
class ResponseToolChoiceAuto extends ResponseToolChoice {
  /// Creates a [ResponseToolChoiceAuto].
  const ResponseToolChoiceAuto();

  @override
  Object toJson() => 'auto';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceAuto && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ResponseToolChoiceAuto()';
}

/// Model must call at least one tool.
@immutable
class ResponseToolChoiceRequired extends ResponseToolChoice {
  /// Creates a [ResponseToolChoiceRequired].
  const ResponseToolChoiceRequired();

  @override
  Object toJson() => 'required';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceRequired && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ResponseToolChoiceRequired()';
}

/// Model must call the specified function.
@immutable
class ResponseToolChoiceFunction extends ResponseToolChoice {
  /// The name of the function to call.
  final String name;

  /// Creates a [ResponseToolChoiceFunction].
  const ResponseToolChoiceFunction({required this.name});

  /// Creates a [ResponseToolChoiceFunction] from JSON.
  factory ResponseToolChoiceFunction.fromJson(Map<String, dynamic> json) {
    return ResponseToolChoiceFunction(name: json['name'] as String);
  }

  @override
  Object toJson() => {'type': 'function', 'name': name};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceFunction &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'ResponseToolChoiceFunction(name: $name)';
}

/// Model must call the specified custom tool.
@immutable
class ResponseToolChoiceCustom extends ResponseToolChoice {
  /// The name of the custom tool to call.
  final String name;

  /// The fixed custom tool discriminator.
  String get type => 'custom';

  /// Creates a [ResponseToolChoiceCustom].
  const ResponseToolChoiceCustom({required this.name});

  /// Creates a [ResponseToolChoiceCustom] from JSON.
  factory ResponseToolChoiceCustom.fromJson(Map<String, dynamic> json) {
    requireJsonType(json, 'custom', 'ResponseToolChoiceCustom');
    return ResponseToolChoiceCustom(
      name: requireJsonString(json['name'], 'ResponseToolChoiceCustom.name'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {'type': type, 'name': name};

  /// Creates a copy with an optionally replaced name.
  ResponseToolChoiceCustom copyWith({String? name}) =>
      ResponseToolChoiceCustom(name: name ?? this.name);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceCustom &&
          runtimeType == other.runtimeType &&
          name == other.name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'ResponseToolChoiceCustom(name: $name)';
}

/// Model can only call the specified tools.
///
/// Supply an auto or required mode with the list of allowed tools.
@immutable
class ResponseToolChoiceAllowedTools extends ResponseToolChoice {
  /// The list of allowed tools.
  final List<SpecificToolChoice> tools;

  /// The tool choice mode.
  final ToolChoiceMode? mode;

  /// Creates a [ResponseToolChoiceAllowedTools].
  const ResponseToolChoiceAllowedTools({required this.tools, this.mode});

  /// Creates a [ResponseToolChoiceAllowedTools] from JSON.
  factory ResponseToolChoiceAllowedTools.fromJson(Map<String, dynamic> json) {
    requireJsonType(json, 'allowed_tools', 'ResponseToolChoiceAllowedTools');
    final tools = json['tools'];
    if (tools is! List) {
      throw const FormatException('Expected an allowed tool list');
    }
    return ResponseToolChoiceAllowedTools(
      tools: List.unmodifiable(
        tools.map(
          (e) =>
              SpecificToolChoice.fromJson(requireJsonObject(e, 'allowed tool')),
        ),
      ),
      mode: switch (json['mode']) {
        'auto' => ToolChoiceMode.auto,
        'required' => ToolChoiceMode.required,
        _ => throw const FormatException(
          'Expected auto or required for allowed tools',
        ),
      },
    );
  }

  @override
  Object toJson() {
    if (mode != ToolChoiceMode.auto && mode != ToolChoiceMode.required) {
      throw ArgumentError('Expected auto or required for allowed tools');
    }
    return {
      'type': 'allowed_tools',
      'tools': tools.map((e) => e.toJson()).toList(),
      'mode': mode!.toJson(),
    };
  }

  /// Copies the allowed list or its mode.
  ResponseToolChoiceAllowedTools copyWith({
    List<SpecificToolChoice>? tools,
    ToolChoiceMode? mode,
  }) => ResponseToolChoiceAllowedTools(
    tools: tools ?? this.tools,
    mode: mode ?? this.mode,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseToolChoiceAllowedTools &&
          runtimeType == other.runtimeType &&
          listsEqual(tools, other.tools) &&
          mode == other.mode;

  @override
  int get hashCode => Object.hash(Object.hashAll(tools), mode);

  @override
  String toString() =>
      'ResponseToolChoiceAllowedTools(tools: $tools, mode: $mode)';
}

/// The model must call the programmatic tool calling tool.
@immutable
class ResponseToolChoiceProgrammatic extends ResponseToolChoice {
  /// Creates a [ResponseToolChoiceProgrammatic].
  const ResponseToolChoiceProgrammatic();

  /// Creates a [ResponseToolChoiceProgrammatic] from JSON.
  factory ResponseToolChoiceProgrammatic.fromJson(Map<String, dynamic> json) {
    if ((json['type'] as String?) != 'programmatic_tool_calling') {
      throw const FormatException(
        'Invalid type for ResponseToolChoiceProgrammatic',
      );
    }
    return const ResponseToolChoiceProgrammatic();
  }

  @override
  Object toJson() => const {'type': 'programmatic_tool_calling'};

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ResponseToolChoiceProgrammatic;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ResponseToolChoiceProgrammatic()';
}

/// A complete allowed-tool definition, including provider-specific keys.
@immutable
final class SpecificToolDefinition extends SpecificToolChoice {
  /// Owns the complete, finite JSON object.
  SpecificToolDefinition.fromJson(Map<String, dynamic> json)
    : _definition = freezeFiniteJsonObject(json, 'SpecificToolDefinition');

  final Map<String, dynamic> _definition;
  @override
  Map<String, dynamic> toJson() => {..._definition};

  @override
  bool operator ==(Object other) =>
      other is SpecificToolDefinition &&
      mapsDeepEqual(_definition, other._definition);

  @override
  int get hashCode => mapDeepHashCode(_definition);

  @override
  String toString() => 'SpecificToolDefinition([REDACTED])';
}

/// Requires a call to a remote MCP server or one of its named tools.
@immutable
final class ResponseToolChoiceMcp extends ResponseToolChoice
    implements SpecificToolChoice {
  /// Selects the configured MCP server.
  const ResponseToolChoiceMcp({required this.serverLabel, this.name})
    : _explicitNull = false;
  const ResponseToolChoiceMcp._(
    this.serverLabel,
    this.name,
    this._explicitNull,
  );

  /// The server label from the MCP configuration.
  final String serverLabel;

  /// Optional tool to call.
  final String? name;
  final bool _explicitNull;

  /// The fixed tool type.
  String get type => 'mcp';

  /// Parses the selector, preserving an explicit null name.
  factory ResponseToolChoiceMcp.fromJson(Map<String, dynamic> json) {
    requireJsonType(json, 'mcp', 'ResponseToolChoiceMcp');
    final name = optionalJsonString(
      json,
      'name',
      'ResponseToolChoiceMcp',
      nullable: true,
    );
    return ResponseToolChoiceMcp._(
      requireJsonString(
        json['server_label'],
        'ResponseToolChoiceMcp.server_label',
      ),
      name,
      name == null && json.containsKey('name'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'server_label': serverLabel,
    if (name != null || _explicitNull) 'name': name,
  };

  /// Copies the selection. Pass null to omit the name.
  ResponseToolChoiceMcp copyWith({
    String? serverLabel,
    Object? name = unsetCopyWithValue,
  }) => ResponseToolChoiceMcp._(
    serverLabel ?? this.serverLabel,
    identical(name, unsetCopyWithValue) ? this.name : name as String?,
    identical(name, unsetCopyWithValue) && _explicitNull,
  );

  @override
  bool operator ==(Object other) =>
      other is ResponseToolChoiceMcp &&
      serverLabel == other.serverLabel &&
      name == other.name &&
      _explicitNull == other._explicitNull;

  @override
  int get hashCode => Object.hash(serverLabel, name, _explicitNull);

  @override
  String toString() => 'ResponseToolChoiceMcp([REDACTED])';
}

const _hostedTypes = {
  'file_search',
  'computer',
  'computer_use_preview',
  'computer_use',
  'image_generation',
  'code_interpreter',
};

/// A hosted tool selected by type. Web search uses [ResponseToolChoiceWebSearch].
@immutable
final class ResponseToolChoiceHosted extends ResponseToolChoice
    implements SpecificToolChoice {
  /// Selects a supported hosted tool by wire name.
  const ResponseToolChoiceHosted({required this.type});

  /// One of `file_search`, `computer`, `computer_use`, `computer_use_preview`,
  /// `image_generation` or `code_interpreter`.
  final String type;

  /// Parses a hosted tool choice.
  factory ResponseToolChoiceHosted.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(
      json['type'],
      'ResponseToolChoiceHosted.type',
    );
    if (!_hostedTypes.contains(type)) {
      throw const FormatException('Unsupported hosted tool choice');
    }
    return ResponseToolChoiceHosted(type: type);
  }

  @override
  Map<String, dynamic> toJson() {
    if (!_hostedTypes.contains(type)) {
      throw ArgumentError('Unsupported hosted tool choice');
    }
    return {'type': type};
  }

  /// Copies this choice with an optional replacement.
  ResponseToolChoiceHosted copyWith({String? type}) =>
      ResponseToolChoiceHosted(type: type ?? this.type);

  @override
  bool operator ==(Object other) =>
      other is ResponseToolChoiceHosted && type == other.type;

  @override
  int get hashCode => type.hashCode;

  @override
  String toString() =>
      'ResponseToolChoiceHosted(type: ${_hostedTypes.contains(type) ? type : "invalid"})';
}
