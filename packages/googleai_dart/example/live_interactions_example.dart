// ignore_for_file: avoid_print

import 'package:googleai_dart/googleai_dart.dart';

/// Server-side Live 1 over WebSocket. Use a scoped token in a browser.
Future<void> main() async {
  final client = GoogleAIClient.fromEnvironment();
  try {
    final session = await client.interactions.live.start(
      const LiveInteractionOptions(
        systemInstruction: 'Answer in one sentence.',
      ),
    );
    try {
      await for (final event in session.receive().timeout(
        const Duration(seconds: 30),
      )) {
        if (event.type == LiveInteractionEventType.interactionCreated) {
          session.input(const [TextContent(text: 'What causes a rainbow?')]);
        } else if (event.type ==
            LiveInteractionEventType.outputTranscriptDelta) {
          print(event.text);
        } else if (event.type == LiveInteractionEventType.error) {
          throw StateError('The live request failed.');
        } else if (event.type ==
            LiveInteractionEventType.interactionRequiresReconnection) {
          // A longer conversation could reconnect with session.id.
          break;
        } else if (event.isIdle) {
          await session.complete();
          break;
        }
      }
    } finally {
      await session.detach();
    }
  } finally {
    client.close();
  }
}
