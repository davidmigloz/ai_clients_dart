// ignore_for_file: avoid_print
import 'dart:async' show Completer, Timer;

import 'package:http/http.dart' as http;
import 'package:ollama_dart/ollama_dart.dart';

/// Error handling example using the Ollama Dart client.
///
/// This example demonstrates:
/// - Catching rate limit failures explicitly
/// - Handling generic API errors
/// - Handling SDK, network and JSON errors separately
///
/// Make sure you have an Ollama server running before executing.
Future<void> main() async {
  final client = OllamaClient();
  final stop = Completer<void>();
  final deadline = Timer(const Duration(seconds: 30), stop.complete);

  try {
    final response = await client.chat.create(
      abortTrigger: stop.future,
      request: const ChatRequest(
        model: 'llama3.2',
        messages: [
          ChatMessage.user('Return a one-word health check response.'),
        ],
      ),
    );

    print('Chat complete: ${response.done}');
  } on AbortedException {
    print('Stopped waiting after 30 seconds.');
  } on RateLimitException catch (error) {
    final wait = error.retryAfter?.difference(DateTime.now());
    if (wait != null && wait > Duration.zero) {
      print('Wait at least $wait before trying again.');
    } else {
      print('Rate limited. Check usage and reduce request frequency.');
    }
  } on ApiException catch (error) {
    print('API error ${error.statusCode}');
  } on OllamaException catch (error) {
    print('Ollama client error: ${error.runtimeType}');
  } on http.ClientException {
    print('Check the Ollama host and network connection.');
  } on FormatException {
    print('The server returned a malformed response.');
  } finally {
    deadline.cancel();
    client.close();
  }
}
