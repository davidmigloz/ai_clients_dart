import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// Reason for the model to stop generating content.
enum StopReason {
  /// The model reached a natural stopping point.
  endTurn('end_turn'),

  /// The model reached the maximum number of tokens.
  maxTokens('max_tokens'),

  /// The model encountered a stop sequence.
  stopSequence('stop_sequence'),

  /// The model is invoking a tool.
  toolUse('tool_use'),

  /// The model paused mid-turn for continuation.
  pauseTurn('pause_turn'),

  /// The model compacted prior context (beta compaction flows).
  compaction('compaction'),

  /// The model exceeded the context window.
  modelContextWindowExceeded('model_context_window_exceeded'),

  /// The model refused to generate content.
  refusal('refusal'),

  /// The server reached the configured time limit (resumption beta).
  serverTimeout('server_timeout'),

  /// Generation stopped without satisfying the requested schema.
  schemaEnforcementFailed('schema_enforcement_failed'),

  /// A stop reason introduced by the service after this SDK release.
  unknown('unknown');

  const StopReason(this.value);

  /// JSON value for the stop reason.
  final String value;

  /// Converts a string to [StopReason].
  static StopReason fromJson(String value) => switch (value) {
    'end_turn' => StopReason.endTurn,
    'max_tokens' => StopReason.maxTokens,
    'stop_sequence' => StopReason.stopSequence,
    'tool_use' => StopReason.toolUse,
    'pause_turn' => StopReason.pauseTurn,
    'compaction' => StopReason.compaction,
    'model_context_window_exceeded' => StopReason.modelContextWindowExceeded,
    'server_timeout' => StopReason.serverTimeout,
    'schema_enforcement_failed' => StopReason.schemaEnforcementFailed,
    'refusal' => StopReason.refusal,
    _ => StopReason.unknown,
  };

  /// Converts to JSON string.
  String toJson() => value;
}

/// Policy category that triggered a refusal.
enum RefusalCategory {
  /// Unknown category (forward compatibility for unrecognized values).
  unknown('unknown'),

  /// Cyber-related policy category.
  cyber('cyber'),

  /// Bio-related policy category.
  bio('bio'),

  /// Frontier-LLM policy category.
  frontierLlm('frontier_llm'),

  /// Reasoning-extraction policy category.
  reasoningExtraction('reasoning_extraction'),

  /// Cryptanalysis-related policy category.
  cryptanalysis('cryptanalysis'),

  /// General-harms policy category.
  generalHarms('general_harms');

  const RefusalCategory(this.value);

  /// JSON value for this category.
  final String value;

  /// Creates a [RefusalCategory] from a JSON value.
  factory RefusalCategory.fromJson(String json) {
    return RefusalCategory.values.firstWhere(
      (e) => e.value == json,
      orElse: () => RefusalCategory.unknown,
    );
  }

  /// Converts to JSON string.
  String toJson() => value;
}

/// Whether a continuation is possible. Only known available variants expose
/// a token. An unfamiliar disposition is preserved without enabling a retry.
@immutable
final class StopResumption {
  const StopResumption._(this._json);

  /// Parses the response without logging opaque tokens.
  factory StopResumption.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type is! String ||
        ((type == 'available' || type == 'available_on_other_model') &&
            json['token'] is! String)) {
      throw const FormatException('Invalid resumption status or token');
    }
    return StopResumption._(deepUnmodifiableMap(json));
  }

  final Map<String, dynamic> _json;

  /// Provider disposition, including future values.
  String get type => _json['type'] as String;

  /// Token for a continuation on the same model.
  String? get token => type == 'available' ? _json['token'] as String : null;

  /// Token restricted to a different model after a refusal.
  String? get otherModelToken =>
      type == 'available_on_other_model' ? _json['token'] as String : null;

  /// Original disposition. May contain sensitive data.
  Map<String, dynamic> toJson() => Map.of(_json);

  @override
  bool operator ==(Object other) =>
      other is StopResumption && mapsDeepEqual(_json, other._json);
  @override
  int get hashCode => mapDeepHashCode(_json);
}

/// Message stop details. [RefusalStopDetails] carries refusal fields,
/// [GenerationStopDetails] represents other known stops and
/// [UnknownStopDetails] retains unrecognized variants.
@immutable
sealed class StopDetails {
  const StopDetails._();

  /// Parses GA or beta stop metadata. Older refusal payloads omit the type.
  factory StopDetails.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type == 'refusal' ||
        (!json.containsKey('type') &&
            (json.containsKey('category') ||
                json.containsKey('explanation')))) {
      return RefusalStopDetails.fromJson(json);
    }
    if (type is! String) {
      throw const FormatException('Missing stop detail type');
    }
    final reason = StopReason.fromJson(type);
    if (reason == StopReason.unknown) {
      return UnknownStopDetails._(deepUnmodifiableMap(json));
    }
    StopResumption? status;
    if (reason == StopReason.maxTokens ||
        reason == StopReason.pauseTurn ||
        reason == StopReason.serverTimeout) {
      final value = json['resumption'];
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Expected resumption status');
      }
      status = StopResumption.fromJson(value);
      if (status.otherModelToken != null) {
        throw const FormatException('Expected same-model resumption');
      }
    }
    return GenerationStopDetails._(reason, status);
  }

  /// Wire discriminator.
  String get type;

  /// Continuation metadata, if provided.
  StopResumption? get resumption => null;

  /// Policy category for refusals.
  RefusalCategory? get category => null;

  /// Explanation for refusals.
  String? get explanation => null;

  /// Credit for retrying a refusal.
  String? get fallbackCreditToken => null;

  /// Whether a refusal credit permits prefill.
  bool? get fallbackHasPrefillClaim => null;

  /// Suggested fallback for a refusal.
  String? get recommendedModel => null;

  /// Serializes the details including any sensitive tokens.
  Map<String, dynamic> toJson();
}

/// Known generation stop other than refusal.
final class GenerationStopDetails extends StopDetails {
  const GenerationStopDetails._(this.reason, this.resumption) : super._();

  /// Typed discriminator.
  final StopReason reason;
  @override
  final StopResumption? resumption;
  @override
  String get type => reason.value;
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'resumption': ?resumption?.toJson(),
  };
  @override
  bool operator ==(Object other) =>
      other is GenerationStopDetails &&
      reason == other.reason &&
      resumption == other.resumption;
  @override
  int get hashCode => Object.hash(reason, resumption);
}

/// Preserves future variants without inferring retry behavior.
final class UnknownStopDetails extends StopDetails {
  const UnknownStopDetails._(this._raw) : super._();
  final Map<String, dynamic> _raw;
  @override
  String get type => _raw['type'] as String;
  @override
  Map<String, dynamic> toJson() => Map.of(_raw);
  @override
  bool operator ==(Object other) =>
      other is UnknownStopDetails && mapsDeepEqual(_raw, other._raw);
  @override
  int get hashCode => mapDeepHashCode(_raw);
}

/// Structured information about why model output stopped due to a refusal.
///
/// This is non-null when [StopReason.refusal] is the stop reason.
@immutable
class RefusalStopDetails extends StopDetails {
  /// Object type. Always "refusal".
  @override
  final String type;

  /// The policy category that triggered the refusal.
  ///
  /// `null` when the refusal doesn't map to a named category.
  @override
  final RefusalCategory? category;

  /// Human-readable explanation of the refusal.
  ///
  /// This text is not guaranteed to be stable.
  /// `null` when no explanation is available for the category.
  @override
  final String? explanation;

  /// Opaque code that refunds the cache-miss cost when retrying this refused
  /// request on the fallback model.
  ///
  /// Pass it as `fallbackCreditToken` on the retry request. Expires 5 minutes
  /// after the refusal. `null` when the refused model isn't eligible for a
  /// fallback credit.
  @override
  final String? fallbackCreditToken;

  /// Whether the accompanying [fallbackCreditToken] may be redeemed with the
  /// appended-assistant retry form.
  ///
  /// Only set when [fallbackCreditToken] is present.
  @override
  final bool? fallbackHasPrefillClaim;

  /// The server's suggested retry target for this refusal.
  ///
  /// Populated when a fallback attempt could not be made (the fallback model's
  /// rate limit was exhausted, or it was overloaded). `null` otherwise.
  @override
  final String? recommendedModel;

  final StopResumption? _resumption;
  @override
  StopResumption? get resumption => _resumption;

  /// Original policy category, including future values.
  String? get categoryValue => _rawCategory ?? category?.value;
  final String? _rawCategory;
  final bool _beta;

  /// Creates a [RefusalStopDetails].
  const RefusalStopDetails({
    this.type = 'refusal',
    this.category,
    this.explanation,
    this.fallbackCreditToken,
    this.fallbackHasPrefillClaim,
    this.recommendedModel,
  }) : _rawCategory = null,
       _beta = false,
       _resumption = null,
       super._();

  RefusalStopDetails._({
    required this.type,
    required this.category,
    required this.explanation,
    required this.fallbackCreditToken,
    required this.fallbackHasPrefillClaim,
    required this.recommendedModel,
    required StopResumption? resumption,
    required String? rawCategory,
    required bool beta,
  }) : _rawCategory = category == RefusalCategory.unknown ? rawCategory : null,
       _beta = beta || resumption != null,
       _resumption = resumption?.token == null
           ? resumption
           : (throw const FormatException(
               'Cannot resume refusal on same model',
             )),
       super._();

  /// Creates a [RefusalStopDetails] from JSON.
  factory RefusalStopDetails.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') && json['type'] != 'refusal') {
      throw const FormatException('Expected refusal');
    }
    final status = json['resumption'] == null
        ? null
        : StopResumption.fromJson(json['resumption'] as Map<String, dynamic>);
    return RefusalStopDetails._(
      rawCategory: json['category'] as String?,
      beta: json.containsKey('resumption'),
      resumption: status,
      type: json['type'] as String? ?? 'refusal',
      category: json['category'] != null
          ? RefusalCategory.fromJson(json['category'] as String)
          : null,
      explanation: json['explanation'] as String?,
      fallbackCreditToken: json['fallback_credit_token'] as String?,
      fallbackHasPrefillClaim: json['fallback_has_prefill_claim'] as bool?,
      recommendedModel: json['recommended_model'] as String?,
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'category': categoryValue,
    if (_beta) 'resumption': resumption?.toJson(),
    'explanation': explanation,
    if (_beta || fallbackCreditToken != null)
      'fallback_credit_token': fallbackCreditToken,
    if (_beta || fallbackHasPrefillClaim != null)
      'fallback_has_prefill_claim': fallbackHasPrefillClaim,
    if (_beta || recommendedModel != null)
      'recommended_model': recommendedModel,
  };

  /// Creates a copy with replaced values.
  RefusalStopDetails copyWith({
    String? type,
    Object? resumption = unsetCopyWithValue,
    Object? category = unsetCopyWithValue,
    Object? explanation = unsetCopyWithValue,
    Object? fallbackCreditToken = unsetCopyWithValue,
    Object? fallbackHasPrefillClaim = unsetCopyWithValue,
    Object? recommendedModel = unsetCopyWithValue,
  }) {
    return RefusalStopDetails._(
      type: type ?? this.type,
      beta: _beta,
      resumption: identical(resumption, unsetCopyWithValue)
          ? this.resumption
          : resumption as StopResumption?,
      rawCategory: identical(category, unsetCopyWithValue)
          ? _rawCategory
          : null,
      category: category == unsetCopyWithValue
          ? this.category
          : category as RefusalCategory?,
      explanation: explanation == unsetCopyWithValue
          ? this.explanation
          : explanation as String?,
      fallbackCreditToken: fallbackCreditToken == unsetCopyWithValue
          ? this.fallbackCreditToken
          : fallbackCreditToken as String?,
      fallbackHasPrefillClaim: fallbackHasPrefillClaim == unsetCopyWithValue
          ? this.fallbackHasPrefillClaim
          : fallbackHasPrefillClaim as bool?,
      recommendedModel: recommendedModel == unsetCopyWithValue
          ? this.recommendedModel
          : recommendedModel as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefusalStopDetails &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          category == other.category &&
          _rawCategory == other._rawCategory &&
          _beta == other._beta &&
          resumption == other.resumption &&
          explanation == other.explanation &&
          fallbackCreditToken == other.fallbackCreditToken &&
          fallbackHasPrefillClaim == other.fallbackHasPrefillClaim &&
          recommendedModel == other.recommendedModel;

  @override
  int get hashCode => Object.hash(
    type,
    category,
    _rawCategory,
    _beta,
    resumption,
    explanation,
    fallbackCreditToken,
    fallbackHasPrefillClaim,
    recommendedModel,
  );

  @override
  String toString() =>
      'RefusalStopDetails(type: $type, category: $category, '
      'explanation: $explanation, '
      'fallbackCreditToken: ${fallbackCreditToken == null ? null : '[redacted]'}, '
      'fallbackHasPrefillClaim: $fallbackHasPrefillClaim, '
      'recommendedModel: $recommendedModel)';
}
