import '../../utils/bedrock_record.dart';
import '../managed_agents/agents/multiagent.dart';
import '../managed_agents/agents/multiagent_params.dart';
import '../managed_agents/config/agent_tool.dart';
import '../managed_agents/config/execution_identity.dart';
import '../managed_agents/config/model_config.dart';
import '../managed_agents/config/permission_policy.dart';
import 'bedrock_memory.dart';

/// AgentCore gateway available to an MCP toolset.
final class BedrockGateway extends BedrockRecord {
  /// References an AgentCore gateway in the same AWS account.
  BedrockGateway({required String name, required String gatewayArn})
    : this.fromJson({
        'type': 'aws_agentcore_gateway',
        'name': name,
        'gateway_arn': gatewayArn,
      });

  /// Reads a registered gateway.
  BedrockGateway.fromJson(super.json)
    : type = _discriminator(json),
      name = _variantField(json, 'aws_agentcore_gateway', 'name'),
      gatewayArn = _variantField(json, 'aws_agentcore_gateway', 'gateway_arn');

  /// Gateway type, including future variants.
  final String type;

  /// Name used by the MCP toolset, for AgentCore gateways.
  final String? name;

  /// AWS gateway ARN, for AgentCore gateways.
  final String? gatewayArn;
}

String _discriminator(Map<String, dynamic> json) {
  final type = bedrockField<String>(json, 'type');
  if (type.trim().isEmpty) throw const FormatException('Missing Bedrock type');
  return type;
}

String? _variantField(Map<String, dynamic> json, String type, String key) =>
    json['type'] == type ? bedrockField<String>(json, key) : null;

/// Skill directory in the sandbox or mounted from S3.
final class BedrockSkill extends BedrockRecord {
  /// Uses an existing sandbox directory.
  BedrockSkill.sandbox(String path)
    : this.fromJson({'type': 'sandbox_path', 'path': path});

  /// Uses a skill directory from S3.
  BedrockSkill.s3({
    required String s3Uri,
    required String region,
    required String mountPath,
  }) : this.fromJson({
         'type': 's3_mount',
         's3_uri': s3Uri,
         'region': region,
         'mount_path': mountPath,
       });

  /// Decodes skill sources and retains unknown variants for inspection.
  BedrockSkill.fromJson(super.json)
    : type = _discriminator(json),
      path = _variantField(json, 'sandbox_path', 'path'),
      s3Uri = _variantField(json, 's3_mount', 's3_uri'),
      region = _variantField(json, 's3_mount', 'region'),
      mountPath = _variantField(json, 's3_mount', 'mount_path');

  /// Source discriminator.
  final String type;

  /// Sandbox directory.
  final String? path;

  /// S3 prefix.
  final String? s3Uri;

  /// Bucket region.
  final String? region;

  /// Directory where the S3 source is mounted.
  final String? mountPath;
}

/// Operations available through the Bedrock memory toolset.
enum BedrockMemoryTool {
  /// Enumerate entries.
  list('memory_list'),

  /// Retrieve content.
  read('memory_read'),

  /// Find entries.
  search('memory_search'),

  /// Replace content.
  write('memory_write'),

  /// Substitute text.
  replace('memory_str_replace'),

  /// Append text.
  append('memory_append'),

  /// Remove an entry.
  delete('memory_delete');

  const BedrockMemoryTool(this.value);

  /// Wire spelling.
  final String value;
}

/// An override for one memory tool.
final class BedrockMemoryToolParams extends BedrockRecord {
  /// Omit overrides to inherit the toolset defaults.
  BedrockMemoryToolParams(
    BedrockMemoryTool name, {
    bool? enabled,
    PermissionPolicy? permissionPolicy,
  }) : super({
         'name': name.value,
         'type': name.value,
         'enabled': ?enabled,
         'permission_policy': ?permissionPolicy?.toJson(),
       });
}

/// One resolved memory tool policy.
final class BedrockMemoryToolConfig extends BedrockRecord {
  /// Reads an effective permission and its wire name.
  BedrockMemoryToolConfig.fromJson(Map<String, dynamic> json)
    : name = bedrockField<String>(json, 'name'),
      enabled = bedrockField<bool>(json, 'enabled'),
      permissionPolicy = PermissionPolicy.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'permission_policy'),
      ),
      super(json) {
    if (json['type'] != name) {
      throw const FormatException('Mismatched memory tool type');
    }
  }

  /// Memory operation, including future names.
  final String name;

  /// Whether this operation is available.
  final bool enabled;

  /// Resolved permission policy.
  final PermissionPolicy permissionPolicy;
}

/// Bedrock accepts shared custom, MCP and built-in tools plus memory tools.
final class BedrockToolParams extends BedrockRecord {
  /// Reuses a supported Managed Agents tool.
  factory BedrockToolParams(AgentToolParams tool) {
    final json = tool.toJson();
    final expected = switch (tool) {
      CustomToolParams() => 'custom',
      MCPToolsetParams() => 'mcp_toolset',
      AgentToolset20260401Params() => 'agent_toolset_20260401',
      _ => throw ArgumentError('Unsupported Bedrock tool'),
    };
    if (json['type'] != expected) throw ArgumentError('Mismatched tool type');
    if (tool is AgentToolset20260401Params &&
        tool.configs?.any(
              (c) =>
                  c is WebFetchToolConfigParams ||
                  c is WebSearchToolConfigParams ||
                  const {
                    'web_fetch',
                    'web_search',
                  }.contains(c.toJson()['name']) ||
                  const {
                    'web_fetch',
                    'web_search',
                  }.contains(c.toJson()['type']),
            ) ==
            true) {
      throw ArgumentError('Web search and fetch are unavailable on Bedrock');
    }
    return BedrockToolParams._(json);
  }
  BedrockToolParams._(super.json);

  /// Configures the October 2026 memory toolset.
  BedrockToolParams.memory({
    AgentToolsetDefaultConfigParams? defaultConfig,
    List<BedrockMemoryToolParams>? configs,
  }) : super({
         'type': 'memory_toolset_20261030',
         'default_config': ?defaultConfig?.toJson(),
         'configs': ?configs?.map((e) => e.toJson()).toList(),
       }) {
    if (configs != null &&
        configs.map((e) => e.toJson()['name']).toSet().length !=
            configs.length) {
      throw ArgumentError('Repeated memory tool override');
    }
  }
}

/// Resolved configuration for an agent tool.
final class BedrockTool extends BedrockRecord {
  /// Reads shared tools or a Bedrock-specific memory toolset.
  BedrockTool.fromJson(super.json)
    : type = _discriminator(json),
      tool = json['type'] == 'memory_toolset_20261030'
          ? null
          : AgentTool.fromJson(json),
      memoryDefaults = json['type'] == 'memory_toolset_20261030'
          ? AgentToolsetDefaultConfig.fromJson(
              bedrockField<Map<String, dynamic>>(json, 'default_config'),
            )
          : null,
      memoryConfigs = json['type'] == 'memory_toolset_20261030'
          ? _items(json, 'configs', BedrockMemoryToolConfig.fromJson)
          : null;

  /// Tool discriminator.
  final String type;

  /// Shared tool variant or unknown tool.
  final AgentTool? tool;

  /// Default policy for the memory toolset.
  final AgentToolsetDefaultConfig? memoryDefaults;

  /// Effective memory tool settings.
  final List<BedrockMemoryToolConfig>? memoryConfigs;
}

List<T> _items<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) decode,
) => List.unmodifiable(
  bedrockField<List<dynamic>>(
    json,
    key,
  ).map((e) => decode(e as Map<String, dynamic>)),
);

/// Bedrock model options omit the first-party speed and geography fields.
Object bedrockModel(ModelParams model) {
  if (model is ModelParamsConfig &&
      (model.speed != null || model.inferenceGeo != null)) {
    throw ArgumentError('Bedrock models accept only id and effort');
  }
  return model.toJson();
}

/// Shared request encoding for agent definitions and session overrides.
Map<String, dynamic> bedrockOptions({
  List<BedrockToolParams>? tools,
  List<BedrockGateway>? mcpServers,
  List<BedrockSkill>? skills,
  bool creating = false,
}) {
  final encoded = tools?.map((e) => e.toJson()).toList();
  final names = <String>{};
  for (final server in mcpServers ?? const <BedrockGateway>[]) {
    if (server.type != 'aws_agentcore_gateway') {
      throw ArgumentError('Unsupported gateway');
    }
    if (!names.add(server.name!)) throw ArgumentError('Duplicate gateway');
    if ((creating || tools != null) &&
        !(encoded?.any(
              (e) =>
                  e['type'] == 'mcp_toolset' &&
                  e['mcp_server_name'] == server.name,
            ) ??
            false)) {
      throw ArgumentError('Gateway needs a matching MCP toolset');
    }
  }
  if ((creating || mcpServers != null) &&
      (encoded?.any(
            (e) =>
                e['type'] == 'mcp_toolset' &&
                !names.contains(e['mcp_server_name']),
          ) ??
          false)) {
    throw ArgumentError('MCP toolset needs a matching gateway');
  }
  if (skills?.any((e) => e.type != 'sandbox_path' && e.type != 's3_mount') ==
      true) {
    throw ArgumentError('Unsupported skill source');
  }
  return {
    'tools': ?encoded,
    'mcp_servers': ?mcpServers?.map((e) => e.toJson()).toList(),
    'skills': ?skills?.map((e) => e.toJson()).toList(),
  };
}

/// Bedrock coordinators can only spawn agent references and self.
Map<String, dynamic> bedrockCoordinator(
  MultiagentCoordinatorParams params, {
  String? agentId,
}) {
  final json = params.toJson();
  final entries = json['agents'] as List;
  if (entries.isEmpty || entries.length > 20) {
    throw ArgumentError('Expected 1 to 20 agents');
  }
  final ids = <String?>{};
  for (final e in entries) {
    final id = switch (e) {
      final String id => id,
      {'type': 'agent', 'id': final String id} => id,
      {'type': 'self'} => agentId,
      _ => throw ArgumentError('Unsupported Bedrock coordinator entry'),
    };
    if (!ids.add(id)) throw ArgumentError('Repeated coordinator member');
  }
  return json;
}

/// Definition shared by saved agents and resolved session snapshots.
base class BedrockAgentDefinition extends BedrockRecord {
  /// Reads the common definition fields.
  BedrockAgentDefinition.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      name = bedrockField<String>(json, 'name'),
      version = bedrockField<int>(json, 'version'),
      model = ModelConfig.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'model'),
      ),
      description = bedrockField<String?>(json, 'description'),
      system = bedrockField<String?>(json, 'system'),
      tools = _items(json, 'tools', BedrockTool.fromJson),
      mcpServers = _items(json, 'mcp_servers', BedrockGateway.fromJson),
      skills = _items(json, 'skills', BedrockSkill.fromJson),
      super(type: 'agent');

  /// Agent ID.
  final String id;

  /// Agent name.
  final String name;

  /// Resolved version.
  final int version;

  /// Resolved model settings.
  final ModelConfig model;

  /// Agent description.
  final String? description;

  /// System instructions.
  final String? system;

  /// Tool configuration.
  final List<BedrockTool> tools;

  /// AWS MCP gateways.
  final List<BedrockGateway> mcpServers;

  /// Skill directories.
  final List<BedrockSkill> skills;
}

/// A saved agent version.
final class BedrockAgent extends BedrockAgentDefinition {
  /// Decodes the full response, including optional older execution identity.
  BedrockAgent.fromJson(super.json)
    : metadata = Map<String, String>.unmodifiable(
        bedrockField<Map<String, dynamic>>(json, 'metadata'),
      ),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      resourceArn = bedrockField<String?>(json, 'resource_arn'),
      createdBy = switch (bedrockField<Map<String, dynamic>?>(
        json,
        'created_by',
      )) {
        final Map<String, dynamic> value => BedrockActor.fromJson(value),
        null => null,
      },
      executionIdentity = json['execution_identity'] == null
          ? null
          : AgentExecutionIdentity.fromJson(
              json['execution_identity'] as Map<String, dynamic>,
            ),
      multiagent = switch (bedrockField<Map<String, dynamic>?>(
        json,
        'multiagent',
      )) {
        final Map<String, dynamic> value => Multiagent.fromJson(value),
        null => null,
      },
      super.fromJson();

  /// Agent metadata.
  final Map<String, String> metadata;

  /// Creation time.
  final DateTime createdAt;

  /// Last update.
  final DateTime updatedAt;

  /// Archival time.
  final DateTime? archivedAt;

  /// ARN of this agent.
  final String? resourceArn;

  /// Caller that created the agent.
  final BedrockActor? createdBy;

  /// Default session role.
  final AgentExecutionIdentity? executionIdentity;

  /// Resolved coordinator roster.
  final Multiagent? multiagent;
}

/// Summary returned when listing agents or historical versions.
final class BedrockAgentListItem extends BedrockRecord {
  /// Parses the summary without requiring the full definition.
  BedrockAgentListItem.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      name = bedrockField<String>(json, 'name'),
      version = bedrockField<int>(json, 'version'),
      modelId = bedrockField<String>(
        bedrockField<Map<String, dynamic>>(json, 'model'),
        'id',
      ),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      resourceArn = bedrockField<String?>(json, 'resource_arn'),
      super(type: 'agent');

  /// Agent ID.
  final String id;

  /// Agent name.
  final String name;

  /// Version number.
  final int version;

  /// Model identifier.
  final String modelId;

  /// Creation time.
  final DateTime createdAt;

  /// Last update.
  final DateTime updatedAt;

  /// Archival time.
  final DateTime? archivedAt;

  /// Agent ARN.
  final String? resourceArn;
}
