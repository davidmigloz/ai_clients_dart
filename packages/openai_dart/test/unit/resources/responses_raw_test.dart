import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object> _body = {
  'model': 'compatible',
  'input': 'déjà',
  'vendor': {'flag': null},
};
const Map<String, Object> _message = {
  'type': 'message',
  'role': 'assistant',
  'content': [
    {'type': 'output_text', 'text': '你好'},
  ],
};
const Map<String, Object> _response = {
  'id': 'r',
  'output': [_message],
  'metadata': {'cost': 5},
  'service_tier': false,
};
const _request = CreateResponseRequest(
  model: 'compatible',
  input: ResponseInput.text('déjà'),
);

OpenAIClient _client(
  http.Client transport, {
  Duration timeout = const Duration(seconds: 10),
}) {
  final client = OpenAIClient(
    config: OpenAIConfig(
      authProvider: const ApiKeyProvider('test'),
      retryPolicy: const RetryPolicy(maxRetries: 0),
      timeout: timeout,
      baseUrl: 'https://host.invalid/custom/v1',
    ),
    httpClient: transport,
  );
  addTearDown(() {
    client.close();
    transport.close();
  });
  return client;
}

void main() {
  test('only an exact completion record terminates raw responses', () async {
    for (final suffix in [
      ' ',
      '\t',
      '\ndata:',
      '\ndata: {"private":true}',
      '\ndata: [DONE]',
    ]) {
      for (final boundary in ['', '\n\n']) {
        final api = _client(
          MockClient(
            (_) async => http.Response('data: [DONE]$suffix$boundary', 200),
          ),
        ).responses;
        await expectLater(
          api.createStreamRaw(_body).toList(),
          throwsA(
            isA<FormatException>().having(
              (e) => e.toString(),
              'message',
              isNot(contains('private')),
            ),
          ),
        );
      }
    }
  });

  test(
    'raw responses ignore event-only blocks but reject empty data',
    () async {
      for (final field in ['data:', 'data', 'data:  ']) {
        final api = _client(
          MockClient(
            (_) async => http.Response(
              'event: error\n\ndata: {"type":"ok"}\n\n$field',
              200,
            ),
          ),
        ).responses;
        await expectLater(
          api.createStreamRaw(_body),
          emitsInOrder([
            {'type': 'ok'},
            emitsError(isA<FormatException>()),
          ]),
        );
      }
    },
  );

  test(
    'typed HTTP and SSE keep missing fields absent through replay and edits',
    () async {
      final client = _client(
        MockClient((request) async {
          final stream = (jsonDecode(request.body) as Map)['stream'] == true;
          final data = stream
              ? 'data: ${jsonEncode({'type': 'response.completed', 'response': _response})}\n\n'
              : jsonEncode(_response);
          return http.Response.bytes(utf8.encode(data), 200);
        }),
      );
      final event = await client.responses.createStream(_request).single;
      for (final response in [
        await client.responses.create(_request),
        event.finalResponse!,
      ]) {
        expect(response.outputText, '你好');
        expect(response.object, 'response');
        expect(response.createdAt, isNull);
        expect(response.metadata, isNull);
        expect(response.serviceTier, isNull);
        expect(response.toJson(), _response);
        final message = response.output.single as MessageOutputItem;
        expect(message.id, isNull);
        expect(ResponseInput.fromOutputItems([message.toJson()]).toJson(), [
          _message,
        ]);
        final edited = response.copyWith(
          createdAt: 12,
          output: [message.copyWith(id: 'm')],
        );
        expect(edited.toJson()['created_at'], 12);
        expect(edited.output.single.toJson()['id'], 'm');
        expect(
          edited.copyWith(createdAt: null).toJson(),
          isNot(contains('created_at')),
        );
        expect(
          (edited.output.single as MessageOutputItem)
              .copyWith(id: null)
              .toJson(),
          _message,
        );
        expect(response.rawJson, _response);
      }
    },
  );

  test('absent, null and malformed typed fields stay distinct', () {
    final wire = {
      'id': 'r',
      'created_at': null,
      'output': [
        {..._message, 'id': null},
      ],
    };
    expect(Response.fromJson(wire).toJson(), wire);
    for (final bad in <Map<String, dynamic>>[
      {'object': 'response'},
      {'id': 'r', 'created_at': double.infinity},
      {'id': 'r', 'output': false},
      {
        'id': 'r',
        'output': [false],
      },
      {
        'id': 'r',
        'output': [
          {..._message, 'id': 42},
        ],
      },
    ]) {
      expect(() => Response.fromJson(bad), throwsFormatException);
    }
  });

  test('incompatible optional metadata remains available in rawJson', () {
    const wire = {'id': 'r', 'created_at': 'yesterday', 'safety_identifier': 5};
    final response = Response.fromJson(wire);
    expect(response.createdAt, isNull);
    expect(response.safetyIdentifier, isNull);
    expect(response.rawJson, wire);
    expect(response.copyWith(status: ResponseStatus.completed).toJson(), {
      ...wire,
      'status': 'completed',
    });
  });

  test('HTTP failures stay API errors in both raw paths', () async {
    final api = _client(
      MockClient(
        (_) async => http.Response('{"error":{"message":"bad request"}}', 400),
      ),
    ).responses;
    await expectLater(
      api.createRaw(_body),
      throwsA(isA<BadRequestException>()),
    );
    await expectLater(
      api.createStreamRaw(_body).toList(),
      throwsA(isA<BadRequestException>()),
    );
  });

  for (final stream in [false, true]) {
    test(
      'deadline cancels a stalled ${stream ? "SSE error" : "buffered"} body',
      () async {
        final cancelled = Completer<void>();
        final controller = StreamController<List<int>>(
          onCancel: cancelled.complete,
        );
        addTearDown(controller.close);
        final transport = _Transport(
          (_) async =>
              http.StreamedResponse(controller.stream, stream ? 400 : 200),
        );
        final api = _client(
          transport,
          timeout: const Duration(milliseconds: 100),
        ).responses;
        await expectLater(
          stream ? api.createStreamRaw(_body).toList() : api.createRaw(_body),
          throwsA(isA<RequestTimeoutException>()),
        );
        await cancelled.future.timeout(const Duration(seconds: 2));
        expect(transport.closed, isFalse);
      },
    );
  }

  test(
    'raw maps preserve UTF-8, future fields, named events and inline errors',
    () async {
      const raw = {
        'custom': '你好',
        'output': false,
        'nullable': null,
        '_event': 'wire',
      };
      const error = {'type': 'error', 'message': 'failed'};
      final client = _client(
        MockClient((request) async {
          expect(request.url.path, '/custom/v1/responses');
          expect(request.url.queryParameters, {'beta': 'true'});
          expect(request.headers['authorization'], 'Bearer test');
          expect(request.headers['openai-beta'], 'responses_multi_agent=v1');
          final body = jsonDecode(utf8.decode(request.bodyBytes)) as Map;
          final stream = body['stream'] == true;
          expect(body, {..._body, if (stream) 'stream': true});
          final data = stream
              ? 'event: custom\ndata: ${jsonEncode(raw)}\n\ndata: ${jsonEncode(error)}\n\ndata: [DONE]\n\n'
              : jsonEncode(raw);
          return http.Response.bytes(utf8.encode(data), 200);
        }),
      );
      expect(await client.responses.createRaw(_body, beta: true), raw);
      final vendor = <String, Object?>{'flag': null};
      final events = client.responses.createStreamRaw({
        ..._body,
        'vendor': vendor,
      }, beta: true);
      vendor.clear();
      expect(await events.toList(), [raw, error]);
    },
  );

  test(
    'invalid raw data fails without exposing the payload or skipping SSE events',
    () async {
      for (final payload in ['["private"]', 'private']) {
        final client = _client(
          MockClient((request) async {
            final stream = (jsonDecode(request.body) as Map)['stream'] == true;
            return http.Response(
              stream ? 'data: $payload\n\ndata: {}\n\n' : payload,
              200,
            );
          }),
        );
        final failure = throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'message',
            isNot(contains('private')),
          ),
        );
        await expectLater(client.responses.createRaw(_body), failure);
        await expectLater(
          client.responses.createStreamRaw(_body).toList(),
          failure,
        );
      }
    },
  );

  test(
    'raw requests reserve stream and enforce background options before sending',
    () async {
      final client = _client(
        MockClient((_) async => fail('unexpected request')),
      );
      for (final invalid in [
        {'stream': null},
        {
          'background_options': {'completion_window': '2h'},
        },
      ]) {
        await expectLater(
          client.responses.createRaw(invalid),
          throwsArgumentError,
        );
        expect(
          () => client.responses.createStreamRaw(invalid),
          throwsArgumentError,
        );
      }
    },
  );

  for (final raw in [true, false]) {
    for (final stream in [true, false]) {
      for (final cancel in [true, false]) {
        test(
          'raw=$raw stream=$stream caller abort=$cancel cancels the injected request',
          () async {
            final started = Completer<void>();
            final aborted = Completer<void>();
            final transport = _Transport((request) async {
              final signal = (request as http.Abortable).abortTrigger!;
              started.complete();
              await signal;
              aborted.complete();
              throw http.RequestAbortedException(request.url);
            });
            final client = _client(
              transport,
              timeout: const Duration(milliseconds: 100),
            );
            final abort = Completer<void>();
            final trigger = cancel ? abort.future : null;
            final api = client.responses;
            final result = switch ((raw, stream)) {
              (true, true) =>
                api.createStreamRaw(_body, abortTrigger: trigger).toList(),
              (true, false) => api.createRaw(_body, abortTrigger: trigger),
              (false, true) =>
                api.createStream(_request, abortTrigger: trigger).toList(),
              (false, false) => api.create(_request, abortTrigger: trigger),
            };
            final check = expectLater(
              result,
              cancel
                  ? throwsA(isA<AbortedException>())
                  : throwsA(isA<RequestTimeoutException>()),
            );
            await started.future;
            if (cancel) abort.complete();
            await check;
            await aborted.future.timeout(const Duration(seconds: 2));
            expect(transport.closed, isFalse);
          },
        );
      }
    }
  }

  test(
    'raw SSE times out waiting for the first byte after successful headers',
    () async {
      final cancelled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: cancelled.complete);
      final client = _client(
        _Transport((_) async => http.StreamedResponse(body.stream, 200)),
        timeout: const Duration(milliseconds: 40),
      );
      await expectLater(
        client.responses.createStreamRaw(_body).single,
        throwsA(isA<RequestTimeoutException>()),
      );
      await cancelled.future.timeout(const Duration(seconds: 2));
    },
  );
}

class _Transport extends http.BaseClient {
  _Transport(this._send);
  final Future<http.StreamedResponse> Function(http.BaseRequest) _send;
  bool closed = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _send(request);
  @override
  void close() => closed = true;
}
