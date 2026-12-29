import 'dart:isolate';

import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

import '../../fixtures/responses_websocket_events.dart';

void main() {
  test('shared stream events retain envelope and nested provider fields', () {
    final fixtures = responsesWebSocketEventFixtures();
    final completed = fixtures.firstWhere(
      (e) => e['type'] == 'response.completed',
    );
    for (final fixture in [
      ...fixtures,
      {...completed, 'type': 'response.cancelled'},
    ]) {
      final wire = {
        ...fixture,
        'provider': null,
        'agent': {'agent_name': 'worker', 'future': true},
      };
      final event = ResponseStreamEvent.fromJson(wire);
      final envelope = ResponsesStreamEvent.fromJson(wire);
      expect(event.rawJson, wire, reason: event.type);
      expect(event.toJson(), {
        ...wire,
        if (wire['response'] case final Map<String, dynamic> response)
          'response': Response.fromJson(response).toJson(),
      }, reason: event.type);
      expect(envelope.event, event);
      expect(envelope.toJson(), wire, reason: event.type);
      expect(
        event,
        isNot(ResponseStreamEvent.fromJson({...wire, 'provider': 1})),
      );
    }
  });

  test('terminal edits only replace the supplied fields', () {
    final wire = {
      'type': 'response.completed',
      'sequence_number': 1,
      'provider': true,
      'agent': {'agent_name': 'worker', 'future': true},
      'response': {
        'id': 'r',
        'object': 'response',
        'created_at': 1,
        'output': <Object>[],
        'status': 'completed',
      },
    };
    final envelope = ResponsesStreamEvent.fromJson(wire);
    final event = envelope.event as ResponseCompletedEvent;
    final edited = event.copyWith(sequenceNumber: 2);
    final expected = {...wire, 'sequence_number': 2};
    expect(edited.rawJson, wire);
    expect(edited.toJson(), expected);
    expect(envelope.copyWith(event: edited).toJson(), expected);
    final cleared = edited.copyWith(agent: null);
    expect(
      envelope.copyWith(event: cleared).toJson(),
      expected..remove('agent'),
    );
    expect((event.rawJson['agent'] as Map).clear, throwsUnsupportedError);
  });

  test('concrete decoders serialize their own discriminator', () {
    for (final type in [null, 'future_type']) {
      final wire = {'type': ?type, 'text': 'original', 'other': true};
      final text = OutputTextContent.fromJson(wire);
      expect(text.rawJson, wire);
      expect(text.toJson(), {...wire, 'type': 'output_text'});
      final edited = text.copyWith(text: 'edited');
      expect(OutputContent.fromJson(edited.toJson()), edited);
      final message = MessageOutputItem.fromJson({
        'type': ?type,
        'id': 'message',
        'role': 'assistant',
        'content': [edited.toJson()],
      });
      expect(OutputItem.fromJson(message.toJson()), message);
      final event = OutputItemDoneEvent.fromJson({
        'type': ?type,
        'output_index': 0,
        'item': message.toJson(),
      });
      expect(ResponseStreamEvent.fromJson(event.toJson()), event);
    }
  });

  test('future callers cannot mask malformed custom tool output', () {
    const wire = {
      'type': 'custom_tool_call_output',
      'id': 'item',
      'call_id': 'call',
      'caller': {'type': 'future_caller'},
    };
    expect(() => OutputItem.fromJson(wire), throwsFormatException);
    for (final invalid in [
      42,
      [
        {'text': 'missing type'},
      ],
    ]) {
      expect(
        () => OutputItem.fromJson({...wire, 'output': invalid}),
        throwsFormatException,
      );
    }
    final valid = {...wire, 'output': 'result'};
    final parsed = OutputItem.fromJson(valid);
    expect(parsed, isA<UnknownOutputItem>());
    expect(parsed.toJson(), valid);
  });

  test('legacy file paths tolerate partial file ID metadata', () {
    const legacy = {
      'type': 'file_path',
      'file_path': '/example.txt',
      'start_index': 0,
      'end_index': 11,
    };
    for (final extra in [
      {'index': 3},
      {'file_id': 'file'},
    ]) {
      final wire = {...legacy, ...extra};
      final annotation = Annotation.fromJson(wire) as FilePathAnnotation;
      expect(annotation.filePath, '/example.txt');
      expect(annotation.toJson(), wire);
      expect(
        () => Annotation.fromJson({'type': 'file_path', ...extra}),
        throwsFormatException,
      );
    }
  });

  test('mixed returned output keeps its exact wire shape for replay', () {
    final json = {
      'id': 'response',
      'object': 'response',
      'created_at': 7.5,
      'status': 'provider_pending',
      'instructions': [
        {'type': 'input_text', 'text': 'Instruction'},
      ],
      'incomplete_details': {'reason': null, 'extra': true},
      'store': false,
      'billing': {'payer': 'developer'},
      'completed_at': null,
      'tools': [
        {'type': 'future_tool'},
      ],
      'usage': {
        'input_tokens': 2,
        'output_tokens': 1,
        'total_tokens': 3,
        'output_tokens_details': {'reasoning_tokens': 1, 'future': false},
      },
      'output': [
        {
          'type': 'message',
          'id': 'message',
          'role': 'assistant',
          'status': 'provider_item_status',
          'phase': 'provider_phase',
          'content': [
            {
              'type': 'output_text',
              'text': 'hello',
              'annotations': [
                {'type': 'file_path', 'file_id': 'file', 'index': 3},
                {
                  'type': 'future_annotation',
                  'other': {'flag': false},
                },
              ],
              'logprobs': [
                {
                  'token': 'hello',
                  'logprob': -2,
                  'top_logprobs': [
                    {'token': 'hi', 'logprob': -3, 'provider_field': 0},
                  ],
                },
              ],
            },
            {
              'type': 'future_content',
              'value': [1, null],
            },
          ],
        },
        {
          'type': 'reasoning',
          'id': 'reasoning',
          'content': null,
          'encrypted_content': 'opaque',
          'status': null,
          'summary': [
            {'type': 'summary_text', 'text': 'Summary', 'future': true},
            {
              'type': 'future_summary',
              'value': [1, null],
            },
          ],
        },
        {
          'type': 'function_call',
          'call_id': 'function',
          'name': 'lookup',
          'arguments': '{}',
          'created_by': 'agent',
        },
        {
          'type': 'custom_tool_call',
          'call_id': 'custom',
          'name': 'lookup',
          'input': 'argument',
        },
        {'type': 'file_search_call', 'id': 'search', 'results': null},
        {
          'type': 'code_interpreter_call',
          'id': 'code',
          'container_id': 'container',
          'code': null,
          'outputs': [
            {
              'type': 'future_code_output',
              'metadata': [1, null],
            },
          ],
        },
        {
          'type': 'code_interpreter_call',
          'id': 'null-outputs',
          'outputs': null,
        },
        {
          'type': 'image_generation_call',
          'id': 'image',
          'status': 'completed',
          'result': null,
          'output_format': 'future_format',
        },
        {
          'type': 'future_item',
          'data': [1, null],
        },
      ],
    };

    final response = Response.fromJson(json);
    expect(response.createdAt, 7.5);
    expect(response.copyWith(createdAt: 8.25).toJson()['created_at'], 8.25);
    expect(
      response.copyWith(createdAt: response.createdAt).toJson()['created_at'],
      7.5,
    );
    expect(response.status, ResponseStatus.unknown);
    expect(response.statusValue, 'provider_pending');
    expect(response.instructions, isNull);
    expect(response.incompleteDetails!.reason, isNull);
    expect(response.incompleteDetails!.toJson(), json['incomplete_details']);
    expect(response.functionCalls.single.id, isNull);
    expect(response.output.whereType<CustomToolCallItem>().single.id, isNull);
    expect(response.fileSearchCalls.single.results, isNull);
    expect(
      response.codeInterpreterCalls.first.outputs!.single,
      isA<UnknownCodeInterpreterOutput>(),
    );
    expect(response.codeInterpreterCalls.last.outputs, isNull);
    expect(
      response.imageGenerationCalls.single.outputFormat,
      ImageOutputFormat.unknown,
    );

    final message = response.output.first as MessageOutputItem;
    expect(message.status, ItemStatus.unknown);
    final text = message.content.first as OutputTextContent;
    expect(
      text.annotations!.first,
      isA<FilePathAnnotation>().having((a) => a.fileId, 'fileId', 'file'),
    );
    expect(text.annotations!.last, isA<UnknownAnnotation>());
    expect(
      text.logprobs!.single.topLogprobs!.single.toJson(),
      containsPair('provider_field', 0),
    );
    expect(message.content.last, isA<UnknownOutputContent>());
    final reasoning = response.reasoningItems.single;
    expect(reasoning.summary.last, isA<UnknownReasoningSummaryPart>());
    expect(reasoning.toInput, throwsFormatException);
    final knownSummary = reasoning.copyWith(summary: [reasoning.summary.first]);
    expect(knownSummary.toInput().toJson(), {
      'type': 'reasoning',
      'id': 'reasoning',
      'encrypted_content': 'opaque',
      'summary': [
        {'type': 'summary_text', 'text': 'Summary'},
      ],
    });
    expect(response.output.last, isA<UnknownOutputItem>());

    expect(response.rawJson, json);
    expect(response.toJson(), json);
    final replay = ResponseInput.fromOutputItems(
      response.output.map((item) => item.toJson()).toList(),
    );
    expect(replay.toJson(), json['output']);
    final same = Response.fromJson(response.toJson());
    expect(same, response);
    expect(same.hashCode, response.hashCode);
    (json['output']! as List).clear();
    expect(response.rawJson['output'], hasLength(9));
    expect(response.output.clear, throwsUnsupportedError);
    expect(message.content.clear, throwsUnsupportedError);
    expect(text.annotations!.last.rawJson.clear, throwsUnsupportedError);
  });

  test('child ownership follows explicit replacements and reordering', () {
    final response = Response.fromJson(const {
      'id': 'response',
      'object': 'response',
      'created_at': 1,
      'status': 'future',
      'output': [
        {
          'type': 'message',
          'id': 'item',
          'role': 'assistant',
          'future_item': true,
          'content': [
            {'type': 'output_text', 'text': 'first', 'future': 1},
            {
              'type': 'output_text',
              'text': 'second',
              'future': 2,
              'annotations': null,
            },
          ],
        },
      ],
    });
    final item = response.output.single as MessageOutputItem;
    final second = item.content.last as OutputTextContent;
    final edited = response.copyWith(
      output: [
        item.copyWith(
          content: [
            second.copyWith(text: 'edited', annotations: null),
            const OutputTextContent(text: 'replacement'),
          ],
        ),
      ],
    );
    final wireItem = (edited.toJson()['output'] as List).single as Map;
    expect(wireItem['future_item'], true);
    expect(wireItem['content'], [
      {'type': 'output_text', 'text': 'edited', 'future': 2},
      {'type': 'output_text', 'text': 'replacement'},
    ]);
    expect(edited.rawJson, response.rawJson);
    expect(edited.statusValue, 'future');
    expect(
      edited.copyWith(status: ResponseStatus.unknown).statusValue,
      'unknown',
    );
    expect(edited.copyWith(output: const []).toJson()['output'], isEmpty);
  });

  test(
    'opaque nested variants preserve the item and keep known validation',
    () {
      const wire = {
        'type': 'computer_call',
        'id': 'computer',
        'call_id': 'call',
        'actions': [
          {'type': 'future_action', 'metadata': true},
        ],
      };
      final opaque = OutputItem.fromJson(wire);
      expect(opaque, isA<UnknownOutputItem>());
      expect(opaque.toJson(), wire);
      expect(
        () => OutputItem.fromJson({...wire, 'call_id': null}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => OutputItem.fromJson({
          ...wire,
          'actions': [
            ...(wire['actions']! as List),
            {'type': 'click', 'x': 'malformed', 'y': 0},
          ],
        }),
        throwsA(anyOf(isA<TypeError>(), isA<FormatException>())),
      );
      expect(() => OutputItem.fromJson({'type': null}), throwsFormatException);
      expect(() => Annotation.fromJson({'type': 0}), throwsFormatException);
      expect(() => OutputContent.fromJson({'type': ''}), throwsFormatException);
      expect(
        () => OutputItem.fromJson({
          'type': 'custom_tool_call',
          'name': 'tool',
          'input': '',
        }),
        throwsFormatException,
      );
    },
  );

  test('terminal events finish accumulation independently of status', () {
    final response = {
      'id': 'response',
      'object': 'response',
      'created_at': 1,
      'output': <Object>[],
      'usage': {'input_tokens': 1, 'output_tokens': 0, 'total_tokens': 1},
    };
    for (final (kind, status) in [
      ('completed', 'completed'),
      ('failed', 'failed'),
      ('incomplete', null),
      ('cancelled', 'future_cancelled'),
    ]) {
      final event = ResponseStreamEvent.fromJson({
        'type': 'response.$kind',
        'response': {...response, 'status': ?status},
      });
      final accumulator = ResponseStreamAccumulator()..add(event);
      expect(event.isFinal, isTrue);
      expect(event.finalResponse!.statusValue, status);
      expect(accumulator.isComplete, isTrue);
      expect(accumulator.isSuccessful, kind == 'completed');
      expect(accumulator.isFailed, kind == 'failed');
      expect(accumulator.usage?.totalTokens, 1);
      expect(accumulator.statusValue, status);
      accumulator.reset();
      expect(accumulator.isComplete, isFalse);
    }
    final nullStatus = Response.fromJson({...response, 'status': null});
    expect(nullStatus.toJson(), containsPair('status', null));
  });

  test('response wire data travels with the model across isolates', () async {
    const json = {
      'id': 'response',
      'object': 'response',
      'created_at': 1,
      'status': 'future',
      'output': [
        {
          'type': 'future_item',
          'payload': [null],
        },
      ],
    };
    final response = await Isolate.run(() => Response.fromJson(json));
    expect(response.rawJson, json);
    expect(response.statusValue, 'future');
    expect(response.output.single.rawJson, {
      'type': 'future_item',
      'payload': [null],
    });
  }, testOn: 'vm');

  test('unknown events own their payload and respect edits', () {
    final wire = {
      'type': 'response.future',
      'sequence_number': 1,
      'metadata': {
        'items': [null],
      },
    };
    final event = ResponseStreamEvent.fromJson(wire) as UnknownEvent;
    (wire['metadata']! as Map).clear();
    expect(event.toJson()['metadata'], {
      'items': [null],
    });
    final updated = event.copyWith(
      type: 'response.future_v2',
      sequenceNumber: null,
    );
    expect(updated.toJson(), {
      'type': 'response.future_v2',
      'metadata': {
        'items': [null],
      },
    });
  });
}
