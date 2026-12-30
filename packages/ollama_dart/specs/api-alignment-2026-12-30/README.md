# Ollama public API recheck · 2026-12-30 18:28 UTC

[Parent #903](https://github.com/davidmigloz/ai_clients_dart/issues/903) freezes main at c98fd63c8e94fcc323cf3778d500eefcdf7580db.
Published 5.0.0 is acbd8c80ef6550e932319873b1778be2c575a0cd. Main still says 5.0.0 but includes unreleased breaking changes from #743.
The package library and specs are identical to the last promotion 9fb85e9d6cabb2b94ea98050b7a789fc0160cece. #838 and #841 added packaged skills and checks.

## Sources and replay

Use the [previous route and field inventory](../api-alignment-2026-12-25/README.md#route-reconciliation) and [corrected dispositions](../api-alignment-2026-12-25/RESULTS.md) as part of this inventory.
The operating contract stays at the same releases. Reuse those rows, fixtures and retirement dates except where superseded below. No new stable release notes since [v0.40.26](https://github.com/ollama/ollama/releases/tag/v0.40.26) covering tool parsing, cloud authentication and compatibility fixes.

| Evidence | Previous → current | Result |
| --- | --- | --- |
| [Go server and SDK](https://github.com/ollama/ollama/tree/e26e8ad74e547a85e3c723c7410cee2ffe87cedf) | v0.40.26 e26e8ad74e547a85e3c723c7410cee2ffe87cedf unchanged | Executable handlers, decoders and tests decide local behavior. 41 stable verb/path registrations including desktop wildcard, plus two documented hosted web routes. |
| [Main and docs](https://github.com/ollama/ollama/tree/16d307bab08134bb7c56d7b13aee7c225b4172b7/docs) | c3313e994ca12597224665d8968bda30675e8fc5 → 16d307bab08134bb7c56d7b13aee7c225b4172b7 | 43 main registrations. Added GET /metrics is a documented Prometheus scrape, absent in stable. Revisit at release. POST /v1/messages/count_tokens is an unreleased Anthropic adapter. Keep main-only audio splitting, scheduling and parser behavior separate. No api/ delta. |
| [Hosted docs index](https://docs.ollama.com/llms.txt) | SHA256 f936ff637b74bb6e253db1d08e0f14bbf38ce1f799b0267d81bf341573e94768 → 863a2641a8673dfc5062fcac9e6c12c7770f101b20eb34f8a775c3e44893cead | Check docs/cloud, capabilities and api for hosted contracts. No scheduled cloud retirement. Last listed 2026-09-25. Metrics exclude cloud calls. |
| [YAML](https://github.com/ollama/ollama/blob/a5b506379a2d9e5584453b1427016bc030b627fc/docs/openapi.yaml) | a5b506379a2d9e5584453b1427016bc030b627fc unchanged | Raw a4881e43cd56faf8809b3c9cee70ba70369a155d95d2d3cdf364be70c3e150d4 matches stable and main. JSON 474c16e891dc6a0e2fc15d2b1b2b845318801d0d5147c446c42111dc26c16ade matches main in this repository. All parsed nodes identical including inline alternatives, headers, status codes and events. 0.1.0, 28 paths, 87 schemas. No metadata or history edits. |
| [Python](https://github.com/ollama/ollama-python/tree/e49895cccdcb4d97550563519482d78baadf2cbc/ollama) | PyPI v0.6.5 e49895cccdcb4d97550563519482d78baadf2cbc unchanged | Sync and async helpers retain previous mapping. Main 93430ada283e8ea069ee157c749fd3985a6cda34 adds returned image handling, cache counts, draft options, mixed embed and inspection metadata covered by Dart. |
| [JavaScript](https://github.com/ollama/ollama-js/tree/2b12fad6475c9f0e92a19793412293c9ecfaef18/src) | npm v0.6.4 2b12fad6475c9f0e92a19793412293c9ecfaef18 unchanged | Use npm gitHead and tag over stale GitHub Releases v0.6.3. Main 7ad26a18052d14f474751df8457d779df67f0795 adds thinking, token bytes, model and System One image fields already in Dart. Keep per-request cancellation independent of JS global abort. |

Download each GitHub archive from `https://codeload.github.com/OWNER/REPO/tar.gz/SHA` and extract with one leading component stripped. Name the Go trees go and up, Python py and pym, JS js and jsm in release/main order. From the archive directory run the following.

```bash
for d in go up; do
  rg -o 'r\.(GET|HEAD|POST|DELETE|Any)\([^,]+' "$d/server/routes.go" | sort > "$d.routes"
done
diff go.routes up.routes
for d in api server docs openai template; do diff -qr "go/$d" "up/$d"; done
diff -ru py/ollama pym/ollama
diff -ru js/src jsm/src
cmp go/docs/openapi.yaml up/docs/openapi.yaml
```

In an isolated worktree follow the [package skill](../../.agents/skills/openapi-ollama/SKILL.md) with the YAML SHA above. Use Python 3.15.0, PyYAML 6.0.5 and yq v4.53.3. Both parsers agree. Compare sorted JSON with specs/openapi.json. From the repository root run the following with clean scratch first, then repeat after staging the identical candidate, before each merge and on integrated main.

```bash
C=packages/ollama_dart/.agents/skills/openapi-ollama/config
T=.agents/shared/api-toolkit/scripts/api_toolkit.py
B=c98fd63c8e94fcc323cf3778d500eefcdf7580db
python3 packages/ollama_dart/specs/api-alignment-2026-12-25/reconcile.py
python3 "$T" verify --config-dir "$C" --spec-name main --checks all --scope all
python3 "$T" verify --config-dir "$C" --spec-name main --checks all --scope changed --git-ref "$B"
```

## Acceptance and delivery

1. **#904 after planning review.** [Message.UnmarshalJSON](https://github.com/ollama/ollama/blob/e26e8ad74e547a85e3c723c7410cee2ffe87cedf/api/types.go#L218-L228) lowercases roles. Dart currently converts mixed-case assistant or tool to user in history and drops the role on responses. Normalize known roles on both paths. Preserve existing fallback for unknown roles and partial messages. Check chat buffered/NDJSON, ChatRequest, model create, show and flattened showManifests through public JSON fixtures. Use the mixed-case fixtures from api/types_test.go TestMessage_UnmarshalJSON. Stable server/routes.go lines 1976–1979 projects only role and content on show. Preserve reasoning, images, nested ordered arguments, indices, names and IDs across chat continuation. Check lower-case wire output. No automatic tool execution.
2. **#904 native transport.** [Go client](https://github.com/ollama/ollama/blob/e26e8ad74e547a85e3c723c7410cee2ffe87cedf/api/client.go#L96-L210) propagates context to both HTTP paths. Dart exposes cancellation on streams, showManifests, System One, audio, web, blobs, heartbeat, identity and reporting. Extend it to chat.create, completions.generate, embeddings.create, version.get and models.list, ps, show, create, copy, delete, pull and push. Check separate request cancellation during authentication, headers, body and retries, no sends after pre-abort, no closed borrowed clients and isolation of siblings. Match Go NDJSON Accept on the five streaming paths by default. Keep caller overrides, stream flags, query paths, binary and multipart requests intact. Optional named parameters preserve existing calls and tear-offs but break custom overrides. Document and compile caller probes, update consumer skills and examples. Propose 6.0.0.
3. **#905 after #904.** [Errors](https://github.com/ollama/ollama/blob/e26e8ad74e547a85e3c723c7410cee2ffe87cedf/docs/api/errors.mdx) specifies seconds on 429 for reporting. RetryWrapper also accepts HTTP dates but ErrorInterceptor and StreamingResource lose them. Align hint parsing, test header casing, invalid and excessive values, buffered and streaming failures including audio, and preserve bounded policy and no stream replay. Compare Anthropic #502 client/retry_after.dart and OpenAI utils/http_error_response.dart at the frozen SHA. Do not infer provider-specific millisecond headers. Verify retry cancellation releases timers. Recheck #225 request IDs, #311 blobs and thinking, #437 cancellation, #470–476 audio and account behavior and #743 fixes against the fixtures in the linked inventory.
4. **#905 closeout.** Recheck local vs signed-in daemon vs explicit bearer, no silent hosted routing, older optional metrics, transcript done vs binary EOF, nested pull during create, native option arrays, model-specific decision legends and mixed embeddings. Keep deprecated /api/embeddings, experimental controls, mutations and non-audio adapters excluded. Image generation remains rejected since v0.32.6, explicit adapter imports rejected with unknown removal date. Preserve old fields. Recheck at next stable release. Audit all docs, examples, migration and five skills. Regenerate llms.txt. Run mutation controls for runner, draft_num_predict and voice. Verify VM, browser, JS, Wasm, minimum SDK CI and package dry run. Check independent review, exact-head CI and squash guard per PR. Record integration and push CI on #903. No live calls or publication.

## Baseline checks

Toolkit review, audit, both verification scopes and reconciliation exited zero. Source diffs exit 1 where expected. Self-diff, staged changed and normalized review select zero. Full verification selected 100 of 131 entries with 31 acknowledged skips. Selection alone does not establish wire coverage. The [manual and adapter dispositions](../api-alignment-2026-12-25/RESULTS.md#snapshot-and-diagnostic-reconciliation) still apply including systemone and web aliases, Thinking.default, ModelOptions and inline decision maps. Retain the three intentional license and criteria warnings and 18 infos. Python audit status ok in global mode with 17 methods, 47 types, zero grouped resources, 11 Dart resources and 115 Dart types. Both name warnings map to the [16 methods and 15 types previously reconciled](../api-alignment-2026-12-25/README.md#previous-incidents-and-verification). Schema audit matches 59 with none unmatched. See #721, #722 and #724 for verifier limitations. Dart 3.14.2 format, fix dry run, fatal analysis and 603 VM tests passed with two environment skips.
