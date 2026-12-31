---
name: mistralai-dart-setup
description: >-
  Install or configure the community mistralai_dart client in Dart or
  Flutter. Use for MistralClient, MistralConfig, MISTRAL_API_KEY, a
  trusted proxy, AuthProvider, HTTP ownership or connecting a distributed
  Flutter or web app to Mistral through its own backend.
metadata:
  install-from: package
---

# Connect a Dart project to Mistral

Start with `pubspec.yaml`, the project or workspace `pubspec.lock` and
existing imports. Find the resolved source via `.dart_tool/package_config.json`.
Check its public exports, README, migration guide and changelog. A path or
Git dependency can contain unreleased changes under the same version.
Preserve working routes, models and dependency constraints.

If missing, run `dart pub add mistralai_dart` on the server. Import
`package:mistralai_dart/mistralai_dart.dart`. Run `dart run skills@ get`
after resolving dependencies to install or refresh coding instructions.
`dart pub get` alone does not install them.

These local instructions come from the community package. They need no
Agents SDK, hosted agent, file upload, `client.skills` call or sandbox.
The generic installer targets `.agents/skills/`, a project path recognized
by [Vibe](https://docs.mistral.ai/vibe/code/cli/skills) in trusted folders.
Leave trust settings alone. No duplicate copies or plugins are needed.

## Choose the credential boundary

Never put a Mistral API key in a distributed Flutter or web app.
`--dart-define` and `String.fromEnvironment` are not secret storage.
Never log keys, raw headers, private messages, document payloads or unredacted server errors.

For a distributed app, follow [Flutter and web](references/flutter-and-web.md)
to authenticate to your own service and cancel work on disposal. Keep
provider calls, credentials, permissions and usage limits on that service.
Never request a user's key. Verify presence without showing the value.

## Make one trusted server request

On Dart IO, `MistralClient.fromEnvironment()` reads `MISTRAL_API_KEY`.
A missing or empty value throws `StateError`. Browser environment access
throws `UnsupportedError`. Check the optional `MISTRAL_BASE_URL` deployment
setting before starting. A nonempty override receives the bearer credential.

This uses the Quickstart [Small alias](https://docs.mistral.ai/models/mistral-small-4-0-26-03)
for a new integration. Verify deployment access before choosing a model.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> firstAnswer() async {
  final client = MistralClient.fromEnvironment();
  try {
    final result = await client.chat.create(
      request: ChatCompletionRequest(
        model: 'mistral-small-latest',
        messages: [ChatMessage.user('Suggest a name for a garden.')],
      ),
    );
    final text = result.text;
    if (result.choices.length != 1 ||
        result.choices.single.messages?.isNotEmpty == true ||
        result.finishReason != FinishReason.stop ||
        result.hasToolCalls || text == null || text.trim().isEmpty) {
      throw StateError('Expected one complete answer');
    }
    return text;
  } finally {
    client.close();
  }
}
```

For a service, reuse one client per credential and destination boundary.
Close it after the last operation or stream. The SDK closes the HTTP
client it creates. If you inject `httpClient:`, close that transport
yourself after its last borrower. Add `http` directly with `dart pub add http`
before importing it.

## Configure authentication and routing

- Use `MistralClient.withApiKey(secret, baseUrl: trustedRoot)` for a
  server-managed key. Omit `baseUrl` for `https://api.mistral.ai`.
  `withBaseUrl` is deprecated and also sends the key.
- For rotation, pass `MistralConfig(authProvider: provider)` to
  `MistralClient(config: ...)`. Implement `AuthProvider.getCredentials()`
  returning `Future<AuthCredentials>` with `BearerTokenCredentials`.
  The buffered chain resolves auth before its retry loop. Do not rely on
  per-attempt refresh. A bare client does not load environment credentials.
- Allowlist the full HTTPS destination and path. Reject user-controlled
  redirects. A root ending in `/proxy/` produces `/proxy/v1/chat/completions`.
  A root ending in `/v1` doubles that segment. Keep secrets out of URLs.
- Check requests with a mock and synthetic key. Expect `Authorization`
  with a Bearer value on Chat, including streams. Avoid conflicting
  default headers. Buffered auth preserves an existing authorization
  header while Chat streaming can overwrite it.

## Set operational limits

`MistralConfig.timeout` defaults to five minutes per HTTP attempt.
It covers buffered body reads and streaming startup. On a stream it resets
on nonempty chunks and pauses with the subscription. Set an overall budget. A future timeout alone leaves underlying work running. Pass
`abortTrigger` to streams and signal it on timeout or disconnect.

Budget buffered retries once. Default Chat POSTs can make four attempts
on persistent 429. Use `RetryPolicy(maxRetries: 0)` if your queue owns
retries. Streams have no automatic replay. See `mistralai-dart-error-handling`.
Filter SDK logs at the sink, including URL and stream error records.
Prefer allowlisted status, elapsed time and a local correlation ID.

## Cloud access

Use the bearer client on a trusted backend for `webFilters`,
`studioSessions` and `workspaceSecrets`. Domain filtering affects the
organization and user keys need organization admin rights. Start with
`getConfig()`. Never use secret writes as connectivity checks. The
offline `example/cloud_example.dart` demonstrates all three resources.
