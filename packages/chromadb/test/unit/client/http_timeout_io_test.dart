@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:chromadb/chromadb.dart' as sdk;
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

void main() {
  for (final mode in ['buffered headers', 'buffered body']) {
    test('timeout closes the socket on stalled $mode', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final disconnected = Completer<void>();
      server.listen((socket) {
        addTearDown(socket.destroy);
        var started = false;
        socket.listen(
          (_) {
            if (started || mode.endsWith('headers')) return;
            started = true;
            socket.write('HTTP/1.1 200 OK\r\nContent-Length: 1000\r\n\r\n ');
          },
          onDone: () {
            if (!disconnected.isCompleted) disconnected.complete();
          },
          onError: (Object _) {
            if (!disconnected.isCompleted) disconnected.complete();
          },
        );
      });
      final transport = http.Client();
      addTearDown(transport.close);
      final url = 'http://127.0.0.1:${server.port}';
      const timeout = Duration(milliseconds: 350);
      final client = sdk.ChromaClient(
        config: sdk.ChromaConfig(
          timeout: timeout,
          baseUrl: url,
          retryPolicy: sdk.RetryPolicy.none,
        ),
        httpClient: transport,
      );
      addTearDown(client.close);

      Future<void> run() async {
        await client.health.heartbeat();
      }

      await expectLater(
        run().timeout(const Duration(seconds: 5)),
        throwsA(isA<sdk.TimeoutException>()),
      );
      // Observe the peer disconnect before either client is closed.
      await disconnected.future.timeout(const Duration(seconds: 3));
    });
  }
}
