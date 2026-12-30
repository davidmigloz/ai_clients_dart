---
name: ollama-dart-models
description: >-
  Inspect and manage models with client.models in ollama_dart for Dart
  or Flutter. Use for missing model tags on a server, installed versus
  running models, capabilities, context, KeepAlive, loading and unloading,
  or progress from pullStream, createStream and pushStream.
metadata:
  install-from: package
---

# Diagnose a missing or unsuitable model

Start with read-only checks. Never automatically pull a missing model,
overwrite a tag, publish, unload a shared model or delete files as a fix.
A reachable server can be the wrong server.
Newer revisions accept `abortTrigger` on buffered model operations and
version checks. Cancellation cannot guarantee rollback. Inspect state
before retrying a change.

1. Check `pubspec.lock`, resolved exports and matching release docs.
   Compare `client.config.baseUrl` privately with the intended destination,
   including any proxy prefix. Check the app's network namespace and
   `OLLAMA_HOST` if using `fromEnvironment()`. Stop on a mismatch.
2. On the approved daemon check `client.version.get()` and
   [list](https://docs.ollama.com/api/tags) installed tags. Match the
   full tag and verify the digest where available. Prefixes can select
   a different variant. Ask which artifact is intended if absent.
3. [Running models](https://docs.ollama.com/api/ps) show residency.
   An installed model can be unloaded. Compare digests when tags move.
4. Use `show` for advertised capabilities and metadata. Check the exact
   model, runner and operation against that server version. Missing fields
   are inconclusive. A model can support chat without supporting tools.

## Inspect without loading

Pass an exact listed tag on a trusted daemon to this helper. The caller
owns the client. Keep metadata private.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<(ModelSummary, ShowResponse, RunningModel?)> inspect(
    OllamaClient client, String tag) async {
  final installed = (await client.models.list()).models;
  if (installed == null) throw StateError('No model inventory');
  final matches = installed.where((m) => m.name == tag || m.model == tag);
  if (matches.length != 1) throw StateError('Check host and exact tag');
  final model = matches.single;
  if (model.remoteHost != null || model.remoteModel != null) {
    throw StateError('Remote model needs review');
  }
  final details = await client.models.show(request: ShowRequest(model: tag));
  if (details.remoteHost != null || details.remoteModel != null) {
    throw StateError('Check inference destination');
  }
  final running = (await client.models.ps()).models;
  if (running == null) throw StateError('No residency information');
  final resident = running.where((m) => m.name == tag || m.model == tag);
  return (model, details, resident.isEmpty ? null : resident.single);
}
```

Read `details.capabilities`, `details.modelInfo` and `details.thinking`.
Check `remoteHost` and `remoteModel` as warnings. Their absence cannot
establish locality. A signed-in daemon may forward `:cloud` requests
and a private proxy may forward elsewhere. Verify the execution policy
before sending inputs. For local-only tasks stop if unsure.

## Diagnose latency and context separately

- Check `RunningModel.runner`, `contextLength`, `expiresAt` and `sizeVram`
  where reported. An architecture maximum in `modelInfo` may exceed the
  configured limit. Newer checkouts expose `ShowResponse.servingContextLength`
  on some local configurations. Check for a positive value. The published
  5.0.0 tag lacks that getter.
- Larger [context windows](https://docs.ollama.com/context-length) need
  more memory. Review input length, output reserve, `ModelOptions.numCtx`
  and concurrent work before requesting changes to a shared server.
- A cold start can increase `loadDuration`. Client timeouts bound waiting.
  Model idle expiry controls residency. Changing one cannot guarantee
  the other. Avoid guessing hardware requirements.

## Change residency only on request

For a confirmed private local model, an empty Generate request can load
the model. Setting `keepAlive` to zero requests unloading. This helper
checks for a lifecycle event instead of accepting it as a text answer.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> setResidency(OllamaClient client, String tag,
    {required bool unload}) async {
  final reply = await client.completions.generate(
    request: GenerateRequest(
      model: tag,
      keepAlive: unload
          ? const KeepAlive.number(0)
          : const KeepAlive.duration('5m'),
    ),
  );
  final expected = unload ? DoneReason.unload : DoneReason.load;
  if (reply.done != true || reply.doneReason != expected) {
    throw StateError('Check actual residency with ps');
  }
}
```

Confirm the result with `ps()`. The [keep-alive setting](https://docs.ollama.com/faq)
accepts duration strings or numeric seconds. A negative value requests
indefinite residency. Consider memory pressure and other users.

For explicitly requested changes read [model operations](references/model-operations.md).
Progress is per layer. Pull and push end at success. For create, consume
through EOF and require final success. An implicit pull can succeed first
and the actual create can still fail.
