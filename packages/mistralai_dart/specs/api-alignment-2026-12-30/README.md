# December 30, 2026 alignment

[Tracker #876](https://github.com/davidmigloz/ai_clients_dart/issues/876) covers
9.0.0 on main at `2af049a09bf67044d1d8f9a412b4ed5cfda915ab`.
[Implementation and promotion #877](https://github.com/davidmigloz/ai_clients_dart/issues/877)
owns **all** inherited and changed rows below, including documentation,
regression tests and release readiness. The prior issue numbers identify
the original fixtures. Land the client and schema together so the changed
audit enums and mappings are always checked against matching inputs.

## Sources and reproduction

Freeze at December 30, 16:59:41 UTC. The [release notes](https://docs.mistral.ai/resources/release-notes)
still end at December 21. Compare the [API reference](https://docs.mistral.ai/api)
and [migration guides](https://docs.mistral.ai/resources/migration-guides)
against the exported guides. No newer released Python or TypeScript tag.

| Source | Commit or SHA-256 |
| --- | --- |
| [YAML](https://docs.mistral.ai/openapi.yaml) | `a26f1b889078a2a8d8c769ad34ea5fe4822476bb93b136fb80e5f34bee00fc14` |
| Sorted JSON 1.0.0 | `49a010003da0a7c7d34b607e92ff1694bf4044aac0f4420a03b9443acb5d9bf0` |
| [Guides](https://docs.mistral.ai/llms-full.txt) | `e3b0d4bbca3a2ea0b3d365391fcf4f9c579932504dac05c24c3da966db110f3e` |
| [Python v3.14.0](https://github.com/mistralai/client-python/tree/b53a00c8156b802392f86d12474ba4d1b4a78f38) | `b53a00c8156b802392f86d12474ba4d1b4a78f38` |
| [TypeScript v4.3.0](https://github.com/mistralai/client-ts/tree/a650fd1da77d34997799f725f46a153603fa33cd) | `a650fd1da77d34997799f725f46a153603fa33cd` |

Use the [package recipe](../../.agents/skills/openapi-mistral/SKILL.md).
yq 4.53.3 and Python 3.15.0 with PyYAML 6.0.5 agreed byte for byte.
All six Admin maxima are integers. From repo root with history available,
put the pinned SDK trees under replay/python and replay/ts. Use the
archived JSON as candidate or the promoted specs/openapi.json.

```sh
p=packages/mistralai_dart/specs
git show 2af049a09bf67044d1d8f9a412b4ed5cfda915ab:$p/openapi.json > replay/openapi.json
python3 $p/api-alignment-2026-12-25/inventory.py replay --check
python3 $p/api-alignment-2026-12-30/inventory.py "$candidate"
```

## Inventory and acceptance

Apply [delta.jsonl](delta.jsonl) by exact key to the preceding
[operations](../api-alignment-2026-12-25/operations.jsonl) and
[schemas](../api-alignment-2026-12-25/schemas.jsonl). Each line lists the
key, change and full set of changed paths, treating arrays as units.
For changed entries use the new snapshot for media, parameters and errors.
Keep existing support and fixture ownership for all other keys, including
the [supplemental transports](../api-alignment-2026-12-25/README.md#supplemental-transport-inventory)
and [alternative coverage](../api-alignment-2026-12-25/verification.md#schema-and-skip-decisions).
No route or schema was removed. Tags changed, no top-level webhooks.
Of 381 operations, 351 are unchanged, 25 edited and five already implemented
SDK destination operations now public. Self-revocation and three completion
stream variants remain supplemental. Of 1,198 schemas, 16 are new, 50 edited.
Recheck the following through public imports and literal offline fixtures.

| Contract and decision | Dart and verification under test/unit |
| --- | --- |
| Nine inference 422 responses now carry code, param and locations. Keep historical error reads and avoid echoing raw inputs in messages. | ApiException, error interceptor and StreamingResource, buffered and SSE error fixtures. |
| Transcription languages, marking, moderation chunks, model limits and speech hints already have SDK support. Check distinct candidates, invalid tags, speech reference conflicts, usage accounting and duplicate stream flags. | client/december_inference, completions_alignment, responses_wire, realtime_audio and resources/audio/voxtral_http |
| Authenticate connectors via the Connectors API. Independently validate timeout_ms (5000–60000, default 30000). Keep older SDK response and persisted fields including age, color and Amazon numbers. Separate supported writes and deprecated options. | VoiceAgentCustomConnector, voice models, client/voice_agents and voice_agent_webhooks |
| Admin APP actors, Git and pricing events and targets, EU zone, member windows and merged budgets need reconciliation. Keep historical nullable budget data. Limit targets use a separate vocabulary. Verify cursor and page bounds, repeated member filters and credential isolation. | MistralAdminClient and billing, client/admin_directory_wire, admin_usage_wire and december_platform |
| App accounts, Linear auth, scopes and connector errors use existing strings and codecs. Recheck deployment sort/group defaults and workflow cursor semantics. Add trigger deactivation state and principal types on trigger and webhook reads. | client/december_platform, december_applications, resources/connectors/connectors_alignment and resources/workflows/deployments_resource |
| Match destination list, create, get, update and empty delete, progress, record statuses and processing error codes to existing SDK behaviors. | client/december_applications, december_compatibility, resources/observability/observability_alignment and resources/libraries/libraries_wire |

Retain the [prior retirement calendar](../api-alignment-2026-12-25/README.md#decisions-to-verify)
including January workspace cutovers. Removed voice fields and deprecated
budget amounts have no announced shutdown date in this export. The
[telephony](https://docs.mistral.ai/studio/audio/voice-agents/telephony)
and webhook guides still lack provisioning routes and worker entitlement
(#627). [Realtime speech](https://docs.mistral.ai/studio/audio/text-to-speech/speak-in-realtime)
still needs native bearer headers (#628). Revisit on public contracts.

## Controls

Full baseline verification selected 965 with zero errors, 57 warnings
and 393 infos. Self-diff selected zero. Replayed both SDK inventories and
the prior evidence check including 280 skips. Candidate review reported
109 errors and 20 warnings across 45 names. Changed implementation had
93 errors including the 16 missing mappings repeated by consistency.
The remaining raw changes include documentation, union alternatives,
references and constraints outside normalized selection. Audit failed
on an empty skip filename (#722). Repeating the prior isolated is_file
workaround yielded 158 warnings, reference status ok at the pinned SHA,
16 resources and 2,476 types but zero inferred methods. Use the two
generated SDK method inventories above for independent route evidence.

Repeat the [incident comparisons](../api-alignment-2026-12-25/verification.md#regression-comparisons)
at this baseline, including timeout changes #847 and shipped skills #839
and #841. Check negative controls, migrations against 9.0.0, examples,
skills, README, llms.txt, publication contents, full and changed checks,
shared contracts, VM, JS, Wasm, minimum SDK and integrated main CI.
No live APIs or release actions.

Additional prior gaps to exercise in #877 include incomplete moderation
parts, [speaker reference limits](https://docs.mistral.ai/studio/audio/speech-to-text/diarize-speakers),
realtime turn detection conflicts, destination selector validation and
obsolete speech context and client-session guidance.

## Supplemental guide scan

Search the pinned guide export for `api.mistral.ai/` and versioned relative
paths. Compare each method and path to the inventory, retaining previously
covered socket and helper rows. Before #877,
[guide routes #881](https://github.com/davidmigloz/ai_clients_dart/issues/881)
owns these public bearer operations outside both SDKs. Test exact routes,
bodies, headers, errors and redaction in client/guide_routes_test.dart.

- [Web filtering](https://docs.mistral.ai/admin/identity-access/web-search-domain-filtering)
  uses an organization key on Mistral cloud. User keys require an organization
  admin. Add GET and PUT /v1/web-filters/config with nullable read and boolean
  write, then GET and POST /v1/web-filters/domains/{list}, GET and DELETE
  /v1/web-filters/domains/{list}/{domain} and POST
  /v1/web-filters/domains/{list}/batch-delete for each of allowed and blocked.
  Exercise 404, 409, 422 and empty 204. No local Suite filter store.
- [Studio session example](https://github.com/mistralai/cookbook/blob/34edeec9f83c1e8ee155a7c2f7d8878c7f0d002b/mistral/agents/spring_ai_studio_agent/step-3-ai-studio/backend/src/main/java/com/example/assistant/StudioAssistant.java)
  supplements the two pinned SDKs. Use POST /v2/agents/sessions,
  POST /v2/agents/sessions/{id}/turn/start and GET
  /v2/agents/sessions/{id}/events/history with cursor and limit. Also GET
  /v2/agents/sessions/{id} for patched_agent_id (export line 220123).
  Preserve unknown events. Running the Python agent worker is outside Dart.
- [Managed deployment guide](https://docs.mistral.ai/studio/deployments/managed/workflows/deploy-paths)
  uses PUT /v1/secrets/workspaces/{workspace_id}/{name} with a value string.
  Protect request and error bodies. No read or list contract inferred.

Use current Admin x-api-key routes in AdminVibeAnalyticsResource for
[analytics](https://docs.mistral.ai/admin/admin-api/usage-metrics).
The three legacy GET /v1/admin/analytics/lechat/usage/by_{user,agent,time}_stats
examples correspond to vibe/work and the two GET
/v1/admin/analytics/vibe/usage/by_{workspace,organization} to vibe/code.
Use the canonical routes tested in admin_usage_wire, without automatic
fallback. The CLI's /v1/datalake/events telemetry is not a consumer API.
Keep canonical fine-tuning paths over deprecated /v1/fine_tuning/jobs
examples, /tools/{name}/call over the old connector /call_tool cookbook
and /v1/context/search-indexes over /v1/rag/managed_indexes. Shutdown dates
are unknown. Recheck if the current reference restores these routes.

In #877 add the missing actor_service_account_id and actor_api_key_id
filters to GET /v1/admin/audit-logs. Document v1 deprecation and the risk
of repeats or omissions on tied timestamps. No withdrawal date is given.
Track GET /v2/admin/audit-logs in #882 pending a cursor and response contract.

[Usage limits](https://docs.mistral.ai/admin/billing-usage/limits) mentions
/v1/admin/workspaces/{id}/spend-limit for earlier monthly limits. Keep
that historical setting separate from organization caps. Revisit when
Mistral publishes a verb and payload. Use the supported workspace target
on Admin spending limits for new rules.
