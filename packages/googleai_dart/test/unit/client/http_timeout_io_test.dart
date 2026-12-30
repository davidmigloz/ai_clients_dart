@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:googleai_dart/googleai_dart.dart' as sdk;
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

void main() {
  for (final mode in [
    'buffered headers',
    'buffered body',
    'stream headers',
    'stream error body',
    'stream idle',
  ]) {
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
            final status = mode.contains('error')
                ? '400 Bad Request'
                : '200 OK';
            socket.write('HTTP/1.1 $status\r\nContent-Length: 1000\r\n\r\n ');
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
      final client = sdk.GoogleAIClient(
        config: sdk.GoogleAIConfig(
          timeout: timeout,
          baseUrl: url,
          retryPolicy: const sdk.RetryPolicy(maxRetries: 0),
        ),
        httpClient: transport,
      );
      addTearDown(client.close);
      final request = sdk.GenerateContentRequest(
        contents: [sdk.Content.text('hello')],
      );

      Future<void> run() async {
        if (mode.startsWith('stream')) {
          await client.models
              .streamGenerateContent(model: 'gemini', request: request)
              .drain<void>();
        } else {
          await client.models.generateContent(
            model: 'gemini',
            request: request,
          );
        }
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
