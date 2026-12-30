import 'package:meta/meta.dart';

import '../chat/chat_completion_request.dart';
import '../common/finish_reason.dart';
import '../common/json_helpers.dart';
import '../common/logprobs.dart';
import '../common/usage.dart';
import 'completion_prompt.dart';
import 'stop_sequence.dart';

/// A request to generate completions (legacy API).
///
/// Historical example for compatible providers. On OpenAI use Responses.
///
/// ## Example
///
/// ```dart
/// final request = CompletionRequest(
///   model: 'legacy-instruct-model',
///   prompt: CompletionPrompt.text('Say this is a test'),
/// );
/// ```
@immutable
class CompletionRequest {
  /// Creates a [CompletionRequest].
  const CompletionRequest({
    required this.model,
    this.prompt,
    this.sendNullPrompt = false,
    this.bestOf,
    this.echo,
    this.frequencyPenalty,
    this.logitBias,
    this.logprobs,
    this.maxTokens,
    this.n,
    this.presencePenalty,
    this.seed,
    this.stop,
    this.stream,
    this.streamOptions,
    this.suffix,
    this.temperature,
    this.topP,
    this.user,
  });

  /// Creates a [CompletionRequest] from JSON.
  factory CompletionRequest.fromJson(Map<String, dynamic> json) {
    return CompletionRequest(
      model: json['model'] as String,
      sendNullPrompt: json.containsKey('prompt') && json['prompt'] == null,
      prompt: json['prompt'] != null
          ? CompletionPrompt.fromJson(json['prompt'] as Object)
          : null,
      bestOf: json['best_of'] as int?,
      echo: json['echo'] as bool?,
      frequencyPenalty: (json['frequency_penalty'] as num?)?.toDouble(),
      logitBias: (json['logit_bias'] as Map<String, dynamic>?)?.map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      ),
      logprobs: json['logprobs'] as int?,
      maxTokens: json['max_tokens'] as int?,
      n: json['n'] as int?,
      presencePenalty: (json['presence_penalty'] as num?)?.toDouble(),
      seed: json['seed'] as int?,
      stop: json['stop'] != null
          ? StopSequence.fromJson(json['stop'] as Object)
          : null,
      stream: json['stream'] as bool?,
      streamOptions: json['stream_options'] != null
          ? StreamOptions.fromJson(
              json['stream_options'] as Map<String, dynamic>,
            )
          : null,
      suffix: json['suffix'] as String?,
      temperature: (json['temperature'] as num?)?.toDouble(),
      topP: (json['top_p'] as num?)?.toDouble(),
      user: json['user'] as String?,
    );
  }

  /// The model to use.
  ///
  /// Use a model offered by your compatible provider.
  final String model;

  /// The prompt(s) to complete.
  final CompletionPrompt? prompt;

  /// Preserve a caller's explicit null separately from omission.
  final bool sendNullPrompt;

  /// Generates `best_of` completions and returns the best.
  final int? bestOf;

  /// Echo back the prompt in addition to the completion.
  final bool? echo;

  /// Penalty for frequency of tokens.
  final double? frequencyPenalty;

  /// Modify token likelihoods.
  final Map<String, int>? logitBias;

  /// Include log probabilities of the top tokens.
  final int? logprobs;

  /// Maximum tokens to generate.
  final int? maxTokens;

  /// Number of completions to generate.
  final int? n;

  /// Penalty for presence of tokens.
  final double? presencePenalty;

  /// Random seed for deterministic output.
  final int? seed;

  /// Stop sequences.
  final StopSequence? stop;

  /// Whether to stream the response.
  final bool? stream;

  /// Stream options.
  final StreamOptions? streamOptions;

  /// The suffix after the completion.
  final String? suffix;

  /// Sampling temperature.
  final double? temperature;

  /// Nucleus sampling parameter.
  final double? topP;

  /// A unique user identifier.
  final String? user;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'model': model,
    if (prompt != null || sendNullPrompt) 'prompt': prompt?.toJson(),
    if (bestOf != null) 'best_of': bestOf,
    if (echo != null) 'echo': echo,
    if (frequencyPenalty != null) 'frequency_penalty': frequencyPenalty,
    if (logitBias != null) 'logit_bias': logitBias,
    if (logprobs != null) 'logprobs': logprobs,
    if (maxTokens != null) 'max_tokens': maxTokens,
    if (n != null) 'n': n,
    if (presencePenalty != null) 'presence_penalty': presencePenalty,
    if (seed != null) 'seed': seed,
    if (stop != null) 'stop': stop!.toJson(),
    if (stream != null) 'stream': stream,
    if (streamOptions != null) 'stream_options': streamOptions!.toJson(),
    if (suffix != null) 'suffix': suffix,
    if (temperature != null) 'temperature': temperature,
    if (topP != null) 'top_p': topP,
    if (user != null) 'user': user,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompletionRequest &&
          runtimeType == other.runtimeType &&
          model == other.model;

  @override
  int get hashCode => model.hashCode;

  @override
  String toString() => 'CompletionRequest(model: $model)';
}

/// A completion response (legacy API).
@immutable
class Completion {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [Completion].
  const Completion({
    this.rawJson = const {},
    required this.id,
    required this.object,
    this.created,
    required this.model,
    required this.choices,
    this.usage,
    this.systemFingerprint,
  });

  /// Creates a [Completion] from JSON.
  factory Completion.fromJson(Map<String, dynamic> json) {
    return Completion(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'Completion.id'),
      object: responseObject(json, 'text_completion', 'Completion'),
      created: json['created'] is int ? json['created'] as int : null,
      model: requireJsonString(json['model'], 'Completion.model'),
      choices: responseRows(
        json['choices'],
        'Completion.choices',
        CompletionChoice.fromJson,
      ),
      usage: json['usage'] != null
          ? Usage.fromJson(requireJsonObject(json['usage'], 'Completion.usage'))
          : null,
      systemFingerprint: json['system_fingerprint'] is String
          ? json['system_fingerprint'] as String?
          : null,
    );
  }

  /// The completion ID.
  ///
  /// May be empty with some OpenAI-compatible providers that omit this field.
  final String id;

  /// The object type (usually "text_completion").
  ///
  /// May be missing or different with some OpenAI-compatible providers.
  final String object;

  /// The Unix timestamp.
  ///
  /// May be null with some OpenAI-compatible providers.
  final int? created;

  /// The model used.
  ///
  /// May be empty with some OpenAI-compatible providers that omit this field.
  final String model;

  /// The completion choices.
  ///
  /// Defaults to empty if missing. Some proxy servers may return error
  /// responses without a choices array.
  final List<CompletionChoice> choices;

  /// Token usage statistics.
  ///
  /// This is `null` for streaming chunks (only present in the final response
  /// or when `stream_options.include_usage` is set).
  final Usage? usage;

  /// The system fingerprint.
  final String? systemFingerprint;

  /// Gets the text of the first choice, or null if there are no choices.
  String? get text => choices.firstOrNull?.text;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    if (created != null) 'created': created,
    'model': model,
    'choices': choices.map((c) => c.toJson()).toList(),
    if (usage != null) 'usage': usage!.toJson(),
    if (systemFingerprint != null) 'system_fingerprint': systemFingerprint,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Completion && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Completion(id: $id, model: $model)';
}

/// A choice in a completion response.
@immutable
class CompletionChoice {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [CompletionChoice].
  const CompletionChoice({
    this.rawJson = const {},
    required this.index,
    required this.text,
    this.logprobs,
    this.finishReason,
  });

  /// Creates a [CompletionChoice] from JSON.
  factory CompletionChoice.fromJson(Map<String, dynamic> json) {
    return CompletionChoice(
      rawJson: freezeJsonObject(json),
      index: requireJsonInt(json['index'], 'CompletionChoice.index'),
      text: requireJsonString(json['text'], 'CompletionChoice.text'),
      logprobs: json['logprobs'] != null
          ? Logprobs.fromJson(
              requireJsonObject(json['logprobs'], 'CompletionChoice.logprobs'),
            )
          : null,
      finishReason: json['finish_reason'] != null
          ? FinishReason.fromJson(
              requireJsonString(
                json['finish_reason'],
                'CompletionChoice.finish_reason',
              ),
            )
          : null,
    );
  }

  /// The choice index.
  final int index;

  /// The generated text.
  final String text;

  /// Log probability information.
  final Logprobs? logprobs;

  /// The reason the model stopped generating.
  final FinishReason? finishReason;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'index': index,
    'text': text,
    if (logprobs != null) 'logprobs': logprobs!.toJson(),
    if (finishReason != null)
      'finish_reason': finishReason == FinishReason.unknown
          ? rawJson['finish_reason'] ?? finishReason!.toJson()
          : finishReason!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CompletionChoice &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          text == other.text;

  @override
  int get hashCode => Object.hash(index, text);

  @override
  String toString() => 'CompletionChoice(index: $index)';
}
