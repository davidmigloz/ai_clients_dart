import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'legacy messages retain required nullable content without leaking server fields',
    () {
      final input = {
        'role': 'function',
        'name': 'weather',
        'content': 'rain',
        'vendor': {
          'x': [1],
        },
      };
      final result = ChatMessage.fromJson(input) as LegacyFunctionMessage;
      expect(result.copyWith().toResponseJson(), input);
      expect(result.copyWith(content: null).toJson(), {
        'role': 'function',
        'name': 'weather',
        'content': null,
      });
      expect(
        (result.additionalProperties['vendor'] as Map).clear,
        throwsUnsupportedError,
      );
      expect(
        () => LegacyFunctionMessage.fromJson({...input, 'role': null}),
        throwsFormatException,
      );
      expect(
        () => LegacyFunctionMessage.fromJson({...input}..remove('content')),
        throwsFormatException,
      );
    },
  );
  test(
    'typed request projections separate provider details from replayed content',
    () {
      final vendor = {'mode': 'explicit', 'ttl': '48h'};
      final data = {
        'type': 'input_file',
        'file_id': 'f',
        'file_url': null,
        'detail': 'future',
        'filename': 42,
        'extra': [1],
        'prompt_cache_breakpoint': vendor,
      };
      final file = InputContent.fromJson(data) as InputFileContent;
      expect(file.detail, FileInputDetail.unknown);
      expect(file.filename, isNull);
      expect(file.copyWith().toResponseJson(), data);
      expect(file.toJson(), {'type': 'input_file', 'file_id': 'f'});
      expect(
        file
            .copyWith(filename: 'a', detail: FileInputDetail.high)
            .toResponseJson(),
        {...data, 'filename': 'a', 'detail': 'high'},
      );
      expect((file.rawJson['extra'] as List).clear, throwsUnsupportedError);
      final echoed = OutputContent.fromJson(data) as InputFileOutputContent;
      expect(echoed.toJson(), data);
      expect(echoed.filename, isNull);
      expect(echoed.detail, FileInputDetail.unknown);
      final image = {
        'type': 'input_image',
        'file_id': 'f',
        'detail': 'future',
        'prompt_cache_breakpoint': vendor,
      };
      final part = InputContent.fromJson(image) as InputImageContent;
      expect(part.detail, isNull);
      expect(part.toResponseJson(), image);
      expect(part.toJson(), {'type': 'input_image', 'file_id': 'f'});
      expect(OutputContent.fromJson(image).toJson(), image);
      for (final invalid in [
        {'file_id': 42},
        {'type': null},
        {'type': 'input_image'},
      ]) {
        expect(
          () => InputFileContent.fromJson({...data, ...invalid}),
          throwsFormatException,
        );
        expect(
          () => InputFileOutputContent.fromJson({...data, ...invalid}),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'stored tool results require useful payloads and retain incompatible attribution',
    () {
      for (final type in ['function_call_output', 'custom_tool_call_output']) {
        final record = {
          'type': type,
          'id': 'r',
          'call_id': 'call',
          'output': 'yes',
          'caller': null,
          'created_by': {'agent': 'x'},
          'status': 'future',
          'agent': false,
          'extra': [1],
        };
        final parsed = OutputItem.fromJson(record);
        expect(parsed.toJson(), record);
        expect(parsed, isNot(isA<UnknownOutputItem>()));
        final item = Item.fromResourceJson(record);
        expect(item.toJson(), record);
        expect(item.toInputJson(), {
          'type': type,
          'id': 'r',
          'call_id': 'call',
          'output': 'yes',
        });
        if (item is FunctionCallOutputItem) {
          expect(
            item
                .copyWith(output: const FunctionCallOutputString('new'))
                .toJson(),
            {...record, 'output': 'new'},
          );
        }
        for (final key in ['id', 'output']) {
          expect(
            () => OutputItem.fromJson({...record, key: null}),
            throwsFormatException,
          );
        }
      }
    },
  );
  test(
    'historical tool metadata survives SSE dispatch and mixed output order',
    () {
      final first = {
        'type': 'function_call_output',
        'id': 'r',
        'call_id': null,
        'output': 'ok',
        'status': 'completed',
        'created_by': false,
      };
      final second = {
        'type': 'custom_tool_call_output',
        'id': 'c',
        'call_id': 'x',
        'output': 'ok',
        'caller': null,
      };
      final response = Response.fromJson({
        'id': 'r',
        'object': 'response',
        'output': [first, second],
      });
      expect(response.output.map((i) => i.toJson()), [first, second]);
      for (final item in [first, second]) {
        final event =
            ResponseStreamEvent.fromJson({
                  'type': 'response.output_item.done',
                  'output_index': 0,
                  'sequence_number': 1,
                  'item': item,
                })
                as OutputItemDoneEvent;
        expect(event.item.toJson(), item);
      }
    },
  );
  test('tool wrappers validate the result even when a caller is opaque', () {
    for (final type in ['custom_tool_call_output', 'function_call_output']) {
      final row = {
        'type': type,
        'id': 'a',
        'status': 'completed',
        'call_id': 'b',
        'caller': {'type': 'future'},
        'output': 'yes',
      };
      expect(OutputItem.fromJson(row), isA<UnknownOutputItem>());
      expect(OutputItem.fromJson(row).toJson(), row);
      expect(
        () => OutputItem.fromJson({...row, 'output': false}),
        throwsFormatException,
      );
    }
  });
  test('a subscription choice does not assert a signed delivery contract', () {
    const name = 'agent.fleet.finished';
    expect(WebhookEventType.fromJson(name).toJson(), name);
    final wire = {
      'type': name,
      'id': 'e',
      'data': {
        'future': [1],
      },
    };
    final opaque = WebhookEvent.fromJson(wire) as UnknownWebhookEvent;
    expect(opaque.toJson(), wire);
    expect((opaque.rawJson['data'] as Map).clear, throwsUnsupportedError);
  });
  test('sparse compatible file pages do not invent pagination', () {
    final page = FileList.fromJson(const {
      'object': 'list',
      'data': <Object>[],
    });
    expect(page.copyWith().toJson(), {'object': 'list', 'data': <Object>[]});
    expect(() => page.copyWith(hasMore: true), throwsFormatException);
  });

  test('file and custom tool edits supersede incompatible wire fields', () {
    final file = {
      'type': 'input_file',
      'file_id': 'f',
      'filename': 42,
      'extra': true,
    };
    final content = InputFileOutputContent.fromJson(file);
    expect(content.copyWith(filename: 'n').toJson(), {
      ...file,
      'filename': 'n',
    });
    expect(
      content.copyWith(filename: null).toJson(),
      {...file}..remove('filename'),
    );
    expect(content.toJson(), file);
    final tool = {
      'type': 'custom_tool_call_output',
      'id': 'i',
      'call_id': 'a',
      'output': 'yes',
      'created_by': false,
      'status': 'future',
    };
    final result = CustomToolCallOutputItem.fromJson(tool);
    expect(
      result
          .copyWith(
            createdBy: 'server',
            output: const FunctionCallOutputString('no'),
          )
          .toJson(),
      {...tool, 'created_by': 'server', 'output': 'no'},
    );
    expect(result.toJson(), tool);
  });

  test(
    'optional Chat IDs and metadata distinguish explicit nulls from omission',
    () {
      for (final read in <Object Function(Map<String, dynamic>)>[
        ChatCompletion.fromJson,
        ChatStreamEvent.fromJson,
      ]) {
        final meta = {
          'id': null,
          'created': null,
          'provider': null,
          'metadata': null,
        };
        final row = read(meta);
        final wire = switch (row) {
          ChatCompletion c => c.toJson(),
          ChatStreamEvent e => e.toJson(),
          _ => throw StateError('unexpected'),
        };
        expect(wire, containsPair('id', null));
        expect(wire, containsPair('created', null));
        expect(wire, containsPair('provider', null));
        expect(wire, containsPair('metadata', null));
        expect(() => read({'id': 42}), throwsFormatException);
        expect(() => read({'object': null}), throwsFormatException);
      }
      expect(
        ChatCompletion.fromJson(const {'id': null}).copyWith(id: null).toJson(),
        isNot(contains('id')),
      );
      expect(
        ChatStreamEvent.fromJson(const {
          'created': null,
        }).copyWith(created: 1).toJson()['created'],
        1,
      );
    },
  );
  test('Chat choices keep contextual indices for invalid payloads', () {
    expect(
      () => ChatStreamEvent.fromJson(const {
        'choices': [
          {'delta': null},
          {'delta': false},
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'field',
          contains('choices[1]'),
        ),
      ),
    );
    expect(
      () => ChatCompletion.fromJson(const {
        'choices': [
          {'message': false},
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'field',
          contains('choices[0]'),
        ),
      ),
    );
  });
}
