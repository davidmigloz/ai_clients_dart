import 'package:meta/meta.dart';

import '../audio/audio_json_helpers.dart';
import '../audio/transcription.dart'
    show
        TranscriptTextUsageDuration,
        TranscriptTextUsageTokens,
        TranscriptUsage,
        TranscriptionLanguage;
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'realtime_session.dart';

// Re-exported so importers of `openai_dart_realtime.dart` alone can name
// the audio-transcription types used by [InputAudioTranscriptionCompletedEvent]
// (`usage`/`languages`) without also importing `openai_dart.dart`.
export '../audio/transcription.dart'
    show
        TranscriptTextUsageDuration,
        TranscriptTextUsageTokens,
        TranscriptUsage,
        TranscriptUsageInputTokenDetails,
        TranscriptUsageUnknown,
        TranscriptionLanguage;

part 'realtime_notifications.dart';

/// Base class for all realtime events.
///
/// Events are sent and received over the WebSocket connection.
///
/// **Wire names**: a few server events have multiple historical names
/// (e.g., `response.text.delta` and `response.output_text.delta`,
/// `response.audio.delta` and `response.output_audio.delta`,
/// `response.audio_transcript.delta` and `response.output_audio_transcript.delta`).
/// `fromJson` accepts either spelling and dispatches to the same Dart
/// class. Unrecognised event types fall through to
/// [UnknownRealtimeEvent] rather than throwing, so future server
/// additions don't break existing clients.
sealed class RealtimeEvent {
  /// Creates a [RealtimeEvent] from JSON.
  ///
  /// Unknown `type` values yield an [UnknownRealtimeEvent] preserving the
  /// raw payload — never throws on unrecognised discriminators.
  factory RealtimeEvent.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'RealtimeEvent.type');
    if (type.trim().isEmpty) {
      throw const FormatException('RealtimeEvent.type must not be empty');
    }
    optionalJsonString(json, 'event_id', 'RealtimeEvent');
    try {
      return switch (type) {
        // Session events
        'session.created' => SessionCreatedEvent.fromJson(json),
        'session.updated' => SessionUpdatedEvent.fromJson(json),

        // Conversation events
        'conversation.created' => ConversationCreatedEvent.fromJson(json),
        'conversation.item.added' => ConversationItemAddedEvent.fromJson(json),
        'conversation.item.created' => ConversationItemCreatedEvent.fromJson(
          json,
        ),
        'conversation.item.deleted' => ConversationItemDeletedEvent.fromJson(
          json,
        ),
        'conversation.item.truncated' =>
          ConversationItemTruncatedEvent.fromJson(json),

        // Input audio transcription events
        'conversation.item.input_audio_transcription.delta' =>
          InputAudioTranscriptionDeltaEvent.fromJson(json),
        'conversation.item.input_audio_transcription.completed' =>
          InputAudioTranscriptionCompletedEvent.fromJson(json),
        'conversation.item.input_audio_transcription.failed' =>
          InputAudioTranscriptionFailedEvent.fromJson(json),
        'conversation.item.input_audio_transcription.segment' =>
          InputAudioTranscriptionSegmentEvent.fromJson(json),

        // Input audio buffer events
        'input_audio_buffer.committed' =>
          InputAudioBufferCommittedEvent.fromJson(json),
        'input_audio_buffer.cleared' => InputAudioBufferClearedEvent.fromJson(
          json,
        ),
        'input_audio_buffer.speech_started' =>
          InputAudioBufferSpeechStartedEvent.fromJson(json),
        'input_audio_buffer.speech_stopped' =>
          InputAudioBufferSpeechStoppedEvent.fromJson(json),

        // Response events
        'response.created' => ResponseCreatedEvent.fromJson(json),
        'response.done' => ResponseDoneEvent.fromJson(json),
        'response.output_item.added' => ResponseOutputItemAddedEvent.fromJson(
          json,
        ),
        'response.output_item.done' => ResponseOutputItemDoneEvent.fromJson(
          json,
        ),
        'response.content_part.added' => ResponseContentPartAddedEvent.fromJson(
          json,
        ),
        'response.content_part.done' => ResponseContentPartDoneEvent.fromJson(
          json,
        ),

        // Text delta/done — accept either historical wire name.
        'response.text.delta' ||
        'response.output_text.delta' => ResponseTextDeltaEvent.fromJson(json),
        'response.text.done' ||
        'response.output_text.done' => ResponseTextDoneEvent.fromJson(json),

        // Audio transcript delta/done — accept either historical wire name.
        'response.audio_transcript.delta' ||
        'response.output_audio_transcript.delta' =>
          ResponseAudioTranscriptDeltaEvent.fromJson(json),
        'response.audio_transcript.done' ||
        'response.output_audio_transcript.done' =>
          ResponseAudioTranscriptDoneEvent.fromJson(json),

        // Audio delta/done — accept either historical wire name.
        'response.audio.delta' ||
        'response.output_audio.delta' => ResponseAudioDeltaEvent.fromJson(json),
        'response.audio.done' ||
        'response.output_audio.done' => ResponseAudioDoneEvent.fromJson(json),

        'response.function_call_arguments.delta' =>
          ResponseFunctionCallArgumentsDeltaEvent.fromJson(json),
        'response.function_call_arguments.done' =>
          ResponseFunctionCallArgumentsDoneEvent.fromJson(json),

        // Rate limit + error events.
        'rate_limits.updated' => RateLimitsUpdatedEvent.fromJson(json),
        'error' => ErrorEvent.fromJson(json),

        'conversation.item.done' => ConversationItemDoneEvent.fromJson(json),
        'conversation.item.retrieved' =>
          ConversationItemRetrievedEvent.fromJson(json),
        'input_audio_buffer.dtmf_event_received' =>
          InputAudioBufferDtmfReceivedEvent.fromJson(json),
        'input_audio_buffer.timeout_triggered' =>
          InputAudioBufferTimeoutTriggeredEvent.fromJson(json),
        'mcp_list_tools.completed' => McpListToolsCompletedEvent.fromJson(json),
        'mcp_list_tools.failed' => McpListToolsFailedEvent.fromJson(json),
        'mcp_list_tools.in_progress' => McpListToolsInProgressEvent.fromJson(
          json,
        ),
        'output_audio_buffer.cleared' => OutputAudioBufferClearedEvent.fromJson(
          json,
        ),
        'output_audio_buffer.started' => OutputAudioBufferStartedEvent.fromJson(
          json,
        ),
        'output_audio_buffer.stopped' => OutputAudioBufferStoppedEvent.fromJson(
          json,
        ),
        'response.mcp_call.completed' => ResponseMcpCallCompletedEvent.fromJson(
          json,
        ),
        'response.mcp_call.failed' => ResponseMcpCallFailedEvent.fromJson(json),
        'response.mcp_call.in_progress' =>
          ResponseMcpCallInProgressEvent.fromJson(json),
        'response.mcp_call_arguments.delta' =>
          ResponseMcpCallArgumentsDeltaEvent.fromJson(json),
        'response.mcp_call_arguments.done' =>
          ResponseMcpCallArgumentsDoneEvent.fromJson(json),
        'transcription_session.created' =>
          TranscriptionSessionCreatedEvent.fromJson(json),
        'transcription_session.updated' =>
          TranscriptionSessionUpdatedEvent.fromJson(json),
        _ => UnknownRealtimeEvent(freezeJsonObject(json)),
      };
    } on TypeError {
      throw FormatException('Invalid $type event payload');
    }
  }

  /// The event type.
  String get type;

  /// The event ID.
  String? get eventId;

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// Forward-compatible fallback for [RealtimeEvent] discriminators that this
/// client doesn't model individually.
///
/// Surfaces unrecognised wire `type` values without throwing so future
/// server additions or out-of-band frames don't break the event stream.
/// The raw JSON is preserved verbatim and round-trips through [toJson].
@immutable
class UnknownRealtimeEvent implements RealtimeEvent {
  /// Creates an [UnknownRealtimeEvent] from the raw JSON payload.
  const UnknownRealtimeEvent(this.json);

  /// The raw JSON map preserved verbatim.
  final Map<String, dynamic> json;

  @override
  String get type => (json['type'] as String?) ?? '';

  @override
  String? get eventId => json['event_id'] as String?;

  @override
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownRealtimeEvent &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(json, other.json);

  @override
  int get hashCode => mapDeepHashCode(json);

  @override
  String toString() => 'UnknownRealtimeEvent(type: $type)';
}

/// Session created event.
@immutable
class SessionCreatedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [SessionCreatedEvent].
  const SessionCreatedEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.session,
  });

  /// Creates a [SessionCreatedEvent] from JSON.
  factory SessionCreatedEvent.fromJson(Map<String, dynamic> json) {
    return SessionCreatedEvent(
      rawJson: freezeJsonObject(json),
      eventId: json['event_id'] as String,
      session: RealtimeSession.fromJson(
        requireJsonObject(json['session'], 'session'),
      ),
    );
  }

  @override
  String get type => 'session.created';

  @override
  final String eventId;

  /// The session that was created.
  final RealtimeSession session;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'session': {...session.toJson(), ...session.rawJson},
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionCreatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'SessionCreatedEvent(eventId: $eventId)';
}

/// Session updated event.
@immutable
class SessionUpdatedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [SessionUpdatedEvent].
  const SessionUpdatedEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.session,
  });

  /// Creates a [SessionUpdatedEvent] from JSON.
  factory SessionUpdatedEvent.fromJson(Map<String, dynamic> json) {
    return SessionUpdatedEvent(
      rawJson: freezeJsonObject(json),
      eventId: json['event_id'] as String,
      session: RealtimeSession.fromJson(
        requireJsonObject(json['session'], 'session'),
      ),
    );
  }

  @override
  String get type => 'session.updated';

  @override
  final String eventId;

  /// The updated session.
  final RealtimeSession session;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'session': {...session.toJson(), ...session.rawJson},
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionUpdatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'SessionUpdatedEvent(eventId: $eventId)';
}

/// Conversation created event.
@immutable
class ConversationCreatedEvent implements RealtimeEvent {
  /// Creates a [ConversationCreatedEvent].
  const ConversationCreatedEvent({
    required this.eventId,
    required this.conversation,
  });

  /// Creates a [ConversationCreatedEvent] from JSON.
  factory ConversationCreatedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationCreatedEvent(
      eventId: json['event_id'] as String,
      conversation: freezeJsonObject(
        requireJsonObject(json['conversation'], 'conversation'),
      ),
    );
  }

  @override
  String get type => 'conversation.created';

  @override
  final String eventId;

  /// The conversation data.
  final Map<String, dynamic> conversation;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'conversation': conversation,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationCreatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ConversationCreatedEvent(eventId: $eventId)';
}

/// Conversation item created event.
@immutable
class ConversationItemCreatedEvent implements RealtimeEvent {
  /// Creates a [ConversationItemCreatedEvent].
  const ConversationItemCreatedEvent({
    required this.eventId,
    this.previousItemId,
    required this.item,
  });

  /// Creates a [ConversationItemCreatedEvent] from JSON.
  factory ConversationItemCreatedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationItemCreatedEvent(
      eventId: json['event_id'] as String,
      previousItemId: json['previous_item_id'] as String?,
      item: freezeJsonObject(requireJsonObject(json['item'], 'item')),
    );
  }

  @override
  String get type => 'conversation.item.created';

  @override
  final String eventId;

  /// The ID of the previous item.
  final String? previousItemId;

  /// The created item.
  final Map<String, dynamic> item;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    if (previousItemId != null) 'previous_item_id': previousItemId,
    'item': item,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationItemCreatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ConversationItemCreatedEvent(eventId: $eventId)';
}

/// Conversation item added event.
///
/// The server emits `conversation.item.added` when a new item is appended
/// to the conversation (e.g., immediately after the client sends
/// `conversation.item.create`). For most flows this is the primary
/// item-creation signal; `conversation.item.created` is emitted for
/// `item_reference` lookup paths in some flows.
@immutable
class ConversationItemAddedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ConversationItemAddedEvent].
  const ConversationItemAddedEvent({
    this.rawJson = const {},
    required this.eventId,
    this.previousItemId,
    required this.item,
  });

  /// Creates a [ConversationItemAddedEvent] from JSON.
  factory ConversationItemAddedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationItemAddedEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ConversationItemAddedEvent.event_id',
      ),
      previousItemId: json['previous_item_id'] as String?,
      item: freezeJsonObject(requireJsonObject(json['item'], 'item')),
    );
  }

  @override
  String get type => 'conversation.item.added';

  @override
  final String eventId;

  /// The ID of the previous item, if any.
  final String? previousItemId;

  /// The newly added item.
  final Map<String, dynamic> item;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    if (previousItemId != null) 'previous_item_id': previousItemId,
    'item': item,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationItemAddedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ConversationItemAddedEvent(eventId: $eventId)';
}

/// Conversation item deleted event.
@immutable
class ConversationItemDeletedEvent implements RealtimeEvent {
  /// Creates a [ConversationItemDeletedEvent].
  const ConversationItemDeletedEvent({
    required this.eventId,
    required this.itemId,
  });

  /// Creates a [ConversationItemDeletedEvent] from JSON.
  factory ConversationItemDeletedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationItemDeletedEvent(
      eventId: json['event_id'] as String,
      itemId: json['item_id'] as String,
    );
  }

  @override
  String get type => 'conversation.item.deleted';

  @override
  final String eventId;

  /// The deleted item ID.
  final String itemId;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'item_id': itemId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationItemDeletedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ConversationItemDeletedEvent(itemId: $itemId)';
}

/// Conversation item truncated event.
@immutable
class ConversationItemTruncatedEvent implements RealtimeEvent {
  /// Creates a [ConversationItemTruncatedEvent].
  const ConversationItemTruncatedEvent({
    required this.eventId,
    required this.itemId,
    required this.contentIndex,
    required this.audioEndMs,
  });

  /// Creates a [ConversationItemTruncatedEvent] from JSON.
  factory ConversationItemTruncatedEvent.fromJson(Map<String, dynamic> json) {
    return ConversationItemTruncatedEvent(
      eventId: json['event_id'] as String,
      itemId: json['item_id'] as String,
      contentIndex: json['content_index'] as int,
      audioEndMs: json['audio_end_ms'] as int,
    );
  }

  @override
  String get type => 'conversation.item.truncated';

  @override
  final String eventId;

  /// The truncated item ID.
  final String itemId;

  /// The content index.
  final int contentIndex;

  /// The audio end time in milliseconds.
  final int audioEndMs;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'item_id': itemId,
    'content_index': contentIndex,
    'audio_end_ms': audioEndMs,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationItemTruncatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ConversationItemTruncatedEvent(itemId: $itemId)';
}

/// One token's log probability in a Realtime input transcription delta.
///
/// All three native fields are required. Future finite JSON metadata is retained.
@immutable
final class RealtimeTranscriptionLogprob {
  /// Snapshots token bytes and optional future provider metadata.
  RealtimeTranscriptionLogprob({
    required this.token,
    required this.logprob,
    required List<int> bytes,
    Map<String, dynamic> rawJson = const {},
  }) : bytes = List<int>.unmodifiable(bytes),
       rawJson = snapshotAudioJson(rawJson, 'RealtimeTranscriptionLogprob') {
    if (!logprob.isFinite || this.bytes.any((byte) => !byte.isFinite)) {
      throw const FormatException(
        'RealtimeTranscriptionLogprob: expected finite numbers',
      );
    }
  }

  /// Parses required native fields without coercion or rounding.
  factory RealtimeTranscriptionLogprob.fromJson(Map<String, dynamic> json) {
    final snapshot = snapshotAudioJson(json, 'RealtimeTranscriptionLogprob');
    final bytes = snapshot['bytes'];
    if (bytes is! List) {
      throw const FormatException(
        'RealtimeTranscriptionLogprob.bytes: expected an array',
      );
    }
    return RealtimeTranscriptionLogprob(
      token: requireJsonString(
        snapshot['token'],
        'RealtimeTranscriptionLogprob.token',
      ),
      logprob: requireAudioNumber(
        snapshot['logprob'],
        'RealtimeTranscriptionLogprob.logprob',
      ),
      bytes: [
        for (final byte in bytes)
          requireAudioInt(byte, 'RealtimeTranscriptionLogprob.bytes'),
      ],
      rawJson: snapshot,
    );
  }

  /// Exact token text.
  final String token;

  /// Finite log probability.
  final double logprob;

  /// Exact integer byte array; the schema imposes no byte bounds.
  final List<int> bytes;

  /// Immutable future provider metadata; typed fields are authoritative.
  final Map<String, dynamic> rawJson;

  /// Emits typed fields and preserved future JSON.
  Map<String, dynamic> toJson() => mergeAudioJson(
    rawJson,
    const {'token', 'logprob', 'bytes'},
    {'token': token, 'logprob': logprob, 'bytes': bytes},
  );

  /// Copies values while retaining future metadata.
  RealtimeTranscriptionLogprob copyWith({
    String? token,
    double? logprob,
    List<int>? bytes,
  }) => RealtimeTranscriptionLogprob(
    token: token ?? this.token,
    logprob: logprob ?? this.logprob,
    bytes: bytes ?? this.bytes,
    rawJson: rawJson,
  );
  @override
  bool operator ==(Object other) =>
      other is RealtimeTranscriptionLogprob &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() => 'RealtimeTranscriptionLogprob([REDACTED])';
}

/// Input audio transcription delta event.
///
/// Content index and delta may be absent, but their wire values cannot be null.
/// Log probabilities may be absent, null, empty, or populated independently.
@immutable
class InputAudioTranscriptionDeltaEvent implements RealtimeEvent {
  /// Snapshots optional log probabilities and future provider metadata.
  InputAudioTranscriptionDeltaEvent({
    required this.eventId,
    required this.itemId,
    this.contentIndex,
    this.delta,
    this.obfuscation,
    List<RealtimeTranscriptionLogprob>? logprobs,
    bool hasLogprobs = false,
    Map<String, dynamic> rawJson = const {},
  }) : logprobs = logprobs == null
           ? null
           : List<RealtimeTranscriptionLogprob>.unmodifiable(logprobs),
       hasLogprobs = hasLogprobs || logprobs != null,
       rawJson = snapshotAudioJson(
         rawJson,
         'InputAudioTranscriptionDeltaEvent',
       ) {
    if (contentIndex != null && !contentIndex!.isFinite) {
      throw const FormatException(
        'InputAudioTranscriptionDeltaEvent.contentIndex: expected a finite integer',
      );
    }
  }

  /// Parses the required IDs and optional native fields.
  factory InputAudioTranscriptionDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    const context = 'InputAudioTranscriptionDeltaEvent';
    final snapshot = snapshotAudioJson(json, context);
    requireJsonType(
      snapshot,
      'conversation.item.input_audio_transcription.delta',
      context,
    );
    final logprobs = snapshot['logprobs'];
    if (logprobs != null && logprobs is! List) {
      throw const FormatException(
        '$context.logprobs: expected an array or null',
      );
    }
    return InputAudioTranscriptionDeltaEvent(
      eventId: requireJsonString(snapshot['event_id'], '$context.event_id'),
      itemId: requireJsonString(snapshot['item_id'], '$context.item_id'),
      contentIndex: snapshot.containsKey('content_index')
          ? requireAudioInt(snapshot['content_index'], '$context.content_index')
          : null,
      delta: optionalJsonString(snapshot, 'delta', context),
      obfuscation: optionalJsonString(
        snapshot,
        'obfuscation',
        context,
        nullable: true,
      ),
      logprobs: logprobs == null
          ? null
          : [
              for (final value in logprobs as List)
                RealtimeTranscriptionLogprob.fromJson(
                  requireJsonObject(value, '$context.logprobs'),
                ),
            ],
      hasLogprobs: snapshot.containsKey('logprobs'),
      rawJson: snapshot,
    );
  }
  @override
  String get type => 'conversation.item.input_audio_transcription.delta';
  @override
  final String eventId;

  /// The item ID.
  final String itemId;

  /// Optional content index. Absence is represented by null.
  final int? contentIndex;

  /// Optional transcription delta. Absence is represented by null.
  final String? delta;

  /// Optional legacy obfuscation string, retained for compatibility.
  final String? obfuscation;

  /// Optional nullable per-token log probabilities.
  final List<RealtimeTranscriptionLogprob>? logprobs;

  /// Distinguishes omitted [logprobs] from explicit null.
  final bool hasLogprobs;

  /// Immutable future provider metadata; typed fields are authoritative.
  final Map<String, dynamic> rawJson;
  @override
  Map<String, dynamic> toJson() => mergeAudioJson(
    rawJson,
    const {
      'type',
      'event_id',
      'item_id',
      'content_index',
      'delta',
      'obfuscation',
      'logprobs',
    },
    {
      'type': type,
      'event_id': eventId,
      'item_id': itemId,
      if (contentIndex != null) 'content_index': contentIndex,
      if (delta != null) 'delta': delta,
      if (obfuscation != null) 'obfuscation': obfuscation,
      if (hasLogprobs)
        'logprobs': logprobs?.map((value) => value.toJson()).toList(),
    },
  );

  /// Copies optional fields; clearing logprobs omits its wire key.
  InputAudioTranscriptionDeltaEvent copyWith({
    String? eventId,
    String? itemId,
    Object? contentIndex = unsetCopyWithValue,
    Object? delta = unsetCopyWithValue,
    Object? obfuscation = unsetCopyWithValue,
    Object? logprobs = unsetCopyWithValue,
    bool clearLogprobs = false,
  }) => InputAudioTranscriptionDeltaEvent(
    eventId: eventId ?? this.eventId,
    itemId: itemId ?? this.itemId,
    contentIndex: identical(contentIndex, unsetCopyWithValue)
        ? this.contentIndex
        : contentIndex == null
        ? null
        : requireAudioInt(
            contentIndex,
            'InputAudioTranscriptionDeltaEvent.contentIndex',
          ),
    delta: identical(delta, unsetCopyWithValue)
        ? this.delta
        : delta == null
        ? null
        : requireJsonString(delta, 'InputAudioTranscriptionDeltaEvent.delta'),
    obfuscation: identical(obfuscation, unsetCopyWithValue)
        ? this.obfuscation
        : obfuscation == null
        ? null
        : requireJsonString(
            obfuscation,
            'InputAudioTranscriptionDeltaEvent.obfuscation',
          ),
    logprobs: clearLogprobs
        ? null
        : identical(logprobs, unsetCopyWithValue)
        ? this.logprobs
        : _copyRealtimeLogprobs(logprobs),
    hasLogprobs:
        !clearLogprobs &&
        (!identical(logprobs, unsetCopyWithValue) || hasLogprobs),
    rawJson: rawJson,
  );
  @override
  bool operator ==(Object other) =>
      other is InputAudioTranscriptionDeltaEvent &&
      runtimeType == other.runtimeType &&
      mapsDeepEqual(toJson(), other.toJson());
  @override
  int get hashCode => mapDeepHashCode(toJson());
  @override
  String toString() => 'InputAudioTranscriptionDeltaEvent([REDACTED])';
}

List<RealtimeTranscriptionLogprob>? _copyRealtimeLogprobs(Object? value) {
  if (value == null) return null;
  if (value is! List ||
      value.any((item) => item is! RealtimeTranscriptionLogprob)) {
    throw const FormatException(
      'InputAudioTranscriptionDeltaEvent.logprobs: expected token log probabilities',
    );
  }
  return value.cast<RealtimeTranscriptionLogprob>();
}

/// Input audio transcription completed event.
///
/// Sent when input audio transcription is completed.
@immutable
class InputAudioTranscriptionCompletedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates an [InputAudioTranscriptionCompletedEvent].
  const InputAudioTranscriptionCompletedEvent({
    this.rawJson = const {},
    this.logprobs,
    required this.eventId,
    required this.itemId,
    required this.contentIndex,
    required this.transcript,
    this.usage,
    this.languages,
  });

  /// Creates an [InputAudioTranscriptionCompletedEvent] from JSON.
  factory InputAudioTranscriptionCompletedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json.containsKey('type')) {
      requireJsonType(
        json,
        'conversation.item.input_audio_transcription.completed',
        'InputAudioTranscriptionCompletedEvent',
      );
    }
    return InputAudioTranscriptionCompletedEvent(
      rawJson: freezeJsonObject(json),
      logprobs: json['logprobs'] == null
          ? null
          : responseRows(
              json['logprobs'],
              'transcription.logprobs',
              RealtimeTranscriptionLogprob.fromJson,
            ),
      eventId: requireJsonString(
        json['event_id'],
        'InputAudioTranscriptionCompletedEvent.event_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'InputAudioTranscriptionCompletedEvent.item_id',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'InputAudioTranscriptionCompletedEvent.content_index',
      ),
      transcript: requireJsonString(
        json['transcript'],
        'InputAudioTranscriptionCompletedEvent.transcript',
      ),
      usage: json['usage'] != null
          ? TranscriptUsage.fromJson(json['usage'] as Map<String, dynamic>)
          : null,
      languages: json['languages'] == null
          ? null
          : responseRows(
              json['languages'],
              'languages',
              TranscriptionLanguage.fromJson,
            ),
    );
  }

  @override
  String get type => 'conversation.item.input_audio_transcription.completed';

  @override
  final String eventId;

  /// The item ID.
  final String itemId;

  /// The content index.
  final int contentIndex;

  /// The complete transcript.
  final String transcript;

  /// Billed usage for this transcription.
  ///
  /// Tokens ([TranscriptTextUsageTokens]) for `gpt-4o-transcribe`-class
  /// models, duration ([TranscriptTextUsageDuration]) for Whisper-class
  /// models.
  final TranscriptUsage? usage;

  /// The languages detected in the input audio.
  final List<TranscriptionLanguage>? languages;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'item_id': itemId,
    'content_index': contentIndex,
    'transcript': transcript,
    'logprobs': ?logprobs?.map((e) => e.toJson()).toList(),
    if (usage != null) 'usage': usage!.toJson(),
    if (languages != null)
      'languages': languages!.map((l) => l.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioTranscriptionCompletedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'InputAudioTranscriptionCompletedEvent(${transcript.length} chars)';

  /// Token scores for a completed transcript.
  final List<RealtimeTranscriptionLogprob>? logprobs;
}

/// Input audio transcription failed event.
///
/// Sent when input audio transcription fails.
@immutable
class InputAudioTranscriptionFailedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates an [InputAudioTranscriptionFailedEvent].
  const InputAudioTranscriptionFailedEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.itemId,
    required this.contentIndex,
    required this.error,
  });

  /// Creates an [InputAudioTranscriptionFailedEvent] from JSON.
  factory InputAudioTranscriptionFailedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json.containsKey('type')) {
      requireJsonType(
        json,
        'conversation.item.input_audio_transcription.failed',
        'InputAudioTranscriptionFailedEvent',
      );
    }
    return InputAudioTranscriptionFailedEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'InputAudioTranscriptionFailedEvent.event_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'InputAudioTranscriptionFailedEvent.item_id',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'InputAudioTranscriptionFailedEvent.content_index',
      ),
      error: RealtimeError.fromJson(
        requireJsonObject(json['error'], 'transcription.error'),
        transcription: true,
      ),
    );
  }

  @override
  String get type => 'conversation.item.input_audio_transcription.failed';

  @override
  final String eventId;

  /// The item ID.
  final String itemId;

  /// The content index.
  final int contentIndex;

  /// The error details.
  final RealtimeError error;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'item_id': itemId,
    'content_index': contentIndex,
    'error': error.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioTranscriptionFailedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'InputAudioTranscriptionFailedEvent(error: ${error.code})';
}

/// Input audio transcription segment event.
///
/// Sent when a transcription segment is available.
@immutable
class InputAudioTranscriptionSegmentEvent implements RealtimeEvent {
  /// Creates an [InputAudioTranscriptionSegmentEvent].
  const InputAudioTranscriptionSegmentEvent({
    required this.eventId,
    required this.itemId,
    required this.contentIndex,
    required this.text,
    required this.id,
    this.speaker,
    required this.start,
    required this.end,
  });

  /// Creates an [InputAudioTranscriptionSegmentEvent] from JSON.
  factory InputAudioTranscriptionSegmentEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    return InputAudioTranscriptionSegmentEvent(
      eventId: json['event_id'] as String,
      itemId: json['item_id'] as String,
      contentIndex: json['content_index'] as int,
      text: json['text'] as String,
      id: json['id'] as String,
      speaker: json['speaker'] as String?,
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
    );
  }

  @override
  String get type => 'conversation.item.input_audio_transcription.segment';

  @override
  final String eventId;

  /// The item ID.
  final String itemId;

  /// The content index.
  final int contentIndex;

  /// The transcription text for this segment.
  final String text;

  /// The segment ID.
  final String id;

  /// The speaker identifier.
  final String? speaker;

  /// Start time in seconds.
  final double start;

  /// End time in seconds.
  final double end;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'item_id': itemId,
    'content_index': contentIndex,
    'text': text,
    'id': id,
    if (speaker != null) 'speaker': speaker,
    'start': start,
    'end': end,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioTranscriptionSegmentEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'InputAudioTranscriptionSegmentEvent(text: ${text.length} chars)';
}

/// Input audio buffer committed event.
@immutable
class InputAudioBufferCommittedEvent implements RealtimeEvent {
  /// Creates an [InputAudioBufferCommittedEvent].
  const InputAudioBufferCommittedEvent({
    required this.eventId,
    required this.previousItemId,
    required this.itemId,
  });

  /// Creates an [InputAudioBufferCommittedEvent] from JSON.
  factory InputAudioBufferCommittedEvent.fromJson(Map<String, dynamic> json) {
    return InputAudioBufferCommittedEvent(
      eventId: json['event_id'] as String,
      previousItemId: json['previous_item_id'] as String?,
      itemId: json['item_id'] as String,
    );
  }

  @override
  String get type => 'input_audio_buffer.committed';

  @override
  final String eventId;

  /// The previous item ID.
  final String? previousItemId;

  /// The new item ID.
  final String itemId;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    if (previousItemId != null) 'previous_item_id': previousItemId,
    'item_id': itemId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioBufferCommittedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'InputAudioBufferCommittedEvent(itemId: $itemId)';
}

/// Input audio buffer cleared event.
@immutable
class InputAudioBufferClearedEvent implements RealtimeEvent {
  /// Creates an [InputAudioBufferClearedEvent].
  const InputAudioBufferClearedEvent({required this.eventId});

  /// Creates an [InputAudioBufferClearedEvent] from JSON.
  factory InputAudioBufferClearedEvent.fromJson(Map<String, dynamic> json) {
    return InputAudioBufferClearedEvent(eventId: json['event_id'] as String);
  }

  @override
  String get type => 'input_audio_buffer.cleared';

  @override
  final String eventId;

  @override
  Map<String, dynamic> toJson() => {'type': type, 'event_id': eventId};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioBufferClearedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'InputAudioBufferClearedEvent(eventId: $eventId)';
}

/// Input audio buffer speech started event.
@immutable
class InputAudioBufferSpeechStartedEvent implements RealtimeEvent {
  /// Creates an [InputAudioBufferSpeechStartedEvent].
  const InputAudioBufferSpeechStartedEvent({
    required this.eventId,
    required this.audioStartMs,
    required this.itemId,
  });

  /// Creates an [InputAudioBufferSpeechStartedEvent] from JSON.
  factory InputAudioBufferSpeechStartedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    return InputAudioBufferSpeechStartedEvent(
      eventId: json['event_id'] as String,
      audioStartMs: json['audio_start_ms'] as int,
      itemId: json['item_id'] as String,
    );
  }

  @override
  String get type => 'input_audio_buffer.speech_started';

  @override
  final String eventId;

  /// When speech started in the audio buffer.
  final int audioStartMs;

  /// The item ID.
  final String itemId;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'audio_start_ms': audioStartMs,
    'item_id': itemId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioBufferSpeechStartedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'InputAudioBufferSpeechStartedEvent(audioStartMs: $audioStartMs)';
}

/// Input audio buffer speech stopped event.
@immutable
class InputAudioBufferSpeechStoppedEvent implements RealtimeEvent {
  /// Creates an [InputAudioBufferSpeechStoppedEvent].
  const InputAudioBufferSpeechStoppedEvent({
    required this.eventId,
    required this.audioEndMs,
    required this.itemId,
  });

  /// Creates an [InputAudioBufferSpeechStoppedEvent] from JSON.
  factory InputAudioBufferSpeechStoppedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    return InputAudioBufferSpeechStoppedEvent(
      eventId: json['event_id'] as String,
      audioEndMs: json['audio_end_ms'] as int,
      itemId: json['item_id'] as String,
    );
  }

  @override
  String get type => 'input_audio_buffer.speech_stopped';

  @override
  final String eventId;

  /// When speech stopped.
  final int audioEndMs;

  /// The item ID.
  final String itemId;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'audio_end_ms': audioEndMs,
    'item_id': itemId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputAudioBufferSpeechStoppedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'InputAudioBufferSpeechStoppedEvent(audioEndMs: $audioEndMs)';
}

/// Response created event.
@immutable
class ResponseCreatedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseCreatedEvent].
  const ResponseCreatedEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.response,
  });

  /// Creates a [ResponseCreatedEvent] from JSON.
  factory ResponseCreatedEvent.fromJson(Map<String, dynamic> json) {
    return ResponseCreatedEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseCreatedEvent.event_id',
      ),
      response: freezeJsonObject(
        requireJsonObject(json['response'], 'response'),
      ),
    );
  }

  @override
  String get type => 'response.created';

  @override
  final String eventId;

  /// The response data.
  final Map<String, dynamic> response;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'response': response,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseCreatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseCreatedEvent(eventId: $eventId)';
}

/// Response done event.
@immutable
class ResponseDoneEvent implements RealtimeEvent {
  /// Creates a [ResponseDoneEvent].
  const ResponseDoneEvent({required this.eventId, required this.response});

  /// Creates a [ResponseDoneEvent] from JSON.
  factory ResponseDoneEvent.fromJson(Map<String, dynamic> json) {
    return ResponseDoneEvent(
      eventId: json['event_id'] as String,
      response: freezeJsonObject(
        requireJsonObject(json['response'], 'response'),
      ),
    );
  }

  @override
  String get type => 'response.done';

  @override
  final String eventId;

  /// The completed response.
  final Map<String, dynamic> response;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'response': response,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseDoneEvent(eventId: $eventId)';
}

/// Response output item added event.
@immutable
class ResponseOutputItemAddedEvent implements RealtimeEvent {
  /// Creates a [ResponseOutputItemAddedEvent].
  const ResponseOutputItemAddedEvent({
    required this.eventId,
    required this.responseId,
    required this.outputIndex,
    required this.item,
  });

  /// Creates a [ResponseOutputItemAddedEvent] from JSON.
  factory ResponseOutputItemAddedEvent.fromJson(Map<String, dynamic> json) {
    return ResponseOutputItemAddedEvent(
      eventId: json['event_id'] as String,
      responseId: json['response_id'] as String,
      outputIndex: json['output_index'] as int,
      item: freezeJsonObject(requireJsonObject(json['item'], 'item')),
    );
  }

  @override
  String get type => 'response.output_item.added';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The output index.
  final int outputIndex;

  /// The added item.
  final Map<String, dynamic> item;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'output_index': outputIndex,
    'item': item,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseOutputItemAddedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseOutputItemAddedEvent(outputIndex: $outputIndex)';
}

/// Response output item done event.
@immutable
class ResponseOutputItemDoneEvent implements RealtimeEvent {
  /// Creates a [ResponseOutputItemDoneEvent].
  const ResponseOutputItemDoneEvent({
    required this.eventId,
    required this.responseId,
    required this.outputIndex,
    required this.item,
  });

  /// Creates a [ResponseOutputItemDoneEvent] from JSON.
  factory ResponseOutputItemDoneEvent.fromJson(Map<String, dynamic> json) {
    return ResponseOutputItemDoneEvent(
      eventId: json['event_id'] as String,
      responseId: json['response_id'] as String,
      outputIndex: json['output_index'] as int,
      item: freezeJsonObject(requireJsonObject(json['item'], 'item')),
    );
  }

  @override
  String get type => 'response.output_item.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The output index.
  final int outputIndex;

  /// The completed item.
  final Map<String, dynamic> item;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'output_index': outputIndex,
    'item': item,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseOutputItemDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseOutputItemDoneEvent(outputIndex: $outputIndex)';
}

/// Response content part added event.
@immutable
class ResponseContentPartAddedEvent implements RealtimeEvent {
  /// Creates a [ResponseContentPartAddedEvent].
  const ResponseContentPartAddedEvent({
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.part,
  });

  /// Creates a [ResponseContentPartAddedEvent] from JSON.
  factory ResponseContentPartAddedEvent.fromJson(Map<String, dynamic> json) {
    return ResponseContentPartAddedEvent(
      eventId: json['event_id'] as String,
      responseId: json['response_id'] as String,
      itemId: json['item_id'] as String,
      outputIndex: json['output_index'] as int,
      contentIndex: json['content_index'] as int,
      part: freezeJsonObject(requireJsonObject(json['part'], 'part')),
    );
  }

  @override
  String get type => 'response.content_part.added';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The added content part.
  final Map<String, dynamic> part;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'part': part,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseContentPartAddedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseContentPartAddedEvent(contentIndex: $contentIndex)';
}

/// Response content part done event.
@immutable
class ResponseContentPartDoneEvent implements RealtimeEvent {
  /// Creates a [ResponseContentPartDoneEvent].
  const ResponseContentPartDoneEvent({
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.part,
  });

  /// Creates a [ResponseContentPartDoneEvent] from JSON.
  factory ResponseContentPartDoneEvent.fromJson(Map<String, dynamic> json) {
    return ResponseContentPartDoneEvent(
      eventId: json['event_id'] as String,
      responseId: json['response_id'] as String,
      itemId: json['item_id'] as String,
      outputIndex: json['output_index'] as int,
      contentIndex: json['content_index'] as int,
      part: freezeJsonObject(requireJsonObject(json['part'], 'part')),
    );
  }

  @override
  String get type => 'response.content_part.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The completed content part.
  final Map<String, dynamic> part;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'part': part,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseContentPartDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseContentPartDoneEvent(contentIndex: $contentIndex)';
}

/// Response text delta event.
@immutable
class ResponseTextDeltaEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseTextDeltaEvent].
  const ResponseTextDeltaEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.delta,
  });

  /// Creates a [ResponseTextDeltaEvent] from JSON.
  factory ResponseTextDeltaEvent.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_text.delta') {
      requireJsonType(json, 'response.text.delta', 'ResponseTextDeltaEvent');
    }
    return ResponseTextDeltaEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseTextDeltaEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseTextDeltaEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseTextDeltaEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseTextDeltaEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseTextDeltaEvent.content_index',
      ),
      delta: requireJsonString(json['delta'], 'ResponseTextDeltaEvent.delta'),
    );
  }

  @override
  String get type => 'response.text.delta';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The text delta.
  final String delta;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_text.delta'
        ? 'response.output_text.delta'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'delta': delta,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseTextDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseTextDeltaEvent(delta: ${delta.length} chars)';
}

/// Response text done event.
@immutable
class ResponseTextDoneEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseTextDoneEvent].
  const ResponseTextDoneEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.text,
  });

  /// Creates a [ResponseTextDoneEvent] from JSON.
  factory ResponseTextDoneEvent.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_text.done') {
      requireJsonType(json, 'response.text.done', 'ResponseTextDoneEvent');
    }
    return ResponseTextDoneEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseTextDoneEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseTextDoneEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseTextDoneEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseTextDoneEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseTextDoneEvent.content_index',
      ),
      text: requireJsonString(json['text'], 'ResponseTextDoneEvent.text'),
    );
  }

  @override
  String get type => 'response.text.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The complete text.
  final String text;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_text.done'
        ? 'response.output_text.done'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'text': text,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseTextDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseTextDoneEvent(${text.length} chars)';
}

/// Response audio transcript delta event.
@immutable
class ResponseAudioTranscriptDeltaEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseAudioTranscriptDeltaEvent].
  const ResponseAudioTranscriptDeltaEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.delta,
  });

  /// Creates a [ResponseAudioTranscriptDeltaEvent] from JSON.
  factory ResponseAudioTranscriptDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_audio_transcript.delta') {
      requireJsonType(
        json,
        'response.audio_transcript.delta',
        'ResponseAudioTranscriptDeltaEvent',
      );
    }
    return ResponseAudioTranscriptDeltaEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseAudioTranscriptDeltaEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseAudioTranscriptDeltaEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseAudioTranscriptDeltaEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseAudioTranscriptDeltaEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseAudioTranscriptDeltaEvent.content_index',
      ),
      delta: requireJsonString(
        json['delta'],
        'ResponseAudioTranscriptDeltaEvent.delta',
      ),
    );
  }

  @override
  String get type => 'response.audio_transcript.delta';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The transcript delta.
  final String delta;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_audio_transcript.delta'
        ? 'response.output_audio_transcript.delta'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'delta': delta,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseAudioTranscriptDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseAudioTranscriptDeltaEvent(delta: ${delta.length} chars)';
}

/// Response audio transcript done event.
@immutable
class ResponseAudioTranscriptDoneEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseAudioTranscriptDoneEvent].
  const ResponseAudioTranscriptDoneEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.transcript,
  });

  /// Creates a [ResponseAudioTranscriptDoneEvent] from JSON.
  factory ResponseAudioTranscriptDoneEvent.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_audio_transcript.done') {
      requireJsonType(
        json,
        'response.audio_transcript.done',
        'ResponseAudioTranscriptDoneEvent',
      );
    }
    return ResponseAudioTranscriptDoneEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseAudioTranscriptDoneEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseAudioTranscriptDoneEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseAudioTranscriptDoneEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseAudioTranscriptDoneEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseAudioTranscriptDoneEvent.content_index',
      ),
      transcript: requireJsonString(
        json['transcript'],
        'ResponseAudioTranscriptDoneEvent.transcript',
      ),
    );
  }

  @override
  String get type => 'response.audio_transcript.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The complete transcript.
  final String transcript;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_audio_transcript.done'
        ? 'response.output_audio_transcript.done'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'transcript': transcript,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseAudioTranscriptDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseAudioTranscriptDoneEvent(${transcript.length} chars)';
}

/// Response audio delta event.
@immutable
class ResponseAudioDeltaEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseAudioDeltaEvent].
  const ResponseAudioDeltaEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
    required this.delta,
  });

  /// Creates a [ResponseAudioDeltaEvent] from JSON.
  factory ResponseAudioDeltaEvent.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_audio.delta') {
      requireJsonType(json, 'response.audio.delta', 'ResponseAudioDeltaEvent');
    }
    return ResponseAudioDeltaEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseAudioDeltaEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseAudioDeltaEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseAudioDeltaEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseAudioDeltaEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseAudioDeltaEvent.content_index',
      ),
      delta: requireJsonString(json['delta'], 'ResponseAudioDeltaEvent.delta'),
    );
  }

  @override
  String get type => 'response.audio.delta';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  /// The base64-encoded audio delta.
  final String delta;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_audio.delta'
        ? 'response.output_audio.delta'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
    'delta': delta,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseAudioDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseAudioDeltaEvent(${delta.length} chars)';
}

/// Response audio done event.
@immutable
class ResponseAudioDoneEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseAudioDoneEvent].
  const ResponseAudioDoneEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.contentIndex,
  });

  /// Creates a [ResponseAudioDoneEvent] from JSON.
  factory ResponseAudioDoneEvent.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type') &&
        json['type'] != 'response.output_audio.done') {
      requireJsonType(json, 'response.audio.done', 'ResponseAudioDoneEvent');
    }
    return ResponseAudioDoneEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseAudioDoneEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseAudioDoneEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseAudioDoneEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseAudioDoneEvent.output_index',
      ),
      contentIndex: requireJsonInt(
        json['content_index'],
        'ResponseAudioDoneEvent.content_index',
      ),
    );
  }

  @override
  String get type => 'response.audio.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The content index.
  final int contentIndex;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': rawJson['type'] == 'response.output_audio.done'
        ? 'response.output_audio.done'
        : type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'content_index': contentIndex,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseAudioDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ResponseAudioDoneEvent(eventId: $eventId)';
}

/// Response function call arguments delta event.
@immutable
class ResponseFunctionCallArgumentsDeltaEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseFunctionCallArgumentsDeltaEvent].
  const ResponseFunctionCallArgumentsDeltaEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.callId,
    required this.delta,
  });

  /// Creates a [ResponseFunctionCallArgumentsDeltaEvent] from JSON.
  factory ResponseFunctionCallArgumentsDeltaEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    return ResponseFunctionCallArgumentsDeltaEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseFunctionCallArgumentsDeltaEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseFunctionCallArgumentsDeltaEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseFunctionCallArgumentsDeltaEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseFunctionCallArgumentsDeltaEvent.output_index',
      ),
      callId: requireJsonString(
        json['call_id'],
        'ResponseFunctionCallArgumentsDeltaEvent.call_id',
      ),
      delta: requireJsonString(
        json['delta'],
        'ResponseFunctionCallArgumentsDeltaEvent.delta',
      ),
    );
  }

  @override
  String get type => 'response.function_call_arguments.delta';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The function call ID.
  final String callId;

  /// The arguments delta.
  final String delta;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'call_id': callId,
    'delta': delta,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseFunctionCallArgumentsDeltaEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseFunctionCallArgumentsDeltaEvent(delta: ${delta.length} chars)';
}

/// Response function call arguments done event.
@immutable
class ResponseFunctionCallArgumentsDoneEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [ResponseFunctionCallArgumentsDoneEvent].
  const ResponseFunctionCallArgumentsDoneEvent({
    this.rawJson = const {},
    this.name,
    required this.eventId,
    required this.responseId,
    required this.itemId,
    required this.outputIndex,
    required this.callId,
    required this.arguments,
  });

  /// Creates a [ResponseFunctionCallArgumentsDoneEvent] from JSON.
  factory ResponseFunctionCallArgumentsDoneEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json.containsKey('type')) {
      requireJsonType(
        json,
        'response.function_call_arguments.done',
        'ResponseFunctionCallArgumentsDoneEvent',
      );
    }
    return ResponseFunctionCallArgumentsDoneEvent(
      rawJson: freezeJsonObject(json),
      name: optionalJsonString(
        json,
        'name',
        'ResponseFunctionCallArgumentsDoneEvent',
        nullable: true,
      ),
      eventId: requireJsonString(
        json['event_id'],
        'ResponseFunctionCallArgumentsDoneEvent.event_id',
      ),
      responseId: requireJsonString(
        json['response_id'],
        'ResponseFunctionCallArgumentsDoneEvent.response_id',
      ),
      itemId: requireJsonString(
        json['item_id'],
        'ResponseFunctionCallArgumentsDoneEvent.item_id',
      ),
      outputIndex: requireJsonInt(
        json['output_index'],
        'ResponseFunctionCallArgumentsDoneEvent.output_index',
      ),
      callId: requireJsonString(
        json['call_id'],
        'ResponseFunctionCallArgumentsDoneEvent.call_id',
      ),
      arguments: requireJsonString(
        json['arguments'],
        'ResponseFunctionCallArgumentsDoneEvent.arguments',
      ),
    );
  }

  @override
  String get type => 'response.function_call_arguments.done';

  @override
  final String eventId;

  /// The response ID.
  final String responseId;

  /// The item ID.
  final String itemId;

  /// The output index.
  final int outputIndex;

  /// The function call ID.
  final String callId;

  /// The complete arguments.
  final String arguments;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'response_id': responseId,
    'item_id': itemId,
    'output_index': outputIndex,
    'call_id': callId,
    'arguments': arguments,
    'name': ?name,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResponseFunctionCallArgumentsDoneEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() =>
      'ResponseFunctionCallArgumentsDoneEvent(callId: $callId)';

  /// Function name when supplied by the session.
  final String? name;
}

/// Rate limits updated event.
@immutable
class RateLimitsUpdatedEvent implements RealtimeEvent {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RateLimitsUpdatedEvent].
  const RateLimitsUpdatedEvent({
    this.rawJson = const {},
    required this.eventId,
    required this.rateLimits,
  });

  /// Creates a [RateLimitsUpdatedEvent] from JSON.
  factory RateLimitsUpdatedEvent.fromJson(Map<String, dynamic> json) {
    return RateLimitsUpdatedEvent(
      rawJson: freezeJsonObject(json),
      eventId: requireJsonString(
        json['event_id'],
        'RateLimitsUpdatedEvent.event_id',
      ),
      rateLimits: responseRows(
        json['rate_limits'],
        'RateLimitsUpdatedEvent.rate_limits',
        RateLimit.fromJson,
      ),
    );
  }

  @override
  String get type => 'rate_limits.updated';

  @override
  final String eventId;

  /// The current rate limits.
  final List<RateLimit> rateLimits;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': type,
    'event_id': eventId,
    'rate_limits': rateLimits.map((r) => r.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RateLimitsUpdatedEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'RateLimitsUpdatedEvent(${rateLimits.length} limits)';
}

/// A rate limit.
@immutable
class RateLimit {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RateLimit].
  const RateLimit({
    this.rawJson = const {},
    this.name,
    this.limit,
    this.remaining,
    this.resetSeconds,
  });

  /// Creates a [RateLimit] from JSON.
  factory RateLimit.fromJson(Map<String, dynamic> json) {
    return RateLimit(
      rawJson: freezeJsonObject(json),
      name: json['name'] is String ? json['name'] as String : null,
      limit: json['limit'] is int ? json['limit'] as int : null,
      remaining: json['remaining'] is int ? json['remaining'] as int : null,
      resetSeconds: json['reset_seconds'] is num
          ? (json['reset_seconds'] as num).toDouble()
          : null,
    );
  }

  /// The rate limit name.
  final String? name;

  /// The limit.
  final int? limit;

  /// The remaining quota.
  final int? remaining;

  /// Seconds until reset.
  final double? resetSeconds;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    for (final entry in rawJson.entries)
      if (!switch (entry.key) {
        'name' => entry.value is String,
        'limit' || 'remaining' => entry.value is int,
        'reset_seconds' => entry.value is num,
        _ => false,
      })
        entry.key: entry.value,
    'name': ?name,
    'limit': ?limit,
    'remaining': ?remaining,
    'reset_seconds': ?resetSeconds,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RateLimit &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          limit == other.limit &&
          remaining == other.remaining &&
          resetSeconds == other.resetSeconds;

  @override
  int get hashCode => Object.hash(name, limit, remaining, resetSeconds);

  @override
  String toString() =>
      'RateLimit(name: $name, limit: $limit, remaining: $remaining, '
      'resetSeconds: $resetSeconds)';
}

/// An error event.
@immutable
class ErrorEvent implements RealtimeEvent {
  /// Creates an [ErrorEvent].
  const ErrorEvent({required this.eventId, required this.error});

  /// Creates an [ErrorEvent] from JSON.
  factory ErrorEvent.fromJson(Map<String, dynamic> json) {
    return ErrorEvent(
      eventId: json['event_id'] as String,
      error: RealtimeError.fromJson(
        requireJsonObject(json['error'], 'Realtime.error'),
      ),
    );
  }

  @override
  String get type => 'error';

  @override
  final String eventId;

  /// The error details.
  final RealtimeError error;

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'event_id': eventId,
    'error': error.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ErrorEvent &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId;

  @override
  int get hashCode => eventId.hashCode;

  @override
  String toString() => 'ErrorEvent(error: ${error.code})';
}

/// A realtime error.
@immutable
class RealtimeError {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [RealtimeError].
  const RealtimeError({
    this.rawJson = const {},
    this.type,
    this.code,
    this.message,
    this.param,
    this.eventId,
  });

  /// Creates a [RealtimeError] from JSON.
  factory RealtimeError.fromJson(
    Map<String, dynamic> json, {
    bool transcription = false,
  }) {
    return RealtimeError(
      rawJson: freezeJsonObject(json),
      type: transcription
          ? optionalJsonString(json, 'type', 'RealtimeError', nullable: true)
          : requireJsonString(json['type'], 'RealtimeError.type'),
      code: json['code'] as String?,
      message: transcription
          ? optionalJsonString(json, 'message', 'RealtimeError', nullable: true)
          : requireJsonString(json['message'], 'RealtimeError.message'),
      param: json['param'] as String?,
      eventId: json['event_id'] as String?,
    );
  }

  /// The error type.
  final String? type;

  /// The error code.
  final String? code;

  /// The error message.
  final String? message;

  /// The parameter that caused the error.
  final String? param;

  /// The event ID that caused the error.
  final String? eventId;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'type': ?type,
    if (code != null) 'code': code,
    'message': ?message,
    if (param != null) 'param': param,
    if (eventId != null) 'event_id': eventId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeError &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          code == other.code &&
          message == other.message &&
          param == other.param &&
          eventId == other.eventId;

  @override
  int get hashCode => Object.hash(type, code, message, param, eventId);

  @override
  String toString() =>
      'RealtimeError(type: $type, code: $code, message: [redacted], '
      'param: $param, eventId: $eventId)';
}
