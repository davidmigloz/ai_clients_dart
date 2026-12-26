# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages.

### Package-Specific Checks

- [ ] When public APIs or documented behavior change, update affected consumer skills and references in `skills/` in the same PR. Check model compatibility, retries and stream behavior.
- [ ] **Built-in tool routing**: New built-in tools are added to `_isBuiltInType` in `tool_definition.dart` (prefix check), `BuiltInTool.fromJson` dispatch, and have a convenience factory on `BuiltInTool`.
- [ ] **Wire behavior**: Import the public library and check the exact method, path, query, headers and body for every gated endpoint. Derive required, alternative and opt-in beta selectors from the pinned SDKs and HTTP guides. Assert composition with caller flags and absence on GA paths where appropriate. Cover current and legacy versions, provider routing and rejected requests before dispatch.
- [ ] **Failure and streaming paths**: Cover partial SSE chunks, unknown events, errors, early cancellation, pagination termination and malformed responses as applicable. Include a negative fixture that would fail if the behavior regressed.
- [ ] **Nested fields**: Exercise JSON decoding through public dispatch as well as typed constructors. Compare nested tool results, citations, cache controls and transformations across create, response wrappers, streaming, token counting and batches, including beta variants where supported.
- [ ] **Input block pairing**: New response content blocks have a matching `*InputBlock` in `input_content_block.dart` for multi-turn round-tripping. Check `additionalProperties` in the request schema — exclude fields not in the spec.
- [ ] **Enum round-trip fidelity**: Forward-compatible enums that appear in round-trippable content store the raw wire string and derive the typed enum via a getter, so unknown values serialize back unchanged.
- [ ] **Raw JSON fields**: Unknown/fallback types storing `Map<String, dynamic> raw` use `mapsDeepEqual`/`mapDeepHashCode` (not shallow `mapsEqual`/`mapHash`).
- [ ] Compare pinned Rust types and serializers with TypeScript and the documented HTTP contract. Check prior bugs against `openai_dart`.
- [ ] Verify all recorded archive digests and canonical `pinned_hash`, Python adapter revision and previous spec metadata.
