import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'config/image_options.dart';
import 'config/prompt_cache_options.dart';
import 'config/prompt_cache_retention.dart';
import 'config/reasoning_config.dart';
import 'config/service_tier.dart';
import 'response_input.dart';
import 'tools/response_tool.dart';

/// Request to compact response conversation state.
@immutable
class CompactResponseRequest {
  /// The model to use for compaction.
  final String model;

  /// Optional input to compact. Can be plain text or item history.
  final ResponseInput? input;

  /// Optional previous response ID to compact from.
  final String? previousResponseId;

  /// Optional instructions to apply during compaction.
  final String? instructions;

  /// Optional prompt cache key.
  final String? promptCacheKey;

  /// Optional prompt cache retention policy.
  ///
  /// Serializes as `in_memory` or `24h`, like the shared retention enum.
  /// Legacy `in-memory` input remains accepted when reading JSON.
  /// The API deprecates this control in favor of `prompt_cache_options.ttl`.
  final PromptCacheRetention? promptCacheRetention;

  /// Options for prompt caching.
  ///
  /// Supported for `gpt-5.6` and later models. Lets you disable the implicit
  /// cache breakpoint and control the cache breakpoint TTL. See
  /// [PromptCacheOptionsParam] for details.
  final PromptCacheOptionsParam? promptCacheOptions;

  /// The service tier for request processing.
  final ServiceTier? serviceTier;

  /// Request-level image context options.
  final ImageOptions? image;

  /// Identifier used for safety monitoring.
  final String? safetyIdentifier;

  /// Reasoning settings to use during compaction.
  final ReasoningConfig? reasoning;

  /// Tool definitions available for compaction, including video reads.
  final List<ResponseTool>? tools;

  /// Creates a [CompactResponseRequest].
  const CompactResponseRequest({
    required this.model,
    this.input,
    this.previousResponseId,
    this.instructions,
    this.promptCacheKey,
    this.promptCacheRetention,
    this.promptCacheOptions,
    this.serviceTier,
    this.image,
    this.safetyIdentifier,
    this.reasoning,
    this.tools,
  });

  /// Creates a [CompactResponseRequest] from JSON.
  factory CompactResponseRequest.fromJson(Map<String, dynamic> json) {
    return CompactResponseRequest(
      model: json['model'] as String,
      input: json['input'] != null
          ? ResponseInput.fromJson(json['input'])
          : null,
      previousResponseId: json['previous_response_id'] as String?,
      instructions: json['instructions'] as String?,
      promptCacheKey: json['prompt_cache_key'] as String?,
      promptCacheRetention: json['prompt_cache_retention'] != null
          ? PromptCacheRetention.fromJson(
              json['prompt_cache_retention'] as String,
            )
          : null,
      promptCacheOptions: json['prompt_cache_options'] != null
          ? PromptCacheOptionsParam.fromJson(
              json['prompt_cache_options'] as Map<String, dynamic>,
            )
          : null,
      serviceTier: json['service_tier'] != null
          ? ServiceTier.fromJson(json['service_tier'] as String)
          : null,
      safetyIdentifier: optionalJsonString(
        json,
        'safety_identifier',
        'CompactResponseRequest',
        nullable: true,
      ),
      reasoning: json['reasoning'] == null
          ? null
          : ReasoningConfig.fromJson(
              requireJsonObject(
                json['reasoning'],
                'CompactResponseRequest.reasoning',
              ),
            ),
      tools: switch (json['tools']) {
        final List<Object?> items => List.unmodifiable(
          items.map(
            (item) => ResponseTool.fromJson(
              requireJsonObject(item, 'CompactResponseRequest.tools'),
            ),
          ),
        ),
        null => null,
        _ => throw const FormatException(
          'CompactResponseRequest.tools must be a list',
        ),
      },
      image: json['image'] == null
          ? null
          : ImageOptions.fromJson(
              requireJsonObject(json['image'], 'CompactResponseRequest.image'),
            ),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'model': model,
    if (input != null) 'input': input!.toJson(),
    if (previousResponseId != null) 'previous_response_id': previousResponseId,
    if (instructions != null) 'instructions': instructions,
    if (promptCacheKey != null) 'prompt_cache_key': promptCacheKey,
    if (promptCacheRetention != null)
      'prompt_cache_retention': promptCacheRetention!.toJson(),
    if (promptCacheOptions != null)
      'prompt_cache_options': promptCacheOptions!.toJson(),
    if (serviceTier != null) 'service_tier': serviceTier!.toJson(),
    if (image != null) 'image': image!.toJson(),
    'safety_identifier': ?safetyIdentifier,
    if (reasoning != null) 'reasoning': reasoning!.toJson(),
    if (tools != null)
      'tools': tools!.map((tool) => tool.toRequestJson()).toList(),
  };

  /// Creates a copy with replaced values.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them.
  CompactResponseRequest copyWith({
    String? model,
    Object? input = unsetCopyWithValue,
    Object? previousResponseId = unsetCopyWithValue,
    Object? instructions = unsetCopyWithValue,
    Object? promptCacheKey = unsetCopyWithValue,
    Object? promptCacheRetention = unsetCopyWithValue,
    Object? promptCacheOptions = unsetCopyWithValue,
    Object? serviceTier = unsetCopyWithValue,
    Object? image = unsetCopyWithValue,
    Object? safetyIdentifier = unsetCopyWithValue,
    Object? reasoning = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
  }) {
    return CompactResponseRequest(
      model: model ?? this.model,
      input: input == unsetCopyWithValue ? this.input : input as ResponseInput?,
      previousResponseId: previousResponseId == unsetCopyWithValue
          ? this.previousResponseId
          : previousResponseId as String?,
      instructions: instructions == unsetCopyWithValue
          ? this.instructions
          : instructions as String?,
      promptCacheKey: promptCacheKey == unsetCopyWithValue
          ? this.promptCacheKey
          : promptCacheKey as String?,
      promptCacheRetention: promptCacheRetention == unsetCopyWithValue
          ? this.promptCacheRetention
          : promptCacheRetention as PromptCacheRetention?,
      promptCacheOptions: promptCacheOptions == unsetCopyWithValue
          ? this.promptCacheOptions
          : promptCacheOptions as PromptCacheOptionsParam?,
      serviceTier: serviceTier == unsetCopyWithValue
          ? this.serviceTier
          : serviceTier as ServiceTier?,
      image: image == unsetCopyWithValue ? this.image : image as ImageOptions?,
      safetyIdentifier: safetyIdentifier == unsetCopyWithValue
          ? this.safetyIdentifier
          : safetyIdentifier as String?,
      reasoning: reasoning == unsetCopyWithValue
          ? this.reasoning
          : reasoning as ReasoningConfig?,
      tools: tools == unsetCopyWithValue
          ? this.tools
          : tools as List<ResponseTool>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompactResponseRequest &&
          runtimeType == other.runtimeType &&
          model == other.model &&
          input == other.input &&
          previousResponseId == other.previousResponseId &&
          instructions == other.instructions &&
          promptCacheKey == other.promptCacheKey &&
          promptCacheRetention == other.promptCacheRetention &&
          promptCacheOptions == other.promptCacheOptions &&
          serviceTier == other.serviceTier &&
          image == other.image &&
          safetyIdentifier == other.safetyIdentifier &&
          reasoning == other.reasoning &&
          listsEqual(tools, other.tools);

  @override
  int get hashCode => Object.hash(
    model,
    input,
    previousResponseId,
    instructions,
    promptCacheKey,
    promptCacheRetention,
    promptCacheOptions,
    serviceTier,
    image,
    safetyIdentifier,
    reasoning,
    tools == null ? null : Object.hashAll(tools!),
  );

  @override
  String toString() =>
      'CompactResponseRequest('
      'model: $model, '
      'input: $input, '
      'previousResponseId: $previousResponseId, '
      'instructions: $instructions, '
      'promptCacheKey: $promptCacheKey, '
      'promptCacheRetention: $promptCacheRetention, '
      'promptCacheOptions: $promptCacheOptions, '
      'serviceTier: $serviceTier)';
}
