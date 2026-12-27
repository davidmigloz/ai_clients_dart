# Track a requested model operation

Confirm the exact daemon, tag, digest or source, destination, permissions
and side effects before starting. Check disk and network budgets.

| Operation | Consequence |
| --- | --- |
| `pullStream` | Downloads layers and may change the artifact behind a tag. |
| `createStream` | Creates or replaces a model and can implicitly pull a missing base. |
| `copy` | Adds a destination name. Check for collisions first. |
| `pushStream` | Publishes model data to a registry. Verify namespace, disclosure and license. |
| `client.blobs` upload | Transfers file contents into the server's store. Verify source and digest. |
| `delete` | Removes a model from that server and may disrupt other users. |

Buffered mutations can retry automatically on 429. DELETE can also retry
on 5xx, timeouts and eligible transport failures. For one approved attempt
use a dedicated client with
`OllamaConfig(retryPolicy: RetryPolicy(maxRetries: 0))` and the approved
base URL. Streams bypass these retries.

Never retry a mutation blindly. Cancellation can leave partial downloads
or completed work. Reconcile inventory before considering another attempt.

## Pull only with explicit approval

The caller supplies the approved client and exact tag. Use the same
consumer for create or push. It must see a successful end of iteration.
Never use `firstWhere` to declare create successful.

```dart
import 'package:ollama_dart/ollama_dart.dart';

Future<void> track(Stream<StatusEvent> events,
    void Function(String, double) layerProgress) async {
  String? last;
  await for (final event in events) {
    last = event.status;
    final digest = event.digest;
    final bytes = event.completed;
    final total = event.total;
    if (digest != null && digest.isNotEmpty && total != null && total > 0 &&
        bytes != null && bytes >= 0 && bytes <= total) {
      layerProgress(digest, bytes / total);
    }
  }
  if (last != 'success') throw StateError('Missing final success');
}

Future<void> approvedPull(OllamaClient client, String tag, Future<void> stop,
    void Function(String, double) progress) {
  return track(client.models.pullStream(
    request: PullRequest(model: tag),
    abortTrigger: stop,
  ), progress);
}

Future<void> main() async {
  // Synthetic create. The nested pull succeeds, then the build fails.
  Stream<StatusEvent> fixture() async* {
    yield const StatusEvent(digest: 'layer', completed: 0, total: 0);
    yield const StatusEvent(digest: 'layer', completed: 2, total: 4);
    yield const StatusEvent(status: 'success');
    throw const StreamException(message: 'Build failed');
  }

  final fractions = <double>[];
  try {
    await track(fixture(), (_, fraction) => fractions.add(fraction));
    throw StateError('Accepted intermediate success');
  } on StreamException {
    if (fractions.single != 0.5) throw StateError('Bad layer progress');
  }
}
```

Values are snapshots per digest. Do not add successive completed values
or report an overall percentage from one layer. Missing counts mean
indeterminate progress.

In the newer client, pull and push end on `status == 'success'`.
Create waits through EOF. A later error fails the operation. Even a
malformed nonblank final line can invalidate a preceding success.
Published 5.0.0 lacks these stricter EOF checks. Verify the resolved
stream implementation before relying on them. Check the resulting
artifact independently if completion is uncertain.
