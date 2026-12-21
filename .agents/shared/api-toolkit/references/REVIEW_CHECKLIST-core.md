# Core Review Checklist

Follow the [shared SDK alignment workflow](sdk-alignment.md). For a full upgrade check off each milestone.

- [ ] Baseline, cutoff, pinned sources, disagreements and prior gaps recorded.
- [ ] Inventory and linked tickets cover the public contract and acceptance criteria.
- [ ] Historical regressions and related client behavior checked with local fixtures.
- [ ] Documentation, migration examples, links and example index verified.
- [ ] Every PR uses `$create-pr`. Independent review and required CI cleared the same SHA before any authorized merge.
- [ ] Promoted sources and inventory reconciled against merged code. Integrated results and outstanding blockers recorded.

## Verification

Prepare the frozen candidate with the package skill. Before promotion run
the package checks and save the normalized review. At promotion and again
on integrated main, run both commands from the repository root for each
configured spec. Set `config_dir` and `spec_name` from the package skill and
`baseline_sha` to the full main commit frozen at the start of the round.
Confirm that commit contains the old canonical file. For a first snapshot
without a predecessor, record that limitation and audit the full surface.

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir "${config_dir:?}" --spec-name "${spec_name:?}" --checks all --scope all
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir "${config_dir:?}" --spec-name "${spec_name:?}" --checks all --scope changed --git-ref "${baseline_sha:?}"
```

- [ ] Save both reports even if one fails. Changed scope prefers the scratch
  candidate when present. Ensure it matches the promoted file or use a clean
  output directory. Without an explicit baseline the promoted file may be
  compared with itself.
- [ ] Match the changed selection to the expected normalized delta and explain
  differences from the raw inventory. Investigate unexpected empty selections.
- [ ] Classify new and changed diagnostics. Investigate disappearing findings
  when coverage, mappings or exclusions change. Cite evidence for verifier
  limitations. Never suppress checks, exclude types or expose public symbols
  solely to make verification pass.
- [ ] Complete the [integrated matrix](sdk-alignment.md#5-promote-and-reconcile)
  for supported targets, minimum SDK, siblings, offline examples and package dry run.

Before each PR and on integrated main, run the applicable checks below from
the package directory. Only run local tests. Live tests need explicit authorization.

```bash
dart format --output=none --set-exit-if-changed .
dart fix --dry-run
dart analyze --fatal-infos .
dart test --reporter=failures-only test/unit/
```

## Implementation Review

Apply rules to the relevant contract and platform. Helper names and lifecycle patterns are examples. Document equivalent package conventions or shared codecs and test the observable behavior. Use this checklist during code review and before finalizing changes. For detailed code examples and rationale behind each item, see [implementation-patterns-core.md](implementation-patterns-core.md).

### Model Classes
- [ ] **`==`/`hashCode` contract**: Every `@immutable` class that overrides `==` must compare the same fields used in `hashCode`. Never do runtimeType-only `==` with field-based `hashCode`. Never pair content-based `==` helpers (`listsEqual`/`mapsEqual`) with identity-based `hashCode` (`list.hashCode`/`map.hashCode`) — both sides must use content-based helpers.
- [ ] **Full-field `==`/`hashCode` on existing models**: Before adding a field to a model whose `==`/`hashCode` already omits some existing scalar fields, fix the whole contract — include every user-visible field, not just the one you're adding. Partial equality (e.g., a request model comparing only `model`/`prompt` while ignoring `temperature`/`maxTokens`/`stop`) makes differently-configured instances compare equal and breaks set/map/memoization use. Match the full-equality pattern of sibling request models in the package, and update `hashCode` in lockstep with `==`.
- [ ] **Collection equality**: For list/map fields, use content-based equality helpers — never bare `list.hashCode` or `map.hashCode` (identity-based). Use **shallow** helpers (`mapsEqual`/`mapHash`, `listsEqual`/`listHash`) when values are primitives or already-equatable objects. Use **deep** helpers (`mapsDeepEqual`/`mapDeepHashCode`, `listOfMapsDeepEqual`/`listOfMapsHashCode`) when values may contain nested maps/lists — e.g., `Map<String, dynamic>` storing arbitrary JSON, `rawJson` on unknown-variant fallbacks, or `List<Map>` where maps can be nested. Most packages provide these in `models/common/equality_helpers.dart`. For unknown-variant fallbacks reuse these shared deep helpers — never roll a bespoke per-class shallow comparator (`_mapsEqual`/`_jsonsEqual` + `Object.hashAllUnordered(json.entries)`), which compares nested payloads by identity and diverges from sibling `Unknown*` types.
- [ ] **New field discipline**: When adding a field to a model, update all four: `==`, `hashCode`, `toString`, `copyWith`.
- [ ] **`toString` of nullable collections**: Don't summarize nullable list/map fields with `${list?.length} items` — when the field is `null` that renders the literal `"null items"`. Print `null` when the field is absent and `${list.length} items` only when present (a small `_summarize` helper keeps this consistent). See [implementation-patterns-core.md](implementation-patterns-core.md#tostring-convention).
- [ ] **`copyWith` nullable-clear semantics**: Nullable `copyWith` params using `param ?? this.param` cannot clear a set value back to `null`. When the package provides an `unsetCopyWithValue` sentinel (typically in `models/common/copy_with_sentinel.dart`), use `Object? param = unsetCopyWithValue` so callers can distinguish "not provided" from "explicitly null". See [implementation-patterns-core.md](implementation-patterns-core.md#copywith-nullable-clear-semantics).
- [ ] **Non-nullable spec fields reject explicit null**: If the OpenAPI spec marks a field non-nullable, reject explicit `null` reliably — prefer a non-nullable Dart parameter type where possible, or an explicit runtime check that throws `ArgumentError`/`StateError` (a bare `assert` is stripped in release/AOT builds and won't enforce at runtime; keep it only as a debug-time supplement). Document the real "clear a key" mechanism (e.g., empty-string sentinel) in the dartdoc so callers don't pass `null` and get rejected server-side.
- [ ] **Tri-state for nullable "disable" fields**: When a spec field is *optional and nullable* and the API uses explicit JSON `null` to turn a previously-set feature off (e.g., `anyOf: {object, null}` in a `session.update`-style payload), plain optional-omit serialization can't express it — omitting the key means "no change". Model a third state (e.g., an additive `clearX` flag) so callers can emit `"x": null` deliberately, and have `fromJson` distinguish "key absent" from "key present with null" via `containsKey`. See [implementation-patterns-core.md](implementation-patterns-core.md#tri-state-nullable-serialization).
- [ ] **Bidirectional field coverage**: When adding a request field that instructs the API to return extra structured data (e.g., `documentAnnotationFormat` → response `documentAnnotation`), add the matching response field. Missing response fields silently drop API payload data.
- [ ] **Nested equality completeness**: When asserting `==` on a container type in round-trip tests, the nested element type's `==`/`hashCode` must include all user-visible fields — shallow comparison (e.g., `data.length`) silently passes tests even when serialization of nested fields regresses. Upgrade the nested `==`/`hashCode` rather than weakening the assertion.
- [ ] **Nullable field serialization**: Optional-nullable fields use `if (field != null) 'key': field` (scalars) or `if (field != null) 'key': field!.toJson()` (nested models) to omit nulls. Required-nullable fields always emit the key. Distinguish required vs optional from the OpenAPI spec — see [implementation-patterns-core.md](implementation-patterns-core.md#nullable-field-serialization) for the full decision table.
- [ ] **Model-variant nullability**: Support fields absent in older models and partial stream events where allowed. Use distinct types or nullable fields as appropriate. Validate complete messages separately.
- [ ] **Spec type fidelity**: Verify field types match the OpenAPI spec exactly — array fields use `List<T>`, string parameters use `String` even for numeric-looking values. Never model a spec `type: array` field as a single object; check the spec for `items` to determine the list element type.
- [ ] **Open object handling**: Schemas with `additionalProperties: true` must have an overflow field (e.g., `Map<String, dynamic>? extra`) that preserves and round-trips unknown keys via `fromJson`/`toJson`. The toolkit verifier flags missing overflow fields as errors (blocking).
- [ ] **Constant/closed-value spec fields**: When the spec marks a field as a required `const` (`type: "remote"`, `ranking_config: "rank_service"`) or a closed single-member enum (`["disabled"]`), don't model it as a freely-settable field. Make a fixed discriminator a constant getter (remove it from the constructor and `copyWith`) that always serializes the constant, and have `fromJson` throw (`FormatException`/`ArgumentError`) on any other value — invalid configs become unrepresentable. For const-*default* fields that may legitimately appear in input (e.g. a `developer`-only `role`), stay lenient on omission but validate when present and reject mismatches rather than silently re-normalizing on output. Const discriminators are excluded from manifest verification (like the URL-path `model`). See [implementation-patterns-core.md](implementation-patterns-core.md#constant-and-closed-value-spec-fields).

### Sealed Classes
- [ ] **Doc comment subtypes**: Sealed class doc comments must enumerate all subtypes. Update the parent's doc comment when adding a variant.
- [ ] **Unknown fallback variant**: For extensible inbound unions preserve unknown variants and raw JSON. Keep closed writable unions strict. Document and test whether an inbound variant is legal to replay.
- [ ] **Unknown-fallback divider placement**: In sealed-class files that use section dividers, keep the "Unknown fallback" divider immediately above the `Unknown*` class. When adding new concrete variants, place them under their own header above that divider — don't leave the Unknown-fallback label orphaned in front of concrete variants.
- [ ] **Const factory constructors**: Sealed union types should use `const factory` redirecting constructors, not static methods, so consumers can use `const` contexts. Be consistent across all sealed unions.
- [ ] **Enum forward compatibility**: Handle unknown inbound values on extensible enums without silently substituting meaningful values. Preserve raw values where replay requires it. Reject unsupported values in closed writable contracts.
- [ ] **Enum `fromString` force-unwrap**: Never use `!` on the result of an enum `fromString()` documented to return `null` for unrecognized values. Throw `FormatException('Unknown <EnumName>: "$value"')` on null instead — a bare `Null check operator used on a null value` gives no context for diagnosing forward-compatibility failures.
- [ ] **Enum unknown doc accuracy**: If an enum `fromJson` maps unrecognized values to a static `unknown` constant (losing the raw string), the doc comment must not claim "preserves the raw value." Either update the doc to match the implementation, or store the raw string so the claim is true.

### API Design
- [ ] **Name conflicts**: Avoid class names that conflict with Flutter/`dart:ui` types (`Image`, `Text`, `Color`, `Container`). Prefer domain-prefixed names. When renaming, add `@Deprecated` typedef for the old name.
- [ ] **Convenience factory defaults**: Factories that set default values (e.g., `role: 'user'`) must document those defaults and not be used in contexts where the defaults are invalid (e.g., system instructions where roles are forbidden).
- [ ] **Factory parameter optionality**: Convenience factory required/optional parameters should match the spec's field requiredness — don't make optional spec fields required in factories.
- [ ] **Resource parameter types**: Verify resource parameters use types from the correct API surface (e.g., Responses API resources should use Responses API types, not Chat Completions types).
- [ ] **Duplicate-argument consistency**: When a method accepts the same logical value in two places (e.g., a `model` argument *and* a `config.model` field), validate they agree and throw `ArgumentError` on mismatch — otherwise the SDK can act on one value while sending the other (open a socket for one model, `session.update` for another).
- [ ] **Const preservation**: When modifying constructors or factories, verify `const` is preserved if the target constructor supports it. String interpolation with constructor parameters is valid in `const` initializer lists.
- [ ] **Barrel file exports**: All public types referenced by exported API fields (sealed hierarchies, enums, error types, retry-status hierarchies) must themselves be exported via the package's barrel file. Hidden types make fields unusable downstream — verify by consuming the package externally, not just by `dart analyze` within the package.
- [ ] **Wired parameters**: Every parameter a resource method accepts (`abortTrigger`, `streamClientFactory`, etc.) must flow through to the HTTP layer. Accepted-but-unused parameters are undetectable bugs. For streaming resources, follow the established pattern: forward `super.streamClientFactory`, route through `StreamingResource.sendStream` so `abortTrigger` and SSE headers are handled uniformly. When a new request field is added to one create variant, plumb it through *all* parallel variants (`create()`, `createWithAgent()`, `createStream()`) — a streaming variant silently missing the field can't use the feature even though the spec supports it.
- [ ] **Factory tear-off compatibility**: Adding a named parameter to a `factory` constructor changes its function type and breaks consumers using it as a tear-off. For public sealed-variant factories, prefer a differently-named factory (or an optional-positional parameter) unless the change is intentionally breaking.
- [ ] **Deprecated vs new-field precedence**: When a spec deprecates flat fields in favor of a new config object but the Dart model still serializes both, document which wins server-side (typically the new field) in the class-level dartdoc so callers can reason about mixed configurations.
- [ ] **Re-export moved types from sublibraries**: When you move a public type to a new file, any sublibrary that still exposes APIs typed with it (a field or parameter of that type) must re-export the new file (`export '../path/moved.dart';`) so direct sublibrary importers keep their import surface. The package barrel covers barrel importers; sublibrary importers don't get it automatically. Dart de-duplicates the re-exported symbol since it's the same declaration.
- [ ] **Binary download headers**: GET endpoints that return binary (`application/zip`, octet-stream) must override `accept` (`*/*` or the spec's media type) and drop the default JSON `content-type`, matching the established download convention (e.g. `FilesResource.download`). Key these lowercase (`accept`/`content-type`) — the snippet mutates the request's existing default header map, whose `content-type` is stored lowercase. See [implementation-patterns-core.md](implementation-patterns-core.md#binary-download-endpoints).
- [ ] **Forced/opt-in header wins merge order**: A header the resource documents as "always" set (e.g. an `Api-Revision` opt-in) must win the merge — spread caller `additionalHeaders` first, then apply the forced header (`{...?additionalHeaders, 'Api-Revision': _apiRevision}`) — or callers can silently override it, contradicting the doc. See [implementation-patterns-core.md](implementation-patterns-core.md#header-merge-precedence).

### fromJson / toJson
- [ ] **Discriminator validation**: Sealed subtype `fromJson` must validate the discriminator field matches the expected value.
- [ ] **Constructor validation parity**: Validation constraints in constructors (asserts, mutual exclusivity) must also be enforced in `fromJson`.
- [ ] **Required fields fail fast**: For complete payloads reject missing required keys and null for non-nullable fields. Accept explicit null on required nullable fields. Document and test any historical decoding exceptions or partial event shapes separately.
- [ ] **readOnly fields are response-only**: Fields the spec marks `readOnly: true` (output-only) must never be serialized in request params or bodies — drop them from create/update params and `*Params.toJson()`, and don't expose a setter parameter for them. Use the writable sibling instead (e.g. an `environment` ref rather than `environment_id`). Keep parsing them on the response model. Sending a readOnly field is out-of-spec and redundant.
- [ ] **Enum wire-value fidelity**: Enum variant wire strings must match the spec's enum members verbatim — don't substitute a conventional spelling (e.g. `url` when the spec's `delivery` enum is `["inline", "uri"]`). A wrong wire value serializes invalid requests *and* fails to parse legitimate responses.
- [ ] **No explicit null for object-or-omitted fields**: When a spec field is an object that is *optional but not* `nullable` (object-or-omitted), `toJson` must omit it when absent — never emit `"key": null`. The API rejects an explicit null (4xx); "clear" is expressed another way (e.g. empty arrays inside the object). Update any test that asserted the key serializes as `null`.
- [ ] **Unknown variant toJson fidelity**: Unknown/fallback sealed variants storing `rawJson` must spread `rawJson` first, then overwrite with typed fields, so `toJson()` preserves both unknown keys and `copyWith`-updated fields. Ignoring `rawJson` drops unknown keys; letting `rawJson` overwrite typed fields silently loses `copyWith` changes.
- [ ] **JSON encoding**: Always use `jsonEncode()` for serialization — never `.toString()` on maps/objects.
- [ ] **Parameter placement**: Query parameters per spec → URL query string; body parameters per spec → request body. Don't mix them.
- [ ] **Endpoint URL path**: Resource methods that construct URLs manually (especially upload endpoints bypassing `requestBuilder.buildUrl`) must match the OpenAPI spec path exactly — including action suffixes (e.g., `:uploadToFileSearchStore`, not `:upload`). The toolkit `verify --checks implementation` flags missing action suffixes.

### Documentation
- [ ] **Method/path name accuracy**: After renaming or removing methods, files, or config paths, search all docs, error messages, and examples for references to the old names/paths and update them. Removing a method in a breaking change is especially error-prone — class-level dartdoc examples, "Platform Notes" blocks, exception messages, and example files all tend to keep pointing at the deleted API.
- [ ] **Capability claims**: Doc comments must not claim capabilities that aren't implemented or hardcode server-side defaults.
- [ ] **Doc nullability accuracy**: Doc comments on nullable fields (`String?`, `int?`, etc.) must accurately reflect the type — say "May be `null` when ..." rather than promising a synthetic value like "empty string when the value is missing." Doc/type mismatches mislead callers into wrong defensive-coding patterns. If you want a non-nullable contract, change the type and normalize in `fromJson`; otherwise update the doc to acknowledge `null`.
- [ ] **Field list freshness**: Update doc comments enumerating fields (factory methods, copy methods, sealed summaries) after adding/renaming fields.
- [ ] **Stale defaults/thresholds**: After changing default values, thresholds, or behavior, search for all doc comments and README references to the old values and update them (e.g., "25% jitter" → "10% jitter").
- [ ] **README version placeholders**: Installation snippets must use the actual package version from `pubspec.yaml` — never `^x.y.z` or other non-functional placeholders.
- [ ] **Example compile validity**: Verify README/doc code examples compile AND are semantically correct — method names, property names, and parameter names must match the actual Dart API (e.g., `embeddings.create()` not `embeddings.generate()`, `input` not `inputs`). Watch for `const` expressions on classes whose constructors are not const — including factory constructors and generative constructors whose initializer list calls non-const operations like `Map.unmodifiable()` or `List.unmodifiable()`. The full example file may already omit `const` correctly while the README snippet drifts.
- [ ] **Example runtime validity**: Examples must use request shapes and input values the API actually accepts, not merely well-typed ones — a snippet can compile yet fail at runtime because the endpoint rejects that combination (e.g., `validateCredential` on a static-bearer credential the server only accepts for MCP-OAuth; a transcription session sent with a top-level `model`). Mirror the request shape used by the corresponding integration test.
- [ ] **Migration guide accuracy**: Migration guide snippets must be self-consistent (matching version numbers, correct method names, valid imports) and compile correctly as shown.
- [ ] **Dartdoc symbol link scope**: Dartdoc `[Symbol]` links only resolve when the symbol is importable in the current library. For cross-layer references (models → resources, where importing would create an unwanted dependency), use backticks or plain text instead of square-bracket links.
- [ ] **Base64 decoding in examples**: Doc-comment and README examples referencing base64 string fields (`b64Json`, `data`) must decode with `base64Decode()` before treating the value as bytes. A variable named `bytes` assigned directly from a base64 string is almost always wrong and won't work if users copy the snippet.
- [ ] **Field-semantics doc fidelity**: Doc comments describing *when* a field is present, what `null` means, or what a string value denotes must match the spec description (verify against the spec text — and the server behavior when the spec is ambiguous) — don't infer. Recurring misses: claiming `null` means "no data" when it means "diagnosis pending"; saying a field is "only present while streaming" when it's also on the non-streaming response; describing a free-form string reference as strictly an "id" when the spec/code-samples also allow a literal (e.g. `"remote"`).
- [ ] **README ToC order**: When reordering README body sections (Features → Why choose → Quickstart per the canonical template), reorder the Table of Contents to match — the ToC is easy to miss when a body section moves and silently diverges from the documented structure.

### Testing
- [ ] **Sealed/enum coverage**: New sealed classes need tests for all variants, `fromJson`/`toJson` round-trip, error cases, equality/hashCode.
- [ ] **Fixture freshness**: When changing a JSON key, update all test fixtures and add assertions for the renamed field.
- [ ] **Async assertions**: Use `await expectLater(asyncFn(), throwsA(...))` for async throws — not `expect`.
- [ ] **Field assertions**: When adding a field to a model, add unit tests covering all four model contracts: (1) `fromJson`/`toJson` round-trip including the new field, (2) optional-omit behavior when the field is absent from JSON, (3) `copyWith` exposes and updates it (with null-clear coverage for nullable fields), (4) `toString` includes the field. Round-tripping JSON alone leaves typos in `copyWith`/`toString` undetected.
- [ ] **Test placement**: Tests with local `HttpServer`/`MockClient` belong in `test/unit/`, not `test/integration/`.
- [ ] **httpClient lifecycle spy**: Tests verifying "does not close custom httpClient" must inject a spy/fake that tracks `close()` calls and asserts it was not invoked.
- [ ] **Empty env var guards**: Integration test API key guards must treat empty env vars as missing — use `env['KEY']?.isNotEmpty == true`, not `containsKey('KEY')`.
- [ ] **Integration-test resource cleanup**: Tests that create live resources (sessions, files, stores) must guarantee teardown even on assertion failure. Hoist the handle outside `try` (`Session? session;`), assign it after creation, and delete it in a `finally` block guarded by a null check — cleanup placed inside `try` leaks the resource in the live environment whenever an earlier assertion throws.
- [ ] **Resource method coverage**: Every new resource method (CRUD operation, streaming endpoint) must have a unit test verifying the request path, HTTP method, required headers, and response parsing. When the resource gates on a beta/feature header (e.g., `anthropic-beta`), every endpoint test in the resource must assert that header — not just the first one — since a missing header silently degrades to a different API surface.
- [ ] **No orphaned computations**: Every computed value in a test (exit codes, parsed fields, error results) must be asserted. Unasserted values silently hide regressions.
- [ ] **No top-level test initializers**: Test resources (sample directories, fixture files, shared configs) must be resolved inside `main()`/`setUpAll()`, not as top-level initializers — top-level resolution runs at import/test-discovery time and can break unrelated test files when the directory is unexpected.
- [ ] **Multipart field value scoping**: Multipart-body assertions must scope values to their field name — bare `contains('\r\nhigh\r\n')` can accidentally match an unrelated field's value. Use a helper that matches `name="{field}"\r\n\r\n{value}\r\n` end-to-end.
- [ ] **Multipart header case**: `http.MultipartRequest.finalize()` stores the boundary header under the lowercase key `content-type`. Tests asserting the multipart Content-Type must use the lowercase key (or a case-insensitive lookup) — `headers['Content-Type']` will silently return `null`.
- [ ] **Fixture completeness**: Include all required fields in complete success fixtures. Label deliberately partial, historical and invalid payloads and assert the expected differences.
- [ ] **Regression-test every changed parsing path**: When a change tolerates missing/renamed fields across several event or model types, add a regression test for *each* changed path, not a representative subset — untested paths can silently regress back to throwing (e.g. cover `annotation_index` and `summary_index`, not just `output_index`/`content_index`).
- [ ] **Fixtures must model the claimed condition**: A test fixture must actually instantiate the scenario its name/docstring claims. A "required + nullable field" fixture needs both `required this.x` *and* `X? x` with `toJson` always emitting the key — a helper that makes the field optional and omits it when null tests a different shape and gives false confidence.

### Streaming / SSE
- [ ] **Streaming examples**: Ensure streaming examples process events before closing — no `listen()` + immediate `close()`.
- [ ] **SSE parser boundaries**: Blank lines must unconditionally reset ALL event state (type, data buffer, metadata). Multi-`data:` lines for the same event must be joined with `\n` per the SSE spec. `data: [DONE]` must flush any buffered event and terminate.
- [ ] **SSE error events**: Preserve dispatch information and raw error data through package event transformations.
- [ ] **Error consistency**: Streaming and non-streaming paths must map the same HTTP status codes to the same exception types.
- [ ] **Closed-client guard**: Prevent new subscriptions or transport work after close. Test the documented error and timing, including lazy streams.
- [ ] **Eager `ensureNotClosed` for `async*`**: `async*` method bodies are lazy — nothing runs until the stream is listened to, so an `ensureNotClosed()` call inside an `async*` body fails late. For synchronous rejection, one option is this pattern: the public method is a non-`async*` wrapper that calls the guard synchronously, then returns a private `async*` helper stream. See [implementation-patterns-core.md](implementation-patterns-core.md#eager-ensurenotclosed-wrapping-for-async).
- [ ] **Non-streaming methods reject `stream=true`**: When a request body supports a `stream` flag, the non-streaming resource methods (`generate()`, `edit()`, `create()`) must throw `ArgumentError` on `request.stream == true`, pointing at the streaming variant. Otherwise SSE responses silently fail opaque JSON parsing.
- [ ] **Stream connection lifecycle**: For connection wrappers that buffer events before the first listener attaches behind a `StreamController`: make the done/close handler idempotent (`if (_closed) return;`), guard every `add`/`addError`/drain path against a closed controller (a late listener can trigger a drain after the socket already closed → `StateError`), and bound the pre-listener buffer (cap with a drop policy) so a listener that attaches late or never can't grow it without limit. Apply the same fix to every parallel connection class (e.g., translation/transcription variants). See [implementation-patterns-core.md](implementation-patterns-core.md#stream-connection-lifecycle).
- [ ] **Teardown in `finally` when close may throw**: When a cleanup path calls a `close()` that can throw something other than the expected "already closed" signal (e.g. `_socket.close()` raising `ArgumentError` for an invalid close code, or a `WebSocketException`), move the controller/stream teardown into a `finally` block so cleanup always runs and listeners aren't left hanging. Swallow the idempotent-close signal (e.g. `WebSocketConnectionClosed`); let unexpected errors propagate to the caller *after* cleanup. See [implementation-patterns-core.md](implementation-patterns-core.md#stream-connection-lifecycle).

### Cross-Cutting
- [ ] **Cross-package patterns**: When fixing a bug, `grep -r '<pattern>' packages/` for the same issue in sibling packages that share API types.
- [ ] **Binary data**: Assert exact encoded bytes and media types against documented fixtures. Run live integration tests only with explicit authorization.

### Cleanup
- [ ] **Dead code**: Run `dart analyze --fatal-infos` after refactoring to catch unused imports, variables, and classes.
- [ ] **Shared helpers**: After implementing the same logic in multiple resource classes (error mapping, header building, stream parsing), extract to a shared helper/mixin to prevent divergence.
- [ ] **Hardcoded versions**: User-Agent headers and pubspec descriptions must not hardcode specific model/API versions that will become stale — use a centralized version constant or generic descriptions.
- [ ] **Manifest coverage for new Dart models**: When introducing a new Dart model class for a spec schema, add a matching `manifest.json` entry (`kind: object` / `sealed_parent` / `sealed_variant` as appropriate). Missing entries let future regeneration emit duplicate/conflicting types and hide coverage regressions from the verifier.
- [ ] **`ignore_for_file` placement**: `// ignore_for_file:` directives must sit at the top of the file. For a localized suppression (e.g. asserting a deprecated constant in a test), prefer a line-level `// ignore: <rule>` on the specific lines — a mid-body `ignore_for_file` is easy to miss and may not be honored by all tooling.
- [ ] **spec_metadata `version_history` accuracy**: Each `version_history` entry's `fetched_at` records when *that entry's* `source_url` spec was fetched (the prior `last_fetched`), not the new fetch time — keep the audit trail consistent when archiving a replaced spec.

### Security
- [ ] **Credential redaction**: Redact credential-bearing query parameters (`key`, `access_token`, `api_key`) before logging URLs. Also redact authentication tokens in `toString()` output — never expose full credentials via logging or exceptions.
- [ ] **Opaque payload redaction**: Redact opaque/encrypted payload fields (e.g., `encryptedContent` on Anthropic compaction blocks, server-provided signatures) in `toString()` as `[N chars]`, matching the existing `RedactedThinkingBlock` / `AdvisorRedactedResult` pattern. These fields can leak via logs or exceptions and are often large enough to bloat output. See [implementation-patterns-core.md](implementation-patterns-core.md#opaque-payload-redaction).
