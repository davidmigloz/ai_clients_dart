# December 30 regression checks

For [#859](https://github.com/davidmigloz/ai_clients_dart/issues/859), rerun
the [incident matrix](../api-alignment-2026-12-25/regressions.md) against
92ae77a8 and compare the same checkout of openai_dart. All Anthropic paths
below are relative to test/unit. Fixtures use synthetic data.

| Risk | Evidence and decision |
| --- | --- |
| Cancellation, timeouts and retries | resources/streaming_cancellation_test.dart and configured_timeout_test.dart cover idle reads and stalls. Both clients time raw chunks (#850). Keep the Claude abort signal, early cancellation and single streaming attempt. Retain the buffered retry policy. See resources/fallback_credit_test.dart for the difference between retrying a 429 and starting a new turn. |
| IDs, credentials and transfers | resources/http_error_metadata_test.dart, streaming_http_error_metadata_test.dart and credential_error_redaction_test.dart cover malformed errors and provider ID propagation. Keep Claude request-id precedence, multipart boundaries for Files and Skills and endpoint-specific Accept. #863 adds scalar and structured fallback credit echoes including SSE, JSONL and Bedrock, alongside the existing resumption protections. |
| Selectors and replay | resources/required_betas_test.dart, api_version_migration_test.dart, text_citation_presence_test.dart and tool_result_content_wire_test.dart exercise beta composition, explicit legacy behavior, missing citations and nested tool input. Claude accepts multiple flags. A thread keeps its initial set. #863 prevents conflicting automatic resumption on credit redemption. |
| Framing | utils/sse_parser_test.dart and resources/message_stream_error_regression_test.dart exercise late event names, bare fields, blank lines, byte splits, EOF, raw session errors, typed pings and invalid deltas before a valid stop. Ten new cases failed with the original parser. Keep validation after message_stop. |

The five OpenAI suites linked above passed 146 tests at the freeze.
A supplemental comparison after [#855](https://github.com/davidmigloz/ai_clients_dart/pull/855)
at 8f155917 found the same field loss here. These 18 OpenAI tests also passed.

```sh
cd packages/openai_dart
dart test --reporter=failures-only test/unit/utils/streaming_{boundaries,parser}_test.dart test/unit/client/http_timeout{,_io}_test.dart
```

The [Rust fixtures](https://github.com/anthropics/anthropic-sdk-rust/blob/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c/src/streaming/tests/sse.rs#L55-L90),
[TypeScript parser](https://github.com/anthropics/anthropic-sdk-typescript/blob/36669d1d1fb1e2fc17c687b97b3cf6291d5ee919/src/core/streaming.ts#L251-L283)
and [Python decoder](https://github.com/anthropics/anthropic-sdk-python/blob/d95e7cfb36b3e0096bb969283ec6e069e849c8b1/src/anthropic/_streaming.py#L402-L436)
preserve empty fields and remove at most one ASCII space. Follow
[Rust dispatch](https://github.com/anthropics/anthropic-sdk-rust/blob/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c/src/streaming/events.rs#L374-L380)
for empty non-error data. Messages surfaces named errors even without a payload.
Retain Dart's public JSON ping and unnamed object support, final record at EOF
and tolerant session decoding. For compatible servers the exact unnamed
`[DONE]` marker ends a record on a blank line or EOF, including directly
after a complete object. A later error field in that record takes precedence.
Claude itself uses message_stop. See the [streaming guide](https://platform.claude.com/docs/en/build-with-claude/streaming).
