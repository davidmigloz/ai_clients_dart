# December 25, 2026 API alignment

[Parent #750](https://github.com/davidmigloz/ai_clients_dart/issues/750) starts
from 9.0.0 at `b88da47511b49bc96400facaa6cac0429dcd58a9`. Only skill files
changed in this package after the release tag. See [November verification](../api-alignment-2026-11-27/verification.md)
for inherited public fixtures, retirement decisions and [#634](https://github.com/davidmigloz/ai_clients_dart/pull/634).

## Frozen sources

| Input | SHA or SHA-256 |
| --- | --- |
| [YAML](https://docs.mistral.ai/openapi.yaml), 2026-12-25 22:02:41 UTC | `f9927e4a9ea7b6de550c6650ecd0ece20dc1fbe2553cf8e360c54cbe20ce8bc4` |
| Sorted JSON, version 1.0.0 | `40eff44fd2db6a66bad868ca0274e3f2a20fc639d8c843f6d42e6c5ae446953b` |
| November canonical | `bfc5e48ee2299075592422b120a2a069e1fb65834a5cfb80ffca72f8b4f89260` |
| [Python v3.14.0](https://github.com/mistralai/client-python/tree/b53a00c8156b802392f86d12474ba4d1b4a78f38) | `b53a00c8156b802392f86d12474ba4d1b4a78f38` |
| [TypeScript v4.3.0](https://github.com/mistralai/client-ts/tree/a650fd1da77d34997799f725f46a153603fa33cd) | `a650fd1da77d34997799f725f46a153603fa33cd` |
| [Documentation export](https://docs.mistral.ai/llms-full.txt), December 25 UTC | `8709e1c57357653bd558722d8dc1874fc208f1b9d0c099b94168070bb0ddbf58` |

Use the [package recipe](../../.agents/skills/openapi-mistral/SKILL.md) with
yq 4.53.3 and Python 3.15.0. PyYAML 6.0.5 produced identical sorted JSON.
All six Admin maxima are now integer literals. Keep the approved openapi.json
and clean SDK checkouts named python and ts in one directory. From repo root run

```sh
python3 packages/mistralai_dart/specs/api-alignment-2026-12-25/inventory.py "$archive" --check
```

[Operations](operations.jsonl) tracks all 376 records, including 31 additions
and 63 edits. Compare parameter arrays as units and keep the original paths.
Use each response media type separately. Three extra SDK stream keys share
the JSON endpoint definition. Both SDKs expose six additional method/path
pairs. Admin uses its [dedicated organization key](https://docs.mistral.ai/admin/admin-api/authentication)
on Enterprise. SDK filenames identify candidate serializers, not test results.
[Schema records](schemas.jsonl) include all 1,182 named schemas, 14 removals and
baseline manifest-only entries. The first owner coordinates shared changes.
Check skips against actual wire data even where an old note suggests exclusion.
The other document change is tags. There are no top-level webhooks.

## Implementation and verification plan

Each issue depends on this inventory. Use public imports and literal offline
fixtures for each operation, nested fields, unknown responses, partial events,
request reuse, cancellation and credential isolation. Update examples with each
slice. Retain historical readers where a schema disappears.

| Owner | Acceptance and starting fixtures under test/unit |
| --- | --- |
| [#751](https://github.com/davidmigloz/ai_clients_dart/issues/751) | Chat, Agent and FIM JSON/SSE controls, Responses, marking and detection, moderation, capability cards and multimodal inputs. Extend client/completions_alignment, responses_wire and inference_alignment. Exercise Voxtral 3.1 file, speech, socket and Voice paths through resources/audio/voxtral_http, client/realtime_audio and voice_agents. |
| [#752](https://github.com/davidmigloz/ai_clients_dart/issues/752) | Admin users, roles, keys, spend, limits and billing, account suspension, self-revocation and connectors. Check every split accessor against client/admin_directory_wire, admin_usage_wire, platform_wire and resources/connectors. |
| [#753](https://github.com/davidmigloz/ai_clients_dart/issues/753) | Workflows, run history, deployments, triggers, prompts, Search and Observability including destination CRUD. Extend resources/workflows, resources/observability, client/platform_wire and managed_search_indexes. |
| [#754](https://github.com/davidmigloz/ai_clients_dart/issues/754) | Depends on all three. Check storage, copying, regressions, skip evidence, public exports, migration, docs, example index and package contents. Promote together with metadata and mappings. Repeat both toolkit scopes and shared contracts, VM, JS, Wasm, minimum SDK, publication dry run and merged CI. |

## Decisions to verify

- [Output marking](https://docs.mistral.ai/inference/watermarking) covers Responses
  even where the schema lags. Compare JSON text and multipart file detection.
  Model identifiers remain open for Mistral 5, Clipstral and third-party models.
- [Voxtral 3.1](https://docs.mistral.ai/resources/release-notes/2026-12-21-voxtral-3-1-audio-family)
  and both SDKs establish candidate languages and flush events. Verify
  transcription separately from speech. [Speech](https://docs.mistral.ai/studio/audio/text-to-speech/speak-in-realtime)
  still requires bearer headers (#628). [SIP](https://docs.mistral.ai/studio/audio/voice-agents/telephony)
  remains account-managed. [Webhook setup](https://docs.mistral.ai/studio/audio/voice-agents/webhooks)
  lacks provisioning routes and worker entitlement remains unspecified (#627).
  TS 4 removes the room update RPC. Prefer server PATCH and retain old events.
- [Workspace scoping](https://docs.mistral.ai/studio/connectors/required-changes/workspace-scoping)
  announced December 14 retires legacy organization connections except GitHub
  and Slack App installations on January 6, 2027 for Serverless, January 15
  for Managed Private Cloud and MAIS 2027.2 elsewhere. Preserve existing
  credentials on reads. Check personal and workspace writes.
- [Workflows GA](https://docs.mistral.ai/resources/release-notes/workflows-ga)
  includes trigger controls. Python orchestration plugins, Vibe desktop,
  marketplace submissions, Studio UI, private previews and local evaluation
  runtimes do not establish additional public client routes. Exclude
  announcements dated after cutoff. Preserve November deprecation decisions
  pending explicit shutdown dates.
- Recheck #304 uploads, #314 browser headers, #410 usage, #438 cancellation,
  #594 structured chunks, #630 Search errors, #631 empty deletion, #632
  redaction and #633 classifiers. Compare openai_dart HTTP and Responses,
  anthropic_sdk_dart unions and tool deltas, and sibling browser transports at
  the baseline. Retain Agent identity semantics.

## Diagnostic controls

Baseline full implementation returned 6 errors, 45 warnings and 355 infos.
Five missing copy helpers and split Admin discovery remain open. The clean
changed control selected zero. Before implementation changed verification
reported 322 errors, 109 warnings and 30 infos. Review reported 401 errors
and 109 warnings. Its 142 names include 79 missing mappings and 63 selected
entries. The full structural diff also sees documentation and constraints
outside normalized model selection.

Audit with excluded entries initially failed on empty skip filenames.
In the preparation worktree only, change the read_text guard in dart_inspect.py
from path.exists() to path.is_file() and repeat the package audit. This yielded
253 warnings and Python status ok at the pinned SHA with 16 resources and
2,476 types. Class inference failed for all 16 members, leaving zero extracted
methods. The inventory independently reads generated Python and TS operations.
Beta is flattened in Dart, classifiers are separate, and watermarking needs a
resource. Generated TypedDict names are not direct coverage requirements.
Track discovery and replacement evidence with #722 and manual properties with #724.

The schema inventory's sdk_leads field flags Python names for manual comparison
with TS wire remaps. Aliases, reserved words and comment matches are leads only.
The SDK streams Agent completions as SSE despite the YAML success media type.
Deprecated group provisioning is represented by its replacement assignment
operation. The 151 manifest-only rows include supplemental types and legacy
entries. The script checks the frozen plan, independent of later implementation.

Initial analysis lacked package resolution. After offline pub get, formatting,
dry fixes and strict analysis passed. VM tests passed 2,649 with three
environment-dependent skips. No live endpoints were called.

## Supplemental transport inventory

The following rows supplement the generated operation records. Paths in
operations.jsonl are physical after removing fragments. Use bearer auth on
the HTTP inference routes. Fixtures are relative to test/unit, omitting
the _test.dart suffix.

| Variant | Public entry and wire decision | Fixture | Issue |
| --- | --- | --- | --- |
| Chat #stream | chat.createStream, JSON stream=true, SSE | client/completions_alignment | #751 |
| Agent #stream | agents.completeStream, JSON stream=true, SSE | client/completions_alignment | #751 |
| FIM #stream | fim.createStream, JSON stream=true, SSE | client/fim_wire | #751 |
| Conversations #stream, append and restart | conversations.startStream, appendStream and restartStream, JSON stream=true, SSE | resources/conversations/conversations_resource and client/streaming_cancellation | #751 |
| Transcriptions #stream | audio.transcriptions.createStream, repeated multipart fields with stream=true, SSE | resources/audio/voxtral_http | #751 |
| Connectors #idOrName and #id | connectors.get accepts either reference, update and delete require ID, no stream field | resources/connectors/connectors_resource and resources/connectors/connectors_alignment | #752 |
| WS /v1/audio/transcriptions/realtime | Native bearer or short-lived browser session subprotocol. Add language candidates and input_audio.flush_now → transcription.flush_done without closing | client/realtime_audio and realtime_audio_loopback | #751 |
| WS /v1/audio/speech/realtime | Native bearer only, language, voice_locale, expressiveness and phoneme hints on session.update | client/realtime_audio | #751, #628 |
| LiveKit room | Room credentials and function RPCs. Keep legacy session.updated reads separate from HTTP session PATCH | client/voice_agents | #751 |
| Signed Voice webhook POST to application | Verify call_started, call_ended and call_failed. Add session_updated and session_update_failed with configuration and retry state | client/voice_agent_webhooks | #751 |
| POST /v1/audio/workers/registration-token | Python extra/voice_agents/worker.py requires a supplied control plane. Block hosted support pending endpoint and entitlement | no hosted fixture | #627 |
| GET /v1/workflows/workers/whoami | Python and TS extra/workflows/helpers, bearer scheduler namespace discovery | add worker fixture | #753 |
| /v1/connectors-gateway/{idOrName}/http{path} and /mcp | Python extra/connectors_gateway.py and TS src/extra/connectors.ts. Check confined forwarding, x-credentials-name and Proxy-Status independently of callTool | add gateway fixtures | #752 |
| POST /telemetry/v1/traces | Both extra/observability/telemetry modules configure external OpenTelemetry exporters. Document OTLP collector configuration separately from reading traces. No Dart exporter dependency assumed | documentation | #753 |
| Batch helpers | Python extra/batch/client.py combines existing file and batch job routes. Check upload, polling and retrieval separately | resources/batch/batch_jobs_resource | #754 |

See the [verification record](verification.md) for the promoted mappings, fixture coverage and remaining limits.
