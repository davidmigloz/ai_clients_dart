part of 'agent_session_models.dart';

/// Enables an Agent to use a project-owned history store.
final class AgentSessionHistoryTool extends AgentSessionTool {
  /// Selects an existing store or lets the API choose one.
  const AgentSessionHistoryTool({this.storeId, this.sendNullStoreId = false});

  /// Existing store ID, when supplied.
  final String? storeId;

  /// Include an explicit null store ID when [storeId] is absent.
  final bool sendNullStoreId;

  @override
  String get type => 'history';

  /// Parses the closed writable tool variant.
  factory AgentSessionHistoryTool.fromJson(Map<String, dynamic> json) {
    const context = 'AgentSessionHistoryTool';
    requireAgentTag(json, 'type', 'history', context);
    requireClosedAgentJson(json, ['type', 'store_id'], context);
    return AgentSessionHistoryTool(
      storeId: json['store_id'] == null
          ? null
          : requireAgentString(json['store_id'], '$context.store_id'),
      sendNullStoreId: json.containsKey('store_id') && json['store_id'] == null,
    )..validate();
  }

  @override
  void validate() {
    if (storeId case final value?) {
      validateAgentLength(value, 'Agent tool.store_id', max: 1048576);
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    if (storeId != null || sendNullStoreId) 'store_id': storeId,
  };
}

/// The effective history tool configuration returned by the API.
final class AgentSessionHistoryToolResource extends AgentSessionToolResource {
  /// Creates the resolved tool configuration.
  const AgentSessionHistoryToolResource({required this.storeId});

  /// Effective allocated or selected store ID.
  final String? storeId;

  @override
  String get type => 'history';

  /// Reads the required nullable configuration fields.
  factory AgentSessionHistoryToolResource.fromJson(Map<String, dynamic> json) {
    const context = 'AgentSessionHistoryToolResource';
    requireAgentTag(json, 'type', 'history', context);
    if (!json.containsKey('store_id')) {
      throw const FormatException('$context: missing required tool field');
    }
    return AgentSessionHistoryToolResource(
      storeId: json['store_id'] == null
          ? null
          : requireAgentString(json['store_id'], '$context.store_id'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {'type': type, 'store_id': storeId};
}

/// Enables an Agent to use a project-owned memory store.
final class AgentSessionMemoryTool extends AgentSessionTool {
  /// Selects an existing store or lets the API choose one.
  const AgentSessionMemoryTool({
    this.storeId,
    this.sendNullStoreId = false,
    this.instructions,
    this.sendNullInstructions = false,
  });

  /// Existing store ID, when supplied.
  final String? storeId;

  /// Include an explicit null store ID when [storeId] is absent.
  final bool sendNullStoreId;

  /// Additional instructions for memory use.
  final String? instructions;

  /// Include an explicit null instruction when absent.
  final bool sendNullInstructions;

  @override
  String get type => 'memory';

  /// Parses the closed writable tool variant.
  factory AgentSessionMemoryTool.fromJson(Map<String, dynamic> json) {
    const context = 'AgentSessionMemoryTool';
    requireAgentTag(json, 'type', 'memory', context);
    requireClosedAgentJson(json, ['type', 'store_id', 'instructions'], context);
    return AgentSessionMemoryTool(
      storeId: json['store_id'] == null
          ? null
          : requireAgentString(json['store_id'], '$context.store_id'),
      sendNullStoreId: json.containsKey('store_id') && json['store_id'] == null,
      instructions: json['instructions'] == null
          ? null
          : requireAgentString(json['instructions'], '$context.instructions'),
      sendNullInstructions:
          json.containsKey('instructions') && json['instructions'] == null,
    )..validate();
  }

  @override
  void validate() {
    if (storeId case final value?) {
      validateAgentLength(value, 'Agent tool.store_id', max: 1048576);
    }
    if (instructions case final value?) {
      validateAgentLength(
        value,
        'Agent memory tool.instructions',
        max: 1048576,
      );
    }
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    if (storeId != null || sendNullStoreId) 'store_id': storeId,
    if (instructions != null || sendNullInstructions)
      'instructions': instructions,
  };
}

/// The effective memory tool configuration returned by the API.
final class AgentSessionMemoryToolResource extends AgentSessionToolResource {
  /// Creates the resolved tool configuration.
  const AgentSessionMemoryToolResource({
    required this.storeId,
    required this.instructions,
    this.legacyStoreId,
    this.hasLegacyStoreId = false,
  });

  /// Effective allocated or selected store ID.
  final String? storeId;

  /// Instructions configured on the memory store.
  final String? instructions;

  /// The deprecated store ID alias as returned, when supplied.
  final String? legacyStoreId;

  /// Whether the deprecated alias appeared on the wire.
  final bool hasLegacyStoreId;

  @override
  String get type => 'memory';

  /// Reads the required nullable configuration fields.
  factory AgentSessionMemoryToolResource.fromJson(Map<String, dynamic> json) {
    const context = 'AgentSessionMemoryToolResource';
    requireAgentTag(json, 'type', 'memory', context);
    if (!json.containsKey('store_id') || !json.containsKey('instructions')) {
      throw const FormatException('$context: missing required tool field');
    }
    return AgentSessionMemoryToolResource(
      storeId: json['store_id'] == null
          ? null
          : requireAgentString(json['store_id'], '$context.store_id'),
      instructions: json['instructions'] == null
          ? null
          : requireAgentString(json['instructions'], '$context.instructions'),
      legacyStoreId: json['memory_store_id'] == null
          ? null
          : requireAgentString(
              json['memory_store_id'],
              '$context.memory_store_id',
            ),
      hasLegacyStoreId: json.containsKey('memory_store_id'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'store_id': storeId,
    'instructions': instructions,
    if (hasLegacyStoreId || legacyStoreId != null)
      'memory_store_id': legacyStoreId,
  };
}
