# December delivery and compatibility

Use this with the [frozen inventory](README.md) and [migration guide](../../MIGRATION.md).
The proposed release is **15.0.0**. SchemaType, image format enums and sealed
step families gained members. Resource implementations and some overrides
also need source changes. The package version remains 14.0.0.

## Snapshot decisions

- **main** retains discovery revision 20261126 and the preceding stable digest.
  No authenticated discovery input was available. [#796](https://github.com/davidmigloz/ai_clients_dart/issues/796)
  requires both fresh documents, a route comparison and re-verification.
  Empty changed selection means no new snapshot. It cannot establish that
  upstream discovery is unchanged. Current public guides and the released
  Python and TypeScript converters were checked independently.
- **interactions** promotes the captured v1beta bytes after normalization.
  See [source hashes and timestamps](sources.jsonl) and [normalized hashes](pins.json).
  The previous same-version record, including SDK pins, is retained in
  [metadata](../spec_metadata.json). The raw 240 changes include description,
  vendor, array-position and path changes. Normalized selection has 21 types.
  Eight are new. The first staged review found 38 errors, including the
  missing mappings. The reconciled staged review found zero errors and zero
  missing mappings. The 21 types were also selected against the frozen Git ref.
- **live** initially compared equal after parsing. The final local source
  changes only info, refreshing reference digests, cutoff, SDK pins and the
  adjacent protocol descriptions. Both committed files are the same normalized
  bytes after local fetch. The historical record keeps both earlier hashes.
  No directional Bidi message or field changed. The new Interactions transport
  has a separate [wire inventory](README.md#routes-and-dispatch-outside-normalized-selection).
  It must stay separate from the Bidi wrapper union.
- Both reference adapters use the Python commit in metadata. The GAOS
  generator's sparse grouped export list cannot verify the handwritten
  sessions. Check the pinned _gaos sources, JS gaos models and dedicated
  WebRTC/WebSocket implementations directly. Revisit when Google publishes
  equivalent discovery or a new released SDK.

Run `python3 specs/api-alignment-2026-12-25/check_delivery.py` from the package
with the frozen commit available. It checks all 138 operation identities,
472 schema names and direct property lists, canonical hashes, Bidi content
equality outside info, the skipped media union’s discriminator, example links and the skip index. Fixture references
are navigation aids. The wire assertions are in the Dart tests. Removing a
workflow call or swapping a sequence fails the example control. Run the
paired toolkit commands in [the joint guide](../../.agents/google-alignment.md)
with the full frozen SHA and clean scratch. Compare the selected types against
the inventory even when the verifier returns success.

## Public coverage and prior debt

Paths below refer to test/unit/resources unless another directory is named.
The [November core](../api-alignment-2026-11-28/core-delivery.md),
[GAOS](../api-alignment-2026-11-28/interactions-delivery.md) and
[transport](../api-alignment-2026-11-28/live.md) records provide prior
decisions. Use December availability and regression cases below.

| Contract or residual | Disposition and exercised surface |
| --- | --- |
| Developer models and media, #757 and #727 | ModelsResource and GenerateContentRequest send cacheControl, typed image roles, AUTO processing and response settings. december_generation_test covers exact unary and SSE requests, nested schemas and functions, returned metadata, archival tuning fields, writable projections and negative scope/version cases. Model IDs are path inputs for generation and embeddings. The deprecated _responseJsonSchema is superseded by response format settings. Part is a union spanning text, metadata, tools and media. Use the individual variants and the generation, media slicing, tool and embedding fixtures. |
| Cloud | Use project/location and publisher for models, including computeTokens. Projectless configuration remains specific to supported Interactions. vertex_interactions_resource_test covers Express, list and scope. Check Deferred v1 global, background and store together. models_resource_prediction_polling_test distinguishes POST :fetchPredictOperation with a numeric project from generic GET. alignment_routes_test checks the configured version, nested names and no duplicate project. |
| Operations and files | Use getOperation with the complete issued name, including corpora, generatedFiles and both fileSearchStores operation prefixes. Models and tuned models also expose operations(). FilesResource inherits :register and :download from FilesResourceBase. See files_registration_test, media_download_test, media_download_io_test, files/ and file_search_stores/. Dynamic generation uses the models alias. File search, workspace transfers, batch actions and media endpoints have separate URL and body contracts. |
| Managed agents, #758 | AgentsResource.templates provides the five template routes. AgentsResource.update adds PATCH and list forwards template. agent_templates_test covers encoded IDs, masks, list continuation, marker omission, environment versus environment_id, unsupported targets and preserved unknown variants. Existing credential and workspace paths are exercised by credentials_resource_test, environment_configuration_test, environment_upload_test and environment_files_download_io_test. Beta management remains independent of stable webhooks. |
| Model interactions, #759 | interaction_options_test covers write-only cache_control, stream_function_call_arguments, text and function system_input changes on Developer beta and Cloud beta1, PNG, 8K, image background, image annotations and SSE deltas, language_code, image_url, MCP credential and AUTO video. Keep history and top-level tools during replay. The service validates persisted tool identity. Trigger request templates preserve an explicit stream flag. Output-only id, status, timestamps and environment_id stay out of request templates. Completed interactions omit input-only cache, background, store and stream flags. |
| Response shapes and aliases | decisions_resource_test covers DecisionPromptFeedback.block_reason_message and Decision 2 score confidence independent of the highest probability. InteractionToolChoice wraps allowed_tools. SSE data is decoded at the transport boundary. Annotation and step codecs emit their discriminator. AudioDelta uses sample_rate because the contract ignores deprecated rate. See models/interactions/alignment_dispatch_test, delta_test, event_test and the streaming resource tests. DynamicAgentConfig preserves an unknown discriminator across copying without offering a mutable type selector. |
| #760 and #728 | Live 1 supports both transports. Duplex requires Live Interactions. See genie/genie_connection_io_test, genie/genie_webrtc_test and browser peer tests for HTTP, startup order, token isolation, WebSocket controls, RTP tracks, malformed frames, bounds, aborts, both cancellation spellings and reconnection. Recovery belongs to callers. live/live_connection_io_test covers transcription omission, null, false, true and explicit reset on disk and in setup. Legacy Lyria gateway tests retain controls, PCM, cleanup and rejection of the retired hosted route. |
| Ephemeral tokens | auth_tokens_resource_test reuses a token response and checks that the output-only credential stays out of the next POST. The server example prints only literal status messages. auth_token_test covers credential redaction. |
| Historical regressions | For #111, #434, #648, #651–652 and #679 use the automatic continuation, SSE, polling and cancellation suites. For #292, #657 and #683–685 use parallel thought/signature, deferred retrieval, tool-result replay and Live scheduling fixtures. For #650, #668 and #676 use model configuration, schema, speech and media tests. For #294, #298, #654 and #661 use both embedding forms and nested media slicing. For #169, #275, #306, #660, #674, #682 and #688 use file, cache, pagination, batch and operation tests. For #653, #665, #671, #678 and #687 use Live URI, setup, resumption, cancellation and avatar replay tests. |
| Sibling patterns | At the frozen base, OpenAI opening-buffer and reasoning replay tests retain early events and original items. Standalone Realtime browser auth uses subprotocols. Google uses a scoped token and a dedicated query or native header. Anthropic timeout and multipart abort tests check cleanup after late headers. Google retains its own request deadlines, retry and SSE behavior. Both upstream SDKs include HTTP 529. The existing Dart 5xx branch already handles it on idempotent methods. Do not retry generation POSTs on that basis. |

## Skips, documentation and diagnostics

[Skip index](skip-evidence.jsonl) rows contain spec, manifest key, public
symbol and a test referencing it. Use the corresponding manifest note for
the check boundary. Of 122 acknowledged skips, 85 have named alternatives.
The remaining 37 have no direct class. They fall into these groups.

- AgentOption and ModelOption are open string IDs. Empty and deletion
  responses, ping bodies and RunTriggerRequest use resource-level JSON or
  void. See interactions_resource_test, webhooks_resource_test and
  triggers_resource_test.
- Turn and content.* are historical or outside current step dispatch.
  FunctionCallDelta belongs to that old branch. Places is nested under
  Google Maps results. Orphan retrieval steps and LocalEnvironmentConfig
  have no active union path. Reassess when the public union changes.
- Internal media envelopes including GdataMedia, ObjectId, Diff types and
  Blobstore2Info are bypassed by raw download. Environment RPC duplicates
  use the GAOS resources, with HttpBody delivered as bytes. The two
  V1main tuning duplicates use existing tuning metadata and snapshots.
- PaLM generateText, countTextTokens, embedText and batchEmbedText, the
  tuned text alias and ownership transfer stay excluded. Cloud Express
  Live auth, gated avatar forms, voice consent and opaque activity signals
  retain the limitations listed in Live info.exclusions.

The skip snapshots at #730 already reconciled earlier count drift. Remove
only the obsolete ThoughtSummary entry. ThoughtSummaryContent remains a
checked union. Main has 69 checked entries and 26 skips. Interactions has
124 and 81. Live has 29 and 15. These counts describe the verifier's
manifest selection, not the number of schemas with behavioral coverage.

| Scope | Full warnings | Changed warnings | Explanation |
| --- | ---: | ---: | --- |
| main | 2 | 0 | Inherited register and download actions. |
| interactions | 15 | 15 | The 13 existing union differences plus separate image versus text annotation types on content and deltas. |
| live | 4 | 0 | Existing concise debug strings exclude nested configuration. Test serialized frames separately. |

The README now mentions the excluded nested resources, including permissions.
Both REST specs lost their baseline partial documentation warning. The tool
still verifies only 19 of 25 discovered resources directly. The File Search
Stores mapping now selects its own executable example. Five new informational
type differences cover AgentTemplate's typed agent config and timestamp,
the image reference role, task and background. The codecs handle the
nested config object and wire strings.

No new exclusions. Abstract bases and streaming helpers have no standalone
workflow. Documents, generated files, operations and permissions have linked
examples and mock GET coverage in alignment_routes_test. Check all 60
example links in both indexes. For #726 the six explicit sequences include
browser Genie, scoped controls, Live, Live Interactions, gateway music and
managed agents or token creation. The browser example compiles to JavaScript.
The others compile as VM entry points. Do not execute hosted examples.

The initial source audit's fileless-path limitation and shared verifier
limitations remain separate from package tests (#721, #722, #724, #725).
The shared suite at the promotion base also reports OpenAI-only differences
after #779 (four expected metadata diagnostics disappeared) and a missing
fineTuning README match. Track those under #771. Do not change another
provider's baselines from this package.
