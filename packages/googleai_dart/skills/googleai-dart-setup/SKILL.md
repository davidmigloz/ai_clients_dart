---
name: googleai-dart-setup
description: >-
  Configure the community googleai_dart client in Dart and Flutter. Use for
  GoogleAIClient installation, GOOGLE_GENAI_API_KEY, GoogleAIConfig, Vertex AI
  OAuth and routing, API versions, HTTP ownership or a trusted app backend.
  For generation use googleai-dart-gemini. Excludes Gemini CLI and Firebase setup.
metadata:
  install-from: package
---

# Set up googleai_dart

## Identify the application first

1. Check `pubspec.yaml`, the imports and `pubspec.lock`. Resolve the package
   root via `.dart_tool/package_config.json`, including path or git overrides.
   Confirm `package:googleai_dart/googleai_dart.dart`. This is a community
   client. Keep an intentional `firebase_ai`, `vertex_ai` or deprecated
   `google_generative_ai` integration unless asked to migrate.
2. Preserve backend, API surface, version, model, authentication, deployment
   target and retention policy. Record these before writing code. For a new
   dependency run `dart pub add googleai_dart`. Install matching guidance with
   `dart run skills@ get` from the consumer.
3. Check that version's public exports, implementation, tests when available,
   examples, changelog and migration guide. A heading about migrating *from*
   your version can describe future changes. Never infer availability from
   main, Python `google-genai` or JavaScript `@google/genai`.
4. For model IDs, limits and retirements use a trusted Gemini API Docs MCP
   server if configured. Otherwise follow the [Gemini index](https://ai.google.dev/gemini-api/docs/llms.txt)
   to the relevant official Markdown. Check [Vertex AI](https://cloud.google.com/vertex-ai/generative-ai/docs/overview)
   separately. Use public queries only. Offline, use local `llms.txt` and
   source, flag uncertainty and keep working choices. Verify both provider
   support and a Dart wrapper for the exact route.

## Decide where credentials live

Never put a long-lived Gemini API key, service account key or privileged
bearer token in a distributed Flutter or web app. `--dart-define` and
`String.fromEnvironment` are not secret storage. Never log credentials,
sensitive prompts, full URLs with keys or raw error bodies.

- Read [Flutter and web](references/flutter-and-web.md) for a distributed
  app, session authentication and safe cancellation.
- Read [Vertex AI](references/vertex-ai.md) for Cloud projects, locations,
  OAuth and projectless Interactions. Never fall back to another provider.
- For a native trusted server or private CLI, start below.

## Make one Developer API request

Set `GOOGLE_GENAI_API_KEY` at runtime through server secret management.
Supply a model verified for Developer Interactions v1. This one-shot example
opts out of stored history. It expects one complete text output.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<String> firstRequest(String model) async {
  final client = GoogleAIClient.fromEnvironment(
    interactionsApiVersion: ApiVersion.v1,
  );
  try {
    final turn = await client.interactions.create(
      model: model,
      input: const InteractionInput.text('Suggest a garden name.'),
      store: false,
    );
    final text = turn.outputText;
    if (turn.status != InteractionStatus.completed ||
        turn.errors?.isNotEmpty == true || turn.hasFunctionCalls ||
        turn.modelOutputSteps.single.error != null ||
        text == null || text.trim().isEmpty) {
      throw StateError('Expected one complete answer');
    }
    return text;
  } finally {
    client.close();
  }
}
```

`fromEnvironment` reads the named native process variable. Override its name
with `envVarName`. Missing or empty values throw `StateError` and browsers
throw `UnsupportedError`. It does not discover a Cloud project or endpoint.
A bare `GoogleAIClient()` has no auth provider.

## Choose a constructor and lifetime

`GoogleAIClient.withApiKey(secret)` and `fromEnvironment` default to a
`key` query parameter. Prefer header placement for ordinary REST calls when
supported. Here the caller owns the returned client.

```dart
import 'package:googleai_dart/googleai_dart.dart';

GoogleAIClient forServer(String secret) => GoogleAIClient(
  config: GoogleAIConfig.googleAI(
    authProvider: ApiKeyProvider(secret, placement: AuthPlacement.header),
    interactionsApiVersion: ApiVersion.v1,
    retryPolicy: const RetryPolicy(maxRetries: 0),
    timeout: const Duration(seconds: 45),
  ),
);
```

- Developer `apiVersion` defaults to `v1beta`. Interactions uses
  `interactionsApiVersion ?? apiVersion`. Changing the former leaves
  model calls and BidiGenerateContent alone.
- `googleAI` fixes the Developer origin. For a trusted gateway use
  `withApiKey` with `baseUrl` or the general `GoogleAIConfig` constructor.
  Allowlist HTTPS origins and base paths. Omit credentials, query, fragment,
  version and resource suffix. Ordinary REST appends the versioned route.
  Query precedence runs from base to defaults to endpoint to request.
  Buffered auth preserves an existing matching key or auth header. Avoid
  competing sources and never pass through arbitrary client headers.
- Reuse one client per trust boundary. Close it at service shutdown after
  draining requests. Close an injected `httpClient` yourself. The SDK
  closes only its own HTTP client. Close owned Live sessions separately.
- `timeout` defaults to two minutes. Automatic continuation shares it
  across hops. Ordinary generation and SSE do not enforce it as an overall
  deadline here. Set an application timer, complete `abortTrigger` once
  and ignore late results. Transport support matters. See
  `googleai-dart-error-handling` before enabling additional retries.
