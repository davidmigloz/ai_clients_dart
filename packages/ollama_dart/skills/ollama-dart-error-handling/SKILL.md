---
name: ollama-dart-error-handling
description: >-
  Diagnose failed ollama_dart calls in Dart or Flutter. Use for native
  Ollama HTTP errors, retry counts, RateLimitException, connection
  failures, sign-in diagnostics, timeouts, cancellation, malformed JSON
  or a chat, generation or model stream that ends early.
metadata:
  install-from: package
---

# Diagnose a failed Ollama request

Check `pubspec.lock`, resolved exports and the matching migration guide.
Identify the actual endpoint, server version, model tag or digest and
whether bytes arrived. Never infer a credential issue from a connection
failure. Never switch a local-only workload to Cloud for diagnosis.

The source tree marked 5.0.0 includes unreleased diagnostic, deadline and
stream completion changes. Check the installed implementation before
depending on newer fields or exceptions.

## Classify the symptom

For the newer implementation, these are total attempts for **buffered Chat POST / model list GET /
Chat stream** with persistent synthetic failures and three retries
available. Catch stream errors around iteration. The published 5.0.0 tag
checks HTTP errors starting at 400 and lacks these header deadlines.

| Symptom | Observed Dart behavior | Action |
| --- | --- | --- |
| Refused connection or simulated DNS failure | `http.ClientException`, 1 / 4 / 1 | Check daemon, device loopback, DNS and proxy. |
| Unfollowed redirect | `ApiException` on returned 3xx, 1 / 1 / 1 | Verify the final route. Never forward secrets manually. |
| 400 | `ApiException`, 1 / 1 / 1 | Check serialized options, input limits and model capability. |
| 401 | `AuthenticationException`, 1 / 1 / 1 | Distinguish daemon sign-in from direct hosted credentials. |
| 403 | `ApiException`, 1 / 1 / 1 | Check permissions and disabled cloud features. |
| 404 | `ApiException`, 1 / 1 / 1 | Check host, duplicated `/api`, version and exact installed tag before considering a pull. |
| 429 without a hint | `RateLimitException`, 4 / 4 / 1 | Reduce concurrency and check rate limits. |
| 500 or 503 | `ApiException`, 1 / 4 / 1 | Check overload and queue capacity. Verify outcome before resubmitting. |
| Header timeout | SDK `TimeoutException`, 1 / 4 / 1 | Separate cold starts from stalled transport. |
| Malformed JSON on 200 | `FormatException` buffered, one attempt | Check encoding and proxy response type. |
| NDJSON `error` after 200 | `StreamException`, one attempt | Discard the incomplete turn. |
| Clean EOF without completion | Newer client throws `StreamException` | Check terminal events even on older clients that can finish silently. |
| Caller abort on supported methods | `AbortedException` | Stop and discard provisional output. |

A returned HTTP 400 is distinct from the SDK's `ValidationException`.
If an error body cannot be decoded, the newer client retains the HTTP
status and omits the body details. A valid JSON value of the wrong shape may cause a Dart type error.
NDJSON can skip malformed JSON or non-object lines. Chat and Generate
require `done == true`. A `length` stop is a truncated answer. Pull and
push terminate at success. Create must reach EOF after final success.
Never replay visible output or repeat side effects on a stream failure.

## Budget retries and timeouts once

Buffered `http.Request` attempts retry 429 across methods. For 5xx,
timeouts and eligible transport failures the wrapper requires GET, HEAD,
OPTIONS, PUT or DELETE. Streaming bypasses it. Defaults include a one-second
initial delay, exponential backoff, jitter and a 60-second `maxDelay`.
Set `RetryPolicy(maxRetries: 0)` in `OllamaConfig` if a queue owns retries.
Avoid stacking retry loops.

A cross-origin browser request can hide `Retry-After` unless a trusted
server or proxy sends `Access-Control-Expose-Headers: Retry-After`.
Without a visible header, expect a null deadline and normal backoff.
Set `RetryPolicy(maxRetries: 0)` to avoid retrying without guidance.

The wrapper accepts visible `Retry-After` integer seconds or a supported HTTP
date. It floors waits at the initial delay and caps 5xx waits at twice
`maxDelay`. In the newer client a 429 hint above that limit stops retries
immediately (1 / 1 / 1 if present on the first attempt). Both buffered
and streaming failures preserve the deadline as a nullable `DateTime`
in `retryAfter`, including past dates. Reschedule at or after that time.
HTTP waits over 2,147,483,647 ms also stop retries on all platforms.
An interrupted or stalled 429 body retains the rate limit without partial
details. Explicit caller cancellation takes precedence.
An integer too large to represent safely stops retries with a null
deadline. Check the limit before resubmitting.
Older clients may lose HTTP dates. Buffered diagnostics also retain
legacy ISO timestamps. Avoid relying on these for retry scheduling.
Check [server errors](https://docs.ollama.com/api/errors) before retrying.

In the newer client `OllamaConfig.timeout` defaults to five minutes.
Buffered credential lookup and each attempt have separate deadlines.
Headers and body share the attempt deadline. Streams time out during
startup or gaps between nonempty byte chunks. Pauses suspend the idle
timer. Bound total wall time separately.

## Catch specific exceptions first

Run `dart pub add http` before importing `package:http`. This helper
borrows a client and classifies a stream without displaying private data.

```dart
import 'dart:async' as async;
import 'package:http/http.dart' as http;
import 'package:ollama_dart/ollama_dart.dart';

Future<String> diagnose(OllamaClient client, ChatRequest request,
    async.Future<void> stop) async {
  try {
    ChatStreamEvent? last;
    await for (final event in client.chat.createStream(
      request: request, abortTrigger: stop,
    )) {
      last = event;
    }
    return last?.done == true && last?.doneReason == DoneReason.stop
        ? 'Check answer or tool calls'
        : 'Review incomplete or unexpected stop';
  } on AuthenticationException {
    return 'Check identity and destination';
  } on RateLimitException catch (e) {
    final delay = e.retryAfter?.difference(DateTime.now());
    if (delay == null || delay.isNegative) return 'Review rate limits';
    return 'Wait at least $delay';
  } on ApiException catch (e) {
    return 'HTTP ${e.statusCode}';
  } on ValidationException {
    return 'Review request fields';
  } on AbortedException {
    return 'Cancelled';
  } on StreamException {
    return 'Stream failed';
  } on TimeoutException {
    return 'SDK deadline exceeded';
  } on OllamaException {
    return 'Other SDK failure';
  } on http.ClientException {
    return 'Check transport';
  } on FormatException {
    return 'Check encoding';
  }
}
```

Authentication and rate limit failures extend `ApiException`. The SDK
timeout differs from `async.TimeoutException`. Transport exceptions can
escape the hierarchy. Check the actual platform and injected client.

The newer client accepts `abortTrigger` on buffered calls including
`chat.create` and `models.list`. Published 5.0.0 lacks these parameters.
Completing the future stops waiting locally. Check the server state before
retrying any mutation. With newer `AbortionStage` diagnostics, buffered
cancellation can report `beforeRequest` during credential lookup or backoff,
`duringRequest` waiting for headers or `duringResponse` reading the body.
Streams report `duringStream` even while waiting for headers.

Newer `AuthenticationException.signinUrl` can contain an untrusted hint.
Never auto-open or log it. On this newer revision, diagnostic URIs strip user information, query
and fragment but retain paths. Avoid logging sensitive URLs, headers,
credentials, prompts, thinking, exceptions, `partialData` or raw bodies.
Prefer approved operation names, status codes and timings.

Filter SDK log records before attaching sinks. Published 5.0.0 can log
raw URLs and error text via `ollama_dart` and `Ollama.HTTP`. Its inline
stream error logging can bypass the configured client log level.
