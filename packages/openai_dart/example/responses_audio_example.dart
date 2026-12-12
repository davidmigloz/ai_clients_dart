/// Ask a Responses model about an already-uploaded audio file.
///
/// Set OPENAI_API_KEY and pass a Files API ID with purpose user_data.
library;

import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main(List<String> arguments) async {
  final apiKey = Platform.environment['OPENAI_API_KEY'];
  if (apiKey == null || arguments.length != 1) {
    stderr.writeln('Set OPENAI_API_KEY and pass one uploaded audio file ID.');
    exitCode = 64;
    return;
  }

  final client = OpenAIClient.withApiKey(apiKey);
  try {
    final response = await client.responses.create(
      CreateResponseRequest(
        model: 'gpt-6.3-astra',
        input: ResponseInput.items([
          MessageItem.user([
            InputAudioContent.file(arguments.single),
            const InputContent.text('What sounds can you hear?'),
          ]),
        ]),
      ),
    );
    stdout.writeln(response.outputText);
  } finally {
    client.close();
  }
}
