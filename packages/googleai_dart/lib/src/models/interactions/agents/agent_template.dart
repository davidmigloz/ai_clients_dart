import '../../copy_with_sentinel.dart';
import '../agent_config.dart';
import '../environments/environments.dart';
import '../tools/tools.dart';

/// A versioned agent template for the Interactions API.
///
/// Create an agent from a template by passing its versioned ID to Agent.template.
class AgentTemplate {
  /// Output-only creation timestamp.
  final DateTime? createTime;

  /// On create, snapshot this existing agent.
  final String? fromAgent;

  /// A unique identifier for the agent.
  final String? id;

  /// The base agent this agent derives from.
  final String? baseAgent;

  /// The environment configuration for the agent.
  final EnvironmentConfig? environment;

  /// A human-readable description of the agent.
  final String? description;

  /// System instruction applied to the agent.
  final String? systemInstruction;

  /// The tools the agent may use.
  ///
  /// Templates support the [CodeExecutionTool], [FunctionTool],
  /// [GoogleSearchTool], [UrlContextTool], and [McpServerTool] variants of
  /// [InteractionTool].
  final List<InteractionTool>? tools;

  /// Configuration for the agent.
  ///
  /// The spec currently restricts this to [AntigravityAgentConfig], but the
  /// full [AgentConfig] union is accepted here for forward compatibility.
  final AgentConfig? agentConfig;

  /// Creates an [AgentTemplate].
  const AgentTemplate({
    this.createTime,
    this.fromAgent,
    this.id,
    this.baseAgent,
    this.environment,
    this.description,
    this.systemInstruction,
    this.tools,
    this.agentConfig,
  });

  /// Creates an [AgentTemplate] from JSON.
  factory AgentTemplate.fromJson(Map<String, dynamic> json) => AgentTemplate(
    createTime: json['create_time'] == null
        ? null
        : DateTime.parse(json['create_time'] as String),
    fromAgent: json['from_agent'] as String?,
    id: json['id'] as String?,
    baseAgent: json['base_agent'] as String?,
    environment: json['environment'] != null
        ? EnvironmentConfig.fromJson(
            json['environment'] as Map<String, dynamic>,
          )
        : null,
    description: json['description'] as String?,
    systemInstruction: json['system_instruction'] as String?,
    tools: (json['tools'] as List<dynamic>?)
        ?.map((e) => InteractionTool.fromJson(e as Map<String, dynamic>))
        .toList(),
    agentConfig: json['agent_config'] != null
        ? AgentConfig.fromJson(json['agent_config'] as Map<String, dynamic>)
        : null,
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'create_time': ?createTime?.toUtc().toIso8601String(),
    'from_agent': ?fromAgent,
    if (id != null) 'id': id,
    if (baseAgent != null) 'base_agent': baseAgent,
    if (environment != null) 'environment': environment!.toJson(),
    if (description != null) 'description': description,
    if (systemInstruction != null) 'system_instruction': systemInstruction,
    if (tools != null) 'tools': tools!.map((e) => e.toJson()).toList(),
    if (agentConfig != null) 'agent_config': agentConfig!.toJson(),
  };

  /// Creates a copy with replaced values.
  AgentTemplate copyWith({
    Object? createTime = unsetCopyWithValue,
    Object? fromAgent = unsetCopyWithValue,
    Object? id = unsetCopyWithValue,
    Object? baseAgent = unsetCopyWithValue,
    Object? environment = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
    Object? systemInstruction = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
    Object? agentConfig = unsetCopyWithValue,
  }) {
    return AgentTemplate(
      createTime: createTime == unsetCopyWithValue
          ? this.createTime
          : createTime as DateTime?,
      fromAgent: fromAgent == unsetCopyWithValue
          ? this.fromAgent
          : fromAgent as String?,
      id: id == unsetCopyWithValue ? this.id : id as String?,
      baseAgent: baseAgent == unsetCopyWithValue
          ? this.baseAgent
          : baseAgent as String?,
      environment: environment == unsetCopyWithValue
          ? this.environment
          : environment as EnvironmentConfig?,
      description: description == unsetCopyWithValue
          ? this.description
          : description as String?,
      systemInstruction: systemInstruction == unsetCopyWithValue
          ? this.systemInstruction
          : systemInstruction as String?,
      tools: tools == unsetCopyWithValue
          ? this.tools
          : tools as List<InteractionTool>?,
      agentConfig: agentConfig == unsetCopyWithValue
          ? this.agentConfig
          : agentConfig as AgentConfig?,
    );
  }
}
