import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'public HTTP background create, retrieval and cancellation keep timing records',
    () async {
      final methods = <String>[];
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          methods.add(req.method);
          final status = switch (req.url.path) {
            '/v1/responses' => 'queued',
            '/v1/responses/resp-persistent' => 'in_progress',
            '/v1/responses/resp-persistent/cancel' => 'cancelled',
            _ => fail('Unexpected persistent reasoning route'),
          };
          if (status == 'queued') {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            expect(body['background'], isTrue);
            expect(body['reasoning'], _reasoning.toJson());
            expect(body['tools'], [
              {'type': 'clock'},
            ]);
            expect(body, isNot(contains('background_options')));
          }
          return http.Response(
            jsonEncode({
              ..._response,
              'status': status,
              'output': status == 'queued' ? const <Object?>[] : _timingItems,
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final queued = await client.responses.create(
        _request.copyWith(background: true),
      );
      expect(queued.status, ResponseStatus.queued);
      final running = await client.responses.retrieve(queued.id);
      expect(running.reasoning?.experimental, _reasoning.experimental);
      final records = running.output.cast<ReasoningTimingOutputItem>();
      expect(
        records.map((record) => record.item.type),
        ReasoningTimingItemType.values,
      );
      expect(records.first.item.deadline, DateTime.utc(2026, 12, 14));
      expect(records.last.item.callId, 'clock_1');
      expect(
        records.map((record) => record.toInputItem().toJson()).toList(),
        _timingItems,
      );
      expect(
        (await client.responses.cancel(queued.id)).status,
        ResponseStatus.cancelled,
      );
      expect(methods, ['POST', 'GET', 'POST']);
    },
  );

  test(
    'SSE and WebSocket decode deadline changes with exact wire replay',
    () async {
      final deadline = {
        'type': 'response.output_item.done',
        'sequence_number': 1,
        'output_index': 0,
        'item': _timingItems.first,
      };
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['stream'], isTrue);
          expect(body['reasoning'], _reasoning.toJson());
          return http.Response(
            'data: ${jsonEncode(deadline)}\n\n',
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }),
      );
      addTearDown(client.close);
      final sse =
          await client.responses.createStream(_request).single
              as OutputItemDoneEvent;
      final deadlineItem = sse.item as ReasoningTimingOutputItem;
      expect(deadlineItem.rawJson, _timingItems.first);
      final ws =
          ResponsesServerEvent.fromJson({...deadline, 'stream_id': 'reasoning'})
              as ResponsesStreamEvent;
      expect(ws.streamId, 'reasoning');
      expect((ws.event as OutputItemDoneEvent).item, deadlineItem);
      final followUp = ResponsesCreateEvent(
        streamId: 'reasoning',
        request: _request.copyWith(
          input: ResponseInput.items([deadlineItem.toInputItem()]),
        ),
      );
      expect(followUp.toJson()['input'], [_timingItems.first]);
    },
  );

  test('deadline expiration surfaces as an incomplete response', () async {
    final client = OpenAIClient.withApiKey(
      'fixture',
      httpClient: MockClient(
        (req) async => http.Response(
          'data: ${jsonEncode({
            'type': 'response.incomplete',
            'sequence_number': 1,
            'response': {
              ..._response,
              'status': 'incomplete',
              'output': _timingItems,
              'incomplete_details': {'reason': 'reasoning_deadline_exceeded'},
            },
          })}\n\n',
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      ),
    );
    addTearDown(client.close);
    final event =
        await client.responses.createStream(_request).single
            as ResponseIncompleteEvent;
    expect(event.response.status, ResponseStatus.incomplete);
    expect(
      event.response.incompleteDetails?.reason,
      'reasoning_deadline_exceeded',
    );
  });

  test(
    'fixed effort conflicts with persistence before a request is sent',
    () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async => fail('Unexpected HTTP request')),
      );
      addTearDown(client.close);
      final request = _request.copyWith(
        reasoning: const ReasoningConfig(
          effort: ReasoningEffort.high,
          experimental: ExperimentalReasoning(
            persistent: PersistentReasoning.hours24(),
          ),
        ),
      );
      await expectLater(client.responses.create(request), throwsArgumentError);
      expect(
        ResponsesCreateEvent(request: request).toJson,
        throwsArgumentError,
      );
    },
  );

  test('request replay preserves the explicit UTC offset and precision', () {
    final json = {
      ..._timingItems.first,
      'deadline': '2026-12-14T00:00:00.1234567+00:00',
    };
    final record = Item.fromJson(json) as ReasoningTimingInputItem;
    expect(record.item.deadline?.isUtc, isTrue);
    expect(record.toJson(), json);
  });

  test('configuration updates round trip persistent reasoning', () {
    const item = ConfigurationUpdateItem(
      reasoning: ConfigurationUpdateReasoning(
        experimental: ExperimentalReasoning(
          persistent: PersistentReasoning.hours24(),
        ),
      ),
    );
    final decoded = Item.fromJson(item.toJson()) as ConfigurationUpdateItem;
    expect(decoded.reasoning, item.reasoning);
    expect(decoded.toJson(), item.toJson());
    expect(decoded.reasoning?.copyWith(experimental: null).toJson(), isEmpty);
  });
}

const _reasoning = ReasoningConfig(
  experimental: ExperimentalReasoning(
    persistent: PersistentReasoning.hours24(),
  ),
);

const _request = CreateResponseRequest(
  model: 'gpt-6.3-astra',
  input: ResponseInput.text('Investigate the synthetic fixture.'),
  reasoning: _reasoning,
  tools: [ClockTool()],
);

const Map<String, Object?> _response = {
  'id': 'resp-persistent',
  'object': 'response',
  'created_at': 1,
  'model': 'gpt-6.3-astra',
  'reasoning': {
    'experimental': {
      'persistent': {'deadline': '24h'},
    },
  },
};

const List<Map<String, Object?>> _timingItems = [
  {
    'type': 'reasoning_deadline',
    'id': 'deadline_1',
    'deadline': '2026-12-14T00:00:00.0000000Z',
    'reason': 'activated',
  },
  {
    'type': 'current_time_reminder',
    'id': 'time_1',
    'current_time': '2026-12-13T04:00:00Z',
  },
  {'type': 'clock_call', 'id': 'cc_1', 'call_id': 'clock_1'},
  {
    'type': 'clock_call_output',
    'id': 'cco_1',
    'call_id': 'clock_1',
    'output': '2026-12-13T04:00:02Z',
  },
];
