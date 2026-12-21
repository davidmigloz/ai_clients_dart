# SDK alignment workflow

For a full client upgrade, follow all stages. Read the client's API skills,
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
Record disagreements with sources, the chosen Dart behavior and test evidence.
Absence from a schema or SDK alone does not establish retirement.

Prepare and review each candidate in a separate worktree using the package
skill. Remote fetch writes tracked spec metadata and may update the URL in
`config/specs.json`. Keep these changes and any local schema source edits in
that worktree until promotion. Archive the inputs, diff and hashes outside
the configured output directory. Multiple worktrees may share that directory,
and a local fetch can overwrite a candidate with the committed snapshot.
Check the archived digest when restaging a candidate for review or promotion.

For packages without toolkit configuration, compare pinned sources directly
with public Dart exports and wire fixtures. Skip only toolkit-specific steps.

## 2. Publish the plan before implementation

Create a dated inventory under `packages/<package>/specs/api-alignment-YYYY-MM-DD/`.
Account for every operation and variant, changed or removed schema, webhook,
event, documented route outside the spec and relevant SDK helper. Inspect
unchanged surfaces for older gaps even if the spec diff is empty. Record each
item's source, disposition, Dart evidence and owning issue. Distinguish existing
support, implementation, docs only, deprecated, retired and blocked work.

Reuse open issues. Link tickets to a parent with dependencies, acceptance
criteria and verification plans. Include dedicated historical regression and
cross-client work, a package-wide documentation audit and integrated closeout.
If working locally only, keep the plan and ticket drafts in the workspace.

## 3. Implement and challenge each slice

Prioritize common workflows and compatibility risks in dependency order.
Preserve existing callers where possible. Use public imports and deterministic
fixtures or loopback servers to assert actual headers, paths, bodies and decoded
values. Exercise failure paths, pagination, cancellation and partial stream or
WebSocket events where supported. Show that regression tests catch broken
behavior, including silent field loss and unknown variants.

Trace previous bugs through sibling paths. Compare with a pinned related client
and check shared patterns such as timeout cleanup, retries, request IDs, file
transfers, header casing and credential forwarding. Keep unrelated sibling
findings visible separately.

Update docs per slice. Follow the [README template](../../readme-template.md),
lead with a basic call and order collapsible Usage topics by relevance. Explain
restrictions and retirements. Give reasons and before/after migration examples
for breaking changes. Audit all examples, indexes, README and migration snippets,
Dartdoc and links at closeout. Analyze snippets and exercise examples locally.
Where configured, check documentation mappings and regenerate `llms.txt` with
the toolkit's `generate-llms-txt` command.

## 4. Gate every PR

Run the [verification checks](REVIEW_CHECKLIST-core.md#verification) and use
`$create-pr` for every PR, including planning, docs and promotion. Check the
repository template, issue links, labels and CODEOWNERS assignees. Scope
`$create-pr` to the current slice and check the file list before committing.
Exclude candidate sources, metadata and pin changes from earlier PRs.

Give an independent reviewer who did not author the change the ticket, source
pins, head SHA and actual diff. Ask them to disprove claims through public
client behavior, missed requirements, compatibility regressions, wire
mismatches and tests that could pass despite a broken implementation.
Resolve every finding with evidence and request another review after any
revision. Diagnose failing CI and retry only transient failures.

Require clean independent review and passing required CI on the same head SHA.
When authorized, squash-merge with a head SHA guard and proceed to the next
ticket. If blocked, record the exact blocker and continue independent work.

## 5. Promote and reconcile

Bring the matching source edits and metadata from the preparation worktree
into the promotion PR alongside the reviewed candidate. Check for intervening
changes on main before writing the configured canonical file.
Check its digest and update applicable pins, source metadata, version history,
manifest mappings, aliases, exclusions and skip reasons. Recompute the delta
from the frozen snapshots. Reconcile inventory rows against actual public
symbols, routes and tests. Check that missing or swapped evidence fails
verification. Link deferred work to a follow-up with an unblock condition.

Repeat verification on merged main. Compare with baseline, fix regressions
and document existing findings. For shared toolkit changes run its test suite
and verify all managed packages and specs. Report merged PRs, checks, remaining
gaps, proposed version and migrations. Close the parent only after planned
work is merged and integrated verification is complete. Reserve version bumps,
generated changelogs, tags and publication for separately approved `$release`.
