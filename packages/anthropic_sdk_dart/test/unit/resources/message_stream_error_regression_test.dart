import 'dart:async';
import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

final _request = MessageCreateRequest(
  model: 'claude-sonnet-5-5',
  maxTokens: 32,
  messages: [InputMessage.user('fixture')],
);
const _short = Duration(milliseconds: 500);
const Map<String, Object> _knownError = {
  'type': 'error',
  'request_id': 'req_failed',
  'error': {'type': 'overloaded_error', 'message': 'Fixture failure'},
};

void main() {
  test('only completed streams report final cumulative usage', () async {
    // The streaming guide's web search updates both counts after message_start.
    final events = MockResponses.streamingEvents(inputTokens: 2679);
    events.firstWhere((e) => e['type'] == 'message_delta')['usage'] = {
      'input_tokens': 10682,
      'output_tokens': 510,
      'server_tool_use': {'web_search_requests': 1},
    };
    final transport = MockHttpClient()
      ..queueStreamingResponse(events)
      ..queueStreamingResponse(events.sublist(0, events.length - 1));
    addTearDown(transport.close);
    final client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);

    final stream = client.messages.createStream(_request);
    final usage = (await stream.finalMessage()).usage;
    expect(usage.inputTokens, 10682);
    expect(usage.outputTokens, 510);
    expect(usage.serverToolUse?.webSearchRequests, 1);
    await expectLater(
      client.messages.createStream(_request).finalMessage(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('message_stop'),
        ),
      ),
    );
  });

  test('legacy flat generic error remains decodable from JSONL', () async {
    const legacy = BatchError(type: 'error', message: 'Legacy failure');
    final transport = MockHttpClient()
      ..queueResponse(
        MockResponse(
          body: jsonEncode({
            'custom_id': 'fixture',
            'result': {'type': 'errored', 'error': legacy.toJson()},
          }),
          statusCode: 200,
          headers: {'content-type': 'application/x-jsonl'},
          isStreaming: true,
        ),
      );
    final client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
    final item = await client.messages.batches
        .results('msgbatch_fixture')
        .single;
    expect((item.result as BatchResultErrored).error, legacy);
  });

  for (final body in [
    {'message': 'Gateway error', 'request_id': 'req_gateway'},
    {
      'type': 'gateway_error',
      'message': 'Gateway error',
      'request_id': 'req_gateway',
    },
    {'type': 'error', 'error': 'Gateway error', 'request_id': 'req_gateway'},
    {
      'type': 'error',
      'error': {'type': 42, 'message': 'Gateway error'},
      'request_id': 'req_gateway',
    },
  ]) {
    test('named SSE error preserves ID and terminates ($body)', () async {
      final transport = _Stalled(jsonEncode(body));
      addTearDown(transport.dispose);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      final event = await client.messages
          .createStream(_request)
          .single
          .timeout(_short);
      expect(event, isA<ErrorEvent>());
      final error = event as ErrorEvent;
      expect(error.requestId, 'req_gateway');
      expect(error.message, 'Gateway error');
      expect(error.toJson(), body);
      await transport.canceled.future.timeout(_short);
    });
  }

  for (final wire in ['', '[DONE]']) {
    test('named SSE error with "$wire" is terminal', () async {
      final transport = _Stalled(wire, requestId: 'req_header');
      addTearDown(transport.dispose);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      final error =
          await client.messages.createStream(_request).single.timeout(_short)
              as ErrorEvent;
      expect(error.requestId, 'req_header');
      expect(error.errorType, 'stream_error');
      await transport.canceled.future.timeout(_short);
    });
  }

  for (final (label, frame, expected) in [
    (
      'empty lines',
      'data:\ndata\ndata:   first   \ndata: second\ndata:',
      '\n\n  first   \nsecond\n',
    ),
    ('late event name', 'data: [DONE]\nevent: error', '[DONE]'),
    ('fragments', 'data:  hello\r\ndata: 🌱  ', ' hello\n🌱  '),
  ]) {
    test('preserve named SSE error fields at EOF ($label)', () async {
      final wire =
          'event: ping\ndata:\n\n'
          '${label == 'late event name' ? '' : 'event: error\n'}$frame';
      final transport = MockClient.streaming((request, _) async {
        final bytes = utf8.encode(wire);
        return http.StreamedResponse(
          Stream.fromIterable(bytes.map((byte) => [byte])),
          200,
          headers: {'request-id': 'req_sse'},
        );
      });
      addTearDown(transport.close);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      final error =
          await client.messages.createStream(_request).single as ErrorEvent;
      expect(error.requestId, 'req_sse');
      expect(error.message, expected);
    });
  }

  for (final field in ['data:  ', 'data\ndata:', 'data: [DONE]\ndata: more']) {
    test(
      'malformed explicit data in a named delta fails before completion ($field)',
      () async {
        final wire = StringBuffer();
        for (final event in MockResponses.streamingEvents()) {
          if (event['type'] == 'content_block_stop') {
            wire.write('event: content_block_delta\n$field\n\n');
          }
          wire.write('event: ${event['type']}\ndata: ${jsonEncode(event)}\n\n');
        }
        final transport = MockClient(
          (_) async => http.Response(wire.toString(), 200),
        );
        addTearDown(transport.close);
        final client = AnthropicClient(httpClient: transport);
        addTearDown(client.close);
        await expectLater(
          client.messages.createStream(_request).finalMessage(),
          throwsFormatException,
        );
      },
    );
  }

  test(
    'an empty event field clears the earlier error name in that frame',
    () async {
      const wire = 'event: error\nevent\ndata: {"type":"ping"}\n\n';
      final transport = MockClient((_) async => http.Response(wire, 200));
      addTearDown(transport.close);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      expect(
        await client.messages.createStream(_request).single,
        isA<PingEvent>(),
      );
    },
  );

  test('session event streams preserve multiline raw error fields', () async {
    const wire = 'event: error\ndata\ndata:   raw  \n\n';
    final transport = MockClient((_) async => http.Response(wire, 200));
    addTearDown(transport.close);
    final client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
    final event = await client.sessions.events('session_test').stream().single;
    expect((event as UnknownSessionEvent).rawJson['_rawData'], '\n  raw  ');
  });

  test(
    'empty updates are ignored and multiline JSON survives field boundaries',
    () async {
      const wire =
          'event: content_block_delta\ndata\n\n'
          'event: message_delta\ndata:\n\n'
          'event: ping\ndata: keepalive\n\n'
          'event: ping\ndata: {\ndata\ndata: "type":"ping"}\n\n';
      final transport = MockClient((_) async => http.Response(wire, 200));
      addTearDown(transport.close);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      expect(
        await client.messages.createStream(_request).single,
        isA<PingEvent>(),
      );
    },
  );

  for (final (name, complete)
      in <(String, Future<Object?> Function(Stream<MessageStreamEvent>))>[
        ('finalMessage', (stream) => stream.finalMessage()),
        ('collectText', (stream) => stream.collectText()),
        ('textDeltas', (stream) => stream.textDeltas().toList()),
        ('thinkingDeltas', (stream) => stream.thinkingDeltas().toList()),
        ('inputJsonDeltas', (stream) => stream.inputJsonDeltas().toList()),
        ('stopReason', (stream) => stream.stopReason),
      ]) {
    test('$name rejects a provider error after partial text', () async {
      final events =
          MockResponses.streamingEvents(
              text: 'partial',
            ).takeWhile((event) => event['type'] != 'message_stop').toList()
            ..add(_knownError);
      final transport = MockHttpClient()..queueStreamingResponse(events);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      await expectLater(
        complete(client.messages.createStream(_request)),
        throwsA(
          isA<MessageStreamFailure>().having(
            (e) => e.requestId,
            'request ID',
            'req_failed',
          ),
        ),
      );
    });
  }

  test(
    'malformed named delta cannot be hidden by a later message_stop',
    () async {
      final events = MockResponses.streamingEvents(text: 'partial');
      final wire = StringBuffer();
      for (final event in events) {
        if (event['type'] == 'content_block_stop') {
          wire.write(
            'event: content_block_delta\n'
            'data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":\n\n',
          );
        }
        wire
          ..write('event: ${event['type'] as String}\n')
          ..write('data: ${jsonEncode(event)}\n\n');
      }
      final transport = MockClient(
        (_) async => http.Response(
          wire.toString(),
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );
      addTearDown(transport.close);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      await expectLater(
        client.messages.createStream(_request).finalMessage(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  for (final prefix in [
    [
      {'type': 'message_stop'},
    ],
    MockResponses.streamingEvents(text: 'previous'),
  ]) {
    test(
      'an earlier message_stop cannot complete a later message (${prefix.length})',
      () async {
        final events = [
          ...prefix,
          ...MockResponses.streamingEvents(
            text: 'partial',
          ).takeWhile((event) => event['type'] != 'message_stop'),
        ];
        final transport = MockHttpClient()..queueStreamingResponse(events);
        final client = AnthropicClient(httpClient: transport);
        addTearDown(client.close);
        await expectLater(
          client.messages.createStream(_request).finalMessage(),
          throwsStateError,
        );
      },
    );
  }

  test(
    'named keepalive allows a complete message and valid ping events',
    () async {
      final events = MockResponses.streamingEvents(text: 'complete');
      final wire = StringBuffer('event: ping\ndata: keepalive\n\n');
      for (final event in events) {
        wire.write('event: ${event['type']}\ndata: ${jsonEncode(event)}\n\n');
      }
      wire.write(
        'event: ping\ndata: {"type":"ping"}\n\n'
        'event: future_event\ndata: {"type":"future_event"}\n\n',
      );
      final transport = MockClient(
        (_) async => http.Response(wire.toString(), 200),
      );
      addTearDown(transport.close);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      final stream = client.messages.createStream(_request);
      expect((await stream.finalMessage()).text, 'complete');
      final raw = await client.messages.createStream(_request).toList();
      expect(raw[raw.length - 2], isA<PingEvent>());
      expect(raw.last, isA<UnknownMessageStreamEvent>());
    },
  );

  test(
    'a content delta after message_stop cannot alter the final text',
    () async {
      final events = MockResponses.streamingEvents(text: 'complete')
        ..add({
          'type': 'content_block_delta',
          'index': 0,
          'delta': {'type': 'text_delta', 'text': 'unexpected suffix'},
        });
      final transport = MockHttpClient()..queueStreamingResponse(events);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      await expectLater(
        client.messages.createStream(_request).finalMessage(),
        throwsStateError,
      );
    },
  );

  test(
    'raw terminal event releases body while caller pauses on the event',
    () async {
      final transport = _Stalled(jsonEncode(_knownError));
      addTearDown(transport.dispose);
      final client = AnthropicClient(httpClient: transport);
      addTearDown(client.close);
      final seen = Completer<void>();
      late final StreamSubscription<MessageStreamEvent> listener;
      listener = client.messages.createStream(_request).listen((event) {
        expect(event, isA<ErrorEvent>());
        listener.pause();
        seen.complete();
      });
      addTearDown(listener.cancel);
      await seen.future.timeout(_short);
      await transport.canceled.future.timeout(_short);
    },
  );
}

class _Stalled extends http.BaseClient {
  _Stalled(this.body, {this.requestId});
  final String body;
  final String? requestId;
  final canceled = Completer<void>();
  late final stream = StreamController<List<int>>(onCancel: canceled.complete);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    stream.add(utf8.encode('event: error\ndata: $body\n\n'));
    return http.StreamedResponse(
      stream.stream,
      200,
      headers: {'request-id': ?requestId},
    );
  }

  void dispose() => unawaited(stream.close());
}
