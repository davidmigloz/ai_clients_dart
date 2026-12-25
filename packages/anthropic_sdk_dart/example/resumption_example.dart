// ignore_for_file: avoid_print
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Resumable Messages beta. Set ANTHROPIC_API_KEY to run.
/// Sends at most two billable requests. A short response may have no token.
Future<void> main() async {
  final client = AnthropicClient.fromEnvironment();
  try {
    final request = MessageCreateRequest(
      model: 'claude-sonnet-5-6',
      messages: [InputMessage.user('Write a detailed guide to Dart streams.')],
      maxTokens: 1024,
      resumption: const Resumption.enabled(),
      thinking: ThinkingConfig.adaptive(display: ThinkingDisplayMode.titles),
    );
    final first = await client.messages.createStream(request).finalMessage();
    if (first.stopReason == StopReason.schemaEnforcementFailed) return;
    print(first.text);

    final token = first.stopDetails?.resumption?.token;
    if (token == null) return;
    final next = request.copyWith(
      messages: [
        ...request.messages,
        if (first.content.isNotEmpty) first.toInputMessage(),
      ],
      resumption: Resumption.enabled(token: token),
      container: first.container == null
          ? null
          : ContainerParam.id(first.container!.id),
    );
    final second = await client.messages.createStream(next).finalMessage();
    if (second.stopReason != StopReason.schemaEnforcementFailed) {
      print(second.text);
    }
  } finally {
    client.close();
  }
}
