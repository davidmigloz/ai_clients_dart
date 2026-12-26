import '../../utils/bedrock_record.dart';
import '../managed_agents/common/budget.dart';
import '../managed_agents/config/execution_identity.dart';
import '../managed_agents/memory_stores/mount_mode.dart';
import '../managed_agents/outcomes/outcome_evaluation.dart';
import '../managed_agents/sessions/session.dart';
import '../managed_agents/sessions/session_thread.dart';
import 'bedrock_agent.dart';
import 'bedrock_memory.dart';

/// Session-scoped agent with snapshots of its coordinator's roster.
final class BedrockSessionAgent extends BedrockAgentDefinition {
  /// Reads the session copy, including nested thread agents.
  BedrockSessionAgent.fromJson(super.json)
    : agents = switch (bedrockField<Map<String, dynamic>?>(
        json,
        'multiagent',
      )) {
        {'type': 'coordinator', 'agents': final List<dynamic> entries} =>
          List<BedrockAgentDefinition>.unmodifiable(
            entries.map(
              (e) => BedrockAgentDefinition.fromJson(e as Map<String, dynamic>),
            ),
          ),
        {'type': 'coordinator'} => throw const FormatException(
          'Missing coordinator roster',
        ),
        _ => null,
      },
      super.fromJson();

  /// Resolved worker snapshots when the agent is a coordinator.
  final List<BedrockAgentDefinition>? agents;
}

/// One session resource in the sandbox, including future variants.
final class BedrockSessionResource extends BedrockRecord {
  /// Reads a resource returned by session retrieval.
  BedrockSessionResource.fromJson(Map<String, dynamic> json)
    : type = bedrockField<String>(json, 'type'),
      super(json) {
    if (type.trim().isEmpty) {
      throw const FormatException('Missing resource type');
    }
    final known = const {
      'memory_store',
      's3_mount',
      's3_object',
      'sandbox_path',
    }.contains(type);
    id = known ? bedrockField<String>(json, 'id') : null;
    createdAt = known
        ? DateTime.parse(bedrockField<String>(json, 'created_at'))
        : null;
    updatedAt = known
        ? DateTime.parse(bedrockField<String>(json, 'updated_at'))
        : null;
    description = known ? bedrockField<String?>(json, 'description') : null;
    instructions = known ? bedrockField<String?>(json, 'instructions') : null;
    final memory = type == 'memory_store';
    name = memory ? bedrockField<String>(json, 'name') : null;
    memoryStoreId = memory
        ? bedrockField<String>(json, 'memory_store_id')
        : null;
    access = memory ? bedrockField<String>(json, 'access') : null;
    final s3 = type == 's3_mount' || type == 's3_object';
    s3Uri = s3 ? bedrockField<String>(json, 's3_uri') : null;
    region = s3 ? bedrockField<String>(json, 'region') : null;
    mountPath = s3 ? bedrockField<String>(json, 'mount_path') : null;
    mountAs = type == 's3_mount'
        ? bedrockField<String>(json, 'mount_as')
        : null;
    path = type == 'sandbox_path' ? bedrockField<String>(json, 'path') : null;
    isOutput = type == 'sandbox_path' || type == 's3_mount'
        ? bedrockField<bool>(json, 'is_output')
        : null;
  }

  /// Source kind.
  final String type;

  /// Resource identifier.
  late final String? id;

  /// Store name.
  late final String? name;

  /// Resource description.
  late final String? description;

  /// Instructions for the agent.
  late final String? instructions;

  /// Linked store.
  late final String? memoryStoreId;

  /// Store access setting.
  late final String? access;

  /// S3 object or directory.
  late final String? s3Uri;

  /// Bucket region.
  late final String? region;

  /// Target path in the sandbox.
  late final String? mountPath;

  /// Initial S3 directory mount mode.
  late final String? mountAs;

  /// Existing path in the sandbox.
  late final String? path;

  /// Whether this resource collects output.
  late final bool? isOutput;

  /// Time attached.
  late final DateTime? createdAt;

  /// Time last updated.
  late final DateTime? updatedAt;
}

/// Configures a resource at session creation. The sandbox role controls S3 access.
final class BedrockResourceParams extends BedrockRecord {
  /// Attaches a memory store.
  BedrockResourceParams.memory(
    String storeId, {
    MountMode? access,
    String? instructions,
  }) : super({
         'type': 'memory_store',
         'memory_store_id': storeId,
         'access': ?_mode(access),
         'instructions': ?instructions,
       });

  /// References an existing sandbox path.
  BedrockResourceParams.sandbox(
    String path, {
    bool? isOutput,
    String? description,
    String? instructions,
  }) : super({
         'type': 'sandbox_path',
         'path': path,
         'is_output': ?isOutput,
         'description': ?description,
         'instructions': ?instructions,
       }) {
    if (!path.startsWith('/') ||
        path.length > 1024 ||
        path.split('/').contains('..') ||
        RegExp(r'\{[^{}]+\}').hasMatch(path) ||
        path.codeUnits.any((v) => v < 32 || v > 126)) {
      throw ArgumentError('Expected absolute sandbox path without variables');
    }
  }

  /// Mounts an S3 directory with an explicit initial access mode.
  BedrockResourceParams.s3Mount({
    required String s3Uri,
    required String region,
    required String mountPath,
    required MountMode mountAs,
    bool? isOutput,
    String? description,
    String? instructions,
  }) : super({
         'type': 's3_mount',
         's3_uri': s3Uri,
         'region': region,
         'mount_path': mountPath,
         'mount_as': _mode(mountAs),
         'is_output': ?isOutput,
         'description': ?description,
         'instructions': ?instructions,
       }) {
    _validateMount(mountPath, folder: true);
    if (isOutput == true && mountAs != MountMode.readWrite) {
      throw ArgumentError('S3 output requires a writable mount');
    }
  }

  /// Copies one S3 object.
  BedrockResourceParams.s3Object({
    required String s3Uri,
    required String region,
    required String mountPath,
    String? description,
    String? instructions,
  }) : super({
         'type': 's3_object',
         's3_uri': s3Uri,
         'region': region,
         'mount_path': mountPath,
         'description': ?description,
         'instructions': ?instructions,
       }) {
    _validateMount(mountPath, folder: false);
  }

  static void _validateMount(String path, {required bool folder}) {
    if (!RegExp(r'^/mnt(/[A-Za-z0-9._-]+)+$').hasMatch(path) ||
        path.length > 1024 ||
        path
            .split('/')
            .any((part) => part.length > 255 || part == '.' || part == '..') ||
        path == '/mnt/workspace' ||
        folder && path.startsWith('/mnt/workspace/')) {
      throw ArgumentError('Invalid S3 mount path');
    }
  }

  static String? _mode(MountMode? mode) {
    if (mode == MountMode.unknown) {
      throw ArgumentError('Expected read_only or read_write');
    }
    return mode?.value;
  }
}

/// Bedrock Session returned by Amazon Bedrock.
final class BedrockSession extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSession.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      rawStatus = bedrockField<String>(json, 'status'),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      environmentId = bedrockField<String>(json, 'environment_id'),
      title = bedrockField<String?>(json, 'title'),
      metadata = Map<String, String>.unmodifiable(
        bedrockField<Map<String, dynamic>>(json, 'metadata'),
      ),
      agent = BedrockSessionAgent.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'agent'),
      ),
      resources = List.unmodifiable(
        bedrockField<List<dynamic>>(json, 'resources').map(
          (e) => BedrockSessionResource.fromJson(e as Map<String, dynamic>),
        ),
      ),
      outcomeEvaluations = List.unmodifiable(
        bedrockField<List<dynamic>>(
          json,
          'outcome_evaluations',
        ).map((e) => OutcomeEvaluation.fromJson(e as Map<String, dynamic>)),
      ),
      usage = SessionUsage.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'usage'),
      ),
      stats = SessionStats.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'stats'),
      ),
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
      workingDirectory = bedrockField<String>(json, 'working_directory'),
      budget = switch (json['budget'] as Map<String, dynamic>?) {
        final Map<String, dynamic> value => Budget.fromJson(value),
        null => null,
      },
      executionIdentity = switch (json['execution_identity']
          as Map<String, dynamic>?) {
        final Map<String, dynamic> value => AgentExecutionIdentity.fromJson(
          value,
        ),
        null => null,
      },
      super(type: 'session');

  /// Unique identifier of the session.
  final String id;

  /// Current status of the session.
  final String rawStatus;

  /// When the session was created.
  final DateTime createdAt;

  /// When the session was last updated.
  final DateTime updatedAt;

  /// ARN of the sandbox where the session's built-in tools run.
  final String environmentId;

  /// Human-readable session title.
  final String? title;

  /// Arbitrary key-value metadata.
  final Map<String, String> metadata;

  /// The session's copy of its agent.
  final BedrockSessionAgent agent;

  /// Resources of the session's sandbox.
  final List<BedrockSessionResource> resources;

  /// Per-outcome evaluation state.
  final List<OutcomeEvaluation> outcomeEvaluations;

  /// Cumulative token usage for the session.
  final SessionUsage usage;

  /// Timing statistics for the session.
  final SessionStats stats;

  /// When the session was archived.
  final DateTime? archivedAt;

  /// ARN of the session itself, not of an IAM role.
  final String? resourceArn;

  /// The caller that created the session.
  final BedrockActor? createdBy;

  /// Absolute path in the sandbox where the session's built-in tools start.
  final String workingDirectory;

  /// The session's enforced spend ceiling, or null when no budget is set.
  final Budget? budget;

  /// The IAM role that the session runs as, as an object: `{"type": "aws_role", "role_arn": "<role ARN>"}`.
  final AgentExecutionIdentity? executionIdentity;

  /// Session or thread state.
  SessionStatus get status => SessionStatus.fromJson(rawStatus);
}

/// Bedrock Session List Item returned by Amazon Bedrock.
final class BedrockSessionListItem extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSessionListItem.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      rawStatus = bedrockField<String>(json, 'status'),
      title = bedrockField<String?>(json, 'title'),
      agent = BedrockSessionListItemAgent.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'agent'),
      ),
      createdByMe = bedrockField<bool>(json, 'created_by_me'),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      resourceArn = bedrockField<String?>(json, 'resource_arn'),
      usage = switch (bedrockField<Map<String, dynamic>?>(json, 'usage')) {
        final Map<String, dynamic> value =>
          BedrockSessionListItemUsage.fromJson(value),
        null => null,
      },
      resources = List.unmodifiable(
        bedrockField<List<dynamic>>(json, 'resources').map(
          (e) => BedrockSessionListItemResource.fromJson(
            e as Map<String, dynamic>,
          ),
        ),
      ),
      super(type: 'session');

  /// Unique identifier of the session.
  final String id;

  /// Current status of the session.
  final String rawStatus;

  /// Human-readable session title.
  final String? title;

  /// The ID and the version of the agent that the session was created from.
  final BedrockSessionListItemAgent agent;

  /// True when the caller that made this list request created the session.
  final bool createdByMe;

  /// When the session was created.
  final DateTime createdAt;

  /// When the session was last updated.
  final DateTime updatedAt;

  /// When the session was archived.
  final DateTime? archivedAt;

  /// ARN of the session itself, not of an IAM role.
  final String? resourceArn;

  /// Cumulative token usage for the session.
  final BedrockSessionListItemUsage? usage;

  /// The session's memory store resources, each as its type tag and two IDs.
  final List<BedrockSessionListItemResource> resources;

  /// Session or thread state.
  SessionStatus get status => SessionStatus.fromJson(rawStatus);
}

/// Bedrock Session List Item Agent returned by Amazon Bedrock.
final class BedrockSessionListItemAgent extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSessionListItemAgent.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      version = bedrockField<int>(json, 'version');

  /// Unique identifier of the agent.
  final String id;

  /// Version of the agent the session was created from.
  final int version;
}

/// Bedrock Session List Item Usage returned by Amazon Bedrock.
final class BedrockSessionListItemUsage extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSessionListItemUsage.fromJson(super.json)
    : inputTokens = json['input_tokens'] as int?,
      outputTokens = json['output_tokens'] as int?;

  /// Total input tokens consumed across all turns.
  final int? inputTokens;

  /// Total output tokens generated across all turns.
  final int? outputTokens;
}

/// Bedrock Session List Item Memory Store Resource returned by Amazon Bedrock.
final class BedrockSessionListItemResource extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSessionListItemResource.fromJson(Map<String, dynamic> json)
    : type = bedrockField<String>(json, 'type'),
      super(json) {
    if (type.trim().isEmpty) {
      throw const FormatException('Missing resource type');
    }
    id = type == 'memory_store' ? bedrockField<String>(json, 'id') : null;
    memoryStoreId = type == 'memory_store'
        ? bedrockField<String>(json, 'memory_store_id')
        : null;
  }

  /// Type of reference.
  final String type;

  /// Resource identifier for memory stores.
  late final String? id;

  /// Identifier of the attached store.
  late final String? memoryStoreId;
}

/// Bedrock Session Thread returned by Amazon Bedrock.
final class BedrockSessionThread extends BedrockRecord {
  /// Reads the wire response, retaining future fields.
  BedrockSessionThread.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      sessionId = bedrockField<String>(json, 'session_id'),
      rawStatus = bedrockField<String>(json, 'status'),
      agent = BedrockAgentDefinition.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'agent'),
      ),
      parentThreadId = bedrockField<String?>(json, 'parent_thread_id'),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      usage = switch (bedrockField<Map<String, dynamic>?>(json, 'usage')) {
        final Map<String, dynamic> value => SessionThreadUsage.fromJson(value),
        null => null,
      },
      stats = switch (bedrockField<Map<String, dynamic>?>(json, 'stats')) {
        final Map<String, dynamic> value => SessionThreadStats.fromJson(value),
        null => null,
      },
      super(type: 'session_thread');

  /// Unique identifier for this thread.
  final String id;

  /// The session this thread belongs to.
  final String sessionId;

  /// Current execution status of the thread.
  final String rawStatus;

  /// Resolved agent definition for this thread.
  final BedrockAgentDefinition agent;

  /// Parent thread that spawned this thread.
  final String? parentThreadId;

  /// When the thread was created.
  final DateTime createdAt;

  /// When the thread was last updated.
  final DateTime updatedAt;

  /// When the thread was archived.
  final DateTime? archivedAt;

  /// Cumulative token usage for this thread.
  final SessionThreadUsage? usage;

  /// Timing statistics for this thread.
  final SessionThreadStats? stats;

  /// Session or thread state.
  SessionStatus get status => SessionStatus.fromJson(rawStatus);
}
