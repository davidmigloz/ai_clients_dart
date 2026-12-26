---
name: openai-dart-setup
description: >-
  Add and configure openai_dart in Dart and Flutter projects. Use for API keys,
  OPENAI_API_KEY, OpenAIClient, OpenAIConfig, custom base URLs, timeouts,
  Azure OpenAI, OpenAI-compatible providers, client lifetime, and connecting
  Flutter mobile, desktop or web apps through a backend.
metadata:
  install-from: package
---

# Set up openai_dart

## Choose the trust boundary first

- **Never put an OpenAI API key in a distributed Flutter or web app.**
  Keep it on your server. Authenticate the app to your own backend with
  the user's session. Follow [Flutter and web](references/flutter-and-web.md)
  before writing client code.
- **`--dart-define` is not secret storage.** Values read through
  `String.fromEnvironment` are compiled into the app. Limit any such
  experiment with secrets to your own local machine. Never distribute it.
- Never ask for a key or paste one into source, tests, logs or tracked files.
  Check presence without printing the value. Use mock HTTP for tests.
- On a trusted native server or CLI, prefer runtime configuration. Verify
  the destination before sending credentials, including any base URL override.

## Use the installed package

Check `pubspec.yaml` and `pubspec.lock` first. If missing, run
`dart pub add openai_dart`. Import `package:openai_dart/openai_dart.dart`.
The separate `dart_openai` package has a different API. Never mix their
imports, client constructors or request types.

Use the project's existing model and endpoint. For a new Responses request,
see `openai-dart-responses`. If another skill is missing, run
`dart run skills@ get` from the consumer project.

## Own one client per configuration

On native Dart, `OpenAIClient.fromEnvironment()` reads `OPENAI_API_KEY`.
It throws `StateError` for a missing or empty value and `UnsupportedError`
on web. It also honors `OPENAI_BASE_URL`, `OPENAI_ORG_ID` and
`OPENAI_PROJECT_ID`. Check configuration before making a request.

```dart
import 'dart:io';
import 'package:openai_dart/openai_dart.dart';

Future<void> serve(Future<void> Function(OpenAIClient) runServer) async {
  if (Platform.environment['OPENAI_API_KEY']?.isNotEmpty != true) {
    throw StateError('Configure OPENAI_API_KEY on the server');
  }
  final client = OpenAIClient.fromEnvironment();
  try {
    await runServer(client);
  } finally {
    client.close();
  }
}
```

Pass the client into handlers. Keep it alive until requests and streams
finish. Close it in `finally` or when the owning service is disposed.
Requests after `close()` throw `StateError`. When you inject an `httpClient`,
you own it and must close it separately. Do not close a borrowed client.

## Select the constructor

Use `withApiKey` for a secret supplied by a trusted server's secret manager.
Use `OpenAIConfig` when setting timeouts, an `AuthProvider` or retry limits.
These factories return clients the caller owns.

```dart
import 'package:openai_dart/openai_dart.dart';

OpenAIClient direct(String secret) => OpenAIClient.withApiKey(secret);

OpenAIClient compatible(String secret, Uri trustedApiRoot) {
  return OpenAIClient(
    config: OpenAIConfig(
      authProvider: ApiKeyProvider(secret),
      baseUrl: trustedApiRoot.toString(),
      timeout: const Duration(seconds: 45),
      retryPolicy: const RetryPolicy(maxRetries: 2),
    ),
  );
}
```

Pass the provider's API root, including its version path when required.
The SDK appends the resource path. Do not append `/responses` or
`/chat/completions` yourself. Use credentials intended for that host.
Check whether the provider implements Responses before choosing the API.

`timeout` defaults to ten minutes. The default HTTP client does not enforce
`connectTimeout`. For a separate connection limit, configure the underlying
HTTP transport. See `openai-dart-error-handling` before changing retries.

## Configure an Azure deployment

For deployment-based Azure routes, use the deployment URL supplied by the
operator. `AzureApiKeyProvider` sets the `api-key` header. Use the Azure
credential and API version for that deployment.

```dart
import 'package:openai_dart/openai_dart.dart';

OpenAIClient azure(Uri deployment, String version, String azureKey) {
  final root = deployment.replace(queryParameters: {
    ...deployment.queryParameters,
    'api-version': version,
  });
  return OpenAIClient(
    config: OpenAIConfig(
      authProvider: AzureApiKeyProvider(azureKey),
      baseUrl: root.toString(),
    ),
  );
}
```

Query parameters on `baseUrl` survive path construction. A request parameter
wins a name collision. `OpenAIConfig.apiVersion` sets the `OpenAI-Version`
header. It does not set Azure's `api-version` query parameter.

Run `dart analyze` after wiring the client. Verify paths and header names
with a mock transport. Never log authorization values.
