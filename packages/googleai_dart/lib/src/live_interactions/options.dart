import '../models/interactions/generation_config.dart';
import '../models/interactions/interaction_input.dart';
import '../models/interactions/thinking_level.dart';
import '../models/interactions/tools/tools.dart';

/// Live Interactions models with distinct input and update rules.
enum LiveInteractionModel {
  /// Supports discrete turns and manual speech boundaries on WebSockets.
  live('gemini-live-1'),

  /// Requires continuous audio, including during pauses.
  duplex('gemini-live-duplex-1');

  /// Hosted model ID.
  final String id;

  const LiveInteractionModel(this.id);
}

/// Sensitivity for automatic speech detection.
enum LiveSpeechSensitivity {
  /// Low sensitivity.
  low,

  /// High sensitivity.
  high,
}

/// Audio settings for Live Interactions, independent of BidiGenerateContent.
class LiveInteractionAudioConfig {
  /// Use explicit activity boundaries over a Live 1 WebSocket.
  final bool manual;

  /// Automatic speech start threshold.
  final LiveSpeechSensitivity? startSensitivity;

  /// Automatic speech end threshold.
  final LiveSpeechSensitivity? endSensitivity;

  /// Audio retained before speech begins.
  final int? prefixPaddingMs;

  /// Silence required to mark the end of speech.
  final int? silenceDurationMs;

  /// Whether new speech interrupts current playback.
  final bool? interruptOnSpeech;

  /// Enter standby after 5 to 60 idle seconds.
  final int? standbySeconds;

  /// Creates a PCM16, 16 kHz mono input configuration.
  const LiveInteractionAudioConfig({
    this.manual = false,
    this.startSensitivity,
    this.endSensitivity,
    this.prefixPaddingMs,
    this.silenceDurationMs,
    this.interruptOnSpeech,
    this.standbySeconds,
  });

  /// Encodes the audio_config object.
  Map<String, dynamic> toJson() {
    final standby = standbySeconds;
    if (standby != null) {
      RangeError.checkValueInInterval(standby, 5, 60, 'standbySeconds');
    }
    if (manual &&
        (startSensitivity != null ||
            endSensitivity != null ||
            prefixPaddingMs != null ||
            silenceDurationMs != null)) {
      throw ArgumentError(
        'Manual detection cannot tune automatic speech detection.',
      );
    }
    return {
      'input_stream': 'audio/pcm;rate=16000',
      'vad_mode': manual ? 'manual' : 'auto',
      'start_of_speech_sensitivity': ?startSensitivity?.name,
      'end_of_speech_sensitivity': ?endSensitivity?.name,
      'prefix_padding_ms': ?prefixPaddingMs,
      'silence_duration_ms': ?silenceDurationMs,
      if (interruptOnSpeech != null)
        'activity_handling': interruptOnSpeech!
            ? 'start_of_activity_interrupts'
            : 'no_interruption',
      if (standby != null) 'standby_config': {'idle_timeout_seconds': standby},
    };
  }
}

/// Write-only parameters for live creation via REST or WebSocket.
class LiveInteractionOptions {
  /// Model to create or attach to.
  final LiveInteractionModel model;

  /// Initial instructions.
  final String? systemInstruction;

  /// Initial function declarations and Google Search.
  final List<InteractionTool>? tools;

  /// Prior context to insert silently when creating via REST.
  final InteractionInput? seed;

  /// Speech and reasoning configuration.
  final InteractionGenerationConfig? generationConfig;

  /// Live audio stream options.
  final LiveInteractionAudioConfig? audioConfig;

  /// Creates live model settings. Storage is always disabled.
  const LiveInteractionOptions({
    this.model = LiveInteractionModel.live,
    this.systemInstruction,
    this.tools,
    this.seed,
    this.generationConfig,
    this.audioConfig,
  });

  /// Encodes the model creation request.
  Map<String, dynamic> toJson() {
    if (model == LiveInteractionModel.duplex &&
        (audioConfig?.manual == true ||
            audioConfig?.startSensitivity != null ||
            audioConfig?.endSensitivity != null ||
            audioConfig?.prefixPaddingMs != null ||
            audioConfig?.silenceDurationMs != null ||
            audioConfig?.interruptOnSpeech != null ||
            generationConfig?.thinkingLevel ==
                InteractionThinkingLevel.minimal)) {
      throw ArgumentError(
        'Duplex requires automatic VAD and at least low thinking.',
      );
    }
    return {
      'model': model.id,
      'store': false,
      'system_instruction': ?systemInstruction,
      'tools': ?tools?.map((t) => t.toJson()).toList(),
      if (seed != null) ...{'input': seed!.toJson(), 'input_mode': 'silent'},
      if (generationConfig != null || audioConfig != null)
        'generation_config': {
          ...?generationConfig?.toJson(),
          'audio_config': ?audioConfig?.toJson(),
        },
    };
  }
}
