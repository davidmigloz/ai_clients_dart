# Verification depth

Read the JSON from `verify --checks implementation --scope all` before using a
narrower selection. The verifier never executes Dart code. Run the linked
offline tests separately.

- `coverage_summary.partial_coverage` is true for **any** manifest skip.
  Use `unacknowledged_skip_count` for the older acknowledgment test.
  `direct_count` counts selected non-skips, including those with diagnostics.
  Selected skips split into `alternatives` and `unverified_skips`. A note
  alone belongs to the latter. A failed alternative returns an error.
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
