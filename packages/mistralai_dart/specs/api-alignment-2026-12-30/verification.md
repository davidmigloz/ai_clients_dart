# December 30 verification

[Plan](README.md) · [Tracker #876](https://github.com/davidmigloz/ai_clients_dart/issues/876) · [Migration](../../MIGRATION.md)

Run inventory.py with the canonical file as its argument and then run
`python3 -B packages/mistralai_dart/specs/api-alignment-2026-12-30/evidence.py`
at this promotion. The latter checks source hashes, history, mappings, audit
vocabulary and destination methods. Negative controls changing the progress
class mapping, swapping an update call, changing PUT to POST and duplicating
an audit wire value each failed. The Dart tests below check actual requests.
Fixture names are relative to test/unit, omitting the test suffix.

## Wire decisions

- [#886](https://github.com/davidmigloz/ai_clients_dart/pull/886) covers
  all 17 new guide calls from #881. client/guide_routes covers
  webFilters, studioSessions and workspaceSecrets including unconfigured
  policy, both domain lists, turn history, failure bodies and redirect
  refusal. Studio text turns preserve raw response JSON. The
  v1 conversation helpers are separate. A mock transport reflecting
  synthetic secret values exposed an exception before the fix. Both
  SDK and Dart timeout categories remain distinct.
- For #877, follow the 96 rows of delta.jsonl. Inference HTTP 422 errors
  use ApiException.validationError in both transports. Test first parameter,
  multiple errors, mixed field and index locations and legacy payloads in
  client/contract_refresh. Unknown JSON stays in details.
  The Search error readers use the complete parsed response there.
  Keep legacy raw details private. See also
  client/completions_alignment, responses_wire and streaming_cancellation.
  ModerationRequest requires complete text or image chunks on reads.
  The two moderation schemas use the existing ContentPart list and batch
  codecs. client/december_inference checks both model card shapes and
  output marking. Read total usage directly because audio has separate counts.
- Audio file and realtime candidate tags share validation. Check the
  file, stream and socket variants in contract_refresh, december_inference,
  realtime_audio, realtime_audio_loopback and resources/audio/voxtral_http.
  Speech validates the effective voice fields after extension keys merge.
  Current hosted Voice connector writes reject per-request authorization
  and timeouts beyond the published range. Use Connectors credentials.
  Keep historical configuration decoding, Amazon numbers and SDK age and
  color properties. No current hosted support is promised for these fields.
  See client/voice_agents and voice_agent_webhooks for lifecycle coverage.
- Admin audit filters in client/admin_usage_wire preserve x-api-key isolation.
  Use AdminAuditActorType.app, the Git and external pricing events and
  targets, and AdminApiZone.euMistral. Keep legacy lowercase target readers.
  LimitTargetType is the separate SpendingLimitTarget.type wire string.
  The Vibe analytics methods use current canonical routes. See #882.
  client/admin_directory_wire covers the other directory and paging paths.
  client/december_platform checks member filters and merged budget copies.
  SeatBudget uses BillingBudgetWindow for BudgetWindowJSON with identical
  required fields. client/contract_refresh distinguishes old omitted
  included from false, rejects explicit null, and checks current and legacy
  seat users and group descriptions. The manifest documents these four
  field-level compatibility decisions. No inferred financial values.
- client/december_applications covers trigger state, service and future
  creator strings on Trigger and Webhook, plus all five promoted destination
  routes. Use span selectors and retain the three header update states.
  Evaluation status filters are lists of wire strings. Progress objects use
  schema defaults on sparse responses. LibraryDocument and ProcessingStatusOut
  keep open process_error_code strings (client/december_compatibility).
  Exercise explicit null keys through models/ocr, models/observability/
  traces_spans_logs_models and client/contract_refresh.
- No new storage or transport for the remaining description, constraint
  and example edits. Keep the existing SDK filters and serializer tests for
  linear_app, scopes_outdated, app accounts and connector errors. Deployment
  ordering still sends order and order_by. The workflow list extension
  change concerns generator pagination instructions only. Keep the cursor.
  The older sharing, copying and Agent identity decisions still apply.

## Diagnostic changes

Full verification moved from 965 to 974 direct checks. All 287 skips are
acknowledged, including the seven alternatives above. See the [earlier
family ledger](../api-alignment-2026-12-25/verification.md#schema-and-skip-decisions)
and per-key manifest notes. The changed selection of 45 covers 29 prior
mappings and 16 additions. Both scopes pass. Changed implementation has
10 warnings and 33 infos. Full has 66 warnings and 412 infos.

The nine new summary warnings concern diagnostic strings on the two model
cards, AuthenticationConfiguration, evaluation record filters, both
evaluation runs, VoiceAgentCustomConnector, BillingBudget and Document.
These summaries deliberately omit fields, including credential-related
data. The previous Document finding changed its field list.
ValidationErrorDetail.loc accepts integer indices and string keys, checked
on decode. Other new infos are open creator, process code, limit target
and status strings, shared seat windows, and defaults for merged, creator,
validation object and progress counters. Both GetBudgetResponse and
AdminSeatBudgetsOut default merged to false when omitted. Explicit null
is invalid. Direct construction, copying and JSON replay agree.
LimitTarget no longer references
the audit enum. Old connector equality warnings miss _resolvedAuthMethods
in both equality and hashing. No export or documentation errors.

## Cross-client and release checks

Apply the [previous incident matrix](../api-alignment-2026-12-25/verification.md#regression-comparisons)
at 2af049a09bf67044d1d8f9a412b4ed5cfda915ab. OpenAI file and Responses
helpers and Anthropic tool deltas retain different envelopes. Compare
wire headers, byte handling, unknown tool content and ownership directly
in client/request_id_header, request_id_correlation, streaming_content_parts,
streaming_cancellation_io and resources/files. Search error and 204
regressions use client/managed_search_query_errors and december_applications.
Keep credentials separate on browser, Admin and workspace transports.
The #847 timeout fix is covered by client/http_timeout and http_timeout_io.
Updated the shipped skills from #839 and #841 to reflect that behavior.

The initial candidate passed formatting, dry fixes, strict analysis and 2,712 VM
tests. The three conditional environment cases passed separately with a
synthetic key. Targeted Chrome JS and Wasm runs passed 162 each with one
native-only skip. Exercised four offline examples and checked all 46 index
entries. The 50 README snippets and migration replacements type-checked
with typed placeholders for app inputs. Wrapper-only unused declarations
and the intentional deprecated v1 audit call remain. The tracker records
final revision results, shared checks, package dry run, exact independent
review heads, minimum SDK and main CI. No integration calls or release.

## Retirement check for #892

At the December 30 pin eleven operations carry deprecated=true. The
[public document](../openapi.json) gives two deprecation dates and
four sunsets, counting the cap read and write separately. Other dates,
including separate announcement dates, are unspecified by these entries.
Recheck at each source refresh and before removing any compatibility path.

| Affected operation | Current behavior and offline evidence |
| --- | --- |
| GET and POST /v1/admin/spend-limit | Retire March 31, 2027. Keep both organization routes for old clients. Use spending.getCap and updateCap on /v1/admin/spending-cap. See admin_usage_wire and december_platform. This is separate from the historical Workspace setting in the plan. |
| GET /v1/admin/audit-logs | Warn about timestamp boundaries. See #882 and admin_usage_wire. |
| POST /v1/admin/user-groups/provision-workspace | Use groups.assignWorkspace and updateWorkspaceAssignment with role names. No old helper. See admin_directory_wire. |
| GET /v1/agents | Keep list for offset reads. Use listPages for sharing and cursors. See resources/agents/agents_resource. |
| GET /v1/audio/voices | Deprecated September 7, 2026. Retires March 31, 2027. Use search. See resources/audio/voxtral_http. |
| DELETE /v1/audio/sessions/{session_id} | Deprecated December 1, 2026. Retires June 1, 2027. Close uses POST to the close subresource. See voice_agents. |
| POST /v1/connectors/{connector_id_or_name}/tools/{tool_name}/call | Retain direct invocation for compatibility. Prefer a tool declaration when the model should call the connector. See resources/connectors/connectors_resource. |
| PUT library and PUT library document | Keep both legacy calls. Use updatePartial on each resource for PATCH. See resources/libraries/libraries_wire. |
| POST workflow registration execute | Prefer workflows.core on current deployments. See resources/workflows/workflows_alignment. |

The five deprecated query parameters remain serializable. Check users.page
in admin_directory_wire, libraries.page and filterOwnedByMe in
resources/libraries/libraries_resource, document filtersAttributes in
resources/libraries/libraries_wire and workflow activeOnly in
resources/workflows/workflows_resource. Use the replacements in MIGRATION.md.

For the 87 deprecated properties across 48 schemas, retain the previous
inventory's per-schema codecs and historical reads. The flags cover
individual wire properties, including fields required for decoding.
They do not give a removal date. New callers should use these alternatives.

- Admin directory and invitation role lists replace singular roles.
  Read paged memberships and group roles. Capture plaintext keys only on
  creation. Use target, window spend and inclusion as described above.
- Ignore prediction for Chat and Agent completions. Omit contextual speech
  history and per-call connector authorization. Avoid inferring credential
  availability from legacy preference, preset or default fields.
- Prefer explicit names, descriptions and current sharing targets over
  generated Library fields, chunk settings, old member counts and
  organization identifiers. Avoid relying on document hashes. Read process_status, the processing
  error code and total tokens in place of legacy document status and
  component token counts. Use next_page_token for library pages.
- Read locations and last_heartbeat, use deployment_name for execution
  and scheduling, and use current build fields and repository_url for
  workers. Use error_count for failures. The old retry rate is a sentinel.
  Avoid relying on runtime_principal_type or webhook event_type_path.
