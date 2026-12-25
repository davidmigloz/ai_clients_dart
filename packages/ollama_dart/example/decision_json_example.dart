// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:ollama_dart/ollama_dart.dart';

/// Requires a local Nemotron Decision checkpoint (Ollama v0.40.23+).
Future<void> main() async {
  final client = OllamaClient();
  try {
    final response = await client.systemOne.create(
      request: SystemOneRequest(
        model: 'nemotron-3.5-decision',
        state: SystemOneContent.object(const {'wait_minutes': 30}),
        questions: {
          'urgency': SystemOneQuestion.score(
            instructions: const SystemOneContent.string(
              'Rate the urgency of this wait.',
            ),
            criteria: const [
              {'priority': 'routine'},
              {'priority': 'soon'},
              {'priority': 'immediate'},
            ],
          ),
        },
      ),
    );
    if (response.answers['urgency'] case final SystemOneScoreAnswer answer) {
      print('Score: ${answer.score}');
      print('Levels: ${jsonEncode(answer.legend)}');
    }
  } finally {
    client.close();
  }
}
