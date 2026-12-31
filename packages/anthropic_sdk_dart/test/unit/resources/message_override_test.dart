import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _beta = 'server-side-fallback-2026-07-01';

void main() {
  test('fallback resets survive Messages decoding and HTTP delivery', () async {
    final transport = MockHttpClient();
    final client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
    for (final output in <Object?>[
      null,
      {'format': null, 'task_budget': null, 'effort': null},
      {'effort': 'low', 'format': null},
      {'task_budget': null},
      <String, dynamic>{},
    ]) {
      final fallback = {
        'model': 'claude-opus-5',
        'speed': null,
        'thinking': null,
        'output_config': output,
      };
      final wire = {
        'model': 'claude-fable-5-1',
        'messages': [
          {'role': 'user', 'content': 'fixture'},
        ],
        'max_tokens': 100,
        'thinking': {'type': 'adaptive'},
        'speed': 'fast',
        'output_config': {'effort': 'high'},
        'fallbacks': [
          fallback,
          {'model': 'claude-sonnet-5'},
        ],
        'diagnostics': {'previous_message_id': null},
      };
      final decoded = MessageCreateRequest.fromJson(wire);
      transport.queueJsonResponse(MockResponses.message());
      await client.messages.create(decoded.copyWith(), betas: const [_beta]);
      final request = transport.lastRequest! as http.Request;
      expect(request.headers['anthropic-beta'], contains(_beta));
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      for (final key in [
        'fallbacks',
        'diagnostics',
        'thinking',
        'output_config',
        'speed',
      ]) {
        expect(body[key], wire[key], reason: key);
      }
    }
  });

  test('explicit first-turn diagnostics differ from omission', () {
    final first = DiagnosticsParam.fromJson(const {
      'previous_message_id': null,
    });
    expect(first.copyWith().toJson(), {'previous_message_id': null});
    expect(first, isNot(const DiagnosticsParam()));
  });
  test('typed fallback resets are distinct from inheritance', () {
    const inherit = FallbackConfigV2(model: 'm');
    const reset = FallbackConfigV2(
      model: 'm',
      clearThinking: true,
      clearSpeed: true,
      clearOutputConfig: true,
    );
    expect(reset.toJson(), {
      'model': 'm',
      'speed': null,
      'thinking': null,
      'output_config': null,
    });
    expect(inherit.toJson(), {'model': 'm'});
    expect(inherit, isNot(reset));
    expect(reset.copyWith(), reset);
    expect({reset}, contains(FallbackConfigV2.fromJson(reset.toJson())));
    expect(
      reset.copyWith(
        clearThinking: false,
        clearSpeed: false,
        clearOutputConfig: false,
      ),
      inherit,
    );
    const fast = FallbackConfigV2(
      model: 'm',
      speed: Speed.fast,
      clearSpeed: true,
    );
    expect(fast.clearSpeed, isFalse);
    expect(fast.copyWith(clearSpeed: true).toJson(), {
      'model': 'm',
      'speed': null,
    });
    expect(reset.copyWith(speed: Speed.fast).clearSpeed, isFalse);
    expect(fast.copyWith(speed: null), inherit);
    const partial = OutputConfig(
      effort: EffortLevel.high,
      clearFormat: true,
      clearTaskBudget: true,
    );
    const configured = FallbackConfigV2(model: 'm', outputConfig: partial);
    expect(configured.toJson()['output_config'], {
      'effort': 'high',
      'format': null,
      'task_budget': null,
    });
    final clear = partial.copyWith(clearEffort: true);
    expect(clear.toJson(), {
      'effort': null,
      'format': null,
      'task_budget': null,
    });
    expect({clear}, contains(OutputConfig.fromJson(clear.toJson())));
    expect(clear.copyWith(), clear);
    expect(clear.copyWith(effort: EffortLevel.high), partial);
    expect(
      clear.copyWith(
        clearEffort: false,
        clearFormat: false,
        clearTaskBudget: false,
      ),
      const OutputConfig(),
    );
    expect(const OutputConfig(format: null).toJson(), isEmpty);
    expect(const OutputConfig(clearFormat: true), isNot(const OutputConfig()));
  });

  test('first turn, anchored and absent diagnostics retain their intent', () {
    const first = DiagnosticsParam.firstTurn();
    expect(first.toJson(), {'previous_message_id': null});
    expect({first}, contains(DiagnosticsParam.fromJson(first.toJson())));
    final anchored = first.copyWith(previousMessageId: 'msg_1');
    expect(anchored.toJson(), {'previous_message_id': 'msg_1'});
    expect(anchored.copyWith(previousMessageId: null).toJson(), isEmpty);
    expect(const DiagnosticsParam().toJson(), isEmpty);
  });
}
