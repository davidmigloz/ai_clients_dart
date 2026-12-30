# Field coverage audit

[Tracker #871](https://github.com/davidmigloz/ai_clients_dart/issues/871)
continues #856 at 2af049a09bf67044d1d8f9a412b4ed5cfda915ab on
2026-12-30 16:57 UTC. Keep the [same contract and pins](../README.md),
11.0.0 consumer baseline and existing [route and incident checks](../regressions.md).
The three SDK bundles still match, full and changed checks match the prior
round and 3,274 offline tests pass. No refresh, live calls or release.

## Original plan

1. #872 indexes all 2,925 component schemas and 8,484 declared properties.
   Keep the [earlier rows](../../api-alignment-2026-12-25/schemas.tsv)
   for per-schema sources and fixtures. Retain the existing operation,
   webhook and metadata evidence and its negative controls.
2. #873 checks nested JSON, equality, hashing, diagnostics, mutation,
   copying and replay in tool inputs, outputs, examples and schemas.
3. #874 checks field fidelity by direction, optional and unknown data,
   typed and raw coverage, variants, pagination and cloud behavior.
   The [Rust session request](https://github.com/anthropics/anthropic-sdk-rust/blob/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c/src/types/beta/sessions/mod.rs#L519-L551)
   permits public GitHub repositories without authorization_token. Dart
   currently requires it. Confirm the request boundary and preserve private
   repository support. Add deterministic public fixtures for confirmed gaps.
4. #875 compares exact findings, checks false positives against actual codecs,
   records limits and verifies consumer documentation and integrated behavior.
   Each implementation ticket depends on #872. Closeout depends on both.

## Reproduction

From the repository root at the frozen revision with this audit directory
available, follow the [bundle steps](../README.md#reproduction-and-limits)
and stage the verified candidate. Use the same toolkit dependencies.
Keep the separate schema and reference outputs. Run in Bash.

```bash
pkg=packages/anthropic_sdk_dart
fields=$pkg/specs/api-alignment-2026-12-30/fields
cfg=$pkg/.agents/skills/openapi-anthropic/config
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
base=2af049a09bf67044d1d8f9a412b4ed5cfda915ab
tmp=$(mktemp -d)
python3 "$tool" review --config-dir "$cfg" --git-ref "$base" > "$tmp/base.review"
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope all > "$tmp/base.full"
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope changed --git-ref "$base" > "$tmp/base.changed"
for check in schema reference; do
  python3 "$tool" audit --config-dir "$cfg" --spec-name main --checks "$check" > "$tmp/base.$check"
done
python3 -B "$fields/index.py" "$tmp/base" --out "$tmp"
```

The generated schemas.tsv follows the [OpenAI lookup](https://github.com/davidmigloz/ai_clients_dart/blob/2af049a09bf67044d1d8f9a412b4ed5cfda915ab/packages/openai_dart/specs/api-alignment-2026-12-25/verify.py#L61-L83).
All lookup tuples were compared independently. Of the 360 previous shared
rows, five have matching manifest keys without an explicit schema reference,
277 have a reference chain and 78 have neither. All 78 still have carrier
assignments. The schema audit's 313 unmatched names overlap 62 of these.
Directions follow explicit references. Standalone includes stream and
SDK shapes that need separate inspection. An enclosing class, a matching
key or a fixture anchor alone cannot establish field support.

The baseline pins lookup paths, all 957 skip entries including 21 outside
the current skip classification, and the complete multiset of 1,605 findings.
diagnostics.jsonl retains group, severity, name, message and file where given.
One reference finding can contain many names. Do not equate warning counts
with distinct defects. Review report differences before updating expectations.

## Results after the fixes

Use this section for the current candidate. The original plan and the
[previous results](../verification.md) describe their respective baselines.

| Integrated PR | What changed | Regression evidence under test/unit |
| --- | --- | --- |
| [#879](https://github.com/davidmigloz/ai_clients_dart/pull/879) | Contract and finding inventory | Baseline identity checks above |
| [#885](https://github.com/davidmigloz/ai_clients_dart/pull/885) | Deep JSON equality, hashing and snapshots for nested tool data | models/nested_tool_values_test.dart |
| [#887](https://github.com/davidmigloz/ai_clients_dart/pull/887) | Optional mount credentials, memory preconditions, tunnel workspace, absent page data, system content and mount diagnostics | models/field_optionality_test.dart and resource fixtures |
| [#888](https://github.com/davidmigloz/ai_clients_dart/pull/888) | Six memory command variants and two historical tool tags | models/memory_command_test.dart |
| [#890](https://github.com/davidmigloz/ai_clients_dart/pull/890) | Vault and MCP credential diagnostics including inline and compacted tool changes | resources/mcp_connector_test.dart |
| [#898](https://github.com/davidmigloz/ai_clients_dart/pull/898) | Edited decoded maps on dart2js across tools, schemas, fallback settings and analytics | models/nested_tool_values_test.dart on Chrome |
| [#900](https://github.com/davidmigloz/ai_clients_dart/pull/900) | Explicit fallback resets, first-turn diagnostics and compaction | resources/message_override_test.dart and resources/message_tool_runner_test.dart |

The contract and manifest remain byte-identical. All three SDK snapshots
still match. Keep the 957 manifest skips, including 21 outside direct
current-schema bindings. The 936 current skips and 943 extensions still
need evidence. A tag, extension or skip does not demonstrate coverage.

### Reproduce the final comparison

Use Python 3.14 with the toolkit environment and a bootstrapped Dart
workspace. Run the Bash block above on the integrated revision, changing
the last line to the first command below. Keep the same base. Use the
[pinned Python SDK](https://github.com/anthropics/anthropic-sdk-python/tree/d95e7cfb36b3e0096bb969283ec6e069e849c8b1)
for the reference lookup. The archive is source code only. The probes do
not contact Claude.

```bash
python3 -B "$fields/index.py" "$tmp/base" --compare "$fields/final.json" --out "$tmp"
mkdir "$tmp/python"
curl -fsSL https://codeload.github.com/anthropics/anthropic-sdk-python/tar.gz/d95e7cfb36b3e0096bb969283ec6e069e849c8b1 |
  tar -xz -C "$tmp/python" --strip-components=1
python3 -B "$fields/sweep.py" "$tmp"
python3 -B "$fields/classify.py" "$tmp/base" "$tmp" "$tmp/python"
```

[final.json](final.json) pins complete finding multisets.
[evidence.json](evidence.json) pins the generated tables and omitted
null paths. Inspect differences before accepting a new digest.

* Join schemas.tsv, carriers.tsv and fields.tsv by schema. The original
  table records historical mappings. The latter two name current carriers,
  source files, probe and related tests. The memory union and its variants
  now use MemoryCommand. Data residency writes use workspace methods.
  The direction is spec reachability. Standalone includes SSE payloads.
* cases.json contains schema, entry point, mode, wrapped input and component.
  probe.dart uses the public import. results contains one JSON row per case.
  Inspect the runtime class, wire projection and omissions.txt together.
* decisions.tsv retains every remaining diagnostic with its group, scanned
  source where supplied, disposition and schema or adapter lookup. Compare
  the two diagnostics.jsonl files as multisets. resources.tsv and imports.tsv
  expand the Python groups. Route candidates link to the
  [551 operation rows](../../api-alignment-2026-12-25/routes.tsv).

### What the checks prove

All 78 unmatched names have carriers. Fifty use model probes, 19 have
source checks, seven are enums and two dispatch through MessageStreamEvent
or MemoryCommand. Of 277 nested schemas, 249 have model probes, three have
error probes and six have source checks. The rest are 13 enums, four
unions and two open or scalar shapes.

Across all 2,925 schemas, 1,950 model shapes and 322 error shapes produce
6,825 cases. Use populated, minimal and null-oriented inputs plus seven
alternatives for legacy output formats, tool errors and confirmations.
Two more cases exercise complete and partial nested fallback resets.
The two legacy output_format cases must reappear under output_config.format.
Checks include nested non-null values, list length and order, independent
decode equality and hash, and 3,206 available copy operations. A synthetic
400 through Messages checks error detail retention, status, message, type,
code and request ID. The harness supplies the outer error tag. It does not
exercise each originating endpoint or every status code.

These are structural samples. Some require a parent envelope or normalized
input. They choose branches, use placeholder values and allow added defaults.
A round trip can preserve raw JSON without exposing a typed accessor. It can
also miss swapped values when placeholders coincide. Inspect the related
unit tests for semantics, dispatch, failure and unknown-value behavior.
The controls reject loss of a nested key, Boolean/number confusion, changed
values, array truncation and reordering. Renaming authorization_token in a
temporary copy failed both the sweep and the optionality fixture. The web
matrix also found a dart2js error when reading entries after jsonDecode
and clear. Run the nested tool tests on Chrome as well as the VM.

Of 8,484 declared properties, 7,976 receive a non-null input including 409
in error shapes. The remaining 508 across 204 objects have source checks.
The script checks key spelling. Related resource tests and manual inspection
supply context, without claiming an independent assertion for each key.
Examples include multipart files[], admin mode.type, profile action and
attestation bodies, Bedrock agent helpers, and workspace data residency.
The remaining 449 schemas comprise 261 unions, 164 enums, four aliases and
20 scalar or open shapes. Follow the historical dispatch and fixture rows.

The first review found lost optional values with distinct semantics.
The [fallback contract](https://github.com/anthropics/anthropic-sdk-typescript/blob/36669d1d1fb1e2fc17c687b97b3cf6291d5ee919/src/resources/beta/messages/messages.ts#L5603-L5645)
distinguishes inheritance and resets. Use the clear flags on FallbackConfigV2
and OutputConfig. With server-side-fallback-2026-07-01 a null speed resets
to standard and a null thinking type uses the model default. A whole
output_config reset and individual format, effort or task budget resets
are distinct. Omitted max_tokens and null both inherit. Use
[DiagnosticsParam.firstTurn()](../../../example/diagnostics_example.dart)
to send previous_message_id explicitly as null. These shape checks now
require exact presence. The tool runner keeps whole resets and removes
format keys from output objects only for the compaction request.

The 1,171 null omissions include repeated and nested cases. No required
top-level request property disappeared in these samples. Response and SSE
models can serialize absent and explicitly null values alike, including
usage fields. Do not rely on byte-for-byte response replay. For writes,
federation rules, service accounts and telemetry use sentinels for explicit
clears. OAuth refresh scope uses the documented empty string. Omitting
expires_at keeps the stored expiry. See the corresponding resource tests.

### Diagnostic decisions

* The staged review found zero changed schemas or operations. Changed scope
  selected zero implementation types. The full check selected 1,688.
  Neither an empty selection nor stable counts can establish runtime parity.
  Repeat the older positive selection and negative controls in the
  [prior verification](../../api-alignment-2026-12-25/verification.md).
* Five of 1,605 findings disappeared, with no additions. Two optionality
  infos were genuine for GitHubRepositoryResourceParams and
  ContentSha256Precondition. BetaOrganizationTunnel lacked workspace_id.
  The name warnings for BashTool_20250124 and BetaTextEditor_20250124
  disappeared after earlier-tag validation changed the matched source.
  Count those two as matcher changes, not fixes to the 2025 wire format.
* The remaining 547 property warnings name 1,354 keys. Compare the scanned
  file to the actual carrier. There are 378 model, 18 error and 151 source
  cases including inherited data, grouped resources, literal tags and
  request wrappers. Of 313 name warnings, 268 have model probes, two
  have error probes, 25 have source evidence, 14 are enums, two are unions
  and two are open or scalar shapes. Missing one-to-one names are expected.
* Of 23 implementation warnings, 19 flag partial diagnostics. Keep concise
  summaries and redaction. Four compare derived fields while equality and
  hashing use rawType or rawReason, which preserve future values.
  Seven consistency warnings compare variants with different contracts.
  Compaction signatures and thread execution identity can be absent.
  The shared SessionRosterEntry diagnostic concerns the thread union
  BetaManagedAgentsSessionThreadAgentEntry, including inline agents.
  Stream events differ in name, description and error shape.
* Of 563 infos, 104 compare generic arguments such as shared pages.
  The 445 type suggestions cover 148 date conversions, 100 JSON maps,
  72 strings and 125 other representations. These include open identifiers,
  enums, numeric projections and shared models. For example, telemetry
  workspaces on the resource is a subresource while the request takes
  TelemetryWorkspaceSelection. Estimated cost exposes the amount from a
  nested cost object. Retained JSON is weaker than a dedicated Dart type.
  The other 14 compare optional inputs with non-nullable Dart values.
  Nine page or event data lists tolerate omission. Browser active defaults
  to false, three type tags have defaults and effort-only system content
  normalizes to an empty list.
* Of 147 reference findings, 142 resource modules share path candidates
  with the operation inventory. Beta webhooks are local verification.
  Path matching ignores query, verbs and parameter names. Use route rows
  for platform and method distinctions. Three method groups correspond to
  deleteFile, retrieve, deleteSkill, the parse extension and stream helpers.
  The last finding groups 623 Python imports. There are 233 spelling and
  235 directional candidates, plus 155 family cases including 93 error
  names, Python constants and the future annotations import. These are
  search aids, not a claim of equivalent Python convenience APIs.

Keep [#722](https://github.com/davidmigloz/ai_clients_dart/issues/722) and
[#724](https://github.com/davidmigloz/ai_clients_dart/issues/724) for
verifier limitations. Host integration decisions remain in
[#558](https://github.com/davidmigloz/ai_clients_dart/issues/558).
Propose 12.0.0. In addition to the prior migration, check nullable
mount token and memory hash reads, explicit null on copy, and exhaustive
tool switches. See the [migration examples](../../../MIGRATION.md).
[Tracker #871](https://github.com/davidmigloz/ai_clients_dart/issues/871)
records integrated CI and consumer checks. Release approval is separate.
