# Reach the approved server from Flutter

Start with the network namespace of the running code.

| Caller | Where loopback leads |
| --- | --- |
| Desktop Dart or Flutter | This computer. Check [Flutter permissions](https://docs.flutter.dev/data-and-backend/networking), including the macOS network client entitlement. |
| Android Emulator | The guest. [10.0.2.2](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server) reaches the development host's loopback in the standard emulator. |
| Physical phone | The phone. A development laptop is a separate host. |
| Container on an isolated network | The container. Check service DNS or [Docker Desktop host routing](https://docs.docker.com/desktop/features/networking/networking-how-tos/) for `host.docker.internal`. |
| Browser | The browser user's machine, even for a remotely served app. |

If the requirement is on-device inference, sending data to a laptop or
backend may already violate it. Confirm the permitted boundary first.
Never fix reachability by exposing the daemon on every interface.

1. Check binding, routing, firewall and permissions. Android apps need
   `android.permission.INTERNET`. Check [Android cleartext policy](https://developer.android.com/privacy-and-security/security-config)
   and [Apple ATS](https://developer.apple.com/documentation/security/preventing-insecure-network-connections)
   for the actual network stack. Prefer trusted HTTPS. Keep any necessary
   development exception narrowly scoped. Never disable certificate checks.
2. In browsers check [CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS)
   and preflight for the exact scheme, host and port. Review
   [OLLAMA_ORIGINS](https://docs.ollama.com/faq) with the operator.
   Avoid wildcards. CORS cannot authenticate clients. For rate-limit
   deadlines, a trusted cross-origin server or proxy must expose the
   response header with `Access-Control-Expose-Headers: Retry-After`.
   See `ollama-dart-error-handling` for retry policy choices.
3. Check [mixed content](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Mixed_content)
   separately. HTTPS pages can block HTTP fetches. Loopback can receive
   special treatment. Browser local network restrictions may still apply.

## Expose a narrow app operation

For approved remote inference, have the app send an authenticated
`POST /assistant/answer` with only a question to its own HTTPS backend.
Authenticate the app session and authorize this operation before calling
the handler below. Limit bytes before decoding, rate and concurrent turns
per user, and total elapsed time. Reject unexpected fields. Map failures
to generic statuses. Never forward arbitrary URLs, headers or model names.

The server supplies a shared client bound to a fixed trusted upstream and
one allowlisted model. Complete `stop` on disconnect or deadline. Return
only the approved text field after applying the app's output policy.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<Map<String, String>> answer(OllamaClient upstream, String fixedTag,
    String question, Future<void> stop) async {
  if (question.trim().isEmpty || question.length > 2000) {
    throw FormatException('Invalid question');
  }
  final text = StringBuffer();
  ChatStreamEvent? last;
  await for (final part in upstream.chat.createStream(
    request: ChatRequest(
      model: fixedTag,
      messages: [ChatMessage.user(question)],
      options: const ModelOptions(numPredict: 256),
    ),
    abortTrigger: stop,
  )) {
    if (part.message?.toolCalls?.isNotEmpty == true) {
      throw StateError('Unexpected tool request');
    }
    text.write(part.message?.content ?? '');
    if (text.length > 8000) throw StateError('Answer too long');
    last = part;
  }
  if (last?.done != true || last?.doneReason != DoneReason.stop ||
      text.toString().trim().isEmpty) {
    throw StateError('Incomplete answer');
  }
  return {'answer': text.toString()};
}
```

Keep the upstream credential, diagnostics and thinking on the server.
Render the result as untrusted text. For a live preview, see
`ollama-dart-chat`. Propagate Stop and screen disposal through the app
route to the upstream request and ignore callbacks for obsolete turns.
