# OpenAI alignment plan · 25 December 2026

See the [delivery receipt](verification.md), [operation evidence](surfaces.tsv),
[SDK and regression decisions](sdk-compatibility.md) and
[diagnostic reconciliation](diagnostics.md). The plan below records
pre-implementation observations. Additional work from the route and schema
review landed under #809, #811, #815, #821 and #826.

[Tracker #762](https://github.com/davidmigloz/ai_clients_dart/issues/762) freezes
14.0.0 at b88da47511b49bc96400facaa6cac0429dcd58a9, 22:02 UTC.
The public library matches the published tag. The [December 12 receipt](../api-alignment-2026-12-12/verification.md)
is the starting point, including its deferrals. This is a work list. A binding,
namespace or SDK method in the [inventory](inventory.tsv) does not establish
wire coverage. Record method and fixture evidence as each ticket lands.

## Sources and reproduction

Use a detached worktree at the baseline. In the main spec config set the URL
to the raw file below, reference_impl.ref to the Python SHA and output_dir to a
clean absolute scratch directory. From the repository root run the package skill's
describe, fetch, review, audit and both verify commands with that baseline.
Keep the raw file and latest-main.json separately. Return to packages/openai_dart on the planning branch and run with absolute paths to those inputs

```sh
python3 specs/api-alignment-2026-12-25/inventory.py "$raw" "$candidate" "$python_index"
```

- [OpenAPI](https://raw.githubusercontent.com/openai/openai-openapi/62d7cac5fbb5ed2cc44ebe113812ed4b490a18a4/openapi.json)
  raw SHA-256 b615d725c7c9044243f884e3a50c02b34f724b9b956e7e84d447df5f403ea1a3,
  normalized 89dafc5139c81d81d005587ed02dc061dc7fb41ed611c8991128efd76b91e745.
  Parsed equality checked. The old file at f74d8bb2 has canonical digest
  b3ee2cf359f1ca0a05c374522652908d905fca40585bea0d5c0eb4bb378958d2.
- [Python 3.76.1 index](https://raw.githubusercontent.com/openai/openai-python/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/api.md)
  and [release notes since 3.68.0](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/CHANGELOG.md).
- [Node 7.82.1 source and changes since 7.74.0](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/CHANGELOG.md).
- [API updates](https://developers.openai.com/api/docs/changelog.md) and
  [deprecations](https://developers.openai.com/api/docs/deprecations.md) on December 25,
  SHA-256 24f342030dd0e7a6353b5c9eb0c973e1cf4a280b47ccba3a6025709de250c284
  and d9477b42ab042273cd0858d244334b8bbff9ad12f014c39b851a16bd45346573.

## Inventory interpretation

The ledger compares entire parsed objects, including inline requests and
responses, status, headers, media, parameters and extensions. Pointers are
relative to the named object. A slash means the entire object, and an array
whose length changed is identified at its containing pointer. Check variants
at those pointers in the pinned documents. No objects were removed at the
inventory level. Always inspect removed fields within modified objects.

| Surface | Added | Modified | Unchanged |
| --- | ---: | ---: | ---: |
| HTTP including beta variants | 12 | 101 | 324 |
| Webhook operations | 1 | 0 | 33 |
| Schemas including event variants | 98 | 387 | 2197 |
| Shared parameters | 2 | 0 | 0 |

Review extracts 12 added and three modified operations and 143 schema
changes. It compares a narrower set of signatures, missing descriptive edits,
examples, rewritten singleton literals and inline changes. Resolve parameter
references 0 and 7 as api_source and model_families. The clean self-comparison
selects zero types but exits 1 with 12 internal export findings. The staged
comparison selects 71 Dart entries, exits 1 and reports 112 consistency
errors, 60 warnings, 250 implementation errors, 36 warnings, 41 infos and
the same export count. These are diagnostics for #771, not a pass.

The unmodified all-check audit including exclusions fails at operations.py
line 3848 when resolving a fileless skip. For diagnosis only, wrap
_schema_manifest_match to return None for fileless results and rerun the
same audit. The pinned grouped adapter reports ok, 134 resources and 137
top-level types with no download warning. It counts zero individual methods.
The Python API index independently identifies 392 methods across 390 distinct method/path
pairs, all in the spec. Check the other 47 against actual resources and
documentation. Treat skips and unmatched entries as manual work under
#722 and #724. Check every trace entry for a shared codec, alias, unsupported
feature or retirement. A missing direct manifest mapping alone proves none
of these.

## Work and acceptance

Use the numbered issues under [#762](https://github.com/davidmigloz/ai_clients_dart/issues/762).
The feature tickets can proceed independently after planning. #771 depends
on all of them. Compare each public client to 14.0.0, including downstream
implementers, const constructors and exhaustive switches. Test every new
method with a local transport and public imports. Include failed requests,
malformed payloads, paging, cleanup and old payloads where relevant.

| Issue | Dart entry points and decisions to challenge |
| --- | --- |
| #763 | ModelsResource and ChatCompletionsResource. The newer GET /models contract supersedes the unpaginated Python and Node lists. Preserve the old call and old responses. Add all five stored Chat operations including required nullable metadata and the distinct content_parts response. Check default storage semantics. |
| #764 | ResponsesResource, Conversations, input tokens, compaction, injection and sockets. Check stable and beta tool changes and audio results through replay, SSE and retrieved items. Compare open_responses, including search results and video cache breakpoints. |
| #765 | ImagesResource JSON and multipart, stored request versus image references, state return and replay, streams and secret redaction. |
| #766 | Live sessions, call accept, media, sideband, fork, usage and transport webhook. Check WebRTC video, ten voices, audio delegation, gain and eagerness against Live 1.2. Compare Realtime transcription updates and openai_realtime_dart. Keep browser handshake restrictions. |
| #767 | AgentsResource and session helpers. Check outcomes, evaluation history, saved environments, creation events, access programs, budget and async action delivery. Python session_list_params.py and Node beta/agents/sessions/sessions.ts both serialize fleet_id. Compare helpers for delayed usage, idle detection and local tool dispatch. |
| #768 | OpenAIAdminClient.organization. Include all historical Admin exclusions, hard limits, project access, usage, audit logs, certificates, roles, membership and API keys. Reconcile expiry policies with newer OpenAPI, organization subscriptions separately from project webhooks, and receiver status separately from dispatch success. Rate-limit source fields appeared in 3.76.0 and 7.82.0 and were withdrawn in both patch releases. |
| #769 | Retry, timeout, cancellation, SSE, socket, upload and webhook regressions from #332, #691 and #718, Python retry deadlines and 401 replay, Node error-body deadlines and invalid millisecond hints. Compare anthropic_sdk_dart at the same baseline for request IDs, casing, credential scope and transport ownership. Keep HTTP/2 with #408. |
| #771 | Every residual schema, helper and documentation check. Reconcile manifest, historical receipts, examples, public docs, migration, aliases and regenerated llms.txt. Rebuild the ledger against final evidence. Verify VM, minimum SDK, JS and Wasm, browser, siblings and publication dry run, then check integrated push CI. |

The ledger records the primary reviewer for each object. Cross-resource changes
also need consumer tests in the corresponding tickets. Live camera input is a
WebRTC media track. Gated model IDs and the law variant use strings, with no
new entitlement implied. Review SDK runtime optimizations separately from
changes to request and response behavior.

## Retirement decisions for review

Use the linked deprecations table. Dates below give notice and shutdown.
Where no separate deprecation date is supplied, use the notice as the
start of the deprecated period. Preserve compatible endpoints, stored data
and old webhooks where supported.

- Assistants, August 26 2025 to August 26 2026. Prefer Responses and Conversations.
- Videos, March 24 to September 24 2026. No direct replacement.
- Evals and reusable prompts, June 3 to November 30 2026. Move prompts into code.
- Self-serve fine-tuning, May 7 to December 15 2026. Job history closed.
  Existing inference follows base model availability. Jobs, checkpoint
  permissions, standalone graders and the out-of-spec GET /fine_tuning/model_limits
  return 410. Existing permissions persist. See #763.
- Image variations returned 410 from May 12 2026, notice date unknown.
  Use image edits. The legacy Realtime sessions and transcription_sessions
  routes point to client_secrets. No separate shutdown date inferred.
- Audio translations, August 26 2026 to February 26 2027. Check Realtime
  translations. The January 11 2027 EU tier change announced November 18
  is specific to the affected model and service combinations.
- GPT-Live-1 and GPT-Realtime-2, December 1 2026 to June 1 2027.
  Do not remove historical model strings or imply retirement of a whole API.

## Additional SDK and event checks

- #769 covers the two POST /oauth/token routes outside OpenAPI. Python
  auth/_workload.py and Node auth/workload-identity-auth.ts use auth.openai.com.
  Python auth/_x509.py and Node internal/auth/x509-token-exchange.ts use
  mtls.auth.openai.com. Compare assertion acquisition, certificate binding
  and renewal with the existing credential callback. Keep Admin management
  distinct from runtime authentication. Never exercise live exchanges.
- #768 owns project subscription writes. ProjectEventTypeEnum adds
  `agent.fleet.finished` and `agent.session.async_action_requested` ahead of
  both released SDK enums. Only the latter adds a webhook receive declaration
  for #767. Retain the unknown-event path for fleet deliveries.
- #767 also checks the persistent value added to both Agent reasoning effort
  declarations. #764 owns Responses reasoning and continuation acceptance.
- #769 checks binary file download and media headers separately from the
  existing text retrieveContent. #763 reviews legacy Completions and the
  September 28 base model shutdown. #771 checks speech and audio translation
  guidance. A legacy marker by itself does not imply a service shutdown.
