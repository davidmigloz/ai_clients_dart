import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _beta = 'fallback-credit-2026-07-01';
const _token = 'fixture-credit/value';
const _redeemed = {
  'status': {'type': 'redeemed'},
};
const Map<String, dynamic> _denied = {
  'status': {
    'type': 'not_applied',
    'reason': 'variant_fields_present',
    'remove_to_redeem': ['thinking'],
  },
};
const Map<String, dynamic> _future = {
  'status': {
    'type': 'future',
    'nested': [1, 2],
  },
};

List<Map<String, dynamic>> _events({
  Object? start,
  Map<String, dynamic> delta = const {},
}) {
  final events = MockResponses.streamingEvents(text: '{"ok":true}');
  final message = events.first['message'] as Map<String, dynamic>;
  message['usage'] = {
    'input_tokens': 10,
    'output_tokens': 0,
    'fallback_credit': ?start,
  };
  events.firstWhere((e) => e['type'] == 'message_delta')['usage'] = {
    'output_tokens': 5,
    ...delta,
  };
  return events;
}

void main() {
  final retry = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    maxTokens: 256,
    messages: [InputMessage.user('hello')],
    fallbackCreditToken: const FallbackCreditTokenParam.config(
      token: _token,
      mode: FallbackCreditMode.bestEffort,
    ),
  );
  final bare = retry.copyWith(
    fallbackCreditToken: const FallbackCreditTokenParam.token(_token),
  );
  late MockHttpClient transport;
  late AnthropicClient client;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(httpClient: transport);
    addTearDown(client.close);
  });
  Map<String, dynamic> body() =>
      jsonDecode((transport.lastRequest! as http.Request).body)
          as Map<String, dynamic>;

  for (final (label, start, delta, expected) in [
    ('omission', _redeemed, <String, dynamic>{}, _redeemed),
    ('null', _denied, {'fallback_credit': null}, _denied),
    ('replacement', _denied, {'fallback_credit': _redeemed}, _redeemed),
    ('future', null, {'fallback_credit': _future}, _future),
  ]) {
    test(
      'streamed fallback credit matches buffered usage after $label',
      () async {
        transport
          ..queueStreamingResponse(_events(start: start, delta: delta))
          ..queueJsonResponse({
            ...MockResponses.message(),
            'usage': {
              'input_tokens': 10,
              'output_tokens': 5,
              'fallback_credit': expected,
            },
          });
        final message = await client.messages
            .createStream(retry, betas: const [_beta])
            .finalMessage();
        expect(transport.lastRequest!.method, 'POST');
        expect(transport.lastRequest!.url.path, '/v1/messages');
        expect(transport.lastRequest!.headers['anthropic-beta'], _beta);
        expect(body(), {...retry.toJson(), 'stream': true});
        final buffered = await client.messages.createWithResponse(
          retry,
          betas: const [_beta],
        );
        expect(message.usage.toJson()['fallback_credit'], expected);
        expect(message.usage.toString(), isNot(contains('nested')));
        expect(message.usage, buffered.message.usage);
        expect(message.usage.hashCode, buffered.message.usage.hashCode);
      },
    );
  }

  test(
    'non-null updates replace earlier status without mutating snapshots',
    () {
      final acc = MessageStreamAccumulator();
      final events = _events(
        start: _redeemed,
        delta: {'fallback_credit': _denied},
      );
      acc.add(MessageStreamEvent.fromJson(events.first));
      final initial = acc.toMessage();
      for (final event in events.skip(1)) {
        acc.add(MessageStreamEvent.fromJson(event));
      }
      expect(
        initial.usage.fallbackCredit?.status,
        isA<FallbackCreditRedeemed>(),
      );
      expect(acc.toFinalMessage().usage.fallbackCredit?.toJson(), _denied);
      acc.reset();
      for (final event in _events()) {
        acc.add(MessageStreamEvent.fromJson(event));
      }
      expect(acc.usage!.fallbackCredit, isNull);
    },
  );

  test(
    'redemption bypasses automatic continuation in parsed and threaded streams',
    () async {
      transport
        ..queueStreamingResponse(_events(delta: {'fallback_credit': _denied}))
        ..queueStreamingResponse(_events(start: _redeemed));
      final parsed = await client.messages.parseResuming(
        retry,
        policy: AutoResume(maxResumes: 1),
        stream: true,
        betas: const [_beta],
        output: StructuredOutput<bool>(
          schema: {'type': 'object'},
          decode: (data) => (data! as Map)['ok'] as bool,
        ),
      );
      expect(body(), isNot(contains('resumption')));
      expect(transport.lastRequest!.headers['anthropic-beta'], _beta);
      expect(parsed.parsedOutput, isTrue);
      expect(parsed.message.usage.fallbackCredit?.toJson(), _denied);
      final thread = client.messages.createThread(retry, betas: const [_beta]);
      await thread.sendResuming(
        policy: AutoResume(maxResumes: 1),
        stream: true,
      );
      expect(thread.lastMessage!.usage.fallbackCredit?.toJson(), _redeemed);
      expect(thread.params.fallbackCreditToken, isNull);
      expect(body()['thread'], {'type': 'create'});
      expect(transport.requests, hasLength(2));
    },
  );

  for (final (label, conflict) in [
    (
      'enabled resumption',
      retry.copyWith(resumption: const Resumption.enabled()),
    ),
    (
      'server fallback',
      bare.copyWith(fallbacks: const FallbacksParam.defaultMode()),
    ),
    (
      'thread continuation',
      bare.copyWith(thread: const MessageThreadParam.continueFrom('msg_id')),
    ),
  ]) {
    test(
      'reject $label with a credit before buffered or SSE dispatch',
      () async {
        final invalid = throwsA(
          isA<ValidationException>().having(
            (e) => e.fieldErrors,
            'field',
            contains('fallback_credit_token'),
          ),
        );
        await expectLater(client.messages.create(conflict), invalid);
        await expectLater(
          client.messages.createStream(conflict).drain<void>(),
          invalid,
        );
        expect(transport.requests, isEmpty);
      },
    );
  }

  test(
    'explicit opt-out, legacy beta and server fallback without a credit remain usable',
    () async {
      transport
        ..queueJsonResponse(MockResponses.message())
        ..queueJsonResponse(MockResponses.message());
      await client.messages.createResuming(
        bare.copyWith(resumption: const Resumption.disabled()),
        policy: AutoResume(maxResumes: 1),
        betas: const ['fallback-credit-2026-06-01'],
      );
      expect(body()['resumption'], {'type': 'disabled'});
      expect(body()['fallback_credit_token'], _token);
      expect(
        transport.lastRequest!.headers['anthropic-beta'],
        'fallback-credit-2026-06-01,resumption-2026-10-08',
      );
      await client.messages.createResuming(
        retry.copyWith(
          fallbackCreditToken: null,
          fallbacks: const FallbacksParam.defaultMode(),
        ),
        policy: AutoResume(maxResumes: 1),
        betas: const ['server-side-fallback-2026-07-01'],
      );
      expect(body()['resumption'], {'type': 'enabled'});
      expect(body()['fallbacks'], 'default');
    },
  );

  for (final replacement in [false, true]) {
    test(
      'an interrupted thread cannot reuse credit, new input=$replacement',
      () async {
        transport
          ..queueStreamingResponse([_events(start: _redeemed).first])
          ..queueJsonResponse(MockResponses.message());
        final thread = client.messages.createThread(
          retry,
          betas: const [_beta],
        );
        await expectLater(thread.stream().finalMessage(), throwsStateError);
        expect(
          body()['fallback_credit_token'],
          retry.fallbackCreditToken!.toJson(),
        );
        expect(thread.params.fallbackCreditToken, isNull);
        expect(thread.fork().params.fallbackCreditToken, isNull);
        await thread.send(
          messages: [if (replacement) InputMessage.user('replacement')],
        );
        expect(body(), isNot(contains('fallback_credit_token')));
        expect(body()['thread'], {'type': 'create'});
      },
    );
  }

  test(
    'a failed attempt cannot carry thread credit into a later request',
    () async {
      transport
        ..queueErrorResponse(
          statusCode: 400,
          errorType: 'invalid_request_error',
          message: 'invalid token',
        )
        ..queueJsonResponse(MockResponses.message());
      final thread = client.messages.createThread(bare, betas: const [_beta]);
      await expectLater(thread.send(), throwsA(isA<ApiException>()));
      expect(body()['fallback_credit_token'], _token);
      expect(thread.params.fallbackCreditToken, isNull);
      await thread.send();
      expect(body(), isNot(contains('fallback_credit_token')));
    },
  );

  test(
    'a thread sends the original partial assistant retry exactly once',
    () async {
      transport.queueJsonResponse(MockResponses.message());
      final thread = client.messages.createThread(bare, betas: const [_beta])
        ..append([InputMessage.assistant('earlier content')]);
      final lazy = thread.stream();
      expect(thread.params.fallbackCreditToken, bare.fallbackCreditToken);
      expect(lazy, isA<Stream<MessageStreamEvent>>());
      await thread.send();
      expect(body()['fallback_credit_token'], _token);
      expect(
        (body()['messages'] as List).last,
        InputMessage.assistant('earlier content').toJson(),
      );
      expect(thread.params.fallbackCreditToken, isNull);
    },
  );

  for (final retries in [0, 1]) {
    test(
      'logical redemption honors $retries buffered retries after a 429',
      () async {
        final limited = AnthropicClient(
          httpClient: transport,
          config: AnthropicConfig(
            retryPolicy: RetryPolicy(
              maxRetries: retries,
              initialDelay: const Duration(milliseconds: 1),
            ),
          ),
        );
        addTearDown(limited.close);
        transport
          ..queueErrorResponse(
            statusCode: 429,
            errorType: 'rate_limit_error',
            message: 'slow down',
          )
          ..queueJsonResponse(MockResponses.message())
          ..queueJsonResponse(MockResponses.message());
        final thread = limited.messages.createThread(
          bare,
          betas: const [_beta],
        );
        if (retries == 0) {
          await expectLater(thread.send(), throwsA(isA<RateLimitException>()));
        } else {
          await thread.send();
        }
        expect(transport.requests, hasLength(retries + 1));
        for (final attempt in transport.requests.cast<http.Request>()) {
          expect(
            (jsonDecode(attempt.body) as Map)['fallback_credit_token'],
            _token,
          );
        }
        await thread.send(messages: [InputMessage.user('next')]);
        expect(body(), isNot(contains('fallback_credit_token')));
      },
    );
  }

  const error = {
    'type': 'error',
    'error': {
      'type': 'invalid_request_error',
      'message': 'invalid $_token',
      'details': {
        'error_code': 'invalid_request',
        'echo': 'fixture-credit%2Fvalue',
      },
    },
  };
  final safeError = throwsA(
    isA<ApiException>()
        .having((e) => e.statusCode, 'status', 400)
        .having((e) => e.requestId, 'request ID', 'req_safe')
        .having((e) => e.errorCode, 'code', 'invalid_request')
        .having(
          (e) => '${e.message} ${e.errorDetails} ${e.responseMetadata}',
          'diagnostics',
          isNot(contains('fixture-credit')),
        ),
  );
  for (final (name, request) in [('bare', bare), ('object', retry)]) {
    test(
      'redact $name credit echoes in HTTP diagnostics and response IDs',
      () async {
        transport
          ..queueJsonResponse(
            error,
            statusCode: 400,
            headers: {'request-id': 'req_safe'},
          )
          ..queueJsonResponse(
            MockResponses.message(),
            headers: {'request-id': _token, 'apim-request-id': 'req_azure'},
          );
        await expectLater(
          client.messages.create(request, betas: const [_beta]),
          safeError,
        );
        final result = await client.messages.createWithResponse(
          request,
          betas: const [_beta],
        );
        expect(result.requestId, 'req_azure');
        expect(
          body()['fallback_credit_token'],
          request.fallbackCreditToken!.toJson(),
        );
      },
    );

    test('redact $name credit echoes in in-band stream errors', () async {
      transport.queueStreamingResponse([error]);
      final event = await client.messages
          .createStream(request, betas: const [_beta])
          .single;
      expect(event, isA<ErrorEvent>());
      expect(jsonEncode(event.toJson()), isNot(contains('fixture-credit')));
      expect(
        body()['fallback_credit_token'],
        request.fallbackCreditToken!.toJson(),
      );
    });
  }

  test(
    'protect each batch token and leave item acceptance to the server',
    () async {
      transport.queueJsonResponse(
        {
          ...error,
          'error': {
            ...error['error']! as Map<String, dynamic>,
            'message': '$_token second-private resume-private',
          },
        },
        statusCode: 400,
        headers: {'request-id': 'req_safe'},
      );
      final batch = MessageBatchCreateRequest(
        requests: [
          BatchRequestItem(customId: 'one', params: bare),
          BatchRequestItem(
            customId: 'two',
            params: retry.copyWith(
              fallbackCreditToken: const FallbackCreditTokenParam.config(
                token: 'second-private',
              ),
              resumption: const Resumption.enabled(token: 'resume-private'),
            ),
          ),
        ],
      );
      await expectLater(
        client.messages.batches.create(batch, betas: const [_beta]),
        throwsA(
          isA<ApiException>()
              .having((e) => e.requestId, 'ID', 'req_safe')
              .having(
                (e) => e.message,
                'message',
                isNot(anyOf(contains(_token), contains('-private'))),
              ),
        ),
      );
      expect(body(), batch.toJson());
    },
  );

  test(
    'Bedrock invocation protects the adapted request and rejects redemption on count',
    () async {
      final aws = AnthropicBedrockClient(
        region: 'us-west-2',
        skipAuth: true,
        httpClient: transport,
      );
      addTearDown(aws.close);
      transport.queueJsonResponse(
        error,
        statusCode: 400,
        headers: {'request-id': 'req_safe'},
      );
      await expectLater(
        aws.messages.create(retry, betas: const [_beta]),
        safeError,
      );
      expect(
        body()['fallback_credit_token'],
        retry.fallbackCreditToken!.toJson(),
      );
      expect(body()['anthropic_beta'], [_beta]);
      await expectLater(
        aws.countInvokeTokens(retry),
        throwsA(isA<ValidationException>()),
      );
      expect(transport.requests, hasLength(1));
    },
  );
}
