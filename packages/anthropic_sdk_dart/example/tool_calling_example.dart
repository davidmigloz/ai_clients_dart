// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Tool calling example demonstrating function use with Claude.
///
/// This example shows how to define tools and handle tool use responses.
///
/// Set ANTHROPIC_API_KEY before running.
void main() async {
  final client = AnthropicClient.fromEnvironment();

  try {
    // Define a weather tool
    const weatherTool = Tool(
      name: 'get_weather',
      description: 'Get the current weather for a location.',
      inputSchema: InputSchema(
        properties: {
          'location': {
            'type': 'string',
            'description': 'City and state, e.g. "San Francisco, CA"',
          },
          'unit': {
            'type': 'string',
            'enum': ['celsius', 'fahrenheit'],
            'description': 'Temperature unit',
          },
        },
        required: ['location'],
        extra: {'additionalProperties': false},
      ),
    );

    // Send message with tool
    print('Asking Claude about the weather...');
    final request = MessageCreateRequest(
      model: 'claude-sonnet-5-6',
      maxTokens: 4096,
      tools: [ToolDefinition.custom(weatherTool)],
      messages: [
        InputMessage.user('What is the weather in San Francisco and Madrid?'),
      ],
    );
    final response = await client.messages.create(request);
    if (!response.isToolUse || response.toolUseBlocks.isEmpty) {
      print('Response: ${response.text}');
      return;
    }

    // Reply once to the complete turn, including every parallel call.
    final results = [
      for (final call in response.toolUseBlocks)
        InputContentBlock.toolResult(
          toolUseId: call.id,
          content: [ToolResultContent.text(_executeWeatherTool(call.input))],
        ),
    ];
    final next = await client.messages.create(
      request.copyWith(
        messages: [
          ...request.messages,
          response.toInputMessage(),
          InputMessage.userBlocks(results),
        ],
      ),
    );
    // This example handles one round. Use runTools for a bounded loop.
    print('Next response (${next.stopReasonValue}): ${next.text}');
  } finally {
    client.close();
  }
}

/// Simulates a weather API call.
String _executeWeatherTool(Map<String, dynamic> input) {
  final location = input['location'] as String;
  final unit = input['unit'] as String? ?? 'fahrenheit';

  // Simulated weather data
  return jsonEncode({
    'location': location,
    'temperature': unit == 'celsius' ? 18 : 64,
    'unit': unit,
    'conditions': 'Partly cloudy',
    'humidity': 65,
  });
}
