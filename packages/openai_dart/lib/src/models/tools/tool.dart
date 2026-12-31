import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// A tool available for the model to call.
///
/// Use [Tool.function] for JSON arguments or [Tool.custom] for raw text.
///
/// ## Example
///
/// ```dart
/// final tool = Tool.function(
///   name: 'get_weather',
///   description: 'Get the current weather for a location',
///   parameters: {
///     'type': 'object',
///     'properties': {
///       'location': {
///         'type': 'string',
///         'description': 'The city and state, e.g. San Francisco, CA',
///       },
///       'unit': {
///         'type': 'string',
///         'enum': ['celsius', 'fahrenheit'],
///       },
///     },
///     'required': ['location'],
///   },
/// );
/// ```
@immutable
class Tool {
  /// Creates a [Tool].
  const Tool({required this.type, required FunctionDefinition this._function})
    : custom = null;

  /// Creates a Chat custom tool accepting free-form text or a grammar.
  const Tool.custom({required ChatCustomToolDefinition definition})
    : type = 'custom',
      custom = definition,
      _function = null;

  /// Creates a function tool.
  factory Tool.function({
    required String name,
    String? description,
    Map<String, dynamic>? parameters,
    bool strict = false,
  }) {
    return Tool(
      type: 'function',
      function: FunctionDefinition(
        name: name,
        description: description,
        parameters: parameters,
        strict: strict,
      ),
    );
  }

  /// Creates a [Tool] from JSON.
  factory Tool.fromJson(Map<String, dynamic> json) {
    if (json['type'] == 'custom') {
      if (json['custom'] case final Map<String, dynamic> custom) {
        return Tool.custom(
          definition: ChatCustomToolDefinition.fromJson(custom),
        );
      }
      throw const FormatException('Missing Chat custom tool definition');
    }
    return Tool(
      type: json['type'] as String,
      function: FunctionDefinition.fromJson(
        json['function'] as Map<String, dynamic>,
      ),
    );
  }

  /// The type of the tool, normally function or custom.
  final String type;

  final FunctionDefinition? _function;

  /// The function definition. Check [custom] first for free-form tools.
  FunctionDefinition get function =>
      _function ?? (throw StateError('Custom tool has no function'));

  /// Free-form tool definition, absent on function tools.
  final ChatCustomToolDefinition? custom;

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if (type == 'custom' && custom == null) {
      throw const FormatException('The custom tag requires a custom payload');
    }
    return {
      'type': type,
      if (custom case final value?)
        'custom': value.toJson()
      else
        'function': function.toJson(),
    };
  }

  /// Creates a copy with the given fields replaced.
  Tool copyWith({
    String? type,
    FunctionDefinition? function,
    ChatCustomToolDefinition? custom,
  }) {
    if (custom != null && function != null) {
      throw ArgumentError('Choose one Chat tool variant');
    }
    final definition = custom ?? (function == null ? this.custom : null);
    if (definition != null) {
      if (type != null && type != 'custom') {
        throw ArgumentError('Expected custom type');
      }
      return Tool.custom(definition: definition);
    }
    if (type == 'custom') throw ArgumentError('Missing custom definition');
    return Tool(
      type: type ?? (this.custom == null ? this.type : 'function'),
      function: function ?? this.function,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tool &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          _function == other._function &&
          custom == other.custom;

  @override
  int get hashCode => Object.hash(type, _function, custom);

  @override
  String toString() => 'Tool(type: $type, definition: ${custom ?? _function})';
}

/// Chat-specific free-form tool. A grammar nests syntax and definition
/// inside format. A null format leaves the provider default intact.
@immutable
final class ChatCustomToolDefinition {
  /// Creates a custom tool. Set [format] to text, grammar or null.
  const ChatCustomToolDefinition({
    required this.name,
    this.description,
    this.format,
    this.grammar,
  });

  /// Parses the nested Chat shape.
  factory ChatCustomToolDefinition.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final format = json['format'];
    if (name is! String ||
        (json['description'] != null && json['description'] is! String)) {
      throw const FormatException('Invalid Chat custom tool');
    }
    final description = json['description'] as String?;
    return (switch (format) {
      null => ChatCustomToolDefinition(name: name, description: description),
      {'type': 'text'} when format.length == 1 => ChatCustomToolDefinition(
        name: name,
        description: description,
        format: 'text',
      ),
      {
        'type': 'grammar',
        'grammar': {
          'syntax': final String syntax,
          'definition': final String definition,
        },
      }
          when format.length == 2 =>
        ChatCustomToolDefinition(
          name: name,
          description: description,
          format: 'grammar',
          grammar: (syntax: syntax, definition: definition),
        ),
      _ => throw const FormatException('Invalid Chat custom tool format'),
    }).._validate();
  }

  /// The name used by tool selection and returned calls.
  final String name;

  /// Optional description of the tool.
  final String? description;

  /// The format tag, text or grammar.
  final String? format;

  /// Grammar in lark or regex syntax.
  final ({String syntax, String definition})? grammar;

  void _validate() {
    if (format == 'grammar'
        ? !const {'regex', 'lark'}.contains(grammar?.syntax)
        : grammar != null || (format != null && format != 'text')) {
      throw const FormatException('Invalid Chat custom tool grammar');
    }
  }

  /// Encodes the nested Chat format.
  Map<String, dynamic> toJson() {
    _validate();
    return {
      'name': name,
      'description': ?description,
      if (format != null)
        'format': {
          'type': format,
          if (grammar case final g?)
            'grammar': {'syntax': g.syntax, 'definition': g.definition},
        },
    };
  }

  @override
  bool operator ==(Object other) =>
      other is ChatCustomToolDefinition &&
      other.name == name &&
      other.description == description &&
      other.format == format &&
      other.grammar == grammar;
  @override
  int get hashCode => Object.hash(name, description, format, grammar);
  @override
  String toString() => 'ChatCustomToolDefinition(format: $format)';
}

/// A function definition for a tool.
@immutable
class FunctionDefinition {
  /// Creates a [FunctionDefinition].
  const FunctionDefinition({
    required this.name,
    this.description,
    this.parameters,
    this.strict = false,
  });

  /// Creates a [FunctionDefinition] from JSON.
  factory FunctionDefinition.fromJson(Map<String, dynamic> json) {
    return FunctionDefinition(
      name: json['name'] as String,
      description: json['description'] as String?,
      parameters: json['parameters'] as Map<String, dynamic>?,
      strict: json['strict'] as bool? ?? false,
    );
  }

  /// The name of the function.
  ///
  /// Must be a-z, A-Z, 0-9, underscores, or dashes. Max 64 characters.
  final String name;

  /// A description of what the function does.
  ///
  /// Used by the model to decide when to call the function.
  final String? description;

  /// The parameters the function accepts, as a JSON Schema object.
  ///
  /// If omitted, the function takes no parameters.
  final Map<String, dynamic>? parameters;

  /// Whether to enable strict schema adherence.
  ///
  /// When true, the model will be constrained to only generate
  /// function calls that match the schema exactly.
  final bool strict;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'name': name,
    if (description != null) 'description': description,
    if (parameters != null) 'parameters': parameters,
    if (strict) 'strict': strict,
  };

  /// Creates a copy with the given fields replaced.
  FunctionDefinition copyWith({
    String? name,
    Object? description = unsetCopyWithValue,
    Object? parameters = unsetCopyWithValue,
    bool? strict,
  }) {
    return FunctionDefinition(
      name: name ?? this.name,
      description: description == unsetCopyWithValue
          ? this.description
          : description as String?,
      parameters: parameters == unsetCopyWithValue
          ? this.parameters
          : parameters as Map<String, dynamic>?,
      strict: strict ?? this.strict,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FunctionDefinition &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          description == other.description &&
          mapsDeepEqual(parameters, other.parameters) &&
          strict == other.strict;

  @override
  int get hashCode =>
      Object.hash(name, description, mapDeepHashCode(parameters), strict);

  @override
  String toString() =>
      'FunctionDefinition(name: $name, description: [${description?.length ?? 0} chars], '
      'parameters: [${parameters?.length ?? 0} keys], strict: $strict)';
}
