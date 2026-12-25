import 'dart:convert';
import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Offline replay of a job finishing while Claude waits. The mock prints the
/// final request. In a live loop, append each reply with reply.toInputMessage()
/// and take IDs and timeout_seconds from the actual calls.
Future<void> main() async {
  final transport = MockClient((request) async {
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert(jsonDecode(request.body)),
    );
    return http.Response(
      jsonEncode({
        'type': 'message',
        'id': 'msg_demo',
        'role': 'assistant',
        'model': 'claude-sonnet-5-6',
        'content': [
          {'type': 'text', 'text': 'The build passed.'},
        ],
        'stop_reason': 'end_turn',
        'stop_sequence': null,
        'usage': {'input_tokens': 100, 'output_tokens': 5},
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
  final client = AnthropicClient(httpClient: transport);
  try {
    const limit = 10;
    const timeout = 5;
    final tools = [
      ToolDefinition.custom(
        const Tool(
          name: 'build',
          description: 'Build the project.',
          inputSchema: InputSchema(properties: {}),
        ),
      ),
      ToolDefinition.builtIn(BuiltInTool.wait(maxWaitSeconds: limit)),
    ];
    final messages = [
      InputMessage.user('Build the project and report the outcome.'),
      InputMessage.assistantBlocks([
        InputContentBlock.toolUse(id: 'job_call', name: 'build', input: {}),
      ]),
      InputMessage.userBlocks([
        InputContentBlock.toolResultText(
          toolUseId: 'job_call',
          text: 'Job 42 is running.',
          status: ToolResultStatus.running,
        ),
      ]),
      InputMessage.assistantBlocks([
        InputContentBlock.toolUse(
          id: 'wait_call',
          name: 'wait',
          input: {'timeout_seconds': timeout},
        ),
      ]),
    ];
    // Only hold a lone wait with work pending. Enforce both limits locally.
    final job = Future<String?>.delayed(
      const Duration(milliseconds: 10),
      () => 'Job 42 passed.',
    );
    final output = await job.timeout(
      Duration(seconds: timeout.clamp(0, limit)),
      onTimeout: () => null,
    );
    messages.add(
      InputMessage.userBlocks([
        InputContentBlock.toolResultText(
          toolUseId: 'wait_call',
          text: output == null
              ? 'No news. The wait ended after $timeout seconds.'
              : 'A result arrived.',
        ),
        if (output != null)
          InputContentBlock.toolResultText(
            toolUseId: 'job_call',
            text: output,
            status: ToolResultStatus.completed,
          ),
      ]),
    );
    final reply = await client.messages.create(
      MessageCreateRequest(
        model: 'claude-sonnet-5-6',
        maxTokens: 512,
        tools: tools,
        messages: messages,
      ),
    );
    stdout.writeln(reply.text);
  } finally {
    client.close();
    transport.close();
  }
}
