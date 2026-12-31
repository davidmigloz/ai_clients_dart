import 'package:meta/meta.dart';

import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import 'token_task_budget.dart';

/// Response effort level for model generation.
enum EffortLevel {
  /// Minimal effort.
  low('low'),

  /// Balanced effort.
  medium('medium'),

  /// Higher effort.
  high('high'),

  /// Between high and maximum effort.
  xhigh('xhigh'),

  /// Maximum effort.
  max('max');

  const EffortLevel(this.value);

  /// JSON value for this level.
  final String value;

  /// Parses [EffortLevel] from JSON.
  static EffortLevel fromJson(String value) => switch (value) {
    'low' => EffortLevel.low,
    'medium' => EffortLevel.medium,
    'high' => EffortLevel.high,
    'xhigh' => EffortLevel.xhigh,
    'max' => EffortLevel.max,
    _ => throw FormatException('Unknown EffortLevel: $value'),
  };

  /// Converts to JSON.
  String toJson() => value;
}

/// Configuration for model output behavior.
@immutable
class OutputConfig {
  /// Optional effort setting for response depth and latency tradeoff.
  final EffortLevel? effort;

  /// Optional structured output format configuration.
  final JsonOutputFormat? format;

  /// Optional token-based task budget for managed-agents compaction.
  final TokenTaskBudget? taskBudget;

  /// Use the fallback model’s default effort.
  final bool clearEffort;

  /// Run the fallback without a structured format.
  final bool clearFormat;

  /// Run the fallback without an inherited task budget.
  final bool clearTaskBudget;

  /// Creates an [OutputConfig].
  ///
  /// A supplied value takes precedence over its corresponding clear flag.
  /// Leave both unset to omit the key. Clear flags send JSON null for
  /// server-side fallback resets.
  const OutputConfig({
    this.effort,
    this.format,
    this.taskBudget,
    bool clearEffort = false,
    bool clearFormat = false,
    bool clearTaskBudget = false,
  }) : clearEffort = effort == null && clearEffort,
       clearFormat = format == null && clearFormat,
       clearTaskBudget = taskBudget == null && clearTaskBudget;

  /// Creates an [OutputConfig] from JSON.
  factory OutputConfig.fromJson(Map<String, dynamic> json) {
    return OutputConfig(
      clearEffort: json.containsKey('effort') && json['effort'] == null,
      effort: json['effort'] != null
          ? EffortLevel.fromJson(json['effort'] as String)
          : null,
      clearFormat: json.containsKey('format') && json['format'] == null,
      format: json['format'] != null
          ? JsonOutputFormat.fromJson(json['format'] as Map<String, dynamic>)
          : null,
      clearTaskBudget:
          json.containsKey('task_budget') && json['task_budget'] == null,
      taskBudget: json['task_budget'] != null
          ? TokenTaskBudget.fromJson(
              json['task_budget'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (effort != null || clearEffort) 'effort': effort?.toJson(),
    if (format != null || clearFormat) 'format': format?.toJson(),
    if (taskBudget != null || clearTaskBudget)
      'task_budget': taskBudget?.toJson(),
  };

  /// Creates a copy with replaced values.
  ///
  /// Omit a setting to keep its state. Passing null alone removes the
  /// override. Set the clear flag to true to reset an inherited setting,
  /// or false to remove a reset. An explicit non-null value wins.
  OutputConfig copyWith({
    Object? effort = unsetCopyWithValue,
    bool? clearEffort,
    Object? format = unsetCopyWithValue,
    bool? clearFormat,
    Object? taskBudget = unsetCopyWithValue,
    bool? clearTaskBudget,
  }) {
    return OutputConfig(
      effort: effort == unsetCopyWithValue
          ? (clearEffort == true ? null : this.effort)
          : effort as EffortLevel?,
      clearEffort:
          clearEffort ?? (effort == unsetCopyWithValue && this.clearEffort),
      format: format == unsetCopyWithValue
          ? (clearFormat == true ? null : this.format)
          : format as JsonOutputFormat?,
      clearFormat:
          clearFormat ?? (format == unsetCopyWithValue && this.clearFormat),
      taskBudget: taskBudget == unsetCopyWithValue
          ? (clearTaskBudget == true ? null : this.taskBudget)
          : taskBudget as TokenTaskBudget?,
      clearTaskBudget:
          clearTaskBudget ??
          (taskBudget == unsetCopyWithValue && this.clearTaskBudget),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OutputConfig &&
          runtimeType == other.runtimeType &&
          clearEffort == other.clearEffort &&
          effort == other.effort &&
          clearFormat == other.clearFormat &&
          format == other.format &&
          clearTaskBudget == other.clearTaskBudget &&
          taskBudget == other.taskBudget;

  @override
  int get hashCode => Object.hash(
    clearEffort,
    clearFormat,
    clearTaskBudget,
    effort,
    format,
    taskBudget,
  );

  @override
  String toString() =>
      'OutputConfig(clearEffort: $clearEffort, clearFormat: $clearFormat, clearTaskBudget: $clearTaskBudget, '
      'effort: $effort, format: $format, taskBudget: $taskBudget)';
}

/// JSON schema output format for structured outputs.
@immutable
class JsonOutputFormat {
  /// The type (always "json_schema").
  final String type;

  /// The JSON schema for the output.
  final Map<String, dynamic> schema;

  /// Creates a [JsonOutputFormat].
  const JsonOutputFormat({this.type = 'json_schema', required this.schema});

  /// Creates a [JsonOutputFormat] from JSON.
  factory JsonOutputFormat.fromJson(Map<String, dynamic> json) {
    return JsonOutputFormat(
      type: json['type'] as String? ?? 'json_schema',
      schema: copyJsonObject(json['schema']),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'type': type, 'schema': schema};

  /// Creates a copy with replaced values.
  JsonOutputFormat copyWith({String? type, Map<String, dynamic>? schema}) {
    return JsonOutputFormat(
      type: type ?? this.type,
      schema: schema ?? this.schema,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JsonOutputFormat &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          mapsDeepEqual(schema, other.schema);

  @override
  int get hashCode => Object.hash(type, mapDeepHashCode(schema));

  @override
  String toString() =>
      'JsonOutputFormat(type: $type, schema: ${schema.length} fields)';
}
