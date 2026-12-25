import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  final request = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    maxTokens: 128,
    messages: [InputMessage.user('hello')],
  );
  const fragment = '{"secret":';
  const citation = {
    'type': 'char_location',
    'cited_text': 'text',
    'document_title': 'Doc',
    'file_id': null,
    'document_index': 0,
    'start_char_index': 0,
    'end_char_index': 4,
  };
  for (final kind in [
    'tool_use',
    'server_tool_use',
    'mcp_tool_use',
    'text',
    'thinking',
  ]) {
    final tool = kind.endsWith('tool_use');
    final initial = <String, dynamic>{
      'type': kind,
      if (tool) ...{
        'id': 'toolu_x',
        'name': 'get_weather',
        'input': <String, dynamic>{},
      },
      if (kind == 'tool_use') 'toolset_name': 'browser',
      if (kind == 'tool_use' || kind == 'server_tool_use')
        'caller': {'type': 'direct'},
      if (kind == 'mcp_tool_use') 'server_name': 'remote',
      if (kind == 'text') 'text': '',
      if (kind == 'thinking') ...{'thinking': '', 'signature': 'discard'},
    };
    final expected = <String, dynamic>{
      'type': 'incomplete_$kind',
      if (tool) ...{
        'tool_use_id': 'toolu_x',
        'name': 'get_weather',
        'partial_json': fragment,
      },

      if (kind == 'tool_use') 'toolset_name': 'browser',
      if (kind == 'tool_use' || kind == 'server_tool_use')
        'caller': {'type': 'direct'},
      if (kind == 'mcp_tool_use') 'server_name': 'remote',
      if (kind == 'text') ...{
        'text': 'secret',
        'citations': [citation],
      },
      if (kind == 'thinking') 'thinking': 'secret',
    };
    final events = MockResponses.streamingEvents();
    events[1]['content_block'] = initial;
    events[2]['delta'] = tool
        ? {'type': 'input_json_delta', 'partial_json': fragment}
        : {'type': '${kind}_delta', kind: 'secret'};
    events[3]['incomplete'] = true;
    events[4]['delta'] = {
      'stop_reason': 'max_tokens',
      'stop_details': {
        'type': 'max_tokens',
        'resumption': {'type': 'available', 'token': 'sensitive'},
      },
    };
    if (kind == 'text') {
      events.insert(3, {
        'type': 'content_block_delta',
        'index': 0,
        'delta': {'type': 'citations_delta', 'citation': citation},
      });
    }
    test('separates incomplete $kind from replayable output', () async {
      final http = MockHttpClient()
        ..queueJsonResponse({
          ...MockResponses.message(stopReason: 'max_tokens'),
          'content': <dynamic>[],
          'incomplete_content': [expected],
        })
        ..queueStreamingResponse(events);
      final client = AnthropicClient(httpClient: http);
      addTearDown(client.close);
      const betas = ['resumption-2026-10-08'];
      final buffered = await client.messages.create(request, betas: betas);
      final streamed = await client.messages
          .createStream(request, betas: betas)
          .finalMessage();
      expect(streamed.incompleteContent, buffered.incompleteContent);
      expect(
        streamed.incompleteContent!.single.hashCode,
        buffered.incompleteContent!.single.hashCode,
      );
      for (final message in [buffered, streamed]) {
        expect(message.content, isEmpty);
        final block = message.incompleteContent!.single;
        if (kind == 'tool_use') expect(block.toolsetName, 'browser');
        if (kind == 'tool_use' || kind == 'server_tool_use') {
          expect(block.caller, ToolCaller.direct());
        }
        if (kind == 'text') expect(block.citations!.single.toJson(), citation);
        expect(
          message.incompleteContent!.single.partialJson,
          tool ? fragment : null,
        );
        expect(message.copyWith().toJson()['incomplete_content'], [expected]);
        expect(
          message.copyWith(incompleteContent: null).toJson(),
          isNot(contains('incomplete_content')),
        );
        expect(message.toString(), isNot(contains('secret')));
      }
    });
    if (kind == 'tool_use') {
      test('incomplete content is isolated from mutable snapshots', () {
        final acc = MessageStreamAccumulator();
        for (final event in events) {
          acc.add(MessageStreamEvent.fromJson(event));
        }
        acc.toMessage().incompleteContent!.clear();
        expect(
          acc.toFinalMessage().incompleteContent!.single.toJson(),
          expected,
        );
        acc.reset();
        final start = MessageStartEvent(
          message: Message.fromJson({
            ...MockResponses.message(),
            'content': const <dynamic>[],
            'incomplete_content': const <dynamic>[],
          }),
        );
        acc.add(start);
        start.message.incompleteContent!.add(
          IncompleteContentBlock.fromJson(expected),
        );
        expect(acc.toMessage().incompleteContent, isEmpty);
      });
      test(
        'fallback reuses index, drops incomplete output and replaces active model',
        () {
          final acc = MessageStreamAccumulator();
          for (final event in [
            ...events.take(4),
            {
              'type': 'content_block_start',
              'index': 0,
              'content_block': {
                'type': 'fallback',
                'from': {'model': 'claude-opus-5-6'},
                'to': {'model': 'claude-sonnet-5-6'},
                'trigger': {'type': 'refusal', 'category': 'frontier_llm'},
              },
            },
            {'type': 'content_block_stop', 'index': 0},
            ...MockResponses.streamingEvents().skip(4),
          ]) {
            acc.add(MessageStreamEvent.fromJson(event));
          }
          final message = acc.toFinalMessage();
          expect(message.incompleteContent, isEmpty);
          expect(message.model, 'claude-sonnet-5-6');
          expect(message.content.single, isA<FallbackBlock>());
          acc.reset();
          for (final event in MockResponses.streamingEvents()) {
            acc.add(MessageStreamEvent.fromJson(event));
          }
          expect(acc.toFinalMessage().incompleteContent, isNull);
        },
      );
    }
  }

  test(
    'replay advances the snapshot without repeating visible output',
    () async {
      final events = MockResponses.streamingEvents(text: 'old');
      events[2]['replayed'] = true;
      events.insert(3, {
        'type': 'content_block_delta',
        'index': 0,
        'delta': {'type': 'text_delta', 'text': 'new'},
      });
      Stream<MessageStreamEvent> source() =>
          Stream.fromIterable(events.map(MessageStreamEvent.fromJson));
      expect(await source().collectText(), 'new');
      expect((await source().finalMessage()).text, 'oldnew');
      final delta = ContentBlockDeltaEvent.fromJson(events[2]);
      expect(delta.copyWith().toJson(), events[2]);
      expect(delta.copyWith(replayed: null), isNot(delta));
      expect(delta.copyWith().hashCode, delta.hashCode);
      const stop = ContentBlockStopEvent(index: 0, incomplete: true);
      expect(ContentBlockStopEvent.fromJson(stop.toJson()), stop);
      expect(
        stop.copyWith(incomplete: null).toJson(),
        isNot(contains('incomplete')),
      );
    },
  );
  test('reject malformed tool blocks and retain unknown shapes', () {
    expect(
      () => IncompleteContentBlock.fromJson(const {
        'type': 'incomplete_tool_use',
      }),
      throwsFormatException,
    );
    final raw = {
      'type': 'future',
      'nested': [1, 2],
    };
    final block = IncompleteContentBlock.fromJson(raw);
    expect(block.toJson(), raw);
    expect(block, IncompleteContentBlock.fromJson(raw));
  });
}
