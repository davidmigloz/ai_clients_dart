import 'package:meta/meta.dart';

import '../../common/json_helpers.dart';
import 'experimental_reasoning.dart';
import 'reasoning_context.dart';
import 'reasoning_effort.dart';
import 'reasoning_mode.dart';
import 'reasoning_summary.dart';

/// Configuration for reasoning models.
@immutable
class ReasoningConfig {
  /// The reasoning effort level.
  final ReasoningEffort? effort;

  /// Legacy `generate_summary` value. Prefer [summary] for new requests.
  /// This field stays independent so replay preserves either spelling.
  final ReasoningSummary? generateSummary;

  /// How to summarize the reasoning.
  final ReasoningSummary? summary;

  /// Controls which reasoning items are rendered back to the model on later
  /// turns. When returned on a response, this is the effective reasoning
  /// context mode used for the response.
  final ReasoningContext? context;

  /// Controls the reasoning execution mode for the request.
  ///
  /// When returned on a response, this is the effective execution mode.
  final ReasoningMode? mode;

  /// Experimental controls including persistent reasoning.
  final ExperimentalReasoning? experimental;

  // Preserve explicit nulls and future spelling without inventing 'unknown'.
  final String? _originalSummary;
  final bool _explicitNull;

  /// Creates a [ReasoningConfig].
  const ReasoningConfig({
    this.effort,
    this.summary,
    this.generateSummary,
    this.context,
    this.mode,
    this.experimental,
  }) : _originalSummary = null,
       _explicitNull = false;

  ReasoningConfig._decoded({
    required this.effort,
    required this.summary,
    required String? legacy,
    required bool present,
    required this.context,
    required this.mode,
    required this.experimental,
  }) : generateSummary = legacy == null
           ? null
           : ReasoningSummary.fromJson(legacy),
       _originalSummary = legacy,
       _explicitNull = present && legacy == null;

  String? get _legacy => _originalSummary ?? generateSummary?.toJson();

  /// Creates a [ReasoningConfig] from JSON.
  factory ReasoningConfig.fromJson(Map<String, dynamic> json) {
    return ReasoningConfig._decoded(
      present: json.containsKey('generate_summary'),
      legacy: optionalJsonString(
        json,
        'generate_summary',
        'ReasoningConfig',
        nullable: true,
      ),
      effort: json['effort'] != null
          ? ReasoningEffort.fromJson(json['effort'] as String)
          : null,
      summary: json['summary'] != null
          ? ReasoningSummary.fromJson(json['summary'] as String)
          : null,
      context: json['context'] != null
          ? ReasoningContext.fromJson(json['context'] as String)
          : null,
      experimental: json.containsKey('experimental')
          ? ExperimentalReasoning.fromJson(
              requireJsonObject(
                json['experimental'],
                'ReasoningConfig.experimental',
              ),
            )
          : null,
      mode: json['mode'] != null
          ? ReasoningMode.fromJson(json['mode'] as String)
          : null,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (effort != null) 'effort': effort!.toJson(),
    if (generateSummary != null || _explicitNull) 'generate_summary': _legacy,
    if (summary != null) 'summary': summary!.toJson(),
    if (context != null) 'context': context!.toJson(),
    if (mode != null) 'mode': mode!.toJson(),
    if (experimental != null) 'experimental': experimental!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReasoningConfig &&
          runtimeType == other.runtimeType &&
          effort == other.effort &&
          summary == other.summary &&
          _legacy == other._legacy &&
          _explicitNull == other._explicitNull &&
          context == other.context &&
          mode == other.mode &&
          experimental == other.experimental;

  @override
  int get hashCode => Object.hash(
    effort,
    summary,
    _legacy,
    _explicitNull,
    context,
    mode,
    experimental,
  );

  @override
  String toString() =>
      'ReasoningConfig(effort: $effort, summary: $summary, generateSummary: $generateSummary, context: $context, mode: $mode, experimental: ${experimental != null})';
}
