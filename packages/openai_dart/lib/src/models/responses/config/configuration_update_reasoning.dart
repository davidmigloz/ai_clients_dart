import 'package:meta/meta.dart';

import '../../common/copy_with_sentinel.dart';
import '../../common/json_helpers.dart';
import 'experimental_reasoning.dart';
import 'reasoning_effort.dart';

/// Reasoning fields that can be changed by a configuration update item.
///
/// Update [effort], the [experimental] settings, or both fields where compatible.
@immutable
class ConfigurationUpdateReasoning {
  /// The reasoning effort for subsequent responses.
  final ReasoningEffort? effort;

  /// Experimental controls applied by the configuration update.
  final ExperimentalReasoning? experimental;

  /// Creates a [ConfigurationUpdateReasoning].
  const ConfigurationUpdateReasoning({this.effort, this.experimental});

  /// Creates a [ConfigurationUpdateReasoning] from JSON.
  factory ConfigurationUpdateReasoning.fromJson(
    Map<String, dynamic> json, {
    String context = 'ConfigurationUpdateReasoning',
  }) {
    final effort = optionalJsonString(json, 'effort', context, nullable: true);
    return ConfigurationUpdateReasoning(
      effort: effort == null ? null : ReasoningEffort.fromJson(effort),
      experimental: json.containsKey('experimental')
          ? ExperimentalReasoning.fromJson(
              requireJsonObject(json['experimental'], '$context.experimental'),
            )
          : null,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (effort != null) 'effort': effort!.toJson(),
    if (experimental != null) 'experimental': experimental!.toJson(),
  };

  /// Copies the configuration; explicit null clears [effort].
  ConfigurationUpdateReasoning copyWith({
    Object? effort = unsetCopyWithValue,
    Object? experimental = unsetCopyWithValue,
  }) => ConfigurationUpdateReasoning(
    effort: effort == unsetCopyWithValue
        ? this.effort
        : effort as ReasoningEffort?,
    experimental: experimental == unsetCopyWithValue
        ? this.experimental
        : experimental as ExperimentalReasoning?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConfigurationUpdateReasoning &&
          runtimeType == other.runtimeType &&
          effort == other.effort &&
          experimental == other.experimental;

  @override
  int get hashCode => experimental == null
      ? effort.hashCode
      : Object.hash(effort, experimental);

  @override
  String toString() =>
      'ConfigurationUpdateReasoning(effort: $effort, experimental: ${experimental != null})';
}
