# Contract decisions and regression checks

The [source pins](README.md#sources-and-reproduction) define the cutoff.
Paths below are relative to [Python 3.76.1](https://github.com/openai/openai-python/tree/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai)
and [Node 7.82.1](https://github.com/openai/openai-node/tree/bad04b40315e0c387335a8749224e4f3243eeaa7/src).
The [previous comparison](../api-alignment-2026-12-12/sdk-compatibility.md)
covers the earlier Go, Java and Ruby major releases. No additional server
implementation was used as an authority for hosted OpenAI behavior.

## Decisions by consumer

Test names in this section are relative to `test/unit/resources/` unless specified.
[Migration examples](../../MIGRATION.md) cover downstream interface changes.

| Contract and evidence | Dart behavior and offline regression |
| --- | --- |
| OpenAPI GET /models and ListModelsResponse vs Python resources/models.py and Node resources/models.ts | Both SDKs lag cursor parameters. ModelsResource.list keeps the no-argument call and accepts limit, order and after. Absent page metadata stays absent on older replies. See stored_chat_models_test.dart. |
| Stored Chat, Python resources/chat/completions/{completions,messages}.py and Node resources/chat/completions | Set store explicitly for retrieval. Distinguish required nullable update metadata, omitted vs null logprobs, and stored content_parts from input messages. Preserve additional response fields. Same fixture covers list, read, messages, update and delete. |
| OpenAPI ConfigurationToolUpdate, ApplyPatchToolCall and beta equivalents, Python types/responses and Node resources/responses/responses.ts | Replace or incrementally modify tools. Separate output attribution from writable inputs and distinguish absent tool IDs from names. Check responses_configuration_updates_test.dart and responses_tool_changes_test.dart through HTTP, SSE, socket, history, token count, compact and replay. |
| ResponsesAudioInputItem, ToolOutputWithAudio and the narrower ConversationInputItem | Tool audio may travel with a response. Direct Conversation writes and steering reject it. Preserve received content separately. See responses_audio_test.dart and responses_configuration_updates_test.dart. Existing responses_video_test.dart and responses_web_search_test.dart cover video caching and typed image search results. |
| Python resources/responses/responses.py and Node resources/responses/responses.ts retrieval overloads | The buffered read keeps its return type. retrieveStream resumes after a sequence number with repeated include[] and explicit beta opt-in. responses_retrieve_stream_test.dart covers credentials, cancellation, UTF-8, future fields and error request IDs. |
| ImageEditStore, previous_request_id and encrypted_edit_state vs Python types/image_edit_params.py | A stored request can supply the missing base images on JSON edits. An individual image can carry state. Keep response-header request IDs separate from image state and handle ordered multipart uploads separately. See image_edit_continuation_test.dart. |
| LiveServerEvent-2, LiveSidebandServerEvent and Python types/live/session_resource.py line 180 | The broad union has 30 variants, the sideband declaration 27. Channel rules still apply. New sessions resolve speech eagerness. Keep decoding older sessions without that field as the Python Optional permits. See live_delegation_alignment_test.dart and live_websocket_browser_test.dart. |
| LiveConnectionApp, delegation, RealtimeClientEventSessionUpdate | Preserve Instant Connect app metadata on its signed transport event. Keep cumulative video usage separate from individual fragments. WebRTC camera input requires application media and initial SDP negotiation. Use nested GA transcription updates. See live_delegation_alignment_test.dart and realtime_audio_controls_test.dart. |
| Python types/beta/agents/session_list_params.py and Node resources/beta/agents/sessions/sessions.ts, outcome events and project subscriptions | Both SDKs expose fleet_id. Sessions may inherit a saved environment. Separate authoring, stored outcomes, evaluation history, eight session events and signed asynchronous requests. Budget events report progress. The project subscription enum leads both SDKs. agent.fleet.finished lacks a declared delivery envelope and stays on unknown-event dispatch pending a signed contract. See agent_outcomes_test.dart and webhook_endpoints_resource_test.dart. |
| PublicOrganizationCostResultModel, ProjectCyberAccessParam and organization policy operations | Use bracketed array filters per SDK serializers. Allow sparse cost dimensions and absent terminal next_page. Treat subscription dispatch separately from receiver success. Keep authoritative expiry fields. Both 3.76.1 and 7.82.1 reversed provisional rate-limit source fields one release after introduction. See admin/admin_management_test.dart, admin/admin_management_contracts_test.dart and admin_health_reporting_test.dart. |
| Python resources/vector_stores and Node resources/vector-stores | Preserve assistants=v2 on the direct and legacy paths. Support search, file content, file attributes and batches. Accept both historical batch object spellings. Explicit polling interval wins over the server header and five-second fallback. See vector_stores_test.dart. |
| ChatKit sessions and threads, Python resources/beta/chatkit and Node resources/beta/chatkit | Session expiry uses a created_at anchor. Preserve presence of required nullable fields, support six thread item kinds and keep old unprefixed predicates. See chatkit_contract_test.dart. |
| Python resources/files.py and resources/uploads, Node resources/files.ts | Expose original bytes separately from text. Support expiry, cursors, processing waits and deleted status. The bytes key is required and its value can be null. Applications sequence upload parts and commit their ordered IDs. See ../client/transport_alignment_test.dart and ../models/files_test.dart. |

## Transport and SDK helpers

- Compare Python `_base_client.py` from line 1113 and Node `client.ts`
  from line 2347. Check stop hints, quota failures, malformed paired
  retry-after-ms, status after a partial body, and finite deadlines during
  SSE startup and failure. See `test/unit/client/{retry_after,retry_guidance,transport_alignment,streaming_http_error}_test.dart`.
  Preserve cancellation and never replay a consumed multipart body. An
  application can set longer Flex budgets. No SDK default changes the
  configured Dart deadline.
- Python `auth/_workload.py` and `auth/_x509.py`, Node
  `auth/workload-identity-auth.ts` and `internal/auth/x509-token-exchange.ts`
  exchange identity at the two dedicated origins listed in the plan.
  Native HTTP/SSE accepts an assertion callback or a caller-configured
  mTLS client. Renewal is coalesced. A 401 invalidates the token for a
  subsequent request. Dart leaves replay to the caller. Browser and
  WebSocket exchange need an appropriate trusted credential boundary.
  See `test/unit/client/workload_identity_test.dart`. Admin federation
  management is a separate API.
- The grouped Python audit flags ten method groups. For files use upload,
  for Live use sessions.create, and for skills use updateDefaultVersion.
  Chat and Responses expose typed createStream and accumulation. Supply
  application decoding for structured output instead of Python model or
  Node schema callbacks. For uploads use create, addPart and complete.
  Historical Videos offers the JSON operations in [surfaces.tsv](surfaces.tsv).
  Hosted retirement precludes new poll, character upload, Threads compound
  run helpers and fine-tuning pause/resume work. See the [milestones](README.md#retirement-decisions-for-review).
  The Agent run helper tracks the submitted root turn. Node's idle shortcut
  and delayed usage lookup have no automatic equivalent. Callers can
  retrieve the latest state explicitly. Keep local tool argument validation.

## Prior incidents and sibling checks

Pinned sibling code at 386ba39fc808db91449e2a60ae7283edfbe85bea.
Compared with the frozen baseline, only Anthropic message and stop handling
changed in the three sibling libraries. No sibling code was modified here.

| Mechanism | Evidence and result |
| --- | --- |
| OpenAI quota failures and server hints aa6ebfaa, wire preservation and speech headers 6b11fb56, diagnostics 4b0d9f9e | Rechecked the retry fixtures above, speech_stream_test.dart, Responses replay and delta diagnostics. A raw received item can carry evidence unsuitable for submission. Typed writes apply the request rules. |
| Anthropic redirect protection 63d32207, deadlines c4cb8958, stream/retry ef0b8c27, diagnostics 819dd0b8 | Compare the HTTP client, multipart ownership, SSE and auth paths. Ran abortable_multipart, request_response_provenance, workload_identity, api_key_redirect and streaming_resource. OpenAI stops redirects, reads request IDs case insensitively and cancels partial reads. Private Live and voice paths retain explicit causes while redacting automatic diagnostics. |
| open_responses | Compared input_content.dart and message_content_part.dart against OpenAI video, audio and image search. A video URL is distinct from an OpenAI hosted file or client video reference. Keep provider-specific cache controls, tool audio and Include.webSearchResults in openai_dart. Ran the full sibling unit directory. |
| openai_realtime_dart | Compared client.dart and generated session_config.dart transcription settings. This legacy client cannot establish GA acceptance. Use OpenAI RealtimeConnection and its nested update fixtures for that contract. The sibling unit directory has only three tests. |

Transport, header and compatibility checks use mock clients and local
fixtures. They cannot establish account entitlements or confirm actual
shutdown responses. HTTP/2 adoption remains under [#408](https://github.com/davidmigloz/ai_clients_dart/issues/408).

## Realtime HTTP

The [Node call encoder](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/resources/realtime/calls.ts)
and [Python resource](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/resources/realtime/calls.py)
send typed SDP and JSON parts. Use `createWithResponse` for header access and
`createSdp` for the raw SDP variant documented in OpenAPI. A browser might
hide Location. Auth is supplied by the calling client. SIP controls preserve
opaque IDs. Check the mock requests, FINEST logging, malformed replies and
provider failures in `test/unit/resources/realtime_http_test.dart`.

Realtime client secrets and GA session models support server defaults.
The tool choice decoder accepts the historical nested function name and
emits the flat GA field. Outbound MCP settings require a single destination.
The receiver retains partial server data. This transport does not revive
the retired saved prompt service. The configured MCP provider and
connection setup remain the application's responsibility.

## Realtime envelope reconciliation

[#821](https://github.com/davidmigloz/ai_clients_dart/issues/821) covers the
17 previously raw notifications. For current declarations compare the
[Node Realtime union](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/resources/realtime/realtime.ts)
and the [Python event types](https://github.com/openai/openai-python/tree/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/realtime).
Use the discriminator from RealtimeBetaServerEventConversationItemRetrieved.
Its example instead shows a created event. The older Python
[retrieved item](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/beta/realtime/conversation_item.py)
allows sparse data. Retrieval can retain a partial item with an ID.
Conversation completion checks the nine current item shapes and accepts
future type strings. The shared transcription REST schema lists client_secret
as required. Its description and the actual socket examples exclude the
secret from WebSocket updates. Validate a secret when present and preserve
optional settings as received. Keep DTMF on SIP and send output buffer
clear via a WebRTC or SIP control channel after cancellation. Regressions
are in `models/realtime_notifications_test.dart`,
`models/realtime_audio_event_contract_test.dart` and
`resources/realtime_connect_contract_test.dart` under `test/unit`.
