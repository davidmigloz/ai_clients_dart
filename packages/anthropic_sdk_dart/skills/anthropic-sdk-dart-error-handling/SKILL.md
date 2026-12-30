---
name: anthropic-sdk-dart-error-handling
description: >-
  Diagnose failed anthropic_sdk_dart calls in Dart or Flutter. Use for
  Claude HTTP errors (400, 401, 403, 413, 429, 529), RateLimitException,
  retryAfter, timeouts, cancellation, connection failures, malformed JSON
  or a Messages stream that fails or ends early.
metadata:
  install-from: package
---

# Diagnose a failed Claude request

Check `pubspec.lock` and the resolved community client's source. Identify
the operation and transport first. Was there an HTTP response? A blocked
sandbox, DNS failure or refused connection says nothing about credentials,
model access or billing. Check routing, proxy settings and network permissions.
Never request secrets or log credentials, prompts, headers or raw errors.

## Classify the failure

These observations use the standard client with synthetic responses and a
closed loopback port. Counts include the initial attempt, with three retries
available and persistent failures. Read counts as **Messages POST / models
GET / Messages SSE**. For SSE, catch around iteration, including failures
before the first event.

| Symptom | Observed Dart behavior | Action |
| --- | --- | --- |
| Sampling parameter under `2026-10-21` | `ValidationException` before dispatch | Inspect `fieldErrors` and correct the request. |
| HTTP 400 | `ApiException`, 1 / 1 / 1 | Check the wire shape, version, model restrictions and reported limits. |
| 401 | `AuthenticationException`, 1 / 1 / 1 | Check server credential selection, expiry and destination. |
| 403 | `ApiException`, 1 / 1 / 1 | Check workspace, scopes and model access. |
| 404 | `ApiException`, 1 / 1 / 1 | Verify route, resource ID and model availability. |
| 413 | `ApiException`, 1 / 1 / 1 | Reduce encoded request size. |
| 429 | `RateLimitException`, 4 / 4 / 1 | Reduce concurrency. Check retry hints and spend limits. |
| 500, 503 or 529 | `ApiException`, 1 / 4 / 1 | Treat 529 as overload. Check whether work completed before resubmitting. |
| Header timeout | SDK `TimeoutException`, 1 / 4 / 1 | Review latency and the total deadline. |
| In-flight `abortTrigger` | `AbortedException`, 1 / 1 / 1 | Stop work and discard partial output. |
| Simulated DNS failure or refused connection | `http.ClientException`, 1 / 4 / 1 | Check the host and network. |
| Invalid JSON body on buffered 200 | `FormatException`, one attempt | Check proxy response and encoding. |
| In-band SSE failure | Raw `ErrorEvent`, one attempt | Fail the turn even after visible text. |
| Malformed nonempty SSE delta JSON | `FormatException` during iteration | Discard partial output. |
| Clean EOF before `message_stop` | `finalMessage()` throws `StateError` | Mark the preview unfinished. |

## Budget attempts once

`RetryPolicy` defaults to three retries with a one-second initial delay,
exponential backoff, jitter and a 60-second `maxDelay`. The buffered wrapper
retries 429 across methods. For 5xx, timeout and connection failures it
requires GET, HEAD, OPTIONS, PUT or DELETE. Cancellation ends retrying,
including during backoff. Streaming bypasses this wrapper.

A valid `retry-after-ms` wins over `Retry-After` (seconds, including
fractions, or a supported HTTP date). The wrapper floors the wait at
`initialDelay` and caps server hints at twice `maxDelay`. Even a longer
hint or `x-should-retry: false` did not stop retries. It does not inspect
quota codes. When a queue must honor longer delays or classify errors first,
set `RetryPolicy(maxRetries: 0)` and implement one bounded policy there.
Check [Claude API errors](https://platform.claude.com/docs/en/api/errors)
before scheduling work. A spend cap can require intervention. A missing
hint alone does not establish a cause.

## Catch specific failures first

Run `dart pub add http` before importing `package:http`. This server helper
borrows a client. It classifies failures for the caller. A successful return
still needs application checks on `stopReason` and content.

```dart
import 'dart:async' as async;
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;

Future<String> diagnose(AnthropicClient client, MessageCreateRequest request,
    async.Future<void> stop) async {
  try {
    final message = await client.messages
        .createStream(request, abortTrigger: stop)
        .finalMessage();
    return 'Inspect turn: ${message.stopReason}';
  } on AuthenticationException {
    return 'Check server authentication';
  } on RateLimitException catch (e) {
    if (e.errorCode == 'enforced_spend_limit_reached') {
      return 'Spend cap reached. Pause until access resumes';
    }
    final delay = e.retryAfter?.difference(DateTime.now());
    if (delay == null || delay.isNegative) return 'Review rate and spend limits';
    return 'Review limits and wait at least $delay';
  } on ApiException catch (e) {
    return e.statusCode == 529 ? 'Overloaded' : 'HTTP ${e.statusCode}';
  } on ValidationException {
    return 'Check request fields';
  } on AbortedException {
    return 'Cancelled';
  } on TimeoutException {
    return 'SDK deadline exceeded';
  } on AnthropicException {
    return 'Other SDK failure';
  } on http.ClientException {
    return 'Check transport';
  } on FormatException {
    return 'Check response format';
  } on MessageStreamFailure {
    return 'Provider stream error';
  } on StateError {
    return 'Check stream completeness and client lifetime';
  }
}
```

`AuthenticationException` and `RateLimitException` extend `ApiException`.
`retryAfter` is a nullable `DateTime`. The SDK timeout is distinct from
`async.TimeoutException`. `MessageStreamFailure` extends `StateError`
outside `AnthropicException`. `collectText()` and `textDeltas()` also
surface in-band errors but can return partial text on clean early EOF.
Use `anthropic-sdk-dart-messages` for single-subscription finalization.

For `ApiException`, inspect `statusCode` (int), `details` (`List<Object>`,
often containing the provider error type), and nullable `errorDetails`
(`Map<String, dynamic>`). `errorCode` is a nullable String from
`error.details.error_code`. `requestMetadata` (`RequestMetadata?`) can be
absent on SSE. Its correlation ID is local. `responseMetadata`
(`ResponseMetadata?`) supplies `requestId` (`String?`), preferring `request-id`
over body `request_id`. Retain only approved diagnostic fields. Never
serialize whole exceptions, metadata, or body excerpts. Treat resumption
and fallback credit tokens as sensitive even though the SDK filters echoed
request tokens from error diagnostics. A timeout can consume a single-use
thread credit. Avoid blind retries.
