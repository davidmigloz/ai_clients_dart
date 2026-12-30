// ignore_for_file: avoid_print
import 'dart:io';

import 'package:mistralai_dart/mistralai_dart.dart';

/// Example demonstrating error handling patterns.
///
/// Shows how to handle various API errors gracefully.
void main() async {
  final apiKey = Platform.environment['MISTRAL_API_KEY'];
  if (apiKey == null) {
    print('Please set MISTRAL_API_KEY environment variable');
    return;
  }

  final client = MistralClient.withApiKey(apiKey);

  try {
    // Let the SDK handle rate limits. Repeating a failed POST after
    // a timeout or server error can incur a second charge.
    await client.chat.create(
      request: const ChatCompletionRequest(
        model: 'mistral-small-latest',
        messages: [],
      ),
    );
  } on AuthenticationException {
    print('Check the API key and workspace.');
  } on RateLimitException {
    print('Rate limit reached. Try again later.');
  } on ApiException catch (e) {
    final errors = e.validationError?.detail;
    if (errors == null) {
      print('HTTP ${e.statusCode}');
    } else {
      print('Invalid fields: ${errors.length}');
    }
  } on MistralException {
    print('Request failed. Check the request and connection.');
  } finally {
    client.close();
  }
}
