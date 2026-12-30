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
}
