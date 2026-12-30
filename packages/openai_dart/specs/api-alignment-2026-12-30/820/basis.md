# How to read the diagnostic evidence

Use the carrier, file, field names and complete diagnostic in [diagnostics.tsv](diagnostics.tsv)
together with this key. Each bit records one occurrence at one revision. A
disappearing finding can mean a changed message. For example, adding
function_call to the assistant binding changes the list of fields in the
factory warning. Count the new row as well. A match of a class or field
name alone proves neither reachability nor a working codec.

## Changes requiring code or manifest work

- `resolved-870` covers the missing page copies. File and vector pages check
  the cursor on decoded and edited values. See response_pages_test.dart.
- `resolved-878` covers the usage copies, historical function calls and
  changed helper references. Check history_replay_test.dart. Annotations
  are response data. The assistant request creates an ID-only audio reference.
- Realtime changed behavior without changing a diagnostic identity. Check
  realtime_replay_test.dart for event dispatch, mandatory payloads, sparse
  metadata, immutable replay and edits. The connection sends GA session
  updates for transcription. Beta event readers remain for stored messages.
- `resolved-896` covers search options, echoed user and changed nested
  fields. Live web search uses typed image settings, content types and
  result metadata. Historical user stays on received Response records.
  See live_replay_alignment_test.dart.
- `resolved-901` covers missing copies, the ChatKit status fallback and
  references displaced by projection helpers. See copy_alignment_test.dart
  and chatkit_contract_test.dart. An omitted copy argument carries forward
  the old value. Explicit null can clear or remove a key according to the
  request contract.
- `resolved-carriers` covers new file, tool status and legacy bindings,
  the newly checked assistant field and delegated serializers. The GA and
  beta result codecs share typed fields. The custom result accepts omitted
  status in historical records. See schema_carriers_test.dart. The
  shared fixture README explains the exact regression baseline changes.

## Structure and dispatch

- `split` concerns the 13 project role and seven webhook endpoint routes.
  The toolkit searches for a resource with the path stem. Use the actual
  Admin method per verb and path in [surfaces.tsv](../../api-alignment-2026-12-25/surfaces.tsv).
  There are zero endpoint action mismatches. Follow shared detection in #722.
- `internal` covers the 12 listed implementation helpers. Keep snapshot
  storage, parse helpers and transport machinery out of the public
  barrel. Import the package barrel from consumers to test public access.
- `shape` means the checker could not extract a flat field set for this
  alias, branch, composed type or scalar. Inspect the parent, reference
  chain and child bindings in [inventory.tsv](../../api-alignment-2026-12-25/inventory.tsv).
  These messages alone establish no field coverage.
- `agent-dispatch` covers the seven AgentToolResource variants. Follow the
  tag switch in agent_session_tools.dart to the session tool implementations,
  including AgentSessionComputerUseToolResource. Session and definition
  names differ.
- `decision-alias` covers the question image and text components. Follow
  DecisionInputPart dispatch to the shared input parts and the question
  boundary validator. `union-value` covers arbitrary JSON in Decisions,
  the original failed injection inputs and the string or list vector query.
  Each keeps a JSON value or validates the union at the parent.
- `variant-fields` compares siblings by property name. Read both sides
  in each row. Output, content, status, identifiers and timestamps differ
  across calls, deltas, completed records and failures. Requiring all
  siblings to share the same type or nullability loses these distinctions.
- `representation` records informational suggestions from type spelling.
  Compare the wire value instead. Common pairs are a renamed enum, a
  generic list element shared by beta and GA, an open string, a JSON
  object, or an optional field constrained by another allOf clause. For
  computer results the second clause requires the ID. Keep the shared
  screenshot and safety-check codecs.

## Direction and value semantics

- `shared-encoder` and `shared-decoder` cover inherited or shared
  serialization. Follow the superclass, mixin, helper or factory in the
  named file. For example, an Admin record owns its frozen map and
  AgentJsonModel supplies common operations. `dispatch` routes thread
  items, Live events, text formats and workload variants through their
  parent decoder. Calling the parent with a discriminator exercises the
  implementation.
- `multipart` covers four binary builders. Check addPart, image edits,
  custom voices and consent creation at the HTTP form boundary.
  `write-only` covers these and other outbound builders for ChatKit
  settings, files, service account keys and spend alerts. No endpoint
  decodes those request classes as results.
- `receipt` identifies immutable records, pages, search hits, audit entries,
  limits, key creation results and deletion acknowledgements. Inspect their
  public fields or accessors and original payload. A receiver can read these
  without an editing API. `envelope` covers transport events, stored item
  envelopes and thread variants. Edit a writable inner value or construct
  a fresh command. An envelope copy would have to reconcile IDs, status
  and event payload. These are real absences of convenience methods, with
  no uncovered operation. Keep private secrets out of string representations.
- `builder` covers markers, references and alternative constructors. Choose
  the correct variant when changing audio or video source, permission or
  configuration operation. `defaults` covers validated environment defaults,
  setup commands and skills. Their fields and mutually exclusive states
  come from validated constructors or the underlying hosted environment.
- `value-policy` includes toString, equality and hash diagnostics. Check
  typed value comparisons, shared JSON equality and redaction. Avoid
  printing omitted message content, credentials and payloads to satisfy
  a textual field list. Equality can intentionally compare the typed view.
- `codec-references` flags a method without a literal reference to each
  property. Trace the named fields through helper factories, inherited
  fields, response snapshots and separate request projections. For example
  ChatDelta keeps fragments, AssistantMessage uses shared parsing and
  Responses output codecs call responsesWireJson. `copy-projection` covers
  narrower copy references after adding a method, including computed
  properties, fixed tags/units, nested settings and flattened options.
  Verify both preservation and replacement in the copy tests. The shared
  verifier still needs direction-aware analysis in #724.

## Presence and metadata

- `constant` covers fixed tags, currency, interval or anchor values written
  by the codec. They are not independent editable properties.
  `presence` covers file, model, input, upload and vector metadata.
  Compatible hosts omit page IDs, terminal cursors, nullable names,
  ownership, timestamps and status. Follow responseHasMore and the
  individual page decoders for required cursors. File and model pages
  allow historical omission of has_more. Received omissions remain absent.
- `counts` covers optional detail blocks, varying cache counts, reasoning
  counts and missing completion usage. Do not infer a zero from absence.
  The containing usage codec checks required totals.
- `branch-required` covers the fields required only for a particular
  source, tool, reference, environment or session variant. Check the
  selected constructor and wire validation. `nullable` groups wider
  receive types. In particular hosted Chat may omit id and created, tool
  records can be partial before completion, and error, argument and
  provider-specific settings can be null or absent. Older custom outputs
  omit status. See chat_completion_test.dart, genkit_compatibility_test.dart,
  responses_test.dart and the package tests linked from the
  [prior family index](../../api-alignment-2026-12-25/diagnostics.md).
  Accepting a sparse record does not authorize emitting it in a closed request.
- `event-fields` covers partial Chat chunks, compatible error and annotation
  events, and Live wrappers. A missing Chat delta can coexist with usage.
  The annotation reader supports historical null or absent sequence numbers
  as tested in annotation_event_contract_test.dart. Keep malformed rows
  distinct from missing metadata. `obfuscation` is transport padding.
  Inspect the received event snapshot. There is no independent writable
  property on every event subtype.
- `retired-field` covers hosted prompt references retired November 30
  and the deprecated create user field. Use instructions/input,
  safety_identifier and prompt_cache_key where supported. Response.user
  remains available for history.

## Specific carriers

- `dotted-key` refers to literal event-name keys on AdminAuditLog.
  The event selects the nested detail map. `admin-field` includes the
  rule builders' serialized settings, HealthAlert.window's named record,
  nested webhook.enabled, enforcement.status, notification_channel email,
  project tier defaults and flattened amount/list_amount in costs. Read
  the getters and wire keys in each listed file. No extra unit or cost
  should be inferred.
- `vector` covers the generic page, file counts, attributes, content,
  search_query and flattened ranking options. Inspect vector_search.dart,
  response_pages_test.dart and copy_alignment_test.dart for the cursor,
  nested data and ranking projections. `environment` refers to
  AgentDefaultEnvironment.configuration, hosted settings, explicit
  container_size clear and the fixed skill_reference tag.
- `live-parent` includes the generated value branches inside Live input.
  Properties like role apply to the enclosing object. Branches select
  the content value, network policy or other union field. The parent
  validates the component against the embedded schema. `live-decision`
  covers shared message, stored and call variants in live_decision_items.dart.
  `live-envelope` covers the outer correlation and nested event getters on
  LiveResponsesEvent. `idle` is idleTimeoutSeconds serialized in seconds.
- `thread` covers shared ThreadItem identity, object and creation time,
  plus the task record containing task_type, heading and summary.
  `legacy` is the original function_call delta stored by ChatDelta and
  assembled per choice by the Chat stream accumulator.
- `ws-create` refers to ResponsesCreateEvent.request. The transport derives
  the body from CreateResponseRequest.toJson and applies WebSocket
  restrictions, including streaming options. Check responses_websocket_session_test.dart.
- `result-delegate` follows ApplyPatchOutputItem.item and
  FunctionResultOutputItem.result. Stored records require IDs. Separate
  request constructors allow omission. Function results can have a null
  call_id. FunctionCallOutputItemResponse is the call and has arguments.
  Unsupported metadata can round-trip without entering a typed request.

## Finite choices

- `fidelity` covers high and low on LiveInputFidelity. Validation uses
  the InputFidelity component in live_input_item.dart.
  `write-enum` covers closed outbound selections including page order,
  tool choice, reasoning, agent approvals, service tiers and input policies.
  A fallback label is not a valid new selection. Check the enclosing
  received object when the type is shared.
- `resolved-image` uses ResolvedImageOptions.tryParse. Incompatible
  context_compression stays in the enclosing snapshot. `image-detail`
  uses a known ImageDetail or retains the original response metadata.
  `speech` preserves an unfamiliar eagerness level on the received
  session while keeping the request choices closed.
- `action` is intentionally strict. An unknown required action cannot be
  executed safely. See webhook_event_test.dart. `subscription` covers
  WebhookEventType, the closed set for project subscriptions. Delivery
  dispatch has an independent UnknownWebhookEvent branch. For example
  agent.fleet.finished is selectable. The pinned signed delivery schemas
  do not provide its payload. The test in schema_carriers_test.dart checks
  both paths.

## Other verifier inventories

[enums.tsv](enums.tsv) records the exact discovery lists and canonical
choices. A beta component can share a stable codec. A field points to
the containing model or request filter, including string values and
nested JSON like CustomTool.format.syntax. An enum identifies a Dart
choice type. Retired entries are historical. The bound marker means a
name left the discovery list. Checked untracked names can be Dart-only.
Presence in this table does not imply that every receive value is writable.

The manifest moved from 48 skips to 47 after #896, then 39 after #902.
Check the [manifest notes](../../../.agents/skills/openapi-openai/config/manifest.json)
and [frozen skip list](../../../../../.agents/shared/api-toolkit/tests/fixtures/manifest_skips.json).
The 36 current schema skips and three absent names have these dispositions.

- TokenCountsBody uses InputTokensResource.count. Reasoning maps to
  ReasoningConfig. ResponseProperties is composed into create and returned
  Responses. TextResponseFormatJsonSchema uses the shared JSON schema
  branch. AuditLogEventType uses validated filters and open received names.
- Item, ItemField, ItemResource, OutputItem, ConversationItem, Message,
  AdditionalTools and AdditionalToolsItemParam have multiple directions or
  variant compositions. Inspect each union and its branches. ItemField
  is an unused helper. ClickParam, DoubleClickAction, DragParam, MoveParam
  and ScrollParam share the computer action hierarchy, including keys.
- CreateChatCompletionRequest uses the composed Chat request.
  ChatCompletionRequestMessage uses ChatMessage. ChatCompletionNamedToolChoice,
  ChatCompletionAllowedToolsChoice and ChatCompletionNamedToolChoiceCustom
  are ToolChoice projections returning a string or an object.
- CreateTranscriptionRequest, CreateTranslationRequest and VadConfig use
  the audio request and multipart contracts. Check existing_audio_contract_test.dart.
- RunObject and the nine remaining Videos schemas are historical.
  Retained JSON constructors do not restore retired multipart operations.
  ChatModel, CreateVideoBody and OAuthErrorCode are absent from this spec.
  Model names remain strings and workload identity uses the issuer error
  response. See the [deprecation and SDK inventory](../../api-alignment-2026-12-25/sdk-compatibility.md).

Twelve property exclusions remain. CreateEmbeddingResponse delegates usage,
ChatMessage delegates content, Chat image, audio and file parts wrap
image_url, input_audio and file, and ResponseFormatJsonSchema wraps
json_schema. The other six belong to retired Assistants tools and run
steps (file_search, function, message_creation, code_interpreter,
function and image). The previous assistant function_call exclusion was
removed. No additional exclusions were introduced.
