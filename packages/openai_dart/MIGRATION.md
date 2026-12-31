# Migration Guide

This guide covers breaking changes between major versions of `openai_dart`.

For the complete list of changes, see [CHANGELOG.md](CHANGELOG.md).

---

## Migrating from v14.x to v15.0.0

Check for missing fields when reading stored responses. Before you replay a tool call, verify that it has the fields the API requires for a new request.

### 1) Update model pagination and stored Chat overrides

Calls such as `client.models.list()` and existing const constructors still
work. Custom implementations and overrides need the additional named
arguments and members. The old signature could only return the first page.

```dart
// Before
abstract class Catalog implements ModelsResource {
  @override
  Future<ModelList> list({Future<void>? abortTrigger});
}

// After
abstract class PagedCatalog implements ModelsResource {
  @override
  Future<ModelList> list({
    int? limit,
    PageOrder? order,
    String? after,
    Future<void>? abortTrigger,
  });
}
```

Implementers of `ModelList` must expose nullable `firstId`, `lastId` and
`hasMore`. Legacy lists omit all three. Stored Chat adds `list`, `retrieve`,
`listMessages`, `update` and `delete` to `ChatCompletionsResource`. If you
implement `ChatCompletion`, expose `Map<String, dynamic> additionalProperties` and `Map<String, String>? metadata` and add
`Object? metadata` to `copyWith`. Explicit null clears the copied metadata.
Equality now includes metadata and additional response fields. Regenerate affected mocks.

### 2) Handle custom Chat tools and missing session expiry

- Chat now accepts custom tools alongside functions. Existing function
  definitions and calls keep their non-null function getters. On a custom
  variant, access `custom` first. Reading its `function` throws `StateError`.
  Regenerate mocks for `Tool`, `ToolCall` and `ToolCallDelta`.
- A decoded nested Chat JSON schema can omit its schema and strict flag.
  An omitted schema exposes an empty map. An absent or null strict flag
  exposes false. Serialization preserves those wire distinctions. Direct
  construction still defaults to strict mode.
- `RealtimeTranscriptionSessionCreateResponse.expiresAt` is now nullable.
  Treat null as an unspecified session expiry. The enclosing client secret
  still has its own expiry. Passing null to `copyWith` clears session expiry.
- Files and upload creation reject output-only purposes. For instance, use
  `FilePurpose.batch` to submit input for a batch. Keep `batchOutput` for
  returned files and list filters.
- Typed shell and tool search replay omits unfamiliar optional statuses.
  An unknown tool search execution mode throws `FormatException`. Inspect
  the stored item before choosing a supported client or server mode.

```dart
// Before
final String name = call.function.name;
final int expiry = session.expiresAt;

// After
final String name = call.custom?.name ?? call.function.name;
final int? expiry = session.expiresAt;
```

Use `rawAnnotations` for provider-specific annotations on assistant messages and streamed deltas. Update mocks for the new getter. The typed `annotations` list keeps the objects from a mixed array.

### 3) Decode legacy Chat messages and stored tool calls

Add cases to exhaustive switches for `LegacyFunctionMessage` in Chat,
`ToolHistoryItem` in Responses inputs, `AssistantRefusalContent` in message
parts and `ConversationProgramItem` in stored history. For example, extend
a Chat role switch with `LegacyFunctionMessage() => 'function'`. Replace
`String id = call.callId` for a stored MCP call with `String id = call.id`.
The historical `callId` is nullable because the public API identifies
MCP calls by item ID. Read structured failures through `structuredError`
and check `approve == false` for denials.

Returned message records require an ID and a content array. Use
`Item.fromJson` for scalar input messages and `Item.fromResourceJson` for
retrieved records. The SDK validates shell, computer, tool search and video records before replay. An incomplete
legacy function call fails when converting a stream to a final completion.

Use `SystemMessage.parts`, `DeveloperMessage.parts`, `ToolMessage.parts`
and `AssistantMessage.parts` to retain boundaries and cache settings.
The existing string constructors still work. Legacy Completions now
require an ID, model and choices. Inspect `choice.logprobs?.tokens` and
`choice.logprobs?.topLogprobs` for the parallel arrays. Chat logprobs
continue to use `content` and `refusal`.

### 4) Read partial Responses from compatible providers

`Response.createdAt` is now `num?` so providers can return fractional Unix
seconds without losing precision. `MessageOutputItem.id` is now `String?`.
Check for null before using either value. Passing null to the corresponding
`copyWith` parameter now clears the field. Omit the argument to retain it.

```dart
// Before
final time = DateTime.fromMillisecondsSinceEpoch(response.createdAt * 1000);

// After
final seconds = response.createdAt;
final time = seconds == null
    ? null
    : DateTime.fromMicrosecondsSinceEpoch((seconds * 1000000).round());
```

Missing `output` decodes to an empty list. Use `response.rawJson` to detect
omission. An explicit null still fails for HTTP and SSE. Terminal WebSocket
events retain their existing fallback.

Add `createRaw` and `createStreamRaw` to mocks implementing `ResponsesResource`.
Overrides of `Response.copyWith` and `MessageOutputItem.copyWith` must accept
`Object?` for `createdAt` and `id`, respectively. Overrides of `SseParser.parse`
and `StreamingResource.streamSseEvents` must accept the named parameter
`bool strictJson = false`.

### 5) Resume a stored response stream

Existing calls to `responses.retrieve(id)` still return one response.
Add `retrieveStream` to mocks implementing `ResponsesResource`. Overrides
of `streamSseEventsForRequest` must accept optional `additionalHeaders`
and `includeEventType` arguments. Response IDs now occupy one path segment.

```dart
// Before, checking current state
final state = await client.responses.retrieve(id);
// After, resuming a stored event stream
final events = client.responses.retrieveStream(id, startingAfter: lastSequence);
```

### 6) Choose one conversation history and restrict MCP access

Replace a conversation override with a typed reference. Sending both a
conversation and a previous response ID now fails before a typed request
is sent. The API accepts only one history source.

```dart
// Before
await client.responses.create(request, extraBody: {'conversation': id});

// After
await client.responses.create(request.copyWith(
  previousResponseId: null,
  conversation: ConversationParam.id(id),
));
```

Keep existing `inputTokens.count(conversation: {'id': id})` calls or use
`conversationParam: ConversationParam.id(id)`. Update mocks and implementations
of `InputTokensResource`, `Response`, `CreateResponseRequest` and `McpTool` for
the new parameters, fields and copy methods. List-based MCP allowlists and
global approval strings still work. Clear the old form when switching to
`allowedToolsFilter` or `approvalFilter`. Use only `always` or `never` for global policies.
Unsupported caller lists and unknown policies or predicates fail closed to
avoid widening access. Direct MCP decoding requires the `mcp` discriminator.

Update exhaustive switches on `ResponseToolChoice` for `ResponseToolChoiceMcp`
and `ResponseToolChoiceHosted`. Both can also occur in `SpecificToolChoice`
along with `SpecificToolDefinition` for complete open definitions. Check
the definition before replay. Supply the required `auto` or `required` mode
with an allowed list. Use `ResponseToolChoice.none` to disable tools.

```dart
// Before
const allowed = ResponseToolChoiceAllowedTools(
  tools: [SpecificFunctionChoice(name: 'lookup')],
);

// After
const selected = ResponseToolChoiceAllowedTools(
  mode: ToolChoiceMode.auto,
  tools: [SpecificFunctionChoice(name: 'lookup')],
);
```

MCP tool JSON now retains credentials and custom headers. Remove secrets
before storing or sharing serialized configurations. Treat a restored
configuration as untrusted. Check its destination and supply fresh credentials
for each call. Built-in logging hides MCP request bodies
and all Responses and Conversations response bodies. Automatic exception
diagnostics for those HTTP responses also omit private data. Application-defined
interceptors, transport traces, raw payloads and explicit error fields may
still expose them.

### 7) Validate stored items before replay

Web search history can omit status or contain future action and result
variants. Inspect these records with `item.toJson()`. Before replay via
`ResponseInput.items` or Conversations, supply a known status. Missing or
unknown statuses throw `FormatException`. Provider-specific actions and results
pass through as before.
Image results include the required nullable thumbnail and caption keys on
replay. Retrieve the complete call before you pass it to `ResponseInput.items`.

Typed MCP list replay now requires each `input_schema` to be a JSON object.
Omit `annotations`, pass null or supply a JSON object. Incompatible values throw
`FormatException` during replay. Received records remain readable. Function
calls omit unrecognized optional statuses on replay. Apply Patch calls and
results retain unrelated metadata on inspection and omit the opposite
variant's `output` or `operation` on submission.

Stored `additional_tools` records retain their original role. Use
`item.toJson()` for inspection. Typed replay through `toInputJson()` accepts
only the developer role. Conversation function tools retain required
nullable `parameters` and `strict` keys. File search ranking options now
retain `hybrid_search` with both numeric weights. Supply both weights when
constructing `HybridSearchOptions`. Prefer `ReasoningConfig.summary` for new
requests. The legacy `generate_summary` key round-trips independently through
`generateSummary`. Regenerate mocks implementing these classes to include
the new getters.

`InputImageContent` and `InputFileContent` preserve unrecognized metadata
in `rawJson`. Use `toResponseJson()` for the original representation. New
requests omit unreadable optional metadata and unsupported received cache
markers. Stored function results keep provider fields in `toJson()`.
Use `toInputJson()` when submitting them again.
Invalid identifiers, conflicting tags and malformed result payloads now
raise `FormatException`. A historical custom result may omit its status.
Returned images can lack a source when image URLs were excluded. Keep
them for display or inspection. Supply a file ID or URL before replay.
Message and custom tool image projections supply the documented auto
detail when a required detail is unavailable. Intermediate Chat chunks
now retain an explicit null usage field, which distinguishes them from
empty chunks in equality checks. Use `copyWith(usage: null)` to omit it.
Regenerate mocks that implement the affected content, result or legacy
function message classes to pick up the new getters and copy methods.

### 8) Handle named tool results and Apply Patch items

Function results can identify a tool by name. Replace `dispatch(item.callId)`
with `if (item.callId case final id?) dispatch(id)` and handle a missing ID
using `item.name` where appropriate. This affects `FunctionCallOutputItem`
and `ConversationFunctionCallOutputItem`. A null call ID now clears it in
`copyWith`. Custom tool input results also expose `status`.

Add `createdBy` to function and custom tool result implementations and `caller` to stored Conversation results. Typed writes omit server attribution. Handle `ResponseToolChoiceApplyPatch` in tool choice switches.

Update exhaustive switches on `ResponseTool` for `ApplyPatchTool`, on `Item`
for `ApplyPatchItem`, and on `ConversationItem` for `ConversationApplyPatchItem`.
On `OutputItem`, handle `ConfigurationUpdateOutputItem`, `FunctionResultOutputItem`
and `ApplyPatchOutputItem` before the unknown case. Existing call patterns
for requests remain valid. External implementations of configuration items
and copy methods must include `tools`. Implementations of stored function
results also need `namespace` and `typedOutput`. Equality now compares stored
result content. Result diagnostics redact output.

### 9) Read partial Realtime tools and stream events

Handle sparse returned tools and rate limits before using them. For example,
change `String name = tool.name` to `final name = tool.name` and check for
null. Both `RealtimeTool.type` and `name`, all four `RateLimit` fields and
`RealtimeError.type` and `message` are nullable. Use `toRequestJson()`
to validate a tool before sending it. A partial received function definition
can lack a name. Normal Realtime errors still require a type and message.

Streamed `TopLogProb.token` and `logprob` can arrive separately.
Guard both before displaying an alternative. Completed alternatives require
both fields. Known Responses events reject an explicit null sequence number except
for historical annotation-added frames. Those retain the distinction
between omission and null. Unknown event payloads remain opaque.

Use `event.toJson()['type']` for the received Realtime spelling. The typed
event still exposes the historical name. Session updates retain extensions
on event replay. Use the request models when sending a new configuration.

### 10) Update Realtime session requests and SIP calls

Handle nullable `RealtimeClientSecretCreateRequest.session` and
`RealtimeSessionCreateRequest.model` when reading requests. Omission uses
server defaults. Passing `model: null` to `copyWith` now clears the model.
Implementers should accept `Object?` for that parameter and add
`toSessionJson()`. Implementers of `RealtimeTool` need `mcpServer` and
`toRequestJson()`. Supply one named MCP destination and keep credentials
in the options for that server. Add `RealtimeToolChoiceMcp` to exhaustive switches.
Use `RealtimeTool.mcp` for server configuration. Realtime function choices
now emit the GA top-level `name` and still read the older nested shape.
Session types must match their request family. Use `created_at` and
10 to 7200 seconds for secret expiry. Update mocks of `RealtimeCallsResource`
for `createWithResponse` and `createSdp`. Default SIP acceptance sends the
realtime discriminator and hangup sends an empty body.

### 11) Handle Realtime notifications and retrieval

Extend exhaustive switches on `RealtimeEvent` with `RealtimeNotification`.
Its 17 concrete variants cover completed and retrieved items, audio timeouts,
SIP DTMF, output playback, MCP discovery and calls, and legacy transcription
session events. Keep the unknown branch for future wire names. The new
events expose a deeply immutable `json` snapshot. Retrieved items with an ID
may omit fields on historical beta sessions. Malformed known envelopes
raise protocol errors on the connection stream. Listen for errors as well
as data.

```dart
// Before
if (event is rt.UnknownRealtimeEvent &&
    event.type == 'conversation.item.retrieved') {
  inspect(event.json['item']);
}
// After
if (event is rt.ConversationItemRetrievedEvent) inspect(event.item);
```

Here `rt` is the prefix for `openai_dart_realtime.dart`. Mocks of
`RealtimeConnection` must add `retrieveItem(String itemId, {String? eventId})`
and accept the optional `String? responseId` on `cancelResponse`. Omit it
for the existing cancellation behavior. Keep the optional event ID within
512 characters on both operations.

### 12) Handle Live timing items and computer results

Add `LiveInputTimingItem` to exhaustive switches over `LiveInputItem`.
The nested `LiveInputHistoryItem` union adds `LiveInputTimingHistoryItem`.
The outer variant’s `item` provides the clock call, clock result, current time reminder or
reasoning deadline. Handle `ComputerResultOutputItem` in switches over
`OutputItem`. Read the screenshot through `result.output`. Call
`toInputItem()` only for a replayable result with an image reference.

Use `approval_request_id` for MCP decisions. You can omit `request_id`. The client preserves it on received records.

Live uses different contracts for sending context and receiving events.
Keep tool audio out of `response.item.create`. Use a valid UTC time in
deadline and clock records. Omit effort or pass null when enabling the
24-hour persistent deadline. On received sessions, an unfamiliar speech
level remains available through `unrecognizedSpeechEagerness`.

### 13) Handle Live video and transcription updates

Handle `LiveDelegationVideoDelta` in exhaustive Live server event switches.
A previous `UnknownLiveServerEvent` check for `session.delegation.video.delta`
becomes `if (event is LiveDelegationVideoDelta) collect(event)`. New fields
and copy arguments cover speech eagerness, output gain, delegated audio,
video frame counts, video seconds and webhook app data. Update external
implementations of the affected Live models and connections. Older session
snapshots may omit resolved speech eagerness.

Replace a manual `connection.send({'type': 'transcription_session.update', ...})`
with `connection.updateTranscriptionSession(config)`. Implementers of
`RealtimeConnection` must add this method. The connection must be opened
with transcription intent.

### 14) Handle missing file sizes and HTTP redirects

File size can be unknown. Replace `file.bytes > 0` with
`(file.bytes ?? 0) > 0` if treating unknown as empty is appropriate.
Include `FileStatus.deleted` in exhaustive switches. Implementers of
`FilesResource` must add `content`, `waitForProcessing` and the optional
`FileExpirationAfter? expiresAfter` argument on upload. Implementers of
`CreateUploadRequest` need the matching getter. `FileList` adds nullable
`firstId`, `lastId` and `hasMore`. Equality now compares the ordered
file identifiers and pagination fields. Upload request equality also
includes purpose, MIME type and expiration. Part requests now compare bytes
and completion requests compare the ordered IDs and checksum.

Point `OpenAIConfig.baseUrl` at the final destination. For example, replace
a redirecting `https://proxy.example/alias` with the trusted
`https://proxy.example/v1`. HTTP redirects now stop at the original host
to keep credentials and uploads local to that destination. Streaming
requests can time out during startup or while reading an HTTP error.
A server retry stop takes precedence over retryable status codes.

Generation and audio streams now raise `RequestTimeoutException` if no bytes arrive within the timeout. Each nonempty chunk resets the timer. Pausing the subscription pauses the timer.

### 15) Check file statuses, page cursors and upload fields

Exhaustive switches on `VectorStoreStatus` need a branch for future values.
For example, replace `VectorStoreStatus.expired => false` with
`VectorStoreStatus.expired || VectorStoreStatus.unknown => false` when
checking readiness, or use `store.isReady`. Read `store.rawJson['status']`
for the original spelling. Apply the same switch migration to `VectorStoreFileStatus`,
`FilePurpose` and `UploadStatus`. Choose a supported purpose for new uploads.
An unfamiliar `FileObject` status now has a null
typed view and remains in `file.rawJson`.

Use `bucket.allResults` in place of `bucket.results` for mixed Admin usage
buckets and switch on the row type before summing. The existing typed
getter continues to work for homogeneous results. A usage or cost report
that promises another page without a usable `next_page` cursor now throws
`FormatException`. Other Admin lists such as audit logs can still omit IDs.
Model metadata retains explicit nulls. Use `model.copyWith(shutdownDate:
() => null)` to clear a date and `model.copyWith()` to preserve it.

For multipart test doubles expect `files[]` for directory uploads instead
of `files`. One ZIP archive still uses `files`. Oversized arrays and
invalid bytes now fail before the request is sent.

### 16) Copy batch results before editing

Add `BatchStatus.unknown` to exhaustive switches. Unrecognized statuses now
decode to that value. Use `batch.statusValue` for the original spelling.
The SDK keeps the existing const constructors. Update implementations and
mocks for `UploadsResource.uploadFileChunked`, the Batch copy methods, and
the new request and response fields. The new helper requires a byte stream
and an exact positive byte count. The individual upload methods remain available.

Decoded batch pages, error lists and metadata are unmodifiable. Copy them
before editing. Request and error equality now includes all fields.
Page equality includes pagination and ordered batch identities. Batch identity
still uses the ID. A malformed required value now raises `FormatException`.

```dart
// Before
page.data.removeWhere((job) => job.isFailed);

// After
final remaining = page.data.where((job) => !job.isFailed).toList();
```

### 17) Update Vector Store imports and mocks

Vector Stores and chunking models are exported from the main library.
Keep the Assistants import for historical Assistants types. Prefix imports
if another package defines a conflicting name such as `ExpirationPolicy`.
The original path and SDK compatibility header still work.

```dart
// Before
final stores = client.beta.vectorStores;
// After
final stores = client.vectorStores;
```

Implementers and mocks of `OpenAIClient`, `VectorStoresResource` and
`VectorStoreFilesResource` need the new members. File retrieval accepts
an optional `Future<void>? abortTrigger`. A historical `other` chunking
strategy sets `hasOtherChunking` on the file. Request equality now compares
serialized fields, including file IDs and attributes. Invalid expiry and
chunking values fail before dispatch.

### 18) Copy embeddings before editing and check request options

- Embeddings requested with `EmbeddingEncodingFormat.base64` now decode
  into read-only float32 values. Copy the list before editing. The SDK preserves the original encoding. Equality includes vector contents and encoding.
- Use `Prediction.parts([TextContentPart(text: 'prefix')])` for ordered
  Chat text parts. Allowed tool modes are auto and required. Supply a
  single transcription language or a nonempty language list. For
  `gpt-transcribe` and `gpt-live-transcribe` use the list form.
- Returned Realtime sessions retain historical prompt data. Saved prompts
  remain retired on requests. Historical Assistants ranking defaults to
  auto when omitted. Evals distinguish returned `schema` from `item_schema`
  and retain stored completions. Review exhaustive switches and collection
  keys that rely on the former equality behavior.
- Regenerate mocks of vector store resources and affected models. File
  creation accepts an optional abort trigger. Polling accepts an optional
  `maxWait` duration. If the deadline expires, the server continues processing the files.

### 19) Check ChatKit pages and clear optional fields

Handle `ChatSessionStatus.unknown` in exhaustive switches. The original
string is available as `session.unrecognizedStatus`. A ChatKit thread or item page
now raises `FormatException` if it promises another page without a usable
`last_id`. Check the field or row index in the exception.

New `copyWith` methods retain omitted arguments. Classes that implement a
model interface directly must provide the new members. Regenerate mocks
when applicable. For vector store updates, `copyWith(name: null)` requests
an explicit null. To omit the key entirely use
`copyWith(name: null, clearName: false)`. A new name cancels a previous clear.
For optional search settings, passing null removes the key.
Received page copies are local snapshots. A copy does not fetch another page.

### 20) Update ChatKit expiry and thread fixtures

Session expiry still takes seconds. Serialized requests now send
`{"expires_after":{"anchor":"created_at","seconds":300}}` for a 300-second
lifetime. Update custom serializers and HTTP fixtures that expected an integer.
Add the optional `Future<void>? abortTrigger` argument to ChatKit resource
overrides and `String? user` to thread listing overrides. Thread item IDs and
type strings remain unchanged. Prefer typed content for current deliveries.
The request overrides for `enabled` and `maxRequestsPer1Minute` are now
nullable. Check for null before reading them. Omission leaves the server
default in effect. Response fixtures need explicit nullable fields such
as `first_id`, `last_id` and `title`, and the workflow tracing object.

```dart
// Before
if (item.type == 'user_message') print(item.id);
// After, including older unprefixed deliveries
if (item.isUserMessage) print(item.id);
```

### 21) Update Admin report filters and costs

Update mock servers and
proxies to read `group_by[]` and `project_ids[]` in place of bare array names.
Single values such as `page` remain unbracketed. Sparse cost rows can omit
the amount. When inspecting dimensions use `row.amountOrNull?.value` in
place of `row.amount.value` and keep missing amounts distinct from zero.

### 22) Continue image edits from a saved request

Existing callers can still pass a list of images. To reuse a saved edit,
change `ImageEditJsonRequest(images: refs, prompt: prompt)` to
`ImageEditJsonRequest(previousRequestId: id, prompt: prompt)`. On a copy,
use `copyWith(previousRequestId: id, reuseStoredImages: true)` to drop the
local references. Passing `images: null` to the copy keeps the prior list.

Implementers of `GeneratedImage`, `ImageEditRequest` and `ImageEditJsonRequest`
need a nullable `String` getter for `encryptedEditState`. Multipart requests also gain `List<ImageEditFile> additionalImages` and its copy argument. The JSON request also
adds nullable `String? previousRequestId` and `bool? store`. `ImageResponse`
adds `String? requestId` from the HTTP header, which participates in equality
and is absent from body JSON. Include the new fields in copy overrides with
the same nullable clearing convention. For example, change
`copyWith({List<ImageReference>? images, ...})` to include
`bool reuseStoredImages = false` and the three optional field arguments.

### 23) Handle inherited agent environments and outcome events

A session can inherit its environment. Replace `request.environment.type`
with `request.environment?.type` and handle omission. Implementers of
`AgentSessionsResource` also need `evaluations` and the optional `fleetId`
list argument. Existing session constructors with explicit environments
remain valid. Passing `copyWith(environment: null)` now removes the override.
Use `copyWith(environment: override ?? request.environment)` to retain the
previous fallback.

Extend exhaustive `AgentSessionInput` switches for set and clear outcome.
Handle outcome set, cleared, evaluation started, heartbeat, completed,
failed, interrupted and percentage budget events on `AgentSessionEvent`.
A percentage notification does not imply the budget was exhausted.
Add the asynchronous action webhook to envelope switches and both
`agentSessionAsyncActionRequested` and `agentFleetFinished` to project
subscription switches. Fleet delivery still uses the unknown-event path.

---

## Migrating from v13.x to v14.0.0

Set `openai_dart: ^14.0.0` in your pubspec. Run `dart pub get` or `flutter pub get`.
Check your Responses overrides, exhaustive switches, and code that reads tool IDs or reasoning summaries.

### 1) Ask GPT-6.3 Astra about a video

To try [GPT-6.3 Astra](https://openai.com/index/introducing-gpt-6-3-astra/),
upload a video with the Files API. Pass its file ID to the Responses API
and let the server select the parts of the video to inspect.

```dart
Future<String> inspectVideo(OpenAIClient client, String fileId) async {
  final response = await client.responses.create(
    CreateResponseRequest(
      model: 'gpt-6.3-astra',
      tools: const [VideoReadTool(execution: VideoExecution.server)],
      input: ResponseInput.items([
        MessageItem.user([
          InputVideoReferenceContent(ResponsesVideoReference.hosted(fileId)),
          const InputContent.text('When does the first slide change?'),
        ]),
      ]),
    ),
  );
  return response.outputText;
}
```

For a local video, use `ResponsesVideoReference.client(videoId)` and
`VideoExecution.client`. Your app must answer each `VideoToolOutputItem` with
a `VideoToolInputItem` containing the requested metadata, frames, or audio.
See the [hosted video example](example/responses_video_example.dart) and
[continuation instructions](README.md#responses-api).

### 2) Read provider fields from OpenAI-compatible APIs

Use `finishReason` to branch on standard Chat Completions outcomes.
Use `finishReasonValue` when you need the exact token from a provider.

```dart
// Before
String? reason(ChatChoice choice) => choice.finishReason?.value;
```

```dart
// After
String? reason(ChatChoice choice) => choice.finishReasonValue;
```

This works for streamed choices, too. For example, you can distinguish
`sensitive`, `insufficient_system_resource`, and `error` even though all three
map to `FinishReason.unknown`. Parsed choices also preserve aliases such as
`eos` when you serialize them. Messages and streaming deltas expose annotations.

- **Model discovery**. Read `model.additionalProperties['capabilities']` from
  the model list. You can drop a separate raw request for that field.
  Retry defaults have not changed. To skip retries during discovery,
  configure a separate client with `RetryPolicy(maxRetries: 0)`.
- **Mistral**. Keep your adapter if the provider returns reasoning and text
  as an array. Assistant messages and streamed deltas still expect
  `content` to be a string or null.
- **Speech**. Keep `client.audio.speech.create(request)` if you only need bytes.
  Use `createWithResponse(request)` for `bytes`, `statusCode`, `headers`, and
  `contentType`. If the server omits `Content-Type`, `contentType` is null.

### 3) Update Responses overrides and mocks

Responses now accepts `extraBody` for provider options. Chat Completions
has accepted it since v13. The map replaces top-level request fields, even
when a value is null. The client controls `stream`. Passing that key throws
`ArgumentError`.

Add `Map<String, Object?>? extraBody` to overrides of `ResponsesResource.create`,
`createStream`, and `createStreamWithAccumulator`. Forward it to the base
method. Regenerate mocks that implement these methods.

### 4) Match tool calls and read reasoning summaries

`FunctionCallOutputItemResponse.id` and `CustomToolCallItem.id` can be null.
Use `callId` to match a call with its result. It identifies the call, while
`id` identifies the individual output item.

`ReasoningItem.summary` now accepts unknown parts. Select text parts for
display. Keep the original JSON if you need to replay the full summary.

```dart
// Before
String summary(ReasoningItem item) =>
    item.summary.map((part) => part.text).join();
```

```dart
// After
String summary(ReasoningItem item) => item.summary
    .whereType<ReasoningSummaryContent>()
    .map((part) => part.text)
    .join();
```

`ReasoningItem.toInput()` requires parts that the request model supports.
For unknown parts, replay the output with `ResponseInput.fromOutputItems`
and each item's `toJson()`.

Check `IncompleteDetails.reason` for null. A `FilePathAnnotation.byId`
identifies a file by `fileId` and `index`. The legacy path, start index,
and end index can be null.

### 5) Update Responses switches and stream handling

Run `dart analyze` to find exhaustive switches that need new cases.

| Switch on | Cases to handle |
| --- | --- |
| `InputContent`, `OutputContent` | Audio clips and video references. Input also accepts audio buffer references. Output can include `UnknownOutputContent`. |
| `Item`, `OutputItem`, `ResponseTool` | Video reads, reasoning timing records, and the clock tool. Output can also contain `UnknownOutputItem`. |
| `Annotation`, `CodeInterpreterOutput`, `ReasoningSummaryPart` | `UnknownAnnotation`, `UnknownCodeInterpreterOutput`, and `UnknownReasoningSummaryPart`, respectively. |
| `ResponsesServerEvent` | `ResponsesAudioBufferAcknowledgement` |
| `ResponseStreamEvent` | `ResponseCancelledEvent` |

An unfamiliar nested type can make the whole output item an
`UnknownOutputItem`. Use `rawJson` to check which fields the server sent and
`Response.statusValue` to read the original status. Parsed objects retain
explicit nulls and unfamiliar fields. A `copyWith` edit replaces the fields
you change. Equality compares the resulting JSON.

`ResponseStreamAccumulator.isComplete` means a terminal event arrived.
Check the response status before treating it as a success. The accumulator
retains reported usage on failure, cancellation, and incomplete responses too.

If you parse events yourself, catch `FormatException` instead of `TypeError`
for malformed field types. Diagnostics now redact sensitive text and tool
data. Read typed fields or call `toJson()` when you need the payload.

### 6) Handle text search results

```dart
// Before
String? label(WebSearchResult result) => switch (result) {
  WebSearchImageResult(:final imageUrl) => imageUrl,
  UnknownWebSearchResult() => null,
};
```

```dart
// After
String? label(WebSearchResult result) => switch (result) {
  WebSearchTextResult(:final title) => title,
  WebSearchImageResult(:final imageUrl) => imageUrl,
  UnknownWebSearchResult() => null,
};
```

Use the generally available `web_search` tool to request
`search_content_types`. The preview tool can return this field but omits
it from requests. If you compare JSON fixtures, include thumbnail and
caption keys for new or edited image results, even when their values are null.

### 7) Update Agent, Live, and Admin switches

- **Agent tools**. Add history and memory cases to switches on `AgentTool`,
  `AgentToolResource`, `AgentSessionTool`, and `AgentSessionToolResource`.
- **Agent sessions**. Handle `AgentSessionExpiredEvent` and
  `AgentSessionRunResultReason.sessionExpired`. Use
  `AgentSessionInitialInput.history` to supply detailed history at creation.
  Handle `AgentSessionInitialInputHistory` when reading it. Existing sessions
  still accept user messages.
- **Live**. Handle `LiveSessionPaused` and `LiveSessionResumed`. The client
  serializes usage in whole seconds. Read active and paused durations when
  the service reports them.
- **Health alerts**. Handle `HealthAlertWebhookEvent` and the
  `WebhookEventType` values `healthAlertTriggered` and `healthAlertResolved`.
- **HTTPS storage**. Handle `CustomEndpointStorageProviderParams` in requests,
  `CustomEndpointStorageProvider` in responses, and
  `CreatedCustomEndpointStorageProvider` at creation. When decoding a saved
  creation response, pass `fromCreate: true` to `ExternalStorage.fromJson`.

### December 2026 OpenAI API retirements

- **Evals.** OpenAI hosted Evals shut down November 30. Exported datasets and
  grading criteria can be used with Promptfoo. `client.evals` remains a
  compatibility binding for alternate servers and the package still reads old
  webhook deliveries. [OpenAI Evals migration guide](https://developers.openai.com/api/docs/guides/evals)
- **Saved prompts.** Replace stored prompt IDs with instructions, input and
  tools in your application-managed `CreateResponseRequest`. The current Dart
  create request already uses inline configuration. [Saved prompt migration](https://developers.openai.com/api/docs/guides/prompting/migrate-from-prompt-object)
- **Legacy Local Shell.** Replace `ResponseTool.localShell()` with the modern
  `shell` tool and select a hosted or local environment. Existing
  `local_shell_call` records still decode. [Shell tool guide](https://developers.openai.com/api/docs/guides/tools-shell)
- **Videos Batch inputs.** `/v1/videos` is absent from the Batch request enum.
  Responses video understanding is a separate API surface.
- **Self-serve fine-tuning.** Export job and checkpoint records before the
  December 15 shutdown. OpenAI will disable job management, event and checkpoint
  reads, permissions, graders and limits. Look up existing fine-tuned model IDs
  through Models and use them with Responses or Chat Completions while their
  base models remain available. Legacy job bindings support compatible backends. [OpenAI deprecations](https://developers.openai.com/api/docs/deprecations)

---

## Migrating from v12.x to v13.0.0

Set `openai_dart: ^13.0.0` in your pubspec. Run `dart pub get` or
`flutter pub get`. If you use Responses cache options or conversation image
calls, update the enum types. Check your resource overrides and exhaustive
switches for the new parameters and cases below.

### 1) Chat Completions overrides

If you override or implement `ChatCompletionsResource.create`, `createStream`,
or `createStreamWithAccumulator`, add the optional named parameter
`Map<String, Object?>? extraBody`. Pass it through when you call the base method.
Regenerate mocks that implement these methods.

```dart
// Before
@override
Future<ChatCompletion> create(
  ChatCompletionCreateRequest request, {
  Future<void>? abortTrigger,
}) => super.create(request, abortTrigger: abortTrigger);

// After
@override
Future<ChatCompletion> create(
  ChatCompletionCreateRequest request, {
  Map<String, Object?>? extraBody,
  Future<void>? abortTrigger,
}) => super.create(request, extraBody: extraBody, abortTrigger: abortTrigger);
```

### 2) Responses prompt-cache TTL and usage

Use `ResponsePromptCacheTtl` for `ttl` in `ResponsePromptCacheOptionsParam`
and `PromptCacheOptions`. The enum supports `minutes30` and `hours12`. A
30-minute TTL still produces the same JSON. `PromptCacheOptionsParam` for
Chat Completions and Responses compaction continues to use `PromptCacheTtl`.

```dart
// Before
const options = ResponsePromptCacheOptionsParam(ttl: PromptCacheTtl.minutes30);

// After
const options = ResponsePromptCacheOptionsParam(
  ttl: ResponsePromptCacheTtl.minutes30,
);
```

If you override `InputTokensDetails.copyWith`, accept the new optional
`cacheWriteTokensDetails` parameter. If the caller omits it, keep the existing
value. If the caller passes `null`, clear the value.

### 3) Image formats and conversation history

Handle `.gif` and `.svg` in exhaustive switches over `ImageOutputFormat`.
The decoder returns the matching enum case. It still uses `.unknown` for
unrecognized formats.

```dart
String imageExtension(ImageOutputFormat format) => switch (format) {
  ImageOutputFormat.png => 'png',
  ImageOutputFormat.jpeg => 'jpeg',
  ImageOutputFormat.webp => 'webp',
  ImageOutputFormat.gif => 'gif',
  ImageOutputFormat.svg => 'svg',
  ImageOutputFormat.unknown => 'bin',
};
```

Use the buffered Images methods for GIF or SVG. A Responses image-generation
tool configured for GIF can still stream lifecycle events.

Handle `ImageGenerationCallItem` in exhaustive switches over Responses
`Item`. The `responses.inputItems.list` method returns this type for image
calls. To add a call to a typed response history, use
`ImageGenerationCallItem(call: response.imageGenerationCalls.single)`.

`ConversationImageGenerationCallItem.status` now uses
`ImageGenerationCallStatus?`. Use
`ImageGenerationCallStatus.completed` in place of `ItemStatus.completed` when
constructing or checking a conversation image call. When a result is
unavailable, the serializer emits `"result": null`.

### 4) Image classifier requests

Use `client.moderations.classifyImage(imageUrl)` for
`omni-moderation-csam-latest`. The generic `moderations.create` method rejects
this model before sending a request. Read the flags and scores from
`response.result.categories` and `response.result.categoryScores`. Add
`classifyImage` to your implementations and mocks of `ModerationsResource`.

### 5) Agent session budgets and observation

- For background compaction, set `AgentCompactionConfig(async: true)`.
  The service currently defaults to blocking compaction.
- Replace `rawJson['spend_control']` lookups with `session.spendControl`. A
  null `limit` indicates an unlimited session. A null `consumed` indicates
  that the response has no spending amount. Read extra fields from
  `session.spendControl?.rawJson`.
- Read `session.promptCacheOptions`, `turn.promptCacheOptions` and
  `automation.pauseReason` in place of matching raw metadata keys. The
  corresponding presence getters distinguish explicit null from omission.
- Handle `AgentSessionBudgetReachedEvent` in exhaustive event switches and
  `AgentSessionRunResultReason.budgetReached` in result-failure switches.
  A spending pause ends the managed observation with no completed result.
- If you override `AgentSessionsResource.stream` or
  `AgentSessionEventsResource.stream`, add its new optional
  `bool? includeObfuscation` named parameter. Forward it to preserve the
  caller's padding setting for that connection.

### 6) Agent MCP approval switches

Handle `AgentSessionMcpApprovalRequiredAction` in exhaustive
`AgentSessionRequiredAction` switches and `AgentSessionMcpApprovalResultInput`
in `AgentSessionInput` switches. For webhook summaries, add
`AgentSessionRequiredActionTypeResource.mcpApprovalRequest`.
On returned function tools, read the optional `async` field from the typed
model in place of `rawJson['async']`.

### 7) Live webhook dispatch and MCP configuration

Exhaustive switches over `WebhookEvent` and `WebhookEventType` need a connected
Live transport branch. Match `LiveTransportConnectedWebhookEvent` and use
`data.sessionId` for sideband attachment after authenticating the webhook.

If you supply declared MCP fields through `rawJson`, `LiveMCPTool` now
validates them. Prefer its typed constructor arguments. When you replace a
configuration, supply credentials with the request. Received sessions omit MCP
`authorization` and `headers`, including from their raw snapshots.
Use `tool.copyWith(authorization: null, headers: null)` to remove saved
credentials before a request.

### 8) OCI external keys

Handle `OciExternalKeyParams` in exhaustive switches over
`ExternalKeyParams`. For received OCI keys, read `region`, `vaultOcid`,
`keyOcid` and `keyVersionOcid` from `ExternalKey`. These fields had
previously appeared only in `rawJson`.

### 9) Regional endpoints and function call output

Update exhaustive switches over `OpenAIDataResidency` to handle `au`, `india`
and `jp`.

If your subclass overrides `FunctionCallOutputItem.copyWith`, add the optional
`namespace` argument with the same omission and explicit-null behavior as the
base method. Set `namespace` when returning an output for a namespaced function.

### 10) API key spending limits

The SDK skips retries for HTTP 429 with `api_key_spend_limit_exceeded`.
If your application retries 429 responses, exclude this code from retries.
Check the key's spending limit before sending another request.

---

## Migrating from v11.x to v12.0.0

v12.0.0 expands Decisions, Live, Realtime and Agent workflows while correcting
nullable fields, native output types and immutable configuration snapshots.
Update exhaustive switches for the new sealed variants and replace mutation of
owned collections with supported copy/update methods. The minimum Dart SDK
remains 3.12.

Update your dependency and run `dart pub get` (or `flutter pub get`):

```yaml
dependencies:
  openai_dart: ^12.0.0
```

Review the sections for the APIs your application uses, including saved JSON
fixtures, exception handlers and retained resource handles. Model access,
account permissions and service retirements remain separate deployment checks.

<a id="upcoming-release-runtime-configuration-snapshots"></a>

### 1) Runtime configuration snapshots

Clients now detach and freeze their default-header maps. Mutating the map passed
to the constructor no longer changes a client, and `client.config.defaultHeaders`
is read-only. Use `updateConfig` with a replacement map instead:

```dart
// Before: changing a shared mutable map could affect active requests.
headers['X-Mode'] = 'new';

// After: install new settings, then acquire a fresh resource handle.
client.updateConfig(
  defaultHeaders: {...client.config.defaultHeaders, 'X-Mode': 'new'},
);
final responses = client.responses;
```

Retained resource handles, including later-created children, keep their original
configuration. In-flight requests/retries, lazy or active streams, and WebSocket
handshakes/recovery keep that handle's settings. Updating configuration does not
close transports or migrate existing sessions.

A retained provider can resolve rotating credentials through request-local header
maps. Changing provider identity requires a newly acquired handle.

Nullable config fields use explicit null to clear, while omitted options are
retained. Custom interceptor instances and transport ownership are preserved. See the
[offline example](example/runtime_config_example.dart).

<a id="upcoming-release-agent-context-settings-and-action-review"></a>

### 2) Agent context settings, action review and automations

`spend_control` was removed from session create/update/resource schemas. The
`spendControl`/`clearSpendControl` arguments and
`AgentSessionSpendControlConfig`/`AgentSessionSpendControl` models are removed.
Current request parsers reject the old field instead of sending it silently.
Historical received spending data may remain opaque response extras.

```dart
// Before: this request field is no longer supported.
final request = UpdateAgentSessionRequest(
  spendControl: AgentSessionSpendControlConfig(limit: 100),
);

// After: submit only supported settings. Configure spending policy separately
// in your application or account settings.
final request = UpdateAgentSessionRequest();
```

Action review is a separate choice with no conversion from an old spending
limit. Set `review: SessionReviewParam.autoReview` to review eligible actions
automatically. This mode denies manual approval fallbacks.

Set `.none` for the existing execution behavior. Omit on create to use none, or
on update to retain the current mode. Updates affect new root turns; existing
turns and their subagents retain their review mode. Received omission means none,
without an invented serialized default.

Context settings preserve their own update rules:

- `AgentCompactionConfig(async: false)` selects blocking compaction. The nullable
  `async` field is omitted by default; omission/null enables background behavior.
  A supplied parent object replaces compaction settings. On update, omit the
  parent to retain it, or use `clearCompaction`/an empty object to reset background
  compaction. Background compaction may increase token usage.
- `AgentExperimentalConfig` configures creation and
  `AgentExperimentalOverridesConfig` changes supplied keys. Omitted
  `timeAwareness` retains the current setting on update; null is invalid, and
  explicit false disables reminders. Resolved leaf fields are required booleans.
- `AgentSessionAgentUpdate.tools` replaces the list. Omission retains it;
  `clearTools: true` sends null and `tools: []` also clears it. Functions/MCP
  changes apply on the next model call, built-in changes by the next turn.
  Compaction/experimental overrides belong to saved-Agent updates or session
  creation, rather than this post-creation tools/model update object.
- `AgentServiceTierParam.ultrafast` now passes all request validators. Model and
  tier access remain service-controlled.

The Agent tool sealed unions gain an automations variant; update exhaustive
switches for `AgentAutomationsTool`, `AgentAutomationsToolResource`,
`AgentSessionAutomationsTool`, and `AgentSessionAutomationsToolResource`.
These variants configure a server tool. Use `client.agents.automations` to manage
schedules and inspect their invocations.

Session list `metadata` filters use exact string pairs, all of which must match.
The client encodes `metadata[key]=value`, preserving the same filters with cursors.
There are at most 16 pairs, with 1–64-character keys and values up to 512 characters;
new/updated sessions may take time to appear in filtered results.

See [the offline settings example](example/agent_settings_example.dart).

<a id="upcoming-release-agent-environment-webhook-notifications"></a>

### 3) Agent environment webhook notifications

Environment notifications now decode to `AgentEnvironmentReadyWebhookEvent`,
`AgentEnvironmentFailedWebhookEvent`, `AgentEnvironmentSuspendedWebhookEvent`
and `AgentEnvironmentExpiredWebhookEvent`, with a typed `WebhookIdData` payload.
Add the new cases to exhaustive switches over `WebhookEvent`,
`WebhookAgentSessionEnvelope` or `WebhookEventType`. The shared envelope's existing
name remains unchanged; its canonical fields also apply to environment events.

Continue verifying original request bytes before handling deliveries. Receivers
own acknowledgment and deduplication. Ready/failed concern prewarm setup;
suspended may resume from a snapshot, whereas expired cannot. These notifications
are separate from session SSE and grant no environment lifecycle-control route.

<a id="upcoming-release-decisions-ga"></a>

### 4) Decisions GA question instructions and history

Existing string question constructors (including const predicates), user messages,
and text/image input calls continue to work. Two read/copy APIs broaden to
represent GA content:

- `DecisionQuestion.instructions` returns `DecisionInstructions` instead of
  `String`. Use `TextDecisionInstructions.text` for a text-only consumer or
  handle `PartsDecisionInstructions.parts` for multimodal criteria.
- Question `copyWith(instructions: ...)` takes `DecisionInstructions`.
- `MessagesDecisionInput.messages` now contains `DecisionInputItem`, including
  developer/system/assistant messages and function/custom tool history. The
  `items` getter aliases that list. Match a message variant before reading its
  role-specific content.

```dart
// Before
final String criteria = question.instructions;
final updated = question.copyWith(instructions: 'Is it damaged?');
final content = input.messages.first.content;

// After (question is a PredicateDecisionQuestion; input is MessagesDecisionInput)
final criteria = switch (question.instructions) {
  TextDecisionInstructions(:final text) => text,
  PartsDecisionInstructions() => 'Multimodal criteria',
};
final updated = question.copyWith(
  instructions: const DecisionInstructions.text('Is it damaged?'),
);
final content = switch (input.items.first) {
  DecisionInputMessage(:final content) => content,
  _ => null, // Handle the other roles/tool items as your application requires.
};
```

Update exhaustive switches over `DecisionInputPart` for `JsonDecisionInputPart`
and the new `DecisionEvidencePart` branch (text/image). Sealed instruction and
history unions expose role-specific types to prevent invalid request content.
Their parsers reject unsupported request variants; received answer variants
continue to preserve unknown data. Shared-input text/image parts accept explicit
cache breakpoints, while question parts do not. Decisions cache TTL is `30m`;
Responses' `12h` option is not valid here. Optional null cache fields are omitted.

See the [offline GA example](example/decisions_ga_example.dart) for complete
construction through the public client.

<a id="upcoming-release-responses-cache-and-error-corrections"></a>

### 5) Responses cache and error corrections

`ResponseError.type` is now `String?`: unavailable provider error types remain
null instead of becoming `'error'`. `copyWith(type: null)` preserves an explicit
nullable key; also set `hasType: false` to omit it. Code, message, parameter,
misalignment details and future metadata remain available.

```dart
// Before
final String type = response.error!.type;

// After
final String? type = response.error!.type;
final label = type ?? 'Type not recorded';
```

`WebSearchActionFind.url` is now `String?` and optional in construction. Handle a
missing page URL before navigation or display. `copyWith(url: null)` clears it.
The URL and pattern remain separate fields; the pattern is still required.

```dart
// Before
final page = Uri.parse(action.url);

// After (action is WebSearchActionFind)
final page = action.url == null ? null : Uri.parse(action.url!);
```

Cache breakpoint `fromJson` now validates `mode: 'explicit'` instead of silently
accepting invalid/missing modes. Breakpoint lifetimes use the separate
`PromptCacheBreakpointTtl` enum (`30m`/`12h`); top-level `PromptCacheTtl` remains
unchanged. New hosted-tool counts live in `Response.toolUsage`, separately from
base-model `usage`. An omitted tool-usage object or cache count stays unknown.
`VideoError` also retains nullable type/param, recorded retry headers and review
details from the pinned `Error-2` schema. No automatic continuation is performed.

See the [offline example](example/responses_cache_usage_example.dart).

<a id="upcoming-release-responses-tool-configuration"></a>

### 6) Responses image tools and named custom tool choices

Responses image tools now use `ImageGenerationMask` instead of a mask string,
`ImageModerationLevel` instead of a boolean, and an integer compression level.
Choose the supported moderation policy explicitly:

```dart
// Before
final tool = ResponseTool.imageGeneration(
  inputImageMask: 'file_mask', moderation: true, outputCompression: '90',
);

// After
final tool = ResponseTool.imageGeneration(
  inputImageMask: const ImageGenerationMask(fileId: 'file_mask'),
  moderation: ImageModerationLevel.auto,
  outputCompression: 90,
);
```

A mask can carry a file ID or image URL; the service validates combinations.
`action` and typed `inputFidelity` are additive options. The same argument types
apply to direct `ImageGenerationTool` construction.

Exhaustive `ResponseToolChoice` switches must handle `ResponseToolChoiceCustom`.
Use `ResponseToolChoice.custom(name: 'my_tool')` to select a declared custom tool;
function selection continues to use `ResponseToolChoice.function`.

<a id="upcoming-release-native-mcp-response-output"></a>

### 7) Native MCP response output

`McpCallOutputItem` now follows native Responses output: `callId` is removed;
`arguments`, `name` and `serverLabel` are required. Use `id` for the returned
item and `approvalRequestId` for approval correlation. `status` now uses
`McpCallStatus`, including `calling` and `failed`; unknown returned strings map
to `McpCallStatus.unknown` without retaining the original string.

```dart
// Before
const call = McpCallOutputItem(
  id: 'mcp_call_1',
  callId: 'legacy_call_id',
  status: ItemStatus.completed,
);

// After
const call = McpCallOutputItem(
  id: 'mcp_call_1',
  arguments: '{}',
  name: 'search',
  serverLabel: 'docs',
  status: McpCallStatus.completed,
);
```

`error` now uses the sealed `McpCallError` family instead of a string. Handle
protocol, HTTP and tool execution errors, plus `UnknownMcpCallError` for future
variants. Unknown errors retain immutable raw JSON; malformed known errors still
fail validation. Default diagnostics redact error payloads.

Exhaustive `OutputItem` switches must handle `McpListToolsOutputItem`,
`McpApprovalRequestOutputItem` and `McpApprovalResponseOutputItem`. These are
returned output models; typed request `Item` parsing and conversation-resource
MCP models are unchanged. Explicit approval input can still use
`ResponseInput.fromOutputItems` with the native approval response fields.

<a id="upcoming-release-typed-reasoning-replay"></a>

### 8) Typed reasoning replay

`Item.fromJson` now recognizes `type: 'reasoning'` as `ReasoningInputItem`, and
`ResponseInput.items` accepts it alongside messages, function calls and tool
results. Convert a returned `ReasoningItem` with `toInput()` instead of changing
the history to raw JSON or flattening reasoning into assistant text:

```dart
final reasoning = response.output.whereType<ReasoningItem>().first;
final ReasoningInputItem inputItem = reasoning.toInput();
```

Use the converted item in the complete history passed to `ResponseInput.items`,
keeping assistant/tool-call items and results in their original order. OpenAI
reasoning replay requires the returned `id` and `summary`. Preserve completed
reasoning items and their encrypted content; do not replay an unfinished
`output_item.added` snapshot.

Existing `ReasoningItem` const construction remains available. Returned status,
reasoning content, summary, encrypted content and beta agent metadata survive typed
conversion. Content participates in equality/hash, and default diagnostics redact
reasoning text and encrypted payloads. Exhaustive switches over sealed `Item` must
handle `ReasoningInputItem`.

Parsed reasoning lists and `copyWith` replacements are now immutable snapshots.
Use a copy for local transformations, while replaying returned reasoning unchanged:

```dart
// Before
reasoning.content!.add({'type': 'reasoning_text', 'text': 'Local note'});

// After
final updated = reasoning.copyWith(content: [
  ...?reasoning.content,
  {'type': 'reasoning_text', 'text': 'Local note'},
]);
```

`ReasoningItem.fromJson` and `ReasoningSummaryContent.fromJson` now validate fixed
`reasoning`/`summary_text` discriminators and required fields with contextual
errors. Supply complete canonical JSON instead of relying on omitted types or
malformed required values being accepted.

DeepSeek's guide describes plain-text reasoning replay but does not support
summary/encrypted-content semantics. This adds canonical typed OpenAI replay, not
a provider-specific content-only constructor. Keep `ResponseInput.fromOutputItems`
for provider-specific shapes that omit canonical required fields.

<a id="upcoming-release-responses-websocket-sessions"></a>

### 9) Responses WebSocket session workflows

Existing direct `connection.create()` and `connection.events` use remains available.
To collect routed final responses, attach `ResponsesWebSocketSession` with explicit
`ResponsesWebSocketLimits` and register lanes before sending. Consume one response
per lane before sending its next create. No tool execution or history replay is
automatic. The helper currently rejects recovery-enabled connections.

Session close releases its reader and buffers. Close the caller-owned connection
separately. Lane detach keeps its stream ID reserved on that physical connection,
including across helper recreation.

Cancelled waits retain partial output for a subsequent wait on the same lane.
Failed/incomplete terminal events return their response. Request-level errors
throw `ResponsesWebSocketSessionException` and end that local lane. Restore
context on a new lane or connection explicitly.

Terminal WebSocket output may be omitted or null: the envelope retains exact raw
presence while its shared typed response uses an empty list. The session collector
fills this from finalized output items; an explicit empty list stays empty. HTTP
and SSE response parsing retain their existing contracts.

Configuration updates gain optional `text`: omit it to keep the format, send
`ConfigurationUpdateText(format: JsonSchemaFormat(...))` to change it, or use
`const ConfigurationUpdateText.plainText()` to reset. Explicit null and JSON object
mode are rejected. Schemas are snapshotted; parser/output-type metadata stays local.

See the [offline session example](example/responses_websocket_session_example.dart).

<a id="upcoming-release-image-safety-identifiers-and-markup"></a>

### 10) Immutable image inputs and image-call output

Image edit/request response collections now own immutable snapshots:
`ImageEditRequest` copies image, mask and markup bytes; `ImageEditJsonRequest`
and `ImageResponse` copy their lists. Remove `const` from these constructors and
use `copyWith` to replace values instead of mutating caller-owned buffers:

```dart
// Before
const request = ImageEditJsonRequest(
  images: [ImageReference.file('file_original')], prompt: 'Edit the image',
);

// After
final request = ImageEditJsonRequest(
  images: const [ImageReference.file('file_original')], prompt: 'Edit the image',
);
final changed = request.copyWith(markup: const ImageReference.file('file_overlay'));
```

`ImageGenerationCallOutputItem.status` now uses image-specific
`ImageGenerationCallStatus`, preserving `generating`, `failed` and future strings
without changing unrelated item-status enums. Its required nullable `result`
always has a wire key. Update direct construction and status comparisons:

```dart
// Before
const call = ImageGenerationCallOutputItem(
  id: 'call', status: ItemStatus.completed,
);

// After
const call = ImageGenerationCallOutputItem(
  id: 'call', status: ImageGenerationCallStatus.completed, result: null,
);
```

Image responses accept omitted optional `data`; `hasData` preserves that absence
while the existing `data` getter remains an empty list. Explicit wire null for
`data` is invalid. Model/type failures retain typed errors with private diagnostics.

Prefer image `safetyIdentifier` to deprecated `user`, using at most 128 Unicode
code points. A nonempty safety identifier wins; omitted/null/empty still permits
the service's legacy user fallback. Markup PNG bytes/references are mutually
exclusive with mask and must match the first image after orientation, including
transparent pixels. The service checks image contents and model support.

GPT Image 1 shut down October 23, 2026. Select an explicitly supported replacement
such as GPT Image 2.5; the client keeps string IDs open for compatible providers.
See [the offline edit example](example/image_markup_example.dart).

<a id="upcoming-release-realtime-response-input-and-audio-controls"></a>

### 11) Realtime transcription deltas and audio workflows

`InputAudioTranscriptionDeltaEvent.contentIndex` and `delta` are now nullable:
current events can omit either field. Explicit wire null remains invalid for
these optional nonnull fields. Its constructor is no longer `const`, so token
logprobs and future metadata can be snapshotted immutably. Remove `const` at
construction sites, and handle absence when consuming incremental text:

```dart
// Before
String transcriptDelta(realtime.InputAudioTranscriptionDeltaEvent event) =>
    event.delta;

// After: choose your application's behavior for an absent delta.
String transcriptDelta(realtime.InputAudioTranscriptionDeltaEvent event) =>
    event.delta ?? '';
```

Likewise, use a supplied content index only when present. Nullable transcription
logprobs and existing obfuscation fields are retained. Raw Realtime response
status details preserve the server's error message; existing DTMF raw events
retain their key and receive timestamp.

The remaining additions preserve existing callers:

- `createResponse(input: ...)` accepts the separate native
  `RealtimeResponseInputItem` union: item references, role-specific messages,
  function calls and outputs. It does not accept full conversation item objects.
  Omit input for the default context, pass `[]` to clear response context, and
  set `conversation: 'none'` for output outside the default conversation.
- Set optional noise `strength` from 0 to 1. Omission on updates preserves the
  current strength; `clearStrength` omits the field locally rather than resetting
  the server to 1. Disable filtering with the wrapper's noise-reduction clear flag.
  Invalid strength cannot be serialized, including when assertions are disabled.
- `RealtimeAudioConfigOutput.voice` stays a named string. Use `voiceSelection`
  with shared `AudioVoice` for an audio-sample custom voice, supplying only one
  voice field. Prompt-created voices are supported only in Live.
- `connect` accepts optional model, `callId` and documented `intent`. Existing
  typed model values retain query precedence. Omit model for a secret-selected
  or transcription session. Opt-in recovery keeps its existing model-session
  boundary: no call-ID or intent connection recovery.

Translation retains the dedicated `connectTranslation` flow, typed events,
REST scoped-secret creation and explicit close/flush consumption. Browser
WebSockets still require a backend proxy; browser media sessions use WebRTC.
See [the offline input example](example/realtime_input_example.dart) and
[translation example](example/realtime_translation_example.dart).

#### Announced audio shutdowns

The [official schedule](https://developers.openai.com/api/docs/deprecations)
includes legacy TTS on January 6, 2027; legacy Realtime/audio on January 20;
and legacy Whisper/transcribe models plus `/audio/translations` on February 26.
Migrate to the documented Realtime 2.1/mini speech workflow, Chat `gpt-audio-1.5`,
`gpt-transcribe`/`gpt-live-transcribe`, or Realtime translation as appropriate.
A replacement on another endpoint requires adapting the workflow, not passing
its model name to a legacy endpoint. Realtime beta was removed on May 12, 2026;
retained beta codecs support stored/compatible payloads only. Model IDs stay open
strings so applications can choose supported replacements.

<a id="upcoming-release-native-live-decisions"></a>

### 12) Native Live Decisions

Live delegation, client-command and server-event sealed unions gain Decisions
variants. Update exhaustive switches to handle the new variants, including
LiveDecisionsDelegationParam/UpdateParam, LiveDecisionCreateParam,
LiveDecisionItemCreateParam/DeleteParam and LiveDecisionEvent/ItemCreated/ItemDeleted.
For example, a delegation switch now includes the native Decisions owner:

```dart
// Before
String owner(LiveDelegation? value) => switch (value) {
  null || LiveClientDelegationParam() => 'client',
  LiveResponsesDelegationParam() => 'responses',
};

// After
String owner(LiveDelegation? value) => switch (value) {
  null || LiveClientDelegationParam() => 'client',
  LiveResponsesDelegationParam() => 'responses',
  LiveDecisionsDelegationParam() => 'decisions',
};
```

Native Live questions use LiveDecisionQuestion/Instructions and a 1–64 question
group limit. Standalone DecisionRequest retains its 1–400 limit and separate
content constraints. Use LiveDecisionQuestion.fromDecisionQuestion to adapt
existing standalone criteria; native decoding does not pass through the narrower
standalone request models.

Fork startup overrides inherit their source configuration and do not accept
`triggers`, including through rawJson. Configure triggers explicitly after the
new session starts:

```dart
// Before: unsupported fork startup override
LiveForkSessionConfigParam(rawJson: {'triggers': []});

// After: update the running fork and wait for session.updated
connection.send(LiveSessionUpdateParam(
  session: LiveSessionUpdateParams(triggers: []),
));
```

Native decision.event payloads require all four nullable correlation keys
(delegation_id, trigger_id, source_event_type, source_event_id). Include nulls in
synthetic fixtures rather than copying abbreviated guide snippets. Unknown outer
server events continue to retain raw data.

Results keep arrival order. Correlate source IDs in the application. Explicitly
confirm actions before reporting results to Live. No application action, history
reconciliation or event replay is automatic.

<a id="upcoming-release-live-find-action-urls"></a>

### 13) Nullable Live find-action URLs

`LiveInputWebSearchActionFind.url` is now `String?`, matching the API's optional
nullable URL. Handle missing URLs before passing the value to a nonnullable API:

```dart
// Before
final page = Uri.parse(action.url);

// After
final url = action.url;
final page = url == null ? null : Uri.parse(url);
```

`hasUrl` distinguishes omission from an explicit wire null. In `copyWith`,
`url: null` emits null and `clearUrl: true` removes the key. Existing JSON
constructors and nonnull URL copies remain available.

<a id="upcoming-release-live-audio-fixtures-and-sip-dtmf"></a>

### 14) Live audio fixtures and SIP DTMF notifications

The old receive-only `LiveTransportDTMFSend` class is replaced by
`LiveTransportDTMFSent` with wire type `transport.dtmf.sent`. Sending is a separate
`LiveTransportDTMFSendParam` command, allowed only on a SIP server sideband.
Both sent and received DTMF notifications are sideband-only.

```dart
// Before: old server notification.
if (event is LiveTransportDTMFSend) {
  print(event.event);
}

// After: current server confirmation. Correlate your command when ID is present.
if (event is LiveTransportDTMFSent) {
  print(event.clientEventId);
}
sideband.send(LiveTransportDTMFSendParam(event: '#', eventId: 'send_key'));
```

Saved server frames whose type is `transport.dtmf.send` now decode as
`UnknownLiveServerEvent`; their finite JSON is retained without treating them as
an outbound command or changing their recorded type. Update exhaustive switches
for the renamed server branch, new `LiveOutputAudioFixturePlaying/Played` events,
and `LiveOutputAudioFixturePlayParam`/`LiveTransportDTMFSendParam` commands.
Primary/fork parsers and writers reject DTMF; actual SIP eligibility is checked by
the service. A send confirmation does not prove remote IVR success.

Fixtures require raw mono PCM16 little-endian at 24 kHz, up to 30 seconds,
independently of session audio format. Use `fromBytes` or standard base64; WAV
containers are rejected. Fixture playback is available over primary/fork
WebSockets and server sidebands, with no borrowed WebRTC data-channel admission.
`playing` means acceptance; `played` means server mixer drain, with possible
transport buffering afterward. Neither marks an exact listener delivery boundary.
During playback input is dropped and instructions/thinking/commentary appends are
rejected by the service. Explicit input mute stays independent, and failures or
close never synthesize a successful drain event. Ordinary input-audio appends
retain their session-selected format and do not inherit the fixture limit.

See [the offline media example](example/live_media_example.dart).

<a id="upcoming-release-websocket-recovery-budgets"></a>

### 15) WebSocket recovery budgets and error handling

Opt-in Responses recovery now also limits pending frames to
`maxQueueMessages: 1024`, including empty text or binary frames. This closes an
unbounded-memory path in the byte-only queue. If your application deliberately
retains more frames within its byte budget, configure both finite limits:

```dart
// Before: only the byte budget bounded outgoing pending data.
final before = ResponsesReconnectOptions(onReconnecting: prepare);

// After: choose an explicit frame count for larger backlogs.
final after = ResponsesReconnectOptions(
  onReconnecting: prepare,
  maxQueueBytes: 2 * 1024 * 1024,
  maxQueueMessages: 4096,
);
```

Realtime/Translation protocol and transport failures now use payload-redacted
`RealtimeProtocolException` and `RealtimeTransportException` values. Update
exception-specific handlers that previously caught raw socket errors:

```dart
// Before
try {
  connection.send(command);
} on WebSocketException {
  handleTransportFailure();
}

// After
try {
  connection.send(command);
} on RealtimeTransportException {
  handleTransportFailure();
} on WebSocketDeliveryUnknownException {
  reconcileUncertainDelivery();
}
```

Retry delays above 2,147,483,647 milliseconds are now rejected, matching the
official Node client and preventing browser timers from wrapping to immediate
retries.

Native WebSockets now disable compression by default. Supply a custom connector
that captures your native WebSocket options when you deliberately require it.
Responses lane session helpers still require recovery to be disabled; after a
physical interruption, create a fresh connection/helper and reconcile each lane
explicitly. No lane state or previously attempted request is replayed.

Live, Realtime and Translation recovery is additive and disabled by default.
Their default zero-byte pending budget rejects disconnected sends.

If enabled, restore the fresh session explicitly before flushing pending work.
Live primary and fork sockets require a fresh `start(...)` acknowledgment.
Finalization commands are rejected while recovering. Finalize only a known active
session. A failed attempted write is reported as uncertain and is excluded from
the final unsent list.

<a id="upcoming-release-service-and-model-availability"></a>

### 16) Service and model availability

Review the [README availability guidance](README.md#which-model-ids-and-account-settings-can-i-use)
and retained API notices before deploying. Library type compatibility does not
restore a retired service. Model access and account permissions remain server-owned.

---

## Migrating from v10.x to v11.0.0

v11.0.0 adds Decisions, persistent Responses WebSockets, Live sessions, signed
webhooks, Safety retrieval, and the core Agents/Vaults APIs. It also corrects
request and response contracts that were previously too permissive or discarded
wire data. The minimum Dart SDK remains 3.12; existing HTTP/SSE and Realtime
entry points remain available.

### Upgrade checklist

1. Update the dependency and run `dart pub get` (or `flutter pub get`):

   ```yaml
   dependencies:
     openai_dart: ^11.0.0
   ```

2. Check the sections below for APIs your application uses. In particular,
   supply explicit image models and required container/returned-item fields;
   update narrowed audio voice types and exhaustive event/enum switches;
   and handle required nullable annotations and monitoring fields.
3. Replace collection mutation with `copyWith` where models now own immutable
   snapshots. Review ID-only equality assumptions, stored JSON assertions and
   custom serializers against the documented contracts.
4. Review retry handling and the GA web-search default. Run your application's
   analyzer and tests before deploying; WebSocket steering, beta-only injection
   and browser proxy configuration have explicit boundaries in the README.

The sections below retain the detailed before/after examples from each reviewed
API change. Additive reasoning and async-tool guidance is included alongside the
breaking changes so request replay and serialization remain consistent.

### Exhaustive-switch compatibility

Adding variants to an existing sealed class can break an otherwise unchanged
exhaustive switch. The following classes are new relative to v10.0.1; extend
switches over the existing bases with the relevant arms. A wildcard branch is
appropriate only when your application deliberately accepts unhandled/future
values. Unknown received variants preserve forward-compatible data; their presence
does not make them writable request variants.

| Existing sealed base | New variants to handle |
| --- | --- |
| `CodeInterpreterContainer` | `UnknownCodeInterpreterContainer` |
| `ContainerNetworkPolicy` | `UnknownContainerNetworkPolicy` |
| `ConversationItem` | `ConversationConfigurationUpdateItem`, `ConversationShellCallItem`, `ConversationShellCallOutputItem` |
| `Item` | `WebSearchCallItem`, `ConfigurationUpdateItem`, `ConfigurationUpdateItemResponse`, `CustomToolCallInputItem`, `ToolSearchCallResourceItem`, `ToolSearchOutputResourceItem`, `ShellCallResourceItem`, `ShellCallOutputResourceItem`, `ShellCallInputItem`, `ShellCallOutputInputItem` |
| `ResponseStreamEvent` | `ResponseCompactionCompactingEvent`, `ResponseShellCallCommandAddedEvent`, `ResponseShellCallCommandDeltaEvent`, `ResponseShellCallCommandDoneEvent`, `ResponseShellCallOutputContentDeltaEvent`, `ResponseShellCallOutputContentDoneEvent` |
| `ResponseToolChoice` | `ResponseToolChoiceShell`, `ResponseToolChoiceWebSearch` |
| `ShellCallOutcome` | `UnknownShellCallOutcome` |
| `ShellEnvironment` | `UnknownShellEnvironment` |

The new Responses WebSocket event hierarchy also gains typed steering and
injection acknowledgments within this release; their complete switch examples
are in sections 4 and 5. Update exhaustive enum switches for appended speech/Chat
voice and audio-format cases as described in sections 1 and 2.

<a id="upcoming-chat-voices-and-file-audio-corrections"></a>

### 1) Chat voices and file audio corrections

`ChatAudioConfig.voice` now accepts the shared typed `AudioVoice` interface.
Existing const configs and `ChatAudioVoice` constants still work. Update code
that assumes the getter or `copyWith` parameter only accepts the enum:

```dart
// Before
final ChatAudioVoice voice = config.voice;

// After
final AudioVoice voice = config.voice;
final custom = config.copyWith(voice: const AudioVoice.custom('voice_existing_id'));
final open = config.copyWith(voice: const AudioVoice.named('provider-voice-name'));
```

Marin and cedar are appended to `ChatAudioVoice`; AAC is appended to
`ChatAudioFormat`. Existing indices/names are retained, but exhaustive switches
must handle the additions. Named conveniences do not guarantee availability on
every model. Chat's `pcm16` remains distinct from Speech's `pcm`.

File requests and response collections now own immutable snapshots. Remove
`const` from constructors that contain bytes, lists or received JSON:
`TranscriptionRequest`, `TranslationRequest`, `TranscriptionResponse`,
`TranscriptionVerboseResponse`, `TranscriptionDiarizedResponse`,
`TranscriptTextDeltaEvent`, `TranscriptTextDoneEvent`, `TranscriptTextUnknownEvent`,
`TranscriptUsageUnknown`, `TranscriptionLogprob`, `TranscriptionSegment` and
`TranslationVerboseResponse`. Scalar-only const constructors remain available.

```dart
// Before
const result = TranscriptionResponse(text: 'Hello.');

// After
final result = TranscriptionResponse(text: 'Hello.');
final edited = result.copyWith(text: 'Updated.');
```

Do not mutate `file`, response lists or `rawJson` after construction; use
`copyWith`, including explicit null to clear optional values. Fresh nested model
replacements discard stale child metadata; explicit parent raw overrides supply
fresh extras while typed fields remain authoritative. REST logprob `bytes` retain
numeric values without rounding; streamed logprob bytes must be integers.
Missing/nonstring event discriminators fail; future string variants retain their
deeply immutable JSON. Default diagnostics and built-in Audio body/response-header
logging redact private content, while explicit `responseBody`, raw JSON and HTTP
response causes remain caller-readable.

`TranslationVerboseResponse.task` is now `String?`: canonical verbose translation
requires language, duration and text, without requiring task or segments.
`TranscriptionVerboseResponse.task` already was optional and remains so.
Language describes the translated English output. Text and segments now affect
value equality/hash. Update narrow getter assignments:

```dart
// Before
final String task = translation.task;

// After
final String? task = translation.task;
```

Generic translation `create` accepts JSON only. Use explicit output methods:

```dart
// Before: a raw response was incorrectly sent through JSON decoding.
await client.audio.translations.create(
  TranslationRequest(
    file: audioBytes,
    filename: 'audio.mp3',
    model: 'whisper-1',
    responseFormat: TranslationResponseFormat.vtt,
  ),
);

// After
final subtitles = await client.audio.translations.createRaw(
  request.copyWith(responseFormat: TranslationResponseFormat.vtt),
);
final detailed = await client.audio.translations.createVerbose(request);
```

Raw text/SRT/VTT preserve whitespace. All four buffered transcription methods and
all translation methods accept `abortTrigger`; streaming retains abort support.
Output modes and invalid writable unknown enum sentinels fail before auth. A valid
`transcript.text.done` completes transcription SSE promptly even when HTTP stays
open; later events are ignored. EOF or `[DONE]` before a valid typed done event is
a `StreamException`. Cancellation disposes owned per-stream clients once and
leaves injected borrowed clients usable; consumed output is never replayed.

All 14 transcription form fields already existed. `fileContentType` adds optional
client-side MIME metadata on the file part, outside those canonical form fields.
Only `chunkingStrategy` and `stream` are nullable wire options: explicit null
normalizes to multipart omission, matching Dart/Python behavior (Node rejects
null). False is retained; `createStream` sends true. For `gpt-transcribe`, use
plural `languages` instead of singular `language`; keywords cannot contain angle
brackets, CR or LF. No numeric prompt limit is published for this model. Speaker
references accept valid data URLs, including Base64 and percent-encoded forms;
the server validates supported audio and duration.

The February 26, 2027 Whisper/GPT-4o file-transcription sunset needs workflow-aware
migration to `gpt-transcribe` or `gpt-live-transcribe`. Preserve currently
operational Whisper translation, timestamps/subtitles and diarization workflows
until a supported replacement fits their output requirements; do not substitute
one model string across every mode. See the [offline example](example/existing_audio_example.dart)
and [official sunset notice](https://developers.openai.com/api/docs/deprecations).

<a id="upcoming-speech-options-and-streaming"></a>

### 2) speech options and streaming

`SpeechRequest.voice` now has the typed `AudioVoice` interface, accepting the
existing `SpeechVoice` enum, open named voices and a closed custom ID reference.
Existing const requests keep compiling. Code that assigns the getter to the
old narrower enum type should handle the additional choices:

```dart
// Before
final SpeechVoice voice = request.voice;

// After
final AudioVoice voice = request.voice;
final wireVoice = voice.toJson(); // Name string or {id: string}.
```

Use `const AudioVoice.named('provider-voice-name')` for an open name and
`const AudioVoice.custom('voice_existing_id')` for an existing custom voice.
`SpeechVoice.values`, `.name`, `.index`, `.toJson()` and all original constants
remain available; seven new enum variants are appended, retaining old indices.
Update exhaustive enum switches for ash, ballad, coral, sage, verse, marin and cedar.
`SpeechRequest.fromJson` returns the existing enum for known names; request value
identity compares the effective voice wire value, including named built-in forms.

`SpeechRequest` now validates its closed canonical JSON shape, optional nonnull
fields, Unicode character limits and finite speed range during serialization.
Unknown request keys, explicit null optional fields and invalid values fail with
contextual messages. Do not send a `language` or `format` field from stale guide
snippets; use `responseFormat`, and use `instructions` for delivery guidance.

Buffered `speech.create` keeps returning `Uint8List` and gains `abortTrigger`.
Use `createByteStream` for audio chunks and `createStream` for typed SSE audio/usage.
These methods select audio/SSE respectively and reject a supplied incompatible
`streamFormat` before authentication; buffered audio never returns SSE as a file.
Raw Base64 in `SpeechAudioDeltaEvent.audio` decodes with `decodeAudio()` and has
no data URL prefix. Unknown received events/metadata are deeply immutable; known
malformed fields fail. Copying a done event with fresh usage removes stale nested
metadata unless an explicit parent raw override is supplied.

Speech stream cancellation closes owned per-stream clients once and cancels only
subscriptions on an injected borrowed client. Pass `streamClientFactory` when
an injected client needs a separate transport per stream. A valid
`speech.audio.done` completes SSE and releases the transport promptly; later events
are ignored. Unexpected EOF before that event is a `StreamException`; no consumed
audio is replayed.
HTTP exceptions keep their subtype/message/body/status/request ID/retry context
and expose original response bytes/headers through `cause` (`http.Response`).
Speech exception diagnostics and enabled built-in body logging redact request
text/instructions/voice references and returned audio; explicit caller data remains
available. Other resources retain their previous diagnostic policies.

See the [offline speech example](example/speech_streaming_example.dart) and the
[official sunset notice](https://developers.openai.com/api/docs/deprecations).
The January 6, 2027 notice lists TTS models/snapshots and recommends a Realtime
workflow; it does not separately list the mini-TTS alias. No automatic cross-endpoint
model substitution is performed. The January 20, 2027 legacy
Audio/Realtime/transcription snapshot sunset is a separate family-specific
migration. The February 26, 2027 file-transcription sunset has its own specialist
output/translation constraints.

<a id="upcoming-structured-monitoring-errors"></a>

### 3) structured monitoring errors

`ErrorEvent.code` is now `String?`, matching the nullable OpenAI SSE field.
Update code that assumes every streamed error has a code:

```dart
// Before
final String code = event.code;

// After
final String? code = event.code;
final label = code ?? 'No error code supplied'; // Application display only.
```

`ErrorEvent.toJson()` now emits flat SSE fields. Code that reads the previous
nested `error` output should use the top-level keys:

```dart
// Before
final wire = event.toJson();
final message = (wire['error'] as Map<String, dynamic>)['message'];

// After
final wire = event.toJson();
final message = wire['message'];
final code = wire['code']; // May be null.
```

Canonical SSE errors require `message`, `sequence_number`, and nullable `code`
and `param`. New constructors emit the nullable keys; parsed legacy flat or
nested input may omit them or the sequence. Explicit presence flags preserve
those receive-only omissions without inventing a code or message. Supplied
wrong types still fail. Nested legacy input normalizes to flat output. Optional
beta `agent` preserves absence versus explicit null. SSE future fields remain
opaque JSON; the SSE schema does not declare typed misalignment or headers.

Failed `ResponseError` has its own canonical `code`/`message` shape with optional
`misalignment`; serialization no longer invents `type` or `param`. Existing const
constructor calls and the legacy `type` getter (default `'error'`) remain
available. Absent legacy type stays omitted on the wire; explicit `type: null`
normalizes to `'error'` with `hasType: true`. Legacy omitted/null codes, legacy type/param and future code strings
remain documented receive-only compatibility. Nonnull code/param values imply
presence; clear both a nullable value and its presence flag to omit a key.

`ResponsesMisalignmentDetails` and `ResponsesMisalignmentSteer` now live in a
shared model file. Public names, const constructors, and imports from the old
WebSocket server-event file remain compatible through re-exports. Parsed future
JSON is deeply immutable; direct const collections remain caller-owned.

Fresh nested WebSocket/error/agent replacements discard the previous child's
future metadata. Use a detail, steer or error payload's own `copyWith` to retain its
metadata, or explicitly supply parent `rawJson` when intentionally overriding
future fields. AgentTag holds typed fields only: replacing `agent`, even with
`agent.copyWith`, drops future agent keys stored by the parent. Omit the `agent`
argument to retain those keys, or explicitly supply parent `rawJson`. Clearing a known typed field removes stale raw values.

HTTP failures expose `ApiException.misalignment` without changing exception
subtype, status, code, request ID, raw body or retry classification. Malformed
optional HTTP details are ignored; failed-response and WebSocket DTO details
validate strictly. Default monitoring diagnostics redact sensitive values while
original fields remain readable. Review tokens and steer messages are passive
investigation data: they do not trigger retry, replay, tool execution or a
continuation. See the [offline monitoring example](example/monitoring_errors_example.dart).

<a id="upcoming-typed-injection-events"></a>

### 4) typed injection events

`response.inject.created` and `response.inject.failed` now produce
`ResponseInjectCreatedEvent` and `ResponseInjectFailedEvent` from the sealed
WebSocket dispatcher, rather than `UnknownResponsesServerEvent`. Existing class
names, constructors and legacy import paths remain available. Update exhaustive
switches alongside the existing steering variants:

```dart
// Before
final kind = switch (message) {
  ResponsesStreamEvent() => 'response',
  ResponsesErrorEvent() => 'error',
  ResponsesSteerAcceptedEvent() => 'steering queued',
  ResponsesSteerPendingEvent() => 'steering pending',
  ResponsesSteerFailedEvent() => 'steering failed',
  UnknownResponsesServerEvent() => 'future',
};

// After
final kind = switch (message) {
  ResponsesStreamEvent() => 'response',
  ResponsesErrorEvent() => 'error',
  ResponsesSteerAcceptedEvent() => 'steering queued',
  ResponsesSteerPendingEvent() => 'steering pending',
  ResponsesSteerFailedEvent() => 'steering failed',
  ResponseInjectCreatedEvent() => 'injection committed',
  ResponseInjectFailedEvent() => 'injection uncommitted',
  UnknownResponsesServerEvent() => 'future',
};
```

`ResponseInjectFailedEvent.input` is now raw `List<Object?>` instead of
`List<Item>`. Parsing preserves exact nested finite JSON, including future fields,
without coercing uncommitted data through the narrower Item decoder. Direct
legacy constructor lists of Items still serialize, but readers must validate raw
values before choosing to continue:

```dart
// Before
final wire = failure.input.map((item) => item.toJson()).toList();

// After
final wire = failure.input.map((value) {
  if (value is! Map<String, dynamic>) {
    throw StateError('Uncommitted input is not an item object');
  }
  return value;
}).toList();
// Validate call IDs/output against saved results before an explicit create.
final input = ResponseInput.fromOutputItems(wire);
```

The returned array is reporting data, not a guarantee that every value is valid
new input. Do not automatically resend it. Wait for response completion and all
injection acknowledgments; only explicitly continue known uncommitted results on
the original lane. Accepted or delivery-unknown input must not automatically
replay, and tool execution must not repeat.

Known injection frames now validate required fields/discriminators contextually.
On injection acknowledgments, a supplied `stream_id: null` is invalid; omit the key instead.
`copyWith(streamId: null)` still clears the optional field. Outbound input enforces
the existing canonical 16,384-item maximum without a new minimum or narrower
allowlist. The existing Item codec's legacy subtype/extra-field behavior remains
unchanged and does not guarantee full input-union parity.

`ResponseInjectError.code` retains its enum API. New `rawCode` preserves future
strings; `rawCode ?? code.toJson()` gives the effective wire code. The canonical
schema still declares only `response_already_completed` and `response_not_found`;
unknown string preservation is explicit forward tolerance. Replacing `code` via
copyWith clears a previous raw override unless one is explicitly supplied, and
conflicting overrides fail serialization. Parsed error/acknowledgment future
metadata survives typed copies; payload-bearing diagnostics are redacted.

Replaced nested identity/error/required-input objects now reconcile their own
raw metadata with the parent envelope, including the existing steering variants.
A scalar child copy such as `event.error.copyWith(message: ...)` retains its
future fields; an explicit raw clear or fresh complete child replacement removes
old child-owned metadata instead of resurrecting it from the parent. Replacing a
required-input list respects the supplied stub values/order. An explicitly
supplied parent `rawJson` override retains priority.

`inject` and `sendInject` are additive, beta-only methods. The existing HTTP beta
query behavior, SSE dispatcher and connection send/create/steer signatures remain
available. No automatic tool runner, continuation or replay is introduced.

<a id="upcoming-typed-steering-events"></a>

### 5) typed steering events

`ResponsesServerEvent.fromJson` now dispatches `response.steer.accepted`,
`response.steer.pending` and `response.steer.failed` to their typed variants.
These previously appeared as `UnknownResponsesServerEvent`. Update casts and
exhaustive switches over the sealed WebSocket hierarchy:

```dart
// Before
final kind = switch (message) {
  ResponsesStreamEvent() => 'response',
  ResponsesErrorEvent() => 'error',
  UnknownResponsesServerEvent() => 'future',
};

// After
final kind = switch (message) {
  ResponsesStreamEvent() => 'response',
  ResponsesErrorEvent() => 'error',
  ResponsesSteerAcceptedEvent() => 'steering queued',
  ResponsesSteerPendingEvent() => 'steering waiting for saved input',
  ResponsesSteerFailedEvent() => 'steering failed',
  ResponseInjectCreatedEvent() => 'injection committed',
  ResponseInjectFailedEvent() => 'injection uncommitted',
  UnknownResponsesServerEvent() => 'future',
};
```

All variants retain the original frame through `rawJson`; typed copies preserve
future metadata. Known malformed steering frames now fail contextually rather
than appearing as future events. Unknown discriminators still preserve raw JSON.
Steering acknowledgment classes are WebSocket-only; the SSE dispatcher is unchanged.
The additive `steer` and `sendSteer` methods do not change the existing `send` or
`create` signatures. No automatic continuation create, tool execution or replay
is introduced.

<a id="upcoming-nullable-streaming-annotations"></a>

### 6) nullable streaming annotations

`OutputTextAnnotationAddedEvent.annotation` is now required nullable, matching
the canonical event schema. A supplied JSON null is valid and remains emitted;
an absent key or malformed annotation is rejected contextually. Nonnull events
retain their existing behavior. Guard dereferences of this field:

```dart
// Before
final wire = event.annotation.toJson();

// After
final annotation = event.annotation;
final wire = annotation?.toJson();
```

`copyWith(annotation: null)` now explicitly clears the value. This shared codec
correction applies to Responses SSE and the new WebSocket envelopes. The sibling
`open_responses` event receives the same correction under its own schema; see its
migration guide. Persistent WebSocket connections themselves are additive; existing
HTTP, SSE and Realtime entry points remain available.

<a id="upcoming-tool-search-fidelity"></a>

### 7) tool-search fidelity

Tool-search request and returned records now enforce their distinct wire
contracts. Writable calls require nonnull object arguments. Returned calls,
outputs and stored conversation records require their call ID (which may be null),
execution, status and payload fields. Returned call arguments are `Object?` and
always serialize, including null; writable arguments remain `Map<String, dynamic>`.
Update manual constructions and check returned argument types before indexing:

```dart
// Before
const input = ToolSearchCallItemParam(callId: 'search_1');
const call = ToolSearchCallOutputItem(
  id: 'tsc_1',
  execution: ToolSearchExecutionType.client,
);
final goal = call.arguments?['goal'];

// After
const input = ToolSearchCallItemParam(
  callId: 'search_1',
  arguments: {'goal': 'inventory'},
);
const call = ToolSearchCallOutputItem(
  id: 'tsc_1',
  callId: 'search_1', // Use null for a hosted call without a call ID.
  execution: ToolSearchExecutionType.client,
  arguments: {'goal': 'inventory'},
  status: ItemStatus.completed,
);
final arguments = call.arguments;
final goal = arguments is Map<String, dynamic> ? arguments['goal'] : null;
```

For `ToolSearchOutputItem`, supply `id`, nullable `callId`, `execution`, `tools`
and `FunctionCallOutputStatus`. For `ConversationToolSearchCallItem` and
`ConversationToolSearchOutputItem`, supply their corresponding required fields
and existing `ItemStatus`. Empty output tool lists remain valid. Optional
`createdBy` is retained on returned/stored records; beta `agent` is retained on
Responses records. Supplied null for those optional returned fields now throws a
contextual `FormatException`. Writable optional nullable metadata still accepts
null and omits it during serialization. Existing enum types and unknown-string
fallbacks are retained; missing or malformed required values are rejected.

`responses.inputItems.list` now returns `ToolSearchCallResourceItem` and
`ToolSearchOutputResourceItem` for stored search records. These new sealed `Item`
variants replace the writable parameter types in that resource path. Add cases
to exhaustive switches and update casts:

```dart
// Before
if (item is ToolSearchCallItemParam) {
  final query = item.arguments;
}

// After
if (item is ToolSearchCallResourceItem) {
  final query = item.arguments; // Object?: guard before indexing.
  if (query is Map<String, dynamic>) {
    final writable = item.toToolSearchCallItemParam();
  }
}
```

`toToolSearchCallItemParam()` throws `StateError` for non-object returned
arguments, because the writable contract cannot represent them. The output
resource's `toToolSearchOutputItemParam()` retains the complete discovered tools.
Both conversions omit returned-only creator metadata. To replay output JSON
without converting it to writable DTOs, use
`ResponseInput.fromOutputItems(rawOutputMaps)` with raw JSON maps, not typed
`OutputItem` objects.

Discovered namespace functions can use dotted names and omit optional definition
fields. Parse or serialize standalone discovered JSON using the contextual API:

```dart
// Before
final discovered = ResponseTool.fromJson(rawDiscoveredTool);
final wire = discovered.toJson();

// After
final discovered = ResponseTool.fromToolSearchOutputJson(rawDiscoveredTool);
final wire = discovered.toToolSearchOutputJson();
```

Search-item parsers and serializers already select this context automatically.
For top-level discovered functions, `parameters` and `strict` must be present but
may be null; contextual serialization supplies these keys. Nested discovered
functions keep optional keys omitted. Ordinary `NamespaceTool.fromJson` follows
the narrower request function naming rules. It now rejects empty namespace names
and empty tool lists; a required empty description remains valid. Malformed known
nested function/custom definitions fail contextually, while unknown nested tool
types are retained as `UnknownNamespaceTool`.

Existing const construction and ordinary function/custom factory signatures are
retained. Caller-supplied collections retain their previous ownership semantics;
parsed search records and definitions take recursively unmodifiable snapshots.
New value/copy contracts preserve all fields, and search diagnostics summarize
arguments, schemas and actor metadata without printing their payloads.

See the [README](README.md#how-do-i-return-client-discovered-tools) and
[offline example](example/tool_search_example.dart). This correction is
included in v11.0.0.

<a id="upcoming-compaction-progress"></a>

### 8) compaction progress

`response.compaction.compacting` now decodes to
`ResponseCompactionCompactingEvent`. Update handlers that previously identified
this discriminator through `UnknownEvent`:

```dart
// Before
bool isCompacting(ResponseStreamEvent event) =>
    event is UnknownEvent && event.type == 'response.compaction.compacting';
```

```dart
// After
bool isCompacting(ResponseStreamEvent event) =>
    event is ResponseCompactionCompactingEvent;
```

The new subtype extends the public sealed `ResponseStreamEvent` hierarchy.
Existing exhaustive switch expressions must add a
`ResponseCompactionCompactingEvent` case or a default case. Existing constructors
and request serialization stay the same.

The event requires sequence number, output index and item ID; optional beta agent
metadata rejects explicit null. Malformed known events throw contextual
`FormatException`, and future unknown event types retain their existing fallback.
Compaction progress is nonterminal and contains no summary or encrypted content.
The accumulator exposes it as `latestEvent` without changing accumulated
response, text, reasoning or status. Continue until a terminal response event.

See the [README](README.md#how-do-i-observe-compaction-progress) and
[offline example](example/compaction_progress_example.dart). The offline example
runs without an API key, large context or encrypted payload logs.

<a id="upcoming-shell-alignment"></a>

### 9) shell alignment

Returned shell DTOs now follow their required nullable keys. `ShellCallAction`
requires `timeoutMs` and `maxOutputLength` constructor arguments, and serializes
both even when null. `ShellCallOutputItem` requires a nullable `environment`
argument and always emits that key. `ShellCallOutputResultItem.status` is now
required and nonnullable; its required `maxOutputLength` always serializes too.
Update manually constructed returned items:

```dart
// Before
const call = ShellCallOutputItem(
  id: 'sh_1',
  callId: 'call_1',
  action: ShellCallAction(commands: ['pwd']),
  status: ItemStatus.completed,
);
```

```dart
// After: supply required nullable fields explicitly.
const call = ShellCallOutputItem(
  id: 'sh_1',
  callId: 'call_1',
  action: ShellCallAction(
    commands: ['pwd'],
    timeoutMs: null,
    maxOutputLength: null,
  ),
  status: ItemStatus.completed,
  environment: null,
);
const result = ShellCallOutputResultItem(
  id: 'sho_1',
  callId: 'call_1',
  status: ItemStatus.completed,
  output: [],
  maxOutputLength: null,
);
```

Direct input uses `ShellCallInputItem`, `ShellCallActionInput`,
`ShellCallOutputInputItem` and `ShellCallOutputContentInput`. Input IDs, status and
limits remain optional nullable and normalize null to omission. Definition and
input environment use `ShellToolEnvironment`; direct input rejects
`container_auto`, permitting local skills or container reference. Returned
`ShellEnvironment` stays separate, with a local shape without skills. Returned
input listings and stored conversation items retain their required IDs, status,
nullable keys and creator metadata, and expose typed input conversion helpers.
Those helpers intentionally omit returned-only `created_by`, including creators
on output content. Returning local results should preserve the original call ID
and the supplied output limit against the latest response ID.

Known malformed parsers now throw contextual `FormatException`, including missing
required nullable keys. New optional nonnull `created_by` and stream beta agent,
obfuscation and stdout/stderr members reject supplied null. Existing output DTO
agent-null tolerance remains; new returned input-list/conversation agents reject
null, while writable input agents accept it. Omitted/null nullable environment or
caller inputs normalize to omission. Future environment/outcome objects retain
immutable raw JSON; `container_auto` is rejected as a returned environment.

Existing const constructors and caller-owned collections stay compatible where
the returned model already exposed them; keep those lists stable while used as
map/set keys. New collection-bearing models and parsed lists take immutable
snapshots. Safe diagnostics summarize commands, stdout/stderr, creator/agent
metadata, padding and skill paths/descriptions instead of printing payloads.

`ResponseTool.shell()` still works without configuration; its new environment and
allowed-caller arguments are optional. `ResponseToolChoice.shell()` adds canonical
forced choice. See the [README](README.md#how-do-i-configure-hosted-shell-and-return-local-results)
and [offline example](example/shell_tools_example.dart) for hosted settings, local
results and all five typed stream events without API calls or command execution.

<a id="upcoming-ga-web-search-alignment"></a>

### 10) GA web-search alignment

`ResponseTool.webSearch()` and `WebSearchTool()` now default to GA
`web_search`. Existing explicit preview types keep their wire values. Select
preview explicitly if your application depends on its behavior:

```dart
// Before: the default selected preview search.
const preview = WebSearchTool();
```

```dart
// After: opt into preview explicitly, or use the new GA default.
const preview = WebSearchTool(type: 'web_search_preview');
final ga = ResponseTool.webSearch();
```

All four definition types remain supported, including dated GA
`web_search_2025_08_26` and dated preview `web_search_preview_2025_03_11`.
`ResponseToolChoice.webSearch()` selects GA; its explicit preview choices stay
preview. GA-only filters, external access, return budgets and image settings are
rejected on preview definitions rather than implying the service honors them.

`WebSearchCallOutputItem.status` and `ConversationWebSearchCallItem.status` now
use `WebSearchCallStatus?` instead of `ItemStatus?`. Update constructors and status
comparisons to the web-search enum, which also represents `searching` and `failed`:

```dart
// Before
const call = WebSearchCallOutputItem(
  id: 'ws_1',
  status: ItemStatus.completed,
);
```

```dart
// After
const call = WebSearchCallOutputItem(
  id: 'ws_1',
  status: WebSearchCallStatus.completed,
);
final completed = call.status == WebSearchCallStatus.completed;
```

Absent/null status and beta agent metadata remain accepted and normalize to
omission. Unknown status values use the existing enum fallback convention.
New `WebSearchCallItem` supports typed input history; output and conversation
`toWebSearchCallItem()` helpers retain actions, results, IDs, status and agent.

Direct known parsers now report contextual `FormatException` for malformed IDs,
types, controls and nested actions/results. Omit optional nonnull JSON members
instead of supplying null; `copyWith(field: null)` removes a nullable Dart field.
Nullable filters, location and their supported members keep null-to-omission
normalization. Empty filters remain `{}`; an empty approximate location retains
the established `{'type': 'approximate'}` normalization.

Block lists, return budgets, GA image controls/results and forced GA choice follow
the official guide ahead of the canonical schema. Optional image thumbnail and
caption accept null and normalize to omission as a client compatibility choice.
Future actions/results retain immutable raw JSON. See the
[README](README.md#how-do-i-filter-web-search-and-inspect-image-results) for model
limitations and the [local REST/SSE example](example/web_search_controls_example.dart)
for a runnable demonstration without API calls.

<a id="upcoming-responses-reasoning-configuration-updates"></a>

### 11) Responses reasoning configuration updates

This addition keeps existing `ReasoningConfig` requests unchanged. Use
`ConfigurationUpdateItem(reasoning: ConfigurationUpdateReasoning(...))` in the
input history to change subsequent effort while keeping request-level effort
stable. The update object supports only effort, so summary, context, and mode
remain on request-level `ReasoningConfig`.

Responses input listings use `ConfigurationUpdateItemResponse`, and stored
conversation items use `ConversationConfigurationUpdateItem`. Both require an
ID; their `toConfigurationUpdateItem()` helpers preserve it for input replay.
Input IDs and reasoning effort accept null and normalize it to omitted JSON.
Supplied null reasoning is rejected; use `copyWith(reasoning: null)` to omit it.
An empty reasoning object remains `{}`.

See the [README](README.md#how-do-i-change-reasoning-effort-during-a-conversation)
for supported modes and history restrictions, and the
[local example](example/configuration_updates_example.dart) for successive updates
without API calls. Existing request construction remains valid, but exhaustive
switches over `Item` and `ConversationItem` must handle the new variants.

The reasoning update types add variants to existing sealed hierarchies.
Exhaustive `Item` switches must handle both `ConfigurationUpdateItem` and
`ConfigurationUpdateItemResponse`; exhaustive `ConversationItem` switches must
handle `ConversationConfigurationUpdateItem`. Add the corresponding arms, or an
intentional default branch when the application supports future item types:

```dart
String describeItem(Item item) => switch (item) {
  ConfigurationUpdateItem() => 'reasoning update input',
  ConfigurationUpdateItemResponse() => 'returned reasoning update',
  _ => 'other item',
};

String describeStoredItem(ConversationItem item) => switch (item) {
  ConversationConfigurationUpdateItem() => 'stored reasoning update',
  _ => 'other stored item',
};
```

---

<a id="upcoming-responses-async-tool-alignment"></a>

### 12) Responses async-tool alignment

Function/custom definitions, their calls and conversation call items now support
optional `async`. Existing construction remains valid. Omitting the flag preserves
server behavior; `false` and `true` serialize explicitly. Newly parsed `async`
rejects explicit JSON null and non-booleans. Use `copyWith(async: null)` to remove
it from a Dart model instead of emitting an invalid null wire value.

```dart
final tool = ResponseTool.function(name: 'get_weather', async: true);
final synchronous = tool.copyWith(async: false);
final unspecified = tool.copyWith(async: null);
```

`ResponseTool.custom(...)` is an additive convenience factory, and
`CustomToolCallInputItem` provides typed input replay. Existing output
`CustomToolCallItem` retains its name. Its `toCustomToolCallInputItem()` conversion
preserves input-supported fields and drops output-only status/createdBy.
Function-call replay now retains agent and async metadata as well as existing
call/namespace/caller/status fields. Conversation call models retain caller,
namespace, creator and beta agent metadata with complete optional-field copies;
existing custom id/status tolerance stays compatible.

Copies of definitions/calls include every old/new field. Function parameter/output
schemas and custom format maps now compare/hash by deep JSON contents; independent
equal nested schemas compare equal. Constructors remain const and retain existing
caller-owned maps/lists. Keep those collections stable while models are map/set
keys. Diagnostics summarize opaque arguments/input/descriptions/schema/grammar
instead of printing payloads. Malformed direct definition/call JSON now reports
contextual FormatException for missing/invalid required names, strings or types;
existing optional-field null tolerance remains unchanged.

Application code runs the tools and returns results on their original call IDs
against the latest response ID. Supported-model/direct-call/parallel restrictions
are described in the [README](README.md#how-do-i-use-async-function-and-custom-tools).
No automatic job runner or Responses WebSocket transport is introduced here.
The [local example](example/async_tools_example.dart) executes without an API key
or external requests.

---

`CustomToolCallInputItem` adds another variant to the pre-existing sealed `Item`
hierarchy. Add a case to exhaustive input/replay switches; the existing returned
`CustomToolCallItem` remains a distinct output type. A default branch is an
alternative when your application deliberately accepts other item types:

```dart
String describeCustomInput(Item item) => switch (item) {
  CustomToolCallInputItem() => 'custom tool call input',
  _ => 'other item',
};
```

---

<a id="upcoming-image-model-selection-alignment"></a>

### 13) image model selection alignment

`ImageGenerationRequest` and multipart `ImageEditRequest` now require a nonnull
`model`. Pass an explicit model to generation, multipart editing, and their
streaming variants. Raw string IDs remain supported; no default or model allowlist
is introduced. `ImageEditJsonRequest.model` stays optional/nullable, and null is
omitted so the server can apply its separate `gpt-image-2.5-sunburst` default.

```dart
// Before: the model could be omitted.
const request = ImageGenerationRequest(prompt: 'A red circle');
```

```dart
// After: select a model explicitly.
const request = ImageGenerationRequest(
  model: ImageModels.gptImage25Flare,
  prompt: 'A red circle',
);

final edit = ImageEditRequest(
  model: ImageModels.gptImage25Sunburst,
  image: imageBytes,
  imageFilename: 'source.png',
  prompt: 'Add a blue outline',
);

// JSON edits retain their distinct omission contract.
const jsonEdit = ImageEditJsonRequest(
  images: [ImageReference.file('file-source')],
  prompt: 'Add a blue outline',
);
```

Generation `fromJson` requires string model/prompt and rejects missing, null, or
wrong types with contextual FormatException. Existing optional-field parsing stays
compatible. `copyWith(model: null)` now retains the required model, matching other
required-field copies; use a string to replace it. Optional fields still support
explicit nullable clearing.

Multipart-edit equality/hash now include source and mask byte contents along with
all metadata. Equal filenames/prompts/options alone no longer make different
images equal. Constructor/copy buffer ownership remains unchanged; copy bytes
before modifying them when an independent buffer is needed. Keep byte contents
unchanged while requests are used as map/set keys. Diagnostics summarize bytes
and opaque text instead of dumping them. Multipart serialization continues
at the resource boundary; no JSON encoding of upload bytes is invented.

Use current GPT image models for OpenAI requests; the official reference marks
DALL-E 2/3 retired May 12, 2026. Legacy identifiers and variation surfaces remain
available for compatibility without claiming retired OpenAI service availability.
See [the local model-selection example](example/image_model_selection_example.dart),
which runs without a key, network access, or API cost.

---

<a id="upcoming-retry-guidance-alignment"></a>

### 14) retry guidance alignment

Structured HTTP 429 billing, spend, and quota errors now stop automatic retries:
`credit_balance_exhausted`, `organization_spend_limit_exceeded`,
`project_spend_limit_exceeded`, `organization_usage_limit_exceeded`, and
`insufficient_quota`, or error type `insufficient_quota`. Update the relevant
credits or limits before resending. Classification uses code/type independently
of message text and other malformed fields. Unknown/malformed provider errors
retain the existing transient 429 fallback.

Valid server retry hints are minimum delays. A hint above twice
`RetryPolicy.maxDelay` now returns the original response/error immediately, rather
than clamping the hint and replaying too early. Hints within that bound keep the
initial minimum, retry budget, positive jitter, and cancellation behavior. The
policy still retries regular cloneable requests only; 5xx/timeouts/connections
remain limited to idempotent methods. POST overload errors and streaming/multipart
requests are not automatically replayed.

`InternalServerException` gains optional `retryAfter`, including for HTTP 503.
Rate-limit and internal-server exceptions expose the complete parsed duration on
JSON and pre-stream HTTP errors, including multipart image streams. No output is
replayed after a stream has started. Past HTTP dates now expose Duration.zero;
negative numeric hints are ignored instead of clamped or exposed as negative.
Malformed or non-JSON pre-stream errors now retain the status-specific exception
class and any valid structured metadata, rather than falling back to a generic
ApiException and losing the hint.

All retry/error paths share header parsing. Valid `retry-after-ms` takes
precedence; invalid values fall back to `Retry-After` seconds or HTTP dates.
Finite nonnegative fractional values round up to microseconds for metadata;
scheduled waits round up to milliseconds to avoid timer truncation. Header names
are case-insensitive. Unrepresentable values above 2^53−1 microseconds are invalid
on every platform; no shorter clamped delay is invented.

Applications that implement their own retries should disable built-in retries
with `RetryPolicy(maxRetries: 0)` or account for the attempts already made. Inspect
quota code/type before retrying, defer long hints without shortening them, and
check whether a non-idempotent operation already took effect before resubmission.
No new total deadline or timeout configuration is introduced. Exception identity,
constructors, existing metadata, and no-hint diagnostics remain compatible.

See [the local retry example](example/retry_guidance_example.dart), which runs
without API access or cost.

---

<a id="upcoming-chat-audio-alignment"></a>

### 15) Chat audio alignment

Assistant messages gain optional `audio`, with distinct `ChatAudioReference`
(ID-only request reference) and `ChatCompletionAudio` (required ID, base64 data,
transcript, expiry). `ChatCompletion.audio` returns audio from the first choice.
Generic assistant parsing accepts either shape; ChatChoice response parsing
requires complete output when audio is present. Request/response outer audio
accepts null, but complete members reject missing/null/wrong types.

Actual Chat request serialization sends only the audio ID when replaying a
returned message. Existing provider reasoning fields keep their previous request
serialization; `toApiJson()` remains the explicit method that omits them.
ChatChoice response serialization now emits required `content: null` for
messages without text; generic/request serialization still omits absent content.

`ChatDelta.audio` uses `ChatAudioDelta`, whose four members are independently
optional. Empty strings, zero expiry, and an empty object remain supplied values.
The delta audio object and supplied members reject parsed null/wrong types,
following the canonical schema; Python generated delta types are more permissive.
Nullable constructors/copies still clear by omission.

Accumulators preserve audio separately per choice. Existing text-only final
conversion is unchanged. `toChatCompletion()` now throws `StateError` if any
choice has seen audio but lacks one of its complete fields. Previously that audio
was silently dropped. Inspect `accumulator.audio` or per-choice audio snapshots
and check `isComplete` before conversion:

```dart
if (accumulator.audio case final audio?) {
  if (audio.isComplete) {
    final complete = accumulator.toChatCompletion().audio;
  } else {
    // Retain the partial snapshot or report interruption.
  }
}
```

For multiple choices, check each choice's audio. Data/transcript append opaquely
and independently; supplied ID/expiry replace earlier values. Final conversion
can infer `stop` for a complete audio output only when the last processed choice
delta is a pure expiry-only update and no explicit finish reason exists. Later
nonnull deltas invalidate that marker; null/absent deltas and usage-only chunks
preserve it. Raw events and partial snapshots retain wire finish metadata.

Parsed missing/null choice deltas and null provider reasoning keys now serialize
as supplied, preserving this finish-inference behavior through event round trips.
Future/legacy outer delta keys are retained opaquely and inhibit inference as in
the official Node client; this does not add legacy function-call accumulation.
Explicit copy clearing removes known optional fields by omission.

ChatCompletion and ChatChoice equality/hash now include every field, including
choices, audio, finish reasons, logprobs, usage, and provider metadata. Chunks with
parsed provenance that affects finalization also compare distinctly. Const
constructors and existing caller collection ownership remain available.
Compare IDs explicitly if identifier-only equality is needed. Accumulated choice,
tool-call, reasoning, and logprob lists are readonly captured snapshots; use
`copyWith` or copy a list before modifying it.

See [the runnable example](example/chat_audio_example.dart).

---

<a id="upcoming-chat-usage-and-stream-obfuscation-alignment"></a>

### 16) Chat usage and stream-obfuscation alignment

Chat usage gains optional prompt `cacheWriteTokens`, `imageTokens`, and
`textTokens`, plus completion `textTokens`. Streams preserve these on the final
usage-only chunk when `StreamOptions(includeUsage: true)` is requested; its
`choices` list is empty. Use `event.textDelta` or `choices?.firstOrNull` rather
than unconditionally accessing `.first`.

`StreamOptions.includeObfuscation` now controls padding, and
`ChatStreamEvent.obfuscation` preserves it as metadata. Omission keeps server
defaults, false is sent explicitly, and an empty returned string remains present.
Padding does not enter accumulated output. The shared options flag also
serializes on Responses requests; `includeUsage` remains Chat-specific.

The six new fields are optional but nonnull when supplied in JSON. Parsing rejects
explicit null or the wrong type in the four new counters, `include_obfuscation`,
and event `obfuscation`. Omit them instead. Nullable constructor values and
`copyWith(...: null)` still clear by omission. Older completion counts, detail
objects, request `include_usage`, and provider fields retain their existing null
compatibility; embedding usage continues to work without completion counts.

Stream events now compare all fields, including content, usage, and padding.
Choice finish reasons/logprobs, tool-call delta type/function, and nested logprob
bytes/alternatives also participate in equality/hash. Chunks with the same
ID/timestamp but different data can now be distinct map/set keys. Const
constructors remain available, and caller-owned collections stay mutable; avoid
mutating a model used as a map/set key. New copies support explicit nullable
clearing and empty list replacements.

See [the streaming example](example/streaming_example.dart).

---

<a id="upcoming-cache-controls-and-diagnostics-alignment"></a>

### 17) cache-controls and diagnostics alignment

Responses creation now uses the distinct `ResponsePromptCacheOptionsParam`,
which adds `comparisonResponseId` and `prewarm` alongside mode/TTL. Replace the
old constructor in Responses requests:

Before:

```dart
const request = CreateResponseRequest(
  model: 'gpt-6-luna',
  input: ResponseInput.text('Hello'),
  promptCacheOptions: PromptCacheOptionsParam(ttl: PromptCacheTtl.minutes30),
);
```

After:

```dart
const request = CreateResponseRequest(
  model: 'gpt-6-luna',
  input: ResponseInput.text('Hello'),
  promptCacheOptions: ResponsePromptCacheOptionsParam(
    ttl: PromptCacheTtl.minutes30,
  ),
);
```

Chat and compaction continue using the narrower `PromptCacheOptionsParam`.
Returned `PromptCacheOptions` is a separate echo type with required mode/TTL and
optional comparison ID; `prewarm` is request-only. Responses can now return typed
`promptCacheDiagnostics`. Read streamed diagnostics from the completed event.
Unknown diagnostic variants preserve immutable raw JSON; future miss reasons
retain their exact strings. Diagnostic token estimates differ from usage counts.

Parsing now rejects present-null `mode`/`ttl` in either request-options type,
present-null `prewarm`, present-null Responses creation options, and present-null
new Chat options/Response diagnostics. Omit these fields instead; constructors
and `copyWith(...: null)` omit optional values. `comparison_response_id: null`
is accepted and normalizes to omission. Compaction options remain nullable,
and existing returned `Response.promptCacheOptions: null` remains accepted for
provider compatibility. These are deliberate boundary-specific contracts.

Responses creation also gains optional deprecated `promptCacheRetention`.
Retention is a maximum policy and modern TTL is a minimum lifetime; do not
substitute them automatically. Neither is sent by default.

Chat request equality/hash now includes every field, including provider options,
cache settings, and content-based collections. Requests with different settings
that previously compared equal can now be distinct map/set keys. Nested JSON
schemas and metadata compare deeply and hash independently of map insertion
order. Existing const constructors remain available; caller-owned collections
remain mutable, so avoid mutating a model used as a map/set key. Only unknown
cache diagnostic payloads take recursively immutable snapshots.

See [the runnable example](example/prompt_cache_example.dart).

---

<a id="upcoming-cache-retention-wire-correction"></a>

### 18) cache-retention wire correction

`PromptCacheRetention.inMemory.value` and `toJson()` now return `in_memory`,
matching the current API. Enum names and constructors are unchanged. Both
`in_memory` and legacy `in-memory` inputs parse as `inMemory`; reserialization
always uses the underscore spelling. `h24` remains `24h`, and unrecognized values
retain the existing `unknown` fallback.

Update code or persisted-JSON assertions that compare the old wire spelling:

Before:

```dart
final isInMemory = json['prompt_cache_retention'] == 'in-memory';
```

After:

```dart
final retention = switch (json['prompt_cache_retention']) {
  final String value => PromptCacheRetention.fromJson(value),
  _ => null,
};
final isInMemory = retention == PromptCacheRetention.inMemory;
```

Chat requests, returned Responses, and compaction use the same shared mapping.
Responses creation now also accepts this deprecated control; modern cache
controls and diagnostics are described above. Use `h24` for GPT-5.5 and newer models; their
documented retention policy does not support `inMemory`.

The API marks this existing retention control deprecated in favor of
`prompt_cache_options.ttl`; modern controls are implemented in
[#322](https://github.com/davidmigloz/ai_clients_dart/issues/322). Retention expresses
a maximum policy, while TTL expresses a minimum lifetime, so do not substitute
one for the other automatically. This correction preserves the existing control.

---

<a id="upcoming-container-configuration-corrections"></a>

### 19) container configuration corrections

These targeted breaking fixes align container configuration with the current API.
The minimum Dart SDK remains 3.12.

#### Replace integer memory values and allowed-host names

Before:

```dart
const container = CodeInterpreterContainerAuto(
  memoryLimit: 4096,
  networkPolicy: ContainerNetworkPolicyAllowlist(
    allowedHosts: ['api.example.com'],
  ),
);
```

After:

```dart
final container = CodeInterpreterContainerAuto(
  memoryLimit: ContainerMemoryLimit.gb4,
  networkPolicy: ContainerNetworkPolicyAllowlist(
    allowedDomains: ['api.example.com'],
  ),
);
```

Use `gb1`, `gb4`, `gb16`, and `gb64` for the current `1g`, `4g`, `16g`, and `64g`
wire values. Legacy 1024/4096/16384/65536 MB map to those presets. The previously
documented 512/2048/8192/32768 sizes have no corresponding current tier; choose a
supported tier explicitly. The open `ContainerMemoryLimit('...')` constructor
preserves future values without silently resizing them.

Allowlist JSON now uses `allowed_domains`. Update persisted old JSON and code
using the `allowedHosts` constructor parameter/property. Positional
`ContainerNetworkPolicy.allowlist(['api.example.com'])` calls remain valid.
Optional `domainSecrets` use typed `ContainerNetworkPolicyDomainSecret` values.

#### Supply a name and handle response expiration separately

`CreateContainerRequest` requires `name`. It gains optional memory, network policy,
and typed skills. Request expiration still uses `ContainerExpiration` with required
anchor/minutes. Returned `Container.expiresAfter` now uses
`ContainerExpirationInfo`, whose anchor and minutes can independently be absent:

```dart
final minutes = returnedContainer.expiresAfter?.minutes;
if (minutes != null) {
  print('Expires after $minutes minutes of inactivity.');
}
```

Do not pass response expiration information directly into a creation request;
construct `ContainerExpiration` only when both required values are available.
Returned network policy uses `ContainerNetworkPolicyInfo`; allowed domains can be
absent and secret values are not returned.

JSON parsing rejects malformed required fields, unexpected list object types,
and expiration anchors other than `last_active_at`. Optional response expiration
members may be omitted independently, including an empty object.

#### Replace const collection models and identity-based comparisons

Creation requests, automatic configurations, allowlists, and container lists now
snapshot their supplied lists, so their constructors are nonconst. Remove outer
`const` where needed; scalar memory presets and other scalar values remain const.
Collections are unmodifiable; replace them through `copyWith`, including empty
lists, or clear optional fields with explicit null.

Container/request/list equality now compares full values rather than only an ID,
name, or list length. Use `container.id` explicitly when application logic needs
identity across different snapshots of the same container.

---


## Migrating from v9.x to v10.0.0

v10.0.0 adds GPT Image 2.5 and custom image resolutions. `ImageSize` becomes a value class, and `ImageQuality` gains two variants; code using enum-only size APIs or exhaustive switches needs updating. The minimum Dart SDK remains 3.12.

### 1) Replace enum-only image-size APIs

`ImageSize` is now an immutable value class so it can represent custom resolutions. Existing constants such as `ImageSize.size1024x1024`, `ImageSize.auto`, and the preset list `ImageSize.values` remain available. Use `const ImageSize.custom('1536x864')` for other sizes and `toJson()` for the API wire value.

Replace enum-name lookups with wire-value parsing or an existing named constant:

```dart
// Before (v9.x): enum-name lookup.
final size = ImageSize.values.byName('size1024x1024');
```

```dart
// After (v10.0.0): parse the API wire value.
final size = ImageSize.fromJson('1024x1024');
const customSize = ImageSize.custom('1536x864');
```

`index`, `name`, `values.byName`, and generic `Enum` constraints are no longer available. Define application-specific ordering or labels explicitly, and add a fallback to previously exhaustive size switches. `fromJson` now preserves unrecognized sizes instead of returning `ImageSize.unknown`.

### 2) Handle the new image-quality values

`ImageQuality` adds `xhigh` and `max`. Add both branches to exhaustive quality switches, or retain a fallback for values your application does not handle specially.

### 3) Update your pubspec

```yaml
dependencies:
  openai_dart: ^10.0.0
```

Run `dart pub get` and update image-size and quality code as described above. Flutter projects should use `flutter pub get`.

---

## Migrating from v8.x to v9.0.0

v9.0.0 raises the minimum Dart SDK from 3.9 to 3.12. Applications and packages using Dart 3.9–3.11 must upgrade their toolchain before adopting this release.

### 1) Upgrade the Dart or Flutter SDK

Use Dart 3.12 or later. For Flutter projects, use a Flutter SDK that bundles Dart 3.12 or later; check the bundled version with `flutter --version`.

### 2) Update your pubspec

Before:

```yaml
environment:
  sdk: ">=3.9.0 <4.0.0"

dependencies:
  openai_dart: ^8.1.0
```

After:

```yaml
environment:
  sdk: ">=3.12.0 <4.0.0"

dependencies:
  openai_dart: ^9.0.0
```

Run `dart pub get` and your tests after updating. Flutter projects should use `flutter pub get` and `flutter test`.

---

## Migrating from v7.x to v8.0.0

v8.0.0 modernizes the transcription surface for the GPT-Transcribe generation. **Most users will not need to make any changes** — the primary rename ships with a deprecated typedef, and the other changes only affect code that reads specific response/event fields.

### 1) `TranscriptionResponseFormat` renamed to `AudioResponseFormat`

The enum is renamed and gains `diarizedJson` and `unknown` members. A deprecated typedef keeps existing code compiling.

```dart
// Before
responseFormat: TranscriptionResponseFormat.json

// After (typedef still works, but is deprecated)
responseFormat: AudioResponseFormat.json
```

### 2) `TranslationRequest.responseFormat` now uses `TranslationResponseFormat`

The spec defines a separate 5-value enum for translations (without `diarized_json`), so `TranslationRequest.responseFormat` no longer accepts `TranscriptionResponseFormat`/`AudioResponseFormat`.

```dart
// Before
TranslationRequest(responseFormat: TranscriptionResponseFormat.text, ...)

// After
TranslationRequest(responseFormat: TranslationResponseFormat.text, ...)
```

### 3) `TranscriptionVerboseResponse.task` is now `String?`

`task` is not a declared spec property and servers may omit it, so the field is now nullable instead of required.

### 4) `InputAudioTranscriptionCompletedEvent.usage` is now typed

`usage` changed from `Map<String, dynamic>?` to a typed `TranscriptUsage?` union.

```dart
// Before
final total = (event.usage?['total_tokens'] as int?) ?? 0;

// After
final total = switch (event.usage) {
  TranscriptTextUsageTokens(:final totalTokens) => totalTokens,
  _ => 0,
};
```

### 5) Multipart array encoding for `timestamp_granularities`

Multipart array fields are now encoded as bracket-repeated keys (`timestamp_granularities[]`) instead of indexed keys (`[0]`/`[1]`), matching the OpenAI API and `openai-python`. This is not a Dart API change, but affects anyone snapshot-testing raw request bytes.

---

## Migrating from v6.x to v7.0.0

**Most users will not need to make any changes.** v7.0.0 syncs to the latest OpenAI spec and is otherwise additive (reasoning context mode, MCP tunnel/connector addressing, `reasoning`/`truncation` surfaced on responses). The single breaking change is confined to `McpTool.serverUrl`.

### 1) `McpTool.serverUrl` is now nullable

To express the spec's `server_url` / `connector_id` / `tunnel_id` one-of, `McpTool.serverUrl` is now optional (`String?`) instead of a required `String`. Existing code that always passed `serverUrl` continues to compile and behave the same — only callers that *read* `McpTool.serverUrl` must now handle `null`.

```dart
// Before — serverUrl required, getter non-nullable
final tool = McpTool(serverLabel: 'x', serverUrl: 'https://mcp.example.com');
final String url = tool.serverUrl;

// After — provide any one of serverUrl / connectorId / tunnelId; getter is nullable
final tool = McpTool(serverLabel: 'x', tunnelId: 'tunnel_…');
final String? url = tool.serverUrl;
```

Constructing a tool via `ResponseTool.mcp(...)` with none of `serverUrl` / `connectorId` / `tunnelId` provided now throws an `ArgumentError`.

---

## Migrating from v5.x to v6.0.0

v6.0.0 migrates the **Realtime API** client to the GA shape announced with OpenAI's 2026-05-07 Voice Intelligence drop. **All breaking changes are confined to the Realtime API** (`client.realtime` / `client.realtimeSessions`) — the Chat Completions and Responses APIs are unaffected.

### 1) Audio config moved under nested `audio.{input,output}`

The flat top-level audio fields are replaced by a nested `RealtimeAudioConfig` with `input`/`output` sub-shapes, both on session config and on `createResponse(...)`.

```dart
// After (v6.0.0)
final session = RealtimeSessionCreateRequest(
  model: 'gpt-realtime-2',
  audio: RealtimeAudioConfig(
    output: RealtimeAudioConfigOutput(voice: 'alloy'),
  ),
  reasoning: RealtimeReasoning(effort: RealtimeReasoningEffort.minimal),
  parallelToolCalls: true,
);
```

### 2) Enums replaced by sealed unions / open strings

- `RealtimeAudioFormat` enum → `RealtimeAudioFormats` **sealed union** (`AudioPcm` / `AudioPcmu` / `AudioPcma` + `UnknownRealtimeAudioFormats`).
- `TurnDetection` flat class → `RealtimeAudioInputTurnDetection` **sealed union** (`ServerVad` / `SemanticVad` + Unknown fallback).
- `RealtimeVoice` enum **removed** — `audio.output.voice` is now an open `String`.

```dart
// Before — enum format
format: RealtimeAudioFormat.pcm16,
// After — sealed-union variant
format: AudioPcm(rate: 24000),
```

### 3) `SessionUpdateConfig` → `RealtimeSessionCreateRequest`

`connect(config:)` and `updateSession(...)` now take a `RealtimeSessionCreateRequest` (the same type used to create a session), replacing `SessionUpdateConfig`.

### 4) Legacy session-create methods removed → client-secret flows

`client.realtimeSessions.create()` and `createTranscription()` are removed — the legacy `/realtime/sessions` and `/realtime/transcription_sessions` HTTP endpoints reject the new payload shape. Use the client-secret flow instead (matching the official Python SDK).

```dart
// After (v6.0.0)
final response = await client.realtimeSessions.createClientSecret(
  RealtimeClientSecretCreateRequest(
    session: RealtimeSessionCreateRequest(
      model: 'gpt-realtime-2',
      audio: RealtimeAudioConfig(
        output: RealtimeAudioConfigOutput(voice: 'alloy'),
      ),
    ),
  ),
);

// Transcription sessions use the parallel method:
final t = await client.realtimeSessions.createTranscriptionClientSecret(...);
```

### 5) `RealtimeConnection.createResponse(...)` signature changed

The `modalities` / `voice` / `outputAudioFormat` / `temperature` parameters are removed and replaced by `outputModalities` / `audio: RealtimeAudioConfigOutput?` / `parallelToolCalls` / `reasoning` / `conversation` / `metadata`.

### 6) Removed fields, tightened nullability, and a lenient parser

- `RealtimeSessionCreateResponse.clientSecret` **removed** — the secret is a sibling of the session on `/realtime/client_secrets`, not nested.
- `RealtimeSession.temperature` **removed** (no longer in the spec — it was silently making `session.update` fail).
- `RealtimeSession` / `RealtimeSessionCreateResponse` nullability tightened to match the spec (`model` / `expiresAt` are nullable on the response since transcription responses omit them).
- `RealtimeEvent.fromJson` **no longer throws** on unrecognized types — it returns `UnknownRealtimeEvent`. If you relied on a thrown exception to detect unknown events, switch to checking for the `UnknownRealtimeEvent` variant.

New convenience helpers (non-breaking, but worth adopting): `RealtimeConnection.sendUserMessage(text)` and `appendAudioBytes(List<int>)` remove the manual base64/event boilerplate, and `client.realtime.connectTranslation(...)` opens the realtime translation WebSocket.

---

## Migrating from v4.x to v5.0.0

v5.0.0 realigns `FunctionCallStatus` with the OpenAI spec. The non-spec `failed` value is removed and replaced with the spec-correct `inProgress` and `incomplete` variants. Code that referenced `FunctionCallStatus.failed` was already broken at runtime — the API rejected the wire value `'failed'` with HTTP 400 — so the practical migration is to send `incomplete` and convey failure detail in the output payload itself.

### 1) `FunctionCallStatus` Enum Realigned to Spec

The enum had previously been hand-coded with an incorrect set of variants (`completed`, `failed`). The OpenAI spec defines three values: `in_progress`, `completed`, `incomplete`.

```dart
// Before (v4.x) — `failed` was rejected by the API.
enum FunctionCallStatus { unknown, completed, failed }

// After (v5.0.0) — matches the spec.
enum FunctionCallStatus { unknown, inProgress, completed, incomplete }
```

For call sites that previously sent `FunctionCallStatus.failed`, switch to `FunctionCallStatus.incomplete` and put failure details in the output payload:

```dart
// Before — server rejected this with HTTP 400.
FunctionCallOutputItem.string(
  callId: id,
  output: 'TOOL_CALL_ERROR: $message',
  status: FunctionCallStatus.failed,
);

// After
FunctionCallOutputItem.string(
  callId: id,
  output: 'TOOL_CALL_ERROR: $message',
  status: FunctionCallStatus.incomplete,
);
```

`FunctionCallStatus.completed` is unchanged. The serializer's `unknown` fallback still covers any future server-side values.

---

## Migrating from v3.x to v4.0.0

v4.0.0 adds new `ContentPart` sealed variants and changes `InputFileContent.data()` to require a `mediaType` parameter for proper data URL construction.

### 1) New `ContentPart` Sealed Variants

`FileContentPart` and `RefusalContentPart` have been added to the `ContentPart` sealed class. Exhaustive switch expressions on `ContentPart` will fail to compile until the new cases are handled.

```dart
// Before (v3.x)
switch (part) {
  case TextContentPart(): ...
  case ImageContentPart(): ...
  case AudioContentPart(): ...
}

// After (v4.0.0)
switch (part) {
  case TextContentPart(): ...
  case ImageContentPart(): ...
  case AudioContentPart(): ...
  case FileContentPart(): ...      // new — PDF/document content
  case RefusalContentPart(): ...   // new — model refusal
}
```

### 2) `InputFileContent.data()` / `InputContent.fileData()` Signature Change

These factories now require a `mediaType` parameter and automatically construct the data URL format expected by the API. Previously, raw base64 was passed directly but was rejected by the API.

```dart
// Before (v3.x)
InputFileContent.data(data: base64String)

// After (v4.0.0)
InputFileContent.data(data: base64String, mediaType: 'application/pdf')
```

### 3) `InputTokensResource.count` `toolChoice` Type Narrowed

The `toolChoice` parameter on `InputTokensResource.count` changed from `Object?` to `ResponseToolChoice?`.

```dart
// Before (v3.x)
client.responses.inputTokens.count(toolChoice: 'auto')

// After (v4.0.0)
client.responses.inputTokens.count(toolChoice: ResponseToolChoice.auto())
```

---

## Migrating from v2.x to v3.0.0

v3.0.0 replaces the `ServiceTier` enum with an extensible class, completes `ResponseError` fields, and removes `FileInputDetail`.

### 1) `ServiceTier` Enum → Extensible Class

`ServiceTier` is now a class instead of an enum. This preserves provider-specific tier values on round-trip serialization instead of mapping unknown values to a lossy `unknown` fallback.

```dart
// Before (v2.x)
switch (tier) {
  case ServiceTier.auto: ...
  case ServiceTier.unknown: ...  // lossy — original value was lost
}

// After (v3.0.0)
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
- Provider-specific tiers: `ServiceTier('batch')` now works

### 2) `ResponseError` Updated

- `ResponseError.code` changed from `String` to `String?`
- `ResponseError` constructor now requires a `type` parameter
- New `param` field added

### 3) `FileInputDetail` Removed

The `FileInputDetail` enum and `detail` parameter have been removed from `InputFileContent` and the `InputContent.fileUrl`/`fileId`/`fileData` factories.

```dart
// Before (v2.x)
InputContent.fileUrl('https://example.com/doc.pdf', detail: FileInputDetail.high);

// After (v3.0.0)
InputContent.fileUrl('https://example.com/doc.pdf');
```

---

## Migrating from v0.x to v1.0.0

This guide helps you migrate from the previous code-generated openai_dart package to the new hand-crafted v1.0.0 client.

## Overview

Version 1.0.0 is a complete rewrite with:
- Hand-crafted models (no freezed/code generation)
- Resource-based API matching official OpenAI SDKs
- Minimal dependencies
- Improved type safety with sealed classes

## Quick Migration Checklist

- [ ] Update `pubspec.yaml` to `openai_dart: ^1.0.0`
- [ ] Update client creation
- [ ] Update chat completion calls
- [ ] Update message creation
- [ ] Update streaming usage
- [ ] Remove freezed-related code

## Quick Reference

| Operation | v0.x | v1.0.0 |
|-----------|------|--------|
| **Client Init** | `OpenAIClient(apiKey: 'KEY')` | `OpenAIClient(config: OpenAIConfig(authProvider: ApiKeyProvider('KEY')))` |
| **From Env** | `OpenAIClient(apiKey: Platform.environment['OPENAI_API_KEY']!)` | `OpenAIClient.fromEnvironment()` |
| **Client Close** | `client.endSession()` | `client.close()` |
| **Chat** | `client.createChatCompletion(request: ...)` | `client.chat.completions.create(...)` |
| **Chat Stream** | `client.createChatCompletionStream(request: ...)` | `client.chat.completions.createStream(...)` |
| **Embeddings** | `client.createEmbedding(request: ...)` | `client.embeddings.create(...)` |
| **Images** | `client.createImage(request: ...)` | `client.images.generate(...)` |
| **Legacy Completions** | `client.createCompletion(request: ...)` | `client.completions.create(...)` |
| **Audio Speech** | `client.createSpeech(request: ...)` | `client.audio.speech.create(...)` |
| **Audio Transcribe** | `client.createTranscription(request: ...)` | `client.audio.transcriptions.create(...)` |
| **Fine-tuning** | `client.createFineTuningJob(request: ...)` | `client.fineTuning.jobs.create(...)` |
| **Files Upload** | `client.uploadFile(...)` | `client.files.upload(...)` |
| **Batches** | `client.createBatch(request: ...)` | `client.batches.create(...)` |
| **Models** | Not available | `client.models.list()` / `client.models.retrieve(...)` |
| **Moderations** | Not available | `client.moderations.create(...)` |
| **Response Text** | `response.choices.first.message.content` | `response.text` |
| **Tool Calls** | Manual check | `response.hasToolCalls` / `response.allToolCalls` |

## Client Creation

### Before (v0.x)

```dart
import 'package:openai_dart/openai_dart.dart';

final client = OpenAIClient(
  apiKey: 'sk-...',
);

// Or with environment
final client = OpenAIClient(
  apiKey: Platform.environment['OPENAI_API_KEY']!,
);
```

### After (v1.0.0)

```dart
import 'package:openai_dart/openai_dart.dart';

final client = OpenAIClient(
  config: OpenAIConfig(
    authProvider: ApiKeyProvider('sk-...'),
  ),
);

// Or from environment (recommended)
final client = OpenAIClient.fromEnvironment();

// Or with just API key
final client = OpenAIClient.withApiKey('sk-...');
```

### Client Cleanup

```dart
// Before (v0.x)
client.endSession();

// After (v1.0.0)
client.close();
```

### Configuration Changes

The configuration options have changed significantly:

| v0.x | v1.0.0 | Notes |
|------|--------|-------|
| `retries: 3` | `retryPolicy: RetryPolicy(maxRetries: 3)` | Default: 3 retries, 1s initial, 60s max |
| `beta: 'assistants=v2'` | *(removed)* | Handled internally |
| *(not available)* | `timeout` | Request timeout duration |
| *(not available)* | `connectTimeout` | Connection timeout duration |
| *(not available)* | `retryPolicy` | Retry policy (replaces maxRetries, retryDelay, maxRetryDelay) |
| *(not available)* | `logLevel` | Logging verbosity |
| *(not available)* | `apiVersion` | API version header |
| *(not available)* | `project` | OpenAI project ID |

```dart
// Before (v0.x)
final client = OpenAIClient(
  apiKey: 'sk-...',
  retries: 3,
  beta: 'assistants=v2',
);

// After (v1.0.0)
final client = OpenAIClient(
  config: OpenAIConfig(
    authProvider: ApiKeyProvider('sk-...'),
    timeout: Duration(seconds: 60),
    retryPolicy: RetryPolicy(
      maxRetries: 3,
      initialDelay: Duration(milliseconds: 500),
    ),
    logLevel: Level.FINE,
    project: 'proj_...',
  ),
);
```

## Chat Completions

### Before (v0.x)

```dart
final response = await client.createChatCompletion(
  request: CreateChatCompletionRequest(
    model: ChatCompletionModel.modelId('gpt-4o'),
    messages: [
      ChatCompletionMessage.user(
        content: ChatCompletionUserMessageContent.string('Hello'),
      ),
    ],
  ),
);

final text = response.choices.first.message.content;
```

### After (v1.0.0)

```dart
final response = await client.chat.completions.create(
  ChatCompletionCreateRequest(
    model: 'gpt-4o',
    messages: [
      ChatMessage.user('Hello'),
    ],
  ),
);

final text = response.text; // Convenience getter
// Or: response.choices.first.message.content
```

## Messages

### Before (v0.x)

```dart
// System message
ChatCompletionMessage.system(content: 'You are helpful')

// User message with string
ChatCompletionMessage.user(
  content: ChatCompletionUserMessageContent.string('Hello'),
)

// User message with parts
ChatCompletionMessage.user(
  content: ChatCompletionUserMessageContent.parts([
    ChatCompletionMessageContentPart.text(text: 'What is this?'),
    ChatCompletionMessageContentPart.image(
      imageUrl: ChatCompletionMessageImageUrl(url: 'https://...'),
    ),
  ]),
)

// Assistant message
ChatCompletionMessage.assistant(content: 'Hello!')

// Tool message
ChatCompletionMessage.tool(
  toolCallId: 'call_123',
  content: '{"result": 42}',
)
```

### After (v1.0.0)

```dart
// System message
ChatMessage.system('You are helpful')

// User message with string
ChatMessage.user('Hello')

// User message with parts
ChatMessage.user([
  ContentPart.text('What is this?'),
  ContentPart.imageUrl('https://...'),
])

// Assistant message
ChatMessage.assistant(content: 'Hello!')

// Tool message
ChatMessage.tool(
  toolCallId: 'call_123',
  content: '{"result": 42}',
)
```

## Streaming

### Before (v0.x)

```dart
final stream = client.createChatCompletionStream(
  request: CreateChatCompletionRequest(
    model: ChatCompletionModel.modelId('gpt-4o'),
    messages: [...],
  ),
);

await for (final event in stream) {
  final delta = event.choices.first.delta.content;
  if (delta != null) {
    stdout.write(delta);
  }
}
```

### After (v1.0.0)

```dart
final stream = client.chat.completions.createStream(
  ChatCompletionCreateRequest(
    model: 'gpt-4o',
    messages: [...],
  ),
);

await for (final event in stream) {
  stdout.write(event.textDelta ?? '');
}

// Or use extension methods:
final text = await stream.collectText();

// Or iterate text deltas only:
await for (final delta in stream.textDeltas()) {
  stdout.write(delta);
}
```

## Tools / Function Calling

### Before (v0.x)

```dart
final response = await client.createChatCompletion(
  request: CreateChatCompletionRequest(
    model: ChatCompletionModel.modelId('gpt-4o'),
    messages: [...],
    tools: [
      ChatCompletionTool(
        type: ChatCompletionToolType.function,
        function: FunctionObject(
          name: 'get_weather',
          description: 'Get weather',
          parameters: {...},
        ),
      ),
    ],
    toolChoice: ChatCompletionToolChoiceOption.tool(
      ChatCompletionNamedToolChoice(
        type: ChatCompletionNamedToolChoiceType.function,
        function: ChatCompletionFunctionCallOption(name: 'get_weather'),
      ),
    ),
  ),
);

if (response.choices.first.message.toolCalls case final calls?) {
  for (final call in calls) {
    final name = call.function.name;
    final args = call.function.arguments;
  }
}
```

### After (v1.0.0)

```dart
final response = await client.chat.completions.create(
  ChatCompletionCreateRequest(
    model: 'gpt-4o',
    messages: [...],
    tools: [
      Tool.function(
        name: 'get_weather',
        description: 'Get weather',
        parameters: {...},
      ),
    ],
    toolChoice: ToolChoice.function('get_weather'),
  ),
);

if (response.hasToolCalls) {
  for (final call in response.allToolCalls) {
    final name = call.function.name;
    final args = call.function.arguments;
  }
}
```

## Embeddings

### Before (v0.x)

```dart
final response = await client.createEmbedding(
  request: CreateEmbeddingRequest(
    model: EmbeddingModel.modelId('text-embedding-3-small'),
    input: EmbeddingInput.string('Hello'),
  ),
);

final vector = response.data.first.embedding;
```

### After (v1.0.0)

```dart
final response = await client.embeddings.create(
  EmbeddingRequest(
    model: 'text-embedding-3-small',
    input: EmbeddingInput.text('Hello'),
  ),
);

final vector = response.firstEmbedding;
// Or: response.data.first.embedding
```

## Images

### Before (v0.x)

```dart
final response = await client.createImage(
  request: CreateImageRequest(
    model: CreateImageRequestModel.modelId('dall-e-3'),
    prompt: 'A cat',
    size: ImageSize.v1024x1024,
  ),
);
```

### After (v1.0.0)

```dart
final response = await client.images.generate(
  ImageGenerationRequest(
    model: 'dall-e-3',
    prompt: 'A cat',
    size: ImageSize.size1024x1024,
  ),
);
```

## Error Handling

### Before (v0.x)

```dart
try {
  await client.createChatCompletion(...);
} on OpenAIClientException catch (e) {
  print('Error: ${e.message}');
}
```

### After (v1.0.0)

```dart
try {
  await client.chat.completions.create(...);
} on ApiException catch (e) {
  print('Error ${e.statusCode}: ${e.message}');
  print('Type: ${e.type}');
  print('Request ID: ${e.requestId}');
}

// Or catch specific exceptions:
try {
  await client.chat.completions.create(...);
} on RateLimitException catch (e) {
  print('Rate limited, retry after: ${e.retryAfter}');
} on AuthenticationException catch (e) {
  print('Invalid API key');
} on NotFoundException catch (e) {
  print('Resource not found');
}
```

### Complete Exception Hierarchy

v1.0.0 provides a comprehensive exception hierarchy:

```
OpenAIException (sealed base)
├── ApiException (base for HTTP errors)
│   ├── BadRequestException (400)
│   ├── AuthenticationException (401)
│   ├── PermissionDeniedException (403)
│   ├── NotFoundException (404)
│   ├── ConflictException (409)
│   ├── UnprocessableEntityException (422)
│   ├── RateLimitException (429)
│   └── InternalServerException (5xx)
├── RequestTimeoutException
├── AbortedException
├── ConnectionException
├── ParseException
└── StreamException
```

Each exception provides relevant context:

```dart
try {
  await client.chat.completions.create(...);
} on RateLimitException catch (e) {
  // Access retry information
  print('Rate limited. Retry after: ${e.retryAfter}');
  print('Request ID: ${e.requestId}');
} on ApiException catch (e) {
  // All API errors have these properties
  print('Status: ${e.statusCode}');
  print('Type: ${e.type}');
  print('Code: ${e.code}');
  print('Message: ${e.message}');
  print('Request ID: ${e.requestId}');
} on RequestTimeoutException catch (e) {
  print('Request timed out');
} on ConnectionException catch (e) {
  print('Network error: ${e.message}');
}
```

## Middleware → Interceptors

### Before (v0.x)

In v0.x, customizing request/response handling required overriding the client:

```dart
class MyClient extends OpenAIClient {
  MyClient({required super.apiKey});

  @override
  Future<http.BaseRequest> onRequest(http.BaseRequest request) async {
    // Custom request logic
    request.headers['X-Custom-Header'] = 'value';
    return request;
  }
}
```

### After (v1.0.0)

v1.0.0 uses a composable interceptor pattern:

```dart
// Built-in interceptors (applied automatically):
// - AuthInterceptor: Handles authentication
// - ErrorInterceptor: Converts HTTP errors to typed exceptions
// - LoggingInterceptor: Request/response logging (based on logLevel)

// Custom interceptor example:
class CustomHeaderInterceptor implements Interceptor {
  @override
  Future<http.Response> intercept(
    RequestContext context,
    InterceptorNext next,
  ) async {
    // Modify request before passing it down the chain
    context.request.headers['X-Custom-Header'] = 'value';

    // Call next interceptor
    return next(context);
  }
}
```

## API Resource Access

### Before (v0.x)

All methods were on the client directly:
- `client.createChatCompletion(...)`
- `client.createEmbedding(...)`
- `client.createImage(...)`

### After (v1.0.0)

Methods are organized by resource:
- `client.chat.completions.create(...)`
- `client.embeddings.create(...)`
- `client.images.generate(...)`
- `client.audio.speech.create(...)`
- `client.audio.transcriptions.create(...)`
- `client.models.list()`
- `client.moderations.create(...)`
- `client.files.upload(...)`
- `client.beta.assistants.create(...)`
- `client.beta.threads.create(...)`
- `client.beta.vectorStores.create(...)`

**New in v1.0.0:**
- `client.responses.create(...)` - Responses API (recommended)
- `client.conversations.create(...)` - Conversations
- `client.completions.create(...)` - Legacy completions
- `client.videos.create(...)` - Sora video generation
- `client.evals.create(...)` - Model evaluation
- `client.uploads.create(...)` - Large file uploads
- `client.containers.create(...)` - Code containers
- `client.chatkit.sessions.create(...)` - ChatKit sessions
- `client.realtimeSessions.create(...)` - Realtime sessions (ephemeral keys)
- `client.realtimeSessions.calls.create(...)` - Realtime WebRTC calls

## Removed Features

The following freezed-related features are no longer needed:

- `copyWith()` - Models still have `copyWith()` but implemented manually
- `@freezed` annotations - Not used
- `.when()` / `.map()` pattern matching - Use Dart 3 switch expressions instead

## New Features

v1.0.0 adds several new features:

### Responses API (Recommended)

The Responses API is OpenAI's modern, unified API that combines the best of Chat Completions and Assistants:

```dart
final response = await client.responses.create(
  CreateResponseRequest(
    model: 'gpt-4o',
    input: ResponseInput.text('Hello!'),
  ),
);

// Simple text access
print(response.outputText);

// Streaming
final stream = client.responses.createStream(
  CreateResponseRequest(
    model: 'gpt-4o',
    input: ResponseInput.text('Tell me a story'),
  ),
);

await for (final event in stream) {
  switch (event) {
    case OutputTextDeltaEvent(:final delta):
      stdout.write(delta);
    default:
      break;
  }
}
```

#### Responses API Content & Item Types

The Responses API uses a rich type system for inputs and outputs. Here's how to
work with the various content and item types.

**ResponseInput** — the sealed type for response input:

```dart
// Simple text input
input: ResponseInput.text('Hello!')

// Multi-turn conversation
input: ResponseInput.items([
  MessageItem.userText('What is 2+2?'),
  MessageItem.assistantText('4'),
  MessageItem.userText('What is 3+3?'),
])
```

**Image/file content — factory constructors** — replaced generic constructors
with named factories:

```dart
// Before (v0.x)
InputImageContent(imageUrl: url, detail: detail)
InputFileContent(fileData: data, filename: name)

// After (v1.0.0)
InputImageContent.url(url, detail: detail)
InputImageContent.file(fileId)
InputFileContent.url(url, filename: name)
InputFileContent.file(fileId, filename: name)
InputFileContent.data(data, mediaType: mimeType, filename: name)
```

**InputContent convenience factories** — the sealed class provides factories as
the recommended way to create input content:

```dart
InputContent.text('Hello')
InputContent.assistantText('Hello')
InputContent.imageUrl(url, detail: detail)
InputContent.imageFile(fileId)
InputContent.fileUrl(url, filename: name)
InputContent.fileId(fileId)
InputContent.fileData(data, mediaType: mimeType, filename: name)
InputContent.video(videoUrl)
```

**OutputContent** — content types for model output:

```dart
OutputContent.text(text: 'Hello')
OutputContent.reasoning('Thinking...')
OutputContent.summary('Summary here')
OutputContent.refusal('Cannot comply')
```

**Item types** — use item constructors for multi-turn conversations:

```dart
// Message items
MessageItem.userText('Hello')
MessageItem.assistantText('Response')
MessageItem.systemText('Instructions')
MessageItem.developerText('Dev instructions')

// Rich content messages
MessageItem.user([
  InputContent.text('Describe this image'),
  InputContent.imageUrl('https://...'),
])

// Function call items
const item = FunctionCallItem(
  callId: 'call_123',
  name: 'get_weather',
  arguments: '{"location":"Paris"}',
);
item.argumentsMap // Parses JSON, throws FormatException if invalid

// Function call output
FunctionCallOutputItem.string(
  callId: 'call_123',
  output: '{"temp": 20}',
)

// Item reference (for continuing conversations)
ItemReference(id: 'item_abc')
```

### Conversations API

For multi-turn conversations with automatic history management:

```dart
final conversation = await client.conversations.create(
  ConversationCreateRequest(
    items: [
      MessageItem.userText('Hello!'),
    ],
  ),
);
```

### Realtime API

`openai_dart` now includes built-in Realtime API support via WebSockets. This
provides a low-level, strongly typed interface for real-time audio conversations.

> **Note:** The separate `openai_realtime_dart` package provides a higher-level
> abstraction with conversation state management, tool handling, and utility
> events. If you need those features, you can continue using it alongside
> `openai_dart`.

```dart
import 'package:openai_dart/openai_dart_realtime.dart' as realtime;

// Connect to a realtime session
final session = await client.realtime.connect(
  model: 'gpt-realtime-1.5',
  config: realtime.SessionUpdateConfig(
    voice: realtime.RealtimeVoice.alloy,
    instructions: 'You are a helpful assistant.',
  ),
);

// Listen for events
session.events.listen((event) {
  switch (event) {
    case realtime.SessionCreatedEvent(:final session):
      print('Session created: ${session.id}');
    case realtime.ResponseTextDeltaEvent(:final delta):
      stdout.write(delta);
    case realtime.ErrorEvent(:final error):
      print('Error: ${error.message}');
    default:
      break;
  }
});

// Send audio, create responses, etc.
session.appendAudio(audioBase64);
session.createResponse();

// Close when done
await session.close();
```

#### WebRTC Support

In addition to WebSocket, the Realtime API supports WebRTC via HTTP-based SDP
signaling. Use `client.realtimeSessions.calls` to manage WebRTC calls.

> **Note:** For WebRTC peer connections in Flutter, use the
> [`flutter_webrtc`](https://pub.dev/packages/flutter_webrtc) package.

```dart
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_realtime.dart' as realtime;

// 1. Create a peer connection and generate an SDP offer
final pc = await createPeerConnection({'iceServers': []});
final offer = await pc.createOffer();
await pc.setLocalDescription(offer);

// 2. Send the SDP offer to OpenAI and get the SDP answer
final sdpAnswer = await client.realtimeSessions.calls.create(
  realtime.RealtimeCallCreateRequest(
    sdp: offer.sdp!,
    session: realtime.RealtimeSessionCreateRequest(
      model: 'gpt-realtime-1.5',
      voice: realtime.RealtimeVoice.alloy,
    ),
  ),
);

// 3. Set the SDP answer to complete the WebRTC handshake
await pc.setRemoteDescription(RTCSessionDescription(sdpAnswer, 'answer'));

// Additional call management methods (callId is obtained from your SIP/telephony layer):
const callId = 'call_xxx';
await client.realtimeSessions.calls.accept(callId);
await client.realtimeSessions.calls.hangup(callId);
await client.realtimeSessions.calls.refer(
  callId,
  realtime.RealtimeCallReferRequest(targetUri: 'tel:+14155550123'),
);
await client.realtimeSessions.calls.reject(
  callId,
  request: realtime.RealtimeCallRejectRequest(statusCode: 486),
);
```

The Realtime API is imported from a separate entry point
(`openai_dart_realtime.dart`) to avoid type conflicts with the Responses API.
See [Import Structure Changes](#import-structure-changes) for details.

### Videos API (Sora)

Generate videos with Sora:

```dart
final video = await client.videos.create(
  CreateVideoRequest(
    prompt: 'A cat playing piano',
    model: 'sora-2',
  ),
);
```

### Evals API

Run model evaluations:

```dart
final eval = await client.evals.create(
  CreateEvalRequest(
    name: 'My Evaluation',
    dataSourceConfig: DataSourceConfig(...),
    testingCriteria: [...],
  ),
);
```

### Uploads API

Handle large file uploads with chunking:

```dart
final upload = await client.uploads.create(
  CreateUploadRequest(
    filename: 'large_file.jsonl',
    purpose: FilePurpose.fineTune,
    bytes: fileSize,
    mimeType: 'application/jsonl',
  ),
);

// Add parts
await client.uploads.addPart(upload.id, UploadPartRequest(data: chunk1));
await client.uploads.addPart(upload.id, UploadPartRequest(data: chunk2));

// Complete the upload
final file = await client.uploads.complete(
  upload.id,
  CompleteUploadRequest(partIds: partIds),
);
```

### Containers API

Create and manage code execution containers:

```dart
final container = await client.containers.create(
  CreateContainerRequest(
    name: 'my-container',
    fileIds: ['file-abc123'],
    expiresAfter: ContainerExpiration(
      anchor: 'last_active_at',
      minutes: 60,
    ),
  ),
);
```

### ChatKit API

Manage chat sessions:

```dart
final session = await client.chatkit.sessions.create(
  CreateChatSessionRequest(
    name: 'Support Chat',
  ),
);
```

### Extension Methods

```dart
// Collect streaming text
final text = await stream.collectText();

// Get text deltas only
await for (final delta in stream.textDeltas()) {
  stdout.write(delta);
}

// Accumulate stream
await for (final acc in stream.accumulate()) {
  print('Content so far: ${acc.content}');
}

// Message list helpers
final messages = <ChatMessage>[]
  .withSystemMessage('You are helpful')
  .withUserMessage('Hello');
```

### Convenience Getters

```dart
// ChatCompletion
response.text           // First choice content
response.hasToolCalls   // Check for tool calls
response.allToolCalls   // Get all tool calls

// ChatChoice
choice.hasToolCalls
choice.stoppedForToolCalls
choice.stoppedForLength

// ChatStreamEvent
event.textDelta         // First choice delta content
event.firstChoice       // First choice

// EmbeddingResponse
response.firstEmbedding // First embedding vector
```

## Import Structure Changes

v1.0.0 introduces separate entry points for deprecated and specialized APIs to avoid naming conflicts.

### Breaking Change: Assistants and Realtime APIs

The Assistants API (including Threads, Runs, Vector Stores) and Realtime API are no longer exported from the main entry point. This change prioritizes the Responses API, which is OpenAI's recommended unified API.

### Before (v0.x)

```dart
import 'package:openai_dart/openai_dart.dart';

// All APIs available from single import
final assistant = await client.beta.assistants.create(...);
final tool = CodeInterpreterTool(); // Assistants version
```

### After (v1.0.0)

```dart
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_assistants.dart' as assistants;

// Responses API types (modern, recommended)
final tool = CodeInterpreterTool(); // Responses version

// Assistants API types (deprecated)
final assistantTool = assistants.CodeInterpreterTool();

// Creating assistants still works the same
final assistant = await client.beta.assistants.create(
  assistants.CreateAssistantRequest(
    model: 'gpt-4o',
    tools: [assistants.CodeInterpreterTool()],
  ),
);
```

### Entry Points

| Entry Point | Contents |
|-------------|----------|
| `openai_dart.dart` | Modern APIs: Chat, Responses, Embeddings, Images, Audio, Files, Batches, Fine-tuning, Moderations, Evals |
| `openai_dart_assistants.dart` | Deprecated: Assistants, Threads, Messages, Runs, Vector Stores |
| `openai_dart_realtime.dart` | Realtime: WebSocket audio conversations and WebRTC call management |

### Conflicting Types

The following types exist in both Responses API and deprecated APIs:

| Type | In Responses API | In Assistants/Realtime |
|------|-----------------|------------------------|
| `CodeInterpreterTool` | Responses tool | Assistants tool |
| `FileSearchTool` | Responses tool | Assistants tool |
| `FunctionTool` | Responses tool | Assistants tool |
| `FileCitation` | Annotation | Message annotation |
| `FilePathAnnotation` | Annotation | Message annotation |
| `IncompleteDetails` | Response details | Message details |
| `ErrorEvent` | Stream event | Realtime event |
| `ResponseCreatedEvent` | Stream event | Realtime event |

Use import prefixes (`as assistants`, `as realtime`) to disambiguate when needed.

## Common Pitfalls

### Model IDs Are Now Strings

```dart
// Before - enum-like
model: ChatCompletionModel.modelId('gpt-4o')

// After - simple string
model: 'gpt-4o'
```

### Response Properties Changed

```dart
// Before - nested access
response.choices.first.message.content

// After - convenience getter
response.text
```

### Assistants API Requires Separate Import

```dart
// Won't work - types not exported from main
import 'package:openai_dart/openai_dart.dart';
final assistant = await client.beta.assistants.create(...); // Error!

// Correct - use separate import
import 'package:openai_dart/openai_dart_assistants.dart';
```

### Close the Client

```dart
// Always close when done
final client = OpenAIClient.fromEnvironment();
try {
  // ... use client
} finally {
  client.close();
}
```

### Streaming Type Checking

```dart
// Use convenience getters for stream events
await for (final event in stream) {
  final content = event.firstChoice?.delta.content;
  if (content != null) {
    stdout.write(content);
  }
}
```

Or, more concisely, use the convenience getter:

```dart
await for (final event in stream) {
  stdout.write(event.textDelta ?? '');
}
```

## Nullable `created` and `ownedBy` Fields

The following fields are now nullable to improve compatibility with OpenAI-compatible
providers (e.g., Cohere, which doesn't return `created` in its models endpoint):

| Class | Field | Old Type | New Type |
|-------|-------|----------|----------|
| `Model` | `created` | `int` | `int?` |
| `Model` | `ownedBy` | `String` | `String?` |
| `Model` | `createdAt` | `DateTime` | `DateTime?` |
| `ChatCompletion` | `created` | `int` | `int?` |
| `ChatCompletion` | `createdAt` | `DateTime` | `DateTime?` |
| `Completion` | `created` | `int` | `int?` |

If your code accesses these fields, add null checks:

```dart
// Before
final timestamp = model.created;
final date = model.createdAt;
final owner = model.ownedBy;

// After
final timestamp = model.created; // int? now
final date = model.createdAt;    // DateTime? now
final owner = model.ownedBy;     // String? now
```

## OpenAI-Compatible APIs

The v1.0.0 client includes improved compatibility with OpenAI-compatible APIs (OpenRouter, Groq, FastChat, TogetherAI, Anyscale, DeepSeek, and more).

### Supported Providers

| Provider | Notes |
|----------|-------|
| OpenAI | Full support (official API) |
| OpenRouter | Full support with provider-specific extensions |
| Groq | Full support (may return events without `choices`) |
| TogetherAI | Full support (may not return `model` in streams, `usage` in embeddings) |
| FastChat | Full support (may not return `object`, `created` in streams) |
| Anyscale | Full support (may return `text_completion` as object type) |
| DeepSeek | Full support with reasoning content extensions |

### Nullable Response Fields

Some response fields are now nullable to handle variations across providers:

```dart
// ChatCompletion
final completion = ChatCompletion.fromJson(json);
// These may be null with some providers:
completion.id           // OpenRouter doesn't always return this
completion.provider     // OpenRouter only - which provider served the request

// ChatChoice
final choice = completion.choices.first;
choice.index            // OpenRouter doesn't always return this

// ChatStreamEvent
final event = ChatStreamEvent.fromJson(json);
event.id                // OpenRouter
event.object            // FastChat
event.created           // FastChat
event.model             // TogetherAI
event.choices           // Groq - may be null!
event.provider          // OpenRouter only

// EmbeddingResponse
final response = EmbeddingResponse.fromJson(json);
response.usage          // TogetherAI doesn't always return this

// Usage
final usage = response.usage;
usage?.completionTokens // Some providers don't return this
```

### Handling Nullable Choices in Streams

Since `choices` may be null in streaming events (e.g., with Groq), use safe access:

```dart
await for (final event in stream) {
  // Safe access for nullable choices
  final content = event.choices?.firstOrNull?.delta.content;
  if (content != null) {
    stdout.write(content);
  }
}

// Or use the convenience getter (handles null safely)
await for (final event in stream) {
  stdout.write(event.textDelta ?? '');
}
```

### OpenRouter-Specific Request Parameters

The client includes OpenRouter-specific parameters that are ignored by standard OpenAI:

```dart
final request = ChatCompletionCreateRequest(
  model: 'openai/gpt-4o',
  messages: [...],

  // Sampling parameters (OpenRouter only)
  topK: 40,                     // Sample from top K tokens
  minP: 0.1,                    // Minimum probability threshold
  topA: 0.5,                    // Dynamic top-p filter
  repetitionPenalty: 1.2,       // Repetition penalty (1.0 = none)

  // Provider routing (OpenRouter only)
  openRouterProvider: OpenRouterProviderPreferences(
    order: ['OpenAI', 'Azure'], // Provider preference order
    allowFallbacks: true,       // Allow fallback to other providers
    dataCollection: 'deny',     // Data collection preference
    zdr: true,                  // Zero Data Retention
    ignore: ['Anthropic'],      // Providers to exclude
    quantizations: ['fp16'],    // Quantization requirements
    sort: 'price',              // Sort by: price, throughput, latency
  ),

  // Fallback models (OpenRouter only)
  models: ['openai/gpt-4o', 'anthropic/claude-3'],
  route: 'fallback',

  // Prompt transforms (OpenRouter only)
  transforms: ['middle-out'],

  // Usage config (OpenRouter only)
  openRouterUsage: OpenRouterUsageConfig(include: true),

  // Reasoning config for reasoning models (OpenRouter only)
  openRouterReasoning: OpenRouterReasoning(
    effort: 'high',       // high, medium, low
    maxTokens: 8000,      // 1024-32000
    exclude: false,       // Exclude reasoning from output
    enabled: true,        // Enable/disable reasoning
  ),
);
```

### Reasoning Content in Responses

When using reasoning models (DeepSeek R1, etc.), responses may include reasoning content:

```dart
final response = await client.chat.completions.create(...);
final message = response.firstChoice?.message;

// DeepSeek R1 / vLLM reasoning content
if (message?.reasoningContent != null) {
  print('Reasoning: ${message.reasoningContent}');
}

// OpenRouter reasoning summary
if (message?.reasoning != null) {
  print('Summary: ${message.reasoning}');
}

// OpenRouter detailed reasoning
if (message?.reasoningDetails != null) {
  for (final detail in message.reasoningDetails!) {
    if (detail.isSummary) {
      print('Summary: ${detail.text}');
    } else if (detail.isEncrypted) {
      print('Encrypted data: ${detail.data}');
    }
  }
}

// Check if message has any reasoning
if (message?.hasReasoningContent ?? false) {
  print('This response includes reasoning');
}
```

### Streaming Reasoning Content

Reasoning content is also available in streaming:

```dart
final accumulator = ChatStreamAccumulator();

await for (final event in stream) {
  accumulator.add(event);

  // Access delta reasoning
  final delta = event.choices?.first.delta;
  if (delta?.reasoningContent != null) {
    stdout.write('[REASONING] ${delta.reasoningContent}');
  }
  if (delta?.content != null) {
    stdout.write(delta.content);
  }
}

// After streaming, access accumulated reasoning
print('Full reasoning: ${accumulator.reasoningContent}');
print('Full content: ${accumulator.content}');

// Build a ChatCompletion from the accumulated stream data
final completion = accumulator.toChatCompletion();
print('Model: ${completion.model}');
print('Text: ${completion.text}');
```

### Sending Messages Back to API

**IMPORTANT:** When sending assistant messages back to the API (e.g., in conversation history), use `toApiJson()` instead of `toJson()` to exclude reasoning fields that would cause 400 errors with some providers:

```dart
// Received from API with reasoning
final assistantMessage = response.firstChoice?.message;

// Later, sending back as history - use toApiJson()
final history = [
  ChatMessage.user('What is 2+2?').toJson(),
  assistantMessage!.toApiJson(), // Excludes reasoning fields
  ChatMessage.user('Now multiply that by 3').toJson(),
];

// toJson() keeps reasoning fields (for debugging/logging)
print(assistantMessage.toJson()); // Includes reasoning_content, etc.

// toApiJson() strips reasoning fields (for API requests)
print(assistantMessage.toApiJson()); // No reasoning fields
```

### Connecting to OpenRouter

```dart
final client = OpenAIClient(
  config: OpenAIConfig(
    baseUrl: 'https://openrouter.ai/api/v1',
    authProvider: ApiKeyProvider('sk-or-...'),
  ),
);

// Use OpenRouter model IDs
final response = await client.chat.completions.create(
  ChatCompletionCreateRequest(
    model: 'openai/gpt-4o',  // Provider/model format
    messages: [...],
  ),
);

// Access OpenRouter-specific response fields
print('Provider: ${response.provider}');
```
