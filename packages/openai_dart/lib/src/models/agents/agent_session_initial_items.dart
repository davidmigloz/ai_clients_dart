part of 'agent_session_models.dart';

/// A message or historical function item submitted when creating a session.
sealed class AgentSessionInitialItem extends AgentJsonModel {
  const AgentSessionInitialItem();

  /// Parses a create-session item.
  factory AgentSessionInitialItem.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'function_call' => AgentSessionInitialFunctionCall.fromJson(json),
        'function_call_output' => AgentSessionInitialFunctionOutput.fromJson(
          json,
        ),
        _ => AgentSessionInitialMessage.fromJson(json),
      };
}

/// A detailed message used to initialize a session.
final class AgentSessionInitialMessage extends AgentSessionInitialItem {
  AgentSessionInitialMessage._(Map<String, dynamic> json)
    : _json = agentExtras(json, const [], 'AgentSessionInitialMessage') {
    validate();
  }

  /// Builds a user message with shorthand text.
  factory AgentSessionInitialMessage.userText(String text) =>
      AgentSessionInitialMessage._({'role': 'user', 'content': text});

  /// Builds a user message with structured content.
  factory AgentSessionInitialMessage.userParts(
    List<AgentSessionInputContent> parts,
  ) => AgentSessionInitialMessage._({
    'role': 'user',
    'content': parts.map((part) => part.toJson()).toList(),
  });

  /// Builds a developer message.
  factory AgentSessionInitialMessage.developer(String text) =>
      AgentSessionInitialMessage._({'role': 'developer', 'content': text});

  /// Builds an assistant message with optional phase metadata.
  factory AgentSessionInitialMessage.assistant(String text, {String? phase}) =>
      AgentSessionInitialMessage._({
        'role': 'assistant',
        'content': text,
        'phase': ?phase,
      });

  /// Reads a canonical message, including structured developer/assistant text.
  factory AgentSessionInitialMessage.fromJson(Map<String, dynamic> json) =>
      AgentSessionInitialMessage._(json);

  final Map<String, dynamic> _json;

  /// The message role.
  String get role => requireAgentString(_json['role'], 'Initial message role');

  /// The text in shorthand messages.
  String? get text => switch (_json['content']) {
    final String value => value,
    _ => null,
  };

  /// The assistant phase when present.
  String? get phase => _json['phase'] as String?;

  /// Converts a user message to the existing-session input contract.
  AgentSessionInputMessage toUserInput() {
    if (role != 'user') {
      throw const FormatException('Existing sessions accept only user input');
    }
    if (text case final String value) {
      return AgentSessionInputMessage(
        content: [AgentSessionInputContent.inputText(text: value)],
        hasType: _json.containsKey('type'),
      );
    }
    return AgentSessionInputMessage.fromJson(_json);
  }

  @override
  void validate() {
    requireClosedAgentJson(_json, [
      'role',
      'type',
      'content',
      if (role == 'assistant') 'phase',
    ], 'AgentSessionInitialMessage');
    validateAgentEnum(role, const [
      'user',
      'developer',
      'assistant',
    ], 'Initial message role');
    if (_json.containsKey('type')) {
      requireAgentTag(_json, 'type', 'message', 'AgentSessionInitialMessage');
    }
    final phase = optionalAgentValue(
      _json,
      'phase',
      'Initial message phase',
      requireAgentString,
      nullable: true,
    );
    if (phase != null) {
      validateAgentEnum(phase, const [
        'commentary',
        'final_answer',
      ], 'Initial message phase');
    }
    if (text case final String value) {
      validateAgentLength(value, 'Initial message text', min: 1, max: 1048576);
      return;
    }
    if (role == 'user') {
      AgentSessionInputMessage.fromJson(_json);
      return;
    }
    final parts = requireAgentList(_json['content'], 'Initial message parts');
    validateAgentCount(
      parts.length,
      'Initial message parts',
      min: 1,
      max: 16384,
    );
    String? contentType;
    for (final part in parts) {
      final json = requireAgentObject(part, 'Initial message part');
      requireClosedAgentJson(json, const [
        'type',
        'text',
      ], 'Initial message part');
      final type = requireAgentString(
        json['type'],
        'Initial message part type',
      );
      contentType ??= type;
      if (type != contentType ||
          (type != 'input_text' &&
              !(role == 'assistant' && type == 'output_text'))) {
        throw const FormatException('Unsupported initial message text part');
      }
      validateAgentLength(
        requireAgentString(json['text'], 'Initial message part text'),
        'Initial message part text',
        min: 1,
        max: 1048576,
      );
    }
  }

  @override
  Map<String, dynamic> toJson() => {..._json};
}

/// A historical function call used to initialize a session.
final class AgentSessionInitialFunctionCall extends AgentSessionInitialItem {
  /// Creates a call with the original ID, name and serialized arguments.
  AgentSessionInitialFunctionCall({
    required this.callId,
    required this.name,
    required this.arguments,
  }) {
    validate();
  }

  /// Parses a historical function call.
  factory AgentSessionInitialFunctionCall.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const [
      'type',
      'call_id',
      'name',
      'arguments',
    ], 'Initial function call');
    requireAgentTag(json, 'type', 'function_call', 'Initial function call');
    return AgentSessionInitialFunctionCall(
      callId: requireAgentString(json['call_id'], 'Initial function call ID'),
      name: requireAgentString(json['name'], 'Initial function name'),
      arguments: requireAgentString(
        json['arguments'],
        'Initial function arguments',
      ),
    );
  }

  /// ID used by a following result.
  final String callId;

  /// Function name.
  final String name;

  /// Original arguments as a string.
  final String arguments;

  @override
  void validate() {
    validateAgentLength(
      callId,
      'Initial function call ID',
      min: 1,
      max: 1048576,
    );
    validateAgentLength(name, 'Initial function name', min: 1, max: 1048576);
    validateAgentLength(
      arguments,
      'Initial function arguments',
      min: 0,
      max: 1048576,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'function_call',
    'call_id': callId,
    'name': name,
    'arguments': arguments,
  };
}

/// A historical result for a function call in the same initial input.
final class AgentSessionInitialFunctionOutput extends AgentSessionInitialItem {
  /// Creates a serialized result for [callId].
  AgentSessionInitialFunctionOutput({
    required this.callId,
    required this.output,
  }) {
    validate();
  }

  /// Parses a historical function result.
  factory AgentSessionInitialFunctionOutput.fromJson(
    Map<String, dynamic> json,
  ) {
    requireClosedAgentJson(json, const [
      'type',
      'call_id',
      'output',
    ], 'Initial function result');
    requireAgentTag(
      json,
      'type',
      'function_call_output',
      'Initial function result',
    );
    return AgentSessionInitialFunctionOutput(
      callId: requireAgentString(
        json['call_id'],
        'Initial function result call ID',
      ),
      output: requireAgentString(
        json['output'],
        'Initial function result output',
      ),
    );
  }

  /// ID of the preceding call.
  final String callId;

  /// Original serialized result.
  final String output;

  @override
  void validate() {
    validateAgentLength(
      callId,
      'Initial function result call ID',
      min: 1,
      max: 1048576,
    );
    validateAgentLength(
      output,
      'Initial function result output',
      min: 0,
      max: 1048576,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'function_call_output',
    'call_id': callId,
    'output': output,
  };
}

/// A detailed initial history, including developer/assistant and function items.
final class AgentSessionInitialInputHistory extends AgentSessionInitialInput {
  AgentSessionInitialInputHistory._(List<AgentSessionInitialItem> items)
    : items = List.unmodifiable(items) {
    validate();
  }

  /// Initial items in submission order.
  final List<AgentSessionInitialItem> items;

  @override
  void validate() {
    validateAgentCount(items.length, 'Initial history', min: 0, max: 16384);
    final calls = <String>{};
    for (final item in items) {
      item.validate();
      if (item case AgentSessionInitialFunctionCall(:final callId)) {
        calls.add(callId);
      }
      if (item case AgentSessionInitialFunctionOutput(
        :final callId,
      ) when !calls.contains(callId)) {
        throw const FormatException(
          'Initial function result requires a preceding matching call',
        );
      }
    }
  }

  @override
  List<Object> toJson() => items.map((item) => item.toJson()).toList();
}
