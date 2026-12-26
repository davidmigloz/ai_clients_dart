import 'package:openai_dart/openai_dart_realtime.dart';
import 'package:test/test.dart';

void main() {
  const events = <String, Type>{
    'conversation.item.done': ConversationItemDoneEvent,
    'conversation.item.retrieved': ConversationItemRetrievedEvent,
    'transcription_session.created': TranscriptionSessionCreatedEvent,
    'transcription_session.updated': TranscriptionSessionUpdatedEvent,
    'input_audio_buffer.timeout_triggered':
        InputAudioBufferTimeoutTriggeredEvent,
    'input_audio_buffer.dtmf_event_received': InputAudioBufferDtmfReceivedEvent,
    'output_audio_buffer.started': OutputAudioBufferStartedEvent,
    'output_audio_buffer.stopped': OutputAudioBufferStoppedEvent,
    'output_audio_buffer.cleared': OutputAudioBufferClearedEvent,
    'mcp_list_tools.in_progress': McpListToolsInProgressEvent,
    'mcp_list_tools.completed': McpListToolsCompletedEvent,
    'mcp_list_tools.failed': McpListToolsFailedEvent,
    'response.mcp_call.in_progress': ResponseMcpCallInProgressEvent,
    'response.mcp_call.completed': ResponseMcpCallCompletedEvent,
    'response.mcp_call.failed': ResponseMcpCallFailedEvent,
    'response.mcp_call_arguments.delta': ResponseMcpCallArgumentsDeltaEvent,
    'response.mcp_call_arguments.done': ResponseMcpCallArgumentsDoneEvent,
  };
  for (final entry in events.entries) {
    final type = entry.key;
    test('Typed, immutable and lossless $type', () {
      final extra = {'key': 'PRIVATE'};
      final json = <String, dynamic>{
        'type': type,
        if (!type.contains('dtmf')) 'event_id': 'evt',
        if (type.startsWith('conversation.'))
          'item': {
            'id': 'i',
            'type': 'message',
            'role': 'user',
            'content': [
              {'type': 'input_text', 'text': 'PRIVATE'},
            ],
          },
        if (type == 'conversation.item.done') 'previous_item_id': null,
        if (type.startsWith('transcription_session.'))
          'session': {
            'client_secret': {'value': 'PRIVATE', 'expires_at': 100},
          },
        if (type.contains('timeout_triggered')) ...{
          'audio_start_ms': 1,
          'audio_end_ms': 2,
        },
        if (type.contains('dtmf')) ...{'event': '#', 'received_at': 12345},
        if (type.contains('timeout_triggered') || type.contains('mcp'))
          'item_id': 'i',
        if (type.startsWith('output_audio_buffer') ||
            type.contains('mcp_call_arguments'))
          'response_id': 'resp',
        if (type.startsWith('response.')) 'output_index': 1,
        if (type.endsWith('.delta')) ...{
          'delta': 'PRIVATE',
          'obfuscation': null,
        },
        if (type.endsWith('.done') && type.contains('mcp'))
          'arguments': '{"key":"PRIVATE"}',
        'future': extra,
      };
      final event = RealtimeEvent.fromJson(json);
      expect(event.runtimeType, entry.value);
      expect(event.eventId, json['event_id']);
      expect(event.type, type);
      expect(event.toString(), isNot(contains('PRIVATE')));
      expect(event.toJson(), json);
      final copy = RealtimeEvent.fromJson(event.toJson());
      expect(copy, event);
      expect(copy.hashCode, event.hashCode);
      extra.clear();
      expect(event.toJson()['future'], {'key': 'PRIVATE'});
      expect(
        () => (event.toJson()['future'] as Map<String, dynamic>).clear(),
        throwsUnsupportedError,
      );
      for (final key in json.keys.where(
        (k) =>
            !['type', 'future', 'previous_item_id', 'obfuscation'].contains(k),
      )) {
        expect(
          () => RealtimeEvent.fromJson({...json}..remove(key)),
          throwsFormatException,
          reason: key,
        );
        expect(
          () => RealtimeEvent.fromJson({...json, key: false}),
          throwsFormatException,
          reason: key,
        );
      }
    });
  }

  test('Playback control is a separate WebRTC or SIP command', () {
    expect(const OutputAudioBufferClearCommand().toJson(), {
      'type': 'output_audio_buffer.clear',
    });
    expect(const OutputAudioBufferClearCommand(eventId: 'e').toJson(), {
      'type': 'output_audio_buffer.clear',
      'event_id': 'e',
    });
  });
}
