---
name: anthropic-sdk-dart-setup
description: >-
  Add and configure the community anthropic_sdk_dart client for Dart or
  Flutter. Use for AnthropicClient, AnthropicConfig, ANTHROPIC_API_KEY,
  OAuth, API roots, timeouts, client disposal or connecting a distributed
  Flutter or web app to Claude through its own backend.
metadata:
  install-from: package
---

# Set up anthropic_sdk_dart

Read `pubspec.yaml`, the workspace or project `pubspec.lock` and the
resolved package in `.dart_tool/package_config.json`. Keep working
configuration. Check local exports and the README and migration guide at
the matching release or Git revision. A path checkout may have unreleased
changes even when its version number matches a published release.

If missing, run `dart pub add anthropic_sdk_dart` in the trusted Dart
project. Import `package:anthropic_sdk_dart/anthropic_sdk_dart.dart`.
Run `dart run skills@ get` to refresh package guidance after dependency
changes. These coding skills are separate from the hosted `client.skills` API.

## Decide where credentials live

- **Never distribute Anthropic API keys or provider tokens inside a
  Flutter or web app.** Neither `--dart-define` nor `String.fromEnvironment`
  keeps a compiled value secret.
- For a distributed app, read [Flutter and web](references/flutter-and-web.md)
  before wiring the screen. Authenticate to your own backend with an app
  session. Only the server talks to Claude.
- Never ask for secrets. Never log credentials, sensitive prompts, complete
  error bodies or raw exceptions. Use synthetic values and mock transports
  in tests. Check configuration by presence only. Filter SDK log records
  before export. They can include URLs, headers and exception text.

## Reuse a client on a trusted host

On native Dart, `AnthropicClient.fromEnvironment()` uses the first nonempty
credential in this order.

1. `ANTHROPIC_API_KEY` supplies `x-api-key`.
2. `ANTHROPIC_AUTH_TOKEN` supplies a scoped OAuth bearer token.

If neither is available the factory throws `StateError`. Web throws
`UnsupportedError` because it cannot read the process environment.
Check `ANTHROPIC_BASE_URL` before startup. A nonempty override changes
where the client sends credentials. Limit it to a trusted HTTPS API root.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

Future<void> serve(Future<void> Function(AnthropicClient) runServer) async {
  final client = AnthropicClient.fromEnvironment();
  try {
    await runServer(client);
  } finally {
    client.close();
  }
}
```

Keep one client per configuration. Pass it to handlers and wait for active
requests and streams to finish or cancel before shutdown. The owner calls
`close()`. The SDK closes its own HTTP transport. If you inject `httpClient`,
close that transport separately when all its users finish.

## Choose explicit authentication when needed

These alternatives return clients the caller owns. Pass secrets from a
trusted server's secret manager. The last example gives a job queue sole
responsibility for retries.

```dart
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

AnthropicClient forKey(String key) => AnthropicClient.withApiKey(key);

AnthropicClient forToken(String token) => AnthropicClient.withAuthToken(token);

AnthropicClient forQueue(String key) => AnthropicClient(
  config: AnthropicConfig(
    authProvider: ApiKeyProvider(key),
    baseUrl: 'https://api.anthropic.com',
    timeout: const Duration(seconds: 90),
    retryPolicy: const RetryPolicy(maxRetries: 0),
  ),
);
```

`withAuthToken` and the environment token are static. The SDK adds
`Authorization: Bearer …` and merges `oauth-2025-04-20` into `anthropic-beta`
for its bearer provider without explicit auth overrides. Avoid mixing auth
headers with providers. For renewal, implement `AuthProvider` with
`Future<AuthCredentials> getCredentials()` returning `BearerTokenCredentials`
from a server-side token manager. Refresh before expiry and synchronize
concurrent refreshes. Do not rely on a refresh for each retry.

## Verify the request boundary

- For direct Claude API calls, the SDK appends `/v1/messages` to the base
  path. Adding `/v1` yourself duplicates it. Never take the host from a user.
  Use a fixed final endpoint. For guarded redirects the SDK rejects
  cross-origin API key forwarding. On native Dart it strips Authorization
  when following a cross-origin bearer redirect. Browser behavior differs.
- `AnthropicConfig.apiVersion` sets `anthropic-version` (default `2026-10-21`).
  Keep it separate from `MessageCreateRequest.model`. Check the installed
  default before changing either. See `anthropic-sdk-dart-messages`.
- `timeout` defaults to ten minutes. A buffered attempt shares one deadline
  for headers and body. Streaming limits the header wait and each gap between
  chunks. Budget credential acquisition and total elapsed time separately.
- A buffered 429 can already mean four attempts. Avoid stacking retries
  across app, server and SDK. See `anthropic-sdk-dart-error-handling`.
  Test outgoing paths, header names and attempt counts with a mock client.
