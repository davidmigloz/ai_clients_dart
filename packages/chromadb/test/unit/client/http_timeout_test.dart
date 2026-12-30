import 'dart:async';

import 'package:chromadb/chromadb.dart' as sdk;
import 'package:chromadb/src/client/interceptor_chain.dart';
import 'package:chromadb/src/client/retry_wrapper.dart' show RetryWrapper;
import 'package:http/http.dart' as http;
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

void main() {
  const config = sdk.ChromaConfig(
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
}
