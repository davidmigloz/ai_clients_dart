# December 30 verification

See the [source inventory](README.md) for reproduction. The [parent
issue](https://github.com/davidmigloz/ai_clients_dart/issues/851) holds
independent reviews, exact commit and CI receipts including the final
squash and post-merge runs. Package version 14.0.0 stays unchanged.

## Scope and compatibility

The plan in #854 and stream fix in #855 precede the Batch and uploads
work in #853. The only snapshot change clarifies translation file metadata.
The full comparison deliberately retains previous route and event dispositions.
Run check.py against the promoted file. The six Batch schema names now
have direct mappings, leaving 369 names without a direct or enclosing
mapping. The 677 indirect names and 46 current skip keys are unchanged.
The following fixtures supersede earlier family-level references.

- All four Batch routes use test/unit/resources/batch_files_test.dart.
  POST creation uses FileExpirationAfter, which has the identical anchor
  and bounds. Expiry applies separately to the generated files. All four
  returns decode the same record. Check typed totals, both nested counts,
  provider-specific billing, unknown statuses, sparse errors, a mixed
  page and legacy /v1/videos retrieval. Keep the latter out of authoring.
  Old jobs can lack usage. Never infer a missing token count.
- For Uploads, use the same test and lib/src/resources/uploads_resource.dart.
  Compare Python src/openai/lib/_uploads.py at the release pin. Both official
  SDKs share a wider Files purpose type. The [endpoint reference](https://developers.openai.com/api/reference/resources/uploads/methods/create)
  and CreateUploadRequest enumerate assistants, batch, fine-tune and vision.
  Use these for chunking. This list describes the wire vocabulary, without
  restoring retired services. The stream helper requires a positive size,
  reads parts in order and attempts cancellation on source or part failure.
  Callers own source deadlines. Use individual operations to handle
  ambiguous completion or retain an upload ID.
- For SSE, see test/unit/utils/streaming_boundaries_test.dart and
  test/unit/resources/responses_raw_test.dart. Three new cases failed
  before the fix. Independent probes also caught premature completion.
  Empty fields participate in line joining. Event-only blocks are ignored.
  Validate completion at blank lines or EOF and keep the older trailing
  marker convention after a complete JSON object. The Node fixes do not
  add a new Chat wire event. Test both choices at tool index zero through
  the final argument fragment.
- At the baseline SHA, open_responses and Anthropic have their own
  string-buffer parsers. Both use buffer length for empty fields. Do not
  infer strict raw behavior there. Their streaming cancellation and timeout
  changes in #846 and earlier transport fixes inform the OpenAI checks.
  The Realtime sibling uses WebSocket events and has no shared SSE parser.
  #843–845 and #850 exercise provider metadata, raw responses and idle
  deadlines. No authenticated browser socket or live server was used.

Against the 14.0.0 tag, the old const Batch request and create tear-off
compile. An exhaustive status switch fails on the new member until updated.
See [migration guidance](../../MIGRATION.md) for switches, mocks, decoded
collections and equality changes. Recommend 15.0.0 including earlier
unreleased breaks. Recheck the January shutdown schedule before publishing.

## Toolkit

The audit including exclusions now has 1,023 warnings, down from 1,028.
It recognizes Batch model and usage, request expiry, the expiry and list
schema mappings and uploadFileChunked. The grouped missing-type report
no longer includes BatchUsage. Check the Python release ref and counts
against the plan. No download warnings remain.

Both all-check scopes exit 1. Full verification selects 2,050 entries
and reports 2,218 implementation errors, 379 warnings and 526 infos,
136 consistency warnings and 12 internal export findings. Changed scope
selects zero against 4b6357b731ae75c53836b92a1e0a49ee8a766185 and has the
same 12 export findings. Documentation and README checks pass.

Comparing issue identities with multiplicity adds 18 findings and removes
none. All are in the six newly mapped Batch schemas.

- Four errors cover two fixed object tags on copy and the anchor property
  and copy parameter. Batch and BatchList keep the object unchanged.
  FileExpirationAfter validates and emits created_at without a mutable
  anchor. Tests reject a changed anchor and conflicting object tags.
- Nine warnings cover Batch identity and diagnostics, the three fixed
  anchor checks and the short diagnostics on BatchError, BatchList and
  CreateBatchRequest. Keep identity by job ID and omit sensitive details.
- Five infos describe metadata maps and typed status, endpoint and window
  enums. Check the original spelling on unknown job status and the closed
  writable selections. The shared fixture pins the exact error identities.
  See #820, #722 and #724 for unresolved inherited and tooling limitations.

## Offline matrix

Run the package skill's VM checks, then use dart test with each combination
of node and chrome with dart2js and dart2wasm. Select the two streaming
fixtures above plus utils/streaming_parser_test.dart, models/batches_test.dart
and resources/batch_files_test.dart under test/unit. The parent records
the final counts, minimum SDK CI, publication preview and shared suite.

- Independent pre-fix probes failed on lost expiration, lost accounting
  and sparse errors. All three passed on the candidate.
- Sibling analyzers passed. open_responses passed 559 with two unset-key
  skips, openai_realtime_dart passed three and Anthropic passed 191 across
  retry_after, retry_wrapper, configured_timeout, streaming_cancellation,
  streaming_cancellation_regression, streaming_http_error_metadata and files_resource.
- Generated all five public libraries with no Dartdoc warnings. Checked
  104 top-level examples, relative links, regenerated llms.txt, three
  shipped skill names and 20 README entry points. Standalone README
  blocks have style diagnostics and no analysis errors. The Batch migration
  after-example compiles with a page parameter.
- Ran configuration_updates, live_responses_delegation, agent_outcomes,
  image_markup, realtime_notifications and workload_exchange examples
  offline. The live Batch and Upload examples were analyzed only.

## Responses supplement

After #862, [#864](https://github.com/davidmigloz/ai_clients_dart/issues/864)
overrides the earlier dispositions for the following GA and beta contracts.
Use the same OpenAPI digest and release commits as the original inventory.
Python src/openai/types/responses/{response_create_params,input_token_count_params,response,tool_param}.py
and Node src/resources/responses/{responses,input-tokens}.ts distinguish
request references from returned conversation objects. These contracts
predate the translation update. Three tests in test/unit/resources/responses_continuation_test.dart
failed at the #862 tree. They check both conversation forms, explicit MCP
credentials and server descriptions, and filtered selection and approval.

- ConversationParam and BetaConversationParam use ConversationParam.id
  or .reference and delegate object decoding to ResponseConversation.
  The four explicit object bindings are ConversationParam-2,
  ResponseConversation and their Beta equivalents. Creation, input token
  counting and WebSocket create accept either form. Previous response IDs
  select a different history source. Existing token count maps remain valid.
  Keep raw creation available for compatible providers. Compaction retains
  its own previous response ID contract.
- Response and BetaResponse expose completed_at, max_tool_calls,
  top_logprobs, conversation, tools, text and tool_choice. Check HTTP create,
  retrieve, SSE accumulation and terminal WebSocket events. Wire snapshots
  preserve extensions across unrelated copies. A setting that would lose
  data on serialization stays raw. Reauthorize and inspect any tool used for
  replay, including tools in older conversation items.
- MCPTool and MCPToolFilter plus their Beta equivalents use McpTool and
  McpToolFilter. McpApprovalFilter implements the inline approval object.
  The existing Live mappings are independent. Verify both filter policies,
  names, caller restrictions, authorization, headers, descriptions, omission,
  mutable inputs and redaction. Nullable request options normalize to omission.
  Do not auto-authorize retrieved servers or replay arbitrary tool credentials.
  Use server_url or tunnel_id for new models. The connector_id deprecation
  applies to models released after September 1, 2026.
- ToolChoiceMCP and BetaToolChoiceMCP select a server and optionally
  a named operation. See Python tool_choice_mcp_param.py and Node
  responses.ts. ToolChoiceTypes and its beta counterpart use
  ResponseToolChoiceHosted for six hosted selections. Both web previews
  retain the existing WebSearch branch. ToolChoiceAllowed and its beta
  counterpart use ResponseToolChoiceAllowedTools with a complete object
  fallback for open definitions. Check required mode, explicit null
  names, extended entries, nested lists and both sealed switch migrations.
  Node 7.82.1 responses.ts lines 15407–15432 includes a bare mcp in its
  stable ToolChoiceTypes. The pinned OpenAPI GA and beta schemas, Python
  tool_choice_types_param.py and Node beta omit that literal. Require a
  server label for typed forced MCP selection, matching ToolChoiceMCP
  across those sources. A returned bare selector remains in Response.rawJson.
  Inside allowed_tools all three sources allow open dictionaries, including
  bare MCP entries. Preserve these as SpecificToolDefinition.
- Built-in HTTP diagnostics use the serialized MCP discriminator, including
  tools in nested input, token counting, conversation writes and compaction.
  Responses and Conversations reads and writes hide returned bodies,
  including stored tools and nested extension data. HTTP JSON decoding
  discards malformed response bodies from exception text. Streaming bypasses
  interceptors and protects request errors separately.
  Raw events, error payloads and transport hooks remain application data.

The audit with exclusions now reports 1,013 warnings. The ledger contains
789 objects, 665 nested names, 45 skips and 369 unmapped names. The other
categories are unchanged. The full verifier selects 2,064 entries and exits
1 with 2,216 implementation errors, 397 warnings, 538 infos, 136 consistency
warnings and 12 export errors. Changed scope retains the same 12 export
errors. Compare with #862 by diagnostic identity and occurrence. There are
56 additions and 28 removals.

- Fourteen errors disappear for missing response fields and two for missing
  request conversation references. Eight errors and four warnings about
  method coverage now have shorter field lists. The obsolete saved prompt
  and deprecated user fields stay out of creation. Output text is computed.
- Six errors and four warnings cover the constant MCP discriminator, which
  is selected by ResponseTool and emitted on every write. Six warnings cover
  redacted tool and conversation strings. The ten informational findings
  reflect shared stable and beta models and numeric Unix time.
- The six selector bindings add eight errors, eight warnings and two
  infos. Two warnings concern private MCP selector strings. Six errors
  and six warnings cover fixed allowed_tools tags. Both mode errors
  reflect the existing nullable constructor parameter. Preserve its
  signature and validate the mandatory value at decode and dispatch.
  The two infos reflect typed mode values. No new skip was added.
- The shared suite pins the exact errors and removes MCPTool from the
  acknowledged skip fixture. No verifier code or thresholds changed.
  See #820 for inherited codec debt and #722 and #724 for verifier limitations.

Run the additional offline example responses_conversation_example.dart and
include resources/responses_continuation_test.dart in the browser and Node
matrix. Recheck the 105 example entries and shipped skills. See the parent
issue for the integrated counts, exact reviews and push run.
