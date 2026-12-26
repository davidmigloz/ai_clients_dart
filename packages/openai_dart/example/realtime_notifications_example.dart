// ignore_for_file: avoid_print
/// Decode a recorded Realtime tool argument fragment offline.
library;

import 'package:openai_dart/openai_dart_realtime.dart';

void main() {
  final event = RealtimeEvent.fromJson({
    'type': 'response.mcp_call_arguments.delta',
    'event_id': 'event_1',
    'response_id': 'resp_1',
    'item_id': 'item_1',
    'output_index': 0,
    'delta': '{"city":',
  });
  if (event case ResponseMcpCallArgumentsDeltaEvent(:final delta)) {
    // Collect fragments by item ID. Wait for the complete arguments
    // before decoding, and keep the argument data out of logs.
    print('Received ${delta.length} characters');
  }
}
