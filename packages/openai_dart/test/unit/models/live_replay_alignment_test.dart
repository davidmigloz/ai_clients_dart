import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('unsupported screenshot cache extensions stay on the response', () {
    for (final marker in <Object>[
      123,
      {'mode': 'explicit', 'ttl': '48h'},
      {'mode': 'explicit', 'ttl': '12h'},
      {'mode': 'future'},
      {'mode': 'explicit', 'ttl': false},
    ]) {
      final item = {
        'type': 'computer_call_output',
        'id': 'cc',
        'call_id': 'call',
        'status': 'completed',
        'output': {
          'type': 'computer_screenshot',
          'file_id': 'f',
          'prompt_cache_breakpoint': marker,
        },
      };
      final frame = {
        'type': 'response.event',
        'event_id': 'e',
        'event': {
          'type': 'response.output_item.done',
          'output_index': 0,
          'sequence_number': 1,
          'item': item,
        },
      };
      final result =
          LiveResponsesEvent.fromJson(frame) as LiveResponsesGranularEvent;
      final output = (result.granularEvent as OutputItemDoneEvent).item;
      expect(output.toJson(), item);
      final replay =
          LiveInputItem.fromOutputItem(output).toJson()['output'] as Map;
      if (marker is Map && marker['ttl'] == '12h') {
        expect(replay['prompt_cache_breakpoint'], marker);
      } else {
        expect(replay.containsKey('prompt_cache_breakpoint'), isFalse);
      }
    }
  });

  test(
    'Live receives SDK approval, sparse image results and future deadlines',
    () {
      for (final item in <Map<String, dynamic>>[
        {
          'type': 'mcp_approval_response',
          'id': 'r',
          'approve': true,
          'approval_request_id': 'a',
        },
        {
          'type': 'reasoning_deadline',
          'id': 'd',
          'deadline': '2026-01-01T00:00:00Z',
          'reason': 'future',
        },
        {
          'type': 'web_search_call',
          'id': 'w',
          'status': 'completed',
          'action': {'type': 'search', 'query': 'q'},
          'results': [
            {
              'type': 'image_result',
              'image_url': 'i',
              'source_website_url': 's',
            },
          ],
        },
      ]) {
        final frame = {
          'type': 'response.event',
          'event_id': 'e',
          'event': {
            'type': 'response.output_item.done',
            'output_index': 0,
            'sequence_number': 1,
            'item': item,
          },
        };
        final result =
            LiveResponsesEvent.fromJson(frame) as LiveResponsesGranularEvent;
        final output = (result.granularEvent as OutputItemDoneEvent).item;
        expect(output.toJson(), item);
        if (item['type'] == 'mcp_approval_response') {
          expect(LiveInputItem.fromOutputItem(output).toJson(), item);
        }
      }
    },
  );

  test('Live history validates reasoning on direct construction and edits', () {
    final reason = {
      'effort': 'high',
      'experimental': {
        'persistent': {'deadline': '24h'},
      },
    };
    final update = {'type': 'configuration_update', 'reasoning': reason};
    expect(() => LiveInputHistoryItem.fromJson(update), throwsFormatException);
    expect(
      () => LiveInputHistoryItemBranch11.fromJson(update),
      throwsFormatException,
    );
    expect(
      () =>
          LiveInputResponseConfigurationUpdateItemParamReasoningValue.fromJson(
            reason,
          ),
      throwsFormatException,
    );
    final valid =
        LiveInputResponseConfigurationUpdateItemParamReasoningValue.fromJson(
          const {'effort': 'high'},
        );
    expect(
      () => valid.copyWith(experimental: reason['experimental']),
      throwsFormatException,
    );
  });

  test('unrecognized optional image metadata and removal reasons survive', () {
    for (final image in <Object?>[
      null,
      'vendor',
      {'context_compression': 'future'},
    ]) {
      final json = {
        'image': image,
        'input_transformations': [
          {
            'type': 'reasoning',
            'action': 'removed',
            'reason': 'future',
            'id': 'i',
          },
        ],
      };
      final snapshot = LiveCompactResponse.fromJson(json);
      expect(snapshot.hasImage, isTrue);
      expect(snapshot.image, isNull);
      expect(snapshot.inputTransformations!.single.id, 'i');
      expect(snapshot.copyWith().toJson(), json);
      final response = Response.fromJson({
        ...json,
        'id': 'r',
        'object': 'response',
        'created_at': 1,
        'model': 'm',
        'output': const <Object>[],
      });
      expect(response.image, isNull);
      expect(response.copyWith().toJson()['image'], image);
    }
  });

  test(
    'Live item replay enforces UTC dates, request-only enums and reasoning combinations',
    () {
      for (final data in <Map<String, dynamic>>[
        {
          'type': 'current_time_reminder',
          'id': 'c',
          'current_time': '2026-02-31T12:00:00Z',
        },
        {
          'type': 'reasoning_deadline',
          'id': 'd',
          'deadline': '2026-12-30T12:00:00Z',
          'reason': 'future',
        },
        {
          'type': 'configuration_update',
          'reasoning': {
            'effort': 'high',
            'experimental': {
              'persistent': {'deadline': '24h'},
            },
          },
        },
      ]) {
        expect(() => LiveInputItem.fromJson(data), throwsFormatException);
      }
      final cleared = {
        'type': 'configuration_update',
        'reasoning': {
          'effort': null,
          'experimental': {
            'persistent': {'deadline': '24h'},
          },
        },
      };
      expect(LiveInputItem.fromJson(cleared).toJson(), cleared);
    },
  );
  test(
    'compact snapshots expose tool usage, image policy and removed reasoning',
    () {
      final json = {
        'image': {'context_compression': 'enabled'},
        'input_transformations': [
          {
            'type': 'reasoning',
            'action': 'removed',
            'id': 'i',
            'reason': 'prefix_mismatch',
          },
        ],
        'tool_usage': {
          'web_search': {'num_requests': 1},
          'image_gen': {
            'total_tokens': 4,
            'input_tokens': 2,
            'output_tokens': 2,
            'input_tokens_details': {'text_tokens': 1, 'image_tokens': 1},
          },
        },
      };
      final result = LiveCompactResponse.fromJson(json);
      expect(
        result.image!.contextCompression,
        ResolvedImageContextCompression.enabled,
      );
      expect(result.inputTransformations!.single.id, 'i');
      expect(result.toolUsage!.webSearch.numRequests, 1);
      expect(
        result
            .copyWith(
              image: result.image,
              toolUsage: result.toolUsage,
              inputTransformations: result.inputTransformations,
            )
            .toJson(),
        json,
      );
      expect(
        result
            .copyWith(
              clearImage: true,
              clearToolUsage: true,
              clearInputTransformations: true,
            )
            .toJson(),
        isEmpty,
      );
      expect(
        () => LiveCompactResponse.fromJson(const {
          'tool_usage': {
            'web_search': {'num_requests': 1},
          },
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'returned computer results are typed on both streams and project to input',
    () {
      final data = {
        'type': 'computer_call_output',
        'call_id': 'call',
        'status': 'completed',
        'id': 'i',
        'created_by': 'agent',
        'output': {'type': 'computer_screenshot', 'file_id': 'f'},
      };
      final output = OutputItem.fromJson(data) as ComputerResultOutputItem;
      for (final status in ['in_progress', 'future']) {
        final stored = {...data, 'status': status};
        final typed = OutputItem.fromJson(stored) as ComputerResultOutputItem;
        expect(typed.toJson(), stored);
        if (status == 'future') expect(typed.toInputItem, throwsStateError);
      }
      expect(output.result.output.fileId, 'f');
      expect(output.toJson(), data);
      expect(output.toInputItem().toJson(), isNot(contains('created_by')));
      expect(
        LiveInputItem.fromOutputItem(output).toJson(),
        isNot(contains('created_by')),
      );
      final frame = {
        'type': 'response.event',
        'event_id': 'e',
        'event': {
          'type': 'response.output_item.done',
          'output_index': 0,
          'sequence_number': 1,
          'item': data,
        },
      };
      final event =
          LiveResponsesEvent.fromJson(frame) as LiveResponsesGranularEvent;
      expect(
        (event.granularEvent as OutputItemDoneEvent).item,
        isA<ComputerResultOutputItem>(),
      );
      expect(event.toJson(), frame);
      for (final status in ['failed', 'future']) {
        final stored = {
          ...data,
          'status': status,
          'created_by': {'agent': 'id'},
          'agent': status == 'future' ? 123 : {'agent_name': 'a', 'future': 1},
          'output': {
            'type': 'computer_screenshot',
            'image_url': 'url',
            'file_id': null,
            'detail': 'vendor',
          },
          'acknowledged_safety_checks': [
            {
              'id': 's',
              'message': {'key': 'x'},
            },
          ],
        };
        final nested = {
          ...frame,
          'event': {...frame['event']! as Map<String, dynamic>, 'item': stored},
        };
        final result =
            LiveResponsesEvent.fromJson(nested) as LiveResponsesGranularEvent;
        expect(
          (result.granularEvent as OutputItemDoneEvent).item.toJson(),
          stored,
        );
        expect(result.toJson(), nested);
      }
    },
  );

  test('timing records pass through Live input and typed nested events', () {
    const time = '2026-12-30T12:15:30.000Z';
    for (final item in [
      {'type': 'clock_call', 'id': 'cc', 'call_id': 'call'},
      {
        'type': 'clock_call_output',
        'id': 'cco',
        'call_id': 'call',
        'output': time,
      },
      {
        'type': 'reasoning_deadline',
        'id': 'rd',
        'deadline': time,
        'reason': 'activated',
      },
      {'type': 'current_time_reminder', 'id': 'ctr', 'current_time': time},
    ]) {
      final history =
          LiveInputHistoryItem.fromJson(item) as LiveInputTimingHistoryItem;
      expect(history.copyWith().toJson(), item);
      final live = LiveInputItem.fromJson(item) as LiveInputTimingItem;
      expect(live.toJson(), item);
      expect(LiveInputItem.fromItem(Item.fromJson(item)), live);
      final frame = {
        'type': 'response.event',
        'event_id': 'e',
        'client_event_id': 'c',
        'delegation_id': 'd',
        'event': {
          'type': 'response.output_item.done',
          'output_index': 0,
          'sequence_number': 1,
          'item': item,
        },
      };
      final result = LiveResponsesEvent.fromJson(frame);
      expect(result, isA<LiveResponsesGranularEvent>());
      expect(result.toJson(), frame);
    }
    expect(
      () => LiveInputItem.fromJson(const {'type': 'clock_call', 'id': 'cc'}),
      throwsFormatException,
    );
  });
  test('search image configuration and results preserve wire presence', () {
    final data = {
      'type': 'web_search',
      'search_content_types': ['image', 'text'],
      'image_settings': {'caption': null, 'max_results': 3},
    };
    final tool = LiveInputWebSearchTool.fromJson(data);
    expect(tool.imageSettings?.maxResults, 3);
    expect(tool.searchContentTypes?.first.value, 'image');
    expect(
      tool
          .copyWith(
            searchContentTypes: tool.searchContentTypes,
            imageSettings: tool.imageSettings,
          )
          .toJson(),
      data,
    );
    expect(tool.copyWith(clearImageSettings: true).hasImageSettings, isFalse);
    expect(
      () => tool.copyWith(imageSettings: {'max_results': 0}),
      throwsFormatException,
    );
    expect(
      () => tool.copyWith(searchContentTypes: <String>[]),
      throwsFormatException,
    );
    final call = {
      'type': 'web_search_call',
      'id': 'w',
      'status': 'completed',
      'action': {'type': 'find_in_page', 'pattern': 'text'},
      'results': [
        {'type': 'text_result', 'title': 'Example'},
        {
          'type': 'image_result',
          'image_url': 'https://example.com/a',
          'thumbnail_url': 'https://example.com/t',
          'source_website_url': 'https://example.com',
          'caption': null,
        },
      ],
    };
    final item = LiveInputItem.fromJson(call) as LiveInputWebSearchToolCall;
    expect(item.results!.last, isA<WebSearchImageResult>());
    expect(item.copyWith(results: item.results).toJson(), call);
    expect(item.copyWith(results: null).hasResults, isTrue);
    expect(item.copyWith(clearResults: true).hasResults, isFalse);
    expect(
      () => item.copyWith(
        results: [
          {'type': 'image_result'},
        ],
      ),
      throwsFormatException,
    );
  });
  test(
    'persistent reasoning and custom tool recordings validate on ingress',
    () {
      final data = {
        'type': 'configuration_update',
        'reasoning': {
          'experimental': {
            'persistent': {'deadline': '24h'},
          },
        },
      };
      final config =
          LiveInputItem.fromJson(data)
              as LiveInputResponseConfigurationUpdateItemParam;
      final exp = config.reasoning!.experimental;
      expect(exp!.persistent, isNotNull);
      expect(
        config
            .copyWith(reasoning: config.reasoning!.copyWith(experimental: exp))
            .toJson(),
        data,
      );
      expect(
        () => config.copyWith(
          reasoning: {
            'experimental': {
              'persistent': {'deadline': '5h'},
            },
          },
        ),
        throwsFormatException,
      );
      final audio = {'type': 'input_audio', 'file_id': 'file_1'};
      expect(
        () => LiveInputItem.fromJson({
          'type': 'custom_tool_call_output',
          'call_id': 'call',
          'output': [audio],
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'session snapshots preserve future eagerness without relaxing startup',
    () {
      final row = {
        'id': 's',
        'model': 'm',
        'expires_at': 10,
        'status': 'active',
        'speech_eagerness': 'future',
      };
      final session = LiveSessionResourceParam.fromJson(row);
      expect(session.speechEagerness, isNull);
      expect(session.copyWith().toJson(), row);
      expect(
        session.copyWith(speechEagerness: null).toJson(),
        isNot(contains('speech_eagerness')),
      );
      expect(
        () => LiveSpeechEagerness.fromJson('future'),
        throwsFormatException,
      );
    },
  );
  test(
    'historical response user is readable and can be replaced or cleared',
    () {
      for (final user in ['user', null, 42]) {
        final row = {
          'id': 'r',
          'object': 'response',
          'status': 'completed',
          'output': <Object>[],
          'user': user,
        };
        final result = Response.fromJson(row);
        expect(result.user, user is String ? user : null);
        expect(result.copyWith().toJson(), row);
        expect(result.copyWith(user: 'other').toJson()['user'], 'other');
        expect(result.copyWith(user: null).toJson(), isNot(contains('user')));
      }
    },
  );
}
