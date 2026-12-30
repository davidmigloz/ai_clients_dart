# Open Responses diagnostic review, December 30, 2026 UTC

Scope [#911](https://github.com/davidmigloz/ai_clients_dart/issues/911)
uses bc269e1a981a1a80b0fb4664754153e03d34cb04, package 0.7.0 and
the checked-in 2.3.0 specification, SHA-256
`e9cb03b8fc7d125d775b2cddc4449126bf9f790b026e50d34b3d07fa6674fceb`.
The [public snapshot](https://www.openresponses.org/openapi/openapi.json)
identified itself as 2026-04-24, SHA-256
`1f469fc044bc3c0ee9bb8210b76435ce2386ed792c16863f8dc9bd6070b87f6a`.
Both snapshots have 108 names. Source formatting, compositions and annotations
differ. The checked-in snapshot remains the verifier input.
The Python reference audit used bf69c6d0b4cd2891da381c2caff3f16048f998b3.
It found four reference warnings. OpenAI-specific lifecycle, input and
helper methods do not define the supported Open Responses surface.
The separate schema audit reports 51 warnings including constant tags.

## Wire correction

[Issue #912](https://github.com/davidmigloz/ai_clients_dart/issues/912)
covers ResponseReasoningSummaryDeltaStreamingEvent and
ResponseReasoningSummaryDoneStreamingEvent. Both specifications' enums
and defaults include `_text` even though the prose omits it. The Python
response_reasoning_summary_text_delta_event and corresponding done event
also use the longer spelling. Previously, decoding a canonical event
rewrote its tag to the shorter provider alias. New events use the canonical
tag. Parsed events preserve either tag, including after edits. Prefer
class-based dispatch when reading both. To construct the old spelling
explicitly, pass `useLegacyType: true`. The two tags compare differently.
The SSE decoder uses the JSON type when a generic message header or
the corresponding alternate summary spelling accompanies the payload.
Other named event headers retain precedence. Existing const calls remain valid. Invalid explicit leaf tags and missing
text payloads throw FormatException. Missing sequence numbers retain the
existing cross-provider default.

[Offline codec tests](../../test/unit/models/alternative_codecs_test.dart)
exercise public SSE transport, output phase labels, tools, content,
log probabilities and compaction. The [upstream templates](https://github.com/openresponses/openresponses/blob/dce9ddb91921427c2ba06901c7dfaf0cc7056799/src/lib/compliance-tests.ts)
include assistant-phase and response-output-phase-schema. The first is
mirrored in the integration suite. The second runs offline. No live suite
was run.

## Full verifier disposition

- One strict error remains. ErrorPayload.type is a required string on the
  canonical stream. Compatible hosts may omit it or send null. Omission
  exposes the historical error default while hasType stays false. Explicit
  null round-trips. Malformed non-strings are rejected.
  [Nullable errors](../../test/unit/models/nullable_error_test.dart)
  cover JSON and SSE. [Schema tests](../../test/unit/models/schema_values_test.dart)
  guard the spec requirement and provider behavior side by side.
- The 20 informational hints cover four CreateResponseBody fields
  (required Dart model and input, Include and Tool lists), TextParam.format,
  ReasoningParam.effort, two output text event logprobs defaults,
  FunctionToolParam.parameters as an open map, four message status fields,
  ReasoningItemParam.summary, two ResponseResource strings represented
  by ServiceTier and ResponseStatus, AllowedToolsParam.tools, two assistant
  phase fields and the assistant role. These use public Dart names,
  defaults and typed accessors. Required request model and input are
  intentional client constraints. They do not permit every sparse
  provider request.
- Three sibling warnings are contextual. Item references require an ID,
  compaction requires encrypted_content and reasoning permits omission.
  Function calls and outputs use ItemStatus and FunctionCallStatus with
  the same three known values.
- All 14 named string enums now have discovery checks and public codec
  fixtures. DetailEnum and FunctionCallItemStatus have no reachable
  manifest binding. The value checks use ImageDetail and ItemStatus,
  respectively. This is separate from route reachability.
- Thirteen of 15 acknowledged skips have directional evidence. The
  remaining ItemField union and WebSocketResponseCreateEvent composition
  need dispatch and transport review. A passing literal check cannot
  establish that disallowed WebSocket fields are removed.

Reproduce with the shared toolkit from the repository root. Full verification
exits 1 for the compatibility finding. Changed scope passes with no changed
schemas. Keep the two scopes separate.

```sh
pkg=packages/open_responses
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir "$pkg/.agents/skills/openapi-open-responses/config" --spec-name main --scope all --checks all --format json
dart test --reporter=failures-only "$pkg/test/unit/"
```
