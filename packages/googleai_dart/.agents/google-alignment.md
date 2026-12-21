# Google AI alignment

For a full upgrade use both [OpenAPI](skills/openapi-googleai/SKILL.md) and
[WebSocket](skills/websocket-googleai/SKILL.md) skills and both checklists.
Use one cutoff, dated inventory, parent, dependency plan, compatibility
assessment and release report for googleai_dart. Keep vertex_ai separate.
For scoped work trace affected consumers across both skills.

## Inventory and integration

| Skill | Spec | Canonical file under specs/ |
| --- | --- | --- |
| openapi-googleai | main | openapi.json |
| openapi-googleai | interactions | openapi-interactions.json |
| websocket-googleai | live | live-api-schema.json |

Always specify the spec name. Ignore the obsolete main.json. Key rows by
skill, spec, backend, version and transport. Include transports outside the
specs. Per spec record previous canonical path and digest, source revision
and acquisition time, raw and staged hashes, SDK pins, manifest delta,
normalized review, selection dispositions and raw verification reports.
Use isolated output directories. Promote only reviewed named candidates.
Merge metadata by spec key against current main, reconcile shared SDK pins,
manifest and barrel together, and recompute hashes after integration.

Give shared changes one owner with separate REST and Live acceptance cases.
Check tool scheduling across both paths and distinguish similarly named audio
classes. Verify Genie REST creation and scoped token minting before WS/WebRTC.
Promote jointly if intermediate mappings would misrepresent the contract.
Run the [paired checks](../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md#verification)
once per table row at promotion and on integrated main. Keep six named reports
per checkpoint. Use targeted checks per slice.

## Source and deployment decisions

Follow the [Developer changelog](https://aistudio.google.com/docs/changelog),
[Cloud releases](https://docs.cloud.google.com/gemini-enterprise-agent-platform/release-notes),
[API reference](https://aistudio.google.com/api-reference),
[versions](https://aistudio.google.com/api-reference/api-versions),
[migration guide](https://aistudio.google.com/docs/migrate-to-interactions)
and [deprecations](https://aistudio.google.com/docs/deprecations). Check model
announcements, geography and access separately from protocol availability.
Compare beta discovery with stable `$discovery/OPENAPI3_0?version=v1` and
the Interactions document with separate stable references. A beta superset,
experimental config flag or GA model cannot settle operation availability.

Pin released [Python](https://github.com/googleapis/python-genai) and
[TypeScript](https://github.com/googleapis/js-genai) tags and commits. Inspect
generated and handwritten serializers, converters, HTTP defaults, live.py,
live.ts and dedicated connection paths. Resolve disputes against the same
backend and version, consulting Go or Java where helpful. Record lag, preview
status and decisions. For released documented features ahead of schemas, add
manual rows with eligibility, public fixtures and recheck triggers. Seek a
public contract for SDK-only or opaque shapes or mark them blocked.

| Target | Positive and negative fixtures |
| --- | --- |
| Developer | Default beta, explicit v1, independent interactionsApiVersion and reset to inheritance. Assert exact beta Api-Revision, stream flag, SSE Accept and applicable alt=sse on create and replay. |
| Vertex and Enterprise Agent Platform | Global, dedicated us/eu rep and regional hosts. Check OAuth or supported Cloud key placement, project/location exactly once, publisher scope for model calls only, list limits and global Deferred v1 model creation with background and store. Exercise poll, attach, cancel and invalid combinations. |
| Express and gateways | Explicit projectless mode and base for Cloud Interactions, both scope values absent. Test partial scope rejection, unsupported siblings, prefixes, ports, repeated queries and precedence. Do not infer Live support. See [#727](https://github.com/davidmigloz/ai_clients_dart/issues/727). |
| Bidi and adjacent protocols | Developer key versus constrained v1beta, ephemeral query access_token versus permitted native Token header, project Vertex native bearer v1/v1beta1 with qualified model. Check browser header failures, Genie auth_token versus general authTokens and Lyria. Assert no credential forwarding or disclosure in errors, logs and handles. |

## Regression fixtures

Start with the [November record](../specs/api-alignment-2026-11-28/README.md).
Verify documented rejection or pass-through according to the package contract.

- #111, #434, #648, #651–652, #679. GenerateContent unary/SSE and Interactions create/get/stream/resume, idle abort, checkpoint ownership, stored versus stateless replay, background poll/cancel, failed terminals and no duplicate usage or beta leakage.
- #292, #657, #683–685. Preserve ordered Parts and exact decoded thought signature bytes through parallel calls, IDs, results, unknowns and replay. Separate retrieval, Decisions, deferred MCP, Vertex progressive arguments and Live scheduling.
- #650, #668, #676. Test model-specific thinking levels and budgets, nested JSON Schema keys and references, typed alternatives, speech, media, invalid combinations, old forms and partial versus complete, stored and writable shapes.
- #294, #298, #654, #661. Check both backends’ single and batch embeddings, dimensions, task and options. Exercise inline and uploaded images, audio, video, document pages and sheet slicing in inputs and nested tool results.
- #169, #275, #306, #660, #674, #682, #688. Exercise Files, File Search, GCS OAuth registration, optional timestamps, raw downloads, resumable offsets, cache expiry, batch and model-scoped operation polling, pagination, errors and cancellation.
- #653, #665, #671, #678, #687. Exercise constrained routes, VAD writes and old reads, last usable checkpoint, canceled upgrades and avatar startup retention.

Compare pinned OpenAI opening-buffer recovery and Responses replay, standalone
Realtime browser subprotocols and Anthropic credential and timeout races.
Keep Google authentication, retry, recovery and SSE semantics local.

## Documentation and runtime evidence

Lead with the explicit stable Interactions quickstart and explain beta
inheritance. Keep GenerateContent and Vertex prominent and collapsible Usage
topics synchronized with the contents. Check runnable workflows for managed
agents, token minting, Live, Lyria, Genie WebRTC, media and browser limitations
against the index, llms.txt, Dartdoc and migrations. Keyword matches alone are
insufficient. Compile old examples against their published version and new
ones against the candidate. Execute only with mocks or local test harnesses.

From packages/googleai_dart run one package matrix. Include affected model
and auth tests. Record actual executions and skips for each Chrome compiler.
Separate minimum-SDK analysis, compilation and execution from stable and
lower-bound dependency resolution.

```bash
dart format --output=none --set-exit-if-changed .
dart fix --dry-run
dart analyze --fatal-infos --fatal-warnings .
GOOGLE_GENAI_API_KEY=offline-unit-fixture dart test --reporter=failures-only test/unit/
GOOGLE_GENAI_API_KEY=offline-unit-fixture dart test --reporter=failures-only -p chrome -c dart2js,dart2wasm test/unit/live/ test/unit/genie/ test/unit/resources/
dart pub publish --dry-run
```

Inspect package contents and warnings. Assess exhaustive switches, nullable
GCS timestamps, Live boolean and decimal-string migrations together. Recommend
the highest required package-wide bump.
