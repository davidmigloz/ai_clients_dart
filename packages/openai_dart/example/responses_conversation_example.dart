/// Continue an existing conversation with a filtered MCP tool entirely offline.
// ignore_for_file: avoid_print

library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  // Replace the fixture ID with a conversation created by your application.
  const conversation = ConversationParam.id('conv_local');
  const docs = McpTool(
    serverLabel: 'docs',
    serverUrl: 'https://docs.example.invalid/mcp',
    serverDescription: 'Look up internal documentation.',
    allowedToolsFilter: McpToolFilter(readOnly: true, toolNames: ['lookup']),
    approvalFilter: McpApprovalFilter(
      always: McpToolFilter(toolNames: ['lookup']),
    ),
  );
  final transport = MockClient((request) async {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    if (body['conversation'] != conversation.id ||
        body.containsKey('previous_response_id')) {
      throw StateError('Expected an existing conversation');
    }
    if (request.url.path == '/v1/responses/input_tokens') {
      return http.Response('{"input_tokens":42}', 200);
    }
    if (request.url.path != '/v1/responses') {
      throw StateError('Unexpected URL');
    }
    return http.Response(
      jsonEncode({
        'id': 'resp_local',
        'status': 'completed',
        'completed_at': 1.5,
        'conversation': {'id': conversation.id},
        'tools': body['tools'],
        'tool_choice': body['tool_choice'],
        'output': <Object>[],
      }),
      200,
    );
  });
  final client = OpenAIClient(
    config: const OpenAIConfig(baseUrl: 'https://example.invalid/v1'),
    httpClient: transport,
  );
  try {
    const turn = CreateResponseRequest(
      model: 'gpt-6.2-sol',
      conversation: conversation,
      tools: [docs],
      toolChoice: ResponseToolChoiceMcp(serverLabel: 'docs', name: 'lookup'),
      input: ResponseInput.text('Which manuals did we discuss?'),
    );
    final count = await client.responses.inputTokens.count(
      model: turn.model,
      input: turn.input,
      tools: turn.tools,
      conversationParam: turn.conversation,
    );
    final response = await client.responses.create(turn);
    if (response.conversation?.id != conversation.id ||
        response.toolChoice != turn.toolChoice ||
        response.tools?.single != docs) {
      throw StateError('Unexpected reply');
    }
    print(
      'Counted ${count.inputTokens} input tokens. Turn completed at ${response.completedAt}.',
    );
  } finally {
    client.close();
    transport.close();
  }
}
