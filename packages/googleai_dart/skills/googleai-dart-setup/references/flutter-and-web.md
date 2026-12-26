# Put an application route between Flutter and Gemini

Expose a fixed HTTPS endpoint such as `POST /answer`. Use the existing
app login. Run `dart pub add http` before importing `package:http`.
The caller owns the HTTP client. Replace the example origin with the
trusted app server. Reject redirects there and restrict browser origins.

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

Future<String> answer(http.Client app, String session, String prompt,
    Future<void> stop) async {
  if (session.isEmpty) throw StateError('Sign in first');
  final request = http.AbortableRequest(
    'POST', Uri.https('app.example.com', '/answer'), abortTrigger: stop,
  )
    ..followRedirects = false
    ..headers['Authorization'] = 'Bearer $session'
    ..headers['Content-Type'] = 'application/json'
    ..body = jsonEncode({'prompt': prompt});
  final response = await app.send(request);
  final body = await response.stream.bytesToString();
  if (response.statusCode != 200) throw StateError('Answer unavailable');
  if (jsonDecode(body) case {'answer': String value} when value.isNotEmpty) {
    return value;
  }
  throw const FormatException('Missing answer');
}
```

On the server, authenticate the session, authorize this action and limit
size, concurrency, spend and duration. Accept only the prompt. Discard
caller headers and choose your own model, retention and provider endpoint.
Use a shared upstream client with server credentials. After authorization,
encode just this result as JSON. Map failures to sanitized app errors.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<Map<String, String>> handle(GoogleAIClient upstream, String model,
    String prompt, Future<void> disconnected) async {
  final turn = await upstream.interactions.create(
    model: model, input: InteractionInput.text(prompt),
    store: false, abortTrigger: disconnected,
  );
  final value = turn.outputText;
  if (turn.status != InteractionStatus.completed || turn.hasFunctionCalls ||
      turn.errors?.isNotEmpty == true || turn.modelOutputSteps.single.error != null ||
      value == null || value.trim().isEmpty) {
    throw StateError('No answer');
  }
  return {'answer': value};
}
```

For streaming, let the backend own retries and forward sanitized previews
plus an explicit final answer or failure. EOF alone is a failure. Never
replay visible output. Use `googleai-dart-gemini` for terminal checks.
Create one `Completer<void>` per request outside `build`. On Stop, logout
or disposal complete it once, cancel subscriptions and ignore stale updates.
Propagate disconnects upstream. Local cancellation may leave remote work.

Only for a supported Live flow may a signed-in app receive a short-lived,
scoped provider credential minted on the backend. See `googleai-dart-live`.
Keep the application session token on the app route.
