import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import 'ipa_phoneme.dart';
import 'speech_output_format.dart';
import 'speech_turn.dart';

/// Request for speech synthesis (text-to-speech).
///
/// The [extra] field holds additional properties beyond the declared fields,
/// as the Mistral API spec allows `additionalProperties` on this type.
@immutable
class SpeechRequest {
  /// Localization of a professionally cloned voice.
  final String? voiceLocale;

  /// Language to synthesize, such as en or fr.
  final String? language;

  /// Ask Mistral to mark this output. Enable separately on each hosted request.
  final bool? watermarking;

  /// Text to generate speech from.
  final String input;

  /// The model to use for speech synthesis.
  final String? model;

  /// Preset or custom voice. Cannot be combined with [refAudio].
  final String? voiceId;

  /// Base64-encoded audio reference for zero-shot voice cloning.
  final String? refAudio;

  /// Output audio format. Defaults to mp3.
  final SpeechOutputFormat? responseFormat;

  /// Whether to stream the response.
  final bool? stream;

  /// Custom request metadata.
  final Map<String, dynamic>? metadata;

  /// Cache key for reusing prompt processing across requests.
  final String? promptCacheKey;

  /// Delivery strength for Voxtral 3 speech, between 1 and 4.
  final double? expressiveness;

  /// Pronunciation overrides mapping a written term to IPA phonemes.
  final Map<String, List<IpaPhoneme>>? phonemeHints;

  /// Legacy contextual speech history for stored requests and compatible
  /// backends. Mistral deprecated this option and no longer supports it.
  final List<SpeechTurn>? conversationHistory;

  /// Additional properties not covered by the named fields.
  final Map<String, dynamic>? extra;

  /// Creates a [SpeechRequest].
  const SpeechRequest({
    this.voiceLocale,
    this.language,
    this.watermarking,
    required this.input,
    this.model,
    this.voiceId,
    this.refAudio,
    this.responseFormat,
    this.stream,
    this.metadata,
    this.promptCacheKey,
    this.expressiveness,
    this.phonemeHints,
    this.conversationHistory,
    this.extra,
  });

  /// Creates a [SpeechRequest] from JSON.
  factory SpeechRequest.fromJson(Map<String, dynamic> json) {
    const knownKeys = {
      'voice_locale',
      'language',
      'watermarking',
      'input',
      'model',
      'voice_id',
      'ref_audio',
      'response_format',
      'stream',
      'metadata',
      'prompt_cache_key',
      'expressiveness',
      'phoneme_hints',
      'conversation_history',
    };
    final extraEntries = {
      for (final entry in json.entries)
        if (!knownKeys.contains(entry.key)) entry.key: entry.value,
    };
    return SpeechRequest(
      voiceLocale: json['voice_locale'] as String?,
      language: json['language'] as String?,
      watermarking: json['watermarking'] as bool?,
      input: json['input'] as String? ?? '',
      model: json['model'] as String?,
      voiceId: json['voice_id'] as String?,
      refAudio: json['ref_audio'] as String?,
      responseFormat: SpeechOutputFormat.fromString(
        json['response_format'] as String?,
      ),
      stream: json['stream'] as bool?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      promptCacheKey: json['prompt_cache_key'] as String?,
      expressiveness: (json['expressiveness'] as num?)?.toDouble(),
      phonemeHints: (json['phoneme_hints'] as Map<String, dynamic>?)?.map(
        (term, values) => MapEntry(
          term,
          (values as List).cast<String>().map(IpaPhoneme.fromJson).toList(),
        ),
      ),
      conversationHistory: (json['conversation_history'] as List?)
          ?.map((turn) => SpeechTurn.fromJson(turn as Map<String, dynamic>))
          .toList(),
      extra: extraEntries.isEmpty ? null : extraEntries,
    );
  }

  /// Converts to JSON.
  ///
  /// [extra] is spread first; non-null typed fields are written after, so they
  /// take precedence on key collision.
  Map<String, dynamic> toJson() => {
    ...?extra,
    'voice_locale': ?voiceLocale,
    'language': ?language,
    'watermarking': ?watermarking,
    'input': input,
    if (model != null) 'model': model,
    if (voiceId != null) 'voice_id': voiceId,
    if (refAudio != null) 'ref_audio': refAudio,
    if (responseFormat != null) 'response_format': responseFormat!.value,
    if (stream != null) 'stream': stream,
    if (metadata != null) 'metadata': metadata,
    if (promptCacheKey != null) 'prompt_cache_key': promptCacheKey,
    if (expressiveness != null) 'expressiveness': expressiveness,
    if (phonemeHints case final hints?)
      'phoneme_hints': hints.map(
        (term, values) =>
            MapEntry(term, values.map((value) => value.value).toList()),
      ),
    if (conversationHistory case final history?)
      'conversation_history': history.map((turn) => turn.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  SpeechRequest copyWith({
    Object? voiceLocale = unsetCopyWithValue,
    Object? language = unsetCopyWithValue,
    Object? watermarking = unsetCopyWithValue,
    String? input,
    Object? model = unsetCopyWithValue,
    Object? voiceId = unsetCopyWithValue,
    Object? refAudio = unsetCopyWithValue,
    Object? responseFormat = unsetCopyWithValue,
    Object? stream = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
    Object? promptCacheKey = unsetCopyWithValue,
    Object? expressiveness = unsetCopyWithValue,
    Object? phonemeHints = unsetCopyWithValue,
    Object? conversationHistory = unsetCopyWithValue,
    Object? extra = unsetCopyWithValue,
  }) {
    return SpeechRequest(
      voiceLocale: voiceLocale == unsetCopyWithValue
          ? this.voiceLocale
          : voiceLocale as String?,
      language: language == unsetCopyWithValue
          ? this.language
          : language as String?,
      watermarking: watermarking == unsetCopyWithValue
          ? this.watermarking
          : watermarking as bool?,
      input: input ?? this.input,
      model: model == unsetCopyWithValue ? this.model : model as String?,
      voiceId: voiceId == unsetCopyWithValue
          ? this.voiceId
          : voiceId as String?,
      refAudio: refAudio == unsetCopyWithValue
          ? this.refAudio
          : refAudio as String?,
      responseFormat: responseFormat == unsetCopyWithValue
          ? this.responseFormat
          : responseFormat as SpeechOutputFormat?,
      stream: stream == unsetCopyWithValue ? this.stream : stream as bool?,
      metadata: metadata == unsetCopyWithValue
          ? this.metadata
          : metadata as Map<String, dynamic>?,
      promptCacheKey: promptCacheKey == unsetCopyWithValue
          ? this.promptCacheKey
          : promptCacheKey as String?,
      expressiveness: expressiveness == unsetCopyWithValue
          ? this.expressiveness
          : (expressiveness as num?)?.toDouble(),
      phonemeHints: phonemeHints == unsetCopyWithValue
          ? this.phonemeHints
          : (phonemeHints as Map?)?.cast<String, List<IpaPhoneme>>(),
      conversationHistory: conversationHistory == unsetCopyWithValue
          ? this.conversationHistory
          : (conversationHistory as List?)?.cast<SpeechTurn>(),
      extra: extra == unsetCopyWithValue
          ? this.extra
          : extra as Map<String, dynamic>?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpeechRequest &&
          voiceLocale == other.voiceLocale &&
          language == other.language &&
          watermarking == other.watermarking &&
          runtimeType == other.runtimeType &&
          input == other.input &&
          model == other.model &&
          voiceId == other.voiceId &&
          refAudio == other.refAudio &&
          responseFormat == other.responseFormat &&
          stream == other.stream &&
          mapsDeepEqual(metadata, other.metadata) &&
          promptCacheKey == other.promptCacheKey &&
          expressiveness == other.expressiveness &&
          mapsDeepEqual(phonemeHints, other.phonemeHints) &&
          listsEqual(conversationHistory, other.conversationHistory) &&
          mapsDeepEqual(extra, other.extra);

  @override
  int get hashCode => Object.hash(
    voiceLocale,
    language,
    watermarking,
    input,
    model,
    voiceId,
    refAudio,
    responseFormat,
    stream,
    mapDeepHashCode(metadata),
    promptCacheKey,
    expressiveness,
    mapDeepHashCode(phonemeHints),
    listHash(conversationHistory),
    mapDeepHashCode(extra),
  );

  @override
  String toString() =>
      'SpeechRequest(input: ${input.length > 50 ? '${input.substring(0, 50)}...' : input}, '
      'model: $model, '
      'voiceId: $voiceId, '
      'refAudio: ${refAudio != null ? '${refAudio!.length} chars' : null}, '
      'responseFormat: $responseFormat, '
      'stream: $stream, '
      'metadata: $metadata, '
      'promptCacheKey: $promptCacheKey, '
      'expressiveness: $expressiveness, '
      'phonemeHints: ${phonemeHints?.length}, '
      'conversationHistory: ${conversationHistory?.length}, '
      'extra: ${extra != null ? '${extra!.length} entries' : null}, '
      'language: $language, '
      'voiceLocale: $voiceLocale, '
      'watermarking: $watermarking)';
}
