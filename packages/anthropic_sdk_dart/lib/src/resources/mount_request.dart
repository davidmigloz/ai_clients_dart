import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/request_auth.dart';

/// Encodes a session or deployment write and protects mount credentials from
/// diagnostic echoes. A resource write carries the token at the top level.
void encodeMountRequest(http.Request request, Map<String, dynamic> body) {
  request.body = jsonEncode(body);
  final credentials = <String>{
    if (body['authorization_token'] case final String token) token,
    if (body['resources'] case final List<Object?> resources)
      for (final resource in resources)
        if (resource case {'authorization_token': final String token}) token,
  }..remove('');
  withRequestDiagnosticCredentials(request, credentials);
}
