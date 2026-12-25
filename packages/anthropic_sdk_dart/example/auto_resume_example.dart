// ignore_for_file: avoid_print
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Resumable Messages beta. Set ANTHROPIC_API_KEY to run.
/// Sends one initial request and at most two billable continuations.
Future<void> main() async {
  final client = AnthropicClient.fromEnvironment();
  try {
    final message = await client.messages.createResuming(
      MessageCreateRequest(
        model: 'claude-sonnet-5-6',
        maxTokens: 1024,
        messages: [InputMessage.user('Explain Dart isolates with examples.')],
      ),
      policy: AutoResume(
        maxResumes: 2,
        resumeIf: (reply, _) => reply.stopReason == StopReason.maxTokens,
      ),
      stream: true,
    );
    print(message.text);
    print('Output tokens on the final model: ${message.usage.outputTokens}');
    if (!message.isEndTurn) print('Stopped at ${message.stopReasonValue}');
  } finally {
    client.close();
  }
}
