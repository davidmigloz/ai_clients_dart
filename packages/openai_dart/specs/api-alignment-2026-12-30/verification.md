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
