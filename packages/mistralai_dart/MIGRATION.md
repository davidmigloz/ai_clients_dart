# Migration Guide

This guide covers breaking changes between major versions of `mistralai_dart`.

For the complete list of changes, see [CHANGELOG.md](CHANGELOG.md).

---

## Migrating from v9.x to v10.0.0

Update client implementations and move Voice Agent updates to the backend. Check error handlers that read JSON from exception messages.

### 1) Update client implementations

If you implement `MistralClient` directly, add getters for `webFilters`,
`studioSessions` and `workspaceSecrets`. To test a workflow without
implementing those members, inject a mock transport instead.

```dart
// Before
final client = MyClientFake();

// After, with a package:http/testing.dart MockClient
final client = MistralClient.withApiKey('offline', httpClient: mock);
```

### 2) Validation, usage and audit changes

For JSON errors without a recognized message, `ApiException.message` now
reports the HTTP status. Read `ManagedSearchQueryException.errors` for
query failures and `ApiException.validationError` for inference 422s.
Keep `details` private. It can contain the full decoded body including
reflected inputs. Error logs identify the exception type and request ID.

Add cases for new Admin actors, audit events, targets, API zones and
`TriggerState.deactivatedByMistral` to exhaustive switches. Audit resource
overrides must accept the two optional ID filters. The deprecated v1
timestamp pagination can skip or repeat tied events. The API documentation does not specify how v2 cursors work.

Read `budget.included` to check whether the subscription includes the budget. Display
merged API and Vibe allowances once. Keep null handling for older payloads.

```dart
// Before
final included = budget.initialBudget > 0;

// After
final included = budget.included;
```

Omit deprecated connector credentials for Voice calls and authenticate
through the Connectors API. Timeouts must be 5000–60000 ms. Choose one
speech voice source and use distinct transcription language candidates.

```dart
// Before
final connector = VoiceAgentCustomConnector(
  connectorId: id,
  authorization: legacyAuth,
);

// After configuring the connector
final connector = VoiceAgentCustomConnector(connectorId: id);
```

Supply at least one selector on destination writes. Correct invalid
header values or slugs before retrying. Incomplete text and image
moderation chunks now throw a format error.

Update stored JSON expectations for empty OCR image arrays and required
nullable keys in OCR, observability and current library documents.
Legacy seat IDs and group descriptions can still be null. Trigger and
webhook creators default to user on older responses. Serializing those
responses adds `creator_type`. Historical Admin seat summaries and
`BillingBudget` serialize `merged: false` when the field was absent.

### 3) Deprecated calls and filters

- Move `admin.usage.getSpendLimits()` to `admin.spending.getCap()` and
  `updateSpendLimit` to `admin.spending.updateCap` with
  `UpdateSpendingCapRequest`. The old route retires March 31, 2027.
  For per-subject spending rules use `listLimits`, read `target` and
  fetch current usage with `getSpend`. An absent aggregate can mean
  each member or key is counted separately.
- Replace `client.agents.list` with `listPages` for sharing support.
  Pass the returned `nextPageToken` as `pageToken` to read another page.
  Use the same cursor pattern on libraries and `cursor` on Admin users.
- Replace library and document `update` calls with `updatePartial`
  using `UpdateLibraryRequest` and `UpdateDocumentRequest`, respectively.
  The legacy PUT routes remain available for compatibility. Avoid
  `filterOwnedByMe` and `filtersAttributes` in new code. No direct
  replacements have been announced.
- For workflow lists pass `deploymentStatus: 'active'` in place of
  `activeOnly: true`. For deployments use top-level build settings.

### 4) Update sharing, skill and processing checks

Library sharing supports `EntityType.group`. Include it in exhaustive
switches. Sharing responses compare the target type, UUID and user ID as
well as the library, organization and role. A null `share_with_uuid` is
now present in serialized responses. Update stored snapshots accordingly.
When creating a skill, remove duplicate aliases before calling `create`.

`ProcessingStatusOut` equality includes the machine state and
failure code. A retry that changes the state clears the previous failure
code on copies. Agent copies still compare by ID.

Update exhaustive switches for the new Search filter and query errors,
trigger states, webhook providers, evaluation operators and pass statistics.
Add `destinations` to Observability mocks and cover the new workflow,
Search, prompt and scorer methods.

### 5) Sort scores and configure workers

Score sorting now accepts arbitrary metric keys. Change
`ScoreSortInput(evaluatorName: 'quality', metric: NumericScoreMetric.avg)`
to `ScoreSortInput(evaluatorName: 'quality', metric: 'avg')`. Custom metric
names survive serialization. Use top-level deployment build fields in
place of `backendSpec` on current platforms. Supply a single source per
worker, such as a repository, archive or prebuilt image.

### 6) Update API keys, connector access and service accounts

Update mocks for `MistralClient.apiKeys`, `MistralClient.watermarking`,
`MistralAdminClient.spending` and
the added resource methods. Handle new audit, usage and connector enum
values in exhaustive switches. Key list responses can omit actions. Keep
the key returned at creation in secure storage. Admin prices now arrive as
decimal strings. Numeric prices remain readable for historical data.

Use workspace-shared credentials or personal sign-ins for connectors.
Personal connections and private connectors become workspace-specific.
Legacy organization-wide connections retire except for GitHub App and
Slack App installations. [Enforcement](https://docs.mistral.ai/resources/release-notes/2026-12-14-connectors-workspace-scoping-and-marketplace)
starts January 6, 2027 on Serverless, January 15 on Managed Private Cloud
and with MAIS 2027.2 on VPC and self-hosted installations. Reconnect when
`scopesOutdated` is true.

Use `serviceAccounts.suspend` and `resume` to control access. Updating
`roleIds` replaces the entire set of roles. Omit it to preserve the roles.
Listing accounts now supplies the required offset and limit (0 and 100 by
default). Use a lowercase slug for new accounts and reserve the `agent-`
prefix for agent accounts.

### 7) Send Voice Agent updates through the backend

Voice Agent updates now go through the authenticated backend. The old
LiveKit update RPC only works with compatible legacy rooms. Session close
uses POST to the session's `/close` route in place of deprecated DELETE.

Before

```dart
await connection.update(
  request: const VoiceAgentRoomUpdate(instructions: 'Speak French.'),
);
```

After

```dart
await backend.audio.sessions.update(
  sessionId: sessionId,
  request: const UpdateAudioSessionRequest(instructions: 'Speak French.'),
);
```

Check signed webhook deliveries for the eventual result. Exhaustive switches
on `VoiceAgentWebhookEvent` must also handle `VoiceSessionUpdatedWebhook`
and `VoiceSessionUpdateFailedWebhook`. Switches on `TransferDestination`
must handle `AmazonConnectDestination`. For example, extend an existing
switch expression as follows.

```dart
// Before
String label(TransferDestination target) => switch (target) {
  PhoneDestination() => 'phone',
  SipDestination() => 'sip',
  UnknownTransferDestination() => 'other',
};

// After
String updatedLabel(TransferDestination target) => switch (target) {
  PhoneDestination() => 'phone',
  SipDestination() => 'sip',
  AmazonConnectDestination() => 'amazon_connect',
  UnknownTransferDestination() => 'other',
};
```

### 8) Set the timeout for requests and streams

Each HTTP attempt now has its own timeout, including the time to read the response body. For streams, each nonempty chunk resets the idle timer. Increase `MistralConfig.timeout` if the server needs more time to send the first chunk.

---

## Migrating from v8.x to v9.0.0

`DeltaContent.content` changes from `String?` to `MessageContent?` in
streamed deltas and `ChatChoice.messages`. The v8 client could throw a type
error when Mistral streamed a list of chunks during reasoning.

Before:

```dart
final String? text = chunk.choices.first.delta.content;
```

After:

```dart
// Answer text only. Thinking and other non-text parts are skipped.
final String? text = chunk.text;

// Everything, including thinking.
final MessageContent? content = chunk.choices.firstOrNull?.delta.content;
if (content is MessagePartsContent) {
  final thinking = content.parts.whereType<ThinkContentPart>();
}
```

Wrap strings when you construct a `DeltaContent`. For a text delta, use
`DeltaContent(content: MessageContent.text('Hi'))`.

`delta.copyWith(content: 'Hi')` still accepts a plain string. You can also pass a `MessageContent` value to replace the content or `null` to clear it.

`response.text`, `response.allText` and `ChatChoice.text` now also return the text of list content. Previously they returned `null` for it.

### Handle new content part variants

Exhaustive `switch` expressions over `ContentPart` must also handle
`ResourceContentPart` and `ResourceLinkContentPart`. When your application
only needs selected variants, add a default branch.

Before:

```dart
// Part of an exhaustive content switch.
case ToolReferenceContentPart(:final title):
  print(title);
```

After:

```dart
case ToolReferenceContentPart(:final title):
  print(title);
case ResourceContentPart(:final uri, :final content):
  print('$uri: ${content.toJson()}');
case ResourceLinkContentPart(:final uri):
  print(uri);
```

### Handle the maximum reasoning effort

Add `ReasoningEffort.max` to exhaustive switches. Use this effort only
with models that support it.

Before:

```dart
ReasoningEffort.high => 'High',
```

After:

```dart
ReasoningEffort.high => 'High',
ReasoningEffort.max => 'Maximum',
```

### Read structured FIM responses

`FimChoice.message` and `FimChoiceDelta.delta` still return generated
text. Use `assistantMessage` or `messageDelta` to read the full
structured content from the current API.

### Handle optional metadata on files, batch jobs, and fine-tuned models

`FileObject.bytes`, `BatchJob.model`, and `FTModelOut.job` can be null.
File-deletion confirmations do not include size. Agent-based batches may omit
the model name, and an existing fine-tuned model may have no job ID.

Before:

```dart
final int size = file.bytes;
final String target = batch.model;
final String jobId = fineTunedModel.job;
```

After:

```dart
final int? size = file.bytes;
final String? target = batch.model ?? batch.agentId;
final String? jobId = fineTunedModel.job;
```

Prefer `getSignedUrl(fileId: id, expiryHours: 1)` to
`getSignedUrl(fileId: id, expiresIn: 3600)`. The old argument still takes
seconds and rounds up to whole hours. Both use a GET request.

### Use the current storage wire values

Use the enum to check for timed-out batches. The decoder still accepts the
previous `TIMED_OUT` spelling.

Before:

```dart
final timedOut = batch.status.value == 'TIMED_OUT';
final outputId = batch.toJson()['output_file_id'];
```

After:

```dart
final timedOut = batch.status == BatchJobStatus.timedOut;
final outputId = batch.outputFileId;
```

Batch JSON now writes `TIMEOUT_EXCEEDED`, `output_file`, `error_file`,
and epoch seconds for timestamps. It still reads the earlier aliases and ISO
timestamps. Add branches for `BatchJobStatus.unknown`,
`FilePurpose.agenticSafety`, `EntityType.unknown`, and `ShareLevel.unknown`
if your code switches exhaustively on those enums.

`BatchJob`, `CreateBatchJobRequest`, `Library`, `LibraryDocument`, and
`FileList` now compare field values. Compare IDs to check whether two
objects refer to the same resource.

Before:

```dart
final sameLibrary = previousLibrary == library;
```

After:

```dart
final sameLibrary = previousLibrary.id == library.id;
```

Library models keep epoch-second Dart getters and use ISO 8601 timestamps
in JSON. Read precise timestamps with `createdAtDateTime` and
`updatedAtDateTime`. The deprecated PUT methods are still available. Prefer
`updatePartial` for library and document PATCH requests.

### Handle library access deletion without a sharing record

`client.libraries.deleteSharing` now returns `SharingResponse?`. An HTTP 200
response includes the deleted sharing record. HTTP 204 confirms removal and
returns `null`.

Before:

```dart
final removed = await client.libraries.deleteSharing(
  libraryId: libraryId,
  shareWithUuid: workspaceId,
  shareWithType: EntityType.workspace,
);
print(removed.role);
```

After:

```dart
final removed = await client.libraries.deleteSharing(
  libraryId: libraryId,
  shareWithUuid: workspaceId,
  shareWithType: EntityType.workspace,
);
if (removed != null) print(removed.role);
```

### OCR 4.1 documents and confidence

Replace the retired `mistral-ocr-4-0` model with `mistral-ocr-4-1` or
`mistral-ocr-latest`. Add `OcrConfidenceScoresGranularity.block` to exhaustive
switches over the granularity enum and `ImageDocument` to exhaustive switches
over `OcrDocument`.

```dart
// Before
final request = OcrRequest(
  model: 'mistral-ocr-4-0',
  document: OcrDocument.url(documentUrl),
);

// After
final request = OcrRequest(
  model: 'mistral-ocr-4-1',
  document: OcrDocument.url(documentUrl),
  includeBlocks: true,
  confidenceScoresGranularity: OcrConfidenceScoresGranularity.block,
);
```

`OcrDocument.base64(data: ..., mimeType: ...)` now writes a data URL in
`document_url` or `image_url`. If you read stored requests with
`OcrDocument.fromJson`, it accepts the previous
`{"type":"base64","data":"...","mime_type":"..."}` shape.

### Embedding input variants

Add the image, audio, and mixed batch variants to exhaustive switches over
`EmbedInput`. Text calls can continue using `EmbedInput.string` and
`EmbedInput.list`.

```dart
// Before
final count = switch (input) {
  EmbedInputString() => 1,
  EmbedInputList(:final values) => values.length,
};

// After
final count = switch (input) {
  EmbedInputItem() => 1,
  EmbedInputList(:final values) => values.length,
  EmbedInputBatch(:final items) => items.length,
};
```

### Read classifier targets

If your proxy or HTTP mocks match request paths, replace `/v1/classifiers`
and `/v1/chat/classifiers` with `/v1/classifications` and
`/v1/chat/classifications`.

`ChatClassificationRequest(input: messages)` now sends
`{"input":{"messages":[...]}}`. `ChatClassificationRequest.batch` sends
one such envelope per conversation. Dart also reads previously stored flat
message arrays.

```dart
// Before
final scores = response.results.first.categoryScores;

// After
final targets = response.results.first.targets;
final billingScore = targets['topic']?.scores['billing'];
```

Use the target and label names configured on your classifier. The
`categories`, `categoryScores`, and `flagged` fields describe legacy
moderation-shaped responses. For current classifier responses, those fields
contain no scores or flags. Use `client.moderations` for safety flags and
model-defined category scores.

### Voxtral transcription timing

Voxtral 3 provides segment timestamps. Use an explicit segment granularity
when switching models. Older requests using `timestampGranularities: true`
still request both segment and word timestamps.

```dart
// Before
final request = TranscriptionRequest(
  file: uploadedFileId,
  model: 'voxtral-mini-2602',
  timestampGranularities: true,
);

// After
final request = TranscriptionRequest(
  file: uploadedFileId,
  model: 'voxtral-mini-transcribe-3-0',
  timestampGranularityOptions: [TranscriptionTimestampGranularity.segment],
);
```

`TranscriptionSegment.start`, `end` and `duration` can be absent. `id` is
also nullable because the current API sends speaker labels and segment text
without a numeric segment ID.

```dart
// Before
final double duration = segment.duration;
final int id = segment.id;

// After
final double? duration = segment.duration;
final String? speaker = segment.speakerId;
```

`TranscriptionResponse.model` identifies the returned model. When combining
streamed text, read only `transcription.text.delta` events because
`transcription.done` can repeat the full transcript.

### Voice creation and pagination

The voice create request no longer accepts `slug`. Use `name` for display
and the returned `id` when referring to a voice. `VoiceCreateRequest.sampleAudio`
is nullable.

```dart
// Before
final voice = await client.audio.voices.create(
  request: VoiceCreateRequest(name: 'Narration', slug: 'voice', sampleAudio: clip),
);

// After
final voice = await client.audio.voices.create(
  request: VoiceCreateRequest(name: 'Narration', sampleAudio: clip),
);
print(voice.id);
```

Mistral plans to retire offset-based voice listing on March 31, 2027.
Switch from `list(limit: 10, offset: 0)` to `search(pageSize: 10)` and pass
`nextPageToken` as `pageToken` for the next page.

### Managed Workflow Deployments

Set `repositoryUrl` or `archiveId` to choose a build source. Set build
options in the backend spec. Set the entrypoint and working directory in
the Dockerfile. Managed resource settings now accept `replicas`.

Before

```dart
const spec = DeploymentWorkerSpecInput(
  githubUrl: 'https://github.com/my-org/worker',
  entrypoint: 'worker:main',
  workingDir: 'workers',
);
```

After

```dart
const spec = DeploymentWorkerSpecInput(
  repositoryUrl: 'https://github.com/my-org/worker',
  backendSpec: DeploymentMistralCloudBackendSpec(
    buildDirectory: 'workers',
    dockerfilePath: 'Dockerfile',
  ),
);
```

Use `workflows.core.executeAsync(workflowIdentifier: ..., request: ...)` or
`executeSync` for new executions. Replace calls to the deprecated
`workflows.registrations.executeAsync` or `executeSync` with those methods
and pass the workflow identifier instead of the registration ID.

### Read and replay Conversations entries

The legacy Conversations API uses `/history` and returns `entries`.
`getEntries` calls the same endpoint for compatibility. For message-only
history, use `getMessages`. Each message exposes `messageContent` with all
text and non-text parts. The existing `content` getter extracts text.

Before:

```dart
final history = await client.conversations.getEntries(conversationId: id);
final text = history.assistantMessages.first.content;
```

After:

```dart
final history = await client.conversations.getHistory(conversationId: id);
final content = history.assistantMessages.first.messageContent;
if (content is MessagePartsContent) {
  for (final part in content.parts) {
    print(part.toJson());
  }
}
```

For an exhaustive `ConversationEntry` switch, include
`UnknownConversationEntry`. Its `rawJson` preserves unfamiliar entries.

### Use the current Conversations request format

The existing Dart parameters `maxTokens`, `stop`, and `temperature` map
into `completion_args`. Use `CompletionArgs` for additional controls or a
single string stop sequence. If you pass both forms, typed values take
precedence for the fields they set. Conversations tool choice accepts
`ToolChoice.auto`, `ToolChoice.none`, `ToolChoice.any` or `ToolChoice.required`.
Configure available tools when you start the conversation or on the Agent.

Before:

```dart
final request = AppendConversationRequest.withMessage(
  message: 'Continue.',
  maxTokens: 128,
);
```

After:

```dart
const request = AppendConversationRequest(
  inputText: 'Continue.',
  completionArgs: CompletionArgs(maxTokens: 128),
);
```

If you store or construct wire payloads, use `from_entry_id` for restart and
`tool_call_id` for function calls and results. Dart still reads the previous
`entry_id` and `call_id` keys. Put details of function failures in the
`result` string. Use `guardrailResults` to read the service's open guardrail
result objects.

Before:

```dart
final payload = {'type': 'function.result', 'call_id': callId, 'result': 'OK'};
```

After:

```dart
final payload = FunctionResultEntry(callId: callId, result: 'OK').toJson();
// {'type': 'function.result', 'tool_call_id': callId, 'result': 'OK'}
```

---

### Use the current Observability resources

Mistral’s November API snapshot includes OpenTelemetry traces, scorers,
and live evaluation pipelines. Check whether your deployment supports the
earlier campaign, judge, and chat completion event routes before you call
the compatibility methods.

```dart
// Before
final judges = await client.observability.judges.list();

// After
final scorers = await client.observability.scorers.list(pageSize: 20);
for (final scorer in scorers.scorers.results) {
  print(scorer.slug);
}
```

Add `DatasetRecordSource.telemetrySpan` to exhaustive switches over dataset
record sources. Update exhaustive switches over `ObservabilityErrorCode`
to handle the new codes, such as `pipelineNotFound` and `scorerNotFound`.
When replacing a historical event importer, use
`datasets.importFromSpans` with trace/span IDs and a mapping of attributes
to dataset record keys. Current datasets report slugs and principal types.
[Observability guide](https://docs.mistral.ai/studio/observability)

### Use scoped Connector credential operations

The existing `createOrUpdate...Credentials` methods use the current PATCH
upsert operation. Use `createCredentials` for creation-only POST requests at
user or workspace scope.

```dart
// Before
await client.connectors.createOrUpdateUserCredentials(
  connectorIdOrName: connectorId,
  request: credentials,
);

// After
await client.connectors.updateCredentials(
  connectorIdOrName: connectorId,
  scope: ConnectorConsumerScope.user,
  request: credentials,
);
```

`CreateConnectorRequest.authData` and `UpdateConnectorRequest.authData` use
the authorization-code entry in `auth_methods`. New integrations can pass
`OAuthAuthorizationCodeConnectorAuthMethod(authData: data)` explicitly.
Use `ConnectorOAuthClientCredentials` for the client credentials grant.

Mistral soft-deprecated `callTool`. Configure the connector's stored
credentials and pass `CustomConnectorTool(connectorId: connectorId)` in
the model request's `tools` list. Add
`CredentialsStatusErrorReason.blankBearerToken` to exhaustive switches over
credential status reasons. [Beta Connectors API](https://docs.mistral.ai/api/endpoint/beta/connectors)

## Migrating from v7.x to v8.0.0

v8.0.0 raises the minimum Dart SDK from 3.9 to 3.12. Applications and packages using Dart 3.9–3.11 must upgrade their toolchain before adopting this release.

### 1) Upgrade the Dart or Flutter SDK

Use Dart 3.12 or later. For Flutter projects, use a Flutter SDK that bundles Dart 3.12 or later; check the bundled version with `flutter --version`.

### 2) Update your pubspec

Before:

```yaml
environment:
  sdk: ">=3.9.0 <4.0.0"

dependencies:
  mistralai_dart: ^7.0.0
```

After:

```yaml
environment:
  sdk: ">=3.12.0 <4.0.0"

dependencies:
  mistralai_dart: ^8.0.0
```

Run `dart pub get` and your tests after updating. Flutter projects should use `flutter pub get` and `flutter test`.

---

## Migrating from v6.x to v7.0.0

v7.0.0 adds audio transcription from bytes and URLs alongside uploaded file IDs. The changes affect `TranscriptionRequest` nullability, copying, serialization, equality, and the HTTP body used for transcription.

### 1) `TranscriptionRequest.file` is nullable

`file` is now a `String?` because a request can use `fileUrl` or `fileBytes` instead. Existing `TranscriptionRequest(file: 'uploaded-file-id')` construction still works, but code that reads `file` must handle its absence.

```dart
// Before
String uploadedFileId(TranscriptionRequest request) => request.file;

// After — handle requests that use a URL or bytes
String? uploadedFileId(TranscriptionRequest request) => request.file;
```

Provide exactly one of `file`, `fileUrl`, or `fileBytes`. When using `fileBytes`, also provide `fileName`. The transcription resource throws `ValidationException` if these requirements are not met.

```dart
final request = TranscriptionRequest(
  fileBytes: audioBytes,
  fileName: 'recording.wav',
);
```

`TranscriptionRequest.fromJson` now leaves an absent `file` as `null` instead of replacing it with an empty string. `toJson` omits an absent `file` and includes `file_url` for URL sources. Bytes and their filename are transport-only fields and do not round-trip through JSON.

### 2) Explicit `null` clears nullable fields in `copyWith`

Previously, `copyWith(language: null)` retained the original language. It now clears it. Omit an argument to retain its existing value. If a nullable input means "leave unchanged" in your application, explicitly fall back to the current value:

```dart
// Before — null preserved request.language
final updated = request.copyWith(language: incomingLanguage);

// After — preserve that behavior for a nullable input
final updated = request.copyWith(
  language: incomingLanguage ?? request.language,
);

// Explicitly clear the language
final withoutLanguage = request.copyWith(language: null);
```

This applies to every nullable field, including `file`, `prompt`, `temperature`, `contextBias`, and `diarize`. When switching sources, clear the old source explicitly:

```dart
final original = TranscriptionRequest(file: 'uploaded-file-id');
final fromUrl = original.copyWith(
  file: null,
  fileUrl: 'https://example.com/recording.wav',
);
```

### 3) Equality and hashing include every request field

Previously, requests with the same `file` and `model` compared equal even when transcription options differed. Equality and `hashCode` now include all fields, with content-based comparison for `fileBytes` and `contextBias`.

If your application intentionally groups requests only by uploaded file ID and model, use an explicit key such as `(request.file, request.model)` instead of the whole request.

### 4) Transcription HTTP requests use multipart bodies

Both `create` and `createStream` now send `multipart/form-data`, matching the API. Uploaded file IDs use the `file_id` form field, URLs use `file_url`, and bytes use the `file` part. Custom HTTP clients, request inspectors, and test doubles must handle multipart requests instead of assuming a JSON body. Repeated `context_bias` and `timestamp_granularities` parts carry array values.

---

## Migrating from v5.x to v6.0.0

v6.0.0 adds prompt/skill registries, managed workflow deployments, and a redesigned RAG search index API. The breaking changes are: the fine-tuning jobs API is removed (a real upstream deprecation, not a spec regression), the RAG search index surface is replaced with a fully Vespa-typed API, a few connector request fields are removed or retyped to match the spec, and some observability dataset record types are renamed.

### 1) Fine-tuning jobs API removed

The legacy fine-tuning jobs endpoints (`client.fineTuning.jobs`) and `FineTuningJobPoller` were dropped by Mistral — confirmed via the official `mistralai/client-python` and `client-ts` SDKs (which ship only fine-tuned-model management) and the [deprecated fine-tuning endpoints notice](https://docs.mistral.ai/api/endpoint/deprecated/fine-tuning). Only fine-tuned model management remains. If you depend on the jobs API, pin the previous package version.

```dart
// Before
final job = await client.fineTuning.jobs.create(request: ...);

// After — jobs API no longer exists; only model management remains
await client.fineTuning.models.update(modelId: 'ft:...', request: ...);
await client.fineTuning.models.archive(modelId: 'ft:...');
```

### 2) RAG search index API replaced

The two legacy `/v1/rag/search_index` endpoints are replaced by the new `/v1/rag/indexes` surface (15 endpoints covering registration, schema details, SD files, retrievables, summary fields, and metrics). Registration now carries fully-typed Vespa schema fields instead of the old `{name, document_count}` shape.

```dart
// Before
final indexes = await client.rag.searchIndexes.list();
await client.rag.searchIndexes.register(request: CreateSearchIndexInfoRequest(...));

// After
final summaries = await client.rag.searchIndexes.listSummaries();
await client.rag.searchIndexes.register(
  request: RegisterSearchIndexRequest(index: RegisterVespaIndexRequest(...)),
);
```

### 3) Connector request fields removed/retyped

- `CreateConnectorRequest`: `protocol` removed; `visibility` retyped from `ResourceVisibility` to `PublicResourceVisibility`.
- `UpdateConnectorRequest`: `connectionConfig`/`connectionSecrets` removed; `protocol` is now a constant `'mcp'` getter.
- `CredentialsStatus.errorMessage` retyped from `String?` to the structured `CredentialsStatusErrorReason?` enum.

Update any code constructing these requests or reading `errorMessage` to match the new shapes.

### 4) Observability dataset record types renamed

`ConversationPayload`/`ConversationSource` are renamed to `DatasetRecordPayload`/`DatasetRecordSource`, and the request wrappers `PostDatasetRecordInSchema`/`PutDatasetRecordPayloadInSchema` are renamed to `CreateDatasetRecordRequest`/`UpdateDatasetRecordPayloadRequest`. `DatasetRecordPayload` is now a pure open map — the `messages` field no longer exists.

```dart
// Before
final payload = ConversationPayload(messages: [...]);

// After — messages field removed; payload is now an open map
final payload = DatasetRecordPayload({'messages': [...]});
```

---

## Migrating from v4.x to v5.0.0

v5.0.0 adds OCR-4 paragraph-level block extraction and the new comma-separated page-range form. The single breaking change is on the OCR request: `pages` becomes a sealed union so it can carry either an explicit page list or the new string/range form (this also corrects a pre-existing drift — the spec already typed `pages` as `string | array<int> | null`). Only OCR callers that pass `pages` are affected.

### 1) `OcrRequest.pages` is now the sealed `OcrPages` union

`OcrRequest.pages` and the `pages` parameter of the `fromUrl`/`fromFile`/`fromBase64` factories change from `List<int>?` to `OcrPages?`. Wrap existing lists in `OcrPages.list(...)`, or use the new `OcrPages.string(...)` form for comma-separated numbers and ranges.

```dart
// Before
OcrRequest.fromUrl(url: url, pages: [0, 1, 2]);

// After — list of page numbers
OcrRequest.fromUrl(url: url, pages: OcrPages.list([0, 1, 2]));

// After — comma-separated numbers and ranges
OcrRequest.fromUrl(url: url, pages: OcrPages.string('0,2-4'));
```

---

## Migrating from v3.x to v4.0.0

v4.0.0 syncs with the latest Mistral spec and is dominated by **additive** changes (Connectors, Observability, RAG, and new Workflow operations). The breaking changes all mirror removals the official `mistralai/client-python` SDK made when Mistral dropped fields/endpoints server-side, so most callers — especially those only using chat completions — need few or no changes. The most likely to affect you is `ChatChoice.message` becoming nullable.

### 1) `ChatChoice.message` is now nullable; `finishReason` is non-nullable

A choice may now carry a `messages` list instead of a single `message`, so `ChatChoice.message` is now `AssistantMessage?`. Conversely, `finishReason` is now non-nullable (`FinishReason`, defaulting to `FinishReason.unknown`). The `ChatCompletionResponseExtensions.message` getter is nullable accordingly.

```dart
// Before
final text = response.choices.first.message.content;

// After — message may be null
final text = response.choices.first.message?.content;
```

### 2) `UsageInfo` drops cached-token detail fields

`numCachedTokens`, `promptTokenDetails`, and `promptTokensDetails` were dropped upstream. `UsageInfo` now exposes only `promptTokens`, `completionTokens`, `totalTokens`, and `promptAudioSeconds`. (`PromptTokensDetails` is retained as a standalone model, matching the official client, but is no longer referenced by `UsageInfo`.)

```dart
// Before
final cached = response.usage?.promptTokensDetails?.cachedTokens;
// After — no longer returned by the API; remove these references
```

### 3) `OcrRequest` drops the `id` field

The `id` field and its `id` named parameter were removed from `OcrRequest.fromUrl` / `fromFile` / `fromBase64`.

```dart
// Before
OcrRequest.fromUrl(url: '...', id: 'req-1');
// After
OcrRequest.fromUrl(url: '...');
```

### 4) Workflow surface changes

- **`WorkerInfo` and `client.workflows.workers` (`whoami()`) removed** — `GET /v1/workflows/workers/whoami` was deleted from the API.
- **`WorkflowExecutionRequest`** — `encodedInput` removed; `extensions` (`Map<String, dynamic>?`) added.
- **`WorkflowRegistration` / `WorkflowRegistrationWithWorkerStatus`** — `taskQueue` is now optional/nullable and `@Deprecated` (deprecated server-side).

### 5) `ObservabilityErrorCode` drops a value

`authForbiddenOrgNotWhitelisted` (`AUTH_FORBIDDEN_ORG_NOT_WHITELISTED`) was removed. Remove any references; exhaustive `switch` statements over `ObservabilityErrorCode` should drop that case.

### 6) `ModelCapabilities.toString()` output changed

`toString()` now emits full field names (`completionChat:` instead of `chat:`, etc.). This affects only code that parses or asserts on the string representation — the fields themselves are unchanged.

---

## Migrating from v2.x to v3.0.0

v3.0.0 syncs with the 2026-04-22 Mistral AI spec. The only breaking change is the removal of the OCR confidence-score API surface — Mistral dropped it server-side, so the client no longer exposes the corresponding types and fields. If you do not use OCR confidence scoring, no migration is needed.

### 1) OCR confidence-score types and fields removed

The server no longer returns confidence data, so the following have been removed from the client:

| Symbol | Notes |
|---|---|
| `OcrConfidenceScore` (class) | Removed upstream |
| `OcrPageConfidenceScores` (class) | Removed upstream |
| `OcrConfidenceScoresGranularity` (enum) | Removed upstream |
| `OcrRequest.confidenceScoresGranularity` (field) | Removed upstream |
| `OcrPage.confidenceScores` (field) | Removed upstream |
| `OcrTable.wordConfidenceScores` (field) | Removed upstream |

Remove any references to these symbols. There is no replacement — the data is no longer returned by the API.

```dart
// Before (v2.x)
final request = OcrRequest.fromUrl(
  url: 'https://example.com/doc.pdf',
  confidenceScoresGranularity: OcrConfidenceScoresGranularity.word,
);
final page = response.pages.first;
final avgConfidence = page.confidenceScores?.averagePageConfidenceScore;

// After (v3.0.0)
final request = OcrRequest.fromUrl(
  url: 'https://example.com/doc.pdf',
);
final page = response.pages.first;
// page.confidenceScores is no longer available
```

### 2) `WorkflowListResponse` removed

The `GET /v1/workflows` endpoint was retired upstream and its response type has been deleted. It had no corresponding client method, so this is unlikely to affect most callers — if you were constructing or deserializing `WorkflowListResponse` manually, remove those references.

---

## Migrating from v1.x to v2.0.0

v2.0.0 updates to the latest Mistral AI spec, replaces untyped `Object` fields with sealed union types, and adds TTS support with a minor breaking change in `AgentCompletionRequest`.

### 1) `ModerationLLMV1Action` → `ModerationLLMAction`

The enum is now shared between V1 and V2 moderation configs.

```dart
// Before (v1.x)
const config = ModerationLLMV1Config(
  action: ModerationLLMV1Action.block,
);

// After (v2.0.0)
const config = ModerationLLMV1Config(
  action: ModerationLLMAction.block,
);
```

### 2) Chat Message `content` → `MessageContent` Sealed Type

All `ChatMessage` variant `content` fields now use the `MessageContent` sealed type instead of `String`, `String?`, or `Object`.

| Variant | Before | After |
|---------|--------|-------|
| `SystemMessage.content` | `String` | `MessageContent` |
| `UserMessage.content` | `Object` | `MessageContent?` |
| `AssistantMessage.content` | `String?` | `MessageContent?` |
| `ToolMessage.content` | `String` | `MessageContent?` |

```dart
// Before (v1.x)
final msg = ChatMessage.user('Hello!');
// content was Object — required casting

// After (v2.0.0)
final msg = ChatMessage.user('Hello!');
// content is MessageContent — pattern match:
switch (msg.content) {
  case MessageTextContent(:final text): print(text);
  case MessagePartsContent(:final parts): print('${parts.length} parts');
  case null: print('no content');
}
```

### 3) `EmbeddingRequest.input` → `EmbedInput` Sealed Type

```dart
// Before (v1.x)
EmbeddingRequest(model: 'model', input: 'text');  // Object

// After (v2.0.0)
EmbeddingRequest.single(model: 'model', input: 'text');
EmbeddingRequest.batch(model: 'model', input: ['a', 'b']);
```

### 4) `ContentPart.fromJson` No Longer Throws

Unknown content types now return `UnknownContentPart` instead of throwing `FormatException`.

### 5) `AgentCompletionRequest.stop` → `StopSequence`

```dart
// Before (v1.x)
AgentCompletionRequest(agentId: 'agent-1', messages: [...], stop: ['END']);

// After (v2.0.0)
AgentCompletionRequest(agentId: 'agent-1', messages: [...], stop: StopSequence.multiple(['END']));
```

---

## Migrating from v0.x to v1.0.0

This guide helps you migrate from the old `mistralai_dart` client (v0.x) to the new **v1.0.0** (complete rewrite with resource-based organization and comprehensive API coverage).

## Overview of Changes

The new client mirrors the official REST structure with **resource-based APIs**. Instead of calling methods directly on the client, you now use resource objects:

* `client.chat` — Chat completions with streaming support
* `client.embeddings` — Text embeddings generation
* `client.models` — Model listing and management
* `client.files` — File upload and management
* `client.fim` — Fill-in-the-Middle code completions (Codestral)
* `client.fineTuning` — Fine-tuning job management
* `client.batch` — Batch job processing
* `client.ocr` — OCR text extraction
* `client.audio` — Audio transcription
* `client.classifications` — Text classification
* `client.moderations` — Content moderation
* `client.agents` — AI agents (Beta)
* `client.conversations` — Conversations (Beta)
* `client.libraries` — Document libraries for RAG (Beta)

## Quick Reference Table

| Operation | Old API (v0.x) | New API (v1.0.0) |
| --- | --- | --- |
| **Initialize Client** | `MistralAIClient(apiKey: 'KEY')` | `MistralClient.withApiKey('KEY')` |
| **Chat Completion** | `client.createChatCompletion(request: ...)` | `client.chat.create(request: ...)` |
| **Chat Stream** | `client.createChatCompletionStream(request: ...)` | `client.chat.createStream(request: ...)` |
| **Create Embedding** | `client.createEmbedding(request: ...)` | `client.embeddings.create(request: ...)` |
| **List Models** | `client.listModels()` | `client.models.list()` |
| **Close Client** | `client.endSession()` | `client.close()` |
| **User Message** | `ChatCompletionMessage(role: ChatCompletionMessageRole.user, content: 'text')` | `ChatMessage.user('text')` |
| **System Message** | `ChatCompletionMessage(role: ChatCompletionMessageRole.system, content: 'text')` | `ChatMessage.system('text')` |
| **Model Identifier** | `ChatCompletionModel.model(ChatCompletionModels.mistralSmallLatest)` | `'mistral-small-latest'` (string) |
| **Embedding Model** | `EmbeddingModel.model(EmbeddingModels.mistralEmbed)` | `'mistral-embed'` (string) |

## 1) Client Initialization

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

// Before (v0.x)
final old = MistralAIClient(apiKey: 'YOUR_API_KEY');

// After (v1.0.0) - Simple
final client = MistralClient.withApiKey('YOUR_API_KEY');

// After (v1.0.0) - Full configuration
final client = MistralClient(
  config: MistralConfig(
    authProvider: ApiKeyProvider('YOUR_API_KEY'),
    baseUrl: 'https://api.mistral.ai', // optional
    timeout: Duration(seconds: 60),    // optional
    retryPolicy: RetryPolicy(maxRetries: 3), // optional
  ),
);
```

### Custom Base URL

```dart
// Before
final client = MistralAIClient(
  apiKey: 'YOUR_API_KEY',
  baseUrl: 'https://my-proxy.com',
);

// After
final client = MistralClient.withBaseUrl(
  apiKey: 'YOUR_API_KEY',
  baseUrl: 'https://my-proxy.com',
);
```

### Closing the Client

```dart
// Before
client.endSession();

// After
client.close();
```

## 2) Chat Completions

```dart
// Before
final response = await client.createChatCompletion(
  request: ChatCompletionRequest(
    model: ChatCompletionModel.model(ChatCompletionModels.mistralSmallLatest),
    messages: const [
      ChatCompletionMessage(
        role: ChatCompletionMessageRole.system,
        content: 'You are a helpful assistant.',
      ),
      ChatCompletionMessage(
        role: ChatCompletionMessageRole.user,
        content: 'Hello!',
      ),
    ],
  ),
);
final text = response.choices.first.message.content;

// After
final response = await client.chat.create(
  request: ChatCompletionRequest(
    model: 'mistral-small-latest',
    messages: [
      ChatMessage.system('You are a helpful assistant.'),
      ChatMessage.user('Hello!'),
    ],
  ),
);
final text = response.text; // Convenience extension
```

**Key changes:**

* Access under `client.chat`
* Model is now a plain string instead of `ChatCompletionModel.model(...)`
* Messages use factory constructors: `ChatMessage.user()`, `ChatMessage.system()`, etc.
* Response extensions: `response.text`, `response.hasToolCalls`, `response.toolCalls`

## 3) Streaming

```dart
// Before
final stream = client.createChatCompletionStream(
  request: ChatCompletionRequest(
    model: ChatCompletionModel.model(ChatCompletionModels.mistralSmallLatest),
    messages: const [
      ChatCompletionMessage(
        role: ChatCompletionMessageRole.user,
        content: 'Tell me a story',
      ),
    ],
  ),
);
var text = '';
await for (final chunk in stream) {
  final delta = chunk.choices.first.delta.content;
  if (delta != null) {
    text += delta;
  }
}

// After
final stream = client.chat.createStream(
  request: ChatCompletionRequest(
    model: 'mistral-small-latest',
    messages: [ChatMessage.user('Tell me a story')],
  ),
);

// Option 1: Manual iteration
await for (final chunk in stream) {
  final delta = chunk.text; // Convenience extension
  if (delta != null) {
    stdout.write(delta);
  }
}

// Option 2: Stream extension to collect all text
final text = await stream.text;
```

**Stream extensions:**

* `chunk.text` — Get text content from chunk
* `chunk.hasToolCalls` — Check if chunk has tool calls
* `await stream.text` — Collect all text into a single string
* `await stream.allToolCalls` — Collect all tool calls

## 4) Messages

### Creating Messages

```dart
// Before
const userMessage = ChatCompletionMessage(
  role: ChatCompletionMessageRole.user,
  content: 'Hello!',
);

const systemMessage = ChatCompletionMessage(
  role: ChatCompletionMessageRole.system,
  content: 'You are a helpful assistant.',
);

const assistantMessage = ChatCompletionMessage(
  role: ChatCompletionMessageRole.assistant,
  content: 'How can I help?',
);

// After
final userMessage = ChatMessage.user('Hello!');
final systemMessage = ChatMessage.system('You are a helpful assistant.');
final assistantMessage = ChatMessage.assistant('How can I help?');
```

### Multimodal Messages (Images)

```dart
// After (new feature)
final message = ChatMessage.userMultimodal([
  ContentPart.text('What is in this image?'),
  ContentPart.imageUrl('https://example.com/image.jpg'),
]);
```

> **Breaking change**: `TextContentPart` and `ImageUrlContentPart` constructors
> changed from **named** parameters to **positional** parameters:
> ```dart
> // Before (v0.x)
> TextContentPart(text: 'Hello')
> ImageUrlContentPart(url: 'https://example.com/image.jpg')
>
> // After (v1.0.0)
> TextContentPart('Hello')
> ImageUrlContentPart('https://example.com/image.jpg')
> ```
> If you use `ContentPart.text(...)` / `ContentPart.imageUrl(...)` factory
> constructors, no changes are needed.

### Tool Messages

```dart
// Before - Tool result message was part of ChatCompletionMessage
// with role: ChatCompletionMessageRole.tool

// After
final toolMessage = ChatMessage.tool(
  toolCallId: 'call_123',
  content: '{"temperature": 22, "unit": "celsius"}',
  name: 'get_weather', // optional
);
```

## 5) Model Specification

The new API uses plain strings for model identifiers instead of union types:

```dart
// Before - Using enum
ChatCompletionModel.model(ChatCompletionModels.mistralSmallLatest)
ChatCompletionModel.model(ChatCompletionModels.mistralLargeLatest)
EmbeddingModel.model(EmbeddingModels.mistralEmbed)

// Before - Using custom model ID
ChatCompletionModel.modelId('my-fine-tuned-model')

// After - Just strings
'mistral-small-latest'
'mistral-large-latest'
'mistral-embed'
'my-fine-tuned-model'
```

## 6) Embeddings

```dart
// Before
final response = await client.createEmbedding(
  request: EmbeddingRequest(
    model: EmbeddingModel.model(EmbeddingModels.mistralEmbed),
    input: ['Hello', 'World'],
    outputDtype: EmbeddingOutputDtype.float,
    encodingFormat: EmbeddingEncodingFormat.float,
  ),
);

// After
final response = await client.embeddings.create(
  request: EmbeddingRequest.batch(
    model: 'mistral-embed',
    input: ['Hello', 'World'],
    outputDtype: EmbeddingDtype.float,
    encodingFormat: 'float', // Now a string
  ),
);

// Or for single input
final response = await client.embeddings.create(
  request: EmbeddingRequest.single(
    model: 'mistral-embed',
    input: 'Hello, world!',
  ),
);
```

**Key changes:**

* Access under `client.embeddings`
* Factory constructors: `EmbeddingRequest.single()` and `EmbeddingRequest.batch()`
* `EmbeddingOutputDtype` → `EmbeddingDtype`
* `EmbeddingEncodingFormat` → plain string (`'float'` or `'base64'`)

## 7) Tools and Function Calling

### Defining Tools

```dart
// Before
const tool = Tool(
  type: ToolType.function,
  function: FunctionDefinition(
    name: 'get_weather',
    description: 'Get the current weather',
    parameters: {
      'type': 'object',
      'properties': {
        'location': {'type': 'string', 'description': 'The city name'},
      },
      'required': ['location'],
    },
  ),
);

// After
final tool = Tool.function(
  name: 'get_weather',
  description: 'Get the current weather',
  parameters: {
    'type': 'object',
    'properties': {
      'location': {'type': 'string', 'description': 'The city name'},
    },
    'required': ['location'],
  },
);
```

### Built-in Tools (New Feature)

The new API supports Mistral's built-in tools:

```dart
// Web search
final webSearch = Tool.webSearch();

// Premium web search (with news agencies)
final webSearchPremium = Tool.webSearchPremium();

// Code interpreter
final codeInterpreter = Tool.codeInterpreter();

// Image generation
final imageGen = Tool.imageGeneration();

// Document library for RAG
final docLib = Tool.documentLibrary(libraryIds: ['lib-123']);
```

### Tool Choice

```dart
// Before
toolChoice: ChatCompletionToolChoice.enumeration(
  ChatCompletionToolChoiceOption.auto,
)
toolChoice: ChatCompletionToolChoice.enumeration(
  ChatCompletionToolChoiceOption.any,
)
toolChoice: ChatCompletionToolChoice.toolChoiceTool(
  ToolChoiceTool(
    type: ToolChoiceToolType.function,
    function: ToolChoiceToolFunction(name: 'get_weather'),
  ),
)

// After - Using constants
toolChoice: ToolChoice.auto
toolChoice: ToolChoice.any
toolChoice: ToolChoice.none
toolChoice: ToolChoice.required

// After - Specific function
toolChoice: ToolChoice.function('get_weather')

// After - Using classes directly
toolChoice: const ToolChoiceAuto()
toolChoice: const ToolChoiceAny()
toolChoice: ToolChoiceFunction(name: 'get_weather')
```

### Handling Tool Calls

```dart
// Before
final toolCalls = response.choices.first.message.toolCalls;
if (toolCalls != null && toolCalls.isNotEmpty) {
  for (final call in toolCalls) {
    final name = call.function?.name;
    final args = call.function?.arguments;
    // ...
  }
}

// After - Using extensions
if (response.hasToolCalls) {
  for (final call in response.toolCalls) {
    final name = call.function.name;  // Never null
    final args = call.function.arguments;  // Never null
    // ...
  }
}
```

**Key changes:**

* `ToolCall.id`, `ToolCall.function` are now required fields (with sensible defaults)
* Use `response.hasToolCalls` and `response.toolCalls` extensions
* `ToolCallType` enum removed; `type` is now just a string

## 8) Response Format

```dart
// Before
responseFormat: ResponseFormat(type: ResponseFormatType.jsonObject)

responseFormat: ResponseFormat(
  type: ResponseFormatType.jsonSchema,
  jsonSchema: JsonSchema(
    name: 'person',
    schema: {'type': 'object', 'properties': {...}},
  ),
)

// After
responseFormat: ResponseFormat.jsonObject

responseFormat: ResponseFormat.text

responseFormat: ResponseFormat.jsonSchema(
  name: 'person',
  schema: {'type': 'object', 'properties': {...}},
  description: 'A person object',  // optional
  strict: true,  // optional
)
```

## 9) Exception Handling

```dart
// Before
try {
  await client.createChatCompletion(request: request);
} on MistralAIClientException catch (e) {
  print('Error: ${e.message}');
  print('Status code: ${e.code}');
}

// After
try {
  await client.chat.create(request: request);
} on RateLimitException catch (e) {
  // 429 - Rate limited
  print('Rate limited, retry after: ${e.retryAfter}');
} on ValidationException catch (e) {
  // 400 - Bad request
  print('Validation error: ${e.message}');
} on AuthenticationException catch (e) {
  // 401 - Invalid API key
  print('Auth error: ${e.message}');
} on ApiException catch (e) {
  // Other API errors
  print('API error: ${e.statusCode} - ${e.message}');
}
```

## 10) New Features in v1.0.0

### Fill-in-the-Middle (FIM) Code Completions

```dart
final response = await client.fim.create(
  request: FimCompletionRequest(
    model: 'codestral-latest',
    prompt: 'def fibonacci(n):',
    suffix: '\n    return result',
  ),
);
```

### Fine-tuning

```dart
// Create a fine-tuning job
final job = await client.fineTuning.jobs.create(
  request: CreateFineTuningJobRequest(
    model: 'mistral-small-latest',
    trainingFiles: [TrainingFile(fileId: 'file-123')],
    hyperparameters: Hyperparameters(epochs: 3),
  ),
);

// List jobs
final jobs = await client.fineTuning.jobs.list();

// Manage models
await client.fineTuning.models.archive(modelId: 'ft:model-123');
await client.fineTuning.models.unarchive(modelId: 'ft:model-123');
```

### Batch Processing

```dart
final job = await client.batch.jobs.create(
  request: CreateBatchJobRequest(
    inputFileId: 'file-123',
    model: 'mistral-small-latest',
    endpoint: '/v1/chat/completions',
  ),
);
```

### OCR

```dart
final response = await client.ocr.process(
  request: OcrRequest(
    model: 'mistral-ocr-latest',
    document: OcrDocument.url('https://example.com/document.pdf'),
  ),
);
```

### Audio Transcription

```dart
final response = await client.audio.transcriptions.create(
  request: TranscriptionRequest(
    model: 'mistral-audio-latest',
    file: audioFileId, // ID from client.files.upload()
  ),
);
```

### Agents (Beta)

```dart
final response = await client.agents.complete(
  request: AgentCompletionRequest(
    agentId: 'agent-123',
    messages: [ChatMessage.user('Hello!')],
  ),
);
```

### Libraries (Beta)

```dart
// Create a document library
final library = await client.libraries.create(name: 'My Knowledge Base');

// Add a document (file must be uploaded first via client.files.upload())
final doc = await client.libraries.documents.create(
  libraryId: library.id,
  fileId: fileId, // ID from client.files.upload()
);

// Use in chat with document_library tool
final response = await client.chat.create(
  request: ChatCompletionRequest(
    model: 'mistral-large-latest',
    messages: [ChatMessage.user('What does the document say about X?')],
    tools: [Tool.documentLibrary(libraryIds: [library.id])],
  ),
);
```

### Prediction (Speculative Decoding)

```dart
final response = await client.chat.create(
  request: ChatCompletionRequest(
    model: 'mistral-large-latest',
    messages: [ChatMessage.user('Complete this code...')],
    prediction: Prediction(
      type: 'content',
      content: 'Expected output content here...',
    ),
  ),
);
```

### Prompt Mode (Reasoning)

```dart
final response = await client.chat.create(
  request: ChatCompletionRequest(
    model: 'mistral-large-latest',
    messages: [ChatMessage.user('Solve this problem step by step...')],
    promptMode: MistralPromptMode.reasoning,
  ),
);
```

## Common Pitfalls & Notes

* **Model strings are case-sensitive**: Use `'mistral-small-latest'`, not `'Mistral-Small-Latest'`
* **ToolCall fields are no longer nullable**: Access `toolCall.id` and `toolCall.function.name` directly without null checks
* **Stream extensions collect the entire stream**: `await stream.text` consumes the stream; you can't iterate it again
* **Factory constructors for sealed classes**: Use `ChatMessage.user()` instead of constructing `UserMessage` directly
* **Encoding format changed**: `EmbeddingEncodingFormat.float` is now just the string `'float'`

## Type Mapping Summary

| Old Type | New Type |
| --- | --- |
| `MistralAIClient` | `MistralClient` |
| `MistralAIClientException` | `ApiException`, `RateLimitException`, etc. |
| `ChatCompletionMessage` | `ChatMessage` (sealed class) |
| `ChatCompletionMessageRole` | Factory constructors on `ChatMessage` |
| `ChatCompletionModel` | `String` |
| `ChatCompletionModels` | Plain strings |
| `EmbeddingModel` | `String` |
| `EmbeddingModels` | Plain strings |
| `EmbeddingOutputDtype` | `EmbeddingDtype` |
| `EmbeddingEncodingFormat` | `String` |
| `ChatCompletionToolChoice` | `ToolChoice` (sealed class) |
| `ChatCompletionToolChoiceOption` | `ToolChoiceNone`, `ToolChoiceAuto`, etc. |
| `ResponseFormat` | `ResponseFormat` (sealed class) |
| `ResponseFormatType` | Factory constructors on `ResponseFormat` |
| `ToolCallType` | `String` |
| `AssistantMessageRole` | Removed (assistant message has role built-in) |
| `ChatCompletionFinishReason` | `FinishReason` |
| `ChatCompletionStreamResponse` | `ChatCompletionStreamResponse` |
| `ChatCompletionStreamDelta` | `DeltaContent` |
