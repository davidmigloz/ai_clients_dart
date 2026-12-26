# SDK alignment workflow

For a full client upgrade, follow all stages. Before preparation read the client's source guide, API skills,
package checklists and [core checklist](REVIEW_CHECKLIST-core.md) first.
Local instructions define sources, supported platforms, candidate preparation
and package conventions. For a scoped review, fix or offline verification,
apply only the relevant steps. Respect the user's scope for GitHub writes,
merges and releases. Never run live examples or integration tests without
explicit authorization.

## 1. Freeze the scope

Start from current main. Record its SHA, package version, last alignment,
canonical pins, cutoff date and timezone. Capture baseline diagnostics using
the same checks planned for closeout. Pin official SDK releases to commits,
specs to digests and documentation to dated references. Track later changes
separately.

Read release notes since the previous round and follow links to HTTP or event
references, guides, migrations and retirements. Compare the public contract
with actual SDK types, serializers and transport defaults. Examine API versions,
existing callers, platform differences, beta access and deprecation dates.
For disputed fields or operations cite exact declarations and revisions.
Separate requests from responses and check release lag, platform and version
differences. Explain which evidence applies in context, why the Dart behavior
is compatible and which fixture proves it. If evidence is insufficient, record
the blocker and what would resolve it.
Absence from a schema or SDK alone does not establish retirement.

Discover every applicable skill and named spec in the package. For shared
types assign one owner and separate transport acceptance checks. Use one
release report with independent evidence per spec. For local inputs compare
parsed data and byte digests independently. Retain canonical bytes and
history on formatting-only changes. Merge shared metadata by spec key against
current main and recheck all final hashes. Follow the [verification sequence](REVIEW_CHECKLIST-core.md#verification)
including the empty control and pre-implementation changed comparison.

For YAML use the [independent parser comparison](yaml-candidate.md).
Use an isolated preparation worktree for one candidate or a compatible
group. Keep each snapshot, metadata change and scratch output identifiable
and reproducible. Follow the package skill.
Remote fetch writes tracked spec metadata and may update the URL in
`config/specs.json`. Keep these changes and any local schema source edits in
that worktree until promotion. Archive the inputs, diff and hashes outside
the configured output directory. Multiple worktrees may share that directory,
and a local fetch can overwrite a candidate with the committed snapshot.
Check the archived digest when restaging a candidate for review or promotion.

When a reference adapter exists, pin its effective configuration in preparation.
Inspect the audit status, repository, revision, extraction warnings and type
and resource or method counts for that adapter. Investigate unavailable or
empty results even on exit zero. Supply independent evidence for gaps.

For packages without toolkit configuration, compare pinned sources directly
with public Dart exports and wire fixtures. Skip only toolkit-specific steps.

## 2. Publish the plan before implementation

Create a dated inventory under `packages/<package>/specs/api-alignment-YYYY-MM-DD/`.
Account for every operation and variant, changed or removed schema, webhook,
event, documented route outside the spec and relevant SDK helper. Inspect
unchanged surfaces for older gaps even if the spec diff is empty. Record each
item's source, disposition, Dart evidence and owning issue. Distinguish existing
support, implementation, docs only, deprecated, retired and blocked work.

Publish immutable evidence pins, digests and reproduction commands with the
plan even while canonical config changes wait. Build the inventory from the
applicable comparisons and retain the commands, inputs
and item identifiers so another reviewer can reproduce it.

1. Diff the full parsed upstream documents before normalization. Compare
   operations, inline and named schemas, parameters, headers, response status
   codes, media types, requiredness, nullability, discriminators, removed
   values, webhooks and events.
2. Run the normalized toolkit review where available. Explain discrepancies
   with the raw comparison. Group equivalent documentation edits only if
   individual entries remain traceable.
3. Add changes found in official SDKs and documentation, including helpers
   and transport behavior outside the schema.
4. For public reference servers diff released routes by method and path.
   Follow middleware, delegated handlers, decoders, validators, defaults,
   emitted events, errors and tests. Compare client helpers. Record each
   route's disposition even if excluded. Separate stable and unreleased
   evidence and distinguish local support from hosted behavior.

For older gaps, revisit previous inventories, deferrals and verification
reports, open issues and merged fixes. Inspect manifest exclusions, skips,
aliases and untracked schemas. Compare official SDK resources and exports
with public Dart resources, variants and individual fields. Record a rationale
for each disposition. Reuse existing trackers for bounded deferrals and keep
incidental discoveries from expanding the agreed scope.

For each retirement record announcement, deprecation and effective shutdown
dates separately. Mark unknown dates and review release ranges, temporary
removals and recheck triggers. Decide what remains available on hosted and compatible
backends, what callers may still create or write and what historical
responses, stored data and webhooks must still decode. Update annotations,
migrations, active examples and replacements accordingly.

Reuse open issues. Link tickets to a parent with dependencies, acceptance
criteria and verification plans. Cover historical regressions, cross-client comparisons,
a package-wide documentation audit and integrated closeout. Combine related
work in one ticket when each outcome can be verified independently.
For local-only work keep ticket drafts locally and mark remote gates pending.

## 3. Implement and challenge each slice

Prioritize common workflows and compatibility risks in dependency order.
Preserve existing callers where possible. Use public imports and deterministic
fixtures or loopback servers to assert actual headers, paths, bodies and decoded
values. Exercise failure paths, pagination, cancellation and partial stream or
WebSocket events where supported. Show that regression tests catch broken
behavior, including silent field loss and unknown variants.

For each changed shared type, map its consumers to fixtures. Check request
construction and serialization, response decoding, stream events and
accumulation, persisted history and retrieval, continuation, replay and
resubmission, helpers, copying and public exports where applicable. Include
old payloads and unknown future variants. Record raw preservation, typed
access, validation and writable support separately.

Build a regression inventory from prior incidents, contributor fixes,
official SDK bug-fix releases and sibling Dart changes. For each applicable
pattern record affected implementations, reproduction or existing regression
test, disposition and remaining gaps. Trace previous bugs through sibling paths.
Include contributor fixes and previous closeout corrections.
Select siblings by shared mechanism. Record the pinned revision, relevant
fix, local entry points, evidence and conclusion for each comparison
and check shared patterns such as timeout cleanup, retries, request IDs, file
transfers, header casing and credential forwarding. Keep unrelated sibling
findings visible separately.

Update docs per slice. Follow the [README template](../../readme-template.md),
lead with a basic call and order collapsible Usage topics by relevance. Explain
restrictions and retirements. Give reasons and before/after migration examples
for breaking changes. Audit all examples, indexes, README and migration snippets,
Dartdoc and links at closeout. Analyze snippets and exercise examples locally.
Where configured, check documentation mappings and regenerate `llms.txt` with
the toolkit's `generate-llms-txt` command. Reconcile every new user workflow
against README discoverability, runnable example or justified omission,
example index, `llms.txt`, public Dartdoc, migration guidance and platform,
access or beta limits. Remove stale defaults, capabilities and retired advice.

Where the package ships `skills/`, update affected skills and references in
the same PR as the public API change. Run the package's skill lint and example
unit tests and check the skill names in the regenerated `llms.txt`.

## 4. Gate every PR

Run the [verification checks](REVIEW_CHECKLIST-core.md#verification) and use
`$create-pr` for every PR, including planning, docs and promotion. Check the
repository template, issue links, labels and CODEOWNERS assignees. Scope
`$create-pr` to the current slice and check the file list before committing.
Keep canonical files and pin changes out of earlier PRs. Verify candidate
behavior in an isolated tree with the candidate and proposed mappings
overlaid. Land schema-dependent mappings together with the snapshot, allowing
the last dependent slice to serve as promotion. Verify each intermediate
merged tree against its own committed inputs.

Before choosing each PR title, compare public consumers against the last
published version using the [compatibility checks](REVIEW_CHECKLIST-core.md#api-design).
Record affected callers, migration steps and semver impact. Check final
conventional commit titles and bodies for breaking changes before squash.

Give an independent reviewer who did not author the change the ticket, source
pins, head SHA and actual diff. Ask them to disprove claims through public
client behavior, missed requirements, compatibility regressions, wire
mismatches and tests that could pass despite a broken implementation.
Have reviewers read sources and tests independently of the author’s summary.

- Planning reviewers reconstruct coverage from frozen sources.
- Implementation reviewers compare the upstream contract directly, including
  requirements missed by the ticket.
- Promotion reviewers check inventory integrity, source provenance and
  consumer docs. Split source and consumer reviews for large closeouts.

Resolve findings with evidence and repeat review after each revision until
no actionable findings remain. Diagnose failing CI and retry only transient failures.

Record reviewer identity, affected files, verdict and tested SHA outside
the reviewed diff. Authors cannot clear their own contributions, including
shared helpers. Missing independent review blocks merge while other
preparation can continue. Check mergeability and unresolved review threads.

Require clean independent review and passing required CI on the same head SHA.
Verify the expected jobs actually ran, including affected package tests.
Record the PR, base and reviewed head SHAs, verdict, CI results and resulting
squash commit. Before merging, reassess intervening changes to the package,
shared tools or contract. Repeat affected review and verification if integration
changes behavior. Compare the integrated tree with the reviewed change and
explain differences. When authorized, squash-merge with a head SHA guard and proceed to the next
ticket. If blocked, record the exact blocker and continue independent work.

## 5. Promote and reconcile

If the spec is unchanged, reconcile the new server, documentation and SDK
pins against previous ones in a dated record. Require fixtures even with
an empty changed selection. Close out without duplicating snapshot history.

For changed snapshots, bring the matching source edits and metadata from the preparation worktree
into the promotion PR alongside the reviewed candidate. Check for intervening
changes on main before writing the configured canonical file.
Check its digest and update applicable pins, source metadata, version history,
manifest mappings, aliases, exclusions and skip reasons. Compare generated
metadata with the frozen baseline. Reconstruct missing history before
promotion. Archive prior provider fields and SDK pins on content changes
even at the same advertised version. Distinguish raw and normalized hashes.
Avoid duplicate history for identical snapshots. See [fetch limitations](https://github.com/davidmigloz/ai_clients_dart/issues/721).
Recompute the delta
from the frozen snapshots. Reconcile inventory rows against actual public
symbols, routes and tests. Check that missing or swapped evidence fails
verification. Link deferred work to a follow-up with an unblock condition.

Run the [full and changed checks](REVIEW_CHECKLIST-core.md#verification)
for every configured spec on the promotion candidate and again on merged main.
Compare diagnostic identities, symbols and coverage against baseline.
Classify each new or changed finding and record its resolution.

| Finding | Required evidence or action |
| --- | --- |
| Wire defect or new regression | Fix and verify before merging |
| Newly detected old debt | Prove its history and assign resolution |
| Intentional compatibility | Explain the decision and add a regression fixture |
| Verifier limitation | Provide independent evidence and track the tooling fix |
| Unresolved uncertainty | Keep blocked with an unblock condition |

Record an integrated verification matrix covering supported runtimes and
compilation targets, browser execution for browser-sensitive changes, minimum
SDK support locally or in CI, affected siblings, runnable offline examples and
`dart pub publish --dry-run` for publishable packages. Inspect the package
contents, README, example presentation and warnings. Document failed,
skipped or substituted checks, reasons and remaining risk.

Run affected shared contract tests for manifest, alias, skip or documentation
exclusion changes. Check each provider independently, explain each relevant
baseline failure and attach toolkit results separately from Dart CI.
For shared toolkit changes run its test suite
and verify all managed packages and specs. Report merged PRs, checks, remaining
gaps, proposed version and migrations. Continue independent work while main CI runs.
Close the parent only after planned work is merged, integrated verification
is complete and the full push-to-main CI suite passed on the final integrated
commit. Record that SHA and run. Reserve version bumps,
generated changelogs, tags and publication for separately approved `$release`.
