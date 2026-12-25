import 'dart:async';
import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  late MockHttpClient transport;
  late AnthropicClient client;
  final request = MessageCreateRequest(
    model: 'claude-sonnet-5-6',
    maxTokens: 256,
    messages: [InputMessage.user('hello')],
  );
  Map<String, dynamic> body(int index) =>
      jsonDecode((transport.requests[index] as http.Request).body)
          as Map<String, dynamic>;
  Map<String, dynamic> details(String token) => {
    'type': 'max_tokens',
    'resumption': {'type': 'available', 'token': token},
  };
  Map<String, dynamic> paused(String token) => {
    ...MockResponses.message(stopReason: 'max_tokens', text: 'start'),
    'stop_details': details(token),
    'container': {'id': 'new', 'expires_at': '2027-01-01T00:00:00Z'},
    'usage': {
      'input_tokens': 7,
      'output_tokens': 8,
      'server_tool_use': {'web_search_requests': 3},
    },
  };
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('mock'),
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
  });
  test(
    'join complete output, selectors, most recent container and model usage',
    () async {
      transport
        ..queueJsonResponse(paused('one'))
        ..queueJsonResponse(paused('two'))
        ..queueJsonResponse(MockResponses.message(text: 'end', id: 'final'));
      final seen = <int>[];
      final result = await client.messages.createResuming(
        request.copyWith(container: ContainerParam.id('old')),
        policy: AutoResume(
          maxResumes: 2,
          resumeIf: (message, taken) {
            seen.add(taken);
            expect(message.content, hasLength(taken + 1));
            return true;
          },
        ),
        betas: ['custom'],
        workspaceId: 'wrk_fixture',
        userProfileId: 'uprof_fixture',
      );
      expect(result.id, 'final');
      expect(result.text, 'startstartend');
      expect(result.container?.id, 'new');
      expect(result.usage.inputTokens, 24);
      expect(result.usage.outputTokens, 36);
      expect(result.usage.serverToolUse?.webSearchRequests, 6);
      expect(
        result.usage.iterations!.map((i) => i.model),
        everyElement(result.model),
      );
      expect(seen, [0, 1]);
      expect(body(0)['resumption'], {'type': 'enabled'});
      expect(body(1)['resumption'], {'type': 'enabled', 'token': 'one'});
      expect(body(2)['resumption'], {'type': 'enabled', 'token': 'two'});
      expect(body(2)['container'], 'new');
      expect(body(2)['messages'], hasLength(2));
      expect((body(2)['messages'] as List).last, {
        'role': 'assistant',
        'content': [
          for (var i = 0; i < 2; i++) {'type': 'text', 'text': 'start'},
        ],
      });
      for (final req in transport.requests) {
        expect(
          req.headers['anthropic-beta'],
          contains('resumption-2026-10-08'),
        );
        expect(req.headers['anthropic-beta'], contains('custom'));
        expect(req.headers['anthropic-user-profile-id'], 'uprof_fixture');
        expect(req.headers['anthropic-workspace-id'], 'wrk_fixture');
      }
    },
  );

  test(
    'charge totals follow last model while iterations retain both',
    () async {
      transport
        ..queueJsonResponse(paused('first'))
        ..queueJsonResponse(MockResponses.message(model: 'other'));
      final result = await client.messages.createResuming(
        request,
        policy: AutoResume(maxResumes: 1),
      );
      expect(result.usage.inputTokens, 10);
      expect(result.usage.iterations!.map((i) => i.model), [
        'claude-sonnet-4-6',
        'other',
      ]);
    },
  );

  test(
    'respect the bound, predicate, explicit opt-out and manual thread',
    () async {
      expect(() => AutoResume(maxResumes: -1), throwsRangeError);
      for (final params in [
        request,
        request.copyWith(resumption: const Resumption.disabled()),
        request.copyWith(thread: const MessageThreadParam.create()),
      ]) {
        transport.queueJsonResponse(paused('one'));
        var checked = false;
        final result = await client.messages.createResuming(
          params,
          policy: AutoResume(
            maxResumes: 2,
            resumeIf: (_, _) {
              checked = true;
              return false;
            },
          ),
        );
        expect(checked, identical(params, request));
        expect(result.stopReason, StopReason.maxTokens);
      }
      expect(body(1)['resumption'], {'type': 'disabled'});
      expect(body(2), isNot(contains('resumption')));
      transport
        ..queueJsonResponse(paused('one'))
        ..queueJsonResponse(paused('two'));
      final last = await client.messages.createResuming(
        request,
        policy: AutoResume(maxResumes: 1),
      );
      expect(last.stopDetails?.resumption?.token, 'two');
      expect(transport.requests, hasLength(5));
    },
  );

  test(
    'caller cannot replace history while a continuation is pending',
    () async {
      final history = [InputMessage.user('A')];
      transport
        ..queueJsonResponse(paused('one'))
        ..queueJsonResponse(MockResponses.message());
      await client.messages.createResuming(
        request.copyWith(messages: history),
        policy: AutoResume(
          maxResumes: 1,
          resumeIf: (_, _) {
            history[0] = InputMessage.user('B');
            return true;
          },
        ),
      );
      expect(
        (body(1)['messages'] as List).first,
        InputMessage.user('A').toJson(),
      );
    },
  );

  test(
    'direct resumable thread detaches settings and exposed history',
    () async {
      final stops = ['original'];
      final thread = client.messages.createThread(
        request.copyWith(
          stopSequences: stops,
          resumption: const Resumption.enabled(),
        ),
      );
      transport
        ..queueJsonResponse({
          ...paused('one'),
          'content': [
            {
              'type': 'tool_use',
              'name': 'sample',
              'id': 'held',
              'input': {'value': 3},
            },
          ],
        })
        ..queueJsonResponse(MockResponses.message());
      final joined = await thread.sendResuming(
        policy: AutoResume(
          maxResumes: 1,
          resumeIf: (_, _) {
            stops[0] = 'changed';
            thread.params.stopSequences![0] = 'changed';
            thread.lastMessage!.toolUseBlocks.single.input['value'] = 77;
            (thread.messages.last.blocks.single as ToolUseInputBlock)
                    .input['value'] =
                88;
            return true;
          },
        ),
      );
      expect(joined.toolUseBlocks.single.input['value'], 3);
      expect(body(1)['stop_sequences'], ['original']);
      expect(
        (thread.messages.last.blocks.first as ToolUseInputBlock).input['value'],
        3,
      );
    },
  );

  test('parse only completed output, omit empty partial messages', () async {
    transport
      ..queueJsonResponse({
        ...paused('one'),
        'content': <Object>[],
        'incomplete_content': [
          {'type': 'incomplete_text', 'text': '{', 'citations': null},
        ],
      })
      ..queueJsonResponse(MockResponses.message(text: '{"ok":true}'));
    final result = await client.messages.parseResuming(
      request,
      policy: AutoResume(maxResumes: 1),
      output: StructuredOutput(
        schema: const {'type': 'object'},
        decode: (value) => value,
      ),
    );
    expect(result.parsedOutput, {'ok': true});
    expect(body(1)['messages'], hasLength(1));
    expect(body(0)['output_config'], body(1)['output_config']);
    expect(result.message.incompleteContent, isNull);
  });

  for (final thread in [false, true]) {
    test(
      'raw event callbacks and a single final replay, thread=$thread',
      () async {
        final first = MockResponses.streamingEvents(text: 'he');
        first[3]['incomplete'] = true;
        first[4]['delta'] = {
          'stop_reason': 'max_tokens',
          'stop_details': details('sse'),
        };
        final last = MockResponses.streamingEvents(text: 'llo')
          ..insert(2, {...first[2], 'replayed': true});
        transport
          ..queueStreamingResponse(first)
          ..queueStreamingResponse(last);
        final received = <MessageStreamEvent>[];
        final policy = AutoResume(maxResumes: 1);
        final result = thread
            ? await client.messages
                  .createThread(
                    request.copyWith(resumption: const Resumption.enabled()),
                  )
                  .sendResuming(policy: policy, onEvent: received.add)
            : await client.messages.createResuming(
                request,
                policy: policy,
                onEvent: received.add,
              );
        expect(result.text, 'hello');
        expect(received.whereType<MessageStopEvent>(), hasLength(2));
        expect(body(1)['resumption'], {'type': 'enabled', 'token': 'sse'});
        expect(body(1)['messages'], hasLength(thread ? 0 : 1));
      },
    );
  }

  test('truncated continuation fails the joined stream', () async {
    final first = MockResponses.streamingEvents();
    first[4]['delta'] = {
      'stop_reason': 'max_tokens',
      'stop_details': details('sse'),
    };
    transport
      ..queueStreamingResponse(first)
      ..queueStreamingResponse(first.take(3).toList());
    await expectLater(
      client.messages.createResuming(
        request,
        policy: AutoResume(maxResumes: 2),
        stream: true,
      ),
      throwsStateError,
    );
    expect(transport.requests, hasLength(2));
  });

  test('abort from the decision callback prevents dispatch', () async {
    transport.queueJsonResponse(paused('one'));
    final abort = Completer<void>();
    await expectLater(
      client.messages.createResuming(
        request,
        abortTrigger: abort.future,
        policy: AutoResume(
          maxResumes: 1,
          resumeIf: (_, _) {
            abort.complete();
            return true;
          },
        ),
      ),
      throwsA(isA<AbortedException>()),
    );
    expect(transport.requests, hasLength(1));
  });

  test('failed continuation exposes the API error', () async {
    transport
      ..queueJsonResponse(paused('one'))
      ..queueJsonResponse({
        'type': 'error',
        'error': {
          'type': 'invalid_request_error',
          'message': 'invalid',
          'details': {'error_code': 'resumption_token_unusable'},
        },
      }, statusCode: 400);
    await expectLater(
      client.messages.createResuming(
        request,
        policy: AutoResume(maxResumes: 2),
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.errorCode,
          'code',
          'resumption_token_unusable',
        ),
      ),
    );
    expect(transport.requests, hasLength(2));
  });
}
