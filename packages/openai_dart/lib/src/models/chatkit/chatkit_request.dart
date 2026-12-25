import 'package:meta/meta.dart';

import '../common/json_helpers.dart';

int _positive(int value, String key, {int? max}) {
  if (value < 1 || max != null && value > max) {
    throw FormatException('Invalid ChatKit $key');
  }
  return value;
}

Map<String, dynamic> _state(Map<String, dynamic> values) {
  if (values.length > 64) {
    throw const FormatException('Too many workflow variables');
  }
  for (final e in values.entries) {
    final v = e.value;
    if (e.key.runes.length > 64 ||
        !(v is String && v.runes.length <= 10485760 ||
            v is bool ||
            v is num && v.isFinite)) {
      throw const FormatException('Invalid ChatKit workflow variable');
    }
  }
  return freezeFiniteJsonObject(values, 'Workflow variables');
}

/// Request to create a new ChatKit session.
///
/// ## Example
///
/// ```dart
/// final session = await client.chatkit.sessions.create(
///   CreateChatSessionRequest(
///     workflow: WorkflowParam(id: 'workflow-abc'),
///     user: 'user-123',
///     expiresAfter: 600, // 10 minutes
///   ),
/// );
/// ```
@immutable
class CreateChatSessionRequest {
  /// Creates a [CreateChatSessionRequest].
  const CreateChatSessionRequest({
    required this.workflow,
    required this.user,
    this.expiresAfter,
    this.rateLimits,
    this.chatkitConfiguration,
  });

  /// Workflow that powers the session.
  final WorkflowParam workflow;

  /// A free-form string that identifies your end user.
  final String user;

  /// Optional override for session expiration timing in seconds from creation.
  ///
  /// Defaults to 10 minutes.
  final int? expiresAfter;

  /// Optional override for per-minute request limits.
  ///
  /// When omitted, defaults to 10.
  final RateLimitsParam? rateLimits;

  /// Optional overrides for ChatKit runtime configuration features.
  final ChatkitConfigurationParam? chatkitConfiguration;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'workflow': workflow.toJson(),
    'user': user.isNotEmpty
        ? user
        : throw const FormatException('Expected a ChatKit user'),
    if (expiresAfter != null)
      'expires_after': {
        'anchor': 'created_at',
        'seconds': _positive(expiresAfter!, 'expiry', max: 600),
      },
    if (rateLimits != null) 'rate_limits': rateLimits!.toJson(),
    if (chatkitConfiguration != null)
      'chatkit_configuration': chatkitConfiguration!.toJson(),
  };

  @override
  String toString() => 'CreateChatSessionRequest([REDACTED])';
}

/// Workflow parameter for creating a session.
@immutable
class WorkflowParam {
  /// Creates a [WorkflowParam].
  const WorkflowParam({
    required this.id,
    this.version,
    this.stateVariables,
    this.tracing,
  });

  /// Identifier of the workflow.
  final String id;

  /// Specific workflow version to use.
  final String? version;

  /// State variable key-value pairs to apply when invoking the workflow.
  final Map<String, dynamic>? stateVariables;

  /// Tracing configuration.
  final TracingParam? tracing;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    if (version != null) 'version': version,
    if (stateVariables != null) 'state_variables': _state(stateVariables!),
    if (tracing != null) 'tracing': tracing!.toJson(),
  };

  @override
  String toString() => 'WorkflowParam(id: $id)';
}

/// Tracing parameter.
@immutable
class TracingParam {
  /// Creates a [TracingParam].
  const TracingParam({this.enabled});

  /// Whether tracing is enabled.
  final bool? enabled;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'enabled': ?enabled};

  @override
  String toString() => 'TracingParam(enabled: $enabled)';
}

/// Rate limits parameter.
@immutable
class RateLimitsParam {
  /// Creates a [RateLimitsParam].
  const RateLimitsParam({this.maxRequestsPer1Minute});

  /// Maximum allowed requests per one-minute window.
  final int? maxRequestsPer1Minute;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (maxRequestsPer1Minute != null)
      'max_requests_per_1_minute': _positive(
        maxRequestsPer1Minute!,
        'rate limit',
      ),
  };

  @override
  String toString() =>
      'RateLimitsParam(maxRequestsPer1Minute: $maxRequestsPer1Minute)';
}

/// ChatKit configuration parameter.
@immutable
class ChatkitConfigurationParam {
  /// Creates a [ChatkitConfigurationParam].
  const ChatkitConfigurationParam({
    this.automaticThreadTitling,
    this.fileUpload,
    this.history,
  });

  /// Configuration for automatic thread titling.
  final AutomaticThreadTitlingParam? automaticThreadTitling;

  /// Configuration for file upload.
  final FileUploadParam? fileUpload;

  /// Configuration for chat history retention.
  final HistoryParam? history;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (automaticThreadTitling != null)
      'automatic_thread_titling': automaticThreadTitling!.toJson(),
    if (fileUpload != null) 'file_upload': fileUpload!.toJson(),
    if (history != null) 'history': history!.toJson(),
  };

  @override
  String toString() => 'ChatkitConfigurationParam(...)';
}

/// Automatic thread titling parameter.
@immutable
class AutomaticThreadTitlingParam {
  /// Creates an [AutomaticThreadTitlingParam].
  const AutomaticThreadTitlingParam({this.enabled});

  /// Whether automatic thread titling is enabled.
  final bool? enabled;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'enabled': ?enabled};

  @override
  String toString() => 'AutomaticThreadTitlingParam(enabled: $enabled)';
}

/// File upload parameter.
@immutable
class FileUploadParam {
  /// Creates a [FileUploadParam].
  const FileUploadParam({this.enabled, this.maxFileSize, this.maxFiles});

  /// Whether file uploads are enabled.
  final bool? enabled;

  /// Maximum file size in megabytes.
  final int? maxFileSize;

  /// Maximum number of files allowed.
  final int? maxFiles;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'enabled': ?enabled,
    if (maxFileSize != null)
      'max_file_size': _positive(maxFileSize!, 'file size', max: 512),
    if (maxFiles != null) 'max_files': _positive(maxFiles!, 'file count'),
  };

  @override
  String toString() => 'FileUploadParam(enabled: $enabled)';
}

/// History parameter.
@immutable
class HistoryParam {
  /// Creates a [HistoryParam].
  const HistoryParam({this.enabled, this.recentThreads});

  /// Whether chat history is persisted.
  final bool? enabled;

  /// Number of prior threads to surface in history views.
  final int? recentThreads;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'enabled': ?enabled,
    if (recentThreads != null)
      'recent_threads': _positive(recentThreads!, 'history size'),
  };

  @override
  String toString() => 'HistoryParam(enabled: $enabled)';
}
