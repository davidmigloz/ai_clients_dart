# OpenAI verifier follow-up, December 30, 2026 UTC

Scope [#911](https://github.com/davidmigloz/ai_clients_dart/issues/911)
starts at bc269e1a981a1a80b0fb4664754153e03d34cb04, package 14.0.0.
Use the [previous source and schema inventory](../820/README.md).
The frozen openai/openai-openapi revision is 832ebbf92bf305bd6f508eb6d6a0ef6cb7165233.
The canonical openapi.json SHA-256 is
`e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41`.
The SDK references are openai-python 81c165b9793f72bc6d5f1d55ba318b2adde8a27f
and openai-node bad04b40315e0c387335a8749224e4f3243eeaa7.
This checks existing diagnostics without promoting another snapshot.

| Full run | Errors | Warnings | Info | Sibling warnings | Missing exports |
| --- | ---: | ---: | ---: | ---: | ---: |
| After #910 | 2148 | 394 | 541 | 139 | 12 |
| #911 | 1674 | 394 | 539 | 138 | 0 |

## Corrections and regression evidence

- The persisted tool variants now name PersistedAgentToolResource explicitly.
  Its Dart name collided with the session schema key AgentToolResource.
  The two switches are in agent_tools.dart and agent_session_tools.dart.
  This removes seven false parent errors and one spurious MCP transport comparison.
- Live input branches store one typed value. The parent object's sibling
  fields are irrelevant. The verifier now compares 137 inline validators
  with their actual alternatives and 24 string adapters with registry
  entries. This replaces 467 flat-field, method and literal findings.
  See live_input_item_test.dart, live_input_alias_test.dart and
  [schema_values_test.dart](../../../test/unit/models/schema_values_test.dart).
  These are lexical checks plus separate runtime fixtures. They do not prove
  transitive validation or exhaustive oneOf exclusivity.
- AdditionalToolsItemParam.tools references ReplayTool. The private
  registry now uses that name. Clock and video_read are creation tools
  outside this replay union. Historical Local Shell remains readable.
  The public branch numbers are stable. The manifest records the retired branches.
  Item.oneOf/13 through /16 cover ReasoningDeadlineItemParam,
  CurrentTimeReminderItemParam, ClockCallItemParam and ClockCallOutputItemParam.
  LiveInputTimingHistoryItem and LiveInputTimingItem delegate to
  ReasoningTimingItem. These four arms remain manual. Branch 11 delegates
  configuration validation and branch 26 has a composite audio exclusion.
  Both remain manual, as do the Local Shell branches and the spread
  ImageOutputFormat registry. These are outside the 161 checked rules.
- Of 84 unmatched string enums, 30 now resolve via reviewed aliases.
  BetaSearchContentType has an explicit mapping to SearchContentType.
  Discovery checks 42 declarations in total, leaves 53 unmatched and
  identifies one explicit skip. Use [the historical choices and carriers](../820/enums.tsv)
  for raw string fields, method parameters, retired choices and contextual
  types. A literal match alone cannot prove use by a particular endpoint.
- [Alternative fixtures](../../../test/unit/models/alternative_codecs_test.dart)
  cover AdditionalToolsItemParam and five computer actions via public codecs.
  DoubleClickAction.keys is required nullable. Click, drag, scroll and move
  allow omission. Six of 39 skips now have checked directional evidence.
  The remaining 33 still require direct inspection.
- The twelve previously missing exports are internal libraries. The
  verifier checks their paths, type inventories and absence from the public
  barrel. No public Dart exports or constructors changed.

## Review corrections

- [#914](https://github.com/davidmigloz/ai_clients_dart/issues/914)
  covers writable history. ReplayTool and ToolSearchOutputTool both exclude
  clock and video_read. The namespace variants differ. See Python
  response_input_param.py, replay_tool_param.py and function_tool_param.py
  and Node responses.ts at the pins above. The ordinary typed request path
  now rejects creation-only tools, including projected stored search results.
  Reading history still permits them. Top-level and replayed functions carry
  the required nullable parameters and strict fields. Namespace members
  retain omission. Historical missing additional_tools.role defaults to developer.
  Explicit null or conflicting roles and malformed tools fail with a
  contextual FormatException before request projection.
- [#915](https://github.com/davidmigloz/ai_clients_dart/issues/915)
  covers malformed computer actions. CoordParam requires integer x and y.
  Modifier arrays require strings. Direct, Item and OutputItem fixtures
  reject malformed known payloads during parsing. Historical double-click
  omission becomes null. Parsed modifier arrays and drag paths are immutable.
  These behaviors are covered by alternative_codecs_test.dart.
- No public constructors or exports changed. Callers handling malformed
  input should catch FormatException at decode time. Callers editing parsed
  key lists should copy them first. Keep the existing 15.0.0 proposal for
  the cumulative OpenAI changes.

## Remaining diagnostics

Run from the repository root with the shared toolkit environment active.

```sh
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
pkg=packages/openai_dart
config=$pkg/.agents/skills/openapi-openai/config
python3 "$tool" verify --config-dir "$config" --spec-name main --checks all --scope all --format json > /tmp/openai-full.json
# Expected exit 1 for the strict implementation check.
python3 "$pkg/specs/api-alignment-2026-12-30/911/check.py" /tmp/openai-full.json
dart test --reporter=failures-only "$pkg/test/unit/"
```

[check.py](check.py) matches each of the 2,745 remaining occurrences to
the [diagnostic ledger](../820/diagnostics.tsv) and [basis](../820/basis.md).
Five ResponseTool list messages now suggest the Live-specific type
because it binds ReplayTool. Responses still uses its own ResponseTool
hierarchy. The Live list and beta search hints have disappeared.
The largest remaining groups concern type representations (539),
value conventions (388), indirect field references (385), shared encoders
(206) and shared decoders (148). For example, the API key codecs delegate,
the WebSocket create event projects its request, and the Live filters
wrapper represents a nested object. These require their own directional
fixtures. A failed field heuristic alone cannot establish a wire defect.
The 369 unmapped schema names remain a separate inventory. Direct bindings
now cover 1,658 names, leaving 655 nested-only names. The schema audit
with exclusions included reports 863 warnings and the Python reference
comparison reports 103. Do not combine these with the verifier counts.

Changed scope selects no changed schemas and passes. The full run still
fails. No release, live provider requests or version changes are needed.
