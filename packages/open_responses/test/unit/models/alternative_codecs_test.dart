import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:open_responses/open_responses.dart';
import 'package:test/test.dart';

import '../../fixtures/responses.dart';

void main() {
  const part = {'type': 'summary_text', 'text': 'note'};
  const position = {
    'sequence_number': 7,
    'output_index': 1,
    'item_id': 'rs_123',
    'summary_index': 2,
  };

  test('public stream preserves canonical and provider summary tags', () async {
    final events = [
      for (final stem in ['reasoning_summary_text', 'reasoning_summary']) ...[
        {...position, 'type': 'response.$stem.delta', 'delta': 'a'},
        {...position, 'type': 'response.$stem.done', 'text': 'a'},
      ],
    ];
    final body = StringBuffer();
    final expected = <Map<String, dynamic>>[];
    for (final event in events) {
      final tag = event['type']! as String;
      final alternate = tag.contains('_text')
          ? tag.replaceFirst('_text', '')
          : tag.replaceFirst('summary.', 'summary_text.');
      for (final header in [tag, '', 'message', alternate, null]) {
        if (header != null) body.writeln('event: $header');
        body
          ..writeln('data: ${jsonEncode(event)}')
          ..writeln();
        expected.add(event);
      }
    }
    body
      ..writeln('data: [DONE]')
      ..writeln();
    final transport = MockClient(
      (request) async => http.Response(
        body.toString(),
        200,
        headers: {'content-type': 'text/event-stream'},
      ),
    );
    final client = OpenResponsesClient(
      config: const OpenResponsesConfig(baseUrl: 'https://example.invalid/v1'),
      httpClient: transport,
    );
    addTearDown(transport.close);
    addTearDown(client.close);
    final stream = client.responses.createStream(
      const CreateResponseRequest(
        model: 'fixture',
        input: ResponseTextInput('hello'),
      ),
    );
    expect(await stream.map((event) => event.toJson()).toList(), expected);
  });

  test('ReasoningSummaryPartAddedEvent', () {
    final json = {
      ...position,
      'type': 'response.reasoning_summary_part.added',
      'part': part,
    };
    expect(StreamingEvent.fromJson(json).toJson(), json);
  });

  test('ReasoningSummaryDeltaEvent', () {
    const canonical = 'response.reasoning_summary_text.delta';
    const alias = 'response.reasoning_summary.delta';
    const event = ReasoningSummaryDeltaEvent(sequenceNumber: 7, delta: 'a');
    expect(event.type, canonical);
    for (final tag in [canonical, alias]) {
      final json = {...position, 'type': tag, 'delta': 'a', 'obfuscation': 'b'};
      final parsed =
          StreamingEvent.fromJson(json) as ReasoningSummaryDeltaEvent;
      expect(parsed.type, tag);
      expect(parsed.toJson(), json);
      expect(parsed.copyWith(), parsed);
      expect(parsed.copyWith(delta: 'c').toJson(), {...json, 'delta': 'c'});
    }
    expect(
      ReasoningSummaryDeltaEvent.fromJson(const {'delta': 'a'}).type,
      canonical,
    );
    for (final type in [null, 1, 'response.reasoning_summary_text.done']) {
      expect(
        () => ReasoningSummaryDeltaEvent.fromJson({'type': type, 'delta': 'x'}),
        throwsFormatException,
      );
    }
    expect(
      () => StreamingEvent.fromJson({'type': canonical}),
      throwsFormatException,
    );
  });

  test('ReasoningSummaryDoneEvent', () {
    const canonical = 'response.reasoning_summary_text.done';
    const alias = 'response.reasoning_summary.done';
    const event = ReasoningSummaryDoneEvent(sequenceNumber: 7, text: 'a');
    expect(event.type, canonical);
    for (final tag in [canonical, alias]) {
      final json = {...position, 'type': tag, 'text': 'a'};
      final parsed = StreamingEvent.fromJson(json) as ReasoningSummaryDoneEvent;
      expect(parsed.type, tag);
      expect(parsed.toJson(), json);
      expect(parsed.copyWith(), parsed);
      expect(parsed.copyWith(text: 'c').toJson(), {...json, 'text': 'c'});
    }
    expect(
      () => StreamingEvent.fromJson({'type': canonical, 'text': 3}),
      throwsFormatException,
    );
    expect(
      () =>
          ReasoningSummaryDoneEvent.fromJson(const {'type': null, 'text': 'a'}),
      throwsFormatException,
    );
  });

  const message = {
    'id': 'msg_1',
    'type': 'message',
    'role': 'assistant',
    'phase': 'commentary',
    'status': 'completed',
    'content': [
      {'type': 'output_text', 'text': 'Four', 'annotations': <Object>[]},
    ],
  };
  test('MessageOutputItem', () {
    expect(OutputItem.fromJson(message).toJson(), message);
  });

  test('ResponseResource', () {
    // Open Responses compliance case response-output-phase-schema.
    final output = [
      message,
      {...message, 'id': 'msg_2', 'phase': 'final_answer'},
    ];
    final json = basicCompletedResponse()..['output'] = output;
    final parsed = ResponseResource.fromJson(json);
    expect(parsed.output!.cast<MessageOutputItem>().map((e) => e.phase), [
      MessagePhase.commentary,
      MessagePhase.finalAnswer,
    ]);
    expect(parsed.toJson()['output'], output);
  });

  test('AssistantMessageItem', () {
    final json = {...message, 'content': 'Four'};
    expect(Item.fromJson(json).toJson(), {
      ...json,
      'content': [
        {'type': 'output_text', 'text': 'Four'},
      ],
    });
  });
  test('CompactionOutputItem', () {
    const json = {
      'id': 'cmp_1',
      'type': 'compaction',
      'encrypted_content': 'abc',
      'created_by': 'user',
    };
    expect(OutputItem.fromJson(json).toJson(), json);
  });

  const top = {
    'token': 'a',
    'logprob': -1.0,
    'bytes': [97],
  };
  const log = {
    ...top,
    'top_logprobs': [top],
  };
  test('TopLogProb', () {
    expect(TopLogProb.fromJson(top).toJson(), top);
  });
  test('LogProb', () {
    expect(LogProb.fromJson(log).toJson(), log);
  });
  test('OutputTextContent', () {
    const json = {
      'type': 'output_text',
      'text': 'a',
      'annotations': <Object>[],
      'logprobs': [log],
    };
    expect(OutputContent.fromJson(json).toJson(), json);
  });
  test('InputImageContent', () {
    const json = {
      'type': 'input_image',
      'detail': 'high',
      'image_url': 'https://example.com/image.jpg',
    };
    expect(InputContent.fromJson(json).toJson(), json);
  });
  const choice = {'type': 'function', 'name': 'sum'};
  test('ToolChoiceFunction', () {
    expect(ToolChoice.fromJson(choice).toJson(), choice);
  });
  test('ToolChoiceAllowedTools', () {
    const json = {
      'type': 'allowed_tools',
      'tools': [choice],
      'mode': 'required',
    };
    expect(ToolChoice.fromJson(json).toJson(), json);
  });
}
