# Real skill verification fixtures

The contract tests require a successful CLI exit and zero blocking errors
on every managed input. Since [#920](https://github.com/davidmigloz/ai_clients_dart/issues/920)
the tests also fingerprint the sorted tuples of name, file, message and
basis for every [reviewed convention](../../references/evidence.md#reviewed-model-diagnostics).
Only the package manifests supply review evidence to the CLI. The tests
independently reject changed dispositions or counts. The previous error
files remain available at ae5f166f0db94634f344ab8c69d0cc472649a8d0.

## Historical verification errors

- Mistral's [November verification](../../../../../packages/mistralai_dart/specs/api-alignment-2026-11-27/verification.md)
  records five missing copy methods and the Admin resource split (#722).
  `BatchJobStatus.timedOut` now handles `TIMEOUT_EXCEEDED`.
- Open Responses [preserves absent and nullable error types](../../../../../packages/open_responses/test/unit/models/nullable_error_test.dart)
  for provider compatibility. Its stricter schema still produces one finding.
- OpenAI's [December verification](../../../../../packages/openai_dart/specs/api-alignment-2026-12-25/verification.md)
  records 2,212 implementation errors and 12 internal helper export findings.
  These include unresolved coverage gaps as well as shared codecs and getter
  conventions. The fixture makes no blanket claim that they are false positives.

  The two additional `created_at` findings cover `Response` and `BetaResponse`.
  Both schemas require the timestamp. The shared Dart response keeps it
  nullable so [compatible hosts can omit it](../../../../../packages/openai_dart/test/unit/resources/responses_raw_test.dart)
  without losing the generated output or inventing a creation time.

  The [December 30 check](../../../../../packages/openai_dart/specs/api-alignment-2026-12-30/verification.md)
  adds four findings from six newly tracked Batch schemas. The two object
  tags are preserved by copy operations. BatchFileExpirationAfter shares
  the fixed created_at anchor with FileExpirationAfter. Neither policy
  lets a caller replace the anchor. Check batch_files_test.dart for the wire contract.

  The Responses supplement in that check removes the MCPTool skip,
  tracks both stable and beta reference and policy objects, and reconciles
  inherited continuation and output fields. The new total is 2,216 errors.
  Twelve checks cover fixed MCP and allowed-list discriminators. Two
  flag the nullable allowed-list mode, checked at the wire boundary.

  The #820 page fixes replace two missing copy methods with two fixed
  `object` reference findings. Both model copies preserve the tag through
  `toJson`. The cost page delegates `has_more` validation to `responseHasMore`,
  adding one reference finding (2,217 errors). See response_pages_test.dart.

  The #820 history changes add ResponseUsage.copyWith for three bindings
  and retain assistant function_call through parsing, equality and copying.
  Six errors leave and a narrower annotation-only reference warning at
  error level replaces the combined serializer finding (2,212 errors).
  Received annotations use toResponseJson. The request projection excludes
  annotations. See history_replay_test.dart and chat response metadata tests.

  The #820 Live changes resolve nine web search errors and two missing
  history user fields. The two combined copy diagnostics now concern only
  computed outputText and retired prompt (2,201 errors). The stored computer
  result uses the shared screenshot and safety check types. Its second
  allOf clause requires id. See live_replay_alignment_test.dart.

  The #820 model copy changes remove 123 missing method occurrences and
  the ChatSessionStatus fallback finding. The 50 narrower copy reference findings
  concern fixed tags or units, nested webhook/email settings and flattened
  ranking options. Two custom result deserializer references leave and
  two serializer references enter as the projection delegates to _typedJson
  (2,127 errors). See copy_alignment_test.dart and
  chatkit_contract_test.dart, including edits after null and nested replay.

  The #820 schema bindings add 28 and remove five error occurrences
  (2,150 errors). Stored function output delegates to the editable
  FunctionCallOutputItem via result. Stored custom results accept missing
  historical status. File and tool codecs serialize via helpers. Four
  function input tag diagnostics give way to serializer references.
  Assistant function_call now participates in verification. See
  schema_carriers_test.dart and history_replay_test.dart.

  #722 binds all 13 project-role operations and seven webhook endpoints
  through public methods. The two missing-filename errors leave the
  fixture (2,148 errors). The admin and webhook endpoint suites exercise
  the resulting requests. Reproduce historical #820 reports at their
  original toolkit revisions.

## Manifest decisions

`manifest_skips.json` pins the keys by skill and spec. Anthropic retains its
separate promoted snapshot check. The manifest notes describe individual
exceptions. Every skip must retain an acknowledgment and a nonblank rationale.
The tests also check skip counts and partial coverage against the snapshot.
Acknowledgment alone does not demonstrate wire coverage.

| Skill | Skips | Evidence for the change |
| --- | ---: | --- |
| ChromaDB | 5 | The two sparse index types are nested in the collection schema map. |
| Google REST | 26 main, 81 Interactions | [Core](../../../../../packages/googleai_dart/specs/api-alignment-2026-11-28/core-delivery.md) and [Interactions](../../../../../packages/googleai_dart/specs/api-alignment-2026-11-28/interactions-delivery.md) cover shared environment shapes, internal media descriptors, replaced call content and event dispatch. |
| Google Live | 15 | [Live](../../../../../packages/googleai_dart/specs/api-alignment-2026-11-28/live.md) covers the 14 promoted configs and enums. Context updates, usage metadata, response modality and voice activity use custom mappings. |
| Mistral | 287 | [December 30](../../../../../packages/mistralai_dart/specs/api-alignment-2026-12-30/verification.md) adds seven inline or shared codecs to the December 25 total of 280. Historical observability, campaign and Vespa contracts, nested MCP server cards and generic pages account for much of the change. PlatformResource is a transport mixin. The client, context and whoami routes belong to realtime, managed search and users respectively. |
| Ollama | 31 | ModelOptions now has shared codec evidence. Review the two System One scalar shapes and the remaining compatibility skips separately. |
| Open Responses | 15 | OutputItem variants and the composed WebSocket create body account for the four additions. |
| OpenAI | 39 | The stored computer result and eight more Chat and Responses skips now have bindings. Shared item unions, request-only codecs and historical multipart operations remain. |

## Updating expectations

Run `python -m unittest discover -s .agents/shared/api-toolkit/tests` at the
repository root. Compare the affected skill's full verification and manifest
with the prior revision. Review the exact changes against Dart code, wire
fixtures and package receipts before editing the relevant rows. Remove
resolved findings, even when the error count is unchanged. When a convention
changes, inspect the raw diagnostics and the corresponding review group. Keep the tests
independent of the current verifier output.

## December 30 follow-up (#911)

OpenAI goes from 2,148 to 1,674 implementation errors. Explicit
persisted tool parents remove seven cross-family errors. Structural
checks for 137 union arms and 24 scalar wrappers remove 467. The
historical Local Shell branch still reports no flat fields, now against
ReplayTool. The twelve internal export paths are required private files.
See the [occurrence reconciliation](../../../../../packages/openai_dart/specs/api-alignment-2026-12-30/911/README.md).
The [Open Responses exception](../../../../../packages/open_responses/specs/api-alignment-2026-12-30/verification.md)
stays in the error fixture. Provider compatibility and the canonical
constraint are independently tested. Neither client adds a skip.

## December 31 advisory review (#922)

Four Chat components moved from nested to direct coverage. Two custom
payloads are required only on the custom branch and both tool call branches
derive their type on copy. The strict OpenAI fingerprint now covers 1,444
occurrences. Independent advisory fingerprints cover 909 implementation and
138 sibling occurrences in OpenAI, 22 and three in Open Responses.
See the [reconciliation](../../../../../packages/openai_dart/specs/api-alignment-2026-12-31/advisories.md).
A changed tuple or missing review must be investigated before updating
these test-only fingerprints.
