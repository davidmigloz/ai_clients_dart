import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'realtime_translation_session.dart';

// =============================================================================
// RealtimeTranslationClientEvent (sealed)
// =============================================================================

/// A client → server event for a Realtime translation session.
///
/// Discriminated by `type`:
///
/// - [RealtimeTranslationSessionUpdateEvent] — `session.update`
/// - [RealtimeTranslationInputAudioBufferAppendEvent] — `session.input_audio_buffer.append`
/// - [RealtimeTranslationSessionCloseEvent] — `session.close`
///
/// Unknown discriminators are surfaced as
/// [UnknownRealtimeTranslationClientEvent], preserving the raw payload.
sealed class RealtimeTranslationClientEvent {
  const RealtimeTranslationClientEvent();

  /// Creates from JSON.
  factory RealtimeTranslationClientEvent.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'translation.type');
    if (type.trim().isEmpty) {
      throw const FormatException('Missing translation event type');
    }
    _translationClientId(json);
    try {
      return switch (type) {
        'session.update' => RealtimeTranslationSessionUpdateEvent.fromJson(
          json,
        ),
        'session.input_audio_buffer.append' =>
          RealtimeTranslationInputAudioBufferAppendEvent.fromJson(json),
        'session.close' => RealtimeTranslationSessionCloseEvent.fromJson(json),
        _ => UnknownRealtimeTranslationClientEvent(freezeJsonObject(json)),
      };
    } on TypeError {
      throw FormatException('Invalid $type event payload');
    }
  }

  /// The discriminator value.
  String get type;

  /// Optional client-generated event id.
  String? get eventId;

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Send to update the translation session configuration.
@immutable
class RealtimeTranslationSessionUpdateEvent
    extends RealtimeTranslationClientEvent {
  /// Creates a [RealtimeTranslationSessionUpdateEvent].
  const RealtimeTranslationSessionUpdateEvent({
    required this.session,
    this.eventId,
  });

  /// Creates from JSON.
  factory RealtimeTranslationSessionUpdateEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.update') {
      throw FormatException(
        'RealtimeTranslationSessionUpdateEvent.fromJson expected type '
        '"session.update", got ${json['type']}',
      );
    }
    if (json['session'] == null) {
      throw const FormatException(
        'RealtimeTranslationSessionUpdateEvent.fromJson missing required '
        '"session" field',
      );
    }
    return RealtimeTranslationSessionUpdateEvent(
      session: RealtimeTranslationSessionUpdateRequest.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
      eventId: _translationClientId(json),
    );
  }

  /// Translation session fields to update. The session `type` and `model` are
  /// set at creation and cannot be changed via `session.update`.
  final RealtimeTranslationSessionUpdateRequest session;

  @override
  final String? eventId;

  @override
  String get type => 'session.update';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'session': session.toJson(),
    if (eventId != null) 'event_id': _checkedTranslationId(eventId!),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationSessionUpdateEvent &&
          runtimeType == other.runtimeType &&
          session == other.session &&
          eventId == other.eventId;

  @override
  int get hashCode => Object.hash(session, eventId);

  @override
  String toString() =>
      'RealtimeTranslationSessionUpdateEvent(eventId: $eventId, session: $session)';
}

/// Append base64-encoded audio bytes to the translation input buffer.
///
/// WebSocket translation sessions accept base64-encoded 24 kHz PCM16 mono
/// little-endian raw audio bytes. Note: this base64 is the **raw audio bytes
/// from the client**, *not* a request-factory data URL — the OpenAI-specific
/// `data:<mediaType>;base64,<data>` rule does not apply.
@immutable
class RealtimeTranslationInputAudioBufferAppendEvent
    extends RealtimeTranslationClientEvent {
  /// Creates a [RealtimeTranslationInputAudioBufferAppendEvent].
  const RealtimeTranslationInputAudioBufferAppendEvent({
    required this.audio,
    this.eventId,
  });

  /// Creates from JSON.
  factory RealtimeTranslationInputAudioBufferAppendEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.input_audio_buffer.append') {
      throw FormatException(
        'RealtimeTranslationInputAudioBufferAppendEvent.fromJson expected type '
        '"session.input_audio_buffer.append", got ${json['type']}',
      );
    }
    if (json['audio'] == null) {
      throw const FormatException(
        'RealtimeTranslationInputAudioBufferAppendEvent.fromJson missing '
        'required "audio" field',
      );
    }
    return RealtimeTranslationInputAudioBufferAppendEvent(
      audio: json['audio'] as String,
      eventId: _translationClientId(json),
    );
  }

  /// Base64-encoded 24 kHz PCM16 mono raw audio bytes.
  final String audio;

  @override
  final String? eventId;

  @override
  String get type => 'session.input_audio_buffer.append';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'audio': audio,
    if (eventId != null) 'event_id': _checkedTranslationId(eventId!),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationInputAudioBufferAppendEvent &&
          runtimeType == other.runtimeType &&
          audio == other.audio &&
          eventId == other.eventId;

  @override
  int get hashCode => Object.hash(audio, eventId);

  @override
  String toString() =>
      'RealtimeTranslationInputAudioBufferAppendEvent(eventId: $eventId, '
      'audio: <${audio.length} chars>)';
}

/// Gracefully close a translation session.
@immutable
class RealtimeTranslationSessionCloseEvent
    extends RealtimeTranslationClientEvent {
  /// Creates a [RealtimeTranslationSessionCloseEvent].
  const RealtimeTranslationSessionCloseEvent({this.eventId});

  /// Creates from JSON.
  factory RealtimeTranslationSessionCloseEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.close') {
      throw FormatException(
        'RealtimeTranslationSessionCloseEvent.fromJson expected type '
        '"session.close", got ${json['type']}',
      );
    }
    return RealtimeTranslationSessionCloseEvent(
      eventId: _translationClientId(json),
    );
  }

  @override
  final String? eventId;

  @override
  String get type => 'session.close';

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    if (eventId != null) 'event_id': _checkedTranslationId(eventId!),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationSessionCloseEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'RealtimeTranslationSessionCloseEvent(eventId: $eventId)';
}

/// Forward-compatible fallback for unknown translation client events.
@immutable
class UnknownRealtimeTranslationClientEvent
    extends RealtimeTranslationClientEvent {
  /// Creates from raw JSON.
  const UnknownRealtimeTranslationClientEvent(this.json);

  /// The raw JSON map preserved verbatim.
  final Map<String, dynamic> json;

  @override
  String get type => json['type'] as String? ?? '';

  @override
  String? get eventId => json['event_id'] as String?;

  @override
  Map<String, dynamic> toJson() => freezeJsonObject(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownRealtimeTranslationClientEvent &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(json, other.json);

  @override
  int get hashCode => mapDeepHashCode(json);

  @override
  String toString() => 'UnknownRealtimeTranslationClientEvent(type: $type)';
}

// =============================================================================
// RealtimeTranslationServerEvent (sealed)
// =============================================================================

/// A server → client event for a Realtime translation session.
///
/// Discriminated by `type`:
///
/// - [RealtimeTranslationErrorEvent] — `error` (shared with the regular
///   Realtime API)
/// - [RealtimeTranslationSessionCreatedEvent] — `session.created`
/// - [RealtimeTranslationSessionUpdatedEvent] — `session.updated`
/// - [RealtimeTranslationSessionClosedEvent] — `session.closed`
/// - [RealtimeTranslationInputTranscriptDeltaEvent] —
///   `session.input_transcript.delta`
/// - [RealtimeTranslationOutputTranscriptDeltaEvent] —
///   `session.output_transcript.delta`
/// - [RealtimeTranslationOutputAudioDeltaEvent] —
///   `session.output_audio.delta`
///
/// Unknown discriminators are surfaced as
/// [UnknownRealtimeTranslationServerEvent], preserving the raw payload.
sealed class RealtimeTranslationServerEvent {
  const RealtimeTranslationServerEvent();

  /// Creates from JSON.
  factory RealtimeTranslationServerEvent.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'translation.type');
    if (type.trim().isEmpty) {
      throw const FormatException('Missing translation event type');
    }
    optionalJsonString(json, 'event_id', 'translation');
    try {
      return switch (type) {
        'error' => RealtimeTranslationErrorEvent.fromJson(json),
        'session.created' => RealtimeTranslationSessionCreatedEvent.fromJson(
          json,
        ),
        'session.updated' => RealtimeTranslationSessionUpdatedEvent.fromJson(
          json,
        ),
        'session.closed' => RealtimeTranslationSessionClosedEvent.fromJson(
          json,
        ),
        'session.input_transcript.delta' =>
          RealtimeTranslationInputTranscriptDeltaEvent.fromJson(json),
        'session.output_transcript.delta' =>
          RealtimeTranslationOutputTranscriptDeltaEvent.fromJson(json),
        'session.output_audio.delta' =>
          RealtimeTranslationOutputAudioDeltaEvent.fromJson(json),
        _ => UnknownRealtimeTranslationServerEvent(freezeJsonObject(json)),
      };
    } on TypeError {
      throw FormatException('Invalid $type event payload');
    }
  }

  /// The discriminator value.
  String get type;

  /// The server-generated event id.
  String get eventId;

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

// -----------------------------------------------------------------------------
// RealtimeTranslationError
// -----------------------------------------------------------------------------

/// The `error` payload nested inside [RealtimeTranslationErrorEvent].
@immutable
class RealtimeTranslationError {
  /// Immutable original event fields, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationError].
  const RealtimeTranslationError({
    required this.type,
    required this.message,
    this.code,
    this.eventId,
    this.param,
  }) : rawJson = const {};
  const RealtimeTranslationError._received({
    required this.rawJson,
    required this.type,
    required this.message,
    this.code,
    this.eventId,
    this.param,
  });

  /// Creates from JSON.
  factory RealtimeTranslationError.fromJson(Map<String, dynamic> json) {
    return RealtimeTranslationError._received(
      rawJson: freezeJsonObject(json),
      type: requireJsonString(json['type'], 'RealtimeTranslationError.type'),
      message: requireJsonString(
        json['message'],
        'RealtimeTranslationError.message',
      ),
      code: json['code'] is String ? json['code'] as String : null,
      eventId: json['event_id'] is String ? json['event_id'] as String : null,
      param: json['param'] is String ? json['param'] as String : null,
    );
  }

  /// Error category (e.g. `'invalid_request_error'`, `'server_error'`).
  final String type;

  /// Human-readable error message.
  final String message;

  /// Optional machine-readable error code.
  final String? code;

  /// Optional event id of the originating client event.
  final String? eventId;

  /// Optional related parameter name.
  final String? param;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'message': message,
    if (code != null) 'code': code,
    if (eventId != null) 'event_id': eventId,
    if (param != null) 'param': param,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationError &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          message == other.message &&
          code == other.code &&
          eventId == other.eventId &&
          param == other.param;

  @override
  int get hashCode => Object.hash(type, message, code, eventId, param);

  @override
  String toString() =>
      'RealtimeTranslationError(type: $type, message: [redacted])';
}

/// Returned when an error occurs in a translation session.
@immutable
class RealtimeTranslationErrorEvent extends RealtimeTranslationServerEvent {
  /// Immutable original event fields, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationErrorEvent].
  const RealtimeTranslationErrorEvent({
    required this.eventId,
    required this.error,
  }) : rawJson = const {};
  const RealtimeTranslationErrorEvent._received({
    required this.rawJson,
    required this.eventId,
    required this.error,
  });

  /// Creates from JSON.
  factory RealtimeTranslationErrorEvent.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'error') {
      throw FormatException(
        'RealtimeTranslationErrorEvent.fromJson expected type "error", got '
        '${json['type']}',
      );
    }
    return RealtimeTranslationErrorEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(json['event_id'], 'translation.event_id'),
      error: RealtimeTranslationError.fromJson(
        json['error'] as Map<String, dynamic>,
      ),
    );
  }

  @override
  final String eventId;

  /// Error payload.
  final RealtimeTranslationError error;

  @override
  String get type => 'error';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'error': error.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationErrorEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          error == other.error;

  @override
  int get hashCode => Object.hash(eventId, error);

  @override
  String toString() =>
      'RealtimeTranslationErrorEvent(eventId: $eventId, error: $error)';
}

// -----------------------------------------------------------------------------
// session.created / session.updated / session.closed
// -----------------------------------------------------------------------------

/// Returned when a translation session is created.
@immutable
class RealtimeTranslationSessionCreatedEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationSessionCreatedEvent].
  const RealtimeTranslationSessionCreatedEvent({
    required this.eventId,
    required this.session,
  }) : rawJson = const {};
  const RealtimeTranslationSessionCreatedEvent._received({
    required this.rawJson,

    required this.eventId,
    required this.session,
  });

  /// Creates from JSON.
  factory RealtimeTranslationSessionCreatedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.created') {
      throw FormatException(
        'RealtimeTranslationSessionCreatedEvent.fromJson expected type '
        '"session.created", got ${json['type']}',
      );
    }
    return RealtimeTranslationSessionCreatedEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(json['event_id'], 'translation.event_id'),
      session: RealtimeTranslationSession.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
    );
  }

  @override
  final String eventId;

  /// The created translation session.
  final RealtimeTranslationSession session;

  @override
  String get type => 'session.created';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'session': session.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationSessionCreatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          session == other.session;

  @override
  int get hashCode => Object.hash(eventId, session);

  @override
  String toString() =>
      'RealtimeTranslationSessionCreatedEvent(eventId: $eventId, session: $session)';
}

/// Returned when a translation session is updated.
@immutable
class RealtimeTranslationSessionUpdatedEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationSessionUpdatedEvent].
  const RealtimeTranslationSessionUpdatedEvent({
    required this.eventId,
    required this.session,
  }) : rawJson = const {};
  const RealtimeTranslationSessionUpdatedEvent._received({
    required this.rawJson,

    required this.eventId,
    required this.session,
  });

  /// Creates from JSON.
  factory RealtimeTranslationSessionUpdatedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.updated') {
      throw FormatException(
        'RealtimeTranslationSessionUpdatedEvent.fromJson expected type '
        '"session.updated", got ${json['type']}',
      );
    }
    return RealtimeTranslationSessionUpdatedEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(json['event_id'], 'translation.event_id'),
      session: RealtimeTranslationSession.fromJson(
        json['session'] as Map<String, dynamic>,
      ),
    );
  }

  @override
  final String eventId;

  /// The updated translation session.
  final RealtimeTranslationSession session;

  @override
  String get type => 'session.updated';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'session': session.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationSessionUpdatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          session == other.session;

  @override
  int get hashCode => Object.hash(eventId, session);

  @override
  String toString() =>
      'RealtimeTranslationSessionUpdatedEvent(eventId: $eventId, session: $session)';
}

/// Returned when a translation session is closed.
@immutable
class RealtimeTranslationSessionClosedEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original event fields, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationSessionClosedEvent].
  const RealtimeTranslationSessionClosedEvent({required this.eventId})
    : rawJson = const {};
  const RealtimeTranslationSessionClosedEvent._received({
    required this.rawJson,
    required this.eventId,
  });

  /// Creates from JSON.
  factory RealtimeTranslationSessionClosedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.closed') {
      throw FormatException(
        'RealtimeTranslationSessionClosedEvent.fromJson expected type '
        '"session.closed", got ${json['type']}',
      );
    }
    return RealtimeTranslationSessionClosedEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(json['event_id'], 'translation.event_id'),
    );
  }

  @override
  final String eventId;

  @override
  String get type => 'session.closed';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationSessionClosedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'RealtimeTranslationSessionClosedEvent(eventId: $eventId)';
}

// -----------------------------------------------------------------------------
// transcript / audio deltas
// -----------------------------------------------------------------------------

/// Source-language transcript delta.
@immutable
class RealtimeTranslationInputTranscriptDeltaEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationInputTranscriptDeltaEvent].
  const RealtimeTranslationInputTranscriptDeltaEvent({
    required this.eventId,
    required this.delta,
    this.elapsedMs,
  }) : rawJson = const {};
  const RealtimeTranslationInputTranscriptDeltaEvent._received({
    required this.rawJson,

    required this.eventId,
    required this.delta,
    this.elapsedMs,
  });

  /// Creates from JSON.
  factory RealtimeTranslationInputTranscriptDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.input_transcript.delta') {
      throw FormatException(
        'RealtimeTranslationInputTranscriptDeltaEvent.fromJson expected type '
        '"session.input_transcript.delta", got ${json['type']}',
      );
    }
    return RealtimeTranslationInputTranscriptDeltaEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'RealtimeTranslationInputTranscriptDeltaEvent.event_id',
      ),
      delta: requireJsonString(
        json['delta'],
        'RealtimeTranslationInputTranscriptDeltaEvent.delta',
      ),
      elapsedMs: json['elapsed_ms'] is int ? json['elapsed_ms'] as int : null,
    );
  }

  @override
  final String eventId;

  /// Append-only source-language transcript fragment.
  final String delta;

  /// Optional elapsed time in milliseconds.
  final int? elapsedMs;

  @override
  String get type => 'session.input_transcript.delta';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'delta': delta,
    if (elapsedMs != null) 'elapsed_ms': elapsedMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationInputTranscriptDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          delta == other.delta &&
          elapsedMs == other.elapsedMs;

  @override
  int get hashCode => Object.hash(eventId, delta, elapsedMs);

  @override
  String toString() =>
      'RealtimeTranslationInputTranscriptDeltaEvent(eventId: $eventId, '
      'delta: [redacted], elapsedMs: $elapsedMs)';
}

/// Translated transcript delta.
@immutable
class RealtimeTranslationOutputTranscriptDeltaEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationOutputTranscriptDeltaEvent].
  const RealtimeTranslationOutputTranscriptDeltaEvent({
    required this.eventId,
    required this.delta,
    this.elapsedMs,
  }) : rawJson = const {};
  const RealtimeTranslationOutputTranscriptDeltaEvent._received({
    required this.rawJson,

    required this.eventId,
    required this.delta,
    this.elapsedMs,
  });

  /// Creates from JSON.
  factory RealtimeTranslationOutputTranscriptDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.output_transcript.delta') {
      throw FormatException(
        'RealtimeTranslationOutputTranscriptDeltaEvent.fromJson expected type '
        '"session.output_transcript.delta", got ${json['type']}',
      );
    }
    return RealtimeTranslationOutputTranscriptDeltaEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'RealtimeTranslationOutputTranscriptDeltaEvent.event_id',
      ),
      delta: requireJsonString(
        json['delta'],
        'RealtimeTranslationOutputTranscriptDeltaEvent.delta',
      ),
      elapsedMs: json['elapsed_ms'] is int ? json['elapsed_ms'] as int : null,
    );
  }

  @override
  final String eventId;

  /// Append-only translated transcript fragment.
  final String delta;

  /// Optional elapsed time in milliseconds.
  final int? elapsedMs;

  @override
  String get type => 'session.output_transcript.delta';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'delta': delta,
    if (elapsedMs != null) 'elapsed_ms': elapsedMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationOutputTranscriptDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          delta == other.delta &&
          elapsedMs == other.elapsedMs;

  @override
  int get hashCode => Object.hash(eventId, delta, elapsedMs);

  @override
  String toString() =>
      'RealtimeTranslationOutputTranscriptDeltaEvent(eventId: $eventId, '
      'delta: [redacted], elapsedMs: $elapsedMs)';
}

/// Translated output audio. Consume the full delta, whose length may vary.
///
/// `delta` is a base64-encoded **server-emitted** audio fragment. This is not
/// a request-factory base64 input, so the OpenAI-specific data-URL convention
/// does not apply here.
@immutable
class RealtimeTranslationOutputAudioDeltaEvent
    extends RealtimeTranslationServerEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeTranslationOutputAudioDeltaEvent].
  const RealtimeTranslationOutputAudioDeltaEvent({
    required this.eventId,
    required this.delta,
    this.format,
    this.sampleRate,
    this.channels,
    this.elapsedMs,
  }) : rawJson = const {};
  const RealtimeTranslationOutputAudioDeltaEvent._received({
    required this.rawJson,

    required this.eventId,
    required this.delta,
    this.format,
    this.sampleRate,
    this.channels,
    this.elapsedMs,
  });

  /// Creates from JSON.
  factory RealtimeTranslationOutputAudioDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['type'] != 'session.output_audio.delta') {
      throw FormatException(
        'RealtimeTranslationOutputAudioDeltaEvent.fromJson expected type '
        '"session.output_audio.delta", got ${json['type']}',
      );
    }
    return RealtimeTranslationOutputAudioDeltaEvent._received(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'RealtimeTranslationOutputAudioDeltaEvent.event_id',
      ),
      delta: requireJsonString(
        json['delta'],
        'RealtimeTranslationOutputAudioDeltaEvent.delta',
      ),
      format: json['format'] is String ? json['format'] as String : null,
      sampleRate: json['sample_rate'] is int
          ? json['sample_rate'] as int
          : null,
      channels: json['channels'] is int ? json['channels'] as int : null,
      elapsedMs: json['elapsed_ms'] is int ? json['elapsed_ms'] as int : null,
    );
  }

  @override
  final String eventId;

  /// Base64-encoded translated audio data (server-emitted PCM16).
  final String delta;

  /// Audio encoding for [delta]. The service emits `'pcm16'`. Other received values are retained for replay.
  final String? format;

  /// Sample rate of the audio delta. Defaults to 24000.
  final int? sampleRate;

  /// Number of audio channels. Defaults to 1.
  final int? channels;

  /// Optional alignment-frame timing.
  final int? elapsedMs;

  @override
  String get type => 'session.output_audio.delta';

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'delta': delta,
    if (format != null) 'format': format,
    if (sampleRate != null) 'sample_rate': sampleRate,
    if (channels != null) 'channels': channels,
    if (elapsedMs != null) 'elapsed_ms': elapsedMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeTranslationOutputAudioDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          delta == other.delta &&
          format == other.format &&
          sampleRate == other.sampleRate &&
          channels == other.channels &&
          elapsedMs == other.elapsedMs;

  @override
  int get hashCode =>
      Object.hash(eventId, delta, format, sampleRate, channels, elapsedMs);

  @override
  String toString() =>
      'RealtimeTranslationOutputAudioDeltaEvent(eventId: $eventId, '
      'delta: <${delta.length} chars>, sampleRate: $sampleRate, channels: $channels)';
}

/// Forward-compatible fallback for unknown translation server events.
@immutable
class UnknownRealtimeTranslationServerEvent
    extends RealtimeTranslationServerEvent {
  /// Creates from raw JSON.
  const UnknownRealtimeTranslationServerEvent(this.json);

  /// The raw JSON map preserved verbatim.
  final Map<String, dynamic> json;

  @override
  String get type => json['type'] as String? ?? '';

  @override
  String get eventId => (json['event_id'] as String?) ?? '';

  @override
  Map<String, dynamic> toJson() => freezeJsonObject(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownRealtimeTranslationServerEvent &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(json, other.json);

  @override
  int get hashCode => mapDeepHashCode(json);

  @override
  String toString() => 'UnknownRealtimeTranslationServerEvent(type: $type)';
}

String _checkedTranslationId(String value) {
  if (value.runes.length > 512) {
    throw const FormatException('event_id exceeds 512 characters');
  }
  return value;
}

String? _translationClientId(Map<String, dynamic> json) {
  final id = optionalJsonString(json, 'event_id', 'translation');
  return id == null ? null : _checkedTranslationId(id);
}
