# Cross the app boundary safely

Use an authenticated application endpoint. On the app run `dart pub add http`.
Use a fixed HTTPS origin under your control with no redirects. Borrow the
app's HTTP client. Its owner closes it when all work ends.

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

Future<String> ask(http.Client app, String session, String question) async {
  final response = await app.post(
    Uri.https('app.example.org', '/ask'),
    headers: {
      'Authorization': 'Bearer $session',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({'question': question}),
  );
  if (response.statusCode != 200) throw StateError('Request failed');
  final body = jsonDecode(utf8.decode(response.bodyBytes));
  if (body case {'answer': final String text} when text.trim().isNotEmpty) {
    return text;
  }
  throw const FormatException('Missing answer');
}
```

On the server authenticate the session, authorize this action, cap request
size and concurrency, and validate the question before calling this handler.
Borrow a server client with a separate provider credential. Never forward
the session, incoming headers, user-selected destination or arbitrary options.
Encode the returned map as JSON. Translate failures to generic app errors.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<Map<String, String>> handle(MistralClient upstream, String model,
    String question) async {
  final result = await upstream.chat.create(
    request: ChatCompletionRequest(
      model: model,
      messages: [ChatMessage.user(question)],
    ),
  );
  final text = result.text;
  if (result.choices.length != 1 ||
      result.choices.single.messages?.isNotEmpty == true ||
      result.finishReason != FinishReason.stop ||
      result.hasToolCalls || text == null || text.trim().isEmpty) {
    throw StateError('Incomplete answer');
  }
  return {'answer': text};
}
```

## Stream through a separate route

Send only approved preview text, a verified final answer or a sanitized
failure. Validate the upstream finish reason even after headers go out.
On disconnect or Stop, complete the server's per-request `abortTrigger`.
Keep retries on the backend, including SDK attempts. Deduplicate submissions
and never replay after showing output.

On the screen start once per submission outside `build`. Give each request
a fresh controller like this. Pass `stop.future` to `http.AbortableRequest`
and attach the subscription to your decoded app events.

```dart
import 'dart:async';

class ActiveTurn {
  final stop = Completer<void>();
  StreamSubscription<String>? subscription;

  void dispose() {
    if (!stop.isCompleted) stop.complete();
    unawaited(subscription?.cancel());
  }
}
```

Call `dispose()` on Stop, before replacing the turn and from widget disposal.
Gate callbacks on `mounted` and current turn identity. Mark previews
unfinished on disconnect without a final event. Replace the preview with
the accepted final answer once.
