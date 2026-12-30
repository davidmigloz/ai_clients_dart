/// Detects MCP tools in the compact output of jsonEncode, including tools in
/// input history. Check the actual encoded body so custom request serializers
/// and extraBody cannot bypass private diagnostics.
bool containsMcpTool(String encodedBody) =>
    encodedBody.contains('"type":"mcp"');

/// These endpoints can return stored tools on a read, even when the request
/// itself had no tools. Avoid inspecting or logging potentially malformed
/// response bodies, including nested and escaped credentials.
bool mayReturnMcpTools(Uri url) => url.pathSegments.any(
  (part) => part == 'responses' || part == 'conversations',
);
