import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  final base = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    messages: [InputMessage.user('hello')],
    maxTokens: 1024,
  );
  final input = base.copyWith(
    resumption: const Resumption.enabled(token: 'private'),
    serverTimeoutMinutes: 15,
    billingPolicy: const BillingPolicy(billTo: BillTo.userProfile),
  );
  const beta = 'resumption-2026-10-08';
  const billing = 'user-profiles-billing-2026-10-01';
  late AnthropicClient client;
  late MockHttpClient transport;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
  });
  Map<String, dynamic> check(String path, String? flags) {
    final req = transport.lastRequest! as http.Request;
    expect(req.method, 'POST');
    expect(req.url.path, path);
    expect(req.headers['anthropic-beta'], flags);
    return jsonDecode(req.body) as Map<String, dynamic>;
  }

  test(
    'create, count and copy preserve options without leaking the token',
    () async {
      transport
        ..queueJsonResponse(MockResponses.message())
        ..queueJsonResponse({'input_tokens': 7})
        ..queueJsonResponse(MockResponses.message());
      await client.messages.create(
        input,
        userProfileId: 'uprof_x',
        betas: const ['custom', beta],
      );
      final body = check('/v1/messages', 'custom,$beta,$billing');
      expect(
        transport.lastRequest!.headers['anthropic-user-profile-id'],
        'uprof_x',
      );
      expect(body['resumption'], {'type': 'enabled', 'token': 'private'});
      expect(body['server_timeout_minutes'], 15);
      expect(body['billing_policy'], {
        'type': 'billing_policy',
        'bill_to': 'user_profile',
      });
      expect(MessageCreateRequest.fromJson(body), input);
      expect(input.copyWith().hashCode, input.hashCode);
      expect(input.toString(), isNot(contains('private')));
      final count = TokenCountRequest.fromMessageCreateRequest(input);
      await client.messages.countTokens(count);
      expect(
        transport.lastRequest!.headers,
        isNot(contains('anthropic-user-profile-id')),
      );
      final json = check('/v1/messages/count_tokens', '$beta,$billing');
      expect(
        json,
        Map.of(body)
          ..remove('server_timeout_minutes')
          ..remove('max_tokens'),
      );
      expect(TokenCountRequest.fromJson(json), count);
      expect(count.toString(), isNot(contains('private')));
      expect(
        count.copyWith(resumption: null, billingPolicy: null),
        TokenCountRequest.fromMessageCreateRequest(base),
      );
      final cleared = input.copyWith(
        resumption: null,
        billingPolicy: null,
        serverTimeoutMinutes: null,
      );
      expect(cleared, base);
      await client.messages.create(cleared);
      expect(check('/v1/messages', null), base.toJson());
    },
  );
  test('stream titles and timeout compose with caller flags', () async {
    transport.queueStreamingResponse(MockResponses.streamingEvents());
    final stream = base.copyWith(
      thinking: ThinkingConfig.adaptive(display: ThinkingDisplayMode.titles),
      serverTimeoutMinutes: 60,
    );
    await client.messages
        .createStream(stream, betas: const ['custom'])
        .finalMessage();
    expect(
      check('/v1/messages', 'custom,$beta,thinking-display-titles-2026-12-01'),
      {...stream.toJson(), 'stream': true},
    );
    expect(MessageCreateRequest.fromJson(stream.toJson()), stream);
  });
  test('batch combines selectors once, preserving per-item billing', () async {
    transport.queueJsonResponse(MockResponses.messageBatch());
    final batch = MessageBatchCreateRequest(
      requests: [
        BatchRequestItem(customId: 'first', params: base),
        BatchRequestItem(customId: 'second', params: input),
      ],
    );
    await client.messages.batches.create(batch, betas: const ['custom']);
    expect(
      check('/v1/messages/batches', 'custom,$beta,$billing'),
      batch.toJson(),
    );
  });
  test('reject invalid options before dispatch', () async {
    for (final n in [14, 61]) {
      await expectLater(
        client.messages.create(base.copyWith(serverTimeoutMinutes: n)),
        throwsA(isA<ValidationException>()),
      );
    }
    await expectLater(
      client.messages.create(input),
      throwsA(isA<ValidationException>()),
    );
    expect(transport.requests, isEmpty);
    expect(
      () => BillingPolicy.fromJson(const {
        'type': 'billing_policy',
        'bill_to': 'other',
      }),
      throwsFormatException,
    );
    expect(
      () => Resumption.fromJson(const {'type': 'disabled', 'token': 'invalid'}),
      throwsFormatException,
    );
    expect(
      Resumption.fromJson(const {'type': 'disabled'}),
      const Resumption.disabled(),
    );
    expect(
      const BillingPolicy(billTo: BillTo.self).toJson()['bill_to'],
      'self',
    );
  });

  test(
    'redacts continuation tokens in billing errors and stream events',
    () async {
      const error = {
        'type': 'error',
        'error': {
          'type': 'billing_error',
          'message': 'echo private',
          'details': {
            'error_code': 'user_profile_not_billable',
            'echo': 'private',
          },
        },
      };
      transport
        ..queueJsonResponse(error, statusCode: 402)
        ..queueStreamingResponse([error]);
      await expectLater(
        client.messages.create(input, userProfileId: 'uprof_x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 402)
              .having((e) => e.errorCode, 'code', 'user_profile_not_billable')
              .having(
                (e) => '${e.message} ${e.errorDetails}',
                'redaction',
                isNot(contains('private')),
              ),
        ),
      );
      final event = await client.messages
          .createStream(input, userProfileId: 'uprof_x')
          .first;
      expect(event, isA<ErrorEvent>());
      expect(jsonEncode(event.toJson()), isNot(contains('private')));
    },
  );
  test('empty explicit profile overrides mixed case default', () async {
    final custom = AnthropicClient(
      httpClient: transport,
      config: const AnthropicConfig(
        defaultHeaders: {'Anthropic-User-Profile-Id': 'uprof_default'},
      ),
    );
    addTearDown(custom.close);
    await expectLater(
      custom.messages.create(input, userProfileId: ''),
      throwsA(isA<ValidationException>()),
    );
    expect(transport.requests, isEmpty);
  });
}
