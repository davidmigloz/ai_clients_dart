# December Claude API alignment

[Tracker #733](https://github.com/davidmigloz/ai_clients_dart/issues/733) · plan #734 · 2026-12-25 21:54 UTC.
Start at b88da47511b49bc96400facaa6cac0429dcd58a9, package 11.0.0.
The [November inventory](../api-alignment-2026-11-11/) and its reconciliation evidence are the baseline.
November 11 canonical SHA-256 is `690622377a5eedc0e9f2265ed755ee34dc0c52d35b47327f425777a550f45e1e`.

## Frozen sources

All three December 22 releases contain identical `scripts/mock-spec.json.gz`.
Compressed SHA-256 is `f97025a5d75583b8fea934f586e3a8ab2be6c82fc79fb0aad705a8f2996e4141`.
Decompressed SHA-256 is `eaba596189c7daf09d813ead9fe7f292bbebc4b4da24c934320d79beba28c456`.

| SDK | Commit and role |
| --- | --- |
| Rust v0.5.0 | [cbd6d0425d26d8bfa6bb083ccfaff1932111d39c](https://github.com/anthropics/anthropic-sdk-rust/tree/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c) typed contract and accumulation |
| TS sdk-v1.25.0 | [36669d1d1fb1e2fc17c687b97b3cf6291d5ee919](https://github.com/anthropics/anthropic-sdk-typescript/tree/36669d1d1fb1e2fc17c687b97b3cf6291d5ee919) helpers and transport |
| Python v2.25.0 | [d95e7cfb36b3e0096bb969283ec6e069e849c8b1](https://github.com/anthropics/anthropic-sdk-python/tree/d95e7cfb36b3e0096bb969283ec6e069e849c8b1) adapters and routing |

[Release notes](https://platform.claude.com/docs/en/release-notes/overview) through December 22
(markdown SHA-256 `40b6a1c1e0985e42fcc75faf8f9c5151072ba744b7f9458b2292a4ff51ebc00f`).
[Compliance](https://platform.claude.com/docs/en/api/compliance) markdown
`38be76e0eddbdea5d91312d4976edaae41ad91963a8ff0ee0fda854f972f44b5`.
See [guide digests](guides.tsv) for release note links retrieved on December 25.

## Inventory and acceptance

[Inventory](inventory.tsv) records whole parsed differences. A changed array is one path.
Plus and minus denote added and removed keys. For additions and removals inspect the entire named object.
Use the baseline key in November reconciliation-evidence.json route_evidence for existing routes
and in the frozen manifest types for models. A dash means no direct key.
These are review leads, not proof of field or transport parity.
Existing rows require regression verification, added rows require implementation or documented equivalent,
removed rows require compatibility review. Shared error details and detached types also require
their consuming routes' tests. Issue numbers assign initial review, with final mapping reconciliation in #742.

* 385 existing operations all changed in raw form, including shared response references. Only 30
  register as modified under normalized endpoint comparison. Check inline parameters, errors and response
  media separately. 126 additions comprise 34 Bedrock and 92 Enterprise variants. Never transmit
  selector query suffixes. Check all 39 Compliance guide routes and OAuth exchange separately.
* 2,925 current schemas include 691 additions. Of 645 modified, 513 fall outside normalized
  changes (including description, example, requiredness metadata and union edits). Inspect changed paths
  even for those rows. Keep historical trust grants decodable despite removal of BetaUserProfileTrustGrant.
  Four added webhook keys bring the total to 51. Existing event data also gains resource IDs.
* Baseline passed format, fix dry run, analysis and 2,970 unit tests. Full verification had zero errors,
  16 implementation and seven consistency warnings, 980 selected and 957 acknowledged skips.
  Self-diff selected zero. Candidate review reports 824 normalized schema changes, 702 missing mappings
  reported by both checks, 990 implementation and 702 consistency errors. No blanket exclusions.
  Python grouped reference audit succeeded with 700 types and 155 resources but zero methods.
  Use direct SDK declarations linked in tickets and operation-level tests for method evidence.

## Order and decisions

1. [Messages #735](https://github.com/davidmigloz/ai_clients_dart/issues/735) retains the 2026-10-21 default and explicit 2023-06-01 support.
   Test [resumption](https://platform.claude.com/docs/en/build-with-claude/resumption), linked billing,
   titles, 402, schema enforcement, unknown stops, incomplete blocks, replay and fallback model changes.
   Check bounded automatic resume and opt-in predicates against Rust helpers/beta/auto_resume
   and TS src/lib/internal/auto-resume. Default to manual continuation. Preserve history,
   reject stale tokens and stop on unavailable tokens or exhausted limits.
   [Tools #736](https://github.com/davidmigloz/ai_clients_dart/issues/736) covers running results, wait, model capabilities and MCP images.
2. [Agents #737](https://github.com/davidmigloz/ai_clients_dart/issues/737) covers async work, permission policies and event variants.
   Follow TS bedrock-sdk/src/client.ts and Python cloud routing where Rust lacks a provider helper.
   Preserve distinct Bedrock control plane, Runtime and Mantle paths and reject unsupported operations.
   Self-hosted service deployment requires separate host access.
3. [IDs #738](https://github.com/davidmigloz/ai_clients_dart/issues/738) covers named deletion and webhook fields, legacy IDs and key/storage events.
   [Enterprise #739](https://github.com/davidmigloz/ai_clients_dart/issues/739) covers Admin, profiles and Compliance including GA plugin and telemetry routing,
   scoped credentials, nullable analytics and short-page traversal. Follow explicit beta requirements in SDK serializers even where the header schema is optional.
4. [History #740](https://github.com/davidmigloz/ai_clients_dart/issues/740) checks #432, #441, #445, #447, #551 and #560
   against public entry points and openai_dart at the same baseline. Check stream cancellation, retry cleanup, request IDs, transfers,
   header composition, nested content and credential boundaries. Retain [#558](https://github.com/davidmigloz/ai_clients_dart/issues/558)
   for native hosts, tracing integrations, MCP adapters, schema generation, automatic local refusal fallback and live entitlement checks.
5. [Docs #741](https://github.com/davidmigloz/ai_clients_dart/issues/741) covers the whole package and both 5.6 migrations.
   Sonnet 4.5 was deprecated September 30 and retired November 30. Opus 4.5 was deprecated November 23 for January 22, 2027 shutdown.
   November 30 also removed fast mode for Opus 4.8. Retain historical IDs and document partner schedules separately.
   [Promotion #742](https://github.com/davidmigloz/ai_clients_dart/issues/742) requires both verification scopes, evidence per row,
   negative controls, public consumer checks, docs, dry run and merged CI. No publication.

## Reproduction

Use an isolated baseline checkout. Follow the [skill](../../.agents/skills/openapi-anthropic/SKILL.md)
with the pins above, setting the Python adapter ref in the preparation checkout only.
Run the baseline and self-diff before staging the new bundle.

```sh
config=packages/anthropic_sdk_dart/.agents/skills/openapi-anthropic/config
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
python3 "$tool" review --config-dir "$config" > /tmp/december-review.json
python3 "$tool" verify --config-dir "$config" --scope changed --checks all --git-ref b88da47511b49bc96400facaa6cac0429dcd58a9
# Run in the planning tree with the same archived inputs.
python3 packages/anthropic_sdk_dart/specs/api-alignment-2026-12-25/inventory.py /tmp/openapi-anthropic-dart/latest-main.json /tmp/december-review.json
```

Record nonzero statuses. The pre-implementation changed comparison is expected to fail.

## December closeout

See [verification, exceptions and migration decisions](verification.md). The
[route](routes.tsv) and [schema](schemas.tsv) indexes cover the pinned inventory.
[Diagnostic changes](diagnostics.tsv) compare the full toolkit reports by identity.
