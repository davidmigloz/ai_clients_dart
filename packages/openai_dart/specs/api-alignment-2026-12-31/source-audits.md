# Schema and reference review, December 31, 2026 UTC

[Issue #925](https://github.com/davidmigloz/ai_clients_dart/issues/925)
continues the [advisory review](advisories.md) at
`62c4549f1ddd47c14f1cef9b61828dbba58063a9`. The OpenAPI, Python and
Node inputs remain frozen at the [previous source cut](../api-alignment-2026-12-25/README.md).
The [Open Responses comparison](../../../open_responses/specs/api-alignment-2026-12-31/verification.md)
uses its own canonical 2.3.0 contract and pinned Python comparison.

| Audit with exclusions included | Original | Remaining raw warnings | Unclassified |
| --- | ---: | ---: | ---: |
| OpenAI schema | 853 | 823 | 0 |
| OpenAI reference | 103 | 103 | 0 |
| Open Responses schema | 51 | 4 | 0 |
| Open Responses reference | 4 | 4 | 0 |

## Schema evidence

The [OpenAI rows](../../.agents/skills/openapi-openai/references/audit_reviews.json)
bind individual messages to observed classes, keys and reviewed dispositions.
The baseline contained 676 unmatched names, seven ambiguous names and 170
property lists. Of these, 852 match the [earlier ledger](../api-alignment-2026-12-30/820/audit.tsv).
The added TextResponseFormatJsonSchema tag belongs to the flat Responses
format. Matching literal tags in serializers resolves 29 property warnings.
The historical Realtime prompt fix resolves another, four strict findings
and two equality warnings. One new map representation hint replaces the
previous missing field diagnosis.

Nested components have a reference chain to the owning codec. For names
outside the graph see the [369-name inventory](../api-alignment-2026-12-30/820/schemas.tsv).
For property projections see the [basis](../api-alignment-2026-12-30/820/basis.md).
The old Assistants ErrorEvent envelope is retired. File search uses the
Assistants ranking class for its history. Responses audio and creation
events use the SSE library, distinct from Realtime.

## Reference evidence

The [Python adapter](https://github.com/openai/openai-python/tree/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai)
has 134 groups and 469 methods. Excluding the Python future import leaves
136 top-level type exports. The aggregate warning covers 105 names.
The 93 unmatched resource groups contain 310 methods. Nine additional
groups contribute 25 more method differences. The [operation inventory](../api-alignment-2026-12-25/inventory.tsv)
and [bindings](../api-alignment-2026-12-25/surfaces.tsv) account for
294 normalized method keys. The other 41 cover SDK helpers, sockets,
Realtime subresources and retired APIs. See each method row and the
[compatibility decisions](../api-alignment-2026-12-25/sdk-compatibility.md).
The raw missing names stay available. A method in another library or
a retired route does not imply a missing active endpoint.

- [Base64 embeddings](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/lib/embeddings.ts)
  preserve the original wire string and expose little-endian float32 values.
  [Chat prediction](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/chat/chat_completion_prediction_content_param.py)
  supports text parts. Allowed tool modes and Realtime language options
  are validated at submission. Archived configurations retain Eval schemas,
  stored completions, omitted rankers and received session prompt references.
  [Public fixture](../../test/unit/models/audit_contracts_test.dart).
- [Vector file helpers](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/lib/_vector_stores.py)
  compose Files upload, attachment and polling. The batch helper preserves
  order and bounds parallel uploads. Inspect terminal status and counts.
  The deadline starts after attachment. Server work and in-flight reads
  can outlast it. [HTTP fixtures](../../test/unit/resources/vector_stores_test.dart).
- Anthropic loses 89 tag-only warnings, seven other field lists shrink and
  Python future imports leave its type index. Google AI Interactions loses
  two tag warnings. Grouped method counts include unmatched resources in
  every managed client. Other providers retain independent findings.

## Reproduction

Run from the root using the shared toolkit environment. Repeat with
`packages/open_responses/.agents/skills/openapi-open-responses/config`.
Use the frozen canonical spec or an identical fetched candidate.

```sh
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
config=packages/openai_dart/.agents/skills/openapi-openai/config
python3 "$tool" audit --config-dir "$config" --checks all --include-excluded --format json
python3 "$tool" audit --config-dir "$config" --checks schema --schema PredictionContent
python3 -m unittest discover -s .agents/shared/api-toolkit/tests
```

Use MetadataParam for the second selector on Open Responses. The
[review guide](../../../../.agents/shared/api-toolkit/references/evidence.md#reviewed-schema-and-reference-audits)
explains audit fields and drift checks. Scope covers offline contract
behavior. No hosted acceptance, retirement change or release is implied.
