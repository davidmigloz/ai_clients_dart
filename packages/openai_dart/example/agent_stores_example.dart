/// Create a project memory store and add its first note.
library;

import 'dart:io';

import 'package:openai_dart/openai_dart.dart';

Future<void> main(List<String> arguments) async {
  final apiKey = Platform.environment['OPENAI_API_KEY'];
  if (apiKey == null || arguments.length != 1) {
    stderr.writeln('Set OPENAI_API_KEY and pass one note as an argument.');
    exitCode = 64;
    return;
  }
  final client = OpenAIClient.withApiKey(apiKey);
  try {
    final memory = client.agents.memoryStores;
    final store = await memory.create(AgentStoreRequest(name: 'Example notes'));
    final note = await memory.notes.create(
      store.id,
      CreateAgentMemoryNoteRequest(
        path: 'example/note',
        content: arguments.single,
      ),
    );
    stdout.writeln(
      'Created note ${note.id} in store ${store.id}, revision ${note.revision}',
    );
  } finally {
    client.close();
  }
}
