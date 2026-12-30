# OpenAI Dart coverage audit for #820

This supplement to the [December 30 inventory](../README.md) uses the same
raw OpenAPI, documented public contracts, SDK release pins and historical
sources. The [plan, reviews and CI results](https://github.com/davidmigloz/ai_clients_dart/issues/820)
cover the baseline and six implementation PRs. Use the reviewed revisions
below for reproduction. Their package trees were checked against main
after each squash. The source cut and package version did not change.

## Scope

- [schemas.tsv](schemas.tsv) inventories all 369 names outside the manifest
  and its recursive schema references. Each row gives the operation paths
  that reach it, a fixed type when available, the disposition, a source
  symbol and an explanation. A dash in paths means no path reaches the
  component by a local schema reference. Socket events also have roots
  outside paths. This column alone cannot classify an orphan.
- [diagnostics.tsv](diagnostics.tsv) gives every full verifier occurrence
  seen across the seven revisions, including duplicate messages. Read
  the seven bits from left to right in table order. An ordinal disambiguates
  identical check, level, name, file and message tuples. Carrier is the
  manifest name or the checker's subject if no direct class is available.
  See [basis.md](basis.md) for each finding group, the remaining skips,
  property exclusions and the limitations of these checks.
- [enums.tsv](enums.tsv) records all 105 baseline discovery names with
  their exact values and disposition at both ends. The final discovery
  inventory has 84 unmatched names, 12 checked untracked names and one
  explicit skip. Different beta names often describe the same values.
- The [operation inventory](../../api-alignment-2026-12-25/surfaces.tsv)
  and parent check cover 437 operation variants and 34 webhook declarations.
  Full verification still flags 20 split methods. These are the two
  resource diagnostics already counted below.

| Revision | Selected | Errors | Warnings | Infos | Consistency | Internal paths | Total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2af049a0 baseline | 2064 | 2216 | 397 | 538 | 136 | 12 | 3299 |
| c67c36fa #870 | 2064 | 2217 | 397 | 538 | 136 | 12 | 3300 |
| 520349bf #878 | 2064 | 2212 | 395 | 539 | 137 | 12 | 3295 |
| 99a96d9f #891 | 2064 | 2212 | 395 | 539 | 137 | 12 | 3295 |
| e9fd28e5 #896 | 2065 | 2201 | 393 | 546 | 138 | 12 | 3290 |
| c98fd63c #901 | 2065 | 2127 | 393 | 546 | 138 | 12 | 3216 |
| a41920f4 #902 | 2083 | 2150 | 394 | 541 | 139 | 12 | 3236 |

The final implementation count is 3,085. The full comparison keeps 3,134
occurrences present at every revision. Of the original 3,299, 165 disappear.
There are 102 new final occurrences and one intermediate-only occurrence.
A wording or field list change replaces an occurrence. These are diagnostic
counts, not counts of SDK defects. No docs or README issues were emitted.
Both verifier scopes exit 1. Changed scope selects zero bindings because
the spec did not change. It reports the same 12 internal paths. Do not
use a clean changed implementation check as a substitute for full coverage.

## Separate source audit

[audit.tsv](audit.tsv) records all warnings from the source audit with
exclusions included. Baseline and final are occurrence counts. The
disposition and reference chain use the final schema index. The final 998
warnings include 895 schema and 103 reference findings. There were 1,013
at baseline. Twenty left and five entered. Do not add these to the verifier
totals. The two tools can describe the same mismatch.

- 718 schema names lack a class-name match. Follow the binding or reference
  chain, or the matching unmapped row. Seven ambiguous names require the
  correct library. FileSearchRankingOptions occurs in both retired Assistants
  and Responses. ErrorEvent and the five Response audio or creation names
  collide between transports. Use openai_dart_realtime for Realtime.
- The other 170 schema findings concern property spelling, inheritance,
  helper projections and retired fields. Use the field groups in basis.md.
  In particular ChatKit ToolChoice.id is decoded as toolId in thread_item.dart,
  ConversationTextContent reads TextContent, and Responses OutputTextDeltaEvent
  and OutputTextDoneEvent expose logprobs and sequence numbers. Chat streaming
  uses the streaming entry point. Reasoning uses summary in place of
  deprecated generate_summary. Old session mint and retired Assistants and
  Video fields do not imply missing active operations.
- The Python adapter reports 134 groups and 137 types but zero individually
  indexed methods. Its 93 unmatched resource names and aggregate type
  warning require the [independent method inventory](../../api-alignment-2026-12-25/inventory.tsv).
  The remaining nine method groups are historical Threads, runs, fine-tuning
  and video operations, Chat and Responses parse/stream conveniences, Files
  upload, Live sessions and Skills updateDefaultVersion. See the [SDK
  decisions](../../api-alignment-2026-12-25/sdk-compatibility.md).

## What the 369 identities mean

The December 30 baseline actually has 665 nested identities and 45 current
skip schemas, superseding the earlier counts in [verification.md](../verification.md).
Direct binding changes leave 656 nested identities and 36 current skip
schemas. In both cases the same 369 names remain outside the reference
graph. This audit leaves them visible and records their actual handling.

| Disposition | Count | Interpretation |
| --- | ---: | --- |
| codec | 55 | Named record, event or request codec |
| dispatch | 50 | Typed Realtime dispatch for 47 received events and three translation commands |
| transport | 39 | Method arguments, multipart forms or socket commands |
| shared | 10 | Shared page, deletion, record or generic adapter |
| union | 11 | Context-specific input, content or event union |
| wrapper | 3 | Inline or nested policy/request representation |
| exception | 8 | HTTP failure handling |
| map | 3 | Category maps with typed values |
| scalar | 3 | Request filters or open scalar values |
| historical | 55 | Realtime beta history or corresponding GA command |
| replaced | 4 | Old session minting contracts replaced by client secrets |
| retired | 120 | Retired hosted families, including historical-only references |
| orphan | 8 | No applicable operation or live event root in this snapshot |

The SDK can preserve future provider metadata without exposing a typed
property for it. In particular beta Realtime history does not restore the
beta handshake. A received image can omit both sources. Typed replay then
needs a source. The Live event contract still requires custom result
status and image detail even where an ordinary historical reader accepts
omission. Audio in a returned tool result does not imply support on every
write path. The Live create restriction and steering and direct Conversation
restrictions remain. Subscription discovery for agent.fleet.finished is
independent of typed signed delivery. Revisit delivery when a payload
contract exists. Shared-toolkit work continues in
[#722](https://github.com/davidmigloz/ai_clients_dart/issues/722) and
[#724](https://github.com/davidmigloz/ai_clients_dart/issues/724).

## Reproduce

From the repository root at this audit, use Python 3.10+ and the toolkit
dependencies from the parent instructions. Use separate clean worktrees for
the first six revisions to reproduce the history. Run the same full command
in each and pass all seven JSON reports in table order to check.py for a
historical comparison. Supplying only the final report checks final
membership. The checker reads committed evidence, checks identity, local
reachability, event tags, symbol locations and exact diagnostic multisets.
It does not establish wire behavior. Run the package tests separately.

```bash
pkg=packages/openai_dart
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
config=$pkg/.agents/skills/openapi-openai/config
out=$(mktemp -d)
python3 "$tool" verify --config-dir "$config" --spec-name main --checks all \
  --scope all > "$out/all.json" || test "$?" -eq 1
python3 "$tool" verify --config-dir "$config" --spec-name main --checks all \
  --scope changed --git-ref 2af049a09bf67044d1d8f9a412b4ed5cfda915ab \
  > "$out/changed.json" || test "$?" -eq 1
audit=$pkg/specs/api-alignment-2026-12-30
python3 "$tool" audit --config-dir "$config" --include-excluded --checks all > "$out/audit.json"
(cd "$pkg" && python3 specs/api-alignment-2026-12-30/check.py)
python3 "$audit/820/check.py" "$out/all.json" --changed "$out/changed.json" --audit "$out/audit.json"
dart test --reporter=failures-only "$pkg/test/unit/"
```

See the [migration guide](../../../MIGRATION.md) for the public contract
changes. The release proposal is 15.0.0. Release operations remain pending.

## Release checks

At the last implementation head, Dart 3.14.2 fatal analysis passed.
The offline VM suite passed 27,396 tests with three environment skips.
CI also exercised Dart 3.12. The 110 cases from completion_moderation,
history_replay, realtime_replay, response_pages, live_replay_alignment,
copy_alignment, schema_carriers and chatkit_contract passed in Chrome
and Node with dart2js and dart2wasm. The browser matrix ran before
the last test-only const change. The 310 shared tests passed for the
manifest and fixture changes. Full and changed checks on the eight other
managed specs returned zero errors except the established Open Responses
ErrorPayload.type difference on full scope. Its
[nullable error fixture](../../../../../packages/open_responses/test/unit/models/nullable_error_test.dart)
covers compatible hosts. Open Responses, Realtime and Anthropic sibling
unit suites passed. No live OpenAI calls were required.

Seven offline examples exercised conversation continuation, configuration
updates, Live delegation, Agent outcomes, image markup, Realtime notifications
and workload exchange. The README and llms.txt cover the 105 example
entries and three shipped skills. Analyzing the 20 standalone README
programs exposed an obsolete non-null error assumption in the Realtime
example. The corrected example reports a generic failure. Remaining
analyzer messages on the isolated snippets are informational lints.
Dartdoc covered five public libraries without errors or warnings.
The publication dry run reported no package warnings. The issue records
the integration and push runs separately from these candidate checks.
