# Connect a distributed app through your server

Use this pattern when your backend exposes an OpenAI-compatible HTTP route.
If it exposes a custom application endpoint, use the app's normal HTTP client
and keep `openai_dart` on the server.

1. Sign the user in to your application. Give the app only its own session.
2. On the app, point `baseUrl` at a fixed, trusted HTTPS backend. Never fall
   back to the public provider URL with the session token.
3. On the server, authenticate the session, authorize the requested operation,
   enforce per-user limits and validate the model and payload. Allow only the
   routes you implement. Never let a caller select the upstream URL.
4. Build a fresh upstream request. Discard client authorization headers.
   Use the server's own `OpenAIClient` and return the compatible response.
   For streaming, preserve SSE events including failures and cancel upstream
   work when the downstream user disconnects.

## App side

`AuthProvider.getHeaders()` is synchronous. Refresh the session outside
this method. Read the current token on each request and fail closed on logout.

```dart
import 'package:openai_dart/openai_dart.dart';

class SessionAuth implements AuthProvider {
  SessionAuth(this.readToken);
  final String? Function() readToken;

  @override
  Map<String, String> getHeaders() {
    final token = readToken();
    if (token == null || token.isEmpty) throw StateError('Sign in first');
    return {'Authorization': 'Bearer $token'};
  }
}

OpenAIClient forSession(String? Function() readToken) {
  return OpenAIClient(
    config: OpenAIConfig(
      baseUrl: 'https://backend.example.com/v1',
      authProvider: SessionAuth(readToken),
      // The backend owns retries. Do not multiply attempts across both clients.
      retryPolicy: const RetryPolicy(maxRetries: 0),
    ),
  );
}
```

In Flutter widget files, prefix the package import with `as ai` or add
`hide Container` if the SDK's `Container` conflicts with the widget.
Use a client per session. Keep requests out of `build`.

Replace the example host with your own backend. Own this client in the
session service and close it on disposal. The backend must accept the app's
session bearer token at that route. Browser WebSockets cannot set custom
authorization headers. Use the authenticated HTTP streaming route here.

## Server side

Here the server accepts only a text prompt after authorization. The route
chooses the model. Encode the returned map as JSON for the app. Keep upstream
credentials and raw exceptions out of responses. Map failures to sanitized
HTTP errors and check ownership before accepting response IDs. Use the setup skill's
`serve` pattern to share and close the upstream client.

```dart
import 'package:openai_dart/openai_dart.dart';

Future<Map<String, dynamic>> createForUser(
  OpenAIClient upstream,
  String allowedModel,
  String authorizedPrompt,
) async {
  final response = await upstream.responses.create(
    CreateResponseRequest(
      model: allowedModel,
      input: ResponseInput.text(authorizedPrompt),
    ),
  );
  if (!response.isComplete || response.hasToolCalls) {
    throw StateError('Expected a completed text turn');
  }
  // Rebuild only the fields this app may receive. Never forward raw metadata.
  return Response(
    id: response.id,
    object: response.object,
    createdAt: response.createdAt,
    status: response.status,
    output: [
      for (final m in response.output.whereType<MessageOutputItem>())
        if (m.role == MessageRole.assistant)
          MessageOutputItem(
            id: m.id,
            role: m.role,
            status: m.status,
            phase: m.phase,
            content: [
              for (final part in m.content)
                if (part is OutputTextContent)
                  OutputTextContent(text: part.text)
                else if (part is RefusalContent)
                  RefusalContent(part.refusal),
            ],
          ),
    ],
  ).toJson();
}
```

Use `OpenAIClient.fromEnvironment()` only on trusted native hosts. Web
throws `UnsupportedError` and a missing native key throws `StateError`.
Bundling the key with `--dart-define` would expose it to app users.
