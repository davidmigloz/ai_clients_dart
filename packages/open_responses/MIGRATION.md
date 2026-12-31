# Migration Guide

This guide covers breaking changes between major versions of `open_responses`.

For the complete list of changes, see [CHANGELOG.md](CHANGELOG.md).

---

## Migrating from v0.7.x to v0.8.0

Stream events can contain more than output text. Check the part type before you display a message or replay a reasoning summary.

### 1) Check schemas and function names before reuse

- Check `JsonSchemaFormat.hasSchema` before using a response format for
  another request. If the service returns null, the getter returns an empty map. The client serializes it as null. Supply a real schema before submitting.
  A returned function choice without a name has `hasName == false`.
- Requests validate tool and schema names, call IDs, metadata limits and
  assistant content. Use output text or refusal for assistant input.
  Replay omits output log probabilities. Returned functions and reasoning
  serialize their required nullable fields.
- Input images may omit the source. Editing another field preserves
  the difference between absent and null URLs. Regenerate affected mocks.

### 2) Read provider statuses and validate request options

Use `statusValue` for the original status string on a response or input
message. A future status still maps to the typed unknown fallback. Values
with different raw statuses now compare unequal. Nested function and
structured output schemas compare by JSON content. Regenerate mocks for
the affected models.

The client rejects empty allowed-tool lists, lists longer than 128, and
fallback values for include, truncation, verbosity and reasoning settings.
Choose a supported value or omit the option. Optional unknown assistant
phases, image detail and function statuses are omitted from input.
Item references with an ID alone now serialize with an explicit type.

```dart
// Before
final String status = response.status.toJson();

// After
final String status = response.statusValue;
```

### 3) Handle input parts and reasoning summaries

`ContentPartAddedEvent` and `ContentPartDoneEvent` can carry plain text and
input parts. Use the common interface and narrow to the type you need.

```dart
// Before
OutputContent readPart(ContentPartAddedEvent event) => event.part;

// After
MessageContentPart readPart(ContentPartAddedEvent event) => event.part;

String? readOutput(ContentPartDoneEvent event) => switch (event.part) {
  OutputTextContent(:final text) || TextContent(:final text) => text,
  _ => null,
};
```

A returned reasoning summary can contain files, images or refusals.
Inspect each part before replay. If any part is unsuitable, keep the
original item for display and decide how to continue the turn.

```dart
// Before
ReasoningInputItem replay(ReasoningItem item) =>
    ReasoningInputItem(summary: item.summary);

// After
ReasoningInputItem? replay(ReasoningItem item) {
  if (item.summary.any((s) => s.part is! SummaryTextContent)) return null;
  return ReasoningInputItem(summary: item.summary);
}
```

Regenerate mocks that implement `ReasoningSummaryContent`. Input video remains
valid in messages and is excluded from content part events.

### 4) Set the timeout for requests and streams

Each HTTP attempt now has its own timeout, including the time to read the response body. For streams, each nonempty chunk resets the idle timer. Increase `OpenResponsesConfig.timeout` if the server needs more time to send the first chunk.

---

## Migrating from v0.6.x to v0.7.0

v0.7.0 preserves nullable provider error types and the distinction between omitted
and explicit null error fields. Code that expects `ErrorPayload.type` to be a
nonnullable string or mutates parsed/copied header maps needs updating.

### 1) Handle nullable error types

`ErrorPayload.type` is now `String?` so an OpenAI-compatible provider's explicit
null is retained instead of becoming `'error'`. Check for null or provide a local
display fallback. This provider tolerance does not change OpenResponses' canonical
streaming contract, which still requires a string type.

```dart
// Before
final String type = error.type;

// After (error is ErrorPayload)
final String? type = error.type;
final label = type ?? 'Type not recorded';
```

### 2) Preserve or omit nullable fields explicitly

A missing type retains the legacy `'error'` read default, with
`hasType == false`; serialization no longer invents the key. A supplied string or
explicit null has `hasType == true` and round-trips with its original value.
Parsed explicit null `code` and `param` values also survive round trips, tracked
by `hasCode` and `hasParam`.

```dart
final absent = ErrorPayload.fromJson({'message': 'Failed'});
assert(absent.type == 'error' && !absent.hasType);
assert(!absent.toJson().containsKey('type'));

final explicitNull = ErrorPayload.fromJson({
  'type': null,
  'message': 'Failed',
});
assert(explicitNull.type == null && explicitNull.hasType);
assert(explicitNull.toJson().containsKey('type'));
```

Copies can explicitly clear nullable values. Also clear the corresponding
presence flag to omit the key; the same pattern applies to `code`/`hasCode` and
`param`/`hasParam`.

```dart
final cleared = error.copyWith(type: null);
final omitted = error.copyWith(type: null, hasType: false);
```

### 3) Copy headers before editing them

Parsed/copied header maps are immutable snapshots. Const constructor calls remain
available; their caller-supplied maps retain the existing ownership contract.
Create a mutable copy when changing headers and pass it through `copyWith`:

```dart
// Before (error is ErrorPayload)
error.headers?['retry-after'] = '2';

// After
final headers = <String, String>{...?error.headers};
headers['retry-after'] = '2';
final updated = error.copyWith(headers: headers);
```

When parsing JSON, omit `headers` if unavailable; a supplied value must be a map
of strings, so `"headers": null` is rejected.

The OpenAI-specific hosted-tool usage and cache lifetimes are not added to the
OpenResponses wire contract.

---

<a id="upcoming-annotation-event-nullability-correction"></a>

## Migrating from v0.5.x to v0.6.0

v0.6.0 corrects the required nullable annotation field on streaming events.
The minimum Dart SDK remains 3.12; HTTP/streaming entry points and existing
provider defaults for omitted index fields remain available.

### 1) Handle nullable annotations

`OutputTextAnnotationAddedEvent.annotation` is now `Annotation?`, matching the
published required nullable wire member. Check for null before using it. The
constructor still requires an explicit `annotation`, and `toJson()` always emits
the key. Parsing a missing key or a malformed supplied object fails contextually.
Existing provider defaults for omitted sequence/index fields remain compatible.
`copyWith(annotation: null)` clears the value while retaining the nullable key.

```dart
// Before
final annotationJson = event.annotation.toJson();

// After
final annotationJson = event.annotation?.toJson();
```

### 2) Update your dependency

```yaml
dependencies:
  open_responses: ^0.6.0
```

Run `dart pub get` and your analyzer/tests after updating. Flutter applications
should use `flutter pub get` and their normal Flutter validation workflow.

---

## Migrating from v0.4.x to v0.5.0

v0.5.0 raises the minimum Dart SDK from 3.9 to 3.12. Applications and packages using Dart 3.9–3.11 must upgrade their toolchain before adopting this release.

### 1) Upgrade the Dart or Flutter SDK

Use Dart 3.12 or later. For Flutter projects, use a Flutter SDK that bundles Dart 3.12 or later; check the bundled version with `flutter --version`.

### 2) Update your pubspec

Before:

```yaml
environment:
  sdk: ">=3.9.0 <4.0.0"

dependencies:
  open_responses: ^0.4.3
```

After:

```yaml
environment:
  sdk: ">=3.12.0 <4.0.0"

dependencies:
  open_responses: ^0.5.0
```

Run `dart pub get` and your tests after updating. Flutter projects should use `flutter pub get` and `flutter test`.

---

## Migrating from v0.3.x to v0.4.0

v0.4.0 retypes `MessageOutputItem.content` from `List<OutputContent>` to `List<MessageContentPart>`, a new marker interface implemented by both `InputContent` and `OutputContent`. The change exists so that echoed-back user messages in stored or compacted response history (which carry `input_*` content parts per the spec) parse correctly. Type guards on leaf classes still narrow correctly; only intermediate list type declarations need updating.

### 1) `MessageOutputItem.content` Type Changed

```dart
// Before (v0.3.x)
final List<OutputContent> parts = item.content;
for (final c in parts) {
  if (c is OutputTextContent) print(c.text);
}

// After (v0.4.0) — declare List<MessageContentPart> (or use whereType)
final List<MessageContentPart> parts = item.content;
for (final c in parts.whereType<OutputTextContent>()) {
  print(c.text);
}
```

Direct type checks on leaf classes (`item.content.whereType<OutputTextContent>()`, `content[0] is RefusalContent`) continue to work unchanged.

---

## Migrating from v0.2.x to v0.3.0

v0.3.0 changes `InputFileContent.data()` to require a `mediaType` parameter for proper data URL construction.

### 1) `InputFileContent.data()` / `InputContent.fileData()` Signature Change

These factories now require a `mediaType` parameter and automatically construct the data URL format expected by the API.

```dart
// Before (v0.2.x)
InputFileContent.data(data: base64String)

// After (v0.3.0)
InputFileContent.data(data: base64String, mediaType: 'application/pdf')
```

---

## Migrating from v0.1.x to v0.2.0

v0.2.0 replaces the `ServiceTier` enum with an extensible class to align with the provider-agnostic OpenResponses specification.

### 1) `ServiceTier` Enum → Extensible Class

`ServiceTier` is now a class instead of an enum. This preserves provider-specific tier values on round-trip serialization instead of mapping unknown values to a lossy `unknown` fallback.

```dart
// Before (v0.1.x)
switch (tier) {
  case ServiceTier.auto: ...
  case ServiceTier.unknown: ...  // lossy — original value was lost
}

// After (v0.2.0)
if (tier == ServiceTier.auto) { ... }
// or switch with wildcard:
switch (tier) {
  case ServiceTier.auto: ...
  case _: print(tier.value); // preserves original string
}
```

Key changes:
- `ServiceTier.unknown` removed — unknown values are represented by their actual string
- `ServiceTier.values` no longer exists (enum-only API)
- `switch` on `ServiceTier` is no longer exhaustive — requires a wildcard `_` case
