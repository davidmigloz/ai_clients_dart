import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('malformed response field errors hide the rejected value', () {
    const payload = 'sensitive fixture index';
    expect(
      () => ResponseStreamEvent.fromJson({
        'type': 'response.output_text.delta',
        'delta': 'hello',
        'output_index': payload,
        'content_index': 0,
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.toString(),
          'diagnostic',
          isNot(contains(payload)),
        ),
      ),
    );
  });

  test(
    'diagnostics redact sensitive text and tool deltas, preserving wire data',
    () {
      const payload = 'sensitive fixture payload';
      for (final (type, key) in [
        ('response.output_text.delta', 'delta'),
        ('response.output_text.done', 'text'),
        ('response.refusal.delta', 'delta'),
        ('response.refusal.done', 'refusal'),
        ('response.reasoning_text.delta', 'delta'),
        ('response.reasoning_summary_text.delta', 'delta'),
        ('response.function_call_arguments.delta', 'delta'),
        ('response.audio.transcript.delta', 'delta'),
        ('response.code_interpreter_call_code.delta', 'delta'),
        ('response.mcp_call_arguments.delta', 'delta'),
        ('response.custom_tool_call_input.delta', 'delta'),
      ]) {
        final event = ResponseStreamEvent.fromJson({
          'type': type,
          key: payload,
          'item_id': 'item',
          'output_index': 0,
          'content_index': 0,
          'summary_index': 0,
          'sequence_number': 1,
        });
        expect(event, isNot(isA<UnknownEvent>()), reason: type);
        expect(event.toString(), isNot(contains(payload)), reason: type);
        expect(event.toJson()[key], payload, reason: type);
      }
    },
  );
}
