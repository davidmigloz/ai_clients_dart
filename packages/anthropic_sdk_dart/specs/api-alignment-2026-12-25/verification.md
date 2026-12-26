# December verification

The cutoff and SDK revisions in the [plan](README.md) remain fixed. The
[tracker](https://github.com/davidmigloz/ai_clients_dart/issues/733)
records individual review SHAs, CI results and integrated commits. Its
closing verification is the authority for the merged main run.

| Ticket | PRs | Public result and choices |
| --- | --- | --- |
| #734 | #748 | Frozen sources, full contract and older gap review |
| #735 | #772, #777, #782, #787, #792 | Keep 2026-10-21 by default and 2023-06-01 explicit. Distinguish refusals from resumable stops. Require a usable same-model token. Manual continuation by default. Opt into bounded retries per turn. Deliver raw SSE callbacks per response and a joined result instead of manufacturing a combined event stream. Reject incomplete tool replay. |
| #736 | #801, #804 | Async running results and wait on direct Messages. The synchronous runner rejects wait. Preserve ordered text and image MCP results. |
| #737 | #806, #807, #812, #814, #816 | Act immediately on explicit allow, ask or deny decisions. Keep old responses readable. Send Runtime inference profile attribution only on invocation. Follow Python's small-budget floor where Rust differs. Use IAM for the separate Bedrock Agents control plane. Expose explicit budget fields without promising hosted support. |
| #738 | #794, #800 | Accept legacy and named resource IDs. Reject conflicting identities and wrong event tags. Support external keys and storage. |
| #739 | #808, #818, #819, #823, #824, #827, #829, #830, #831, #832 | GA plugin and telemetry routing without a forced beta. Use application/zip for plugin archives and application/octet-stream for eligibility content per the HTTP contract. Preserve distinct legacy profile calls and attestation pages. Include scoped Admin, Compliance review, storage, managed settings, analytics, connector requests, bundles, enrollment and remote session polling. |
| #740 | #833 | [Historical and OpenAI regression checks](regressions.md) and required beta composition |
| #741 | #834 | Examples, README, llms.txt and [migration guide](../../MIGRATION.md) |
| #742 | This snapshot | Preserve prior provenance despite the unchanged version string. The title change is metadata. OpenAPI and servers are unchanged. Shared response references use existing HTTP error handling. |

Rust models usage as optional for both message_delta variants. Dart requires
usage just as the OpenAPI required arrays and TypeScript and Python event
types do. Missing usage is a malformed event. A missing field must never
silently reset cumulative counters.

Propose **12.0.0**. Review exhaustive switches, overrides and implementations,
request options, stop details, streaming accumulation, deletion receipts,
webhook types, MCP results and plugin diagnostics before upgrading. Keep 11.0.0
in pubspec pending release approval. No generated changelog, tag or publication.
No live traffic. [#558](https://github.com/davidmigloz/ai_clients_dart/issues/558)
tracks host conveniences pending a supported host or adapter contract and live
checks pending explicit permission, credentials and provider entitlements.

## Reproduce from repository root

Use a checkout with the baseline commit and resolved Dart dependencies.
Stage the exact expanded file at the skill's candidate path in an isolated
environment. The review must compare to the November bytes, even after promotion.

```sh
pkg=packages/anthropic_sdk_dart
inventory=$pkg/specs/api-alignment-2026-12-25
config=$pkg/.agents/skills/openapi-anthropic/config
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
base=b88da47511b49bc96400facaa6cac0429dcd58a9
mkdir -p /tmp/openapi-anthropic-dart
cp "$pkg/specs/openapi.yaml" /tmp/openapi-anthropic-dart/latest-main.json
python3 "$tool" review --config-dir "$config" --git-ref "$base" > /tmp/december-review.json
python3 -B "$inventory/reconcile.py" /tmp/december-review.json
python3 "$tool" verify --config-dir "$config" --scope all --checks all
python3 "$tool" verify --config-dir "$config" --scope changed --checks all --git-ref "$base"
python3 "$tool" audit --config-dir "$config" --spec-name main --checks schema
python3 -m unittest discover -s .agents/shared/api-toolkit/tests -p test_migrated_skill_contract.py
```

Reconciliation compares the complete rebuilt plan with the reviewed inventory,
checks all 511 operation variants plus 40 guide routes, 51 event dispatches,
2,925 current schemas, the retained trust grant and four other entries.
Each route has an owner, method and calling fixture. For the 40 guide routes
the verifier also compares dispatch verbs and paths. It checks every schema
wire property list and traces operation-linked schema references transitively. Nine deprecated
organization tunnels point only to workspace successors with different credentials
and no Admin workspace_id response. See the README migration. Query selectors
identify spec variants and do not form part of transmitted URLs.

The schema table gives the public carrier, declaration, manifest key where
available, fixture and wire property names or shape. A named symbol in a test
or a consuming operation is a navigation aid, not individual field coverage.
Shared error rows use the HTTP decoder and exception details, including nested
objects. Some carriers deliberately preserve untyped JSON. Dispatch fixtures
bind event discriminators to their decoders. Read each manifest note alongside
the row for compatibility and alternate serialization. Reviewed table digests
reject missing or swapped evidence even for two valid declarations. Regenerate
them only after reviewing changed assignments. The generated consumer analyzes
1,122 types and one extension from the public import.

## Diagnostic comparison

| Scope | Selected | Implementation errors | Implementation warnings | Informational | Consistency warnings |
| --- | ---: | ---: | ---: | ---: | ---: |
| November full | 980 | 0 | 16 | 516 | 7 |
| December full | 1,688 | 0 | 23 | 565 | 7 |
| December changed | 824 | 0 | 7 | 43 | 6 |

The pre-implementation changed comparison failed with 702 uncovered mappings.
After promotion, 709 selected identities entered and UserProfileTrustGrant
moved to the removed schema's legacy binding. All 957 acknowledged skips retain
their keys and now have source files and symbols. Of those, 936 bind current
schemas and 21 describe inline unions, SSE events and older aliases including
Completions. Current schemas also have 686 object, enum or sealed bindings,
943 extension bindings and 360 supplemental rows. Schema-less extensions often
check only declarations. They describe shared decoders, typed record getters,
request builders and legacy wrappers. No manual expected_properties were added.
Session, Deployment and BetaModelCapabilities accept historical absence of
async_tools and preserve it on output. Their exclusions are covered by
managed_tool_decisions_test.dart and models_alignment_test.dart.

[Changed identities](diagnostics.tsv) use check, level, symbol, file and message.
All seven new warnings concern concise toString output for async settings,
tool status, permission policy or evaluation. Keep those diagnostics concise
and avoid printing evaluation data. Validate the fields in async_tools and
managed_tool_decisions tests. The 55 new infos cover 24 scalar fields with
open strings, nine DateTime aliases, 19 preserved nested event payloads, two
read-only plugin targets and one typed tool status. See the corresponding
schema rows and organization_plugins, current_user_profiles_resource,
managed_agents_resource and async_tools tests. Six old suggestions were
superseded by typed mappings, alias changes or retained trust-grant support.
The original consistency warnings are unchanged.

The optional schema audit previously stopped on missing source paths.
It now indexes 2,291 shapes. Of 1,978 matches, 550 report missing properties.
313 unmatched names have supplemental evidence. The 863 warnings are separate
from verification. Cross-check constructor-assigned fields, inherited serializers,
shared maps and constant tags against the row and fixture. The adapter misbinds
Base64ImageSource, FileDocumentSource, URLImageSource, Model, Skill, SkillParams
and Speed to Managed Agents names. Use the schema table for those collisions.
Legacy output_format is handled in message_output_config.dart and tested in
structured_messages_test.dart. The Python adapter found 155 resources and 700
types but no grouped methods. See [#722](https://github.com/davidmigloz/ai_clients_dart/issues/722)
and [#724](https://github.com/davidmigloz/ai_clients_dart/issues/724) for
resource discovery and field depth. No shared toolkit changes.

In an isolated tree, changing the inbound policy_attestations key, outgoing
async_tools keys and external_storage.failed discriminator caused six fixture
failures. Changing error_code in the shared parser caused five more. Full
toolkit totals stayed unchanged under these mutations. The clean package
passed 3,232 offline VM tests, 308 focused Chrome tests, format, fix dry run,
fatal-info analysis and 37 shared contract tests. Local VM concurrency was
two with a three-minute timeout after subprocess timeouts under load.
Dart 3.14.2 locally and Dart 3.12 plus stable on PR CI. Dartdoc reported
no warnings. Analyzed examples and 15 standalone README programs, compiled
Messages and thinking examples to kernel and ran the offline async tools
example. The README and llms.txt each index 83 programs. Package dry run
reported zero warnings and excluded specs and skill files.
