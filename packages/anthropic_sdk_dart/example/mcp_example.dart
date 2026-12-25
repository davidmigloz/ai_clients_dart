import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Connects Claude to a remote MCP server and reuses its returned tool listing.
///
/// Set ANTHROPIC_API_KEY and MCP_SERVER_URL. Set MCP_AUTHORIZATION_TOKEN if
/// the server requires an OAuth access token. Tool listing and pinning use the
/// Claude API's mcp-client-2026-09-15 beta. Pass --images for a trusted
/// chart server to enable image results on the November connector beta.
Future<void> main(List<String> args) async {
  final url = Platform.environment['MCP_SERVER_URL'];
  if (url == null || url.isEmpty) {
    stderr.writeln('Set MCP_SERVER_URL and ANTHROPIC_API_KEY.');
    exitCode = 64;
    return;
  }

  final client = AnthropicClient.fromEnvironment();
  final images = args.contains('--images');
  final beta = [
    if (images) 'mcp-client-2026-11-21' else 'mcp-client-2026-09-15',
  ];
  const serverName = 'remote-tools';
  final request = MessageCreateRequest(
    model: 'claude-sonnet-5-5',
    maxTokens: 512,
    messages: [
      InputMessage.user(
        images
            ? 'Show a sample chart using the chart tool.'
            : 'Which tools can you use?',
      ),
    ],
    mcpServers: [
      McpConnectorServer(
        name: serverName,
        url: url,
        authorizationToken: Platform.environment['MCP_AUTHORIZATION_TOKEN'],
      ),
    ],
    tools: [
      ToolDefinition.builtIn(BuiltInTool.mcpConnector(serverName: serverName)),
    ],
  );

  try {
    final first = await client.messages.create(request, betas: beta);
    stdout.writeln(first.text);
    for (final result in first.content.whereType<MCPToolResultBlock>()) {
      if (result.content case MCPToolResultMixedContent(:final items)) {
        for (final image in items.whereType<MCPResultImage>()) {
          stdout.writeln(image.source.mediaType.value);
        }
      }
    }

    final listings = first.content.whereType<McpToolListingBlock>();
    if (listings.isEmpty) return;
    if (first.stopReason == StopReason.endTurn) {
      final followUp = await client.messages.create(
        request.copyWith(
          messages: [
            ...request.messages,
            first.toInputMessage(),
            InputMessage.user('Explain what I can do with those tools.'),
          ],
        ),
        betas: beta,
      );
      stdout.writeln(followUp.text);
    }

    // Start a fresh request with the pinned tools. The continued conversation
    // above kept the tool configuration used by its earlier turn.
    final pinned = await client.messages.create(
      request.copyWith(
        tools: [
          ToolDefinition.builtIn(
            BuiltInTool.mcpConnector(
              serverName: serverName,
              tools: listings.single.tools,
            ),
          ),
        ],
      ),
      betas: beta,
    );
    stdout.writeln(pinned.text);
  } finally {
    client.close();
  }
}
