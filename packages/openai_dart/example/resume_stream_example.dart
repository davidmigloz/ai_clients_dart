// ignore_for_file: avoid_print
/// Replay a stored event after a saved sequence number using a local transport.
library;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final transport = MockClient(
    (request) async => http.Response(
      'data: {"type":"response.output_text.delta","sequence_number":8,"delta":"next","item_id":"msg_1","logprobs":[],"output_index":0,"content_index":0}\n\n'
      'data: [DONE]\n\n',
      200,
      headers: {'content-type': 'text/event-stream'},
    ),
  );
  final client = OpenAIClient(httpClient: transport);
  try {
    final events = client.responses.retrieveStream(
      'resp_example',
      startingAfter: 7,
    );
    await for (final event in events) {
      if (event case OutputTextDeltaEvent(
        :final sequenceNumber,
        :final delta,
      )) {
        print('Event $sequenceNumber produced $delta');
      }
    }
  } finally {
    client.close();
    transport.close();
  }
}
