import '../../models/bedrock/bedrock_agent.dart';
import '../../models/bedrock/bedrock_memory.dart';
import '../../models/managed_agents/agents/multiagent_params.dart';
import '../../models/managed_agents/config/execution_identity.dart';
import '../../models/managed_agents/config/model_config.dart';
import '../../utils/path_segment.dart';
import 'bedrock_transport.dart';

String _agent(String id) => 'agents/${encodePathSegment(id, 'agentId')}';

/// Managed Agents definitions and their versions on Amazon Bedrock.
final class BedrockAgentsResource {
  /// Creates a resource on the signed transport.
  const BedrockAgentsResource(this._transport);
  final BedrockTransport _transport;

  /// Creates an agent with an AWS execution role for future sessions.
  Future<BedrockAgent> create({
    required String name,
    required ModelParams model,
    required String executionRoleArn,
    String? description,
    String? system,
    List<BedrockToolParams>? tools,
    List<BedrockGateway>? mcpServers,
    List<BedrockSkill>? skills,
    Map<String, String>? metadata,
    MultiagentCoordinatorParams? multiagent,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (executionRoleArn.trim().isEmpty) {
      throw ArgumentError('An agent requires an AWS execution role');
    }
    return _transport.send(
      'POST',
      'agents',
      BedrockAgent.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: {
        'name': name,
        'model': bedrockModel(model),
        'execution_identity': AgentExecutionIdentity.awsRole(
          executionRoleArn,
        ).toJson(),
        'description': ?description,
        'system': ?system,
        'metadata': ?metadata,
        if (multiagent != null) 'multiagent': bedrockCoordinator(multiagent),
        ...bedrockOptions(
          tools: tools,
          mcpServers: mcpServers,
          skills: skills,
          creating: true,
        ),
      },
    );
  }

  /// Retrieves the latest or a pinned agent version.
  Future<BedrockAgent> retrieve(
    String agentId, {
    int? version,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    _agent(agentId),
    BedrockAgent.fromJson,
    query: {'version': ?version?.toString()},
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Writes a new version. Omit a setting to preserve it. Lists replace
  /// earlier lists, including an empty list to clear. Use the clear flags
  /// for nullable singletons, or null metadata values to remove keys.
  /// Supply the current [version] to avoid overwriting concurrent edits.
  Future<BedrockAgent> update(
    String agentId, {
    int? version,
    String? name,
    ModelParams? model,
    String? description,
    bool clearDescription = false,
    String? system,
    bool clearSystem = false,
    List<BedrockToolParams>? tools,
    List<BedrockGateway>? mcpServers,
    List<BedrockSkill>? skills,
    Map<String, String?>? metadata,
    MultiagentCoordinatorParams? multiagent,
    bool clearMultiagent = false,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (clearDescription && description != null ||
        clearSystem && system != null ||
        clearMultiagent && multiagent != null) {
      throw ArgumentError('Cannot clear and set the same agent field');
    }
    return _transport.send(
      'POST',
      _agent(agentId),
      BedrockAgent.fromJson,
      betas: betas,
      abortTrigger: abortTrigger,
      body: {
        'version': ?version,
        'name': ?name,
        if (model != null) 'model': bedrockModel(model),
        if (clearDescription || description != null) 'description': description,
        if (clearSystem || system != null) 'system': system,
        'metadata': ?metadata,
        if (multiagent != null || clearMultiagent)
          'multiagent': multiagent == null
              ? null
              : bedrockCoordinator(multiagent, agentId: agentId),
        ...bedrockOptions(tools: tools, mcpServers: mcpServers, skills: skills),
      },
    );
  }

  /// Lists agent summaries with creation-time filters.
  Future<BedrockPage<BedrockAgentListItem>> list({
    int? limit,
    String? page,
    String? createdAtGte,
    String? createdAtLte,
    bool? includeArchived,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    'agents',
    _page,
    query: {
      'limit': ?limit?.toString(),
      'page': ?page,
      'created_at[gte]': ?createdAtGte,
      'created_at[lte]': ?createdAtLte,
      'include_archived': ?includeArchived?.toString(),
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Lists version summaries for one agent.
  Future<BedrockPage<BedrockAgentListItem>> versions(
    String agentId, {
    int? limit,
    String? page,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'GET',
    '${_agent(agentId)}/versions',
    _page,
    query: {'limit': ?limit?.toString(), 'page': ?page},
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Archives the agent.
  Future<BedrockAgent> archive(
    String agentId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _transport.send(
    'POST',
    '${_agent(agentId)}/archive',
    BedrockAgent.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  static BedrockPage<BedrockAgentListItem> _page(Map<String, dynamic> json) =>
      BedrockPage.fromJson(json, BedrockAgentListItem.fromJson);
}
