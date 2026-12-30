---
name: openai-dart-error-handling
description: >-
  Diagnose and fix openai_dart failures in Dart and Flutter. Use for 401,
  403, model_not_found, 429, insufficient_quota, RateLimitException,
  RetryPolicy, retryAfter, 5xx, RequestTimeoutException, http.ClientException,
  malformed JSON, aborted requests and streams that end early.
metadata:
  install-from: package
---

# Diagnose an openai_dart request

First determine whether an HTTP response arrived. A sandbox that blocks
network access cannot tell you whether a key, quota or model is valid.
Check the host, proxy and network permissions first. Never ask for a
secret or log keys, request bodies, raw error bodies or user prompts.

## Match the symptom to the next action

These are ordinary `client.responses.create` POST requests with the default
transport and retry policy unless indicated. Match the status and the
structured code together. For example, `model_not_found` can arrive as
either 403 or 404. Preserve the requested model until access is clear.

| Symptom | Catch | Action |
| --- | --- | --- |
| 400 | `BadRequestException` | Check `param`, input shapes and endpoint-specific fields. |
| 401 | `AuthenticationException` | Check server-side credential presence and the provider's expected auth header. |
| 403 | `PermissionDeniedException` | Check project, permissions and model access. |
| 404 | `NotFoundException` | Check base URL, resource ID, model and deployment. |
| 409 | `ConflictException` | Refresh state before deciding whether to resubmit. |
| 422 | `UnprocessableEntityException` | Correct invalid data before trying again. |
| Transient 429 | `RateLimitException` | Reduce concurrency. Check `retryAfter` and the SDK retry budget. |
| Quota or spend-limit 429 | `RateLimitException` | Resolve billing or limits. Never retry in a loop. |
| 5xx | `InternalServerException` | POST fails on the first attempt. Check whether work completed before resubmitting. |
| Request deadline | `RequestTimeoutException` | Check latency and `timeout`. POST is not replayed. |
| DNS failure or refused connection | `http.ClientException` | Check network access and DNS. This can escape the SDK exception hierarchy. |
| 200 with invalid JSON | `FormatException` | Check proxy routing and response format. Do not retry malformed data blindly. |
| Stream HTTP failure | Corresponding `ApiException` subtype | Catch around stream iteration. Streaming requests are never retried. |

## Fix a 429 without amplifying traffic

`RetryPolicy` defaults to three retries. A transient 429 can already mean
four attempts, even on POST. A server header of `x-should-retry: false`
prevents replay. Respect the server's retry hint. A hint over
twice `maxDelay` can end automatic retries early. Never add an unbounded
outer loop. For queued work, budget all attempts together.

The SDK skips retries for the structured permanent codes below and for
`type == 'insufficient_quota'`. A retry hint does not override them.
Classify from fields, never a substring of the human-readable message.

## Catch specific exceptions first

Run `dart pub add http` in the consumer before importing `package:http`.
The SDK's transitive dependency is insufficient. This handler returns a
diagnostic category for a server to route. Keep raw diagnostics private.

```dart
import 'package:http/http.dart' as http;
import 'package:openai_dart/openai_dart.dart';

Future<String> diagnose(OpenAIClient client, CreateResponseRequest request) async {
  try {
    final result = await client.responses.create(request);
    if (!result.isComplete) return 'Check status: ${result.status}';
    return 'Completed. Check for refusals and tool calls before using text.';
  } on RateLimitException catch (e) {
    const permanent = {
      'insufficient_quota',
      'credit_balance_exhausted',
      'organization_spend_limit_exceeded',
      'project_spend_limit_exceeded',
      'api_key_spend_limit_exceeded',
      'organization_usage_limit_exceeded',
    };
    if (e.type == 'insufficient_quota' || permanent.contains(e.code)) {
      return 'Review billing and limits. Do not retry.';
    }
    final delay = e.retryAfter;
    return delay == null ? 'Reduce load' : 'Reduce load. Wait at least $delay';
  } on AuthenticationException {
    return 'Check server authentication';
  } on ApiException catch (e) {
    if (e.code == 'model_not_found') return 'Check model name and access';
    return 'HTTP ${e.statusCode}, request ID ${e.requestId}';
  } on AbortedException {
    return 'Cancelled';
  } on RequestTimeoutException {
    return 'Check deadline and whether the operation completed';
  } on OpenAIException {
    return 'Other SDK failure';
  } on http.ClientException {
    return 'Check network, host and proxy';
  } on FormatException {
    return 'Check response encoding and JSON';
  }
}
```

`ApiException` exposes `statusCode`, `type`, `code`, `param`, `requestId`
and `body`. The sealed `OpenAIException` family also covers
`RequestTimeoutException`, `AbortedException`, `ConnectionException`,
`ParseException` and `StreamException`. Catching `ConnectionException` alone
can miss a raw HTTP client failure. The default HTTP client does not
enforce `OpenAIConfig.connectTimeout`. The request `timeout` applies per
buffered attempt. For SSE it covers the handshake and HTTP error body.
After successful headers, the idle timeout resets on each non-empty chunk,
including SSE comments. Use `abortTrigger` to stop an active stream.

## Diagnose truncated output

On Responses, watch for `ErrorEvent`, `ResponseFailedEvent` and
`ResponseIncompleteEvent` inside the stream. Text-only helpers discard
those events. Require a completed response before saving text. For Chat
Completions an inline SSE error throws `StreamException`. For full loops
and cancellation see `openai-dart-responses`.
