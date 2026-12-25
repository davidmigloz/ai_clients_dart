import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  final request = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    maxTokens: 128,
    messages: [InputMessage.user('hello')],
  );
  const available = {'type': 'available', 'token': 'private'};
  const other = {'type': 'available_on_other_model', 'token': 'private'};
  const unavailable = {'type': 'unavailable'};
  for (final reason in ['max_tokens', 'server_timeout', 'pause_turn']) {
    test(
      '$reason carries a token through buffered and streamed Messages',
      () async {
        final details = {'type': reason, 'resumption': available};
        final events = MockResponses.streamingEvents();
        events[4] = {
          'type': 'message_delta',
          'delta': {'stop_reason': reason, 'stop_details': details},
          'usage': {'output_tokens': 9},
        };
        final http = MockHttpClient()
          ..queueJsonResponse({
            ...MockResponses.message(stopReason: reason),
            'stop_details': details,
          })
          ..queueStreamingResponse(events);
        final client = AnthropicClient(httpClient: http);
        addTearDown(client.close);
        final buffered = await client.messages.create(request);
        final streamed = await client.messages
            .createStream(request)
            .finalMessage();
        expect(streamed.stopDetails, buffered.stopDetails);
        expect(streamed.stopDetails.hashCode, buffered.stopDetails.hashCode);
        for (final message in [buffered, streamed]) {
          expect(message.stopReason, isNot(StopReason.unknown));
          expect(message.stopReason?.value, reason);
          expect(message.copyWith().toJson()['stop_details'], details);
          expect(message.stopDetails?.resumption?.token, 'private');
          expect(message.stopDetails?.resumption?.otherModelToken, isNull);
          expect(message.toString(), isNot(contains('private')));
          expect(
            message.stopDetails?.resumption.toString(),
            isNot(contains('private')),
          );
        }
        final blocked = StopDetails.fromJson({
          'type': reason,
          'resumption': unavailable,
        });
        expect(blocked.resumption?.token, isNull);
        expect(blocked, isNot(buffered.stopDetails));
        for (final bad in [
          null,
          other,
          {'type': 'available'},
        ]) {
          expect(
            () => StopDetails.fromJson({'type': reason, 'resumption': bad}),
            throwsFormatException,
          );
        }
      },
    );
  }

  test('beta refusal distinguishes other-model tokens and explicit null', () {
    for (final status in [other, unavailable, null]) {
      final wire = {
        'type': 'refusal',
        'category': 'future',
        'explanation': null,
        'resumption': status,
        'fallback_credit_token': null,
        'fallback_has_prefill_claim': null,
        'recommended_model': null,
      };
      final details = StopDetails.fromJson(wire) as RefusalStopDetails;
      expect(details.category, RefusalCategory.unknown);
      expect(details.copyWith().toJson(), wire);
      expect(details.copyWith(category: null).categoryValue, isNull);
      expect(
        details.resumption?.otherModelToken,
        status == other ? 'private' : null,
      );
      expect(details.resumption?.token, isNull);
      expect(details.toString(), isNot(contains('private')));
      expect(
        details.copyWith(resumption: null).toJson(),
        containsPair('resumption', null),
      );
    }
    expect(
      () => StopDetails.fromJson(const {
        'type': 'refusal',
        'resumption': available,
      }),
      throwsFormatException,
    );
    expect(
      RefusalCategory.fromJson('cryptanalysis'),
      RefusalCategory.cryptanalysis,
    );
  });

  test('simple stops serialize without refusal fields', () {
    for (final type in [
      'compaction',
      'end_turn',
      'model_context_window_exceeded',
      'schema_enforcement_failed',
      'stop_sequence',
      'tool_use',
    ]) {
      final wire = {'type': type};
      final details = StopDetails.fromJson(wire) as GenerationStopDetails;
      expect(details.reason.value, type);
      expect(details.toJson(), wire);
    }
    expect(() => StopDetails.fromJson(const {}), throwsFormatException);
    expect(
      () => RefusalStopDetails.fromJson(const {'type': 'tool_use'}),
      throwsFormatException,
    );
  });

  test('future stops are lossless and never imply continuation', () {
    final wire = {
      'type': 'later',
      'resumption': available,
      'more': [1, 2],
    };
    final details = StopDetails.fromJson(wire);
    final copy = StopDetails.fromJson(details.toJson());
    expect(details, isA<UnknownStopDetails>());
    expect(details.toJson(), wire);
    expect(details, copy);
    expect(details.hashCode, copy.hashCode);
    expect(details.resumption, isNull);
    expect(details.toString(), isNot(contains('private')));
  });

  test(
    'schema enforcement failure keeps invalid text without parsing',
    () async {
      final http = MockHttpClient()
        ..queueJsonResponse({
          ...MockResponses.message(
            text: '{',
            stopReason: 'schema_enforcement_failed',
          ),
          'stop_details': null,
        });
      final client = AnthropicClient(httpClient: http);
      addTearDown(client.close);
      final result = await client.messages.parse(
        request,
        output: StructuredOutput<int>(
          schema: {
            'type': 'object',
            'properties': <String, dynamic>{},
            'additionalProperties': false,
          },
          decode: (_) => fail('Unexpected decode'),
        ),
      );
      expect(result.parsedOutput, isNull);
      expect(result.message.stopReason, StopReason.schemaEnforcementFailed);
      expect(result.message.text, '{');
    },
  );

  test('copy cannot turn a refusal into a same-model continuation', () {
    expect(
      () => const RefusalStopDetails().copyWith(
        resumption: StopResumption.fromJson(available),
      ),
      throwsFormatException,
    );
  });

  for (final reason in [
    'schema_enforcement_failed',
    'max_tokens',
    'end_turn',
  ]) {
    test('open strict tool at $reason', () async {
      final events = MockResponses.streamingEvents();
      events[4] = {
        'type': 'message_delta',
        'delta': {'stop_reason': reason, 'stop_details': null},
        'usage': {'output_tokens': 9},
      };
      events.insertAll(4, [
        {
          'type': 'content_block_start',
          'index': 1,
          'content_block': {
            'type': 'tool_use',
            'id': 'toolu_x',
            'name': 'weather',
            'input': <String, dynamic>{},
          },
        },
        {
          'type': 'content_block_delta',
          'index': 1,
          'delta': {'type': 'input_json_delta', 'partial_json': '{"city":'},
        },
      ]);
      final http = MockHttpClient()
        ..queueStreamingResponse(events)
        ..queueStreamingResponse(events);
      final client = AnthropicClient(httpClient: http);
      addTearDown(client.close);
      final result = client.messages
          .parseStream(
            request,
            output: StructuredOutput<int>(
              schema: {
                'type': 'object',
                'properties': <String, dynamic>{},
                'additionalProperties': false,
              },
              decode: (_) => fail('Unexpected decode'),
            ),
          )
          .finalParsedMessage();
      if (reason == 'end_turn') {
        await expectLater(result, throwsStateError);
        return;
      }
      final parsed = await result;
      expect(parsed.parsedOutput, isNull);
      expect(parsed.message.stopReasonValue, reason);
      expect(parsed.message.content.single, isA<TextBlock>());
      if (reason == 'schema_enforcement_failed') {
        final thread = client.messages.createThread(request);
        await thread.stream().drain<void>();
        expect(thread.previousMessageId, isNull);
        expect(
          thread.messages.where((m) => m.role == MessageRole.assistant),
          isEmpty,
        );
      }
    });
  }
}
