# December verification

[Source audit](README.md) · [Tracker and reviewed commits](https://github.com/davidmigloz/ai_clients_dart/issues/750) · [Migration](../../MIGRATION.md)

Reproduce the inventory from the frozen archive first. Then run
`python3 packages/mistralai_dart/specs/api-alignment-2026-12-25/evidence.py`
from this revision. It checks the canonical digest, inventory membership,
schema declaration or skip links and fixture references. Deliberately
replacing the monthly usage and spending cap calls or changing the scorer
template path failed the check. Exchanging both schema declarations or
swapping calls in the trigger and spending fixtures also failed. Dart tests exercise the actual wire behavior.
Use this dated check on the promotion revision, since later snapshots will
change the expected digest and mappings.

## Implementation record

Follow the [November table](../api-alignment-2026-11-27/verification.md)
for inherited operations. Compare the December operation rows by HTTP verb
and template, including the fragment table in the source audit. The 376
records include 282 unchanged, 63 modified and 31 added. Six SDK-only
operations cover destination CRUD and workspace key self-revocation. Three extra
SDK streaming keys share their base transport. The deprecated group
provisioning route has a supported assignment replacement. Use session
POST close even where the old DELETE remains advertised.

Fixtures below are relative to test/unit, omitting the test suffix.
The client's public barrel is the import boundary for the December suites.

| Scope and public surface | Evidence and limits |
| --- | --- |
| [#784](https://github.com/davidmigloz/ai_clients_dart/pull/784) · Chat, Responses, moderation, model discovery, watermarking | client/december_inference, completions_alignment, responses_wire and inference_alignment. Check JSON vs multipart, text and structured content, copy, replay and stream deltas. Detection verdicts are independent. Model IDs remain strings. |
| Audio, live sessions and signed deliveries | resources/audio/voxtral_http, client/realtime_audio, realtime_audio_loopback, voice_agents and voice_agent_webhooks. Candidate languages, manual flush and completion event differ from speech hints. Keep native bearer auth and browser transcription session exchange separate. Session updates go through the backend. |
| [#789](https://github.com/davidmigloz/ai_clients_dart/pull/789) · MistralAdminClient | client/admin_directory_wire and admin_usage_wire exercise 49 inherited operations. client/december_platform adds 16 spending operations and single user creation. Check x-api-key isolation, role assignments, pagination, missing actions and creation-only secrets. The Admin barrel exports all ten resources and keeps the transport internal. |
| Billing, service accounts, self-revocation and connector gateway | client/december_platform, platform_wire, platform_redirect_io and resources/connectors/connectors_alignment. Bearer auth, suspension, filters, named credentials, proxy status and route confinement. Workspace credentials differ from legacy organization records. |
| [#797](https://github.com/davidmigloz/ai_clients_dart/pull/797) · Workflow runs, deployments, triggers, prompt search | client/december_applications and resources/workflows/workflows_alignment, executions_stream_logs and deployments_resource. Scheduler discovery, split history events, idle cancellation, resume ID, terminal events without payloads, errors, old backend and current worker sources. Trigger state and activation differ from webhook delivery. |
| Managed Search and Observability | client/december_applications, managed_search_indexes, managed_search_query_errors and resources/observability/observability_alignment. Check patch vs filtered deletion, nested errors, dataset queries, scorer versions, sparse progress defaults, pass statistics and OTLP header omission, replacement and explicit clearing. OTLP export to the collector uses the application's OpenTelemetry exporter. |
| [#754](https://github.com/davidmigloz/ai_clients_dart/issues/754) · Agent, ToolCall and libraries | client/december_compatibility, models/tools/tool_call, resources/agents/agents_resource and resources/libraries/libraries_wire. Check identity, nullable index clearing before replay, nested page replacement, group grant identity, nullable grant targets, status and billing refusal after polling, and historical responses. |

## Schema and skip decisions

The 1,347 rows cover all 1,182 current schemas, 14 removals and 151
supplemental records. Match by manifest schema or key, then use the
same-name Dart declaration or the inline mapping in evidence.py.
The [manifest](../../.agents/skills/openapi-mistral/config/manifest.json)
is the per-name record of aliases, exclusions and skip reasons. Its 1,245
entries include 965 direct checks and 280 acknowledged skips. The skip
fixture pins the exact names. Compare each skip's note, file and schema
with the following families. A historical reader does not establish a
current server guarantee.

| Skipped family | Alternative and direction | Fixture or exception |
| --- | --- | --- |
| Admin roles, group aliases, obsolete key actions, former user and workspace shapes | Role names and UUIDs pass through the directory requests. Use current Admin types on reads, preserving legacy actions when present. Assign a workspace through the group. | admin_directory_wire, admin_usage_wire and december_platform. No new writes to retired provision. |
| Spending, service account kind and target discriminators | Read open currency, scope, group, kind and source strings. Write period, anchor, product and exemption targets directly where applicable. | december_platform |
| Admin, rate limit, validation and index errors | Error interceptor and ApiException details on failure. Admin key errors deliberately suppress body and headers. Specialized Search exceptions on matching body and status. | platform_wire, managed_search_query_errors, december_applications. No success serializer. |
| MCP, connector metadata, protocol, authentication, confirmations, tool names and execution config | Connector.serverCard and raw nested maps preserve extension fields. ConnectorLocale retains language keys. Tagged connector and OAuth implementations handle writes. Older token and tool records are compatibility inputs. | resources/connectors/connectors_resource and connectors_alignment, models/tools/connector_auth. No separate SDK runtime for MCP types. |
| Embedding, classification, JSON, content, format, stop, tool choice and conversation unions | Untagged lists and scalars, MessageContent, ContentPart, ResponseFormat, StopSequence, ToolChoiceFunction and ConversationEvent perform inline dispatch. SSE unwraps the event before decoding. | client/inference_alignment, completions_alignment, responses_wire, models/content/content_part, models/tools/tool_choice, resources/conversations/conversations_resource |
| Transcription, speech, Voice room, client purpose and Responses envelopes | Multipart builder for input. Typed events or raw future tags on read, including end reasons. Binary speech is bytes. Realtime session purpose is fixed. Legacy room update event remains readable. | voxtral_http, realtime_audio, voice_agents and responses_wire |
| Generic pages, payloads, evaluation and pipeline unions, metric names, workflow attribute values | Generic page and cursor codecs decode typed items. Preserve open JSON in records and trace attributes, discriminate statistics and pipelines, write metric keys as strings. | observability_alignment, models/observability/dataset_record_payload, december_applications and resources/workflows/workflows_alignment |
| Batch endpoint, registry timestamps and sorting, empty deletes | Write endpoint paths and sort aliases directly, reject duplicate aliases on skill creation, read timestamps as strings, return void for empty responses. | resources/batch/batch_jobs_resource, resources/prompts/prompts_resource and resources/skills/skills_resource |
| Historical campaigns, judging, events, legacy connector variants and Vespa | Keep prior resource methods and codecs for existing deployments. Managed Search and current evaluations have separate contracts. | resources/rag/search_indexes_resource and resources/observability/observability_alignment cover related clients. No current schema assertion or promise of service for omitted historical routes. |

Python field leads include camelCase MCP, trace, prompt and skill aliases,
reserved words with trailing underscores, comment matches and inherited
inputs. Compare actual TS remaps before interpreting names as wire fields.
The December fixtures cover the SDK extensions for audio, model limits,
connector scopes, evaluation metadata and progress, and document failures.
SDK RELEASES.md changes to deployment specs, history, billing responses
and errors inform the same tests. See the audit limitation in the source
record and [#722](https://github.com/davidmigloz/ai_clients_dart/issues/722).

## Regression comparisons

Pinned all sibling comparisons to b88da47511b49bc96400facaa6cac0429dcd58a9.
These are mechanism comparisons. No sibling runtime changed.

- Upload #304 and browser header #314. Compare OpenAI FilesResource multipart
  headers (#467) and Google Live browser connector (#653, #678). Mistral
  files use the interceptor chain, preserve file bytes and opt out of
  request ID headers by default. Check resources/files/files_resource,
  files_resource_io, client/request_id_header and request_id_correlation.
  Test retry cleanup and redirects in retry_wrapper and platform_redirect_io.
- Usage #410, cancellation #438 and structured chunks #594. OpenAI
  ResponsesResource (#707, #710) separates streaming and WebSocket state.
  Anthropic StreamingResource forwards idle cancellation and
  MessageStreamEvent preserves unknown events. Compare nested tool
  fields (#560) and stream diagnostics (#549). Mistral accumulates
  tool arguments and content independently. Check client/streaming_content_parts,
  streaming_cancellation, streaming_cancellation_io, responses_wire,
  completions_alignment and realtime_audio_loopback.
- Search #630, 204 #631, redaction #632 and classifier routing #633.
  Repeat error decoding through direct and nested query paths, void
  responses, key, gateway and destination diagnostics, and classifier vs
  moderation routes. See managed_search_query_errors, libraries_wire,
  december_platform, december_applications and inference_alignment.

## Verification before promotion

Both toolkit scopes passed all five checks. Use the source baseline for
`--scope changed --git-ref`. It selects 142 types. A fresh review against
the identical promoted input selects zero. Full implementation changed
from 6 errors, 45 warnings and 355 infos to 0, 57 and 393. Changed results
are 0, 12 and 71. Grouping by severity, name and message removes six errors
and seven infos, retains 45 warnings and 348 infos and adds the following.

- AdminUserCreateIN.roles and Contains.values carry mixed primitive
  alternatives. Preserve the values on the wire. See december_platform
  and december_applications.
- Ten string summaries omit fields intentionally. DeploymentWorkerSpecInput,
  DeploymentWorkerSpecResponse and WorkflowsWorkerSpecUpdate omit build
  inputs. Document, OAuth2AuthorizationCodeAuthMethod and StreamEventSsePayload
  summarize state. WorkflowExecutionResponse and the Events, OTel and
  Summary trace responses omit error bodies. Serialization is independent
  of diagnostic output.
- The 45 infos concern optional defaults, role and primitive unions,
  open spending strings, actor aliases, decimal prices and error tags.
  DetectionResponse maps both string verdicts to nullable booleans and
  back. ServiceAccount.ownerType is an open string. OAuth token endpoint
  authentication uses a Dart enum. The Document summary and PriceData.price are
  full-only additions. GoalSpec has an inherited Object warning in
  changed scope.
  Use the inline mapping and wire fixtures above. Older generator
  limitations remain tracked in [#724](https://github.com/davidmigloz/ai_clients_dart/issues/724).

Formatting, dry fixes and strict analysis passed. VM passed 2,683 tests
with three environment cases skipped. Those three passed with a synthetic
key. Chrome JavaScript and Wasm each passed the original 132 targeted
tests with one native-only skip. See #750 for the post-review rerun. The two offline key and webhook examples ran. All 45
examples are indexed in README and the regenerated llms.txt. Analyzed
49 README Dart blocks and current migration replacements with typed
application inputs. Historical before examples target earlier libraries.
Live writes, proxy destinations, managed worker runs and account-specific
operations use mocked fixtures instead of live examples.

Six relevant shared contract checks passed independently. Python 3.13
with tiktoken ran all 308 tests. Four failures concern OpenAI's fineTuning
README and changed Chat metadata diagnostics, plus Google Interactions
DynamicAgentConfig.type. These provider baselines are outside #750.
The initial Python environment also lacked tiktoken. The first publication
dry run warned about uncommitted changes. See #750 for clean-tree dry run,
minimum SDK CI, exact review heads and integrated results.

Propose 10.0.0 for the source breaks listed in MIGRATION.md. No version
or release artifacts changed. [#627](https://github.com/davidmigloz/ai_clients_dart/issues/627)
requires public Voice provisioning and worker access contracts.
[#628](https://github.com/davidmigloz/ai_clients_dart/issues/628) requires
a browser-safe speech credential and handshake. Neither is assumed here.
