---
name: googleai-dart-error-handling
description: >-
  Diagnose googleai_dart failures in Dart and Flutter. Use for GoogleAIException,
  401, 403, 429, RateLimitException, RetryPolicy, retryAfter, timeouts, aborted
  generation, malformed JSON, early SSE EOF or Live disconnects. Excludes
  unrelated HTTP clients and Gemini CLI errors.
metadata:
  install-from: package
---

# Diagnose the failed operation

Check the manifest, imports, lockfile and resolved
`package:googleai_dart/googleai_dart.dart` source and tests first. Identify
the exact backend, endpoint, version, model, credential type, deployment,
retention and whether output or side effects already occurred. Preserve
working choices. Check [Developer](https://ai.google.dev/gemini-api/docs)
and [Cloud](https://cloud.google.com/vertex-ai/generative-ai/docs/overview)
availability separately with public queries. Offline, use local `llms.txt`
and state uncertainty. A sandbox network failure proves nothing about a key.

## Match the symptom

| Symptom | Observed Dart behavior | Action |
| --- | --- | --- |
| Missing upload source | `ValidationException.fieldErrors` before transport | Fix fields. Other local checks can throw `ArgumentError` or `UnsupportedError`. |
| HTTP 400 | `ApiException.statusCode == 400` | Check schema, model, API version and backend restrictions. Some adapters synthesize this locally. |
| HTTP 401 | `AuthenticationException` | Check credential presence, type, expiry and destination on the server. |
| HTTP 403 | `ApiException` | Check IAM, API enablement, project and regional access. |
| HTTP 404 | `ApiException` | Verify route, resource ownership, model ID and retirement. |
| HTTP 429 | `RateLimitException` | Check quota and bursts. Reduce concurrency and honor delays. |
| HTTP 500 or 503 | `ApiException` | Budget safe retries. A POST may already have run. |
| DNS failure or refused connection | Buffered transport can become `ApiException(0)`. SSE can surface `http.ClientException` or native `SocketException`. | Check network, DNS, gateway and proxy. Zero is not an HTTP response. |
| Malformed 200 JSON | `FormatException` on invalid buffered JSON | Check upstream content type and proxy. Wrong shapes can also throw type errors. |
| Deadline | SDK `TimeoutException` has `timeout` and `elapsed` durations. Raw async timeouts can escape streams or become buffered status zero. | Check transport and operation deadline separately. |
| Stop | `AbortedException` has `stage` and `correlationId` | Discard partial state. Don't retry. |
| HTTP failure before SSE | Status mapping as above, thrown during iteration | Catch around the whole loop. |
| In-band error | Interactions `ErrorEvent` vs GenerateContent `StreamException` | Fail even after visible deltas. |
| Early EOF | Plain stream can end silently | Require successful terminal status or selected candidate finish. |
| HTTP success, blocked output | Prompt feedback, safety finish or failed step | Respect safety. Never parse empty or partial text. |
| Interrupted long decode | `InteractionContinuationInterruptedException` may expose `partialInteraction` | Roll back to a safe checkpoint. Protect tokens. |
| Live close | Bidi can emit `LiveSessionClosedException` then done. Live Interactions can throw `GenieConnectionException`. | Stop playback, check setup and resume only if supported. |

## Count attempts before adding retries

These are maximum sends for persistent responses under default policy
with ordinary buffered requests and plain SSE. Exclude continuation,
explicit reconnects and outer application retries.

| Failure | Generation POST | GET | SSE |
| --- | ---: | ---: | ---: |
| 429 | 4 | 4 | 1 |
| 5xx | 1 | 4 | 1 |
| Retryable transport failure | 1 | 4 | 1 |

`RetryPolicy` defaults to three retries. The wrapper retries 429 even on
POST. It limits 5xx and eligible transport retries to GET, HEAD, OPTIONS,
PUT and DELETE. Ordinary streams bypass it. Use `maxRetries: 0` when the
backend queue owns retries. Bound concurrency and total time. Never replay
visible output, payments or tool effects blindly.

The wrapper accepts Retry-After seconds or HTTP dates. It floors response
delays at `initialDelay` and caps server hints at twice `maxDelay` before
jitter. The exception's `retryAfter` is a nullable **DateTime**, populated
from integer seconds. Respect longer provider limits in scheduling. Check
quota before resubmitting. Avoid parsing messages as stable error codes.

## Catch specific failures first

Run `dart pub add http` for this example. The caller owns the client.
Use sanitized categories. Never log exception strings, keys, prompts,
URLs, raw bodies, session handles or full metadata.

```dart
import 'dart:async' as async;
import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;

Future<String> diagnose(Future<void> Function() operation) async {
  try {
    await operation();
    return 'Check application-level completion';
  } on RateLimitException catch (e) {
    final until = e.retryAfter;
    return until == null ? 'Check quota' : 'Back off until ${until.toUtc()}';
  } on AuthenticationException {
    return 'Check server authentication';
  } on ApiException catch (e) {
    return e.statusCode == 0 ? 'Check transport' : 'HTTP ${e.statusCode}';
  } on ValidationException {
    return 'Check input fields';
  } on AbortedException {
    return 'Cancelled';
  } on TimeoutException {
    return 'SDK deadline';
  } on InteractionContinuationInterruptedException {
    return 'Check last durable checkpoint';
  } on GoogleAIException {
    return 'Other SDK failure';
  } on async.TimeoutException {
    return 'Application or transport deadline';
  } on http.ClientException {
    return 'HTTP transport failure';
  } on FormatException {
    return 'Invalid response';
  }
}
```

On native platforms also handle `dart:io` socket errors at the platform
boundary. `ApiException` carries `message`, `details` and optional
`requestMetadata` and `responseMetadata`. Allowlist only safe diagnostics.
Use `requestMetadata?.correlationId` to correlate requests.

The two-minute default `timeout` bounds automatic continuation across hops.
Ordinary generation may outlive it. Use a timer with `abortTrigger`.
A transport ignoring abort can still complete. Guard against stale results.
For Interactions require a completed final hop without errors. For
GenerateContent require a valid `FinishReason.stop` for ordinary text.
See `googleai-dart-gemini` for replay rules. Distinguish Bidi
`LiveConnectionException`, `LiveSessionSetupException` and later
`LiveSessionException`. See `googleai-dart-live` for teardown.
