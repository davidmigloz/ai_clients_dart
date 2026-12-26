# Developer Live Interactions

Verify `client.interactions.live` exists in the installed version.
The effective Interactions version must be Developer v1beta. A v1
Quickstart client needs a separate configuration. Options send `store: false`.
Use `LiveInteractionModel.live` (Gemini Live 1) for discrete input and
`LiveInteractionModel.duplex` (Gemini Live Duplex 1) for continuous audio.

## Open on a trusted native server

`start` opens a WebSocket with a server API key. Consume `receive()`
immediately. Wait for creation before sending. This single-turn example
borrows the client. Expose a Stop callback only while active.
Handle server cancellation and stream failures. Detach on every exit.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<void> ask(GoogleAIClient client, void Function() flush,
    void Function(String) transcript,
    void Function(Future<void> Function()? stop) bindStop) async {
  final session = await client.interactions.live.start(
    const LiveInteractionOptions(),
  );
  var sent = false;
  var received = false;
  var stopped = false;
  try {
    bindStop(() async {
      stopped = true;
      await session.cancel();
    });
    await for (final event in session.receive().timeout(
      const Duration(seconds: 30),
    )) {
      if (stopped) throw StateError('Stopped');
      switch (event.type) {
        case LiveInteractionEventType.interactionCreated:
          if (sent) throw StateError('Duplicate creation');
          session.input(const [TextContent(text: 'Say hello.')]);
          sent = true;
        case LiveInteractionEventType.outputAudioAppend:
          if (sent && event.data?.isNotEmpty == true) received = true;
        case LiveInteractionEventType.outputTranscriptDelta:
          transcript(event.text ?? '');
        case LiveInteractionEventType.outputInterrupted:
          received = false;
          flush();
        case LiveInteractionEventType.error ||
             LiveInteractionEventType.interactionCancelled ||
             LiveInteractionEventType.interactionRequiresReconnection:
          throw StateError('Turn interrupted or connection lost');
        default:
          if (received && event.isIdle) {
            await session.complete();
            return;
          }
      }
    }
    throw StateError('Missing turn boundary');
  } catch (_) {
    flush();
    if (!stopped) {
      try {
        await session.cancel();
      } catch (_) {
        // Preserve the original failure if the transport has already closed.
      }
    }
    rethrow;
  } finally {
    bindStop(null);
    await session.detach();
  }
}
```

`isIdle` marks a turn boundary. `complete` requests completion and waits
for acknowledgment. `cancel` requests remote cancellation. `detach` only
disconnects locally and discards buffered events. Keep cancellation
available to the controller and propagate timeouts and `GenieConnectionException`.
This one-shot flow abandons a disconnected turn. For recovery instead,
keep the interaction alive on a reconnection notice. After clean close,
reconnect explicitly by
session ID with matching options and valid auth. Don't use Bidi handles.

## Attach from an app

1. Authenticate and authorize the user on your backend. Use
   `live.create(options)` to obtain the ID and `live.createAuthToken(id,
   expireTime: deadline)` with a short UTC deadline. Check `authToken`
   and returned `expiresAt`. Protect the ID and scoped `auth_tokens/...`
   value. Revoke via `live.revokeAuthToken(id, token)` when appropriate.
2. On the credential-free app client call `live.connect(id, options:
   options, authToken: token)`. Wait for `interactionConnected`. Browsers
   require scoped credentials. Never send a Bidi token or a server key.
3. For WebSocket audio use `appendAudio` with even-length nonempty 16 kHz
   mono PCM16 chunks. Output audio events expose base64 `data`. Flush the
   matching stream immediately on `outputInterrupted`. For Live 1 use
   `activity(speaking: true)` then false only with manual VAD.
   `stopAudio()` pauses Live 1 capture. Duplex needs automatic VAD and
   continuous audio including silence. It rejects discrete `input`.
4. `connectWebRtc` attaches via WebRTC. Audio travels on media tracks.
   Supply a peer for local audio and use automatic VAD. Never call
   WebSocket PCM helpers on this transport.
