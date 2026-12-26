# Verification diagnostics

The toolkit still returns **1** for full and changed verification.
The shared contract tests intentionally compare the exact full implementation
error multiset in [openai-errors.jsonl](../../../../.agents/shared/api-toolkit/tests/fixtures/openai-errors.jsonl)
and the 12 internal helper paths. They cannot certify complete API coverage.

## What changed

Count identity by check, level, symbol, package-relative file, message and
multiplicity. Compare to the original main SHA in [the plan](README.md).
The full run added 715 error occurrences and removed 25 implementation errors.
It added 120 implementation warnings and 85 infos and removed 20 and 6,
respectively. Across consistency, 20 warnings entered and 13 left.
The original documentation error is gone. Export identities did not change.
No verification code was disabled or patched for these results.

- 179 new errors concern copyWith, 145 fromJson and 140 toJson.
  Some methods genuinely do not exist on immutable receive types or
  one-way request builders. Others delegate to a parent or shared factory.
  A method on one side of the API does not make the other direction safe.
  Retain these findings under [#820](https://github.com/davidmigloz/ai_clients_dart/issues/820)
  until direction-specific evidence and convenience methods are reconciled.
- 157 are missing-property reports. Check the actual carriers below.
  32 flag nullable required values, including compatible historical omissions
  and branches of unions. Twelve have no fields on the enclosing union.
  Three request a fallback on PageOrder, LiveSpeechEagerness and
  ChatSessionStatus. Preserve the current closed selections. Future values
  are a compatibility risk for closed receive types.
- The other 47 concern field references in codecs or the projects resource
  split. The per-symbol fixture records every message. The project methods
  are under organization/project resources and management_resource.dart.
  The analogous webhook_endpoints finding predates this change. See
  [#722](https://github.com/davidmigloz/ai_clients_dart/issues/722).
- New consistency warnings compare different nullability and types across
  union members, including outputs, call IDs and definitions vs references.
  Implementation warnings and infos also reflect extra fields, optionality
  and representation differences. Keep per-kind restrictions. Recheck
  them using [#724](https://github.com/davidmigloz/ai_clients_dart/issues/724)
  when the verifier understands serializer direction.

## Carrier and fixture index

Read this alongside [the SDK decisions](sdk-compatibility.md) and
[operation ledger](surfaces.tsv). Fixture names below omit `_test.dart`.

| Changed findings and source family | Check against |
| --- | --- |
| admin_keys, audit_logs, certificates, groups, hard_limits, organization_accounts, organization_webhooks, project_management, roles, usage_results | Named Admin records use shared required-field and raw JSON codecs. Dotted audit payload keys are data, not Dart identifiers. Check admin_management and admin_management_contracts for the operation and nested record matrix. |
| organization_reporting | list_amount is read as listAmount. Sparse rows retain missing amount via amountOrNull. Check admin_health_reporting and admin_management. |
| agent_defaults, agent_session_core, agent_outcomes, webhook_event and webhook_payloads | Default environment branches delegate to their contained settings. Saved agent IDs imply object=agent. Session obfuscation comes from the base class. The webhook models are receive-only. Check agent_outcomes and signed webhook fixtures. |
| configuration_tool_update, response_tool, item, output_item, conversation_item, create_response_request, input_audio_content and responses_inject_server_events | Names and tool references are branch-specific. ApplyPatchOutputItem delegates to its item. Discriminators are constant getters or emitted by the wrapper. Check responses_configuration_updates, responses_tool_changes and responses_audio. A call requires an operation where an output does not. |
| realtime_session_create | Request model can be omitted. Keep both session renderings redacted despite the field coverage warnings for toString. See realtime_http and models/realtime. |
| chat_completion, stored_chat, model, file_object, upload | The page/delete object tags and expiration anchor are constants. Older pages can omit cursors. FileObject requires the bytes key and accepts explicit null. Preserve historical upload shapes. See stored_chat_models, models/files and client/transport_alignment. |
| image_edit_json_request, image_request and image_response | Split JSON state, multipart parts and response headers. Check image_edit_continuation including copying and invalid combinations. |
| live_audio, live_config, live_delegation and live_server_events | Shared constructors and event getters preserve extra metadata. Older sessions omit resolved eagerness. Check live_delegation_alignment, live_resource and Live browser tests. |
| vector_search, vector_store, vector_store_file | Search and file content inherit page fields. File attributes, batch counts and ranking options have shared adapters. Earlier empty cursor/name payloads can be null. Check vector_stores. |
| chat_session, chatkit_request, chatkit_thread and thread_item | Shared envelope, separate request/response defaults and legacy item names. Check chatkit_contract for required presence, nullable fields, typed items and future data. |

## Changed-only consistency errors

The 26 missing entries include all 17 new names without direct keys.
These are composite constraints or fields on existing public types. No
artificial standalone Dart classes were added to satisfy the name check.

| Source names | Authoring and receive decisions |
| --- | --- |
| ApiKeyExpiryPolicySource, ProjectCyberAccessParam, PublicProjectCyberAccess, CostModelFamily, PublicUsageApiSource | Admin policy and cost carriers use strings. Check the narrower cyber write values in project_management and the query filters in organization_resource. |
| EvaluationStatusResource, VerdictResource | AgentOutcomeEvaluation.status and verdict hold received strings. |
| LiveConnectionApp | The connected webhook's data.app keeps an opaque object. |
| ImageEditStore, encrypted_edit_state, previous_request_id, properties-encrypted_edit_state | JSON edit controls, request image state and received GeneratedImage. The multipart resource has its own fields. |
| first_id, last_id, has_more | ModelList cursor and continuation fields. |
| BetaFunctionAndCustomToolCallOutput, BetaItem, BetaItemField, BetaOutputItem | Shared tool result content, Item and OutputItem dispatchers. Beta request restrictions still apply. |
| ResponsesAudioInputItem, BetaResponsesAudioInputItem, ResponsesWebSocketInputItem, BetaResponsesWebSocketInputItem, ToolOutputWithAudio, BetaToolOutputWithAudio, ConversationInputItem | The input union changes by consumer. Audio is accepted for Responses generation, count and compaction. The negative constraints exclude it from steering and direct Conversation writes. |

## Manual schema review

The native audit checks 2,287 extracted schemas. It matches 1,549 and
reports 731 unmatched plus seven ambiguous names. Resolve ErrorEvent,
ResponseCreatedEvent and the four ResponseAudio delta/done/transcript
events in the correct Realtime or Responses library. FileSearchRankingOptions
also needs the owning tool context. The separate schema index from verify.py
walks all 2,682 raw names and uses a different rule. It resolves a direct
manifest schema or key, then looks for a referring mapped parent. A nested
reference identifies a review location. It gives no proof of field handling.

Of 375 names without either link, 35 changed. Six content buffer event
tags switched to singleton literals. The session buffer methods and
responses_websocket_session fixture cover their operations. BetaTokenCountsBody
and ConversationInputItem use the shared input restrictions above.
CostModelFamily and PublicUsageApiSource are Admin filters. Three organization
records normalize constants. The Realtime changes here update legacy markers,
examples and descriptions. The remaining Chat, Assistants, Fine-tuning,
Moderation and Completions changes in this group concern examples, descriptions,
legacy markers or model IDs. See inventory.tsv for the exact pointers.
Unchanged names include numerous event envelopes and older resource families.
The Realtime dispatch check led to #821. Further field-level confidence for
legacy and alternate shapes remains limited. Track it in #820.

## Acknowledged skips

The manifest has 49 explicit decisions. The following groups identify their
public carriers or exceptions. The manifest contains the individual keys and
reasons. Three historical names have no same-name component in the snapshot.

- InputTokensResource builds TokenCountsBody inline. Item, ItemField,
  AdditionalTools, AdditionalToolsItemParam, Message, ConversationItem,
  ItemResource and OutputItem dispatch by wire tag. Check the item, Conversation,
  token counting and tool-update tests above. Shared getters do not authorize
  every received item as input.
- ReasoningConfig, McpTool, ResponseFormat and CreateResponseRequest carry
  reasoning, MCP, JSON schema and inlined response properties. Check
  responses_configuration_text, responses_persistent_reasoning and
  responses_tool_changes. Computer actions, statuses, custom and function
  results use the corresponding Item and OutputItem codecs. See computer_input,
  responses_audio and responses_configuration_updates. InputFileContent
  and its detail enum serve file input and parameter aliases.
- ChatCompletionCreateRequest, ChatMessage and ToolChoice implement the Chat
  request and three named choices. Model names are strings, including the
  old ChatModel key. The deprecated function-role request is unsupported.
  Send a tool message. See chat_extra_body, chat_audio_replay and stored_chat_models.
- CreateTranscriptionRequest, VadConfig and CreateTranslationRequest use
  multipart authoring. See existing_audio_contract and audio_multipart_fields.
- Historical RunObject compatibility and Videos JSON creation, edit,
  extension, character and reference shapes remain in the legacy models.
  CreateVideoBody was replaced. No new hosted video multipart or character
  uploads are supported. See the [retirement ledger](README.md#retirement-decisions-for-review).
  Preserve legacy Local Shell adapters and their Dart branch numbers.
- AuditLogEventType uses validated filter strings and open received names.
  The historical OAuthErrorCode has no current component. See the Admin
  management and workload identity tests. Issuer failures remain private.
