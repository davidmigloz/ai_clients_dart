import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:open_responses/open_responses.dart' as sdk;
import 'package:open_responses/src/client/interceptor_chain.dart';
import 'package:open_responses/src/client/retry_wrapper.dart' show RetryWrapper;
import 'package:test/test.dart';

class _Transport extends http.BaseClient {
  _Transport(this.handler);
  final Future<http.StreamedResponse> Function(http.BaseRequest) handler;
  final requests = <http.BaseRequest>[];
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return handler(request);
  }

  @override
  void close() => closed = true;
}

const timeout = Duration(milliseconds: 150);
const url = 'https://test.invalid';

Stream<Object?> _stream(http.Client transport) {
  final client = sdk.OpenResponsesClient(
    config: const sdk.OpenResponsesConfig(
      timeout: timeout,
      baseUrl: url,
      retryPolicy: sdk.RetryPolicy(maxRetries: 0),
    ),
    httpClient: transport,
  );
  addTearDown(client.close);
  const request = sdk.CreateResponseRequest(
    model: 'm',
    input: sdk.ResponseTextInput('hello'),
  );

  return client.responses.createStream(request);
}

void main() {
  const config = sdk.OpenResponsesConfig(
    timeout: timeout,
    retryPolicy: sdk.RetryPolicy(
      maxRetries: 1,
      initialDelay: Duration(milliseconds: 1),
    ),
  );
  InterceptorChain chain(http.Client transport) => InterceptorChain(
    interceptors: [],
    httpClient: transport,
    timeout: timeout,
    retryWrapper: RetryWrapper(config: config),
  );

  for (final method in ['GET', 'POST']) {
    test('$method respects retry policy and disposes late responses', () async {
      final first = Completer<http.StreamedResponse>();
      var attempts = 0;
      final transport = _Transport((_) async {
        if (++attempts == 1) return first.future;
        return http.StreamedResponse(const Stream.empty(), 200);
      });
      final result = chain(
        transport,
      ).execute(http.Request(method, Uri.parse(url)));
      if (method == 'GET') {
        expect((await result).statusCode, 200);
        expect(attempts, 2);
      } else {
        await expectLater(result, throwsA(isA<sdk.TimeoutException>()));
        expect(attempts, 1);
      }
      await (transport.requests.first as http.Abortable).abortTrigger!.timeout(
        const Duration(seconds: 2),
      );
      final cancelled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: cancelled.complete);
      first.complete(http.StreamedResponse(body.stream, 200));
      await cancelled.future.timeout(const Duration(seconds: 2));
      expect(transport.closed, isFalse);
    });
  }

  test('a stalled body times out even if transport cleanup hangs', () async {
    final cancelled = Completer<void>();
    final body = StreamController<List<int>>(
      onCancel: () {
        cancelled.complete();
        return Completer<void>().future;
      },
    );
    final transport = _Transport(
      (_) async => http.StreamedResponse(body.stream, 200),
    );
    await expectLater(
      chain(transport)
          .execute(http.Request('POST', Uri.parse(url)))
          .timeout(const Duration(seconds: 3)),
      throwsA(isA<sdk.TimeoutException>()),
    );
    expect(cancelled.isCompleted, isTrue);
    expect(transport.closed, isFalse);
  });

  test('caller abort cancels the body without retry or timeout', () async {
    final started = Completer<void>();
    final cancelled = Completer<void>();
    final body = StreamController<List<int>>(
      onListen: started.complete,
      onCancel: cancelled.complete,
    );
    final transport = _Transport(
      (_) async => http.StreamedResponse(body.stream, 200),
    );
    final stop = Completer<void>();
    final result = chain(
      transport,
    ).execute(http.Request('GET', Uri.parse(url)), abortTrigger: stop.future);
    await started.future;
    stop.complete();
    await expectLater(result, throwsA(isA<sdk.AbortedException>()));
    await cancelled.future.timeout(const Duration(seconds: 2));
    expect(transport.requests, hasLength(1));
    expect(transport.closed, isFalse);
  });

  test('SSE comments reset the idle deadline before any event', () async {
    Stream<List<int>> heartbeats() async* {
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        yield utf8.encode(': ping\n\n');
      }
    }

    final transport = _Transport(
      (_) async => http.StreamedResponse(heartbeats(), 200),
    );
    expect(await _stream(transport).toList(), isEmpty);
    expect(transport.closed, isFalse);
  });

  test('pause suspends idle timeout, resume restarts it', () async {
    final started = Completer<void>();
    final cancelled = Completer<void>();
    final body = StreamController<List<int>>(
      onListen: started.complete,
      onCancel: cancelled.complete,
    );
    final transport = _Transport(
      (_) async => http.StreamedResponse(body.stream, 200),
    );
    final error = Completer<Object>();
    final sub = _stream(transport).listen(null, onError: error.complete);
    await started.future;
    sub.pause();
    await Future<void>.delayed(timeout * 2);
    expect(cancelled.isCompleted, isFalse);
    sub.resume();
    expect(
      await error.future.timeout(const Duration(seconds: 2)),
      isA<sdk.TimeoutException>(),
    );
    await cancelled.future.timeout(const Duration(seconds: 2));
    await (transport.requests.single as http.Abortable).abortTrigger!.timeout(
      const Duration(seconds: 2),
    );
    await sub.cancel();
    expect(transport.closed, isFalse);
  });
}
