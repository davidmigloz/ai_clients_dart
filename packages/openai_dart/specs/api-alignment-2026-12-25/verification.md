# December 25 OpenAI alignment receipt

[Plan and immutable inputs](README.md) · [SDK comparisons](sdk-compatibility.md) ·
[Diagnostic evidence](diagnostics.md) · [Tracker and review records](https://github.com/davidmigloz/ai_clients_dart/issues/762)

**Candidate for 15.0.0.** The workspace remains on 14.0.0. Regenerate
resource mocks and extend exhaustive switches before upgrading.
[Migration](../../MIGRATION.md) covers nullable fields, tool attribution,
transcription, image history, application-owned playback, ChatKit request
shapes, Admin query encoding and file ownership. Production access,
entitlements and hosted service status were not tested.

## Delivery and gates

Each PR used a separate adversarial reviewer. The tracker records exact base,
head, affected files, approvals and squash IDs. CI ran formatting, analysis
and affected-package tests including 3.12 and stable on the reviewed heads.
The source snapshot, pins, mapping changes, shared expectations and this
receipt form the separate promotion. The final gate, push run and integrated
verification belong in the tracker after merge.

| PR | Coverage | Reviewed | Squash |
| --- | --- | --- | --- |
| [#775](https://github.com/davidmigloz/ai_clients_dart/pull/775) | Source audit and planning | [`f6e3986cd`](https://github.com/davidmigloz/ai_clients_dart/commit/f6e3986cd0c0a03cdeab7b93180742e0606b272d) | [`386ba39fc`](https://github.com/davidmigloz/ai_clients_dart/commit/386ba39fc808db91449e2a60ae7283edfbe85bea) |
| [#779](https://github.com/davidmigloz/ai_clients_dart/pull/779) | Stored Chat and model pages | [`eb31d617e`](https://github.com/davidmigloz/ai_clients_dart/commit/eb31d617e68fb6b2a48378f591f734d5e0afbe8b) | [`a092bf6ea`](https://github.com/davidmigloz/ai_clients_dart/commit/a092bf6eaddfdced6ca2b3b0e769778dd4246363) |
| [#785](https://github.com/davidmigloz/ai_clients_dart/pull/785) | Image editing and continuity | [`e22672525`](https://github.com/davidmigloz/ai_clients_dart/commit/e22672525df0375cefe71131b15b1b542c814b91) | [`99fcf8b59`](https://github.com/davidmigloz/ai_clients_dart/commit/99fcf8b59a03beb930d52fb424afc47c94baaef0) |
| [#790](https://github.com/davidmigloz/ai_clients_dart/pull/790) | Responses tools and writable history | [`08c2a6400`](https://github.com/davidmigloz/ai_clients_dart/commit/08c2a64007792c63c0805bf7c36e943e01031484) | [`4a5d636e3`](https://github.com/davidmigloz/ai_clients_dart/commit/4a5d636e38a2494d812dd5f658cad40ab2dd1aed) |
| [#795](https://github.com/davidmigloz/ai_clients_dart/pull/795) | Live delegation and transcription | [`067407d6f`](https://github.com/davidmigloz/ai_clients_dart/commit/067407d6f077ee3daf4b2305321cda61b29913f4) | [`6e7916cc3`](https://github.com/davidmigloz/ai_clients_dart/commit/6e7916cc348a883aff9947b89cdf04f4fada3564) |
| [#799](https://github.com/davidmigloz/ai_clients_dart/pull/799) | Agent sessions and evaluations | [`9304fef3d`](https://github.com/davidmigloz/ai_clients_dart/commit/9304fef3d2c99357cf8a530fa84611d6350f426b) | [`81e017968`](https://github.com/davidmigloz/ai_clients_dart/commit/81e0179681468dab94ca5498494763a1587ad694) |
| [#802](https://github.com/davidmigloz/ai_clients_dart/pull/802) | Organization and project Admin | [`adaee9c42`](https://github.com/davidmigloz/ai_clients_dart/commit/adaee9c426cb1c8435936966298442d4b47ca61c) | [`8610df9e0`](https://github.com/davidmigloz/ai_clients_dart/commit/8610df9e04a3cefe3776049d69ecf9bf252e7477) |
| [#805](https://github.com/davidmigloz/ai_clients_dart/pull/805) | Files, workload identity and transport | [`36ccb4566`](https://github.com/davidmigloz/ai_clients_dart/commit/36ccb4566dc575c9d6e885616f8d68cccee5929d) | [`9cbb21546`](https://github.com/davidmigloz/ai_clients_dart/commit/9cbb215468fe961be1b0ada651dccdb4b324cae4) |
| [#810](https://github.com/davidmigloz/ai_clients_dart/pull/810) | Vector Stores and batch ingestion | [`6555f8148`](https://github.com/davidmigloz/ai_clients_dart/commit/6555f814889d029c03d456f4d1c5bf559d7c6f25) | [`630d7fc11`](https://github.com/davidmigloz/ai_clients_dart/commit/630d7fc1127126ed86441679dfdda4e62b8dc32b) |
| [#813](https://github.com/davidmigloz/ai_clients_dart/pull/813) | ChatKit sessions and thread items | [`894f75ebf`](https://github.com/davidmigloz/ai_clients_dart/commit/894f75ebf914d82c1c15e6f3a3e0cc905173c214) | [`bb2decb67`](https://github.com/davidmigloz/ai_clients_dart/commit/bb2decb676dfb4fee572039ae0487ebeb9b79af5) |
| [#817](https://github.com/davidmigloz/ai_clients_dart/pull/817) | Stored Responses streaming | [`14ae39ccb`](https://github.com/davidmigloz/ai_clients_dart/commit/14ae39ccb852e0c5dc0d86226bf93611fbc6e2fd) | [`0e4a7d605`](https://github.com/davidmigloz/ai_clients_dart/commit/0e4a7d605909503dfbece2b319d731e05cd5877e) |
| [#822](https://github.com/davidmigloz/ai_clients_dart/pull/822) | Realtime event coverage | [`6265f4f4a`](https://github.com/davidmigloz/ai_clients_dart/commit/6265f4f4ad98b63bfd2b76889119d53244902b4e) | [`71066aa9a`](https://github.com/davidmigloz/ai_clients_dart/commit/71066aa9aeb4ddae899113d622652e2a5105d8e4) |
| [#828](https://github.com/davidmigloz/ai_clients_dart/pull/828) | Realtime HTTP secrets, signaling and tools | [`3942c6aea`](https://github.com/davidmigloz/ai_clients_dart/commit/3942c6aea5269aa58de1dc05d3697bc9cc11379c) | [`febf89732`](https://github.com/davidmigloz/ai_clients_dart/commit/febf897325aac6fb0f2820c73b6d57b54d0cc85d) |

## Reproduction and limits

Use the [package skill](../../.agents/skills/openapi-openai/SKILL.md) with
one named spec, main. The pin replaces a floating URL. Resolve the URL
and SDK audit reference again in the **next** isolated preparation tree.
The prior metadata entry retains its own source URL, digest, commits and SDKs.
The raw and canonical digests differ. Parsed documents agree.

Run the planning command in README.md with the archived inputs, then run
these from packages/openai_dart at this promotion revision.

```sh
python3 specs/api-alignment-2026-12-25/verify.py
python3 specs/api-alignment-2026-12-25/verify.py --schemas > /tmp/openai-schema-index.tsv
```

[Inventory](inventory.tsv) retains all 3,167 planning records. The
[delivery ledger](surfaces.tsv) covers all 437 path/method pairs, including
query variants, and 34 webhook declarations. There are 426 HTTP bindings,
nine retired operations without a direct method, and two superseded session
creation routes. Use client secrets in place of those two. The 50 historical
bindings include legacy provider operations. A reference identifies a
representative test or example for the family. It does not assert independent
wire tests for every historical method. See the SDK comparison for additional
helpers and credential endpoints outside OpenAPI.

The checker pins both ledgers and the canonical bytes. It checks operation
sets, class and method declarations, webhook bindings, evidence paths and
schema names. It checks wire tag presence across the Live, Realtime and
translation unions, and Realtime server dispatch including beta spellings.
Removing a row and exchanging two fixture paths each failed verification.
Those integrity checks catch changes to reviewed evidence. They cannot
detect behavior changes inside an unchanged method. Use the actual unit
fixtures and rerun the source comparison on the next upgrade.

## Toolkit

Both scopes use all checks. Changed scope compares against the plan SHA.
Each row with diagnostics returns 1. Counts for implementation are errors,
warnings and infos, in that order. Consistency counts are errors and warnings.

| State | Selected | Implementation | Consistency | Missing exports |
| --- | ---: | ---: | ---: | ---: |
| Baseline full | 1781 | 1522 / 270 / 442 | 0 / 129 | 12 |
| Empty changed control | 0 | 0 / 0 / 0 | 0 / 0 | 12 |
| Candidate before implementation, changed | 71 | 250 / 36 / 41 | 112 / 60 | 12 |
| Promotion full | 2044 | 2212 / 370 / 521 | 0 / 136 | 12 |
| Promotion changed | 157 | 233 / 37 / 72 | 26 / 69 | 12 |

Before promotion the intermediate squashes retained their own committed spec.
The changed selection stayed empty. Full implementation counts went from
1,522 to 1,518 after stored Chat, 1,514 after Responses and 1,503 after Agents.
Vector validation temporarily introduced one more internal export finding.
Moving the helper under utils restored 12. The promotion fixes the baseline
fineTuning documentation error, the Admin example warning and nine redundant
resource exclusions. Both documentation checks now pass.

The final audit including exclusions runs with the original CLI. Adding
source locations to fileless manual decisions removed the preparation crash.
The Python adapter reports ok at the pinned revision, 134 resource groups,
137 exported types and zero individual methods. It compares 59 Dart resource
groups and 2,603 types after Realtime additions. Use the independent
392-method Python index and route ledger to compensate for the grouping
limitation. See [diagnostics](diagnostics.md) for all 26 changed consistency
errors, 49 skips and the review of newly visible findings. The residual
verifier debt has its own [follow-up](https://github.com/davidmigloz/ai_clients_dart/issues/820).

## Offline verification

- Dart 3.14.2 VM, formatter, fixes and fatal-info analysis. Full unit suite
  passed 27,247 cases with three unset-key configuration skips. Earlier
  baseline runs under load hit subprocess deadlines and a short HTTP/2
  fixture timeout. Repeated with a three-minute test timeout. The loopback
  drain assertion has a larger budget. Full suites also caught and verified
  corrections to SSE media and explicit private exception causes in #817.
- Focused compiled checks passed 478 per target on Node and 491 per target
  on Chrome, each with dart2js and dart2wasm. Chrome includes real browser
  execution of the Live and Realtime WebSocket harnesses. The close tests
  cover both local scheduling orders. Browser custom auth headers still
  require a trusted server boundary or an appropriate WebRTC flow.
- Sibling analyzers passed. open_responses passed 548 with two unset-key
  skips, openai_realtime_dart passed three and the selected Anthropic
  regression suites passed 65. See the sibling matrix for the selection.
- Shared toolkit suite passed 308 tests including PyYAML checks. Real
  provider contracts exercise Anthropic, ChromaDB, Google REST and Live,
  Mistral, Ollama, Open Responses and OpenAI. Matching an expected failure
  is separate from passing standalone verification.
- All five public libraries generated Dartdoc without warnings. All 104 top-level example
  files appear in the README and regenerated llms.txt. Checked local links,
  the 20 README Dart entry points and five current migration after-snippets
  with enclosing declarations as needed. No type errors remained in those examples. The isolated wrappers produced unused-variable and style diagnostics. The old ModelsResource override
  failed as expected. Contextual snippets depend on surrounding state.
  Historical migration fragments target older SDKs.
- Ran nine offline examples covering image markup, configuration updates,
  Live delegation, Agent outcomes, Admin management, workload exchange,
  vector search, stored event resumption and Realtime notifications. Analyzer
  coverage includes the remaining examples. No integration suite, live API
  example or publication ran.
- Inspect the clean-tree publication dry run in the promotion PR and tracker.
  The initial overlay preview warned about uncommitted changes. The package
  ignores specs and toolkit inputs. Versioning, generated changelog, tags,
  publication and final release approval remain separate.
