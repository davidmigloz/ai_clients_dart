import 'package:openai_dart/openai_dart_realtime.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Received item variants check required fields and retain future types',
    () {
      RealtimeEvent decode(Map<String, dynamic> item) => RealtimeEvent.fromJson(
        {'event_id': 'e', 'type': 'conversation.item.done', 'item': item},
      );
      for (final item in <Map<String, dynamic>>[
        {
          'type': 'message',
          'role': 'assistant',
          'content': [
            {'type': 'output_audio', 'audio': 'AA=='},
          ],
        },
        {'type': 'function_call', 'arguments': '{}', 'name': 'f'},
        {'type': 'function_call_output', 'call_id': 'c', 'output': 'ok'},
        {
          'type': 'mcp_approval_request',
          'id': 'i',
          'server_label': 's',
          'name': 'f',
          'arguments': '{}',
        },
        {
          'type': 'mcp_call',
          'id': 'i',
          'server_label': 's',
          'name': 'f',
          'arguments': '{}',
        },
        {
          'type': 'mcp_approval_response',
          'id': 'i',
          'approval_request_id': 'r',
          'approve': false,
        },
        {
          'type': 'mcp_list_tools',
          'server_label': 's',
          'tools': [
            {'name': 'f', 'input_schema': <String, dynamic>{}},
          ],
        },
        {'type': 'future'},
      ]) {
        expect(decode(item).toJson()['item'], item);
        for (final field in item.keys) {
          expect(
            () => decode({...item}..remove(field)),
            throwsFormatException,
            reason: field,
          );
        }
      }
      for (final item in <Map<String, dynamic>>[
        {'type': 'message', 'role': false, 'content': 5},
        {
          'type': 'message',
          'role': 'user',
          'content': [null],
        },
        {
          'type': 'mcp_list_tools',
          'server_label': 's',
          'tools': [
            {'name': 'f'},
          ],
        },
      ]) {
        expect(() => decode(item), throwsFormatException);
      }
    },
  );

  test('Beta retrieval retains sparse items but validates present fields', () {
    RealtimeEvent decode(Map<String, dynamic> item) => RealtimeEvent.fromJson({
      'type': 'conversation.item.retrieved',
      'event_id': 'e',
      'item': item,
    });
    expect(decode({'id': 'i'}).toJson()['item'], {'id': 'i'});
    expect(
      decode({'id': 'i', 'type': 'message'}),
      isA<ConversationItemRetrievedEvent>(),
    );
    expect(
      () => decode({'id': 'i', 'type': 'message', 'role': false}),
      throwsFormatException,
    );
    expect(
      () => decode({'type': 'message', 'role': false, 'content': 5}),
      throwsFormatException,
    );
    expect(() => decode({'id': 'i', 'content': 5}), throwsFormatException);
  });

  test('Historical transcription frames omit REST secrets', () {
    for (final suffix in ['updated', 'created']) {
      final json = <String, dynamic>{
        'type': 'transcription_session.$suffix',
        'event_id': 'evt',
        'session': {
          'id': 's',
          'object': 'realtime.transcription_session',
          'input_audio_format': 'pcm16',
        },
      };
      expect(RealtimeEvent.fromJson(json).toJson(), json);
      for (final secret in <Object>[
        false,
        {'value': 'PRIVATE'},
        {'value': 5, 'expires_at': 1},
      ]) {
        expect(
          () => RealtimeEvent.fromJson({
            ...json,
            'session': {'client_secret': secret},
          }),
          throwsFormatException,
        );
      }
    }
  });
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
