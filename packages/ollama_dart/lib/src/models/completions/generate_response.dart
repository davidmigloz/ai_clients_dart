import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/done_reason.dart';
import '../common/equality_helpers.dart';
import '../tools/tool_call.dart';
import 'logprob.dart';

/// Response from text generation.
///
/// [GenerateResponse.fromJson] and [copyWith] copy and freeze [toolCalls].
/// Existing collections within tool calls retain their historical behavior.
/// The const constructor retains the supplied list, which callers should keep
/// immutable.
@immutable
class GenerateResponse {
  /// Model name.
  final String? model;

  /// Remote model name, if using a remote/proxy model.
  final String? remoteModel;

  /// Remote host, if using a remote/proxy model.
  final String? remoteHost;

  /// ISO 8601 timestamp of response creation.
  final String? createdAt;

  /// The model's generated text response.
  final String? response;

  /// The model's generated thinking output.
  final String? thinking;

  /// Indicates whether generation has finished.
  final bool? done;

  /// Reason the generation stopped.
  final DoneReason? doneReason;

  /// Conversation context for use in the next request.
  ///
  /// Ollama deprecates context-based conversational memory. Prefer `/api/chat`
  /// with message history. Retained for existing generate workflows that pass
  /// this value to [GenerateRequest.context].
  final List<int>? context;

  /// Time spent generating the response in nanoseconds.
  final int? totalDuration;

  /// Time spent loading the model in nanoseconds.
  final int? loadDuration;

  /// Number of input tokens in the prompt.
  final int? promptEvalCount;

  /// Time spent evaluating the prompt in nanoseconds.
  final int? promptEvalDuration;

  /// Number of output tokens generated.
  final int? evalCount;

  /// Time spent generating tokens in nanoseconds.
  final int? evalDuration;

  /// Log probability information for generated tokens.
  final List<Logprob>? logprobs;

  /// Base64-encoded generated image.
  ///
  /// Experimental: only present for image generation models. Decode with
  /// `base64Decode` before use. May change or be removed in a future Ollama
  /// release.
  /// Ollama 0.40.26 rejects image generation; retained for compatible servers.
  final String? image;

  /// Number of completed diffusion steps for image generation.
  ///
  /// Experimental: image generation models only. Reports diffusion progress;
  /// streamed progress events carry intermediate values, while a non-streaming
  /// response carries the final counts. May change or be removed in a future
  /// Ollama release.
  /// Ollama 0.40.26 rejects image generation; retained for compatible servers.
  final int? completed;

  /// Total number of diffusion steps for image generation.
  ///
  /// Experimental: image generation models only. Reports diffusion progress;
  /// streamed progress events carry intermediate values, while a non-streaming
  /// response carries the final counts. May change or be removed in a future
  /// Ollama release.
  /// Ollama 0.40.26 rejects image generation; retained for compatible servers.
  final int? total;

  /// Number of prompt tokens read from the cache, when reported by the server.
  final int? promptEvalCachedCount;

  /// Tool calls parsed from the generated output, when present.
  final List<ToolCall>? toolCalls;

  /// Creates a [GenerateResponse].
  const GenerateResponse({
    this.model,
    this.remoteModel,
    this.remoteHost,
    this.createdAt,
    this.response,
    this.thinking,
    this.done,
    this.doneReason,
    this.context,
    this.totalDuration,
    this.loadDuration,
    this.promptEvalCount,
    this.promptEvalDuration,
    this.evalCount,
    this.evalDuration,
    this.logprobs,
    this.image,
    this.completed,
    this.total,
    this.promptEvalCachedCount,
    this.toolCalls,
  });

  /// Creates a [GenerateResponse] from JSON.
  factory GenerateResponse.fromJson(Map<String, dynamic> json) =>
      GenerateResponse(
        toolCalls: _freezeList(
          (json['tool_calls'] as List?)?.map(
            (e) => ToolCall.fromJson(e as Map<String, dynamic>),
          ),
        ),
        promptEvalCachedCount: json['prompt_eval_cached_count'] as int?,
        model: json['model'] as String?,
        remoteModel: json['remote_model'] as String?,
        remoteHost: json['remote_host'] as String?,
        createdAt: json['created_at'] as String?,
        response: json['response'] as String?,
        thinking: json['thinking'] as String?,
        done: json['done'] as bool?,
        doneReason: doneReasonFromString(json['done_reason'] as String?),
        context: (json['context'] as List?)?.cast<int>(),
        totalDuration: json['total_duration'] as int?,
        loadDuration: json['load_duration'] as int?,
        promptEvalCount: json['prompt_eval_count'] as int?,
        promptEvalDuration: json['prompt_eval_duration'] as int?,
        evalCount: json['eval_count'] as int?,
        evalDuration: json['eval_duration'] as int?,
        logprobs: (json['logprobs'] as List?)
            ?.map((e) => Logprob.fromJson(e as Map<String, dynamic>))
            .toList(),
        image: json['image'] as String?,
        completed: json['completed'] as int?,
        total: json['total'] as int?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (toolCalls != null)
      'tool_calls': toolCalls!.map((e) => e.toJson()).toList(),
    if (promptEvalCachedCount != null)
      'prompt_eval_cached_count': promptEvalCachedCount,
    if (model != null) 'model': model,
    if (remoteModel != null) 'remote_model': remoteModel,
    if (remoteHost != null) 'remote_host': remoteHost,
    if (createdAt != null) 'created_at': createdAt,
    if (response != null) 'response': response,
    if (thinking != null) 'thinking': thinking,
    if (done != null) 'done': done,
    if (doneReason != null) 'done_reason': doneReasonToString(doneReason!),
    if (context != null) 'context': context,
    if (totalDuration != null) 'total_duration': totalDuration,
    if (loadDuration != null) 'load_duration': loadDuration,
    if (promptEvalCount != null) 'prompt_eval_count': promptEvalCount,
    if (promptEvalDuration != null) 'prompt_eval_duration': promptEvalDuration,
    if (evalCount != null) 'eval_count': evalCount,
    if (evalDuration != null) 'eval_duration': evalDuration,
    if (logprobs != null) 'logprobs': logprobs!.map((e) => e.toJson()).toList(),
    if (image != null) 'image': image,
    if (completed != null) 'completed': completed,
    if (total != null) 'total': total,
  };

  /// Creates a copy with replaced values.
  GenerateResponse copyWith({
    Object? toolCalls = unsetCopyWithValue,
    Object? promptEvalCachedCount = unsetCopyWithValue,
    Object? model = unsetCopyWithValue,
    Object? remoteModel = unsetCopyWithValue,
    Object? remoteHost = unsetCopyWithValue,
    Object? createdAt = unsetCopyWithValue,
    Object? response = unsetCopyWithValue,
    Object? thinking = unsetCopyWithValue,
    Object? done = unsetCopyWithValue,
    Object? doneReason = unsetCopyWithValue,
    Object? context = unsetCopyWithValue,
    Object? totalDuration = unsetCopyWithValue,
    Object? loadDuration = unsetCopyWithValue,
    Object? promptEvalCount = unsetCopyWithValue,
    Object? promptEvalDuration = unsetCopyWithValue,
    Object? evalCount = unsetCopyWithValue,
    Object? evalDuration = unsetCopyWithValue,
    Object? logprobs = unsetCopyWithValue,
    Object? image = unsetCopyWithValue,
    Object? completed = unsetCopyWithValue,
    Object? total = unsetCopyWithValue,
  }) {
    return GenerateResponse(
      toolCalls: _freezeList(
        identical(toolCalls, unsetCopyWithValue)
            ? this.toolCalls
            : toolCalls as List<ToolCall>?,
      ),
      promptEvalCachedCount:
          identical(promptEvalCachedCount, unsetCopyWithValue)
          ? this.promptEvalCachedCount
          : promptEvalCachedCount as int?,
      model: model == unsetCopyWithValue ? this.model : model as String?,
      remoteModel: remoteModel == unsetCopyWithValue
          ? this.remoteModel
          : remoteModel as String?,
      remoteHost: remoteHost == unsetCopyWithValue
          ? this.remoteHost
          : remoteHost as String?,
      createdAt: createdAt == unsetCopyWithValue
          ? this.createdAt
          : createdAt as String?,
      response: response == unsetCopyWithValue
          ? this.response
          : response as String?,
      thinking: thinking == unsetCopyWithValue
          ? this.thinking
          : thinking as String?,
      done: done == unsetCopyWithValue ? this.done : done as bool?,
      doneReason: doneReason == unsetCopyWithValue
          ? this.doneReason
          : doneReason as DoneReason?,
      context: context == unsetCopyWithValue
          ? this.context
          : context as List<int>?,
      totalDuration: totalDuration == unsetCopyWithValue
          ? this.totalDuration
          : totalDuration as int?,
      loadDuration: loadDuration == unsetCopyWithValue
          ? this.loadDuration
          : loadDuration as int?,
      promptEvalCount: promptEvalCount == unsetCopyWithValue
          ? this.promptEvalCount
          : promptEvalCount as int?,
      promptEvalDuration: promptEvalDuration == unsetCopyWithValue
          ? this.promptEvalDuration
          : promptEvalDuration as int?,
      evalCount: evalCount == unsetCopyWithValue
          ? this.evalCount
          : evalCount as int?,
      evalDuration: evalDuration == unsetCopyWithValue
          ? this.evalDuration
          : evalDuration as int?,
      logprobs: logprobs == unsetCopyWithValue
          ? this.logprobs
          : logprobs as List<Logprob>?,
      image: image == unsetCopyWithValue ? this.image : image as String?,
      completed: completed == unsetCopyWithValue
          ? this.completed
          : completed as int?,
      total: total == unsetCopyWithValue ? this.total : total as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GenerateResponse &&
          runtimeType == other.runtimeType &&
          model == other.model &&
          remoteModel == other.remoteModel &&
          remoteHost == other.remoteHost &&
          createdAt == other.createdAt &&
          response == other.response &&
          thinking == other.thinking &&
          done == other.done &&
          doneReason == other.doneReason &&
          listsEqual(context, other.context) &&
          totalDuration == other.totalDuration &&
          loadDuration == other.loadDuration &&
          promptEvalCount == other.promptEvalCount &&
          promptEvalDuration == other.promptEvalDuration &&
          evalCount == other.evalCount &&
          evalDuration == other.evalDuration &&
          listsEqual(logprobs, other.logprobs) &&
          image == other.image &&
          completed == other.completed &&
          total == other.total &&
          promptEvalCachedCount == other.promptEvalCachedCount &&
          listsEqual(toolCalls, other.toolCalls);

  @override
  int get hashCode => Object.hashAll([
    model,
    remoteModel,
    remoteHost,
    createdAt,
    response,
    thinking,
    done,
    doneReason,
    listHash(context),
    totalDuration,
    loadDuration,
    promptEvalCount,
    promptEvalDuration,
    evalCount,
    evalDuration,
    listHash(logprobs),
    image,
    completed,
    total,
    promptEvalCachedCount,
    listHash(toolCalls),
  ]);

  @override
  String toString() =>
      'GenerateResponse('
      'model: $model, '
      'remoteModel: $remoteModel, '
      'remoteHost: $remoteHost, '
      'createdAt: $createdAt, '
      'response: $response, '
      'thinking: $thinking, '
      'done: $done, '
      'doneReason: $doneReason, '
      'context: $context, '
      'totalDuration: $totalDuration, '
      'loadDuration: $loadDuration, '
      'promptEvalCount: $promptEvalCount, '
      'promptEvalDuration: $promptEvalDuration, '
      'evalCount: $evalCount, '
      'evalDuration: $evalDuration, '
      'logprobs: $logprobs, '
      'image: ${image == null ? null : '[${image!.length} chars]'}, '
      'completed: $completed, '
      'total: $total, '
      'promptEvalCachedCount: $promptEvalCachedCount, '
      'toolCalls: $toolCalls)';
}

List<T>? _freezeList<T>(Iterable<T>? values) =>
    values == null ? null : List<T>.unmodifiable(values);
