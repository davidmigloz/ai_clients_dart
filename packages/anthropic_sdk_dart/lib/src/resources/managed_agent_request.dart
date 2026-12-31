import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/request_auth.dart';

/// Encodes Managed Agents writes and protects mounts and MCP server URLs from
/// diagnostic echoes. A resource write carries the token at the top level.
void encodeManagedAgentRequest(
  http.Request request,
  Map<String, dynamic> body,
) {
  request.body = jsonEncode(body);
  final credentials = <String>{
    for (final config in [body, body['agent']])
      if (config case {'mcp_servers': final List<Object?> servers})
        for (final server in servers)
          if (server case {'url': final String url}) url,
    if (body['authorization_token'] case final String token) token,
    if (body['resources'] case final List<Object?> resources)
      for (final resource in resources)
        if (resource case {'authorization_token': final String token}) token,
  }..remove('');
  withRequestDiagnosticCredentials(request, credentials);
}
