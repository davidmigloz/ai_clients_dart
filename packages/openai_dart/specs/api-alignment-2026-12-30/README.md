# OpenAI alignment · 30 December 2026

[Tracker #851](https://github.com/davidmigloz/ai_clients_dart/issues/851) starts
from 4b6357b731ae75c53836b92a1e0a49ee8a766185 at 13:47 UTC. The package is
still 14.0.0. Compare public consumers against openai_dart-v14.0.0 as well
as main. The December 25 work and #845 already require a major release.

See the [#820 follow-up](820/README.md) for the final dispositions of
all 369 unmapped identities, the full verifier history and source checks.
The incremental inventory below records the earlier #851 stages.

## Incremental inventory

Use [all operation and webhook bindings](../api-alignment-2026-12-25/surfaces.tsv),
[all schemas and SDK methods](../api-alignment-2026-12-25/inventory.tsv),
[event and compatibility decisions](../api-alignment-2026-12-25/sdk-compatibility.md)
and [skips and alternate codecs](../api-alignment-2026-12-25/diagnostics.md)
as the base ledger. Original issue numbers identify the prior work.
For this cutoff assign every row to #851 for recheck, carrying forward its
disposition unless overridden below. The old delta column is historical.
The only new raw change is CreateTranslationRequest /properties/file/description.
All 437 operations including variants, 34 webhooks, event unions, shared
parameters and the other 2,681 schemas are identical. The normalized review
finds no changes because the edited prose leaves wire types unchanged.
The file still needs format metadata. TranslationRequest and the multipart
fixtures in test/unit/resources/existing_audio_contract_test.dart already
cover filenames, media types and binary data.

| Owner | Surface and evidence | Acceptance |
| --- | --- | --- |
| #864 | GA and beta Responses and MCP. Python response_create_params.py, input_token_count_params.py, response.py and tool_param.py plus Node responses.ts | Verify both reference forms, returned settings, completion time, policy filters, forced and allowed tool choices and private credentials. See the [supplemental inventory](verification.md#responses-supplement). |
| #852 | Node main src/core/streaming.ts and src/lib/ChatCompletionStream.ts, upstream #3360, #3359, #3363 | Distinguish missing and explicitly empty data. Exercise strict raw Responses, event reset, EOF, whitespace, cancellation and terminal boundaries. Test ChatStreamAccumulator with concurrent choices sharing an index and final argument deltas. Dart emits chunks and accumulates per choice. |
| #853 | Python src/openai/types/batch.py, batch_usage.py, batch_create_params.py and Node src/resources/batches.ts | All four /batches operations. Map Batch, BatchError, BatchRequestCounts, ListBatchesResponse, CreateBatchRequest and BatchFileExpirationAfter. Reuse FileExpirationAfter. Test output expiry, typed usage, model, sparse errors, unknown statuses, old video reads and malformed pages. Keep seven writable endpoints. |
| #853 | Python src/openai/resources/uploads/uploads.py upload_file_chunked | Add sequential chunking over create, addPart, complete and cancel. Exercise binary wire data, input failure, limits, ordered part IDs and cleanup. Use a byte stream across native and browser targets. |
| #851 | Node main #3357 and #3366 | Dart does not traverse schema references to infer nullability. Workload authentication refreshes on demand without Node's proactive retry timer. client/retry_after.dart rejects invalid millisecond hints before parsing the standard header. |
| #851 | Python main api.md compared to release | Eight extra organization profile, API key settings, service tier and expiry policy operations already have bindings in organization_settings_resource.dart and management_resource.dart. Model pagination and Agents, media and Admin changes overlap the prior snapshot. Recheck #843–845 and #850 for provider metadata, raw payloads and timeouts. |

The grouped Python adapter reports 134 resource groups and 137 types at
the release SHA with status ok and no download warnings. It reports zero
individual methods. Use the independent 392-entry release index in the
base ledger. Compare method/path sets with the development index.
Nested resource names need the binding ledger. Files create maps to upload,
Skills update to updateDefaultVersion and Live create to the sessions
resource. Chat and Responses use createStream and Dart result helpers in
place of SDK-specific parsing callbacks. Preserve the prior
[retirement decisions](../api-alignment-2026-12-25/README.md#retirement-decisions-for-review)
including historical Threads, Videos and Fine-tuning. No updated retirement
dates. Keep fleet completion on unknown-event dispatch pending a signed
delivery schema. HTTP/2 stays under #408.

Rechecked the 375 names without direct or enclosing schema matches under
#820. A scan for absent quoted property names across lib exposed
output_expires_after. The other 21 names are retired Graders, Evals,
RunStep and beta session fields, classifier category map keys and raw
Realtime response fields including conversation_id. Raw retention is
distinct from typed access. File-local checks also flag delegated codecs,
multipart fields, deprecated prompts and legacy function_call. The 49
skip decisions retain the previous evidence. Neither key presence nor a
representative family test proves every operation. Keep inherited codec
and convenience gaps under #820 and verifier limitations under #722/#724.

## Sources and reproduction

- [OpenAPI](https://raw.githubusercontent.com/openai/openai-openapi/832ebbf92bf305bd6f508eb6d6a0ef6cb7165233/openapi.json)
  raw SHA-256 606e0154893d2d00e8b153d418c6d79ff52b93af47ea6781f83df7944c4288b1,
  normalized e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41.
  Previous canonical 89dafc5139c81d81d005587ed02dc061dc7fb41ed611c8991128efd76b91e745.
- [Python 3.76.1 through development](https://github.com/openai/openai-python/compare/81c165b9793f72bc6d5f1d55ba318b2adde8a27f...bf69c6d0b4cd2891da381c2caff3f16048f998b3)
  and [Node 7.82.1 through development](https://github.com/openai/openai-node/compare/bad04b40315e0c387335a8749224e4f3243eeaa7...096a624208e32de2225483617753695bb11c5768).
  Left revisions are still the latest releases. Right revisions are supplementary.
- [Updates](https://developers.openai.com/api/docs/changelog.md) and
  [deprecations](https://developers.openai.com/api/docs/deprecations.md) on December 30,
  SHA-256 5762a5c37a4f7bded701db606318d7e7c09b123712aeb728a3c5a265e3747af3
  and d9477b42ab042273cd0858d244334b8bbff9ad12f014c39b851a16bd45346573.

Follow the package skill from a detached baseline worktree. Run both verify
scopes with clean scratch before fetch. Pin the URL above and retain the
Python release ref. Fetch, archive latest-main.json, run review and audit
including exclusions and repeat changed against the frozen SHA. From the
package run the following with the archived files.

```sh
python3 specs/api-alignment-2026-12-30/check.py "$candidate" "$raw"
```

The check binds both ledgers by digest, compares the complete parsed
documents and checks current declarations and event tags. At baseline
full verification selects 2,044 types and exits 1 with 2,214 implementation
errors, 370 warnings, 521 infos, 136 consistency warnings and 12 export
findings. Both empty control and staged changed scope exit 1 with only
the same export findings. Audit has 1,028 warnings. Compare identities
on promotion and merged main. Run the package matrix, shipped skill tests,
offline examples, docs and publication dry run. Recheck open_responses,
openai_realtime_dart and Anthropic transports at the frozen SHA.
Record independent review and CI for each exact head on #851 before squash.
Reserve release actions for approval.
