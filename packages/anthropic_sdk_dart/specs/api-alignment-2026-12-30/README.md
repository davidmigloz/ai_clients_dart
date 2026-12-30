# December 30 Claude API audit

[Tracker #856](https://github.com/davidmigloz/ai_clients_dart/issues/856) · inventory #857.
Freeze 2026-12-30 13:58:47 UTC at 92ae77a8c30fc28114c225e76c9f4c6d1d70b0b7.
Published baseline 11.0.0 (tag anthropic_sdk_dart-v11.0.0). Since the
[December 25 alignment](../api-alignment-2026-12-25/verification.md),
#837 and #841 added consumer skills and tests. The library is unchanged.

## Contract inventory

All three latest releases still match their repository HEADs at cutoff.
[Source metadata](../spec_metadata.json) records archive URLs and both
hashes per SDK. Download each archive at its commit and use the command
below to verify the compressed bytes and full parsed documents independently.

| SDK | Frozen SHA | Contract evidence |
| --- | --- | --- |
| [Rust v0.5.0](https://github.com/anthropics/anthropic-sdk-rust/tree/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c) | cbd6d0425d26d8bfa6bb083ccfaff1932111d39c | src/helpers/messages/accumulator/mod.rs apply_message_delta and copy_fields, beta/auto_resume/turn.rs enable_resumption under helpers |
| [TypeScript sdk-v1.25.0](https://github.com/anthropics/anthropic-sdk-typescript/tree/36669d1d1fb1e2fc17c687b97b3cf6291d5ee919) | 36669d1d1fb1e2fc17c687b97b3cf6291d5ee919 | src/lib/BetaMessageStream.ts lines 746–747 and internal/auto-resume/ResumedTurn.ts |
| [Python v2.25.0](https://github.com/anthropics/anthropic-sdk-python/tree/d95e7cfb36b3e0096bb969283ec6e069e849c8b1) | d95e7cfb36b3e0096bb969283ec6e069e849c8b1 | src/anthropic/lib/streaming/_beta_messages.py lines 660–661 and pinned resource adapter |

Compressed SHA-256 f97025a5d75583b8fea934f586e3a8ab2be6c82fc79fb0aad705a8f2996e4141.
Expanded eaba596189c7daf09d813ead9fe7f292bbebc4b4da24c934320d79beba28c456.
Zero raw changes anywhere including inline contracts, zero normalized changes.
Keep canonical bytes, history, mappings and adapter pin. Reuse the reviewed
[route and fixture rows](../api-alignment-2026-12-25/routes.tsv) for all 511
operation variants and 40 guide routes, including nine workspace successors.
Reuse [schema rows](../api-alignment-2026-12-25/schemas.tsv) for 2,925
current schemas and the historical trust grant. Recheck all 51 webhook
dispatches. Every inherited row belongs to #857 for reconstruction and
#860 for integrated checks. The exceptions below require new behavior tests.
The older [inventory](../api-alignment-2026-12-25/inventory.tsv) describes
November to December 25 changes only.

Re-read [release notes](https://platform.claude.com/docs/en/release-notes/overview)
through December 22, [Compliance](https://platform.claude.com/docs/en/api/compliance)
and all 93 [linked guides](../api-alignment-2026-12-25/guides.tsv).
All Markdown digests still match the [prior pins](../api-alignment-2026-12-25/README.md).
Keep the prior platform and retirement decisions. No new shutdown in this window.
The [version migration](https://platform.claude.com/docs/en/api/migration-2026-10-21)
still calls for 2026-10-21 by default. Keep 2023-06-01 explicit, legacy sampling,
role validation and API key workspace compatibility. Check api_version_migration_test.dart
and the existing migration guide. No change to cloud-specific versions or auth.

## Prioritized exceptions and acceptance

1. #858 covers BetaUsage and BetaMessageDeltaUsage through BetaFallbackCreditUsage,
   BetaMessageDeltaEvent, streamed Messages and helper consumers. The event model
   decodes the status but MessageStreamAccumulator drops both the initial and
   delta value. All three SDKs replace it on non-null updates. Test missing and
   null updates, replacement, unknown values, reset, stream and buffered parity.
   Preserve raw status through snapshots and threads. Leave token estimates on
   thinking deltas only as BetaResponseThinkingBlock has no such property.
2. #858 also covers BetaCreateMessageParams, thread creation and continuation,
   tool runs, parse and automatic resumption. The [HTTP guide](https://platform.claude.com/docs/en/build-with-claude/fallback-credit)
   disallows enabling resumption with fallback_credit_token. Rust's automatic
   opt-in checks the trailing tool and explicit setting but misses this case.
   Suppress implicit opt-in on redemption. Validate conflicting explicit writes
   before dispatch. Preserve supported legacy selectors, explicit opt-out,
   subsequent eligible turns and per-item batch behavior. Check [redemption rules](https://platform.claude.com/docs/en/build-with-claude/fallback-credit/redemption)
   and [cross-model resumption](https://platform.claude.com/docs/en/build-with-claude/resumption-refusals).
   A server-side fallback chain with resumption remains legal.
3. #859 retraces the [incident inventory](../api-alignment-2026-12-25/regressions.md).
   Probe request token echoes through Messages, Batches, streaming and cloud
   diagnostics, preserving provider IDs. Cross-check #850 and prior OpenAI
   retry, transfer and cancellation fixes at the frozen SHA. Anthropic already
   applies idle timeouts to raw chunks in streaming_resource.dart, covered by
   configured_timeout_test.dart. Keep strict validation of events after
   message_stop in message_stream_error_regression_test.dart.
4. #860 checks the full documentation and example surface, including the three
   shipped skills. Repeat public imports, offline fixtures and integrated CI.
   [#558](https://github.com/davidmigloz/ai_clients_dart/issues/558) retains
   host and platform integration decisions, local fallback middleware, tracing,
   native discovery and schema adapters with their prerequisites. Live checks
   require separate permission, credentials and entitlement.

## Reproduction and limits

From a repository root with resolved dependencies and full history, use a
clean toolkit output directory. Run full and changed verification before
staging for the empty control, then repeat against the verified candidate.

```sh
pkg=packages/anthropic_sdk_dart
audit=$pkg/specs/api-alignment-2026-12-30
cfg=$pkg/.agents/skills/openapi-anthropic/config
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
base=92ae77a8c30fc28114c225e76c9f4c6d1d70b0b7
tmp=$(mktemp -d)
for sdk in rust python typescript; do
  url=$(jq -r --arg sdk "$sdk" '.specs.main.source_bundles[$sdk].url' "$pkg/specs/spec_metadata.json")
  curl -fsSL "$url" -o "$tmp/$sdk.gz"
done
python3 -B "$audit/check.py" "$tmp"
mkdir -p /tmp/openapi-anthropic-dart
cp "$tmp/latest-main.json" /tmp/openapi-anthropic-dart/
python3 "$tool" review --config-dir "$cfg" --git-ref "$base"
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope all
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope changed --git-ref "$base"
python3 "$tool" audit --config-dir "$cfg" --spec-name main --checks all
python3 "$tool" review --config-dir "$cfg" --git-ref b88da47511b49bc96400facaa6cac0429dcd58a9 > "$tmp/prior.json"
python3 -B "$pkg/specs/api-alignment-2026-12-25/reconcile.py" "$tmp/prior.json"
```

Baseline format, fixes dry run and fatal analysis passed, 3,234 offline tests
and 146 sibling tests passed. Full verification selected 1,688, retained
957 acknowledged skips, zero errors, 23 implementation warnings, 565 infos
and seven consistency warnings. Both changed checks selected zero.
The supplemental schema audit retains 550 property and 313 name warnings.
See [diagnostic limits](../api-alignment-2026-12-25/verification.md#diagnostic-comparison)
and #722 and #724. Grouped Python audit succeeded with 155 resources and
700 types. Its method count is zero because operations.py counts only sets
in that field. Check the five reported method differences via files.retrieve,
files.deleteFile, skills.deleteSkill, messages.parse and messages.createStream.
The inherited verifier checks declaration and caller anchors, negative evidence
controls and 1,122 public types plus one extension. These checks cannot
prove individual wire behavior. Use the independent regressions above.

Additional Markdown SHA-256 values at cutoff, relative to
https://platform.claude.com/docs/en/ with the .md suffix.

| Guide | Digest |
| --- | --- |
| api/migration-2026-10-21 | bcf1ef3726f0b15b34f5ac922b04f609c867b90342f8f93b6dd904b9fd983474 |
| build-with-claude/fallback-credit | 3053aa88a8988d0e71e3f66c7c45eefc65f092755ff26fb961394eb4cf068269 |
| build-with-claude/fallback-credit/redemption | 25110db1885ad69349589791d999221e171a20dbf17de4be0b45f8f5aa7b9ca8 |
| build-with-claude/resumption-refusals | 6ca6b39ade08d0d5d8a116c0d9480cee736132df1004d794bcf543895abb02d8 |
| build-with-claude/resumption-requests | 984147b40f56bc52efb881948cd3d63a624f2e6e4b69aa3f6306494117f392a4 |
| build-with-claude/resumption-special-cases | c77fc77f692362604cc2515032a14c71319d9cc852ddb3eaf6e7d555375f3b32 |
| build-with-claude/streaming | 48b345504a6e555fd81e18dc5e8e61c1ff22a32b0352771106c38f2f5ff1b06a |
