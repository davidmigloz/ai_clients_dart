# Verification depth

Read the JSON from `verify --checks implementation --scope all` before using a
narrower selection. The verifier never executes Dart code. Run the linked
offline tests separately.

- `coverage_summary.partial_coverage` is true for **any** manifest skip.
  Use `unacknowledged_skip_count` for the older acknowledgment test.
  `direct_count` counts selected non-skips, including those with diagnostics.
  Selected skips split into `alternatives` and `unverified_skips`. Full
  runs with [contract suites](../README.md#contract-fixtures) also separate
  `fixture_skips` and `historical_skips`. The latter track source presence
  and retirement decisions without asserting implementation. A note
  alone leaves the entry in `unverified_skips`. A failed alternative returns an error.
  The manifest skip totals always describe the whole named spec.
- Full OpenAPI runs also partition named schemas into manifest bindings
  (including skips), transitively referenced names and `unmapped` names.
  Reachability only identifies places to inspect. Enum discovery is separate.
- `operation_evidence.method_routes` gives the matching public paths for
  mapped operations. Empty and ambiguous results fail. `filename_only`
  lists operations still subject to the legacy resource heuristic. Always
  inspect `coverage_gaps`, exclusions and the actual transport fixtures.
- `field_evidence.checked` reports declaration, field and exact directional
  key checks separately. Review `unsupported_properties` and
  `unchecked_schema_less` manually. No field or method check establishes
  value semantics, transport behavior or successful execution.
- Changed scope retains the toolkit's resource filter and selected types.
  Critical and type runs only inspect the selected type rules. Shared rules
  validate their complete association when any member is selected.

## Rules

Configure `coverage.evidence.<spec-name>` in manifest.json. See the
[Mistral](../../../../packages/mistralai_dart/.agents/skills/openapi-mistral/config/manifest.json)
and [Ollama](../../../../packages/ollama_dart/.agents/skills/openapi-ollama/config/manifest.json)
manifests for working examples.

```json
{
  "resources": {
    "widgets": ["Client.admin.widgets.list", "Client.archive.remove"],
    "jobs": []
  },
  "dispatch": {"jobs": ["_http.send"]},
  "operations": {"GET /jobs": "Client.admin.jobs.list"},
  "fields": {
    "Options": "both",
    "OptionsPart": {"owner": "Options", "symbol": "OptionsPart", "keys": ["label"], "direction": "read"},
    "Create": {"members": {"default": "defaultValue"}, "wire": {"maxItems": "max_items"}, "direction": "write"}
  },
  "global_methods": {
    "list_jobs": "Client.admin.jobs.list",
    "old_list": {"superseded_by": "list_jobs", "reason": "The old list endpoint was replaced by jobs."}
  }
}
```

**Resources.** A normalized resource can have several candidate methods.
Methods may serve several resources. Exact uppercase verb and spec path
overrides win. Use `dispatch` to restrict the recognized request calls for a
resource. The Mistral and OpenAI mappings require the exact dispatch names.
An empty candidate list requires overrides for every
non-excluded operation in that group. Stale mappings fail full verification.
Use the exported root class and concrete, typed public fields or getters.
The lexical check recognizes consecutive positional verb and path arguments,
literal routes, class constants, local final paths and simple encoded segment
helpers. Path variables must match the spec after snake case conversion.
Verify imports, dynamic construction, helper semantics, polymorphic dispatch
and actual URLs in client tests.

**Fields.** A rule adds checks to normal verification, including on skips,
excluded properties and variants without schemas. It combines
`coverage.expected_properties`, global and per-type exclusions, manifest
entry exclusions and extra `keys`. Use the inventory name as the rule key.
`owner` selects a manifest key for the file and scope. `symbol` can select
another declaration in that file. Override Dart member names with `members`
and JSON spellings with `wire`. Read means literal json subscripts inside
the fromJson factory. Write means literal keys in returned toJson maps,
including stored response serializers. This does not imply request support.
Delegated codecs, computed keys and other shapes need fixture review.

**Alternatives.** Key each entry by the replacement symbol. List all intentional
users of one serializer together in `schemas` using manifest keys. Supply
`category`, package-relative `file`, and `read` and `write` key lists.
One side may be empty. Explain compatibility and limits in every skip note.
Provide `fixture` with a unit test `file` and code or literal `anchor`, or a
specific `exception`. Each file and anchor pair belongs to a single serializer.
The test file must contain an assertion. This checks links,
not assertion semantics. The association digest covers the symbol, rules,
schema content and manifest bindings including notes. Start with an empty
`sha256`. Review the reported change, codec and fixture before accepting
the proposed digest. Never bulk-accept regenerated digests.

**Reference audit.** Run `audit --checks reference` at a pinned revision.
Global mappings use normalized names after reference aliases and filters.
Unmapped names retain the direct client name comparison. The report separates
qualified matches, direct names, supersessions, stale mappings and missing
methods. Grouped counts sum distinct method names per reference resource.
Missing resources are listed separately from gaps within matched resources.
Inspect extraction warnings, including ambiguous classes. The Python adapter
understands literal lazy module/class pairs and one direct sibling import for
generated base classes. Dynamic members and deeper inheritance require review.

## Value adapters and internal files

The OpenAI manifest opts into two narrow forms of Live input validation.
Use `value_branches` for a sealed variant whose value represents a union arm.
The relative path starts at its manifest schema and ends in a oneOf or
anyOf index. Use `scalar_enums` for named string wrappers validated through
the same library's literal `_inputSchemas` map. Successful checks appear
in `implementation.value_codecs` with the full pointer. They replace the
inapplicable flat object or local enum check for that declaration. Missing
or stale evidence fails verification.

These checks look for the snapshot constructor, validation call, getter,
raw serializer and revalidating copy in one declaration. Branch checks
also look for parent factory references and compare the inline validator
with the selected schema. Annotations are omitted and a constant may
appear as a singleton enum. They cannot establish actual dispatch order,
getter semantics, referenced schema equivalence or validator behavior.
Exercise those in the offline Live input and alias suites. Avoid adding
rules for delegated validation or registry spreads.

Use `package.json`'s `internal_models` to require specific model files to
stay internal. Map exact package-relative paths to the expected capitalized
type names, including an empty list for function-only libraries. The export
check rejects missing files, changed type inventories, manifest use and
any transitive export of those files, even with show/hide restrictions.
This is a file boundary. It does not inventory individual functions or
establish public visibility of every symbol in exported files.

## Reviewed model diagnostics

Use `coverage.evidence.<spec>.reviewed_models` only after a wire review.
The default remains strict. A reviewed record preserves the raw error
in `implementation.reviewed_diagnostics` along with its basis, explanation
and related unit suites. The summary distinguishes reviewed occurrences
from errors that still block verification. An empty changed selection
does not exercise the reviews. Full verification checks all groups,
including entries that stopped producing a finding.

Group models by the exact package-relative Dart file in `sources`. Each
group has a list of unit `tests`, a `models` map and a `sha256`. Model keys
are manifest keys. Within each model, map each specific convention to
a key in `reasons`. The conventions are as follows.

- `nullable:wire_key` covers a required non-null field represented by a
  nullable member. Check provider reads and typed writes separately.
- `property:wire_key` covers a key represented elsewhere.
- `method:fromJson`, `method:toJson` and `method:copyWith` cover an absent
  local method. For an existing method use its name followed by a colon
  and the complete sorted, comma-and-space separated list of missing
  field references, such as `toJson:createdAt, id`.
- `fallback` covers the enum fallback convention. Missing enum members
  always fail. `non-object` covers a binding with no extractable flat
  properties, including historical branches. Review the actual union,
  scalar or retained codec before recording it.

The review binds the active schema graph, manifest entries, exact
diagnostic rules, reasons, Dart source and listed fixtures. The lexical
dependency walk follows ordinary literal Dart imports, exports and parts
within the package and relative test helpers. Conditional imports, code
generation, external packages and dynamic dispatch still need independent
review. A suite link identifies related tests. It cannot prove that every
field executes or that the provider accepts the request.

A changed group fails closed. Inspect its diff, recheck every affected
direction, run the tests and remove obsolete rules. After review, inspect
the proposed digest for one file from the toolkit directory with Python.
Use the actual config directory, spec name and package-relative file.

```python
import json
from pathlib import Path
from api_toolkit.config import load_toolkit_config
from api_toolkit.reviews import ReviewInputs

config = load_toolkit_config(Path(config_dir))
payload = json.loads(config.canonical_spec_path(spec_name).read_text())
review = config.manifest.coverage["evidence"][spec_name]["reviewed_models"]
print(ReviewInputs(config, payload).digest(
    file, review["sources"][file], review["reasons"], config.manifest.types,
))
```

Record only reviewed changes. Run all scopes again and compare the
complete raw identities, including any removed diagnostics. Never update
a fingerprint solely to repair a failing check.

## Reviewed warnings and hints

Use `coverage.evidence.<spec>.reviewed_advisories` for a bounded review of
the implementation and consistency checks on an OpenAPI input. This is
independent of `reviewed_models`. Errors never enter this classifier.
Reports retain the original level, owner, file where applicable and full
message in `reviewed_advisories`, with the human basis, reason and unit
suite paths. Each check counts these separately in its summary. The
ordinary issues list includes new findings and stale review errors.

- `reasons` describes each decision. `fixtures` maps each owning Dart
  file to nonempty package-relative unit test paths.
- `implementation` and `consistency` each map a manifest key to a
  review containing `rules`, `sha256` and optionally `related` Dart files.
  Rules distinguish type and optionality by property, value methods by
  name, union warnings by union and member, and sibling types and
  nullability by field. See `advisory_rule` in
  [reviews.py](../api_toolkit/reviews.py) for exact identities.
- `advisory_digest` binds the entire sorted diagnostic set for this owner
  and check, including severity and field lists. It covers the binding,
  schema and local source closure described above, rules, reasons,
  related sources, tests, and all participants in sibling comparisons.
  For discriminator warnings it also follows the actual spec union.
  Pass the selected parent map used by the implementation check or the
  participant map filled by the sibling check. A group with changed
  membership, absent issues, duplicates or stale evidence fails closed.
- To revise a decision, inspect the raw issues and each affected codec,
  run the linked unit suites, recompute only the reviewed records and
  compare the full inventories. Update the independent test fingerprints
  after reviewing the delta. A suite path is a dependency, not proof
  of execution or an assertion about every field. Run full scope for
  Dart-only edits and removals. Changed scope follows the selected schemas.

The shared number check accepts Dart num for a direct JSON number. It
keeps integer, named reference and incompatible primitive checks.
Field extraction handles simple named records. Display inspection looks
for the String toString declaration. The scanner remains lexical and
cannot prove redaction or value equivalence.

## Reviewed schema and reference audits

A managed OpenAPI skill may opt in with `coverage.evidence.<spec>.reviewed_audits`
containing independent schema and reference fingerprints. Read the adjacent
`references/audit_reviews.json` with these rules.

- `files` lists package-relative audit evidence including offline unit tests.
  Each schema row starts with the digest of the original issue and the
  complete observed schema entry, followed by its explanation. Inspect the
  binding or reference chain and verify the codec before changing a row.
- `methods` and `types` cover individual normalized gaps, including every
  method on a missing resource. The grouped report retains missing_resources,
  missing_methods and missing_types as raw name comparisons. Extraction
  warnings remain visible. Missing method counts now include unmatched groups.
- Inspect `reviewed_issues`, `method_reviews`, `type_reviews` and
  `evidence_files` alongside `issues`. A reviewed difference may be a
  language-specific helper, historical scope or a separately named codec.
  Name and fingerprint checks cannot establish runtime compatibility.
- The fingerprints include paths and contents under lib, evidence files,
  spec and bindings. Schema review also binds aliases and exclusion settings.
  Grouped comparison additionally binds the adapter, full commit, normalized
  upstream inventory and exact comparison findings. The reference check uses
  the canonical spec. Schema checks prefer the fetched candidate. Explicit
  selectors validate the selected rows. Full scope with exclusions enabled
  detects disappeared rows. Entire library changes require renewed review
  because unbound models, barrel exports and helpers can affect the audit.
- Use `audit_reviews.fingerprint` with the reviewed inputs after checking
  changes. For reference inventory pass the normalized resource to sorted
  method lists map, sorted exported types and ordered comparison issues as
  a three-element list. Never accept refreshed hashes without reviewing the
  differences. New schema warnings are advisory. Changed evidence and
  unavailable pinned references fail the opted-in audit.
