part of 'realtime_event.dart';

/// Received Realtime notifications with a lossless, immutable JSON snapshot.
///
/// Use the concrete event classes for typed access. Custom item and legacy
/// session details remain available in the original wire representation.
/// These values may include private audio, credentials or tool arguments.
@immutable
sealed class RealtimeNotification implements RealtimeEvent {
  RealtimeNotification._(Map<String, dynamic> data, this.type)
    : json = freezeFiniteJsonObject(data, 'Realtime notification') {
    requireJsonType(json, type, 'Realtime notification');
    if (type != 'input_audio_buffer.dtmf_event_received') {
      requireJsonString(json['event_id'], 'event_id');
    }
  }

  /// The unmodified received payload, including any unknown fields.
  final Map<String, dynamic> json;

  @override
  final String type;

  @override
  String? get eventId => json['event_id'] as String?;

  @override
  Map<String, dynamic> toJson() => Map<String, dynamic>.of(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealtimeNotification &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(json, other.json);

  @override
  int get hashCode => mapDeepHashCode(json);

  @override
  String toString() => 'RealtimeNotification(type: $type)';
}

/// Clears outstanding playback on WebRTC or SIP after response cancellation.
///
/// Serialize this command on the application-owned data channel or sideband.
/// Ordinary WebSocket clients control their own playback.
@immutable
final class OutputAudioBufferClearCommand {
  /// Creates a playback interruption command.
  const OutputAudioBufferClearCommand({this.eventId});

  /// Optional correlation ID for a server error.
  final String? eventId;

  /// Encodes the client event.
  Map<String, dynamic> toJson() => {
    'type': 'output_audio_buffer.clear',
    'event_id': ?eventId,
  };
}

/// Received `conversation.item.done` event.
final class ConversationItemDoneEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ConversationItemDoneEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'conversation.item.done') {
    _validateReceivedItem(requireJsonObject(json['item'], 'item'));
    optionalJsonString(json, 'previous_item_id', type, nullable: true);
  }

  /// Conversation item, including audio if returned on retrieval.
  Map<String, dynamic> get item => json['item'] as Map<String, dynamic>;

  /// Preceding item, or null at the beginning of a conversation.
  String? get previousItemId => json['previous_item_id'] as String?;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `conversation.item.retrieved` event.
final class ConversationItemRetrievedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ConversationItemRetrievedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'conversation.item.retrieved') {
    _validateReceivedItem(
      requireJsonObject(json['item'], 'item'),
      retrieved: true,
    );
  }

  /// Conversation item, including audio if returned on retrieval.
  Map<String, dynamic> get item => json['item'] as Map<String, dynamic>;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `input_audio_buffer.dtmf_event_received` event.
final class InputAudioBufferDtmfReceivedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  InputAudioBufferDtmfReceivedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'input_audio_buffer.dtmf_event_received') {
    requireJsonString(json['event'], 'event');
    requireJsonInt(json['received_at'], 'received_at');
    optionalJsonString(json, 'event_id', type, nullable: true);
  }

  /// DTMF digit or control character.
  String get event => json['event'] as String;

  /// UTC Unix timestamp reported by the SIP server.
  int get receivedAt => json['received_at'] as int;
}

/// Received `input_audio_buffer.timeout_triggered` event.
final class InputAudioBufferTimeoutTriggeredEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  InputAudioBufferTimeoutTriggeredEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'input_audio_buffer.timeout_triggered') {
    requireJsonInt(json['audio_end_ms'], 'audio_end_ms');
    requireJsonInt(json['audio_start_ms'], 'audio_start_ms');
    requireJsonString(json['item_id'], 'item_id');
  }

  /// End of the idle interval in milliseconds.
  int get audioEndMs => json['audio_end_ms'] as int;

  /// Start of the idle interval in milliseconds.
  int get audioStartMs => json['audio_start_ms'] as int;

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `mcp_list_tools.completed` event.
final class McpListToolsCompletedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  McpListToolsCompletedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'mcp_list_tools.completed') {
    requireJsonString(json['item_id'], 'item_id');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `mcp_list_tools.failed` event.
final class McpListToolsFailedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  McpListToolsFailedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'mcp_list_tools.failed') {
    requireJsonString(json['item_id'], 'item_id');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `mcp_list_tools.in_progress` event.
final class McpListToolsInProgressEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  McpListToolsInProgressEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'mcp_list_tools.in_progress') {
    requireJsonString(json['item_id'], 'item_id');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `output_audio_buffer.cleared` event.
final class OutputAudioBufferClearedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  OutputAudioBufferClearedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'output_audio_buffer.cleared') {
    requireJsonString(json['response_id'], 'response_id');
  }

  /// Identifier of the related response.
  String get responseId => json['response_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `output_audio_buffer.started` event.
final class OutputAudioBufferStartedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  OutputAudioBufferStartedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'output_audio_buffer.started') {
    requireJsonString(json['response_id'], 'response_id');
  }

  /// Identifier of the related response.
  String get responseId => json['response_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `output_audio_buffer.stopped` event.
final class OutputAudioBufferStoppedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  OutputAudioBufferStoppedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'output_audio_buffer.stopped') {
    requireJsonString(json['response_id'], 'response_id');
  }

  /// Identifier of the related response.
  String get responseId => json['response_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `response.mcp_call.completed` event.
final class ResponseMcpCallCompletedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ResponseMcpCallCompletedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'response.mcp_call.completed') {
    requireJsonString(json['item_id'], 'item_id');
    requireJsonInt(json['output_index'], 'output_index');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  /// Position within the response output.
  int get outputIndex => json['output_index'] as int;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `response.mcp_call.failed` event.
final class ResponseMcpCallFailedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ResponseMcpCallFailedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'response.mcp_call.failed') {
    requireJsonString(json['item_id'], 'item_id');
    requireJsonInt(json['output_index'], 'output_index');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  /// Position within the response output.
  int get outputIndex => json['output_index'] as int;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `response.mcp_call.in_progress` event.
final class ResponseMcpCallInProgressEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ResponseMcpCallInProgressEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'response.mcp_call.in_progress') {
    requireJsonString(json['item_id'], 'item_id');
    requireJsonInt(json['output_index'], 'output_index');
  }

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  /// Position within the response output.
  int get outputIndex => json['output_index'] as int;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `response.mcp_call_arguments.delta` event.
final class ResponseMcpCallArgumentsDeltaEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ResponseMcpCallArgumentsDeltaEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'response.mcp_call_arguments.delta') {
    requireJsonString(json['delta'], 'delta');
    requireJsonString(json['item_id'], 'item_id');
    optionalJsonString(json, 'obfuscation', type, nullable: true);
    requireJsonInt(json['output_index'], 'output_index');
    requireJsonString(json['response_id'], 'response_id');
  }

  /// Incremental MCP argument fragment.
  String get delta => json['delta'] as String;

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  /// Optional stream padding.
  String? get obfuscation => json['obfuscation'] as String?;

  /// Position within the response output.
  int get outputIndex => json['output_index'] as int;

  /// Identifier of the related response.
  String get responseId => json['response_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `response.mcp_call_arguments.done` event.
final class ResponseMcpCallArgumentsDoneEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  ResponseMcpCallArgumentsDoneEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'response.mcp_call_arguments.done') {
    requireJsonString(json['arguments'], 'arguments');
    requireJsonString(json['item_id'], 'item_id');
    requireJsonInt(json['output_index'], 'output_index');
    requireJsonString(json['response_id'], 'response_id');
  }

  /// Complete MCP argument string.
  String get arguments => json['arguments'] as String;

  /// Identifier of the affected conversation item.
  String get itemId => json['item_id'] as String;

  /// Position within the response output.
  int get outputIndex => json['output_index'] as int;

  /// Identifier of the related response.
  String get responseId => json['response_id'] as String;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `transcription_session.created` event.
final class TranscriptionSessionCreatedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  TranscriptionSessionCreatedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'transcription_session.created') {
    _validateReceivedSession(requireJsonObject(json['session'], 'session'));
  }

  /// Received transcription settings. This can include a client secret.
  Map<String, dynamic> get session => json['session'] as Map<String, dynamic>;

  @override
  String get eventId => json['event_id'] as String;
}

/// Received `transcription_session.updated` event.
final class TranscriptionSessionUpdatedEvent extends RealtimeNotification {
  /// Decodes a notification and retains additional wire fields.
  TranscriptionSessionUpdatedEvent.fromJson(Map<String, dynamic> data)
    : super._(data, 'transcription_session.updated') {
    _validateReceivedSession(requireJsonObject(json['session'], 'session'));
  }

  /// Received transcription settings. This can include a client secret.
  Map<String, dynamic> get session => json['session'] as Map<String, dynamic>;

  @override
  String get eventId => json['event_id'] as String;
}

// Validate the received union separately from the narrower client inputs.
// Unknown item types and additional properties must remain replayable.
void _validateReceivedItem(
  Map<String, dynamic> item, {
  bool retrieved = false,
}) {
  // The earlier SDK's retrieved ConversationItem made the fields optional.
  // Accept an identifiable partial record without relaxing GA item.done.
  if (retrieved &&
      item['id'] is String &&
      const <Object?>{
        null,
        'message',
        'function_call',
        'function_call_output',
      }.contains(item['type'])) {
    for (final field in [
      'type',
      'role',
      'arguments',
      'call_id',
      'name',
      'output',
      'status',
      'object',
    ]) {
      optionalJsonString(item, field, 'item', nullable: true);
    }
    if (item['content'] != null) {
      for (final part in _objects(item['content'], 'item.content')) {
        optionalJsonString(part, 'type', 'content', nullable: true);
      }
    }
    return;
  }

  void strings(List<String> required) {
    for (final field in required) {
      requireJsonString(item[field], field);
    }
  }

  switch (requireJsonString(item['type'], 'item.type')) {
    case 'message':
      strings(['role']);
      for (final part in _objects(item['content'], 'item.content')) {
        optionalJsonString(part, 'type', 'content');
      }
    case 'function_call':
      strings(['name', 'arguments']);
    case 'function_call_output':
      strings(['call_id', 'output']);
    case 'mcp_approval_request':
    case 'mcp_call':
      strings(['id', 'server_label', 'name', 'arguments']);
    case 'mcp_approval_response':
      strings(['id', 'approval_request_id']);
      if (item['approve'] is! bool) {
        throw const FormatException('Expected a boolean approval');
      }
    case 'mcp_list_tools':
      strings(['server_label']);
      for (final tool in _objects(item['tools'], 'item.tools')) {
        requireJsonString(tool['name'], 'tool.name');
        requireJsonObject(tool['input_schema'], 'tool.input_schema');
      }
    default:
      return;
  }
}

Iterable<Map<String, dynamic>> _objects(Object? value, String field) {
  if (value is! List) throw FormatException('$field: expected a list');
  return value.map((entry) => requireJsonObject(entry, field));
}

void _validateReceivedSession(Map<String, dynamic> session) {
  // The shared REST schema requires a secret. The WebSocket examples omit it.
  if (!session.containsKey('client_secret')) return;
  final secret = requireJsonObject(session['client_secret'], 'client_secret');
  requireJsonString(secret['value'], 'client_secret.value');
  requireJsonInt(secret['expires_at'], 'client_secret.expires_at');
}
