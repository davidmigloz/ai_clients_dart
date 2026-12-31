import 'package:open_responses/open_responses.dart';
import 'package:test/test.dart';

import '../../fixtures/responses.dart';

const _parts = <Map<String, dynamic>>[
  {'type': 'input_text', 'text': 'prompt'},
  {
    'type': 'output_text',
    'text': 'answer',
    'annotations': <Object>[],
    'logprobs': [
      {
        'token': 'a',
        'logprob': -1.0,
        'bytes': [97],
        'top_logprobs': [
          {
            'token': 'b',
            'logprob': -2.0,
            'bytes': [98],
          },
        ],
      },
    ],
  },
  {'type': 'text', 'text': 'plain'},
  {'type': 'summary_text', 'text': 'summary'},
  {'type': 'reasoning_text', 'text': 'thought'},
  {'type': 'refusal', 'refusal': 'refused'},
  {'type': 'input_image', 'detail': 'auto', 'image_url': null},
  {
    'type': 'input_file',
    'filename': 'test.txt',
    'file_url': 'https://example.invalid/test',
  },
];

void main() {
  test('ItemField', () {
    const message = {
      'id': 'm',
      'type': 'message',
      'role': 'assistant',
      'status': 'completed',
      'content': [
        ..._parts,
        {'type': 'input_video', 'video_url': 'https://example.invalid/video'},
      ],
    };
    const entries = <Map<String, dynamic>>[
      message,
      {
        'type': 'function_call',
        'id': 'f',
        'name': 'f',
        'call_id': 'c',
        'arguments': '{}',
        'status': 'completed',
      },
      {
        'type': 'function_call_output',
        'id': 'o',
        'call_id': 'c',
        'output': [_partsImage],
        'status': 'completed',
      },
      {'type': 'reasoning', 'id': 'r', 'summary': _parts, 'content': _parts},
      {'type': 'compaction', 'id': 'c', 'encrypted_content': 'opaque'},
    ];
    expect(entries.map((entry) => OutputItem.fromJson(entry).runtimeType), [
      MessageOutputItem,
      FunctionCallOutputItemResponse,
      FunctionCallOutputResponseItem,
      ReasoningItem,
      CompactionOutputItem,
    ]);
    for (final entry in entries) {
      final item = OutputItem.fromJson(entry);
      expect(item.toJson(), entry);
      expect(OutputItem.fromJson(item.toJson()), item);
    }
    final result = OutputItem.fromJson(message) as MessageOutputItem;
    expect(result.text, 'promptanswerplain');
    final response = ResponseResource.fromJson({
      ...basicCompletedResponse(),
      'output': entries,
    });
    expect(response.outputText, 'answerplain');
    final image = result.content.whereType<InputImageContent>().single;
    expect(image.copyWith().toJson(), _partsImage);
    expect(
      image.copyWith(imageUrl: 'url').copyWith(imageUrl: null).toJson(),
      _partsImage,
    );
    expect(image.copyWith(imageUrl: 'url').toJson()['image_url'], 'url');
    expect(
      const InputImageContent.file('id').toJson(),
      isNot(contains('image_url')),
    );
  });

  test('response parts preserve their type in both event families', () {
    for (final part in _parts) {
      for (final summary in [true, false]) {
        for (final verb in ['added', 'done']) {
          final event = <String, dynamic>{
            'type':
                'response.${summary ? "reasoning_summary_part" : "content_part"}.$verb',
            'sequence_number': 1,
            'item_id': 'a',
            'output_index': 1,
            if (summary) 'summary_index': 0 else 'content_index': 0,
            'part': part,
          };
          final decoded = StreamingEvent.fromJson(event);
          final copied = switch (decoded) {
            ContentPartAddedEvent() when !summary && verb == 'added' =>
              decoded.copyWith().part,
            ContentPartDoneEvent() when !summary && verb == 'done' =>
              decoded.copyWith().part,
            ReasoningSummaryPartAddedEvent() when summary && verb == 'added' =>
              decoded.copyWith().part!.part,
            ReasoningSummaryPartDoneEvent() when summary && verb == 'done' =>
              decoded.copyWith().part.part,
            _ => fail('Unexpected event type'),
          };
          expect(copied.toJson(), part);
          expect({decoded}.contains(StreamingEvent.fromJson(event)), isTrue);
          expect(decoded.toJson(), event);
          expect(StreamingEvent.fromJson(decoded.toJson()), decoded);
        }
      }
      final parsed = ReasoningSummaryContent.fromJson(part);
      expect(parsed.part.toJson(), part);
      expect({parsed}.contains(ReasoningSummaryContent.fromJson(part)), isTrue);
      final input = ReasoningInputItem(summary: [parsed]);
      if (part['type'] == 'summary_text') {
        expect(input.toJson()['summary'], [part]);
      } else {
        expect(input.toJson, throwsFormatException);
        expect(
          () => ReasoningInputItem.fromJson({
            'summary': [part],
          }),
          throwsFormatException,
        );
      }
    }
  });

  test('content events cannot serialize video even after a copy', () {
    const video = InputVideoContent(videoUrl: 'video');
    const added = ContentPartAddedEvent(
      sequenceNumber: 1,
      itemId: 'm',
      outputIndex: 0,
      contentIndex: 0,
      part: video,
    );
    const done = ContentPartDoneEvent(
      sequenceNumber: 2,
      itemId: 'm',
      outputIndex: 0,
      contentIndex: 0,
      part: video,
    );
    for (final event in [
      added,
      done,
      added.copyWith(part: video),
      done.copyWith(part: video),
    ]) {
      expect(event.toJson, throwsFormatException);
    }
  });

  test('WebSocketResponseCreateEvent', () {
    const request = CreateResponseRequest(
      model: 'm',
      input: ResponseTextInput('hello'),
      background: true,
      stream: true,
      streamOptions: StreamOptions(includeObfuscation: true),
      temperature: 0.7,
    );
    final original = request.toJson();
    expect(
      original.keys,
      containsAll(['background', 'stream', 'stream_options']),
    );
    final projected = WebSocketResponseCreateEvent.fromJson({
      'type': 'response.create',
      ...original,
    }).copyWith().toJson();
    expect(projected, {
      'type': 'response.create',
      'model': 'm',
      'input': 'hello',
      'temperature': 0.7,
    });
    expect(request.toJson(), original);
  });
}

const Map<String, String?> _partsImage = {
  'type': 'input_image',
  'detail': 'auto',
  'image_url': null,
};
