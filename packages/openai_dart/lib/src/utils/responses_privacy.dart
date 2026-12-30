import 'dart:convert';

import 'package:http/http.dart' as http;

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

/// Prevents a malformed response from entering FormatException.source.
/// Creation always uses UTF-8. Existing reads honor the response encoding.
Map<String, dynamic> decodeResponsesBody(
  http.Response response, {
  bool forceUtf8 = false,
}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(
      forceUtf8 ? utf8.decode(response.bodyBytes) : response.body,
    );
  } on FormatException {
    throw const FormatException('Responses API: expected a JSON response');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Responses API: expected a JSON object');
  }
  return decoded;
}
