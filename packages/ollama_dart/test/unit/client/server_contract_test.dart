import 'dart:async' hide TimeoutException;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:ollama_dart/src/client/environment_host.dart';
import 'package:test/test.dart';

import '../resources/streaming_cancellation_test.dart'
    show DelayedAuth, PendingTransport, startStream;

class _ThrowingAuth implements AuthProvider {
  const _ThrowingAuth();

  @override
  Future<AuthCredentials> getCredentials() => throw StateError('unavailable');
}

void main() {
  test('public resources and metadata can be named through the barrel', () {
    final client = OllamaClient();
    addTearDown(client.close);
    expect(client.audio, isA<AudioResource>());
    expect(client.balance, isA<BalanceResource>());
    expect(client.blobs, isA<BlobsResource>());
    expect(client.chat, isA<ChatResource>());
    expect(client.completions, isA<CompletionsResource>());
    expect(client.embeddings, isA<EmbeddingsResource>());
    expect(client.models, isA<ModelsResource>());
    expect(client.systemOne, isA<SystemOneResource>());
    expect(client.usage, isA<UsageResource>());
    expect(client.version, isA<VersionResource>());
    expect(client.web, isA<WebResource>());
    const error = ApiException(statusCode: 404, message: 'missing');
    expect(error.requestMetadata, isA<RequestMetadata?>());
    expect(error.responseMetadata, isA<ResponseMetadata?>());
  });

  for (final stream in [false, true]) {
    for (final lateError in [false, true]) {
      test(
        'transport exceptions redact uri and message (stream $stream, body $lateError)',
        () async {
          final transport = PendingTransport();
          addTearDown(transport.dispose);
          final client = OllamaClient(
            httpClient: transport,
            config: const OllamaConfig(
              baseUrl: 'https://user:private@example.org/p?token=private',
            ),
          );
          addTearDown(client.close);
          final sent = transport.sent.stream.first;
          final result = stream
              ? startStream(client, 'chat').toList()
              : client.whoami();
          final pending = await sent;
          final uri = pending.request.url;
          final error = http.ClientException('failure at $uri', uri);
          if (lateError) {
            pending.response.complete(
              http.StreamedResponse(Stream.error(error), 200),
            );
          } else {
            pending.response.completeError(error);
          }
          await expectLater(
            result,
            throwsA(
              isA<http.ClientException>()
                  .having((e) => e.uri!.host, 'host', 'example.org')
                  .having((e) => e.uri!.userInfo, 'user info', isEmpty)
                  .having((e) => e.uri!.hasQuery, 'query', isFalse)
                  .having(
                    (e) => e.toString(),
                    'description',
                    isNot(contains('private')),
                  ),
            ),
          );
        },
      );
    }
  }

  test('synchronous credential failure absorbs later cancellation', () async {
    final client = OllamaClient(
      config: const OllamaConfig(authProvider: _ThrowingAuth()),
    );
    addTearDown(client.close);
    final abort = Completer<void>();
    await expectLater(
      client.whoami(abortTrigger: abort.future),
      throwsStateError,
    );
    abort.complete();
    await Future<void>.delayed(Duration.zero);
  });

  test('failed buffered abort signal cancels pending credentials', () async {
    final auth = DelayedAuth();
    final transport = PendingTransport();
    addTearDown(transport.dispose);
    final client = OllamaClient(
      httpClient: transport,
      config: OllamaConfig(authProvider: auth),
    );
    addTearDown(client.close);
    final abort = Completer<void>();
    final check = expectLater(
      client.whoami(abortTrigger: abort.future),
      throwsA(
        isA<AbortedException>().having(
          (e) => e.reason.toString(),
          'reason',
          isNot(contains('private')),
        ),
      ),
    );
    await auth.started.future;
    abort.completeError(
      http.ClientException('signal', Uri.parse('https://host/?token=private')),
    );
    await check;
    auth.credentials.complete(const NoAuthCredentials());
    await Future<void>.delayed(Duration.zero);
    expect(transport.requests, isEmpty);
  });

  test('closing before the abortable send prevents a later request', () async {
    final transport = PendingTransport();
    addTearDown(transport.dispose);
    final client = OllamaClient(httpClient: transport);
    final result = client.whoami(abortTrigger: Completer<void>().future);
    client.close();
    await expectLater(result, throwsStateError);
    expect(transport.requests, isEmpty);
    expect(transport.closeCount, 0);
  });

  test('safe transport errors retain their identity and message', () async {
    final error = http.ClientException(
      'offline',
      Uri.parse('https://example.org/api/me'),
    );
    final client = OllamaClient(
      httpClient: MockClient((_) async => throw error),
    );
    addTearDown(client.close);
    await expectLater(client.whoami(), throwsA(same(error)));
  });

  test(
    'nested account errors keep string-keyed details and a separate hint',
    () async {
      const hint = 'https://ollama.com/connect?code=private';
      final client = OllamaClient(
        httpClient: MockClient(
          (_) async => http.Response(
            '{"error":{"message":"denied","code":401,"signin_url":"$hint"}}',
            401,
          ),
        ),
      );
      addTearDown(client.close);
      try {
        await client.whoami();
        fail('Expected error');
      } on AuthenticationException catch (error) {
        expect(error.signinUrl, hint);
        final details = error.details.single as Map<String, dynamic>;
        expect(details, {'message': 'denied', 'code': 401});
      }
    },
  );

  test('environment host normalization preserves proxy settings', () {
    for (final entry in {
      ' ': 'http://localhost:11434',
      ' local ': 'http://local:11434',
      'proxy:123/p?a=b&a=c': 'http://proxy:123/p?a=b&a=c',
      ':123': 'http://127.0.0.1:123',
      '0.0.0.0': 'http://127.0.0.1:11434',
      '[::]:123': 'http://[::1]:123',
      '::1': 'http://[::1]:11434',
      'http://[::1]': 'http://[::1]',
      'https://proxy:8443/path?q=1': 'https://proxy:8443/path?q=1',
      'ollama.com': 'https://ollama.com',
      'ollama.com/p': 'https://ollama.com/p',
      'server:65536': 'http://server:11434',
    }.entries) {
      expect(environmentHost(entry.key), entry.value, reason: entry.key);
    }
    for (final host in ['ftp://bad', 'http://user:pass@proxy', 'http://[::']) {
      expect(() => environmentHost(host), throwsFormatException);
    }
  });

  test(
    'empty native POST selects the configured server and protects account data',
    () async {
      const json = {
        'name': 'test',
        'email': 'u@example.org',
        'id': '123',
        'bio': 'Café',
        'firstname': 'A',
        'lastname': 'B',
        'avatarurl': 'https://example.org/a',
      };
      final client = OllamaClient(
        config: const OllamaConfig(baseUrl: 'http://local:11434/prefix?x=1'),
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.toString(),
            'http://local:11434/prefix/api/me?x=1',
          );
          expect(request.headers.containsKey('authorization'), isFalse);
          expect(request.bodyBytes, isEmpty);
          return http.Response.bytes(utf8.encode(jsonEncode(json)), 200);
        }),
      );
      final user = await client.whoami();
      expect(user.toJson(), json);
      expect(user.plan, isNull);
      expect(user.toString(), isNot(contains(user.email)));
      expect(user.copyWith(), user);
      expect(user.copyWith().hashCode, user.hashCode);
      expect(user.copyWith(plan: 'free').copyWith(plan: null), user);
      expect(user.copyWith(bio: null), isNot(user));
      expect(
        user
            .copyWith(firstName: null, lastName: null, avatarUrl: null)
            .toJson()
            .keys,
        unorderedEquals(['id', 'name', 'email', 'bio']),
      );
      client.close();
      await expectLater(client.whoami(), throwsStateError);
    },
  );

  test(
    'legacy web payloads, required nullable lists, and zero max_results',
    () async {
      final client = OllamaClient(
        httpClient: MockClient((wire) async {
          expect(jsonDecode(wire.body), {'query': 'test', 'max_results': 0});
          return http.Response('{"results":null}', 200);
        }),
      );
      addTearDown(client.close);
      final response = await client.web.search(
        request: const WebSearchRequest(query: 'test', maxResults: 0),
      );
      expect(response.toJson(), {'results': null});
      expect(WebSearchResponse.fromJson(const {}), response);
      expect(WebFetchResponse.fromJson(const {}).toJson(), {'links': null});
      expect(WebSearchResult.fromJson(const {}), const WebSearchResult());
    },
  );

  for (final status in [302, 401, 402, 403, 429, 503]) {
    test(
      'HTTP $status diagnostics and redirect policy for account and streams',
      () async {
        final logs = <String>[];
        final previous = Logger.root.level;
        Logger.root.level = Level.ALL;
        final subscription = Logger.root.onRecord.listen(
          (r) => logs.add('${r.message} ${r.error}'),
        );
        addTearDown(() async {
          await subscription.cancel();
          Logger.root.level = previous;
        });
        final transport = PendingTransport();
        addTearDown(transport.dispose);
        final client = OllamaClient(
          httpClient: transport,
          config: const OllamaConfig(
            baseUrl: 'https://proxy/p?token=query-private',
            defaultHeaders: {
              'Authorization': 'Bearer selected-private',
              'X-API-Key': 'header-private',
              'X-Custom': 'custom-private',
              'X-Request-ID': 'id-private',
            },
            redactionList: ['x-custom', 'x-request-id'],
            authProvider: _ThrowingAuth(),
            retryPolicy: RetryPolicy(maxRetries: 0),
          ),
        );
        addTearDown(client.close);
        for (final streaming in [false, true]) {
          final sent = transport.sent.stream.first;
          final result = streaming
              ? startStream(client, 'chat').toList()
              : client.whoami();
          final pending = await sent;
          final wire = pending.request;
          expect(wire.followRedirects, isFalse);
          expect(wire.headers['x-request-id'], 'id-private');
          expect(wire.headers['authorization'], 'Bearer selected-private');
          expect(wire.url.queryParameters['token'], 'query-private');
          const url = 'https://ollama.com/connect?code=login-private';
          pending.response.complete(
            http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  status == 401
                      ? '{"StatusCode":401,"signin_url":"$url"}'
                      : '{"error":"denied","signin_url":"$url"}',
                ),
              ),
              status,
              headers: {'set-cookie': 'cookie-private'},
            ),
          );
          try {
            await result;
            fail('Expected error');
          } on ApiException catch (e) {
            expect(e.statusCode, status);
            if (status == 401) {
              expect((e as AuthenticationException).signinUrl, url);
            }
            expect(e.toString(), isNot(contains('private')));
            if (!streaming) {
              expect(e.requestMetadata!.url.hasQuery, isFalse);
              expect(
                e.requestMetadata!.headers.toString(),
                isNot(contains('private')),
              );
              expect(
                e.responseMetadata!.headers.toString(),
                isNot(contains('private')),
              );
              expect(e.responseMetadata!.bodyExcerpt, '[REDACTED]');
              expect(
                e.requestMetadata!.correlationId,
                isNot(contains('private')),
              );
            }
          }
        }
        expect(logs, isNotEmpty);
        expect(logs.join(), isNot(contains('private')));
        expect(transport.requests, hasLength(2));
      },
    );
  }

  for (final phase in ['credentials', 'headers', 'body']) {
    for (final cancel in [false, true]) {
      test(
        'buffered $phase ${cancel ? "abort" : "timeout"} stops even a non-cooperative client',
        () async {
          final transport = PendingTransport();
          addTearDown(transport.dispose);
          final auth = DelayedAuth();
          final client = OllamaClient(
            httpClient: transport,
            config: OllamaConfig(
              authProvider: phase == 'credentials' ? auth : null,
              timeout: Duration(milliseconds: cancel ? 5000 : 150),
            ),
          );
          addTearDown(client.close);
          final abort = Completer<void>();
          final sent = phase == 'credentials'
              ? null
              : transport.sent.stream.first;
          final result = expectLater(
            client.whoami(abortTrigger: abort.future),
            throwsA(
              cancel
                  ? isA<AbortedException>().having(
                      (e) => e.stage,
                      'stage',
                      switch (phase) {
                        'headers' => AbortionStage.duringRequest,
                        'body' => AbortionStage.duringResponse,
                        _ => AbortionStage.beforeRequest,
                      },
                    )
                  : isA<TimeoutException>(),
            ),
          );
          if (phase == 'credentials') {
            await auth.started.future;
            if (cancel) abort.complete();
            await result;
            auth.credentials.complete(const NoAuthCredentials());
            await Future<void>.delayed(Duration.zero);
            expect(transport.requests, isEmpty);

            return;
          }
          final pending = await sent!;
          final canceled = Completer<void>();
          final body = StreamController<List<int>>(onCancel: canceled.complete);
          void respond() => pending.response.complete(
            http.StreamedResponse(body.stream, 200),
          );
          if (phase == 'body') {
            respond();
            await Future<void>.delayed(Duration.zero);
          }
          if (cancel) abort.complete();
          await result;
          if (phase == 'headers') respond();
          await (pending.request as http.Abortable).abortTrigger!.timeout(
            const Duration(seconds: 2),
          );
          await canceled.future.timeout(const Duration(seconds: 2));
          await body.close();
          expect(transport.requests, hasLength(1));
          expect(transport.closeCount, 0);
        },
      );
    }
  }

  test(
    'GET retries a timed out attempt with an independent abort signal',
    () async {
      final transport = PendingTransport();
      addTearDown(transport.dispose);
      final client = OllamaClient(
        httpClient: transport,
        config: const OllamaConfig(
          timeout: Duration(milliseconds: 200),
          retryPolicy: RetryPolicy(maxRetries: 1, initialDelay: Duration.zero),
        ),
      );
      addTearDown(client.close);
      final second = transport.sent.stream.skip(1).first;
      final result = client.version.get();
      final pending = await second;
      pending.response.complete(
        http.StreamedResponse(
          Stream.value(utf8.encode('{"version":"1"}')),
          200,
        ),
      );
      expect((await result).version, '1');
      expect(transport.requests, hasLength(2));
      await (transport.requests.first.request as http.Abortable).abortTrigger!
          .timeout(const Duration(seconds: 2));
    },
  );
}
