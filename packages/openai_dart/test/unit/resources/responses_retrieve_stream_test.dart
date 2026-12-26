import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const _data =
    'event: response.output_text.delta\ndata: {"type":"response.output_text.delta","sequence_number":1,"delta":"雪","item_id":"msg_1","logprobs":[],"output_index":0,"content_index":0,"future":true}\n\ndata: [DONE]\n\n';

OpenAIClient _client(http.Client transport, {AuthProvider? provider}) {
  final client = OpenAIClient(
    config: OpenAIConfig(
      baseUrl: 'https://example.invalid/proxy/v1?tenant=demo',
      authProvider: provider ?? const ApiKeyProvider('key'),
    ),
    httpClient: transport,
  );
  addTearDown(client.close);
  return client;
}

class _Auth implements AuthProvider {
  @override
  Map<String, String> getHeaders() => {
    'OpenAI-Beta': 'unrelated',
    'Content-Type': 'text/plain; charset=iso-8859-1',
    'aCCept': 'text/plain',
  };
}

void main() {
  test(
    'Buffered and streamed beta reads protect headers and URL credentials',
    () async {
      final previous = hierarchicalLoggingEnabled;
      hierarchicalLoggingEnabled = true;
      addTearDown(() => hierarchicalLoggingEnabled = previous);
      final log = <String>[];
      final client = OpenAIClient(
        config: OpenAIConfig(
          baseUrl:
              'https://example.invalid/v1?key=test-key&access_token=test-token',
          logLevel: Level.FINE,
          authProvider: _Auth(),
        ),
        httpClient: MockClient((r) async {
          expect(r.url.queryParameters['key'], 'test-key');
          expect(r.url.queryParameters['beta'], 'true');
          expect(r.headers['openai-beta'], 'responses_multi_agent=v1');
          if (r.url.queryParameters['stream'] == 'true') {
            expect(r.headers['accept'], 'text/event-stream');
            expect(r.headers.containsKey('content-type'), isFalse);
            return http.Response.bytes(utf8.encode(_data), 200);
          }
          expect(r.headers['accept'], 'application/json');
          expect(r.headers['content-type'], 'application/json');
          return http.Response(
            '{"id":"resp","object":"response","created_at":1,"status":"completed","model":"test","output":[]}',
            200,
          );
        }),
      );
      addTearDown(client.close);
      final sub = client.logger!.onRecord.listen((r) => log.add(r.message));
      addTearDown(sub.cancel);
      await client.responses.retrieve('resp', beta: true);
      await client.responses.retrieveStream('resp', beta: true).single;
      expect(log.join(), contains('Streaming GET'));
      expect(log.join(), contains('→ GET'));
      expect(log.join(), isNot(contains('test-key')));
      expect(log.join(), isNot(contains('test-token')));
    },
  );
  for (final beta in [false, true]) {
    test(
      'Resume after zero with repeated include, subscriber cancellation and beta=$beta',
      () async {
        var sent = 0;
        final client = _client(
          MockClient((request) async {
            sent++;
            expect(request.method, 'GET');
            expect(request.url.pathSegments, [
              'proxy',
              'v1',
              'responses',
              'r/?%',
            ]);
            expect(request.bodyBytes, isEmpty);
            expect(request.headers.containsKey('content-type'), isFalse);
            expect(request.headers['accept'], 'text/event-stream');
            expect(
              request.headers['openai-beta'],
              beta ? 'responses_multi_agent=v1' : null,
            );
            expect(request.headers['authorization'], 'Bearer key');
            expect(request.url.queryParametersAll, {
              'tenant': ['demo'],
              'stream': ['true'],
              'starting_after': ['0'],
              'include_obfuscation': ['false'],
              'include[]': [
                'file_search_call.results',
                'reasoning.encrypted_content',
              ],
              if (beta) 'beta': ['true'],
            });
            return http.Response.bytes(
              utf8.encode(_data),
              200,
              headers: {'content-type': 'text/event-stream'},
            );
          }),
        );
        final events = client.responses.retrieveStream(
          'r/?%',
          startingAfter: 0,
          includeObfuscation: false,
          include: const [
            Include.fileSearchResults,
            Include.reasoningEncryptedContent,
          ],
          beta: beta,
        );
        expect(sent, 0);
        final event = await events.single as OutputTextDeltaEvent;
        expect(event.delta, '雪');
        expect(event.sequenceNumber, 1);
        expect(event.toJson()['future'], isTrue);
        expect(sent, 1);
      },
    );
  }
  test(
    'GET streams enforce the event media type after additional headers',
    () async {
      final client = _client(
        MockClient((r) async {
          expect(r.headers['accept'], 'text/event-stream');
          expect(r.headers.containsKey('content-type'), isFalse);
          return http.Response.bytes(utf8.encode(_data), 200);
        }),
      );
      final event = await client.responses
          .streamSseEventsForRequest(
            request: http.Request(
              'GET',
              Uri.parse('https://example.invalid/v1/responses/resp'),
            ),
            additionalHeaders: const {
              'ACCEPT': 'application/json',
              'content-type': 'text/plain',
            },
          )
          .single;
      expect(event['item_id'], 'msg_1');
    },
  );
  for (final bodyFailure in [false, true]) {
    test(
      'Query credentials stay out of failed transports, body=$bodyFailure',
      () async {
        final previous = hierarchicalLoggingEnabled;
        hierarchicalLoggingEnabled = true;
        addTearDown(() => hierarchicalLoggingEnabled = previous);
        final log = <String>[];
        final client = OpenAIClient(
          config: const OpenAIConfig(
            baseUrl:
                'https://example.invalid/v1?key=test-key&access_token=test-token',
            logLevel: Level.FINE,
            retryPolicy: RetryPolicy(maxRetries: 0),
            authProvider: ApiKeyProvider('key'),
          ),
          httpClient: MockClient.streaming((r, body) async {
            final error = http.ClientException('Cannot read ${r.url}', r.url);
            if (!bodyFailure) throw error;
            return http.StreamedResponse(Stream<List<int>>.error(error), 200);
          }),
        );
        addTearDown(client.close);
        final sub = client.logger!.onRecord.listen((r) => log.add(r.message));
        addTearDown(sub.cancel);
        final redacted = allOf(
          isNot(contains('test-key')),
          isNot(contains('test-token')),
        );
        final safeFailure = throwsA(
          isA<http.ClientException>().having(
            (e) => e.toString(),
            'diagnostic',
            redacted,
          ),
        );
        for (final id in ['resp', 'agents']) {
          for (final beta in [true, false]) {
            await expectLater(
              client.responses.retrieve(id, beta: beta),
              safeFailure,
            );
            await expectLater(
              client.responses.retrieveStream(id, beta: beta).single,
              safeFailure,
            );
          }
        }
        expect(log.join(), redacted);
      },
    );
  }
  test('Omitted options, transport errors and pre-cancelled reads', () async {
    var sent = 0;
    final client = _client(
      MockClient((r) async {
        sent++;
        expect(r.url.queryParameters, {'tenant': 'demo', 'stream': 'true'});
        return http.Response(
          '{"error":{"message":"expired"}}',
          404,
          headers: {'X-Request-Id': 'request'},
        );
      }),
    );
    await expectLater(
      client.responses.retrieveStream('id').drain<void>(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'status', 404)
            .having((e) => e.requestId, 'request ID', 'request'),
      ),
    );
    await expectLater(
      client.responses
          .retrieveStream('id', abortTrigger: Future<void>.value())
          .drain<void>(),
      throwsA(isA<AbortedException>()),
    );
    expect(sent, 1);
    expect(() => client.responses.retrieveStream('..'), throwsFormatException);
  });
  test('Cancelling a resumed read releases the underlying response', () async {
    final stopped = Completer<void>();
    final stream = StreamController<List<int>>(onCancel: stopped.complete);
    addTearDown(stream.close);
    final client = _client(
      MockClient.streaming((r, body) async {
        stream.add(utf8.encode(_data.split('data: [DONE]').first));
        return http.StreamedResponse(stream.stream, 200);
      }),
    );
    await client.responses.retrieveStream('id').first;
    await stopped.future.timeout(const Duration(seconds: 3));
  });
  test(
    'Private vector requests override conflicting auth headers before encoding',
    () async {
      final client = _client(
        MockClient((r) async {
          expect(r.headers['openai-beta'], 'assistants=v2');
          expect(r.headers['content-type'], 'application/json');
          expect(r.headers['accept'], 'application/json');
          expect(jsonDecode(utf8.decode(r.bodyBytes)), {'query': '雪'});
          return http.Response(
            '{"object":"vector_store.search_results.page","search_query":["example"],"has_more":false,"next_page":null,"data":[]}',
            200,
          );
        }),
        provider: _Auth(),
      );
      await client.vectorStores.search(
        's',
        VectorStoreSearchRequest(query: '雪'),
      );
    },
  );
}
