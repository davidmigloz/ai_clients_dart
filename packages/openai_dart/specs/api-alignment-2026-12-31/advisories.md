# Warning and hint review, December 31, 2026 UTC

[Issue #922](https://github.com/davidmigloz/ai_clients_dart/issues/922)
continues the [strict review](strict.md) at
`82098231d4859737592f87bd994c01026d896851`. This is a review of the
unchanged canonical inputs and official SDK pins from #920. The
[earlier ledger](../api-alignment-2026-12-30/820/diagnostics.tsv)
and [basis](../api-alignment-2026-12-30/820/basis.md) identify earlier
dispositions. The reproduction commands in strict.md apply with this
base SHA. Inspect both checks and their reviewed_advisories arrays.

## Reconciliation

| Check | Baseline | Removed identities | Added identities | Reviewed |
| --- | ---: | ---: | ---: | ---: |
| OpenAI implementation | 399 warnings and 536 hints | 40 | 14 | 397 warnings and 512 hints |
| OpenAI siblings | 138 warnings | 0 | 0 | 138 warnings |
| Open Responses implementation | 20 hints | 0 | 2 | 2 warnings and 20 hints |
| Open Responses siblings | 3 warnings | 0 | 0 | 3 warnings |

- The 24 disappearing hints cover 22 direct number fields, the newly
  mapped Chat tool delta and optional Realtime transcription expiry.
  Six value-method warnings disappear after comparing vector request
  fields directly. Ten field lists change after correcting display
  inspection, replacing validating equality and redacting summaries.
  Four new file summary warnings concern intentionally withheld fields.
- Four Chat schemas move from nested to direct coverage. This gives
  1,664 direct, 649 nested and the previous 369 separately audited names.
  The shared representations introduce four reviewed strict findings.
  Only custom variants require custom payloads. Both call variants
  derive the type on copy. All previous strict identities remain.
  The independent schema audit with exclusions drops from 857 to 853
  warnings. The Python comparison still reports 103.
- The [manifest](../../.agents/skills/openapi-openai/config/manifest.json)
  records each representation, method, field and variant comparison.
  See [review semantics](../../../../.agents/shared/api-toolkit/references/evidence.md#reviewed-warnings-and-hints).
  For instance, Live input wrappers expose branch-specific value types.
  Call, output and message histories have distinct optionality. Compare
  both peer bindings and their own required clauses. Short summaries
  avoid expanding user input, encrypted content, files and signed URLs.
  Equality often uses the wire snapshot. Resource identities use IDs,
  including the two vector deletion records. Several Realtime events
  compare event IDs. The transcription delta compares wire data. Legacy
  Chat function calls participate through the extra fields map. Static
  chunking compares both size and overlap. A matching fingerprint detects
  drift, without proving that every nested expression is correct.
- The three dispatch warnings have distinct owners. TextFormat handles
  the flat Responses schema. Chat keeps the nested response_format
  envelope. DecisionQuestionPart owns question images and text separately
  from DecisionInputPart. Failed injection keeps the original JSON,
  Decisions accepts JSON data and vector search accepts strings or lists.
- Shared checks remove ten direct number suggestions in Anthropic and
  recognize two named record fields in its schema audit. Mistral now
  reports a summary warning on DetectionResponse because the declaration
  omits metadataReason and watermarkedReason. Equality and hashing retain
  both. The independent provider reports retain other existing findings.
  No skip or exclusion changes.

## Public contracts

- The pinned [Python Chat union](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/chat/chat_completion_tool_union_param.py)
  and OpenAPI allow custom definitions and assistant calls. The pinned
  [Node chunk](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/resources/chat/completions/completions.ts#L1043)
  and [accumulator](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/lib/ChatCompletionStream.ts#L2100)
  additionally support custom deltas. The Python and OpenAPI chunk
  declarations cover functions only. Preserve raw input fragments by
  index. Accept empty placeholders and reject conflicting identities.
  Validate grammar shape independently of Responses formats.
  See [custom tests](../../test/unit/models/chat_custom_tools_test.dart),
  [HTTP replay](../../test/unit/resources/chat_custom_replay_test.dart)
  and the [offline example](../../example/chat_custom_tool_example.dart).
- The [nested schema](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/shared_params/response_format_json_schema.py)
  requires a name. Preserve omitted schema, omitted or null strict and
  explicit false. The direct constructor retains its prior default.
- [Transcription expiry](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/resources/realtime/client-secrets.ts#L674)
  can be omitted. The secret wrapper still requires expiry. Tool search
  execution and shell or search statuses are closed writable choices.
  An unfamiliar execution mode requires an explicit decision. Drop
  unknown optional statuses on typed submission. See [boundary tests](../../test/unit/models/advisory_contracts_test.dart)
  and [history tests](../../test/unit/resources/responses_tool_search_test.dart).
- Both low-level upload paths follow the six SDK
  [file purposes](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/file_purpose.py).
  The chunked helper retains the four canonical purposes. Output-only
  purposes remain available on responses and list filters.
- See [migration](../../MIGRATION.md) for affected callers and
  [Open Responses](../../../open_responses/specs/api-alignment-2026-12-31/verification.md#warning-and-hint-follow-up)
  for provider compatibility. Verification is offline. No hosted
  acceptance, release or retirement change is implied.
