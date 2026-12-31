# Open Responses exception review, December 31, 2026 UTC

[Issue #916](https://github.com/davidmigloz/ai_clients_dart/issues/916)
continues the [December 30 verification](../api-alignment-2026-12-30/verification.md)
from d94d5cbef733fe537b7acc8dfb93984b31b09e59. The canonical 2.3.0
specification, public comparison snapshot and reference pins are unchanged.
All 15 skips remain visible. Thirteen have directional checks and the
[public contract suite](../../test/unit/models/response_contracts_test.dart)
exercises the remaining two.

## ItemField

[Issue #918](https://github.com/davidmigloz/ai_clients_dart/issues/918)
covers the nested unions. All five item types already had dispatch labels.
The new tests round-trip all five through OutputItem, all nine message
parts and all eight reasoning summary parts. Both content part and reasoning
summary part events exercise those eight alternatives for added and done.
The response parser preserves plain text and input image URLs set to null.
MessageOutputItem.text includes echoed input text. ResponseResource.outputText
includes plain and output text and leaves out input text.

Compared with 0.7.0, ContentPartAddedEvent.part and ContentPartDoneEvent.part
now expose MessageContentPart. Narrow the field before using an OutputContent
API. Inspect ReasoningSummaryContent.part for typed content. Its text getter
is empty for images, files and refusals. ReasoningItemParam allows only
summary_text in requests. Passing other response parts into ReasoningInputItem
throws FormatException on serialization. See [streaming](../../README.md#how-do-i-stream-events).
Plan a pre-1.0 minor version for this source change.

## WebSocketResponseCreateEvent

The inherited HTTP body has three explicitly disallowed fields. The fixture
checks background, stream and stream_options before projection, then verifies
that the WebSocket event contains only the discriminator and permitted
request fields. The wrapper already strips these fields. This is projection
coverage, independent of any provider transport.

## Residual diagnostics

Full verification still exits 1 for nullable ErrorPayload.type. The prior
disposition of 20 hints and three sibling warnings still applies. No schema
changed. The source and reference audits retain 51 and four warnings.
Run both the contract suite and the request compatibility tests offline.
No live provider compliance run was performed.

## Strict follow-up in [#920](https://github.com/davidmigloz/ai_clients_dart/issues/920)

Starting at ae5f166f0db94634f344ab8c69d0cc472649a8d0 with the same
2.3.0 specification, the only error was ErrorPayload.type. The schema
requires a non-null string. Compatible providers send null. Omission
defaults to error while preserving absence on the wire. The
[nullable error fixture](../../test/unit/models/nullable_error_test.dart)
and [schema fixture](../../test/unit/models/schema_values_test.dart) cover
these differences. No change to the client or canonical contract is needed.
The exact field now appears in reviewed_diagnostics. Changes to its
schema, source, test evidence or diagnostic invalidate the review.
Full verification has zero blocking errors, 20 hints and three sibling
warnings. Use the [shared commands](../../../openai_dart/specs/api-alignment-2026-12-31/strict.md#reproduction)
with open_responses and its openapi-open-responses config.

## Warning and hint follow-up

[Issue #922](https://github.com/davidmigloz/ai_clients_dart/issues/922)
continues from 82098231d4859737592f87bd994c01026d896851. The
[December 30 dispositions](../api-alignment-2026-12-30/verification.md#full-verifier-disposition)
still describe the 20 hints and three sibling warnings. Two more summary
warnings reflect intentionally redacted file and video fields. All 25
are reviewed in the [manifest](../../.agents/skills/openapi-open-responses/config/manifest.json).
The nullable provider error field remains separately reviewed. The
reference and schema audits retain four and 51 warnings. The compliance
template blob at upstream file revision fa436fe4073e4a2385534bda975d87b7a5e2b711
matches the earlier comparison (117080c7ff67a2d6453dee3c01d5feadee3b2600).

The [provider fixtures](../../test/unit/models/provider_fields_test.dart)
distinguish open status strings from closed optional function statuses
and assistant phases. Compare raw provider values, including through
streamed responses, and preserve them when copying other fields. Accept
ID-only item references. Check allowed tools at request submission because
the response shape has different constraints. Compare nested tool schemas
by JSON value. Keep the existing stronger required model and input
parameters and the default empty log probabilities. See the [migration guide](../../MIGRATION.md)
and [combined verification notes](../../../openai_dart/specs/api-alignment-2026-12-31/advisories.md).

## Schema and reference follow-up

[Issue #925](https://github.com/davidmigloz/ai_clients_dart/issues/925)
keeps the previous Python revision in the effective config. Out of 104
reachable schemas, the standalone check originally reported 22 unmatched
names, 27 tag-only differences and two other property lists. Explicit
aliases resolve shared classes, including the FunctionCallOutput envelope
and its separate value union. Fixed tag detection and aliases remove 45
warnings. The six [reviewed rows](../../.agents/skills/openapi-open-responses/config/audit_reviews.json)
cover two nested message discriminators, a nullable reference tag, two maps
and optional null-only reasoning content. Explicit WebSocket models have
separate fixtures. Four Python warnings expand to seven method and 342
type comparisons. The SDK includes provider-specific operations beyond
POST /responses and POST /responses/compact. Its type names do not define
the Open Responses contract.

The [offline regression suite](../../test/unit/models/audit_contracts_test.dart)
covers redacted response schemas, nullable function and reasoning fields,
sparse images, metadata limits and typed request replay. See the
[combined review and commands](../../../openai_dart/specs/api-alignment-2026-12-31/source-audits.md).
