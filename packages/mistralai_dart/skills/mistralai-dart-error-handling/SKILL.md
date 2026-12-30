---
name: mistralai-dart-error-handling
description: >-
  Diagnose failures in Dart or Flutter requests using mistralai_dart.
  Use for MistralException, HTTP 401, 422, 429 or 503, retryAfter,
  unexpected retry counts, transport timeouts, cancellation, malformed
  responses or failing Chat and Responses SSE streams.
metadata:
  install-from: package
---

# Diagnose a failed Mistral call

Check imports, `pubspec.yaml`, the lockfile and the resolved community
client source. Match the README to that revision. Identify the operation,
transport and whether a response arrived. A sandbox denial, DNS error or
refused connection gives no evidence about the API key. Never ask for a
key or log raw headers, messages, documents or server errors.

## Identify the failure

Counts include the first attempt for persistent synthetic failures with
the default three retries and shortened delays. Read them as **Chat POST /
models GET / Chat stream / Responses stream**. Catch around iteration,
including HTTP failures before the first event.

| Symptom | Observed Dart behavior | Action |
| --- | --- | --- |
| Missing file input | `ValidationException` before dispatch | Inspect `fieldErrors` privately and fix the source. |
| Unsupported Responses continuation ID | `ArgumentError` before dispatch | Replay typed history instead. |
| 400 | `ApiException`, 1 / 1 / 1 / 1 | Check serialized options and model support. |
| 401 | `AuthenticationException`, 1 / 1 / 1 / 1 | Verify server auth selection and destination. |
| 403 | `ApiException`, 1 / 1 / 1 / 1 | Check workspace and permission. |
| 404 | `ApiException`, 1 / 1 / 1 / 1 | Check base path, resource and model. |
| 422 | `ApiException`, 1 / 1 / 1 / 1 | Correct the request shape or field values. |
| 429 | `RateLimitException`, 4 / 4 / 1 / 1 | Reduce concurrency and check limits and retry hints. |
| 500 or 503 | `ApiException`, 1 / 4 / 1 / 1 | Check availability and reconcile uncertain work. |
| Injected SDK or Dart async timeout | Original timeout, 1 / 4 / 1 / 1 | Check transport and overall deadlines. |
| Simulated DNS failure or refused loopback | `http.ClientException` including IO socket subtype, 1 / 4 / 1 / 1 | Check network, proxy and host. |
| Invalid JSON on buffered 200 | `FormatException`, one attempt | Check encoding and gateway response. Wrong JSON shapes can also throw `TypeError`. |
| In-flight stream abort | `AbortedException`, one attempt | Stop and discard the preview. |
| In-band SSE error | `StreamException` or typed Responses error, one attempt | Fail the turn even after visible output. |
| Truncated or malformed SSE | May end normally with partial or no text | Require terminal success and usable content. |

## Budget retries once

`RetryWrapper` runs inside the buffered interceptor chain for ordinary
HTTP requests and requests with a rebuild factory, including file uploads.
It retries 429 across methods. For 5xx, timeouts and supported connection
failures it retries GET, HEAD, OPTIONS, PUT and DELETE only. Cancellation
stops retries. Default backoff starts at one second, doubles with a
60-second limit and adds jitter where there is room.

A `Retry-After` integer or supported HTTP date can override the delay.
The wrapper floors waits at the initial delay and caps hints at twice
`maxDelay`. The final exception has a separate parser. Buffered 429s
populate nullable `DateTime` `retryAfter` from seconds or a string accepted
by `DateTime.parse`. A standard HTTP date can yield null there. The SSE
mapper handles integer seconds only. Never infer quota type from absence.

If your queue owns scheduling, use `RetryPolicy(maxRetries: 0)`. Avoid
stacked retries, repeated uploads or automatic model switches. Neither
Chat nor Responses streaming goes through the buffered interceptors.
They prepare auth, logging and HTTP error mapping separately. Never
replay visible output. Complete `abortTrigger` normally to stop local
iteration. An error on that future is ignored. Transport cancellation
depends on the HTTP client. Do not assume remote work stopped.
The buffered Chat and Responses create methods have no such parameter.
`MistralConfig.timeout` covers each HTTP attempt including buffered reads.
Streams use a startup timeout and a byte inactivity timeout that pauses
with the subscription. The SDK signals cancellation to abortable clients.
A separate caller timeout on a future alone does not abort the request.

On an inference 422, inspect `ApiException.validationError` privately.
Check `param` and each `detail` location. Historical and malformed errors
may have only raw details. Never log the full response or request.
Sensitive platform requests redact transport exceptions, retaining timeout
type and duration.

## Catch specific exceptions first

Run `dart pub add http`. This helper borrows a server client and classifies
one buffered request. Check the result separately before using it.
The one-minute window is a queue policy. Defer longer hints for review.

```dart
import 'dart:async' as async;
import 'package:http/http.dart' as http;
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> diagnose(MistralClient client, ChatCompletionRequest request) async {
  try {
    final result = await client.chat.create(request: request);
    return 'Inspect finish and content: ${result.finishReason}';
  } on AuthenticationException {
    return 'Check server authentication';
  } on RateLimitException catch (error) {
    final wait = error.retryAfter?.difference(DateTime.now());
    if (wait == null || wait <= Duration.zero ||
        wait > const Duration(minutes: 1)) {
      return 'Pause for limit review';
    }
    return 'Wait at least $wait before reconsidering';
  } on ApiException catch (error) {
    return 'HTTP ${error.statusCode}';
  } on ValidationException {
    return 'Check request fields';
  } on AbortedException {
    return 'Cancelled';
  } on TimeoutException {
    return 'SDK timeout';
  } on MistralException {
    return 'Other SDK failure';
  } on async.TimeoutException {
    return 'Transport or caller timeout';
  } on http.ClientException {
    return 'Transport failure';
  } on FormatException {
    return 'Invalid response format';
  } on ArgumentError {
    return 'Review request options';
  } on StateError {
    return 'Check client lifetime and state';
  }
}
```

Authentication and rate limit failures extend `ApiException`. Validation,
abort, SDK timeout and `StreamException` extend `MistralException` directly.
For streams, catch `StreamException` before the general SDK catch.
Do not log `partialData` or entire metadata. Ordinary malformed JSON
frames can be dropped. For Chat require `FinishReason.stop` for a text
answer. For Responses reject failed, incomplete and error events and
require a valid `ResponseCompletedEvent`. A text-done event is insufficient.
