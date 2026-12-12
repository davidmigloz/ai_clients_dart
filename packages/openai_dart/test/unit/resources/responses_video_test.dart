import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'hosted video serializes the tool, source and cache breakpoint',
    () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(req.url.path, '/v1/responses');
          expect(body['tools'], [
            {'type': 'video_read', 'execution': 'server'},
          ]);
          expect(body['input'], [
            {
              'type': 'message',
              'role': 'user',
              'content': [
                {
                  'type': 'input_video_reference',
                  'execution': 'server',
                  'file_id': 'file-fixture',
                  'prompt_cache_breakpoint': {'mode': 'explicit'},
                },
              ],
            },
          ]);
          return http.Response(
            jsonEncode({
              ..._response,
              'output': [
                _metadataCall,
                {
                  'type': 'video_metadata_call_output',
                  'id': 'vmco_1',
                  'call_id': 'v_call',
                  'execution': 'server',
                  'output': _metadata,
                },
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final response = await client.responses.create(
        CreateResponseRequest(
          model: 'gpt-6.3-astra',
          tools: const [VideoReadTool(execution: VideoExecution.server)],
          input: ResponseInput.items([
            MessageItem.user(const [
              InputVideoReferenceContent(
                ResponsesVideoReference.hosted(
                  'file-fixture',
                  promptCacheBreakpoint: PromptCacheBreakpointConfig(),
                ),
              ),
            ]),
          ]),
        ),
      );
      final call = response.output.first as VideoToolOutputItem;
      final result = response.output.last as VideoToolOutputItem;
      expect(call.item.type, VideoToolItemType.metadataCall);
      expect(call.item.callId, 'v_call');
      expect(call.toInputItem().toJson(), _metadataCall);
      expect(result.item.metadata?.durationSeconds, 10.25);
    },
  );

  test(
    'client video read decodes SSE and sends typed media continuation',
    () async {
      var sends = 0;
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          sends++;
          if (sends == 1) {
            expect(body['stream'], isTrue);
            expect(body['tools'], [
              {'type': 'video_read', 'execution': 'client'},
            ]);
            return http.Response(
              'data: ${jsonEncode({'type': 'response.output_item.done', 'sequence_number': 1, 'output_index': 0, 'item': _readCall})}\n\n',
              200,
              headers: {'content-type': 'text/event-stream'},
            );
          }
          expect(body['previous_response_id'], 'resp-video');
          expect(body['input'], [
            {
              'type': 'video_read_call_output',
              'call_id': 'v_read',
              'execution': 'client',
              'status': 'completed',
              'output': {
                'frames': [
                  {
                    'timestamp_seconds': 2,
                    'image_url': 'data:image/png;base64,AA==',
                  },
                ],
                'prompt_cache_breakpoint': null,
              },
            },
          ]);
          return http.Response(jsonEncode(_response), 200);
        }),
      );
      addTearDown(client.close);
      final initial = CreateResponseRequest(
        model: 'gpt-6.3-astra',
        tools: const [VideoReadTool(execution: VideoExecution.client)],
        input: ResponseInput.items([
          MessageItem.user(const [
            InputVideoReferenceContent(ResponsesVideoReference.client('clip')),
          ]),
        ]),
      );
      final event =
          await client.responses.createStream(initial).single
              as OutputItemDoneEvent;
      final read = (event.item as VideoToolOutputItem).item;
      expect(read.modalities, [VideoModality.frames]);
      expect(read.frames?.crop, (width: 4, height: 5, x: 1, y: 1));
      expect(event.item.toJson(), _readCall);
      final reply = VideoToolItem.readResult(
        callId: read.callId,
        media: VideoMedia(
          frames: const [
            VideoFrame(
              timestampSeconds: 2,
              imageUrl: 'data:image/png;base64,AA==',
            ),
          ],
          sendNullPromptCacheBreakpoint: true,
        ),
      );
      await client.responses.create(
        CreateResponseRequest(
          model: initial.model,
          previousResponseId: 'resp-video',
          input: ResponseInput.items([VideoToolInputItem(reply)]),
        ),
      );
      expect(sends, 2);
    },
  );

  test('returned media and future fields survive exact WebSocket replay', () {
    final wire = {
      'type': 'video_read_call_output',
      'id': 'vrco_1',
      'call_id': 'v_read',
      'execution': 'server',
      'status': 'completed',
      'output': {
        'audio': {
          'start_seconds': 2,
          'audio_url': 'data:audio/pcm;base64,AA==',
        },
        'frames': [
          {
            'timestamp_seconds': 2,
            'image_url': 'data:image/png;base64,AA==',
            'future_frame': true,
          },
        ],
        'prompt_cache_breakpoint': {'mode': 'explicit'},
      },
    };
    final envelope =
        ResponsesServerEvent.fromJson({
              'type': 'response.output_item.done',
              'sequence_number': 1,
              'output_index': 0,
              'stream_id': 'video',
              'item': wire,
            })
            as ResponsesStreamEvent;
    final output =
        (envelope.event as OutputItemDoneEvent).item as VideoToolOutputItem;
    expect(output.item.media?.audio?.startSeconds, 2);
    expect(output.item.media?.frames?.single.timestampSeconds, 2);
    final create = ResponsesCreateEvent(
      streamId: 'video',
      request: CreateResponseRequest(
        model: 'gpt-6.3-astra',
        input: ResponseInput.items([output.toInputItem()]),
      ),
    );
    expect(create.toJson()['input'], [wire]);
  });

  test('partial or redacted output items cannot be replayed as input', () {
    final partial = VideoToolOutputItem.fromJson(const {
      'type': 'video_read_call',
      'id': 'vrc_partial',
      'call_id': 'v_partial',
      'status': 'in_progress',
    });
    expect(partial.item.status, 'in_progress');
    expect(partial.toInputItem, throwsFormatException);
    final redacted = VideoToolOutputItem.fromJson(const {
      'type': 'video_read_call_output',
      'id': 'vrco_redacted',
      'call_id': 'v_partial',
      'execution': 'server',
      'status': 'completed',
      'output': {
        'frames': [
          {'timestamp_seconds': 2},
        ],
      },
    });
    expect(redacted.item.media?.frames?.single.timestampSeconds, 2);
    expect(redacted.toInputItem, throwsFormatException);
  });

  test('read-only history preserves media that cannot be replayed', () {
    final raw = {..._readCall}..remove('frames');
    final items = InputItemList.fromJson({
      'object': 'list',
      'has_more': false,
      'data': [raw],
    });
    final returned = items.data.single as ReturnedVideoToolItem;
    expect(items.toJson()['data'], [raw]);
    expect(returned.toInputItem, throwsFormatException);
    final redactedCall = VideoToolOutputItem.fromJson(
      {..._metadataCall}..remove('file_id'),
    );
    expect(redactedCall.toInputItem, throwsFormatException);
  });

  test('token counts reject top-level video replies before I/O', () async {
    final client = OpenAIClient.withApiKey(
      'fixture',
      httpClient: MockClient((_) async => fail('Unexpected HTTP request')),
    );
    addTearDown(client.close);
    await expectLater(
      client.responses.inputTokens.count(
        model: 'gpt-6.3-astra',
        input: ResponseInput.items([
          VideoToolInputItem(
            VideoToolItem.readError(
              callId: 'v_read',
              message: 'Fixture failure',
            ),
          ),
        ]),
      ),
      throwsArgumentError,
    );
  });

  test('client video IDs are limited by UTF-8 bytes', () {
    expect(
      ResponsesVideoReference.client('😀' * 16).toJson()['video_id'],
      '😀' * 16,
    );
    expect(
      ResponsesVideoReference.client('😀' * 17).toJson,
      throwsFormatException,
    );
  });

  test('server diagnostics replay, client metadata needs a frame rate', () {
    final server = VideoToolOutputItem.fromJson(const {
      'type': 'video_metadata_call_output',
      'id': 'vmco_1',
      'call_id': 'v_call',
      'execution': 'server',
      'output': 'Cannot read video',
    });
    expect(server.toInputItem().toJson()['output'], 'Cannot read video');
    final client = VideoToolOutputItem.fromJson({
      ...server.toJson(),
      'execution': 'client',
      'output': _metadata,
    });
    expect(client.toInputItem, throwsFormatException);
  });

  test('client video metadata requires a source frame rate', () {
    expect(
      () => VideoToolItem.metadataResult(
        callId: 'v_call',
        metadata: const VideoMetadata(
          width: 8,
          height: 9,
          durationSeconds: 1,
          hasAudio: false,
        ),
      ),
      throwsFormatException,
    );
    expect(
      VideoToolItem.metadataResult(
        callId: 'v_call',
        metadata: const VideoMetadata(
          width: 8,
          height: 9,
          durationSeconds: 1,
          sourceFps: 10,
          hasAudio: false,
        ),
      ).toJson()['output'],
      {
        'width': 8,
        'height': 9,
        'duration_seconds': 1,
        'source_fps': 10,
        'has_audio': false,
      },
    );
  });
}

const Map<String, Object?> _metadata = {
  'duration_seconds': 10.25,
  'width': 1280,
  'height': 720,
  'has_audio': true,
};

const Map<String, Object?> _metadataCall = {
  'type': 'video_metadata_call',
  'id': 'vmc_1',
  'call_id': 'v_call',
  'execution': 'server',
  'file_id': 'file-fixture',
};

const Map<String, Object?> _readCall = {
  'type': 'video_read_call',
  'id': 'vrc_1',
  'call_id': 'v_read',
  'execution': 'client',
  'status': 'completed',
  'video_id': 'clip',
  'start_seconds': 1.5,
  'end_seconds': 2.5,
  'modalities': ['frames'],
  'frames': {
    'fps': 4,
    'crop': {'width': 4, 'height': 5, 'x': 1, 'y': 1},
  },
};

const Map<String, Object?> _response = {
  'id': 'resp-video',
  'object': 'response',
  'created_at': 1,
  'model': 'gpt-6.3-astra',
  'status': 'completed',
  'output': [],
};
