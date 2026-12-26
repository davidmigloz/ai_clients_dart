# Connect Flutter and web through your backend

Keep the community SDK and all provider credentials on the server. Give
the app only its own short-lived session. For a custom payload, use an
ordinary application route. Never pass an app session to `withAuthToken`
or forward the incoming Authorization header to Anthropic.

## App request

Run `dart pub add http` in the app. Replace the example origin with the
fixed HTTPS origin of your service. Use a route that never redirects.
Refresh the application session through your sign-in flow. The owner of
the injected HTTP client closes it on disposal.

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

Future<String> ask(http.Client transport, String session, String question,
    Future<void> stop) async {
  if (session.isEmpty) throw StateError('Sign in first');
  final request = http.AbortableRequest(
    'POST', Uri.https('app.example.com', '/ask'), abortTrigger: stop,
  )
    ..followRedirects = false
    ..headers['authorization'] = 'Bearer $session'
    ..headers['content-type'] = 'application/json'
    ..body = jsonEncode({'question': question});
  final response = await http.Response.fromStream(await transport.send(request));
  if (response.statusCode != 200) throw StateError('Request failed');
  if (jsonDecode(utf8.decode(response.bodyBytes)) case {'answer': String text}) {
    return text;
  }
  throw const FormatException('Missing answer');
}
```

## Server handler

Authenticate the session, authorize this operation, enforce per-user
limits and validate size and input shape before calling this function.
Supply a server-selected model and a shared server-authenticated client.
Construct a new request using only the allowed data. Keep retries here
and budget any SDK retries. Return sanitized errors without upstream
bodies, credentials, internal prompts or stack traces.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<Map<String, String>> answer(AnthropicClient upstream, String model,
    String question, Future<void> disconnected) async {
  final message = await upstream.messages.create(
    MessageCreateRequest(
      model: model,
      maxTokens: 2048,
      messages: [InputMessage.user(question)],
    ),
    abortTrigger: disconnected,
  );
  if (message.role != MessageRole.assistant ||
      !message.isEndTurn || message.hasToolUse ||
      message.incompleteContent?.isNotEmpty == true ||
      message.text.trim().isEmpty) {
    throw StateError('No complete answer');
  }
  return {'answer': message.text};
}
```

## Stream safely

For a streaming route, define app events for preview, accepted final answer
and failure. On the backend accumulate one upstream subscription. Check
`ErrorEvent`, call `toFinalMessage()` and apply the same completion checks.
Send only approved text. Send a sanitized failure even if HTTP headers
already went out. Cancel upstream via `abortTrigger` on disconnect or Stop.

On the screen, keep requests out of `build`. Create one `Completer<void>`
from `dart:async` per request and pass its future to an abortable transport.
Complete it once on Stop or disposal, cancel the subscription and ignore
late callbacks after unmount or a newer request. Mark a failed or disconnected
preview unfinished. Save only an explicit accepted final event. Never replay
a request automatically after showing deltas.
