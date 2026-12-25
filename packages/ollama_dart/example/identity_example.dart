// ignore_for_file: avoid_print
import 'package:ollama_dart/ollama_dart.dart';

/// Check the local daemon's account without printing personal information.
Future<void> main() async {
  final client = OllamaClient();
  try {
    final account = await client.whoami();
    print('Plan: ${account.plan ?? "unknown"}');
  } on AuthenticationException catch (error) {
    print(
      error.signinUrl == null
          ? 'Sign in on the daemon host.'
          : 'The server offered a sign-in URL. Verify its origin before opening.',
    );
  } finally {
    client.close();
  }
}
