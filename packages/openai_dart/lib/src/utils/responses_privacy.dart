/// Detects MCP tools in the compact output of jsonEncode, including tools in
/// input history. Check the actual encoded body so custom request serializers
/// and extraBody cannot bypass private diagnostics.
bool containsMcpTool(String encodedBody) =>
    encodedBody.contains('"type":"mcp"');
