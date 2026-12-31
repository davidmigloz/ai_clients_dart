# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages.

## Ollama Checks

- [ ] When public APIs or documented behavior change, update affected consumer skills and references in `skills/` in the same PR. Check model compatibility, retries and stream behavior.
- Compare public native fields against the matching stable Go types and documented hosted APIs; record source SHAs when OpenAPI's version is unchanged.
- Verify new model fields through constructor, JSON, copyWith clearing, equality/hash, and toString; ensure existing constructors and experimental/legacy compatibility fields remain available.
- Cover cached token counts in chat/generate responses and both final stream events, including old responses that omit the field.
- Preserve arbitrary thinking strings and show-model boolean/string values/defaults. Keep enum factories compatible.
- Verify assistant content/thinking/tool-call replay plus tool names, IDs, and function indices.
- Exercise blob uploads with non-UTF8 bytes through bearer authentication, request-ID cloning, and retry paths. Check empty 200/201 bodies, HEAD 404, other errors, and configured proxy subpaths/query parameters.
- Verify hosted web routing with explicit cloud configuration and bearer auth, omitted result limits, empty results, response equality, and service failures.
- Cover every System One question/answer variant, content shapes, limits, insertion order, local/cloud and image/audio documentation, probability semantics, and non-streaming behavior.
- Analyze runnable examples and maintained README snippets; check factory invocations and nullable collection access. Do not run live examples or integration tests without explicit user authorization.

## Intentional Verification Warnings

- `CreateRequest.license` retains its existing `Object?` string/list union for source compatibility; replacing it is outside this API refresh.
- System One question `criteria` intentionally has different types and nullability: required ordered choice map, optional Noul criteria object, and required score list. Consistency warnings reflect the wire contract, not model drift.
- `ModelThinking.defaultValue` maps to the reserved JSON key `default`; unit tests cover the property excluded from name-based toolkit verification.
- `CreateRequest.capabilities` is stable in v0.40.26 and must remain implemented; do not restore the former deferred exclusion.

## Audio, reporting, and manifest checks

- Check audio against stable server handlers as well as documentation: binary
  WAV/PCM fidelity, multipart field scoping, JSON/text/verbose JSON, SSE boundaries,
  Unicode chunk splitting, done-event teardown, cancellation, auth, retries, and
  nested compatibility error envelopes.
- Cover current/legacy/unknown balance variants, UTC usage periods, omitted query
  selectors, and local signed-in account versus direct-cloud authentication.
- Preserve runner selectors through streaming request copies; round-trip voices,
  template source and manifest metadata. Separate all-manifest response parsing
  and retain copy warning status strings.
- Check equality/hash contracts for model lists, progress totals/completed values,
  and push/pull request options.

- Check that create waits for the final success through EOF even after a nested pull succeeds. Require the transcript done event. Exercise slow cleanup after definitive completion.
- Preserve explicit null criteria, scalar state, mixed score legends and insertion order across System One encoders.
- Check empty POST identity and sign-in hint handling with local account selection. Verify timeout and cancellation at credentials, headers and body.

## Evidence beyond schema selection

- [ ] Apply the [account matrix and reference mapping](package-guide.md) and
  [cross-consumer fixtures](implementation-patterns.md#cross-consumer-fixtures).
  Revisit #437 cancellation, #311 thinking/blob/web and the v5 migrations.
  Compare OpenAI multipart, binary and SSE handling for audio independently
  from native NDJSON progress.
- [ ] Inspect directional `field_evidence` and unsupported properties. Mutate emitted keys
  for runner, draft_num_predict and voice in isolation. Require public wire
  fixtures and write diagnostics to catch each mutation.
- [ ] Reconcile ModelOptions and inline SystemOneConfidence and
  SystemOneProbabilities skips. Exercise integer and fractional JSON, ordered
  maps, ties and scoring. Check the systemone resource alias, Thinking.default
  exclusion, enum and duration spelling and UTC offsets by symbol.
- [ ] Compile offline examples or use injected mocks. Check
  `embeddings.create`, `usage.totals` and balance and usage coverage in the
  shared account example. Localhost inference also needs authorization.
