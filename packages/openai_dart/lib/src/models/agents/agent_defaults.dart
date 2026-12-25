part of 'agent_session_models.dart';

/// Saved environment configuration. A saved agent can use no environment
/// or provision a fresh hosted environment for each session.
final class AgentDefaultEnvironment extends AgentJsonModel {
  const AgentDefaultEnvironment._(this.configuration, this.clearContainerSize);

  /// No execution environment.
  factory AgentDefaultEnvironment.none() =>
      AgentDefaultEnvironment._(AgentSessionNoneEnvironment(), false);

  /// Uses hosted options without an existing environment or template ID.
  factory AgentDefaultEnvironment.hosted(
    AgentSessionHostedEnvironment configuration, {
    bool clearContainerSize = false,
  }) => AgentDefaultEnvironment.fromJson({
    ...configuration.toJson(),
    if (clearContainerSize) 'container_size': null,
  });

  /// Parses writable defaults separately from session and template references.
  factory AgentDefaultEnvironment.fromJson(Map<String, dynamic> json) {
    if (json['type'] == 'none') {
      requireClosedAgentJson(json, const ['type'], 'default_environment');
      return AgentDefaultEnvironment.none();
    }
    requireAgentTag(json, 'type', 'openai_hosted', 'default_environment');
    requireClosedAgentJson(json, const [
      'type',
      'packages',
      'setup_commands',
      'network',
      'desktop',
      'env',
      'capability_directories',
      'skills',
      'plugins',
      'files',
      'container_size',
    ], 'default_environment');
    final clear =
        json.containsKey('container_size') && json['container_size'] == null;
    final value = Map<String, dynamic>.of(json);
    if (clear) value.remove('container_size');
    final hosted = AgentSessionHostedEnvironment.fromJson(value);
    return AgentDefaultEnvironment._(hosted, clear);
  }

  /// Underlying typed hosted settings or no-environment marker.
  final AgentSessionEnvironment configuration;

  /// Explicit null size, distinct from omission.
  final bool clearContainerSize;

  /// Provisioning mode.
  String get type => configuration.type;
  @override
  Map<String, dynamic> toJson() => {
    ...configuration.toJson(),
    if (clearContainerSize) 'container_size': null,
  };
}

/// A saved skill reference. Inline archives are never returned.
final class AgentDefaultSkill extends AgentJsonModel {
  const AgentDefaultSkill._(this.rawJson, this.skillId, this.version);

  /// Parses a reference with a required nullable version.
  factory AgentDefaultSkill.fromJson(Map<String, dynamic> json) {
    requireAgentTag(json, 'type', 'skill_reference', 'skill');
    return AgentDefaultSkill._(
      snapshotAgentJson(json, 'skill'),
      requireAgentString(json['skill_id'], 'skill_id'),
      requiredAgentValue(
        json,
        'version',
        'skill.version',
        requireAgentString,
        nullable: true,
      ),
    );
  }

  /// Immutable original record.
  final Map<String, dynamic> rawJson;

  /// Skill identifier.
  final String skillId;

  /// Pinned version or null.
  final String? version;
  @override
  Map<String, dynamic> toJson() => rawJson;
}

/// Setup command returned on an agent. The SDK never executes the command.
final class AgentDefaultSetupCommand extends AgentJsonModel {
  const AgentDefaultSetupCommand._(this.rawJson, this.command, this.cwd);

  /// Parses the required command and nullable working directory.
  factory AgentDefaultSetupCommand.fromJson(Map<String, dynamic> json) {
    final command = requireAgentString(json['command'], 'command');
    final cwd = requiredAgentValue(
      json,
      'cwd',
      'cwd',
      requireAgentString,
      nullable: true,
    );
    validateAgentLength(command, 'command', max: 65536);
    if (cwd != null) validateAgentLength(cwd, 'cwd', max: 4096);
    return AgentDefaultSetupCommand._(
      snapshotAgentJson(json, 'setup command'),
      command,
      cwd,
    );
  }

  /// Immutable original record.
  final Map<String, dynamic> rawJson;

  /// Configured command.
  final String command;

  /// Optional working directory.
  final String? cwd;
  @override
  Map<String, dynamic> toJson() => rawJson;
}

/// Persisted defaults, including service-resolved options and future metadata.
final class AgentDefaultEnvironmentResource extends AgentJsonModel {
  const AgentDefaultEnvironmentResource._(
    this.rawJson,
    this.type, {
    this.containerSize,
    this.packages,
    this.network,
    this.desktop,
    this.skills,
    this.setupCommands,
  });

  /// Parses a received default independently of the richer writable shape.
  factory AgentDefaultEnvironmentResource.fromJson(
    Map<String, dynamic> source,
  ) {
    final json = snapshotAgentJson(source, 'default_environment');
    final type = requireAgentString(json['type'], 'default_environment.type');
    if (type != 'openai_hosted') {
      return AgentDefaultEnvironmentResource._(json, type);
    }
    T? nullable<T>(String key, T Function(Map<String, dynamic>) parser) =>
        requiredAgentValue(
          json,
          key,
          key,
          (value, context) => parser(requireAgentObject(value, context)),
          nullable: true,
        );
    return AgentDefaultEnvironmentResource._(
      json,
      type,
      containerSize: requiredAgentValue(
        json,
        'container_size',
        'container_size',
        (v, c) => AgentSessionContainerSizeResource.fromJson(v),
        nullable: true,
      ),
      packages: AgentSessionEnvironmentPackagesResource.fromJson(
        requireAgentObject(json['packages'], 'packages'),
      ),
      network: nullable('network', AgentSessionNetworkPolicyResource.fromJson),
      desktop: nullable('desktop', AgentSessionDesktopResource.fromJson),
      setupCommands: requiredAgentValue(
        json,
        'setup_commands',
        'setup_commands',
        (value, context) => List<AgentDefaultSetupCommand>.unmodifiable(
          requireAgentList(value, context).map(
            (e) => AgentDefaultSetupCommand.fromJson(
              requireAgentObject(e, 'command'),
            ),
          ),
        ),
        nullable: true,
      ),
      skills: json['skills'] != null
          ? List.unmodifiable(
              requireAgentList(json['skills'], 'skills').map(
                (e) =>
                    AgentDefaultSkill.fromJson(requireAgentObject(e, 'skill')),
              ),
            )
          : null,
    );
  }

  /// Original immutable record.
  final Map<String, dynamic> rawJson;

  /// Exact mode, including future variants.
  final String type;

  /// Hosted container size.
  final AgentSessionContainerSizeResource? containerSize;

  /// Installed packages.
  final AgentSessionEnvironmentPackagesResource? packages;

  /// Network access.
  final AgentSessionNetworkPolicyResource? network;

  /// Desktop configuration.
  final AgentSessionDesktopResource? desktop;

  /// Saved references.
  final List<AgentDefaultSkill>? skills;

  /// Initialization commands.
  final List<AgentDefaultSetupCommand>? setupCommands;
  @override
  Map<String, dynamic> toJson() => rawJson;
}
