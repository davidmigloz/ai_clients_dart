# SDK compatibility and retirements

## Retired API surfaces

The OpenAI deprecations page confirms the November 30 retirement of hosted
Evals and saved prompt references, and the retirement of the legacy Local Shell
tool with `codex-mini-latest`. It also confirms the December 15 end of
self-serve fine-tuning, with existing fine-tuned model inference governed by
base model availability. The Dart migration guide covers these paths. Batch
already omits `/v1/videos` from its request endpoint enum. Retain historical
wire decoding and the legacy SDK calls used with compatible backends.
[OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)

## SDK release reconciliation

| Reference | Dart coverage or disposition |
| --- | --- |
| [Go 4.0](https://github.com/openai/openai-go/releases/tag/v4.0.0) | The Responses compaction model reads retained input messages. Live delegation and nullable noise reduction are already typed. Go's transport authentication defaults and new minimum for legacy raw webhook keys are client API choices. Dart retains existing raw-key compatibility and verifies the HMAC over the original signed payload. |
| [Java 5.0](https://github.com/openai/openai-java/releases/tag/v5.0.0) | The retired Batch input is already unavailable. Evals migration is documented. Image edit moderation and subagent usage are covered by #703 and #698. Standalone packaging, dependency upgrades and Kotlin union visitors are Java-specific. |
| [Ruby 1.0](https://github.com/openai/openai-ruby/releases/tag/v1.0.0) | Retired Videos Batch is absent, live delegation has typed choices, and compaction reads retained items. Runtime version and visitor changes are Ruby-specific. |
| [Python 3.68.0](https://github.com/openai/openai-python/releases/tag/v3.68.0) and [Node 7.74.0](https://github.com/openai/openai-node/releases/tag/v7.74.0) | Dart already validates and derives the Responses socket URL, preserving proxy paths and query parameters, and maps handshake rejection and timeout to payload-free connection errors. Local webhook verification rejects empty raw and prefixed keys, verifies exact bytes incrementally, and covers environment secrets, freshness and multiple signatures. The unwrap path validates UTF-8 before JSON decoding. Dart accumulates typed events and has no generic indexed-delta merge. Response delta diagnostics now redact payloads. Local Agent handlers validate finite numeric arguments before invocation. The Dart run helper observes the submitted root turn. Node's delayed usage retrieval and optional known-idle shortcut are independent helper conveniences. |

Relevant offline tests include `responses_websocket_test.dart`,
`webhook_verifier_test.dart`, `webhook_environment_test.dart`,
`agent_run_result_test.dart`, `agent_local_dispatch_test.dart`, and the new
`delta_diagnostics_test.dart`.
