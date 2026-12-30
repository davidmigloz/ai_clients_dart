import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:openai_dart/openai_dart.dart' as sdk;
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
  final client = sdk.OpenAIClient(
    config: const sdk.OpenAIConfig(
      authProvider: sdk.ApiKeyProvider('local'),
      timeout: timeout,
      baseUrl: url,
      retryPolicy: sdk.RetryPolicy(maxRetries: 0),
    ),
    httpClient: transport,
  );
  addTearDown(client.close);
  const request = {'model': 'm', 'input': 'hello'};

  return client.responses.createStreamRaw(request);
}

void main() {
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
      isA<sdk.RequestTimeoutException>(),
    );
    await cancelled.future.timeout(const Duration(seconds: 2));
    await (transport.requests.single as http.Abortable).abortTrigger!.timeout(
      const Duration(seconds: 2),
    );
    await sub.cancel();
    expect(transport.closed, isFalse);
  });

  for (final mode in ['speech', 'transcription', 'transcription error']) {
    test('$mode releases a stalled stream after headers', () async {
      final cancelled = Completer<void>();
      final body = StreamController<List<int>>(onCancel: cancelled.complete);
      final transport = _Transport(
        (_) async => http.StreamedResponse(
          body.stream,
          mode.endsWith('error') ? 400 : 200,
        ),
      );
      final client = sdk.OpenAIClient(
        config: const sdk.OpenAIConfig(
          authProvider: sdk.ApiKeyProvider('local'),
          timeout: timeout,
          baseUrl: url,
          retryPolicy: sdk.RetryPolicy(maxRetries: 0),
        ),
        httpClient: transport,
      );
      addTearDown(client.close);

      final stream = mode == 'speech'
          ? client.audio.speech.createByteStream(
              const sdk.SpeechRequest(
                model: 'tts-1',
                input: 'text',
                voice: sdk.SpeechVoice.alloy,
              ),
            )
          : client.audio.transcriptions.createStream(
              sdk.TranscriptionRequest(
                model: 'gpt-4o-transcribe',
                filename: 'test.wav',
                file: Uint8List(4),
              ),
            );
      await expectLater(
        stream.drain<void>(),
        throwsA(isA<sdk.RequestTimeoutException>()),
      );
      await cancelled.future.timeout(const Duration(seconds: 2));
      expect(transport.closed, isFalse);
    });
  }
}
