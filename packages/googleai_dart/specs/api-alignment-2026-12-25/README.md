# December Gemini alignment plan

[Parent #755](https://github.com/davidmigloz/ai_clients_dart/issues/755) tracks googleai_dart only. Freeze at 2026-12-25 UTC, main `b88da47511b49bc96400facaa6cac0429dcd58a9`. Public files match googleai_dart-v14.0.0. Carry forward the [November decisions](../api-alignment-2026-11-28/README.md), including [core](../api-alignment-2026-11-28/core-delivery.md), [Interactions](../api-alignment-2026-11-28/interactions-delivery.md) and [Live](../api-alignment-2026-11-28/live.md). Those provide historical evidence, not proof of current server behavior.

## Frozen evidence and reproduction

[pins.json](pins.json) lists SHA-256 snapshots and v3.12.0 commits for [Python](https://github.com/googleapis/python-genai/tree/fbf8b6b61fd370863164474307e48c71bcbc0962/google/genai) and [TypeScript](https://github.com/googleapis/js-genai/tree/07312814319c71ab8cdafabbd571242c280c2b04/src). Compare each against v3.6.1 in the base spec_metadata.json. [Sources](sources.jsonl) records capture name, request and final URLs, UTC and SHA-256. Recheck later releases separately.

Use the [joint instructions](../../.agents/google-alignment.md) in a detached baseline worktree. Give both skills private output directories. Save each source under its capture name in raw/, retaining the three acquisition lists sources.json, more.json and bidi.json (rows as above, prefix final URL with HTTP status and a space). Archive the public Interactions bytes once and normalize via api_toolkit.config.write_json. Use local fetch for Live. Keep latest-interactions.json and latest-live.json in raw/. No semantic patches. The latter differs only in bytes from both committed files. Do not duplicate history for formatting.

**Blocked core refresh** — neither configured discovery key was available. Reacquire authenticated v1beta and v1 documents in an authorized environment and rerun raw, normalized and stable comparisons before claiming full discovery currency. Retain revision 20261126. Main self-comparison cannot detect upstream changes. Use dated guides and released converters independently. No hosted model, socket or integration tests.

Run the paired all and changed checks against the frozen SHA with empty scratch, then stage the candidates and run review and changed verification again. Before promoting, rerun with matching mappings and candidate overlays. Pin both reference adapters to Python above. `audit --checks all --include-excluded` fails on fileless skip entries (package directory). For diagnostics only, change the guard in _schema_property_coverage from exists() to is_file() in scratch, overlay the candidate and save JSON as logs/{main,interactions}-audit next to raw/. Revert the guard. Stock reference-only audits also ran. Run `python3 inventory.py /path/to/raw` here. Compare digests before using a later capture.

| Inventory | Interpretation |
| --- | --- |
| [Operations](operations.jsonl) | Spec, method, physical path, operation ID, equality, plan, issue. 94 Developer v1beta main and 44 GAOS operations. Compare the latter against stable refs before opting out of beta. No separate top-level webhooks collection. Webhook operations are under paths. |
| [Schemas](schemas.jsonl) | Spec, name, change, owner, direct fields and frozen manifest matches (key, kind, class, file, rationale). Empty lists require audit or manual evidence. Never infer support from a name match. |
| [Main](main-matches.jsonl) and [Interactions](interactions-matches.jsonl) | Adapter selection, symbol, file and missing keys. 204/248 and 174/214 matches respectively. These exclude some raw schemas. Manual checks must cover all 251 and 221 entries including aliases, exclusions and sealed dispatch. Stale names for AgentOption, ModelOption and ThoughtSummary require reconciliation. |
| [Raw delta](delta.jsonl) | Full parsed Interactions comparison by escaped JSON pointer and action. Added/removed subtrees are atomic. Inspect either pinned document at the pointer. Includes documentation, array members, requiredness, inline parameters, responses and extensions. Normalized review selects 21 types, including 8 additions. Nested union, enum and skip changes still require manual coverage. |
| [Bidi](bidi.jsonl) | Client/server wrapper, message, field constraints and baseline Dart file or ancillary status. Shared config, endpoint, voice and enum tables follow. Developer v1beta and native Vertex v1/v1beta1 are distinct. See the November protocol record for auth, eligibility and dispatch fixtures. |

The full baseline had zero errors for each spec, with 3 main, 14 Interactions and 4 Live warnings. All self-controls selected no changes. The staged Interactions comparison reported 30 implementation and 8 consistency errors. Live local comparison is empty. Baseline strict analysis, format, dry fixes and 2,082 VM tests passed. Preserve raw exit codes separately. Reference extraction succeeded, reporting 20 resources and 936 types for main but only one resource and 11 utility exports for Interactions. Grouped method count zero is not coverage. Inspect _gaos/models, _gaos/templates.py, _gaos/agents.py, _interactions_websocket.py, src/gaos, src/_interactions_webrtc.ts, live clients and converters directly.

## Delivery after #756

| Owner | Acceptance and previous gaps |
| --- | --- |
| #757 core | Compare types.py and src/types.ts plus model converters. Cover request cache_control off, usage service tier, AUTO processing, image tasks, backgrounds and mask metadata, tool names, response fields, nested Schema and FunctionDeclaration, legacy tuning, metadata and #727. Check generation, count, SSE, embeddings, batch, files, downloads and operations. Keep dynamic, files:register and upload aliases distinct. Exclude retired PaLM text calls and unsupported ownership transfer. Skip duplicate RPC environment shapes in favor of GAOS. Raw predict covers provider-specific media helpers where available. Dedicated Cloud administration and tuning jobs belong outside this package. Async wrappers and Python serializer utilities have no Dart wire surface. Check 529 retry policy without changing retry safety. |
| #758 agents | Developer beta template CRUD, list pagination, agent PATCH, template references, environment input and environment_id output. Check update_mask, versioned IDs, headers, existing credential bindings and signed upload. |
| #759 Interactions | Developer beta system_input plus added/removed tools, request-only cache_control, stream_function_call_arguments, AUTO video, annotations, citations, image task, background, 8K, MCP credential and WordInfo language_code. Check v1 separately, GET replay and Cloud list, global Deferred and regional routes. Retain unknown payloads and historical decoders. |
| #760 transports | Compare [Live Interactions](https://aistudio.google.com/docs/live-api/live-interactions#wire-events) client create/connect/update/complete/cancel/disconnect, input, audio, video, function results and inbound status, reconnect, audio, transcripts, interruptions, steps, usage, errors and tools. Test scoped token mint/revoke, store false, Duplex standby and WebRTC events channel separately from Genie. Recheck Bidi multi-speaker, history, transcription #728, cancellation, resumption and gated November exclusions. Shared types belong to #757 with Bidi acceptance here. Track shared verifier work in #725. |
| #761 integrated | Reconcile mappings and skips (#726), examples, docs, migration, promotion and supported platforms. Compare OpenAI startup buffering and replay, Realtime browser auth, Anthropic timeout and credential cleanup at baseline. Rerun the joint historical issue matrix, VM, Chrome JS and Wasm, minimum SDK and dry run. Verify affected contracts and integrated CI. |

[December announcements](https://aistudio.google.com/docs/changelog) and [retirements](https://aistudio.google.com/docs/deprecations) govern hosted availability. Lyria RealTime was deprecated December 8 and shut down December 15 with no reroute. Keep legacy decoding and custom gateways. Point new users to non-streaming Lyria 4. Argon was announced December 1 and redirected December 15 for existing projects, unavailable to new projects. Omni 1.1 redirects from December 10 and 2.5 Flash/Pro from December 1. Do not infer final shutdown dates from redirects. Helium, Decision 2, Nano Banana 3, Live 1, Duplex and Transcribe 1 accept string IDs. Check tier, version and geography separately. Preserve prior model defaults unless retired. Revisit pricing and 529 behavior in January.

Plan has no public API impact. New sealed cases or enum values may require a major version for exhaustive callers. Reassess against 14.0.0 before merging implementation. Leave version, changelog, tags and publication untouched.

## Routes and dispatch outside normalized selection

[Live Interactions wire reference](https://aistudio.google.com/docs/live-api/live-interactions#wire-events) and [Duplex](https://aistudio.google.com/docs/live-api/duplex) govern the following implementation rows under #760. All are Developer v1beta for gemini-live-1 and gemini-live-duplex-1 except where qualified. WS means WebSocket and RTC means WebRTC. Use a separate public Live Interactions resource with offline HTTP captures, loopback frames and an injected RTC peer. Retain raw future events.

| Direction and route or event | Planned public evidence |
| --- | --- |
| POST /v1beta/interactions | Backend key, store false, no input or silent input_mode with seed. No agent or agent_config. Decode ID-only response. |
| POST /v1beta/interactions/{id}/auth_tokens | Key, optional expire_time, scoped auth_token and expires_at. |
| DELETE /v1beta/interactions/{id}/auth_tokens/{token} | Key and hex suffix, accept full token at Dart boundary. |
| POST /v1beta/interactions/{id}:webrtc | Key or scoped auth_token, offer_sdp and answer_sdp, events channel, RTP tracks. |
| WSS /v1beta/interactions/live | Native x-goog-api-key or auth_token query. Browser uses scoped token. |
| Out interaction.create, interaction.connect | WS only. Direct creation with key or attach to ID. |
| Out interaction.update | Key only. Duplex allows custom tools only. |
| Out interaction.complete, interaction.cancel, interaction.disconnect | End, abort or detach separately. |
| Out input | Discrete content on Live 1 only. |
| Out input.audio.append, input.audio.activity_start, input.audio.activity_end, input.audio.stop | WS PCM16 at 16 kHz. Manual VAD and pause on Live 1 only. |
| Out input.video.append, function_result | JPEG, stream ID, asynchronous tool ID and result. |
| In interaction.created, interaction.connected | WS creation ID versus ID-less attach acknowledgement. |
| In interaction.status_update, interaction.requires_reconnection | Cumulative usage and idle flags, clean detach before reconnect. Caller owns recovery. |
| In interaction.completed, interaction.cancelled | Preserve terminal usage and event order. |
| In output.audio.start, output.audio.append, output.audio.stop | WS PCM16 at 24 kHz. Do not equate audio stop with an idle turn. |
| In output.transcript.start, output.transcript.delta, output.transcript.stop, output.interrupted | Preserve source, ID, interim/final and text. Interruption on Live 1 only. |
| In function_call, step.start, step.delta, step.stop, usage_update, error | Preserve arguments, step payloads, counters and failure details. |

#758 must forward the ListAgents template filter per Python _gaos/agents.py and TS src/gaos/models/operations/list-agents.ts. The [versions table](https://aistudio.google.com/api-reference/api-versions) allows v1 webhooks independently of beta agents. Check WebhooksResource and examples. #759 covers Cloud GET /interactions via InteractionsResource.list, excluding Express, per [Cloud reference](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/models/interactions-api). #757 covers Vertex POST :fetchPredictOperation via ModelsResource.fetchPredictOperation and tests projectless model calls separately from the SDK projectless Interactions path (#727). Where no supported route is established reject before transport.

Reuse November custom operation and tuning decisions for the three main adapter omissions. GAOS workspace transfers use resumable upload and raw bytes for UploadEnvironmentFileRequest/Response and HttpBody. RunTriggerRequest, RotateSigningSecretRequest and PingWebhookRequest are resource-level bodies. Check ThoughtSummaryContent against step dispatch rather than relying on adapter selection.

#757 also covers Cloud-only POST {model}:computeTokens (Python models.py, distinct from countTokens), and Developer-only cacheControl (JS _models_converters.ts). #760 must account for SDK media.active and media.standby alongside guide-only usage_update. Use Python _gaos/types/interactions/standbyconfig.py for the 5–60 second idle_timeout_seconds range. Test the raw event channel even when a guide omits an SDK event.

See the [delivery record](delivery.md) for finalized mappings, dispositions, verification and migration guidance.
