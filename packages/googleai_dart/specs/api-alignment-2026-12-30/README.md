# Gemini discovery reconciliation, 2026-12-30 UTC

This completes the authenticated comparison deferred by [#796](https://github.com/davidmigloz/ai_clients_dart/issues/796).
Use the [December 25 inventory and scope decisions](../api-alignment-2026-12-25/README.md)
and [delivery record](../api-alignment-2026-12-25/delivery.md) at their original revision.
The refresh baseline is `2af049a09bf67044d1d8f9a412b4ed5cfda915ab`.
The [metadata](../spec_metadata.json) preserves the prior beta revision
20261126, both previous normalized digests and the earlier SDK pins.

## Sources and scope

Captured the two Developer API discovery documents once with header authentication.
Both report revision 20261229. The metadata records each URL, UTC timestamp,
raw SHA-256 and normalized SHA-256. Normalization uses the toolkit JSON writer
with sorted keys, two-space indentation and a final newline. The public
Interactions document and local Live schema still match their pinned content.
The latest releases of [Python](https://github.com/googleapis/python-genai/tree/fbf8b6b61fd370863164474307e48c71bcbc0962/google/genai)
and [TypeScript](https://github.com/googleapis/js-genai/tree/07312814319c71ab8cdafabbd571242c280c2b04/src)
remain v3.12.0. Retain the December converter and manual route review.
Check the [GenerateContent reference](https://aistudio.google.com/api-reference/generate-content)
and [API versions](https://aistudio.google.com/api-reference/api-versions)
separately from model availability.

- Beta has 94 operations and 284 schemas. No method, path or operation ID
  changed. The [parsed delta](delta.json) contains 51 pointers including
  33 new schemas. Added subtrees count once.
- Stable has 48 operations and 167 schemas. The previous stable bytes were
  unavailable. Compare routes against the [November inventory](../api-alignment-2026-11-28/core.json)
  and inspect the new stable document directly. The stable digest changed.
  A field-by-field historical stable diff cannot be reconstructed from a digest.
- After normalizing the version prefix, 45 method/path pairs overlap.
  The 49 beta-only pairs do not imply stable availability. The three
  stable-only operations remain GET `/v1/operations`, DELETE
  `/v1/operations/{operationsId}` and POST
  `/v1/tunedModels/{tunedModel}/operations/{operation}:cancel`.
  All three allow UNIMPLEMENTED and lack corresponding released SDK entry
  points for those routes. Keep them outside the supported surface.
  No changes to model, media, token or tuning paths justify enabling
  retired methods or extending Developer routes to Vertex.

## Wire decisions

- Both versions list cache control mode OFF, AUTO processing on Part and
  FunctionResponsePart, and explicit JPEG. Only beta lists PNG, image
  task/background and Part image metadata. The normalized changed selection
  misses the inline PNG addition. The public GenerateContent enum now reads
  and writes IMAGE_PNG. Interactions continues to use image/png. See
  [model tests](../../test/unit/models/generation/response_format_test.dart),
  [unary, stream and stable requests](../../test/unit/resources/december_generation_test.dart)
  and [migration](../../MIGRATION.md). Adding an enum member can break v14
  exhaustive switches. Recommend 15.0.0.
- Retain the existing audio language, task, mask, AUTO and cache codecs.
  Keep separate manifest identities for the two request cache controls.
  Realtime input and Part share the media resolution codec. Description
  changes to padding, translation, resolution and video offsets require no
  new keys.
- Bidi schemas reuse the existing Live codecs. Empty activity markers,
  absent versus empty tools, top-level usage and voice activity travel
  with their envelopes. See [server fixtures](../../test/unit/models/live/messages/server_message_test.dart)
  and the [Live tests](../../test/unit/live/). Music entries describe
  the legacy gateway. Discovery does not reverse the [December retirement](https://aistudio.google.com/docs/deprecations).

## Verification

Run `python3 verify.py` here in a checkout with the baseline commit.
The script checks operation identities, pointers and [schema bindings](bindings.jsonl)
against the promoted files. To include raw hashes, stable checks and normalization,
pass the directory containing the original main.raw.json and stable.raw.json as
the sole argument. Never commit credentials or request headers.

Use the [paired workflow](../../.agents/google-alignment.md) with the baseline
above for changed scope. Review with candidate mappings selected 37 types
with zero missing mappings. Full/changed verification selected 103/37 main,
124/0 Interactions and 29/0 Live. All six had zero errors. Full warnings
remain 2/15/4 for Files methods, union fields and Live string diagnostics.
Changed checks had zero warnings. No new skips. Delegated extension mappings
check symbols. The wire fixtures supply behavioral evidence.

The stock schema audit with excluded rows hits [#883](https://github.com/davidmigloz/ai_clients_dart/issues/883).
In a disposable copy only, using an is_file guard yielded 206/250 main and
182/214 Interactions matches. Reference extraction omits grouped SDK methods.
Treat these as partial diagnostics alongside the direct comparisons.
Ordinary verification and shared tests use the stock toolkit.
No hosted model calls or integration tests.
