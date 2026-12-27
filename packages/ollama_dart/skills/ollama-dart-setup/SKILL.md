---
name: ollama-dart-setup
description: >-
  Connect a Dart or Flutter project to native Ollama with the community
  ollama_dart package. Use for OllamaClient configuration, OLLAMA_HOST,
  localhost from emulators or browsers, client lifetime, proxy routing,
  daemon identity and choosing between local and hosted inference.
metadata:
  install-from: package
---

# Connect to the intended Ollama server

For a new integration run `dart pub add ollama_dart` and import
`package:ollama_dart/ollama_dart.dart`. This community client connects
to an existing server. It does not install Ollama or download a model
on construction.

For an existing app, identify the integration first. Keep a working
OpenAI or Anthropic compatibility route, LangChain wrapper or CLI workflow
unless asked to change it. Python and JavaScript examples use different
constructors and defaults. Use this skill for the native Dart resources.

## Check three versions separately

1. Read the dependency constraints, `pubspec.lock` and the resolved path in
   `.dart_tool/package_config.json`. Check the installed public exports,
   README, CHANGELOG and MIGRATION at that release or Git revision.
   The 5.0.0 source tree can include unreleased host normalization,
   diagnostics and stream completion checks absent from the published tag.
2. On the approved daemon, read `(await client.version.get()).version`.
   Check its routes and feature support. A proxy may hide the version.
3. Match the exact model tag and digest on that server. Use
   `client.models.list()` and `client.models.show(request: ...)` to check
   the installation and capabilities. See `ollama-dart-models`.

Refresh guidance with `dart run skills@ get` after dependency changes.
`dart pub get` alone does not install skills. Selection depends on the
agent. Ollama's `launch` command configures other tools and is unnecessary.

## Keep requests inside the approved boundary

Identify where the app runs, where HTTP terminates and where inference
runs. Check the actual model and upstream policy before sending data.
Loopback, a private IP and a local tag are each insufficient evidence.
If local execution is required and any hop is unknown, stop. Explain
what needs confirmation. Never substitute Cloud or hosted web tools.

| Intended execution | Connect to | Verify |
| --- | --- | --- |
| Local model | `OllamaClient()` on the daemon host | Local weights and local execution |
| Cloud via daemon | Signed-in daemon and approved `:cloud` name | Account and permission to send inputs off device |
| Trusted self-hosted proxy | `withBaseUrl` or `OllamaConfig` | Fixed final HTTPS origin, path, authentication and upstream |
| Direct Ollama Cloud | `withApiKey` on a trusted server | Explicit `https://ollama.com` and hosted model name |

Never distribute Ollama Cloud keys, privileged proxy credentials or long-lived
bearer tokens inside a Flutter or web app. `--dart-define` and
`String.fromEnvironment` are not secret storage. Never log credentials,
sensitive URLs, prompts, model thinking or complete response bodies.
Never expose an unauthenticated daemon publicly.

- Read [Flutter and web](references/flutter-and-web.md) for device routing,
  transport policy and an authenticated app endpoint.
- Read [Cloud and remote](references/cloud-and-remote.md) before choosing
  credentials, a remote model or a proxy.

## Reuse the client

For an approved local daemon at `http://localhost:11434`, this program
checks reachability and reads the server version without inference.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> main() async {
  final client = OllamaClient();
  try {
    await client.heartbeat();
    final version = await client.version.get();
    if (version.version?.isNotEmpty != true) {
      throw StateError('Server did not report a version');
    }
  } finally {
    client.close();
  }
}
```

`heartbeat()` sends HEAD to the base root. It completes without a value.
`version.get()` uses GET `/api/version`. Neither proves a model is usable.
In an app, inject one client per configuration into handlers. Drain or
cancel active streams before closing. The owner calls `close()`. If you
pass `httpClient:`, its owner must close that transport separately.

## Choose a base URL once

- `OllamaClient.fromEnvironment()` reads `OLLAMA_HOST` on the VM. It
  does not pick up an API key. Web throws `UnsupportedError`.
- With the newer normalizer, blank selects the local default. Bare
  `box` means `http://box:11434`, `box:9000` keeps the port and bare
  `ollama.com` selects HTTPS. A scheme without a port uses its standard
  port. Use brackets for IPv6 with a port, for example `[::1]:11434`.
  Wildcards `0.0.0.0` and `::` map to `127.0.0.1` and `::1` respectively.
- Explicit `withBaseUrl`, `withApiKey` and `OllamaConfig(baseUrl: ...)`
  bypass that normalization. Supply a complete HTTP(S) URL. Exclude
  embedded credentials. Use `OllamaConfig` for an auth provider,
  timeouts or retry policy. Keep privileged configuration server-side.
- These resources append paths like `/api/chat` to any proxy prefix.
  Omit `/api` and `/v1` from the base. Verify the resulting route with
  a mock transport before sending private inputs.
