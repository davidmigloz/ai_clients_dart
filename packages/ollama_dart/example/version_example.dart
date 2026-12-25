// ignore_for_file: avoid_print
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:ollama_dart/ollama_dart.dart';

/// Example demonstrating version and health check with the Ollama API.
///
/// This is useful for CI/CD integration and verifying server connectivity.
Future<void> main() async {
  final client = OllamaClient();

  try {
    // Simple version check
    print('--- Ollama Server Version ---');
    final version = await client.version.get();
    print('Version: ${version.version}');
    print('');

    // Health check pattern for CI/CD
    print('--- Health Check ---');
    final isHealthy = await checkServerHealth(client);
    if (isHealthy) {
      print('Ollama server is healthy and ready!');
      exitCode = 0;
    } else {
      print('Ollama server health check failed!');
      exitCode = 1;
    }
  } on OllamaException catch (e) {
    print('Error connecting to Ollama: ${e.message}');
    exitCode = 1;
  } on http.ClientException {
    print('Check the Ollama host and network connection.');
    exitCode = 1;
  } on FormatException {
    print('The server returned a malformed response.');
    exitCode = 1;
  } finally {
    client.close();
  }
}

/// Health check function useful for CI/CD pipelines.
///
/// Returns true if the Ollama server is reachable and responding.
Future<bool> checkServerHealth(OllamaClient client) async {
  try {
    final version = await client.version.get();
    // Verify we got a valid version response
    return version.version?.isNotEmpty ?? false;
  } catch (e) {
    return false;
  }
}
