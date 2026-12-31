# Strict verification on December 31, 2026 UTC

[Issue #920](https://github.com/davidmigloz/ai_clients_dart/issues/920) uses
ae5f166f0db94634f344ab8c69d0cc472649a8d0, openai_dart 14.0.0 and the
[unchanged source pins](verification.md). The [#820 diagnostic basis](../api-alignment-2026-12-30/820/basis.md)
and [#916 receipt](verification.md) describe the starting inventory.
OpenAPI SHA-256 remains `e66677dec7bef38f71fd8007c99fa53e7434503a3f90bb5344ac8d720ee2de41`.

## Reconciliation

The baseline had 1,674 errors. Structural checks remove 244 occurrences.
Ten newly visible differences enter review, leaving 1,440 classified
occurrences across 584 bindings in 94 files and zero blocking errors.

- Named generative constructors cover 91 Admin decoders and 57 dotted
  properties. The initializer must read the exact dotted key and populate
  the declared field. Shared encoders and missing convenience copies stay
  visible in the reviewed records.
- Thirty-three scalar wrappers now check their actual enum or constant
  values. Five nullable object bindings expose their properties. Direct
  references to nullable error objects remove two false nullability errors.
  Following local map builders resolves 56 serializer field lists.
- The separate required clauses on Response and BetaResponse expose model,
  tool_choice and tools. These six cases allow sparse provider reads.
  ResponseError and BetaResponseError now expose nullable code and the
  shared serializer in four more cases. See monitoring_details_test.dart,
  responses_raw_test.dart and responses_wire_data_test.dart. Explicit null,
  omission and unfamiliar values have distinct receive behavior.
- Four new value-method warnings reflect shared error equality and hashing.
  String codes remain open and approximate location has a fixed tag.
  Together with corrected requiredness this leaves 399 warnings, 536 hints
  and 138 sibling warnings. The 369 unmapped schema names and seven
  historical skip dispositions remain separate. No skips were added.
- The [manifest](../../.agents/skills/openapi-openai/config/manifest.json)
  records each direction, complete missing field set, reviewed reason,
  fixture family and evidence digest. These are bounded decisions about
  the current representation. The review does not certify every method,
  nested branch or historical service. In particular receipts without a
  copy method still lack that convenience. Recheck on source changes.
- The [Agent session fixtures](../../test/unit/models/agent_session_models_test.dart)
  exercise inherited padding through dispatch, copy, redaction and
  malformed input. The [outcomes](../../test/unit/resources/agent_outcomes_test.dart)
  and [November events](../../test/unit/resources/agent_session_november_test.dart)
  also exercise padding through the public stream.

## Web Search replay

Both WebSearchToolCall schemas and the pinned
[Python input](https://github.com/openai/openai-python/blob/81c165b9793f72bc6d5f1d55ba318b2adde8a27f/src/openai/types/responses/response_function_web_search_param.py)
and [Node declaration](https://github.com/openai/openai-node/blob/bad04b40315e0c387335a8749224e4f3243eeaa7/src/resources/responses/responses.ts)
require a known status. Typed request projection rejects absent or unknown
status. Both WebSearchImageResult schemas require nullable thumbnail_url
and caption. Projection restores these keys without rewriting stored data.
Use canonical action optionality even though Python requires an action.
Keep compatible provider action and result passthrough. This makes no
claim that hosted servers accept unknown variants. Raw replay stays explicit.
See [model tests](../../test/unit/models/responses/web_search_input_and_choice_test.dart),
[HTTP and stream tests](../../test/unit/resources/responses_web_search_test.dart)
and [migration](../../MIGRATION.md). No public signature changes.

## Reproduction

Run from the root with the shared toolkit environment active.
Repeat for every configured skill and spec. The canonical self-diff is
empty. Inspect reviewed_diagnostics and issues separately. Review drift
as described in the [evidence guide](../../../../.agents/shared/api-toolkit/references/evidence.md#reviewed-model-diagnostics).

```sh
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
pkg=packages/openai_dart
config=$pkg/.agents/skills/openapi-openai/config
for scope in all changed; do
  python3 "$tool" verify --config-dir "$config" --spec-name main --checks all --scope "$scope" --git-ref ae5f166f0db94634f344ab8c69d0cc472649a8d0 --format json
done
python3 -m unittest discover -s .agents/shared/api-toolkit/tests
dart test --reporter=failures-only "$pkg/test/unit/"
```
