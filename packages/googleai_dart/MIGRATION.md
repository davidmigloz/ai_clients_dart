# Migration Guide

This guide covers breaking changes between major versions of `googleai_dart`.

For the complete list of changes, see [CHANGELOG.md](CHANGELOG.md).

---

## Migrating from v14.x to v15.0.0

Update exhaustive switches for new schema types, image formats and interaction steps. Move Duplex calls to the Live Interactions API.

### 1) Schema and model calls

`SchemaType` now includes JSON null. Add a branch to exhaustive switches.
Distinguish JSON null from an unknown type.

```dart
// Before
bool isUnknown(SchemaType type) => type == SchemaType.unspecified;

// After
String describeType(SchemaType type) => switch (type) {
  SchemaType.nullType => 'JSON null',
  SchemaType.unspecified => 'unspecified',
  _ => type.name,
};
```

Projectless Cloud configuration continues to work for supported Interactions
calls. Use a scoped client for model requests. The client now rejects an
incomplete model route before sending it. Add `computeTokens` to implementations of `ModelsResource`. Overrides of extended `copyWith` methods need
the new optional named parameters.

Generic operation GETs now honor the configured API version, including
`client.getOperation`. Pass the full name returned by the service. For
Vertex Veo predictions keep using `models.fetchPredictOperation`.

### 2) GenerateContent image format

Add `ImageResponseFormatMimeType.imagePng` to exhaustive switches. A stored
`IMAGE_PNG` now decodes to that value instead of `unspecified`. Use it on
supported Developer v1beta models. Interactions uses a separate enum and
the MIME string `image/png`.

### 3) Live context updates

On supported Developer v1beta sessions, `sendContextUpdate()` now sends
a frame. Callers that caught `UnsupportedError` to detect the backend
should check the client configuration instead. Constrained connections
use v1beta even when the configured REST version is v1. Omitted tools stay
in place and an empty tool list clears them.

### 4) Interaction steps and image formats

Add `SystemInputStep` and `ImageAnnotationDelta` to exhaustive switches
on `InteractionStep` and `StepDeltaData`. Older versions decoded these as
unknown variants. Keep the unknown branches for future variants.

```dart
// Before
bool isSystem(InteractionStep step) => step.type == 'system_input';

// After
bool isSystem(InteractionStep step) => step is SystemInputStep;
```

Handle `InteractionImageResponseFormatSize.size8k` and
`InteractionImageResponseFormatMimeType.imagePng`. For transparent images
omit the MIME type or request PNG. Implementations of `InteractionsResource`
must accept the optional `cacheControl` parameter on `create` and `createStream`.

### 5) Managed agents

Implementations of `AgentsResource` must expose `templates`, implement
`update` and accept the optional `template` filter on `list`. On Developer
v1beta, pass `environment` when creating an agent. Read the provisioned
`environmentId` from the response. Pin template versions explicitly
when agents must keep using the same configuration.

### 6) Live sessions

For Duplex, replace `client.createLiveClient().connect(model: 'gemini-live-duplex-1')`
with `client.interactions.live` on Developer v1beta. Use a scoped token in
browsers. Classes implementing `InteractionsResource` must expose the `live`
getter. Existing BidiGenerateContent sessions keep their own auth and setup.

`AudioTranscriptionConfig.disabled().copyWith(enabled: null)` still preserves
false. Pass `enabled: true` to re-enable explicitly or call `resetEnabled()`
to restore the default and omit the persisted flag.

Google set December 15, 2026 as the shutdown date for Lyria RealTime. Remove hosted calls
to `createLiveMusicClient()`. The deprecated API accepts a custom gateway
for existing implementations. There is no automatic conversion to Lyria 4.

### 7) Set the timeout for requests and streams

Each HTTP attempt now has its own timeout, including the time to read the response body. For streams, each nonempty chunk resets the idle timer. Increase `GoogleAIConfig.timeout` if the server needs more time to send the first chunk.

---

## Migrating from v13.x to v14.0.0

Handle new cases in exhaustive switches and check nullable file timestamps.
If you maintain a gateway or match raw requests in tests, review the wire
changes for the APIs you use.

### 1) Interactions

#### Adopting the stable Interactions API

Set `interactionsApiVersion: ApiVersion.v1` to use stable model interactions.
Without that override, Interactions uses `apiVersion`. The Gemini Developer
API default is `v1beta`.
[Gemini API version matrix](https://aistudio.google.com/api-reference/api-versions)

This client uses the default beta endpoint.

```dart
final client = GoogleAIClient.fromEnvironment();
```

This client uses the stable endpoint for model interactions.

```dart
final client = GoogleAIClient.fromEnvironment(
  interactionsApiVersion: ApiVersion.v1,
);
```

For structured output on `v1`, supply an `InteractionResponseFormatConfig`.
`responseMimeType` and `responseModalities` are legacy beta fields. Use
`ApiVersion.v1beta` for managed agents and other beta-only capabilities.
[Interactions reference](https://aistudio.google.com/api-reference/interactions-api?api-version=v1)

If your gateway or fixture matches stable Interactions requests, update its
SSE handling. The `v1` client sends `Accept: text/event-stream`, with
`stream: true` in the create body or `stream=true` in the replay query.
The beta client still sends `Api-Revision: 2026-05-20` and `alt=sse` for
streaming. Omit the beta header and query parameter from stable request expectations.

`get(includeInput: false)` now sends `include_input=false` explicitly.
Omit `includeInput` to use the server default.

#### Updating Vertex AI Interactions

If your gateway matches the old Vertex AI Interactions route, remove
`publishers/google` from the path.

```text
13.1.0
/v1/projects/{project}/locations/{location}/publishers/google/interactions

14.0.0
/v1/projects/{project}/locations/{location}/interactions
```

Add `ServiceTier.deferred` to exhaustive switches over `ServiceTier`.
Use the Deferred tier with a nonstreaming model request on Vertex AI `v1`
in `global`. Set both `background: true` and `store: true`.
Poll a queued interaction until it starts before attaching an SSE stream.

```dart
// Before
switch (tier) {
  case ServiceTier.standard:
  case ServiceTier.unspecified:
    return 'standard';
  case ServiceTier.flex:
    return 'flex';
  case ServiceTier.priority:
    return 'priority';
}

// After
switch (tier) {
  case ServiceTier.standard:
  case ServiceTier.unspecified:
    return 'standard';
  case ServiceTier.flex:
    return 'flex';
  case ServiceTier.priority:
    return 'priority';
  case ServiceTier.deferred:
    return 'deferred';
}
```

#### Handling Interactions continuation status

Add `InteractionStatus.queued` and `InteractionStatus.requiresContinuation`
to exhaustive switches. Poll while an interaction is queued. When long decode
returns `requiresContinuation`, pass the interaction's `continuationToken`
to `create` or `createStream`.

For a stored interaction, set `previousInteractionId` to the ID that issued
the token and omit `input`. For a stateless interaction, keep `store: false`
and resend the original `input`.

```dart
// Before
bool shouldPoll(InteractionStatus status) => switch (status) {
  InteractionStatus.inProgress => true,
  InteractionStatus.requiresAction ||
  InteractionStatus.completed ||
  InteractionStatus.failed ||
  InteractionStatus.cancelled ||
  InteractionStatus.incomplete ||
  InteractionStatus.budgetExceeded => false,
};

// After
bool shouldPoll(InteractionStatus status) => switch (status) {
  InteractionStatus.queued || InteractionStatus.inProgress => true,
  InteractionStatus.requiresAction ||
  InteractionStatus.requiresContinuation ||
  InteractionStatus.completed ||
  InteractionStatus.failed ||
  InteractionStatus.cancelled ||
  InteractionStatus.incomplete ||
  InteractionStatus.budgetExceeded => false,
};
```

Use `resumeStream` with `lastEventId` to replay events from the same
interaction. Dart create calls submit one request by default.
Set `automaticContinuation: true` to follow foreground continuation tokens.
Google's Python and JavaScript SDKs enable automatic continuation by default.
[Interactions long-decode guide](https://aistudio.google.com/docs/long-decode)

#### Reading Interactions code execution and video tasks

Add `CodeExecutionLanguage.bash` to exhaustive language switches.

```dart
// Before
String languageName(CodeExecutionLanguage value) => switch (value) {
  CodeExecutionLanguage.python => 'Python',
};

// After
String languageName(CodeExecutionLanguage value) => switch (value) {
  CodeExecutionLanguage.python => 'Python',
  CodeExecutionLanguage.bash => 'Bash',
};
```

Update exhaustive video-task switches as well. Use the same handler for `edit` and `extend` if both accept an existing video.

```dart
// Before
bool modifiesInputVideo(InteractionVideoConfigTask value) => switch (value) {
  InteractionVideoConfigTask.textToVideo ||
  InteractionVideoConfigTask.imageToVideo ||
  InteractionVideoConfigTask.referenceToVideo => false,
  InteractionVideoConfigTask.edit => true,
};

// After
bool modifiesInputVideo(InteractionVideoConfigTask value) => switch (value) {
  InteractionVideoConfigTask.textToVideo ||
  InteractionVideoConfigTask.imageToVideo ||
  InteractionVideoConfigTask.referenceToVideo => false,
  InteractionVideoConfigTask.edit || InteractionVideoConfigTask.extend => true,
};
```

Existing code can still read `CodeExecutionResultStep.result` for a text result.

```dart
final text = step.result;
```

When the server returns structured output, read the content blocks first.

```dart
final content = step.resultContent;
if (content != null) {
  for (final part in content) {
    print(part.toJson());
  }
} else {
  print(step.result);
}
```

#### Handling Interactions speech annotations and media processing events

Update exhaustive switches on `Annotation`, `InteractionStep`, and
`StepDeltaData` to accept `SpeechAnnotation`, `ProcessingCallStep`,
`ProcessingResultStep`, `ProcessingCallDelta`, and `ProcessingResultDelta`.

Before, a media processing call's ID was available in the raw step.

```dart
final callId = step is UnknownStep ? step.toJson()['id'] as String? : null;
```

After, read the typed ID. Keep any opaque signature when replaying the step.

```dart
final callId = step is ProcessingCallStep ? step.id : null;
```

#### Handling tool retrieval variants

Add `ToolSearchTool` and `UnknownInteractionTool` to exhaustive switches
over `InteractionTool`. `UnknownInteractionTool` retains payloads with
unrecognized tool search execution modes. Add `ToolSearchCallStep` and
`ToolSearchResultStep` to switches over `InteractionStep`. Add
`ToolSearchCallDelta` and `ToolSearchResultDelta` to switches over
`StepDeltaData`.

#### Handling multimodal function results

Add cases for audio, document, video, deferred function definitions, and
unknown values to exhaustive switches over `FunctionResultSubcontent`.
`UnknownFunctionResultSubcontent` retains the original provider payload.

```dart
// Before
String kind(FunctionResultSubcontent item) => switch (item) {
  FunctionResultSubcontentText() => 'text',
  FunctionResultSubcontentImage() => 'image',
};

// After
String kind(FunctionResultSubcontent item) => switch (item) {
  FunctionResultSubcontentText() => 'text',
  FunctionResultSubcontentImage() => 'image',
  FunctionResultSubcontentAudio() => 'audio',
  FunctionResultSubcontentDocument() => 'document',
  FunctionResultSubcontentVideo() => 'video',
  FunctionResultSubcontentFunction() => 'function',
  UnknownFunctionResultSubcontent() => 'unknown',
};
```

#### Update exhaustive exception switches

Add cases for `InteractionContinuationInterruptedException` and
`GenieConnectionException` in exhaustive switches over `GoogleAIException`.
The continuation exception carries a token when a later request fails after
the server supplied a checkpoint. The Genie exception covers WebSocket
failures and WebRTC signaling errors, including non-success HTTP responses.

```dart
// Before
String describeFailure(GoogleAIException error) => switch (error) {
  ApiException() ||
  ValidationException() ||
  TimeoutException() ||
  AbortedException() ||
  StreamException() ||
  LiveSessionClosedException() ||
  LiveSessionSetupException() ||
  LiveSessionException() ||
  LiveSessionResumptionException() ||
  LiveConnectionException() => error.message,
};

// After
String describeFailure(GoogleAIException error) => switch (error) {
  InteractionContinuationInterruptedException(:final partialInteraction) =>
    partialInteraction?.outputText ?? 'Resume from the last checkpoint.',
  GenieConnectionException() ||
  ApiException() ||
  ValidationException() ||
  TimeoutException() ||
  AbortedException() ||
  StreamException() ||
  LiveSessionClosedException() ||
  LiveSessionSetupException() ||
  LiveSessionException() ||
  LiveSessionResumptionException() ||
  LiveConnectionException() => error.message,
};
```

### 2) GenerateContent and Files

#### Update exhaustive enum switches

Add `ThinkingLevel.xhigh` where you handle every thinking level. Add
`FinishReason.continuation`, `FinishReason.pupLimitedDisabled` (Gemini
Developer API), and `FinishReason.modelArmor` (Gemini Enterprise Agent
Platform) where you handle every finish reason. Applications that build URL
versions with an exhaustive switch can use `ApiVersion.value` to include the
new Vertex AI version `v1beta1`.

```dart
// Before
String versionPath(ApiVersion version) => switch (version) {
  ApiVersion.v1 => 'v1',
  ApiVersion.v1beta => 'v1beta',
};

// After
String versionPath(ApiVersion version) => version.value;
```

Vertex AI callers can explicitly select `ApiVersion.v1beta1` for long decode.
The `GoogleAIConfig.vertexAI` default remains `ApiVersion.v1`.

#### GenerateContent tool type

Add `ToolType.mediaProcessing` to exhaustive switches over `ToolType`.
The API returns it for the media processing tool.

```dart
// Before
ToolType.urlContext => handleUrlContext(),
ToolType.unspecified => handleUnknown(),

// After
ToolType.urlContext => handleUrlContext(),
ToolType.mediaProcessing => handleMediaProcessing(),
ToolType.unspecified => handleUnknown(),
```

#### GenerateContent media metadata

Parsed `Part` values now expose `mediaProcessing`, `audioMetadata`,
`documentMetadata`, and `spreadsheetMetadata` as typed properties. Read those
properties if you previously looked them up in `additionalProperties`.

```dart
// Before
final metadata = part.additionalProperties['documentMetadata']
    as Map<String, dynamic>?;
final page = metadata?['startPage'] as int?;

// After
final page = part.documentMetadata?.startPage;
```

For each request option, set either the typed field or its entry in
`additionalProperties`.

#### GenerateContent speech metadata and transcripts

Parsed parts now expose `speechMetadata` and `audioTranscription` as typed
properties. Use those properties to read values that previously appeared in
`additionalProperties`.

```dart
// Before
final transcript = part.additionalProperties['audioTranscription']
    as Map<String, dynamic>?;
final speaker = transcript?['speakerLabel'] as String?;

// After
final speaker = part.audioTranscription?.speakerLabel;
```

The client retains unfamiliar wire shapes for round trips. You can pass a
raw property in a request when the matching typed field is unset.

#### Optional Files timestamps

Gemini Files can return metadata without `createTime`, `updateTime`, or
`expirationTime`. Their Dart types are now nullable. Check each value before
using it.

```dart
// Before
print(file.expirationTime.toIso8601String());

// After
final expirationTime = file.expirationTime;
if (expirationTime != null) {
  print(expirationTime.toIso8601String());
}
```

#### Files download requests

If a gateway or fixture matches `files.download` requests, expect
`alt=media` on the `:download` route and `Accept: */*` in the headers.

```text
Before
GET /v1beta/files/{file}:download

After
GET /v1beta/files/{file}:download?alt=media
```

For browser clients, use an endpoint that serves the bytes directly.
Native clients can follow a signed redirect without forwarding API
credentials. [Gemini Developer Files API](https://aistudio.google.com/api-reference/files)

### 3) Live

#### Live WebSocket authentication and proxy routes

`connect(accessToken: token)` and `EphemeralTokenProvider(token)` select
`BidiGenerateContentConstrained` on Gemini Developer API `v1beta`. The explicit
`accessToken` takes precedence over the auth provider and configured URL
credentials. Browsers use the query placement for ephemeral tokens. A native
client can select `EphemeralTokenPlacement.header` to send `Authorization: Token`.
[Ephemeral token guide](https://aistudio.google.com/docs/ephemeral-tokens)

If you route Vertex AI Live through a gateway, update its WebSocket route from
`/ws/google.cloud.aiplatform.v1.PredictionService.BidiGenerateContent` to
`/ws/google.cloud.aiplatform.v1.LlmBidiService/BidiGenerateContent`. For the
beta service, substitute `v1beta1`. Read the project and location from the
fully qualified `setup.model` instead of expecting the client to append them
as query parameters. Vertex AI Live now honors `GoogleAIConfig.baseUrl`.
If your override previously handled only REST, route WebSocket upgrades
through that host and path too.

Vertex AI Live removes the API credential query keys `key`, `api_key`,
`api-key`, `x-goog-api-key`, and `access_token` from upgrades. Configure
bearer authentication or have your gateway supply OAuth.

For project-scoped Vertex AI, replace `ApiKeyProvider(key)` with an OAuth
`AuthProvider` that returns `BearerTokenCredentials`. If your gateway adds its
own authentication, pass `const NoAuthProvider()`:

```dart
// Before
final before = GoogleAIConfig.vertexAI(
  projectId: projectId,
  authProvider: ApiKeyProvider(key),
);

// After
final after = GoogleAIConfig.vertexAI(
  projectId: projectId,
  authProvider: BearerTokenProvider(accessToken),
);
```
[Vertex AI Live session guide](https://docs.cloud.google.com/gemini-enterprise-agent-platform/models/live-api/start-manage-session)

#### Live transcription and end-of-audio frames

Live setup frames use the presence of `inputAudioTranscription` or
`outputAudioTranscription` to request transcripts. The Dart constructors
`AudioTranscriptionConfig.enabled()` and `AudioTranscriptionConfig.disabled()`
continue to work. If you inspect raw setup frames in a gateway or test fixture,
update the expected JSON. In 13.1.0, the client sends this frame.

```json
{"setup":{"model":"models/gemini-3.8-live","inputAudioTranscription":{"enabled":true},"outputAudioTranscription":{"enabled":false}}}
```

In 14.0.0, the client omits disabled transcription.

```json
{"setup":{"model":"models/gemini-3.8-live","inputAudioTranscription":{}}}
```

[Live API setup reference](https://aistudio.google.com/api-reference/live#BidiGenerateContentSetup)

The `signalAudioStreamEnd()` helper sends
`{"realtimeInput":{"audioStreamEnd":true}}` in place of the earlier
`{"realtimeInput":{"audioStreamEnd":{}}}` frame. The manual VAD activity
start and end markers continue to use empty objects.
[Live realtime input reference](https://aistudio.google.com/api-reference/live#BidiGenerateContentRealtimeInput)

#### Handling Live resumption failures

`LiveClient.resume()` reports transport and setup failures as
`LiveSessionResumptionException`. Keep the supplied handle in caller state if
you use it for retries. The exception leaves its `handle` field unset.
The client sends the transparent setting on Vertex AI. On the Gemini Developer
API, it sends the handle without that setting.

#### Live voice activity detection enum values

If your gateway or fixture matches raw setup frames, update its expected
values under `realtimeInputConfig.automaticActivityDetection`. The client
still parses saved JSON that uses `HIGH` or `LOW`. Both `toJson()` and the
enum's `value` now use the API's prefixed values.

```json
{"startOfSpeechSensitivity":"HIGH","endOfSpeechSensitivity":"LOW"}
```

In 14.0.0, the client sends prefixed values.

```json
{"startOfSpeechSensitivity":"START_SENSITIVITY_HIGH","endOfSpeechSensitivity":"END_SENSITIVITY_LOW"}
```

Handle `unspecified` when switching exhaustively over `StartSensitivity`,
`EndSensitivity`, `ActivityHandling`, and `TurnCoverage`. Also handle
`TurnCoverage.turnIncludesAudioActivityAndAllVideo`.

```dart
// Before
String turnCoverageLabel(TurnCoverage coverage) => switch (coverage) {
  TurnCoverage.turnIncludesOnlyActivity => 'Detected activity',
  TurnCoverage.turnIncludesAllInput => 'All input',
};

// After
String turnCoverageLabel(TurnCoverage coverage) => switch (coverage) {
  TurnCoverage.turnIncludesOnlyActivity => 'Detected activity',
  TurnCoverage.turnIncludesAllInput => 'All input',
  TurnCoverage.unspecified => 'Model default',
  TurnCoverage.turnIncludesAudioActivityAndAllVideo => 'Audio activity and all video',
};
```

[Live realtime input configuration reference](https://aistudio.google.com/api-reference/live#RealtimeInputConfig)

#### Live context compression token counts

Gateway fixtures should expect decimal strings for the protobuf int64
thresholds. The Dart constructors continue to take integers, and saved JSON
with numeric thresholds remains readable.

```json
{"triggerTokens":10000,"slidingWindow":{"targetTokens":5000}}
```

In 14.0.0, the client sends strings.

```json
{"triggerTokens":"10000","slidingWindow":{"targetTokens":"5000"}}
```

[Live compression reference](https://aistudio.google.com/api-reference/live#ContextWindowCompressionConfig)

#### Live client-message switches

Add `BidiGenerateContentContextUpdate` to exhaustive switches over the
sealed `BidiGenerateContentClientMessage` hierarchy. A context update can
replace tools or system instructions on supported Vertex AI sessions.

On Gemini Developer API Live, per-input resolution uses a
`MediaResolution(level: ...)` object. The session default in
`LiveGenerationConfig.mediaResolution` takes a `MediaResolutionLevel` enum.
Vertex AI Live uses the session default for media resolution.

```dart
// Before
String messageKind(BidiGenerateContentClientMessage message) => switch (message) {
  BidiGenerateContentSetup() => 'setup',
  BidiGenerateContentClientContent() => 'content',
  BidiGenerateContentRealtimeInput() => 'realtime input',
  BidiGenerateContentToolResponse() => 'tool response',
  UnknownClientMessage() => 'unknown',
};

// After
String messageKind(BidiGenerateContentClientMessage message) => switch (message) {
  BidiGenerateContentSetup() => 'setup',
  BidiGenerateContentClientContent() => 'content',
  BidiGenerateContentRealtimeInput() => 'realtime input',
  BidiGenerateContentToolResponse() => 'tool response',
  BidiGenerateContentContextUpdate() => 'context update',
  UnknownClientMessage() => 'unknown',
};
```

[Vertex AI Live protocol reference](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/models/multimodal-live)

If you implement or mock `LiveSession`, make the `sendContent` parameter
`turns` optional and nullable. The client can now complete a turn without
sending content.

#### Handling the Live video response modality

`ResponseModality.video` maps to `VIDEO` for Vertex AI Live avatars. Add a
case if you exhaustively switch on `ResponseModality`.

```dart
// Before
String label(ResponseModality modality) => switch (modality) {
  ResponseModality.unspecified => 'Unspecified',
  ResponseModality.text => 'Text',
  ResponseModality.image => 'Image',
  ResponseModality.audio => 'Audio',
};

// After
String label(ResponseModality modality) => switch (modality) {
  ResponseModality.unspecified => 'Unspecified',
  ResponseModality.text => 'Text',
  ResponseModality.image => 'Image',
  ResponseModality.audio => 'Audio',
  ResponseModality.video => 'Video',
};
```

### 4) Managed agents and webhooks

Use `antigravity-preview-09-2026` in place of
`antigravity-preview-05-2026` and `deep-research-preview-04-2026` in place of
`deep-research-pro-preview-12-2025` for Gemini Developer API requests.
[Managed-agent deprecations](https://aistudio.google.com/docs/deprecations#managed-agents-deprecated-agents)

If your gateway rewrites webhook query parameters, update it to use the
snake-case names.

```text
Before
GET /v1beta/webhooks?pageSize=10&pageToken=next
PATCH /v1beta/webhooks/hook-id?updateMask=name

After
GET /v1beta/webhooks?page_size=10&page_token=next
PATCH /v1beta/webhooks/hook-id?update_mask=name
```

---

## Migrating from v12.x to v13.0.0

v13.0.0 raises the minimum Dart SDK from 3.9 to 3.12. Applications and packages using Dart 3.9–3.11 must upgrade their toolchain before adopting this release.

### 1) Upgrade the Dart or Flutter SDK

Use Dart 3.12 or later. For Flutter projects, use a Flutter SDK that bundles Dart 3.12 or later; check the bundled version with `flutter --version`.

### 2) Update your pubspec

Before:

```yaml
environment:
  sdk: ">=3.9.0 <4.0.0"

dependencies:
  googleai_dart: ^12.0.2
```

After:

```yaml
environment:
  sdk: ">=3.12.0 <4.0.0"

dependencies:
  googleai_dart: ^13.0.0
```

Run `dart pub get` and your tests after updating. Flutter projects should use `flutter pub get` and `flutter test`.

---

## Migrating from v11.x to v12.0.0

v12.0.0 reworks how `Part` represents Gemini content. The API models `thought`, `thoughtSignature`, `partMetadata`, `mediaResolution`, and `videoMetadata` as siblings of the data discriminator (`text`, `functionCall`, `inlineData`, and so on), but the previous Dart hierarchy attached only selected metadata to selected subclasses and modeled the rest as standalone parts — which lost valid combinations. Every typed part now accepts all of the common metadata, two new variants (`MetadataPart`, `UnknownPart`) join the sealed hierarchy, and unrecognized payloads are retained instead of throwing. Code that constructs typed parts and reads their data fields needs no changes; exhaustive `switch` statements over `Part` and code that catches `FormatException` from `Part.fromJson` do.

### 1) `MetadataPart` and `UnknownPart` are new `Part` subtypes

`Part` is sealed, so any exhaustive `switch` over it must now handle both new cases.

```dart
// Before
switch (part) {
  case TextPart(:final text):
  // ... the other typed variants
}

// After
switch (part) {
  case TextPart(:final text):
  // ... the other typed variants
  case MetadataPart():
    // Inspect thought, thoughtSignature, partMetadata, mediaResolution,
    // videoMetadata — no data field is present.
  case UnknownPart(:final rawJson):
    // A future or ambiguous API representation, retained verbatim.
}
```

### 2) `Part.fromJson` no longer throws on unknown parts

Unrecognized data keys, or several recognized data keys in one payload, previously threw a `FormatException`. They now decode to `UnknownPart`, which holds the untouched JSON so it can be replayed without loss.

```dart
// Before
try {
  final part = Part.fromJson(json);
  // ...
} on FormatException {
  // Unknown part discarded or handled out of band.
}

// After — no exception; the payload is preserved
final part = Part.fromJson(json);
if (part is UnknownPart) {
  // Echo part.toJson() back unchanged, or inspect part.rawJson.
}
```

### 3) Metadata-only payloads canonicalize to `MetadataPart`

JSON carrying only metadata no longer parses into `VideoMetadataPart`, `ThoughtPart`, `ThoughtSignaturePart`, or `PartMetadataPart`. Those four classes remain available but are deprecated; use `MetadataPart` instead.

```dart
// Before (deprecated)
const part = ThoughtSignaturePart([1, 2, 3]);

// After
const part = MetadataPart(thoughtSignature: [1, 2, 3]);
```

Metadata that accompanies data no longer needs a separate part at all — pass it to the typed constructor:

```dart
// Before — the signature had to travel as its own part
const parts = [
  FunctionCallPart(call),
  ThoughtSignaturePart([1, 2, 3]),
];

// After — one part carries both
const parts = [
  FunctionCallPart(call, thoughtSignature: [1, 2, 3]),
];
```

### 4) Unknown fields on recognized parts are retained

Non-reserved fields that this client does not yet model are kept in `Part.additionalProperties` and re-emitted by `toJson()`, rather than being dropped. `toJson()` rejects reserved `Part` keys placed in `additionalProperties`, so a typed data or metadata field can never be overwritten or emitted twice.

---

## Migrating from v10.x to v11.0.0

v11.0.0 syncs `googleai_dart` to the July 2026 Gemini main and interactions specs. The breaking changes are confined to the experimental Interactions API — chat/generation callers need no changes. Everything else (Environments API, Triggers API, Antigravity/CodeMender agent configs, ASR transcription with word-level annotations, and new `GenerationConfig` fields) is additive.

### 1) SSE event `metadata` removed; `StreamMetadata` renamed to `StepDeltaMetadata`

The spec dropped the `metadata` field from every streamed interaction event except `step.delta`, and renamed the schema to `StepDeltaMetadata` (same shape — `totalUsage`). The Dart `metadata` field is removed from `InteractionCreatedEvent`, `InteractionCompletedEvent`, `InteractionStatusUpdateEvent`, `StepStartEvent`, `StepStopEvent`, and `ErrorEvent`; `StepDeltaEvent.metadata` is now a `StepDeltaMetadata?`.

```dart
// Before — running usage read from any event's metadata
if (event is StepStopEvent) {
  final usage = event.metadata?.totalUsage;
}

// After — running usage is only on step.delta events (StepDeltaMetadata);
// final usage remains available on InteractionCompletedEvent.interaction.usage
if (event is StepDeltaEvent) {
  final usage = event.metadata?.totalUsage;
}
```

### 2) `cachedContent` removed from interactions

The Interactions API no longer supports `cached_content`; the field is removed from `Interaction`, `CreateModelInteractionParams`, and the `cachedContent` parameter of `InteractionsResource.create()` / `createStream()`.

### 3) `InteractionGenerationConfig.temperature` and `topP` removed

The Gemini API deprecated the sampling parameters `temperature`, `top_p`, and `top_k` (July 2026); the Interactions API spec no longer accepts them.

```dart
// Before
final config = InteractionGenerationConfig(temperature: 0.7, topP: 0.9);

// After — drop the sampling parameters
final config = InteractionGenerationConfig();
```

### 4) Unknown annotation types no longer throw

`Annotation.fromJson` previously threw `ArgumentError` on unrecognized `type` values; it now returns an `UnknownAnnotation` preserving the raw JSON, so new server-side annotation types (like this release's `word_info`) don't break streaming parsers.

---

## Migrating from v9.x to v10.0.0

v10.0.0 syncs `googleai_dart` to the June 2026 Gemini main and interactions specs. The only breaking change is the removal of two ineffective generation-config fields — everything else (safety settings, video generation, Computer Use safety policies, retrieval streaming deltas, and the expanded `HarmCategory` enum) is additive.

### 1) `InteractionGenerationConfig.frequencyPenalty` and `presencePenalty` removed

Both fields were dropped from the Interactions API spec and official SDKs — requests setting them were already ineffective, since the API no longer accepted `frequency_penalty` / `presence_penalty`.

```dart
// Before
final config = InteractionGenerationConfig(
  temperature: 0.7,
  frequencyPenalty: 0.5,
  presencePenalty: 0.5,
);

// After — drop the penalty parameters
final config = InteractionGenerationConfig(
  temperature: 0.7,
);
```

---

## Migrating from v8.x to v9.0.0

v9.0.0 syncs to the latest Gemini core and interactions specs (cross-checked against the official `googleapis/python-genai` SDK). The breaking changes are confined to ephemeral auth tokens and the experimental Interactions API — chat/generation callers need no changes. Everything else (translation config, computer-use safety policies, `FinishReason.ESCALATION`, Live `historyConfig`, interactions penalties and output accessors, and the base-URL normalization) is additive or bug-fixing.

### 1) Auth tokens: corrected endpoint and flat request body

Ephemeral auth token creation now calls `POST /v1beta/auth_tokens` with a flat `AuthToken` body (previously `authTokens:create` with a `{"authToken": {...}}` wrapper — which did not match the real API). The unused `CreateAuthTokenRequest` wrapper class is removed, and `AuthToken` gains a `fieldMask` field.

```dart
// Before — POST /{version}/authTokens:create, body: {"authToken": {...}}
// After  — POST /v1beta/auth_tokens, body is the flat AuthToken JSON
await client.authTokens.create(authToken: AuthToken(uses: 1));
```

The method signature is unchanged; only the wire format and endpoint changed. If you constructed `CreateAuthTokenRequest` directly, pass the inner `AuthToken` instead.

### 2) `Interaction.role` removed

The `role` field was dropped from the `Interaction` spec and is removed from the Dart model (constructor parameter, `fromJson`/`toJson`, `copyWith`). Roles remain available on the interaction's inputs/steps.

### 3) `StreamMetadata.usage` renamed to `totalUsage`

The streaming metadata usage field is renamed to match the spec's `total_usage` JSON key.

```dart
// Before
final usage = streamMetadata.usage;

// After
final usage = streamMetadata.totalUsage;
```

---

## Migrating from v7.x to v8.0.0

v8.0.0 syncs the **experimental Interactions API** to the latest Generative Language spec. The only breaking change is the removal of the `signature` field, which was dropped from the spec for the function- and MCP-call/result steps and their deltas. **If you don't read or set `signature` on these specific types, no changes are required** — and all other step/delta types that still declare `signature` are unchanged.

### 1) `signature` removed from function/MCP call & result steps and deltas

The `signature` field is removed (constructor parameter, `fromJson`/`toJson`, and `copyWith`) from these six types: `FunctionCallStep`, `FunctionResultStep`, `McpServerToolCallStep`, `McpServerToolResultStep`, `McpServerToolCallDelta`, and `McpServerToolResultDelta`. The other 23 delta/step types that still declare `signature` are unaffected.

```dart
// Before (v7.x)
final step = FunctionCallStep(id: 'c', name: 'fn', arguments: {}, signature: 'sig');
final sig = step.signature;

// After (v8.0.0) — `signature` no longer exists on these types
final step = FunctionCallStep(id: 'c', name: 'fn', arguments: {});
```

> **Note:** `ListAgents` pagination now sends snake_case wire keys (`page_size`/`page_token`) and `ListAgentsResponse` reads `next_page_token`. This is a wire-format fix only — the Dart `list(pageSize:, pageToken:)` parameters and the `nextPageToken` getter are unchanged, so it is **not** source-breaking.

---

## Migrating from v6.x to v7.0.0

v7.0.0 migrates the **experimental Interactions API** to its [May-2026 breaking-changes shape](https://ai.google.dev/gemini-api/docs/interactions-breaking-changes-may-2026): tool calls and results move out of `Content` into a new `InteractionStep` sealed family, the SSE event stream is restructured, and the interactions response-format types are renamed to free the bare names for the new main-spec `GenerationConfig.responseFormat`. **All breaking changes are confined to the Interactions API** — if you use only the core `generateContent`/embeddings/files surface, no changes are required.

### 1) `Interaction.outputs` → `Interaction.steps` (new `InteractionStep` family)

The tool-call/result `*Content` classes are removed and replaced by 17 `InteractionStep` variants (`ModelOutputStep`, `ThoughtStep`, `FunctionCallStep`, `FunctionResultStep`, …). The same rename applies to `CreateModelInteractionParams` and `CreateAgentInteractionParams`.

```dart
// Before (v6.x)
for (final c in interaction.outputs!) { ... }

// After (v7.0.0)
for (final step in interaction.steps!) { ... } // ModelOutputStep, ThoughtStep, FunctionCallStep, ...
```

Extension getters were renamed accordingly: `functionCallOutputs` / `thoughtOutputs` → `functionCallSteps` / `thoughtSteps`, etc.

### 2) Input restructured: `TurnsInput`/`Turn`/`TurnContent` removed

Conversation input now uses `InteractionInput.steps` with typed step classes instead of turns.

```dart
// Before (v6.x)
input: InteractionInput.turns([
  Turn(role: 'user', content: TurnTextContent('My name is Bob.')),
  Turn(role: 'model', content: TurnTextContent('Hi Bob!')),
])

// After (v7.0.0)
input: const InteractionInput.steps([
  UserInputStep(content: [TextContent(text: 'My name is Bob.')]),
  ModelOutputStep(content: [TextContent(text: 'Hi Bob!')]),
])
```

### 3) Stream events restructured

The SSE event family is renamed and re-typed:

- `InteractionStartEvent` → `InteractionCreatedEvent`
- `InteractionCompleteEvent` → `InteractionCompletedEvent`
- `Content{Start,Delta,Stop}Event` → `Step{Start,Delta,Stop}Event` (`StepStartEvent.step` is an `InteractionStep`)
- `ContentDeltaData` → `StepDeltaData`; the tool-delta variants are removed and replaced by a new `ArgumentsDelta`

Every sealed union in the streaming surface now has an unknown-fallback variant, so undocumented discriminators preserve raw JSON instead of throwing and killing the stream — add a wildcard / `Unknown*` branch to your `switch`es to stay forward-compatible.

### 4) Response-format family renamed (`Interaction*` prefix); `VideoResponseFormat` removed

The interactions response-format types are prefixed with `Interaction*` so the bare names are free for the new main-spec `GenerationConfig.responseFormat` types.

```dart
// Before (v6.x)
final fmt = ResponseFormat.fromJson(json);                       // interactions
const cfg = ResponseFormatConfig.single(TextResponseFormat(...));

// After (v7.0.0)
final fmt = InteractionResponseFormat.fromJson(json);
const cfg = InteractionResponseFormatConfig.single(
  InteractionTextResponseFormat(...),
);
```

Renamed: `ResponseFormat` → `InteractionResponseFormat`, `AudioResponseFormat` → `InteractionAudioResponseFormat`, `ImageResponseFormat` → `InteractionImageResponseFormat`, `TextResponseFormat` → `InteractionTextResponseFormat`, `ResponseFormatConfig` → `InteractionResponseFormatConfig`, `SingleResponseFormat` → `InteractionSingleResponseFormat`, `ResponseFormatList` → `InteractionResponseFormatList`, `UnknownResponseFormat` → `UnknownInteractionResponseFormat` (and their enums/helpers). `VideoResponseFormat` is **removed** (dropped from the spec); a `{"type":"video"}` payload now decodes to `UnknownInteractionResponseFormat`.

### 5) Field renames

```dart
// ArgumentsDelta: wire key partial_arguments → arguments
delta.partialArguments;  // before
delta.arguments;         // after

// AudioContent / AudioDelta: rate → sampleRate
audio.rate;       // before
audio.sampleRate; // after
```

`ToolResult.contentList` element type changes from `List<InteractionContent>` to `List<FunctionResultSubcontent>`.

---

## Migrating from v5.x to v6.0.0

v6.0.0 aligns with the latest interactions OpenAPI spec, which splits annotation events out of `TextDelta` into a dedicated delta variant. Callers that pattern-match on streaming interaction deltas must handle the new `TextAnnotationDelta` variant.

### 1) `TextDelta.annotations` Removed — New `TextAnnotationDelta` Variant

The `annotations` field on `TextDelta` has been removed. Annotation events now arrive as a separate `TextAnnotationDelta` variant of `InteractionDelta` (`type: "text_annotation"`), so text and citation updates can be streamed independently.

```dart
// Before (v5.x)
stream.listen((event) {
  if (event.delta is TextDelta) {
    final delta = event.delta as TextDelta;
    print('text: ${delta.text}');
    for (final ann in delta.annotations ?? []) {
      print('annotation: $ann');
    }
  }
});

// After (v6.0.0) — annotations arrive as their own delta events
stream.listen((event) {
  switch (event.delta) {
    case TextDelta(:final text):
      print('text: $text');
    case TextAnnotationDelta(:final annotation):
      print('annotation: $annotation');
    // ...other delta variants
  }
});
```

---

## Migrating from v4.x to v5.0.0

v5.0.0 enforces required fields across 15 interaction content types and replaces `String?` resolution fields with a type-safe enum.

### 1) Non-Nullable Required Fields in Content Types

21 fields across 15 content types that were previously nullable are now non-nullable with required constructor parameters. Code constructing these types must provide the required fields.

```dart
// Before (v4.x)
final content = TextContent(); // text was optional

// After (v5.0.0)
final content = TextContent(text: 'Hello'); // text is required
```

Affected types include `TextContent`, `FunctionCallContent`, `FunctionResultContent`, `ImageContent`, `VideoContent`, `GoogleSearchCallContent`, `GoogleSearchResultContent`, `GoogleMapsCallContent`, `GoogleMapsResultContent`, `FileSearchCallContent`, `FileSearchResultContent`, `CodeExecutionCallContent`, `CodeExecutionResultContent`, `McpServerToolCallContent`, `McpServerToolResultContent`, `UrlContextCallContent`, and `UrlContextResultContent`.

Note: `fromJson` factories default to empty values for streaming `content.start` events where the server sends incomplete payloads.

### 2) `resolution` Field Type Changed

The `resolution` field on `ImageContent`, `VideoContent`, `ImageDelta`, and `VideoDelta` changed from `String?` to `InteractionMediaResolution?`.

```dart
// Before (v4.x)
final image = ImageContent(image: data, resolution: 'high');

// After (v5.0.0)
final image = ImageContent(image: data, resolution: InteractionMediaResolution.high);
```

Available values: `InteractionMediaResolution.low`, `.medium`, `.high`, `.ultraHigh`.

---

## Migrating from v3.x to v4.0.0

v4.0.0 aligns with the latest Google AI spec, restructuring `Annotation` into a sealed class, strengthening weak types with proper Dart enums, and adding Google Maps support.

### 1) `Annotation` → Sealed Class with Subtypes

`Annotation` is now a sealed class with `UrlCitation`, `FileCitation`, and `PlaceCitation` subtypes. Code that constructs or pattern-matches on `Annotation` must switch to the new subtypes.

```dart
// Before (v3.x)
final annotation = Annotation(startIndex: 0, endIndex: 10, source: 'url');

// After (v4.0.0)
final annotation = UrlCitation(startIndex: 0, endIndex: 10, url: 'https://...');
// or FileCitation(...) or PlaceCitation(...)
```

### 2) `GoogleSearchResult` Field Changes

`GoogleSearchResult.url` and `GoogleSearchResult.title` have been removed. Use `searchSuggestions` instead.

```dart
// Before (v3.x)
final result = GoogleSearchResult(url: 'https://...', title: 'Title');

// After (v4.0.0)
final result = GoogleSearchResult(searchSuggestions: 'suggestion text');
```

### 3) `FileSearchResult` Simplified

`FileSearchResult` is now an empty class — all properties have been removed per the upstream spec.

### 4) Weak Types Replaced with Enums and Typed Classes

Several fields that previously used raw `String?`, `List<String>?`, or `Map<String, dynamic>?` are now proper Dart enums and typed classes:

| Class | Field | Before | After |
|-------|-------|--------|-------|
| `GenerationConfig` | `responseModalities` | `List<String>?` | `List<ResponseModality>?` |
| `GenerationConfig` | `speechConfig` | `Map<String, dynamic>?` | `SpeechConfig?` |
| `GenerationConfig` | `mediaResolution` | `String?` | `MediaResolutionLevel?` |
| `GenerateContentRequest` | `toolConfig` | `Map<String, dynamic>?` | `ToolConfig?` |
| `Tool` | `codeExecution` | `Map<String, dynamic>?` | `CodeExecution?` |
| `Tool` | `urlContext` | `Map<String, dynamic>?` | `UrlContext?` |
| `DynamicRetrievalConfig` | `mode` | `String?` | `DynamicRetrievalMode?` |
| `ComputerUse` | `environment` | `String?` | `ComputerUseEnvironment?` |
| `LiveGenerationConfig` | `responseModalities` | `List<String>?` | `List<ResponseModality>?` |

```dart
// Before (v3.x)
GenerationConfig(responseModalities: ['TEXT', 'IMAGE'])
Tool(urlContext: {})
Tool(codeExecution: {})

// After (v4.0.0)
GenerationConfig(responseModalities: [ResponseModality.text, ResponseModality.image])
Tool(urlContext: const UrlContext())
Tool(codeExecution: const CodeExecution())
```

### 5) `copyWith` Sentinel Pattern

`SpeechConfig`, `VoiceConfig`, `PrebuiltVoiceConfig`, and `SpeakerVoiceConfig` `copyWith` methods now use the `unsetCopyWithValue` sentinel pattern, allowing explicit null assignment. Parameters changed from typed nullable to `Object?`.

---

## Migrating from v2.x to v3.0.0

v3.0.0 introduces strongly-typed lists, updated Gemini 3.1 defaults, convenience helpers, and automatic batch model population.

### 1) `List<dynamic>` → Strongly-Typed Lists

All list fields that previously used `List<dynamic>` are now strongly typed. This is a **breaking change** if your code relied on the dynamic types.

**Affected fields include:**

| Class                | Field                   | Old Type        | New Type        |
| -------------------- | ----------------------- | --------------- | --------------- |
| `ContentEmbedding`   | `values`                | `List<dynamic>` | `List<double>`  |
| `ContentEmbedding`   | `shape`                 | `List<dynamic>` | `List<int>`     |
| `GroundingSupport`   | `groundingChunkIndices` | `List<dynamic>` | `List<int>`     |
| `GroundingSupport`   | `confidenceScores`      | `List<dynamic>` | `List<double>`  |
| `GenerationConfig`   | `stopSequences`         | `List<dynamic>` | `List<String>`  |
| `GenerationConfig`   | `responseModalities`    | `List<dynamic>` | `List<ResponseModality>` |
| `Schema`             | `enumValues`            | `List<dynamic>` | `List<String>`  |
| `Schema`             | `required`              | `List<dynamic>` | `List<String>`  |
| `GroundingMetadata`  | `webSearchQueries`      | `List<dynamic>` | `List<String>`  |

**Migration:** If you were casting elements manually (e.g., `embedding.values.cast<double>()`), you can remove those casts. If you were passing `List<dynamic>` literals, update them to the correct typed list.

```dart
// Before (v2.x) — manual casts needed
final values = embedding.values.cast<double>();

// After (v3.0.0) — already typed
final values = embedding.values; // List<double>
```

### 2) Gemini 3.1 Model Defaults

Documentation examples and defaults now reference the **Gemini 3.1** model family (e.g., `gemini-3.1-flash-preview`) instead of Gemini 2 models.

**Migration:** Update any hardcoded model strings in your code:

```dart
// Before
model: 'gemini-2.5-flash-preview-05-20'

// After
model: 'gemini-3.1-flash-preview'
```

### 3) Convenience Helpers

New extension methods provide quick access to common response data without manual traversal of candidates and parts:

**`GenerateContentResponse` extensions:**
- `.text` — concatenated text from all candidates
- `.functionCalls` — all function calls from all candidates
- `.executableCode` — code execution output from the first candidate
- `.codeExecutionResult` — code execution result from the first candidate
- `.data` — inline data (base64) from the first candidate
- `.hasContent` — whether the response has valid content
- `.allParts` — all parts from all candidates

**`Candidate` extensions:**
- `.text`, `.functionCalls`, `.parts`, `.hasText`, `.hasFunctionCalls`

**`Content` extensions:**
- `.text` — concatenated text (excludes thought parts)
- `.functionCalls`, `.textParts`, `.inlineDataParts`, `.fileDataParts`
- `.functionCallParts`, `.functionResponseParts`
- `.executableCodeParts`, `.codeExecutionResultParts`

**`Interaction` extensions:**
- `.text`, `.textOutputs`, `.functionCallOutputs`, `.thoughtOutputs`
- `.imageOutputs`, `.audioOutputs`, `.hasTextOutput`, `.hasFunctionCalls`

```dart
// Before — manual traversal
final candidate = response.candidates?.firstOrNull;
final text = candidate?.content?.parts
    .whereType<TextPart>()
    .map((p) => p.text)
    .join();

// After — convenience getter
final text = response.text;
```

### 4) Auto-Populate `batch.model`

The `batchGenerateContent` and `asyncBatchEmbedContent` methods on `client.models` (and `client.tunedModels`) now **auto-populate** `batch.model` from the `model` method parameter if it is not already set. You no longer need to specify the model in both places.

```dart
// Before (v2.x) — model specified twice
final batch = await client.models.batchGenerateContent(
  model: 'gemini-3.1-flash-preview',
  batch: GenerateContentBatch(
    model: 'models/gemini-3.1-flash-preview', // redundant
    // ...
  ),
);

// After (v3.0.0) — model auto-populated from parameter
final batch = await client.models.batchGenerateContent(
  model: 'gemini-3.1-flash-preview',
  batch: GenerateContentBatch(
    // model is auto-populated — no need to set it
    // ...
  ),
);
```

---

## Migrating from v0.1.x to v1.0.0

This section helps you migrate from the old `googleai_dart` client (v0.1.x) to the new **v1.0.0** (complete rewrite with resource-based organization and comprehensive API coverage).

## Overview of Changes

The new client mirrors the official REST structure with **resource-based APIs**. Instead of calling methods directly on the client, you now use resource objects:

* `client.models` — Content generation, streaming, embeddings, tokens, prediction, model info
* `client.tunedModels` — Custom tuned model management and generation
* `client.files` — File upload/management (Google AI only)
* `client.generatedFiles` — Generated file (video) output management
* `client.cachedContents` — Context caching for cost/latency
* `client.batches` — Batch operation management
* `client.corpora` — Corpus/Document/Chunk management (Google AI only)
* `client.ragStores` — RAG Stores document/operations (Google AI only)

> **Dual API support**: Same Dart interface for **Google AI Gemini Developer API** and **Vertex AI Gemini API**. Switch via configuration only.

## Quick Reference Table

| Operation             | Old API (v0.1.x)                                               | New API (v1.0.0)                                                              |
| --------------------- | -------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| **Initialize Client** | `GoogleAIClient(apiKey: 'KEY')`                                | `GoogleAIClient(config: GoogleAIConfig(authProvider: ApiKeyProvider('KEY')))` |
| **Generate Content**  | `client.generateContent(modelId: 'model', request: ...)`       | `client.models.generateContent(model: 'model', request: ...)`                 |
| **Stream Content**    | `client.streamGenerateContent(modelId: 'model', request: ...)` | `client.models.streamGenerateContent(model: 'model', request: ...)`           |
| **Embed Content**     | `client.embedContent(modelId: 'model', request: ...)`          | `client.models.embedContent(model: 'model', request: ...)`                    |
| **Count Tokens**      | `client.countTokens(modelId: 'model', request: ...)`           | `client.models.countTokens(model: 'model', request: ...)`                     |
| **List Models**       | `client.listModels()`                                          | `client.models.list()`                                                        |
| **Get Model**         | `client.getModel(modelId: 'model')`                            | `client.models.get(model: 'model')`                                           |
| **Upload File**       | ❌ Not available                                                | `client.files.upload(...)` *(Google AI only)*                                 |
| **Create Cache**      | ❌ Not available                                                | `client.cachedContents.create(...)`                                           |
| **Create Corpus**     | ❌ Not available                                                | `client.corpora.create(...)` *(Google AI only)*                               |

## 1) Client Initialization

```dart
import 'package:googleai_dart/googleai_dart.dart';

// Before
final old = GoogleAIClient(apiKey: 'YOUR_API_KEY');

// After
final client = GoogleAIClient(
  config: GoogleAIConfig(
    authProvider: ApiKeyProvider('YOUR_API_KEY'),
  ),
);
```

### Switching between Google AI and Vertex AI

```dart
// Google AI Gemini Developer API
final googleAI = GoogleAIClient(
  config: GoogleAIConfig.googleAI(
    authProvider: ApiKeyProvider('YOUR_API_KEY'),
  ),
);

// Vertex AI Gemini API (OAuth)
final vertexAI = GoogleAIClient(
  config: GoogleAIConfig.vertexAI(
    projectId: 'your-gcp-project-id',
    location: 'us-central1',
    authProvider: YourOAuthProvider(),
  ),
);
```

> **Note:** On Vertex AI, some Google-AI-only features (Files, Tuned Models API, Corpora/RAG, `generateAnswer`) are **not available**. The client throws **`UnsupportedError`** with links to Vertex alternatives (Cloud Storage URIs, Tuning API, RAG Stores, grounding).

## 2) Content Generation

```dart
import 'package:googleai_dart/googleai_dart.dart';

// Before
final r1 = await old.generateContent(
  modelId: 'gemini-3.1-flash-preview',
  request: GenerateContentRequest(
    contents: [Content(parts: [TextPart('Hello')], role: 'user')],
  ),
);

// After
final r2 = await client.models.generateContent(
  model: 'gemini-3.1-flash-preview',
  request: GenerateContentRequest(
    contents: [Content(parts: [TextPart('Hello')], role: 'user')],
  ),
);
```

**Key changes:**

* Access under `client.models`
* `modelId` → `model`

## 3) Streaming

```dart
// Before
await for (final chunk in old.streamGenerateContent(
  modelId: 'gemini-3.1-flash-preview',
  request: request,
)) { /* ... */ }

// After
await for (final chunk in client.models.streamGenerateContent(
  model: 'gemini-3.1-flash-preview',
  request: request,
)) { /* ... */ }
```

## 4) Embeddings

```dart
// Before
final e1 = await old.embedContent(
  modelId: 'gemini-embedding-001',
  request: EmbedContentRequest(content: Content(parts: [TextPart('Hello')])),
);

// After
final e2 = await client.models.embedContent(
  model: 'gemini-embedding-001',
  request: EmbedContentRequest(content: Content(parts: [TextPart('Hello')])),
);

// New: batch embeddings
final batch = await client.models.batchEmbedContents(
  model: 'gemini-embedding-001',
  request: BatchEmbedContentsRequest(
    requests: [
      EmbedContentRequest(content: Content(parts: [TextPart('Text 1')])),
      EmbedContentRequest(content: Content(parts: [TextPart('Text 2')])),
    ],
  ),
);
```

## 5) Token Counting

```dart
// Before
final t1 = await old.countTokens(
  modelId: 'gemini-3.1-flash-preview',
  request: CountTokensRequest(
    contents: [Content(parts: [TextPart('Hello')], role: 'user')],
  ),
);

// After
final t2 = await client.models.countTokens(
  model: 'gemini-3.1-flash-preview',
  request: CountTokensRequest(
    contents: [Content(parts: [TextPart('Hello')], role: 'user')],
  ),
);
```

## 6) Model Info

```dart
// Before
final list1 = await old.listModels();
final m1 = await old.getModel(modelId: 'gemini-3.1-flash-preview');

// After
final list2 = await client.models.list();
final m2 = await client.models.get(model: 'gemini-3.1-flash-preview');
```

## 7) Files API (New, Google AI only)

```dart
import 'dart:io' as io;

// Upload
final file = await client.files.upload(
  filePath: '/path/to/image.jpg',
  mimeType: 'image/jpeg',
  displayName: 'My Image',
);

// List / Get
final files = await client.files.list(pageSize: 10);
final details = await client.files.get(name: file.name);

// Download
final bytes = await client.files.download(name: file.name);
await io.File('download.jpg').writeAsBytes(bytes);

// Delete
await client.files.delete(name: file.name);
```

## 8) Context Caching (New)

```dart
// Create cached content with system instructions
final cached = await client.cachedContents.create(
  cachedContent: CachedContent(
    model: 'models/gemini-3.1-flash-preview',
    systemInstruction: Content(
      parts: [TextPart('You are a helpful assistant.')],
    ),
    ttl: '3600s',
  ),
);

// Use cached content in generation
final res = await client.models.generateContent(
  model: 'gemini-3.1-flash-preview',
  request: GenerateContentRequest(
    cachedContent: cached.name,
    contents: [Content(parts: [TextPart('Explain Pythagoras')], role: 'user')],
  ),
);

// Update TTL / Delete
await client.cachedContents.update(
  name: cached.name!,
  cachedContent: CachedContent(ttl: '7200s'),
  updateMask: 'ttl',
);
await client.cachedContents.delete(name: cached.name!);
```

## 9) Batch Operations (New)

```dart
final batch = await client.models.batchGenerateContent(
  model: 'gemini-3.1-flash-preview',
  batch: GenerateContentBatch(
    displayName: 'My Batch',
    model: 'models/gemini-3.1-flash-preview',
    inputConfig: InputConfig(
      requests: InlinedRequests(
        requests: [
          InlinedRequest(request: GenerateContentRequest(
            contents: [Content(parts: [TextPart('Query 1')], role: 'user')],
          )),
          InlinedRequest(request: GenerateContentRequest(
            contents: [Content(parts: [TextPart('Query 2')], role: 'user')],
          )),
        ],
      ),
    ),
  ),
);

final status = await client.batches.get(name: batch.name!);
await client.batches.cancel(name: batch.name!);
await client.batches.delete(name: batch.name!);
```

## 10) Corpora (New)

> **⚠️ Important**: Document, chunk, and RAG query features are **Vertex AI only**. Google AI only supports basic corpus management (create, list, get, update, delete).

```dart
// Google AI: Corpus management only
final corpus = await client.corpora.create(
  corpus: Corpus(displayName: 'My KB'),
);

final list = await client.corpora.list();
final retrieved = await client.corpora.get(name: corpus.name!);

await client.corpora.update(
  name: corpus.name!,
  corpus: Corpus(displayName: 'Updated KB'),
  updateMask: 'displayName',
);

await client.corpora.delete(name: corpus.name!);
```

**For full RAG capabilities (documents, chunks, semantic search):**
- Use **Vertex AI** with `client.ragStores` for document management and RAG operations
- The Semantic Retriever API has been succeeded by Vertex AI Vector Search

## 11) Permissions (New)

```dart
final created = await client.tunedModels
  .permissions(parent: 'tunedModels/my-model')
  .create(permission: Permission(
    granteeType: GranteeType.user,
    emailAddress: 'user@example.com',
    role: PermissionRole.reader,
  ));

await client.tunedModels.permissions(parent: 'tunedModels/my-model').update(
  name: created.name!,
  permission: Permission(role: PermissionRole.writer),
  updateMask: 'role',
);

await client.tunedModels
  .permissions(parent: 'tunedModels/my-model')
  .delete(name: created.name!);
```

## 12) Exception Handling

```dart
try {
  await client.models.generateContent(/* ... */);
} on RateLimitException catch (e) {
  // 429 with retry-after
} on ValidationException catch (e) {
  // client-side validation
} on ApiException catch (e) {
  // server error with request/response metadata
} on TimeoutException catch (e) {
  // request timed out
} on AbortedException catch (e) {
  // request canceled via abortTrigger
}
```

## 13) Advanced Configuration

```dart
final client = GoogleAIClient(
  config: GoogleAIConfig(
    authProvider: ApiKeyProvider('YOUR_API_KEY'),
    apiMode: ApiMode.googleAI,        // or ApiMode.vertexAI
    apiVersion: ApiVersion.v1beta,    // default; use v1 for production stability
    baseUrl: 'https://custom.example.com',
    defaultHeaders: {'X-Custom': 'value'},
    retryPolicy: RetryPolicy(maxRetries: 5),
    timeout: Duration(minutes: 2),
    logLevel: Level.INFO,
  ),
);
```

## Common Pitfalls & Notes

* **Vertex AI vs Google AI**:
  * Vertex AI does **not** support Google-AI Files/Tuned Models APIs. Use **Cloud Storage URIs** and **Vertex Tuning API** instead.
  * Corpora: Both support corpus CRUD operations. For document/chunk/RAG features, use **Vertex AI RAG Stores**.
  * The client throws `UnsupportedError` with guidance when you call unsupported features.
* **Default API version**:
  * If the default is `v1beta`, outputs/limits may differ from `v1`.
