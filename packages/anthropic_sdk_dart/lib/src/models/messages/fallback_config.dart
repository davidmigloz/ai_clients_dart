import 'package:meta/meta.dart';

import '../beta/config/output_config.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../metadata/speed.dart';
import '../metadata/stop_reason.dart';
import 'thinking_config.dart';

/// One entry in the `fallbacks` chain on a message create request.
///
/// [model] is required. The four override fields ([maxTokens], [thinking],
/// [outputConfig], and [speed]) replace the corresponding top-level field for
/// this attempt only and are validated as if the request were made to [model].
///
/// With `server-side-fallback-2026-07-01`, omitted overrides inherit where
/// supported. Use the clear flags to send explicit nulls. Output settings
/// merge field by field. Unknown keys are preserved in [extra] for replay,
/// but the current API rejects undeclared fields.
@immutable
class FallbackConfigV2 {
  /// The fallback model to attempt.
  final String model;

  /// Overrides the top-level `max_tokens` for this fallback attempt only.
  final int? maxTokens;

  /// Overrides the top-level extended thinking configuration for this
  /// fallback attempt only.
  final ThinkingConfig? thinking;

  /// Overrides the top-level output behavior configuration for this fallback
  /// attempt only.
  final OutputConfig? outputConfig;

  /// Overrides the top-level inference speed mode for this fallback attempt
  /// only.
  final Speed? speed;

  /// Undeclared keys preserved for forward compatibility.
  final Map<String, dynamic>? extra;

  /// Use the fallback model’s default thinking type where supported.
  final bool clearThinking;

  /// Reset all inherited output settings.
  final bool clearOutputConfig;

  /// Use standard speed even when the primary request uses fast mode.
  final bool clearSpeed;

  /// Creates a [FallbackConfigV2].
  ///
  /// A supplied value takes precedence over its corresponding clear flag.
  /// Leave both unset to omit the key. Clear flags send JSON null for
  /// server-side fallback resets.
  const FallbackConfigV2({
    required this.model,
    this.maxTokens,
    this.thinking,
    this.outputConfig,
    this.speed,
    this.extra,
    bool clearThinking = false,
    bool clearOutputConfig = false,
    bool clearSpeed = false,
  }) : clearThinking = thinking == null && clearThinking,
       clearOutputConfig = outputConfig == null && clearOutputConfig,
       clearSpeed = speed == null && clearSpeed;

  /// JSON keys backed by a declared, typed field on this class.
  static const _knownKeys = {
    'model',
    'max_tokens',
    'thinking',
    'output_config',
    'speed',
  };

  /// Creates a [FallbackConfigV2] from JSON.
  factory FallbackConfigV2.fromJson(Map<String, dynamic> json) {
    final extraEntries = {
      for (final key in json.keys)
        if (!_knownKeys.contains(key)) key: json[key],
    };
    return FallbackConfigV2(
      model: json['model'] as String,
      maxTokens: json['max_tokens'] as int?,
      clearThinking: json.containsKey('thinking') && json['thinking'] == null,
      thinking: json['thinking'] != null
          ? ThinkingConfig.fromJson(json['thinking'] as Map<String, dynamic>)
          : null,
      clearOutputConfig:
          json.containsKey('output_config') && json['output_config'] == null,
      outputConfig: json['output_config'] != null
          ? OutputConfig.fromJson(json['output_config'] as Map<String, dynamic>)
          : null,
      clearSpeed: json.containsKey('speed') && json['speed'] == null,
      speed: json['speed'] != null
          ? Speed.fromJson(json['speed'] as String)
          : null,
      extra: extraEntries.isEmpty ? null : copyJsonObject(extraEntries),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    // Spread only undeclared keys so `extra` can never emit or override a
    // declared field (e.g. a stray `max_tokens` in `extra` when the typed
    // `maxTokens` is null).
    if (extra != null)
      for (final key in extra!.keys)
        if (!_knownKeys.contains(key)) key: extra![key],
    'model': model,
    if (maxTokens != null) 'max_tokens': maxTokens,
    if (thinking != null || clearThinking) 'thinking': thinking?.toJson(),
    if (outputConfig != null || clearOutputConfig)
      'output_config': outputConfig?.toJson(),
    if (speed != null || clearSpeed) 'speed': speed?.toJson(),
  };

  /// Creates a copy with replaced values.
  ///
  /// Omit a setting to keep its state. Passing null alone removes the
  /// override. Set the clear flag to true to reset an inherited setting,
  /// or false to remove a reset. An explicit non-null value wins.
  FallbackConfigV2 copyWith({
    String? model,
    Object? maxTokens = unsetCopyWithValue,
    Object? thinking = unsetCopyWithValue,
    bool? clearThinking,
    Object? outputConfig = unsetCopyWithValue,
    bool? clearOutputConfig,
    Object? speed = unsetCopyWithValue,
    bool? clearSpeed,
    Object? extra = unsetCopyWithValue,
  }) {
    return FallbackConfigV2(
      model: model ?? this.model,
      maxTokens: maxTokens == unsetCopyWithValue
          ? this.maxTokens
          : maxTokens as int?,
      thinking: thinking == unsetCopyWithValue
          ? (clearThinking == true ? null : this.thinking)
          : thinking as ThinkingConfig?,
      clearThinking:
          clearThinking ??
          (thinking == unsetCopyWithValue && this.clearThinking),
      outputConfig: outputConfig == unsetCopyWithValue
          ? (clearOutputConfig == true ? null : this.outputConfig)
          : outputConfig as OutputConfig?,
      clearOutputConfig:
          clearOutputConfig ??
          (outputConfig == unsetCopyWithValue && this.clearOutputConfig),
      speed: speed == unsetCopyWithValue
          ? (clearSpeed == true ? null : this.speed)
          : speed as Speed?,
      clearSpeed:
          clearSpeed ?? (speed == unsetCopyWithValue && this.clearSpeed),
      extra: extra == unsetCopyWithValue
          ? this.extra
          : copyWithMap<String, dynamic>(extra),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FallbackConfigV2 &&
          runtimeType == other.runtimeType &&
          model == other.model &&
          maxTokens == other.maxTokens &&
          clearThinking == other.clearThinking &&
          thinking == other.thinking &&
          clearOutputConfig == other.clearOutputConfig &&
          outputConfig == other.outputConfig &&
          clearSpeed == other.clearSpeed &&
          speed == other.speed &&
          mapsDeepEqual(extra, other.extra);

  @override
  int get hashCode => Object.hash(
    clearThinking,
    clearOutputConfig,
    clearSpeed,
    model,
    maxTokens,
    thinking,
    outputConfig,
    speed,
    mapDeepHashCode(extra),
  );

  @override
  String toString() =>
      'FallbackConfigV2(clearThinking: $clearThinking, clearOutputConfig: $clearOutputConfig, clearSpeed: $clearSpeed, '
      'model: $model, maxTokens: $maxTokens, '
      'thinking: $thinking, outputConfig: $outputConfig, speed: $speed, '
      'extra: ${extra?.length})';
}

/// The `fallbacks` request field: either an explicit ordered chain of
/// [FallbackConfigV2] attempts (1-3 items), or the literal string
/// `"default"` requesting the model's server-defined default fallback
/// configuration.
///
/// Requires the `server-side-fallback-2026-07-01` beta header to use the
/// `"default"` form.
sealed class FallbacksParam {
  const FallbacksParam();

  /// An explicit ordered chain of fallback attempts.
  const factory FallbacksParam.list(List<FallbackConfigV2> fallbacks) =
      FallbacksList;

  /// Requests the model's server-defined default fallback configuration.
  const factory FallbacksParam.defaultMode() = FallbacksDefault;

  /// Creates a [FallbacksParam] from JSON.
  ///
  /// A JSON list becomes a [FallbacksList]; the literal string `"default"`
  /// becomes a [FallbacksDefault].
  factory FallbacksParam.fromJson(dynamic json) {
    if (json is List) {
      return FallbacksList(
        json
            .map((e) => FallbackConfigV2.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    if (json == 'default') {
      return const FallbacksDefault();
    }
    throw FormatException(
      'FallbacksParam: expected a List or the string "default", '
      'got ${json.runtimeType}',
    );
  }

  /// Converts to JSON.
  dynamic toJson();
}

/// An explicit ordered chain of fallback attempts.
@immutable
class FallbacksList extends FallbacksParam {
  /// The fallback chain (1-3 items).
  final List<FallbackConfigV2> fallbacks;

  /// Creates a [FallbacksList].
  const FallbacksList(this.fallbacks);

  @override
  List<Map<String, dynamic>> toJson() =>
      fallbacks.map((e) => e.toJson()).toList();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FallbacksList &&
          runtimeType == other.runtimeType &&
          listsEqual(fallbacks, other.fallbacks);

  @override
  int get hashCode => listHash(fallbacks);

  @override
  String toString() => 'FallbacksList(fallbacks: $fallbacks)';
}

/// Requests the model's server-defined default fallback configuration.
@immutable
class FallbacksDefault extends FallbacksParam {
  /// Creates a [FallbacksDefault].
  const FallbacksDefault();

  @override
  String toJson() => 'default';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FallbacksDefault && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'FallbacksDefault()';
}

/// Identifies one hop of a fallback transition.
///
/// Used by both request and response fallback blocks.
@immutable
class FallbackHopInfo {
  /// The model for this hop.
  final String model;

  /// Creates a [FallbackHopInfo].
  const FallbackHopInfo({required this.model});

  /// Creates a [FallbackHopInfo] from JSON.
  factory FallbackHopInfo.fromJson(Map<String, dynamic> json) {
    return FallbackHopInfo(model: json['model'] as String);
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'model': model};

  /// Creates a copy with replaced values.
  FallbackHopInfo copyWith({String? model}) {
    return FallbackHopInfo(model: model ?? this.model);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FallbackHopInfo &&
          runtimeType == other.runtimeType &&
          model == other.model;

  @override
  int get hashCode => model.hashCode;

  @override
  String toString() => 'FallbackHopInfo(model: $model)';
}

/// What caused the `from` model to hand over at a fallback hop.
///
/// Currently the only trigger is a policy refusal by the `from` model.
@immutable
class FallbackRefusalTrigger {
  /// The raw policy-category string from the API.
  ///
  /// Preserved for round-trip fidelity — unrecognized categories are stored
  /// verbatim and serialized back unchanged. `null` when the refusal doesn't
  /// map to a named category.
  final String? rawCategory;

  /// The parsed policy category that triggered the `from` model's refusal at
  /// this hop, derived from [rawCategory].
  ///
  /// `null` when [rawCategory] is `null`. Same vocabulary as
  /// `stop_details.category`.
  RefusalCategory? get category =>
      rawCategory == null ? null : RefusalCategory.fromJson(rawCategory!);

  /// Object type. Always "refusal".
  String get type => 'refusal';

  /// Creates a [FallbackRefusalTrigger].
  const FallbackRefusalTrigger({this.rawCategory});

  /// Creates a [FallbackRefusalTrigger] from JSON.
  factory FallbackRefusalTrigger.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type != 'refusal') {
      throw FormatException(
        'FallbackRefusalTrigger: expected type "refusal", got "$type"',
      );
    }
    if (!json.containsKey('category')) {
      throw const FormatException(
        'FallbackRefusalTrigger: missing required field "category"',
      );
    }
    return FallbackRefusalTrigger(rawCategory: json['category'] as String?);
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {'type': type, 'category': rawCategory};

  /// Creates a copy with replaced values.
  FallbackRefusalTrigger copyWith({Object? rawCategory = unsetCopyWithValue}) {
    return FallbackRefusalTrigger(
      rawCategory: rawCategory == unsetCopyWithValue
          ? this.rawCategory
          : rawCategory as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FallbackRefusalTrigger &&
          runtimeType == other.runtimeType &&
          rawCategory == other.rawCategory;

  @override
  int get hashCode => rawCategory.hashCode;

  @override
  String toString() =>
      'FallbackRefusalTrigger(category: $category, rawCategory: $rawCategory)';
}
