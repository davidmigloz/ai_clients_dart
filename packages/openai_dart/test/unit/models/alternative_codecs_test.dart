import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  const point = {'x': 1, 'y': 2};
  for (final wire in [
    {'type': 'click', ...point, 'button': 'left'},
    {'type': 'double_click', 'keys': null, ...point},
    {'type': 'move', ...point},
    {'type': 'scroll', ...point, 'scroll_x': 2, 'scroll_y': -4},
    {
      'type': 'drag',
      'path': [
        point,
        {'x': 3, 'y': 4},
      ],
    },
  ]) {
    test('computer action ${wire['type']}', () {
      for (final json in [
        wire,
        {
          ...wire,
          'keys': ['Shift'],
        },
      ]) {
        expect(ComputerAction.fromJson(json).toJson(), json);
      }
    });
  }

  test('AdditionalToolsItemParam', () {
    const wire = {
      'id': 'at_1',
      'role': 'developer',
      'type': 'additional_tools',
      'tools': [
        {
          'type': 'function',
          'name': 'sum',
          'parameters': <String, dynamic>{},
          'strict': false,
        },
      ],
    };
    expect(AdditionalToolsItemParam.fromJson(wire).toJson(), wire);
    expect(LiveInputAdditionalToolsItemParam.fromJson(wire).toJson(), wire);
    for (final type in ['clock', 'video_read']) {
      expect(
        () => LiveInputAdditionalToolsItemParam.fromJson({
          ...wire,
          'tools': [
            {'type': type, if (type == 'video_read') 'execution': 'client'},
          ],
        }),
        throwsFormatException,
      );
    }
  });

  test(
    'request history rejects creation-only tools but preserves received data',
    () {
      for (final tool in const <ResponseTool>[
        ClockTool(),
        VideoReadTool(execution: VideoExecution.client),
      ]) {
        final tools = [tool];
        final topLevel = CreateResponseRequest(
          model: 'm',
          input: const ResponseInput.text('hello'),
          tools: tools,
        ).toJson();
        expect(topLevel['tools'], [tool.toJson()]);
        final received = AdditionalToolsItemParam.fromJson({
          'type': 'additional_tools',
          'role': 'developer',
          'tools': [tool.toJson()],
        });
        expect(received.toJson()['tools'], [tool.toJson()]);
        for (final item in <Item>[
          received,
          AdditionalToolsItemParam(tools: tools),
          ToolSearchOutputItemParam(tools: tools),
          ToolSearchOutputResourceItem(
            id: 'out',
            callId: 'call',
            execution: ToolSearchExecutionType.client,
            tools: tools,
            status: FunctionCallOutputStatus.completed,
          ),
        ]) {
          final request = CreateResponseRequest(
            model: 'm',
            input: ResponseInput.items([item]),
          );
          expect(request.toJson, throwsFormatException);
          expect(() => LiveInputItem.fromItem(item), throwsFormatException);
        }
      }
    },
  );

  test('top-level and replayed functions carry required nullable keys', () {
    const tool = FunctionTool(name: 'sum');
    const json = {
      'name': 'sum',
      'type': 'function',
      'strict': null,
      'parameters': null,
    };
    expect(tool.toJson(), {'name': 'sum', 'type': 'function'});
    expect(tool.toRequestJson(), json);
    const namespace = NamespaceTool(
      name: 'math',
      description: 'Arithmetic',
      tools: [tool],
    );
    const request = CreateResponseRequest(
      model: 'm',
      input: ResponseInput.text('hello'),
      tools: [tool, namespace],
    );
    expect(request.toJson()['tools'], [
      json,
      {
        'type': 'namespace',
        'name': 'math',
        'description': 'Arithmetic',
        'tools': [
          {'name': 'sum', 'type': 'function'},
        ],
      },
    ]);
    for (final item in const <Item>[
      AdditionalToolsItemParam(tools: [tool]),
      ToolSearchOutputItemParam(tools: [tool]),
    ]) {
      expect(item.toInputJson()['tools'], [json]);
      expect(LiveInputItem.fromItem(item).toJson()['tools'], [json]);
    }
    const local = {'type': 'local_shell'};
    final history = AdditionalToolsItemParam.fromJson(const {
      'type': 'additional_tools',
      'tools': [local],
    });
    expect(history.toInputJson()['tools'], [local]);
    expect(history.toInputJson()['role'], 'developer');
  });

  test('known malformed actions fail during direct and nested decoding', () {
    for (final action in <Map<String, dynamic>>[
      {'type': 'click', ...point, 'button': false},
      {'type': 'double_click', 'x': 1, 'keys': null},
      {'type': 'scroll', 'x': 'private', 'y': 2, 'scroll_x': 0, 'scroll_y': 1},
      {
        'type': 'move',
        ...point,
        'keys': [42],
      },
      {
        'type': 'keypress',
        'keys': ['a', null],
      },
      {'type': 'type', 'text': null},
      {
        'type': 'drag',
        'path': [
          {'x': true},
        ],
      },
      {
        'type': 'drag',
        'path': [
          {'x': 1},
        ],
      },
      {
        'type': 'drag',
        'path': [null],
      },
      {'type': 'drag', 'path': null},
    ]) {
      final call = <String, dynamic>{
        'type': 'computer_call',
        'id': 'c',
        'call_id': 'call',
        'status': 'completed',
        'pending_safety_checks': <dynamic>[],
        'actions': [action],
      };
      final failure = throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'safe context',
          isNot(contains('private')),
        ),
      );
      expect(() => ComputerAction.fromJson(action), failure);
      expect(() => Item.fromJson(call), failure);
      expect(() => OutputItem.fromJson(call), failure);
    }
    expect(
      () => MoveAction.fromJson(const {...point, 'type': null}),
      throwsFormatException,
    );
    final keys = ['ctrl'];
    final move = MoveAction.fromJson({...point, 'keys': keys});
    keys.clear();
    expect(move.keys, ['ctrl']);
    expect(move.keys!.clear, throwsUnsupportedError);
    expect(DoubleClickAction.fromJson(point).toJson(), {
      'type': 'double_click',
      ...point,
      'keys': null,
    });
    expect(
      () => const DragAction(
        path: [
          {'x': 1},
        ],
      ).toJson(),
      throwsFormatException,
    );
  });
  test('additional tools reject malformed input before projection', () {
    for (final patch in <Map<String, dynamic>>[
      {'role': null},
      {'role': 2},
      {'role': 'private'},
      {'tools': null},
      {
        'tools': [null],
      },
      {
        'tools': [
          {'type': 'function', 'name': 42},
        ],
      },
      {'id': false},
      {
        'agent': {'agent_name': null},
      },
    ]) {
      final wire = <String, dynamic>{
        'type': 'additional_tools',
        'role': 'developer',
        'tools': <dynamic>[],
        ...patch,
      };
      expect(
        () => Item.fromJson(wire),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'context',
            allOf(
              contains('AdditionalToolsItemParam.${patch.keys.single}'),
              isNot(contains('private')),
            ),
          ),
        ),
      );
    }
    expect(
      () =>
          AdditionalToolsItemParam.fromJson(const {'type': 'additional_tools'}),
      throwsFormatException,
    );
  });
}
