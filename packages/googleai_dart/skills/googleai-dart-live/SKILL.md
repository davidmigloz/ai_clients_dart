---
name: googleai-dart-live
description: >-
  Build real-time Gemini voice sessions in Dart or Flutter with googleai_dart.
  Use for LiveClient BidiGenerateContent, interactions.live, Duplex, PCM,
  barge-in, turn detection, Live tokens and session recovery. For text SSE
  use googleai-dart-gemini. Excludes generic WebSocket work.
metadata:
  install-from: package
---

# Choose a Live session

Check the manifest, imports, lockfile and resolved
`package:googleai_dart/googleai_dart.dart` source, examples, tests and
migration notes. Confirm the installed version actually exports the route.
A migration from 14.x can describe newer code. Keep the existing backend,
version, model, credentials, deployment and retention policy.

| Need | API in this community client |
| --- | --- |
| BidiGenerateContent | `client.createLiveClient().connect` over WebSocket |
| Developer Live Interactions, especially Duplex | Read [Live Interactions](references/live-interactions.md) for v1beta setup, scoped tokens and events |
| One-way text streaming | Use Interactions SSE or GenerateContent with `googleai-dart-gemini` |

Check [current Live docs](https://ai.google.dev/gemini-api/docs/live) and
[Vertex AI](https://cloud.google.com/vertex-ai/generative-ai/docs/overview)
separately for route, model, region, rates and session limits. Use public
queries only. Offline, qualify support using local `llms.txt` and sources.
Never infer transport or token support from another SDK.

## Handle a Bidi turn

This example borrows a Developer client and owns its Live client and
session. Use a trusted native server with a key or a credential-free app
client and an explicit short-lived `accessToken`. Never ship a long-lived
key, service account or privileged bearer token. Keep tokens, URLs,
audio, transcripts and raw errors out of logs.

```dart
import 'dart:async' show Completer;
import 'package:googleai_dart/googleai_dart.dart';

Future<void> speak(GoogleAIClient client, Future<void> stop,
    void Function(List<int>) queue, void Function() flush,
    {String? accessToken}) async {
  final live = client.createLiveClient();
  var stopped = false;
  final cancelled = stop.then<Never>((_) {
    stopped = true;
    throw StateError('Stopped');
  });
  try {
    final session = await Future.any<LiveSession>([
      cancelled,
      live.connect(
        model: 'gemini-live-1',
        accessToken: accessToken,
        liveConfig: LiveConfig(
          generationConfig: LiveGenerationConfig.audioOnly(),
          realtimeInputConfig: RealtimeInputConfig.withVAD(
            activityHandling: ActivityHandling.startOfActivityInterrupts,
          ),
        ),
      ),
    ]);
    try {
      final done = Completer<void>();
      void fail(Object error) {
        if (!done.isCompleted) done.completeError(error);
      }
      final sub = session.messages.listen((message) {
        if (done.isCompleted) return;
        try {
          if (message is BidiGenerateContentServerContent) {
            if (message.interrupted == true) {
              flush();
            } else {
              for (final part in message.modelTurn?.parts ?? const <Part>[]) {
                if (part is InlineDataPart &&
                    part.inlineData.mimeType.startsWith('audio/pcm')) {
                  queue(part.inlineData.toBytes());
                }
              }
            }
            if (message.turnComplete == true) done.complete();
          } else if (message is GoAway) {
            fail(StateError('Server draining'));
          }
        } catch (error) {
          fail(error);
        }
      }, onError: fail, onDone: () => fail(StateError('Early close')));
      try {
        if (stopped) throw StateError('Stopped');
        session.sendText('Say hello.');
        await Future.any<void>([done.future, cancelled])
            .timeout(const Duration(seconds: 30));
      } finally {
        await sub.cancel();
      }
    } finally {
      await session.close();
    }
  } catch (_) {
    flush();
    rethrow;
  } finally {
    await live.close();
  }
}
```

`connect` awaits the setup acknowledgment. Subscribe immediately before
sending. Complete the stop future once on cancellation. Closing the dedicated
Live client in finally also cancels a pending connection. Stop capture and cancel mic subscriptions
on disposal. The caller closes the parent client. Drain successful audio
separately. `turnComplete` can precede playback completion.

- Feed `session.sendAudio` small mono signed PCM16 little-endian chunks at
  16 kHz, without WAV headers. Decode output using its MIME rate, typically
  24 kHz. Bound playback buffers. On interruption stop the player, clear
  scheduled and queued samples and invalidate stale callbacks immediately.
  Keep listening. Never treat `generationComplete` alone as the turn end.
- With automatic voice activity detection use `signalAudioStreamEnd()`
  when pausing capture. With automatic detection disabled, bracket speech
  with `signalActivityStart()` and `signalActivityEnd()`.
- On `GoAway` or disconnect, keep only a valid resumable handle from
  `SessionResumptionUpdate`. Invalidate it on a non-resumable update.
  If resumption was enabled, use `live.resume` with matching model,
  `resumptionToken`, configuration and valid credentials. Bound attempts.
  Never replay acknowledged audio or tool effects. Otherwise start fresh
  with consent. Handle setup and connection exceptions and errors on
  `messages`, including `LiveSessionClosedException`.

## Scope credentials to this route

On supported Developer v1beta and Vertex AI Bidi sessions, use
`session.sendContextUpdate(systemInstruction: const Content(parts: [TextPart('Be concise.')]))`
to change instructions. Omit tools to keep them. Pass `tools: const []`
to clear them. Updating either may invalidate the cached prompt prefix. On `gemini-live-1` with low, medium or high
thinking, declare a custom function during setup before adding custom tools.
Speech translation requires a Live Translate model and
`LiveGenerationConfig.translationConfig`.

Developer Bidi uses `apiVersion` (default v1beta). Native API keys go in
the socket query. `accessToken` overrides configured credentials and forces
the Developer constrained v1beta method. Use query placement for browsers.
A server can call `client.authTokens.create(authToken: AuthToken(...))`
on Developer v1beta. Restrict `bidiGenerateContentSetup` to the approved
`models/gemini-live-1` setup, set `uses: 1` and bound `newSessionExpireTime`
(start window) and `expireTime` (message lifetime). Pass only the checked
nonempty `token.name` via an authenticated app route. Renew on the server.

Project-scoped Vertex Bidi needs OAuth on a header-capable native transport,
a project and an appropriate location. The builder uses v1 for `ApiVersion.v1`
and v1beta1 otherwise. Verify the Cloud model separately. Never substitute
a Developer token. Bidi rejects `gemini-live-duplex-1`.
