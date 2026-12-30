import 'dart:convert';

import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  const parser = SseParser();
  Stream<List<int>> split(String input) =>
      Stream.fromIterable(utf8.encode(input).map((byte) => [byte]));

  test(
    'absent data resets the name but empty fields survive through EOF',
    () async {
      final events = await parser
          .parseRaw(
            split(
              'event: error\r\n: ping\r\n\r\ndata:\r\n\r\n'
              'data\ndata:  hé \ndata:\n\nevent: error\ndata',
            ),
          )
          .toList();
      expect(events.map((e) => e.data), ['', '\n hé \n', '']);
      expect(events.map((e) => e.event), [null, null, 'error']);
    },
  );

  test(
    'empty errors reach permissive readers, terminal markers stop delivery',
    () async {
      final events = await parser
          .parse(
            split(
              'event: error\ndata:\n\ndata: {}\n\ndata: [DONE]\n\ndata: {}',
            ),
          )
          .toList();
      expect(events, [
        {'_event': 'error', 'type': 'error', '_rawData': ''},
        <String, dynamic>{},
      ]);
    },
  );

  test('final tool deltas are applied per choice before completion', () {
    Map<String, dynamic> choice(int index, String args, {bool last = false}) =>
        {
          'index': index,
          'delta': {
            'tool_calls': [
              {
                'index': 0,
                if (!last) 'id': 'call_$index',
                if (!last) 'type': 'function',
                'function': {if (!last) 'name': 'search', 'arguments': args},
              },
            ],
          },
          'finish_reason': last ? 'tool_calls' : null,
        };
    final accumulator = ChatStreamAccumulator()
      ..add(
        ChatStreamEvent.fromJson({
          'choices': [choice(1, '{"q":"b'), choice(0, '{"q":"a')],
        }),
      )
      ..add(
        ChatStreamEvent.fromJson({
          'choices': [
            choice(0, '0"}', last: true),
            choice(1, '1"}', last: true),
          ],
        }),
      );
    final completion = accumulator.toChatCompletion();
    for (final (index, query) in ['a0', 'b1'].indexed) {
      final result = completion.choices[index];
      expect(result.index, index);
      expect(result.finishReason, FinishReason.toolCalls);
      final tool = result.message.toolCalls!.single;
      expect(tool.id, 'call_$index');
      expect(jsonDecode(tool.function.arguments), {'q': query});
      expect(accumulator.choices[index].toolCalls.single, tool);
    }
  });
}
