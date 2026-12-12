/// Start a persistent reasoning turn and print its response ID for later polling.
library;

import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main(List<String> arguments) async {
  final apiKey = Platform.environment['OPENAI_API_KEY'];
  if (apiKey == null || arguments.isEmpty) {
    stderr.writeln('Set OPENAI_API_KEY and supply a task description.');
    exitCode = 64;
    return;
  }

  final client = OpenAIClient.withApiKey(apiKey);
  try {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-6.3-astra',
        input: ResponseInput.text(arguments.join(' ')),
        background: true,
        reasoning: const ReasoningConfig(
          experimental: ExperimentalReasoning(
            persistent: PersistentReasoning.hours24(),
          ),
        ),
        tools: const [ClockTool()],
      ),
    );
    stdout
      ..writeln('Response ${response.id} (${response.status.name})')
      ..writeln('Use responses.retrieve or responses.cancel with that ID.');
  } finally {
    client.close();
  }
}
