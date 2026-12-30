import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/json_helpers.dart';

/// A ChatKit session.
///
/// Represents a ChatKit session and its resolved configuration.
///
/// ## Example
///
/// ```dart
/// final session = await client.chatkit.sessions.create(
///   CreateChatSessionRequest(
///     workflow: WorkflowParam(id: 'workflow-abc'),
///     user: 'user-123',
///   ),
/// );
///
/// print('Session: ${session.id}');
/// // Deliver the short-lived secret only to the intended user.
/// ```
@immutable
class ChatSession {
  /// Creates a [ChatSession].
  const ChatSession({
    this.additionalProperties = const {},
    required this.id,
    required this.object,
    required this.expiresAt,
    required this.clientSecret,
    required this.workflow,
    required this.user,
    required this.rateLimits,
    required this.maxRequestsPer1Minute,
    required this.status,
    required this.chatkitConfiguration,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSession] from JSON.
  factory ChatSession.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'chatkit.session') {
      throw const FormatException('Invalid ChatKit object');
    }
    return ChatSession(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'id',
                'object',
                'expires_at',
                'client_secret',
                'workflow',
                'user',
                'rate_limits',
                'max_requests_per_1_minute',
                'status',
                'chatkit_configuration',
              }.contains(e.key) ||
              (e.key == 'status' &&
                  e.value is String &&
                  ChatSessionStatus.fromJson(e.value as String) ==
                      ChatSessionStatus.unknown))
            e.key: e.value,
      }),
      id: requireJsonString(json['id'], 'ChatSession.id'),
      object: json['object'] as String? ?? 'chatkit.session',
      expiresAt: requireJsonInt(json['expires_at'], 'ChatSession.expires_at'),
      clientSecret: requireJsonString(
        json['client_secret'],
        'ChatSession.client_secret',
      ),
      workflow: ChatkitWorkflow.fromJson(
        requireJsonObject(json['workflow'], 'ChatSession.workflow'),
      ),
      user: requireJsonString(json['user'], 'ChatSession.user'),
      rateLimits: ChatSessionRateLimits.fromJson(
        requireJsonObject(json['rate_limits'], 'ChatSession.rate_limits'),
      ),
      maxRequestsPer1Minute: requireJsonInt(
        json['max_requests_per_1_minute'],
        'ChatSession.max_requests_per_1_minute',
      ),
      status: ChatSessionStatus.fromJson(
        requireJsonString(json['status'], 'ChatSession.status'),
      ),
      chatkitConfiguration: ChatSessionChatkitConfiguration.fromJson(
        requireJsonObject(
          json['chatkit_configuration'],
          'ChatSession.chatkit_configuration',
        ),
      ),
    );
  }

  /// Identifier for the ChatKit session.
  final String id;

  /// Type discriminator that is always `chatkit.session`.
  final String object;

  /// Unix timestamp (in seconds) for when the session expires.
  final int expiresAt;

  /// Ephemeral client secret that authenticates session requests.
  final String clientSecret;

  /// Workflow metadata for the session.
  final ChatkitWorkflow workflow;

  /// User identifier associated with the session.
  final String user;

  /// Resolved rate limit values.
  final ChatSessionRateLimits rateLimits;

  /// Convenience copy of the per-minute request limit.
  final int maxRequestsPer1Minute;

  /// Current lifecycle state of the session.
  final ChatSessionStatus status;

  /// Resolved ChatKit feature configuration for the session.
  final ChatSessionChatkitConfiguration chatkitConfiguration;

  /// Exact unfamiliar status, if any.
  String? get unrecognizedStatus => status == ChatSessionStatus.unknown
      ? additionalProperties['status'] as String?
      : null;

  /// The expiration time as a DateTime.
  DateTime get expiresAtDateTime =>
      DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);

  /// Whether the session is active.
  bool get isActive => status == ChatSessionStatus.active;

  /// Whether the session is expired.
  bool get isExpired => status == ChatSessionStatus.expired;

  /// Whether the session is cancelled.
  bool get isCancelled => status == ChatSessionStatus.cancelled;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'id': id,
    'object': object,
    'expires_at': expiresAt,
    'client_secret': clientSecret,
    'workflow': workflow.toJson(),
    'user': user,
    'rate_limits': rateLimits.toJson(),
    'max_requests_per_1_minute': maxRequestsPer1Minute,
    'status': status == ChatSessionStatus.unknown
        ? additionalProperties['status'] ?? status.toJson()
        : status.toJson(),
    'chatkit_configuration': chatkitConfiguration.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatSession &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'ChatSession(id: $id, status: $status)';

  /// Copies this value, retaining fields that are omitted.
  ChatSession copyWith({
    String? id,
    int? expiresAt,
    String? clientSecret,
    ChatkitWorkflow? workflow,
    String? user,
    ChatSessionRateLimits? rateLimits,
    int? maxRequestsPer1Minute,
    ChatSessionStatus? status,
    ChatSessionChatkitConfiguration? chatkitConfiguration,
  }) => ChatSession(
    id: id ?? this.id,
    object: object,
    expiresAt: expiresAt ?? this.expiresAt,
    clientSecret: clientSecret ?? this.clientSecret,
    workflow: workflow ?? this.workflow,
    user: user ?? this.user,
    rateLimits: rateLimits ?? this.rateLimits,
    maxRequestsPer1Minute: maxRequestsPer1Minute ?? this.maxRequestsPer1Minute,
    status: status ?? this.status,
    chatkitConfiguration: chatkitConfiguration ?? this.chatkitConfiguration,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if (e.key != 'status' || status == null) e.key: e.value,
    }),
  );
}

/// Workflow metadata for a ChatKit session.
@immutable
class ChatkitWorkflow {
  /// Creates a [ChatkitWorkflow].
  const ChatkitWorkflow({
    this.additionalProperties = const {},
    required this.id,
    this.version,
    this.stateVariables,
    this.tracing,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatkitWorkflow] from JSON.
  factory ChatkitWorkflow.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('version') ||
        !json.containsKey('state_variables') ||
        json['tracing'] == null) {
      throw const FormatException('Incomplete ChatkitWorkflow');
    }
    return ChatkitWorkflow(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'id',
                'version',
                'state_variables',
                'tracing',
              }.contains(e.key) ||
              (e.key == 'version' && e.value is! String && e.value != null))
            e.key: e.value,
      }),
      id: requireJsonString(json['id'], 'ChatkitWorkflow.id'),
      version: json['version'] is String ? json['version'] as String : null,
      stateVariables: json['state_variables'] == null
          ? null
          : freezeFiniteJsonObject(
              requireJsonObject(json['state_variables'], 'state_variables'),
              'state_variables',
            ),
      tracing: json['tracing'] != null
          ? ChatkitWorkflowTracing.fromJson(
              requireJsonObject(json['tracing'], 'ChatkitWorkflow.tracing'),
            )
          : null,
    );
  }

  /// Identifier of the workflow backing the session.
  final String id;

  /// Specific workflow version used for the session.
  final String? version;

  /// State variable key-value pairs applied when invoking the workflow.
  final Map<String, dynamic>? stateVariables;

  /// Tracing settings applied to the workflow.
  final ChatkitWorkflowTracing? tracing;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'id': id,
    if (!additionalProperties.containsKey('version')) 'version': version,
    'state_variables': stateVariables,
    if (tracing != null) 'tracing': tracing!.toJson(),
  };

  @override
  String toString() => 'ChatkitWorkflow(id: $id)';

  /// Copies this value, retaining fields that are omitted.
  ChatkitWorkflow copyWith({
    String? id,
    Object? version = unsetCopyWithValue,
    Object? stateVariables = unsetCopyWithValue,
    Object? tracing = unsetCopyWithValue,
  }) => ChatkitWorkflow(
    id: id ?? this.id,
    version: identical(version, unsetCopyWithValue)
        ? this.version
        : version as String?,
    stateVariables: switch (identical(stateVariables, unsetCopyWithValue)
        ? this.stateVariables
        : copyMapValue<dynamic>(stateVariables)) {
      null => null,
      final v => freezeJsonObject(v),
    },
    tracing: identical(tracing, unsetCopyWithValue)
        ? this.tracing
        : tracing as ChatkitWorkflowTracing?,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if (e.key != 'version' || identical(version, unsetCopyWithValue))
          e.key: e.value,
    }),
  );
}

/// Tracing configuration for a ChatKit workflow.
@immutable
class ChatkitWorkflowTracing {
  /// Creates a [ChatkitWorkflowTracing].
  const ChatkitWorkflowTracing({
    this.additionalProperties = const {},
    required this.enabled,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatkitWorkflowTracing] from JSON.
  factory ChatkitWorkflowTracing.fromJson(Map<String, dynamic> json) {
    return ChatkitWorkflowTracing(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'enabled'}.contains(e.key)) e.key: e.value,
      }),
      enabled: requireJsonBool(
        json['enabled'],
        'ChatkitWorkflowTracing.enabled',
      ),
    );
  }

  /// Indicates whether tracing is enabled.
  final bool enabled;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'enabled': enabled,
  };

  @override
  String toString() => 'ChatkitWorkflowTracing(enabled: $enabled)';

  /// Copies this value, retaining fields that are omitted.
  ChatkitWorkflowTracing copyWith({bool? enabled}) => ChatkitWorkflowTracing(
    enabled: enabled ?? this.enabled,
    additionalProperties: freezeJsonObject(additionalProperties),
  );
}

/// Rate limits for a ChatKit session.
@immutable
class ChatSessionRateLimits {
  /// Creates a [ChatSessionRateLimits].
  const ChatSessionRateLimits({
    this.additionalProperties = const {},
    required this.maxRequestsPer1Minute,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSessionRateLimits] from JSON.
  factory ChatSessionRateLimits.fromJson(Map<String, dynamic> json) {
    return ChatSessionRateLimits(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'max_requests_per_1_minute'}.contains(e.key))
            e.key: e.value,
      }),
      maxRequestsPer1Minute: requireJsonInt(
        json['max_requests_per_1_minute'],
        'ChatSessionRateLimits.max_requests_per_1_minute',
      ),
    );
  }

  /// Maximum allowed requests per one-minute window.
  final int maxRequestsPer1Minute;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'max_requests_per_1_minute': maxRequestsPer1Minute,
  };

  @override
  String toString() =>
      'ChatSessionRateLimits(maxRequestsPer1Minute: $maxRequestsPer1Minute)';

  /// Copies this value, retaining fields that are omitted.
  ChatSessionRateLimits copyWith({int? maxRequestsPer1Minute}) =>
      ChatSessionRateLimits(
        maxRequestsPer1Minute:
            maxRequestsPer1Minute ?? this.maxRequestsPer1Minute,
        additionalProperties: freezeJsonObject(additionalProperties),
      );
}

/// ChatKit feature configuration for a session.
@immutable
class ChatSessionChatkitConfiguration {
  /// Creates a [ChatSessionChatkitConfiguration].
  const ChatSessionChatkitConfiguration({
    this.additionalProperties = const {},
    required this.automaticThreadTitling,
    required this.fileUpload,
    required this.history,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSessionChatkitConfiguration] from JSON.
  factory ChatSessionChatkitConfiguration.fromJson(Map<String, dynamic> json) {
    return ChatSessionChatkitConfiguration(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
            'automatic_thread_titling',
            'file_upload',
            'history',
          }.contains(e.key))
            e.key: e.value,
      }),
      automaticThreadTitling: ChatSessionAutomaticThreadTitling.fromJson(
        requireJsonObject(
          json['automatic_thread_titling'],
          'ChatSessionChatkitConfiguration.automatic_thread_titling',
        ),
      ),
      fileUpload: ChatSessionFileUpload.fromJson(
        requireJsonObject(
          json['file_upload'],
          'ChatSessionChatkitConfiguration.file_upload',
        ),
      ),
      history: ChatSessionHistory.fromJson(
        requireJsonObject(
          json['history'],
          'ChatSessionChatkitConfiguration.history',
        ),
      ),
    );
  }

  /// Automatic thread titling preferences.
  final ChatSessionAutomaticThreadTitling automaticThreadTitling;

  /// Upload settings for the session.
  final ChatSessionFileUpload fileUpload;

  /// History retention configuration.
  final ChatSessionHistory history;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'automatic_thread_titling': automaticThreadTitling.toJson(),
    'file_upload': fileUpload.toJson(),
    'history': history.toJson(),
  };

  @override
  String toString() => 'ChatSessionChatkitConfiguration(...)';

  /// Copies this value, retaining fields that are omitted.
  ChatSessionChatkitConfiguration copyWith({
    ChatSessionAutomaticThreadTitling? automaticThreadTitling,
    ChatSessionFileUpload? fileUpload,
    ChatSessionHistory? history,
  }) => ChatSessionChatkitConfiguration(
    automaticThreadTitling:
        automaticThreadTitling ?? this.automaticThreadTitling,
    fileUpload: fileUpload ?? this.fileUpload,
    history: history ?? this.history,
    additionalProperties: freezeJsonObject(additionalProperties),
  );
}

/// Automatic thread titling configuration.
@immutable
class ChatSessionAutomaticThreadTitling {
  /// Creates a [ChatSessionAutomaticThreadTitling].
  const ChatSessionAutomaticThreadTitling({
    this.additionalProperties = const {},
    required this.enabled,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSessionAutomaticThreadTitling] from JSON.
  factory ChatSessionAutomaticThreadTitling.fromJson(
    Map<String, dynamic> json,
  ) {
    return ChatSessionAutomaticThreadTitling(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'enabled'}.contains(e.key)) e.key: e.value,
      }),
      enabled: requireJsonBool(
        json['enabled'],
        'ChatSessionAutomaticThreadTitling.enabled',
      ),
    );
  }

  /// Whether automatic thread titling is enabled.
  final bool enabled;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'enabled': enabled,
  };

  @override
  String toString() => 'ChatSessionAutomaticThreadTitling(enabled: $enabled)';

  /// Copies this value, retaining fields that are omitted.
  ChatSessionAutomaticThreadTitling copyWith({bool? enabled}) =>
      ChatSessionAutomaticThreadTitling(
        enabled: enabled ?? this.enabled,
        additionalProperties: freezeJsonObject(additionalProperties),
      );
}

/// File upload settings for a session.
@immutable
class ChatSessionFileUpload {
  /// Creates a [ChatSessionFileUpload].
  const ChatSessionFileUpload({
    this.additionalProperties = const {},
    required this.enabled,
    this.maxFileSize,
    this.maxFiles,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSessionFileUpload] from JSON.
  factory ChatSessionFileUpload.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('max_files') || !json.containsKey('max_file_size')) {
      throw const FormatException('Incomplete ChatSessionFileUpload');
    }
    return ChatSessionFileUpload(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {
                'enabled',
                'max_file_size',
                'max_files',
              }.contains(e.key) ||
              (e.key == 'max_file_size' &&
                  e.value is! int &&
                  e.value != null) ||
              (e.key == 'max_files' && e.value is! int && e.value != null))
            e.key: e.value,
      }),
      enabled: requireJsonBool(
        json['enabled'],
        'ChatSessionFileUpload.enabled',
      ),
      maxFileSize: json['max_file_size'] is int
          ? json['max_file_size'] as int
          : null,
      maxFiles: json['max_files'] is int ? json['max_files'] as int : null,
    );
  }

  /// Indicates if uploads are enabled for the session.
  final bool enabled;

  /// Maximum upload size in megabytes.
  final int? maxFileSize;

  /// Maximum number of uploads allowed during the session.
  final int? maxFiles;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'enabled': enabled,
    if (!additionalProperties.containsKey('max_file_size'))
      'max_file_size': maxFileSize,
    if (!additionalProperties.containsKey('max_files')) 'max_files': maxFiles,
  };

  @override
  String toString() => 'ChatSessionFileUpload(enabled: $enabled)';

  /// Copies this value, retaining fields that are omitted.
  ChatSessionFileUpload copyWith({
    bool? enabled,
    Object? maxFileSize = unsetCopyWithValue,
    Object? maxFiles = unsetCopyWithValue,
  }) => ChatSessionFileUpload(
    enabled: enabled ?? this.enabled,
    maxFileSize: identical(maxFileSize, unsetCopyWithValue)
        ? this.maxFileSize
        : maxFileSize as int?,
    maxFiles: identical(maxFiles, unsetCopyWithValue)
        ? this.maxFiles
        : maxFiles as int?,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if ((e.key != 'max_file_size' ||
                identical(maxFileSize, unsetCopyWithValue)) &&
            (e.key != 'max_files' || identical(maxFiles, unsetCopyWithValue)))
          e.key: e.value,
    }),
  );
}

/// History retention settings for a session.
@immutable
class ChatSessionHistory {
  /// Creates a [ChatSessionHistory].
  const ChatSessionHistory({
    this.additionalProperties = const {},
    required this.enabled,
    this.recentThreads,
  });

  /// Additional values retained on receipt, including unfamiliar metadata.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [ChatSessionHistory] from JSON.
  factory ChatSessionHistory.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('recent_threads')) {
      throw const FormatException('Incomplete ChatSessionHistory');
    }
    return ChatSessionHistory(
      additionalProperties: freezeJsonObject({
        for (final e in json.entries)
          if (!const {'enabled', 'recent_threads'}.contains(e.key) ||
              (e.key == 'recent_threads' && e.value is! int && e.value != null))
            e.key: e.value,
      }),
      enabled: requireJsonBool(json['enabled'], 'ChatSessionHistory.enabled'),
      recentThreads: json['recent_threads'] is int
          ? json['recent_threads'] as int
          : null,
    );
  }

  /// Indicates if chat history is persisted for the session.
  final bool enabled;

  /// Number of prior threads surfaced in history views.
  final int? recentThreads;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'enabled': enabled,
    if (!additionalProperties.containsKey('recent_threads'))
      'recent_threads': recentThreads,
  };

  @override
  String toString() => 'ChatSessionHistory(enabled: $enabled)';

  /// Copies this value, retaining fields that are omitted.
  ChatSessionHistory copyWith({
    bool? enabled,
    Object? recentThreads = unsetCopyWithValue,
  }) => ChatSessionHistory(
    enabled: enabled ?? this.enabled,
    recentThreads: identical(recentThreads, unsetCopyWithValue)
        ? this.recentThreads
        : recentThreads as int?,
    additionalProperties: freezeJsonObject({
      for (final e in additionalProperties.entries)
        if (e.key != 'recent_threads' ||
            identical(recentThreads, unsetCopyWithValue))
          e.key: e.value,
    }),
  );
}

/// Session lifecycle status.
enum ChatSessionStatus {
  /// Session is active.
  active._('active'),

  /// Session has expired.
  expired._('expired'),

  /// Session was cancelled.
  cancelled._('cancelled'),

  /// A status introduced by a newer server.
  unknown._('unknown');

  const ChatSessionStatus._(this._value);

  /// Creates from JSON string.
  factory ChatSessionStatus.fromJson(String json) {
    return values.firstWhere((e) => e._value == json, orElse: () => unknown);
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}
