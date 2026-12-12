/// Ask GPT-6.3 Astra about a video that has already been uploaded.
library;

import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main(List<String> arguments) async {
  final apiKey = Platform.environment['OPENAI_API_KEY'];
  if (apiKey == null || arguments.length != 1) {
    stderr.writeln('Set OPENAI_API_KEY and pass one uploaded video file ID.');
    exitCode = 64;
    return;
  }

  final client = OpenAIClient.withApiKey(apiKey);
  try {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-6.3-astra',
        tools: const [VideoReadTool(execution: VideoExecution.server)],
        input: ResponseInput.items([
          MessageItem.user([
            InputVideoReferenceContent(
              ResponsesVideoReference.hosted(arguments.single),
            ),
            const InputContent.text('Describe the key moments in this clip.'),
          ]),
        ]),
      ),
    );
    stdout.writeln(response.outputText);
  } finally {
    client.close();
  }
}
