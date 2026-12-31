## 10.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

This release includes [5 coding agent skills](skills/) for setup, error handling, Chat Completions, Responses and OCR. Run `dart run skills@ get` from your project root to install them.

You can use [Voxtral 3.1](https://docs.mistral.ai/resources/release-notes/2026-12-21-voxtral-3-1-audio-family) for audio and [check watermarks](https://docs.mistral.ai/inference/watermarking) on text and media. Send Voice Agent updates through the authenticated backend. Review [connector access](https://docs.mistral.ai/resources/release-notes/2026-12-14-connectors-workspace-scoping-and-marketplace) before workspace restrictions take effect.

- **BREAKING** **FEAT**: Validate Voice requests and expose billing allowances and API error details ([#889](https://github.com/davidmigloz/ai_clients_dart/issues/889)) ([#877](https://github.com/davidmigloz/ai_clients_dart/issues/877)). ([3360895b](https://github.com/davidmigloz/ai_clients_dart/commit/3360895b2d031e0f6e8e77efacb4e97932ac5f60))
- **BREAKING** **FEAT**: Add web filters and Studio sessions ([#886](https://github.com/davidmigloz/ai_clients_dart/issues/886)) ([#881](https://github.com/davidmigloz/ai_clients_dart/issues/881)). ([3f15a19c](https://github.com/davidmigloz/ai_clients_dart/commit/3f15a19c9f0a06b28eec8e5d59a42a4b5c4457ce))
- **BREAKING** **FEAT**: Share libraries with groups and reject duplicate skill aliases ([#803](https://github.com/davidmigloz/ai_clients_dart/issues/803)) ([#754](https://github.com/davidmigloz/ai_clients_dart/issues/754)). ([648b89bd](https://github.com/davidmigloz/ai_clients_dart/commit/648b89bd6c7e179f33c03f7a07c20e61f600aeec))
- **BREAKING** **FEAT**: Stream run history and manage OTLP exports ([#797](https://github.com/davidmigloz/ai_clients_dart/issues/797)) ([#753](https://github.com/davidmigloz/ai_clients_dart/issues/753)). ([e42d7780](https://github.com/davidmigloz/ai_clients_dart/commit/e42d77808d4353c29782c02c565c36827a8e17b5))
- **BREAKING** **FEAT**: Manage spending and connector access ([#789](https://github.com/davidmigloz/ai_clients_dart/issues/789)) ([#752](https://github.com/davidmigloz/ai_clients_dart/issues/752)). ([b80797ef](https://github.com/davidmigloz/ai_clients_dart/commit/b80797ef974e8f6943ef62f0e273353cd9ef1077))
- **BREAKING** **FEAT**: Mark generated output and support Voxtral 3.1 ([#784](https://github.com/davidmigloz/ai_clients_dart/issues/784)) ([#751](https://github.com/davidmigloz/ai_clients_dart/issues/751)). ([8dd7b103](https://github.com/davidmigloz/ai_clients_dart/commit/8dd7b1036633e2428cca72b211e0f4d3b182ddce))
- **FEAT**: Ship agent skills with the package ([#839](https://github.com/davidmigloz/ai_clients_dart/issues/839)). ([a684afa3](https://github.com/davidmigloz/ai_clients_dart/commit/a684afa36687c5f753dfa19c372c7e00cf0ba2be))
- **FIX**: Deprecate the old spending cap, agent list and library update methods ([#893](https://github.com/davidmigloz/ai_clients_dart/issues/893)) ([#892](https://github.com/davidmigloz/ai_clients_dart/issues/892)). ([611d5aeb](https://github.com/davidmigloz/ai_clients_dart/commit/611d5aeb9c0e5bc04bdb81048e575a71b417670d))
- **FIX**: Enforce request and streaming timeouts ([#847](https://github.com/davidmigloz/ai_clients_dart/issues/847)). ([564f2733](https://github.com/davidmigloz/ai_clients_dart/commit/564f2733babff333e667eea0097b7c048f4632da))
- **TEST**: Test how Chat and embedding responses decode model fields ([#921](https://github.com/davidmigloz/ai_clients_dart/issues/921)). ([82098231](https://github.com/davidmigloz/ai_clients_dart/commit/82098231d4859737592f87bd994c01026d896851))
- **TEST**: Check alternative JSON encodings in Mistral fixtures ([#910](https://github.com/davidmigloz/ai_clients_dart/issues/910)). ([bc269e1a](https://github.com/davidmigloz/ai_clients_dart/commit/bc269e1a981a1a80b0fb4664754153e03d34cb04))
- **TEST**: Check the bundled agent skills and examples offline ([#841](https://github.com/davidmigloz/ai_clients_dart/issues/841)). ([996576f1](https://github.com/davidmigloz/ai_clients_dart/commit/996576f16af6cda37d0d89ea1b3aa7c53f386280))

## 9.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

The client now supports stateless generation and input token counts through the [Responses API](https://docs.mistral.ai/inference/conversations/responses).
Use [Managed Search](https://docs.mistral.ai/resources/release-note/2026-10-30-managed-search-index-a-managed-vector-index-for-agents-and-workflows) to index and query documents and [Voxtral 3](https://docs.mistral.ai/resources/release-note/2026-10-20-voxtral-3-audio-family-release) to transcribe audio with speaker labels and segment timestamps.
When upgrading, update callers that read `DeltaContent.content` as a string or expect every library share deletion to return a record.

- **BREAKING** **FEAT**: Add HTTP connectors and scoped credentials. Use PATCH for credential upserts ([#629](https://github.com/davidmigloz/ai_clients_dart/issues/629)). ([248dd9a9](https://github.com/davidmigloz/ai_clients_dart/commit/248dd9a9c074d4b670cea7a4ab4a46767660f649))
- **BREAKING** **FEAT**: Add Observability evaluations, scorers, and OpenTelemetry trace queries ([#623](https://github.com/davidmigloz/ai_clients_dart/issues/623)). ([49c3e60f](https://github.com/davidmigloz/ai_clients_dart/commit/49c3e60f2769c9831ed74ddab6a6ec40dd36056a))
- **BREAKING** **FEAT**: Use the current Agents and Conversations routes and stream typed conversation events ([#621](https://github.com/davidmigloz/ai_clients_dart/issues/621)). ([5ca1f78f](https://github.com/davidmigloz/ai_clients_dart/commit/5ca1f78f1672c750569fa8a5c7da9f65070289ff))
- **BREAKING** **FEAT**: Support OCR 4.1 block confidence, multimodal embeddings, and classifier target scores ([#619](https://github.com/davidmigloz/ai_clients_dart/issues/619)). ([efeef83f](https://github.com/davidmigloz/ai_clients_dart/commit/efeef83ff42c27bd979a85f4fdc7a8372fa9eae1))
- **BREAKING** **FEAT**: Add workflow deployment archives, worker listing, and tags. Update deployment build settings ([#617](https://github.com/davidmigloz/ai_clients_dart/issues/617)). ([ac90e2f9](https://github.com/davidmigloz/ai_clients_dart/commit/ac90e2f93e08d5e431c121ad7e1d9491108e6ac9))
- **BREAKING** **FEAT**: Update file uploads and signed URLs, agent-based batches, libraries, and model registries ([#614](https://github.com/davidmigloz/ai_clients_dart/issues/614)). ([2d4676de](https://github.com/davidmigloz/ai_clients_dart/commit/2d4676de00043640b11d77b0901b65aeebda4f59))
- **BREAKING** **FEAT**: Add Voxtral 3 transcription and speech controls, voice search, and WAV sample downloads ([#615](https://github.com/davidmigloz/ai_clients_dart/issues/615)). ([6ce6a260](https://github.com/davidmigloz/ai_clients_dart/commit/6ce6a2607d35d8a0245065322b2d238c5a571484))
- **BREAKING** **FEAT**: Add completion controls and log probabilities, and decode structured FIM output ([#613](https://github.com/davidmigloz/ai_clients_dart/issues/613)). ([278b7f59](https://github.com/davidmigloz/ai_clients_dart/commit/278b7f593bbe04012604968cd6ab46999f89d1de))
- **BREAKING** **FIX**: Return `null` when a library share deletion succeeds with HTTP 204 ([#631](https://github.com/davidmigloz/ai_clients_dart/issues/631)). ([84640a4a](https://github.com/davidmigloz/ai_clients_dart/commit/84640a4a88c8f7cad29cbf8193d269150f2c8011))
- **BREAKING** **FIX**: Decode content lists in streamed deltas and expose answer text through `chunk.text` ([#594](https://github.com/davidmigloz/ai_clients_dart/issues/594)). ([78c1c7b1](https://github.com/davidmigloz/ai_clients_dart/commit/78c1c7b1ad8448f752d02a98850a46ae9e5f933d))
- **FEAT**: Add Admin billing, workspace API keys, audit events, and Vibe usage analytics ([#626](https://github.com/davidmigloz/ai_clients_dart/issues/626)). ([dabdc23c](https://github.com/davidmigloz/ai_clients_dart/commit/dabdc23cc5d6b9800d609474da786f2d03f0d692))
- **FEAT**: Manage Voice Agents and hosted audio sessions with room credentials and signed lifecycle webhooks ([#624](https://github.com/davidmigloz/ai_clients_dart/issues/624)). ([8d34cff6](https://github.com/davidmigloz/ai_clients_dart/commit/8d34cff6e22f0eb068d20c6faee8b5c0d5cb12a3))
- **FEAT**: Add caller identity, workspace service accounts, and workflow event sources ([#625](https://github.com/davidmigloz/ai_clients_dart/issues/625)). ([340d1fe1](https://github.com/davidmigloz/ai_clients_dart/commit/340d1fe125d2b6ed57f7a869dec558a1fd65d131))
- **FEAT**: Add an Enterprise Admin client for users, workspaces, groups, roles, and SCIM ([#622](https://github.com/davidmigloz/ai_clients_dart/issues/622)). ([df2da04c](https://github.com/davidmigloz/ai_clients_dart/commit/df2da04c865d308a7cc59f205410d8157f132647))
- **FEAT**: Add realtime Voxtral transcription and speech over WebSockets ([#620](https://github.com/davidmigloz/ai_clients_dart/issues/620)). ([f6a85276](https://github.com/davidmigloz/ai_clients_dart/commit/f6a85276c0080e9be0c499537b53334dcdf8be33))
- **FEAT**: Add stateless Responses, typed stream events, and input token counts ([#618](https://github.com/davidmigloz/ai_clients_dart/issues/618)). ([3c82395c](https://github.com/davidmigloz/ai_clients_dart/commit/3c82395c63d34cbee1cdab2427273cf1fe2836c2))
- **FEAT**: Create and query Managed Search indexes, ingest documents, and stream summaries ([#616](https://github.com/davidmigloz/ai_clients_dart/issues/616)). ([95a183ba](https://github.com/davidmigloz/ai_clients_dart/commit/95a183baa8d42f26e0ab7143800dc2a9450002a3))
- **FIX**: Decode Admin member statuses and workspace page object types as enums ([#634](https://github.com/davidmigloz/ai_clients_dart/issues/634)). ([e8d7244b](https://github.com/davidmigloz/ai_clients_dart/commit/e8d7244b0614b2673f67a1f323c8be875daa7aca))
- **FIX**: Send classifier requests to `/v1/classifications` and `/v1/chat/classifications` ([#633](https://github.com/davidmigloz/ai_clients_dart/issues/633)). ([4ef0ce39](https://github.com/davidmigloz/ai_clients_dart/commit/4ef0ce39a7a3324bbb5dc211ad79dadbe669afd9))
- **FIX**: Redact webhook verification tokens from workflow trigger errors ([#632](https://github.com/davidmigloz/ai_clients_dart/issues/632)). ([5cceadce](https://github.com/davidmigloz/ai_clients_dart/commit/5cceadce343498ef09c371f9fda323b1be35b4dc))
- **FIX**: Return typed validation errors for Managed Search queries ([#630](https://github.com/davidmigloz/ai_clients_dart/issues/630)). ([1293dedd](https://github.com/davidmigloz/ai_clients_dart/commit/1293dedd5497bb4aaa10135cad8833b4f3a9f8b8))

## 8.3.0

Adds optional `abortTrigger` parameters across chat, FIM, agents, speech, transcription, RAG summaries and workflow streams. Abort signals and listener cancellation now interrupt pending authentication, response headers and stalled SSE/NDJSON bodies, while preserving shared HTTP clients and successful connection reuse.

- **FIX**: Cancel stalled streaming requests ([#438](https://github.com/davidmigloz/ai_clients_dart/issues/438)). ([65eb5d09](https://github.com/davidmigloz/ai_clients_dart/commit/65eb5d09ada025552b8c4b33d4d0aae7a2a0fb85))

## 8.2.0

Restores cached prompt-token details on `UsageInfo` for [prompt-cache](https://docs.mistral.ai/studio/conversations/advanced/prompt-caching) and cost accounting, and adds `CompletionTokensDetails` for reasoning-token usage. All added fields are optional.

- **FEAT**: restore prompt and completion token details on UsageInfo ([#410](https://github.com/davidmigloz/ai_clients_dart/issues/410)). ([4b979ec9](https://github.com/davidmigloz/ai_clients_dart/commit/4b979ec93da34859e88a39a3f5a2a70fb43ea8d8))

## 8.1.0

Fixes Flutter Web and dart2wasm requests blocked by Mistral CORS by omitting the `X-Request-ID` header by default. Request IDs remain available for logging and error correlation; enable `MistralConfig.sendRequestIdHeader` when using a proxy that accepts the header. Explicit caller-supplied headers are preserved.

- **FIX**: Make X-Request-ID header opt-in for browser CORS ([#314](https://github.com/davidmigloz/ai_clients_dart/issues/314)). ([74926842](https://github.com/davidmigloz/ai_clients_dart/commit/74926842fbc2fe71131447572328292552e607ef))

## 8.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Requires Dart 3.12 or later; upgrade your Dart SDK or the Dart SDK bundled with Flutter before updating this package. File uploads now include authentication and request IDs, use the shared error mapping, and retry with a fresh multipart body.

- **BREAKING** **CHORE**: Require Dart >=3.12.0 and align compatible development tooling ([#309](https://github.com/davidmigloz/ai_clients_dart/issues/309)). ([804bf19b](https://github.com/davidmigloz/ai_clients_dart/commit/804bf19b499665aebfd40344def09a74a07a814b))
- **FIX**: send files.upload through the interceptor chain ([#308](https://github.com/davidmigloz/ai_clients_dart/issues/308)). ([7d53cf91](https://github.com/davidmigloz/ai_clients_dart/commit/7d53cf916df43e46b759daec9c9411215d04fb90))

## 7.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Audio transcription now accepts in-memory bytes with a filename or an audio URL, alongside uploaded file IDs, and sends the multipart requests expected by the [Mistral API](https://docs.mistral.ai/api/). Both regular and streaming transcriptions support these sources, with replayable multipart bodies for retries of regular requests. **Breaking:** `TranscriptionRequest.file` is now nullable, explicit `null` arguments to `copyWith` clear nullable fields, and request equality and hashing include every field.

- **BREAKING** **FEAT**: Accept audio bytes and URLs in transcriptions ([#304](https://github.com/davidmigloz/ai_clients_dart/issues/304)). ([c8d0ad9e](https://github.com/davidmigloz/ai_clients_dart/commit/c8d0ad9ed8b593688e87d9ed31e941fbec04f5f1))

## 6.1.0

Adds the official `index` field to `ToolCall`, which Mistral sets on streamed tool-call deltas. Without it, deltas from parallel calls to the same tool could not be correlated, so their arguments were conflated while accumulating a stream. The field round-trips through JSON and is included in `==`, `hashCode`, and `toString`.

- **FIX**: Retain streamed tool-call indexes ([#295](https://github.com/davidmigloz/ai_clients_dart/issues/295)). ([045c5b9d](https://github.com/davidmigloz/ai_clients_dart/commit/045c5b9d3f68672e99784e1cfb8e3559c552a965))

## 6.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds `client.prompts` and `client.skills` v2 registries with versioning and aliases, managed workflow deployments (create/start/stop/restart with SSE log streaming), and new `client.users.me()` and connector `share`/`deleteAllUserCredentials` endpoints. **Breaking:** the RAG search index API is replaced by a fully Vespa-typed `/v1/rag/indexes` surface, and the fine-tuning jobs API (along with `FineTuningJobPoller`) is removed entirely — a confirmed upstream deprecation per the [Mistral changelog](https://docs.mistral.ai/getting-started/changelog/) and [deprecated fine-tuning endpoints notice](https://docs.mistral.ai/api/endpoint/deprecated/fine-tuning) — with only fine-tuned-model management remaining. Connector request fields and observability dataset record types are also renamed/retyped to match the current spec.

- **BREAKING** **FEAT**: Prompts/skills registries, RAG index redesign, managed deployments; drop deprecated fine-tuning jobs ([#287](https://github.com/davidmigloz/ai_clients_dart/issues/287)). ([8bc0db54](https://github.com/davidmigloz/ai_clients_dart/commit/8bc0db540723a20d2eee9afd379919f8c095e56c))

## 5.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds [OCR-4 paragraph-level block extraction](https://docs.mistral.ai/studio-api/document-processing/basic_ocr#block-extraction): set `OcrRequest.includeBlocks: true` to receive `OcrPage.blocks`, a sealed 13-variant `OcrBlock` union (text, title, list, table, image, equation, caption, code, and more), each with a bounding box and `content` in reading order. **Breaking:** `OcrRequest.pages` changes from `List<int>?` to the sealed `OcrPages` union, which also supports the new comma-separated string/range form (`OcrPages.string('0,2-4')`) alongside explicit lists (`OcrPages.list([0, 1, 2])`). Also fixes `buildUrl` producing a double slash when the base URL has a trailing slash and dropping (or collapsing repeated) base-URL query params, and adds a canonical package example so pub.dev's "Package has an example" check passes.

- **BREAKING** **FEAT**: OCR-4 block extraction & pages union ([#269](https://github.com/davidmigloz/ai_clients_dart/issues/269)). ([ce96a1a3](https://github.com/davidmigloz/ai_clients_dart/commit/ce96a1a3fe5272932912f827c72592e43a5baf8c))
- **FIX**: Avoid double slash and preserve base URL query params in buildUrl ([#272](https://github.com/davidmigloz/ai_clients_dart/issues/272)). ([2c403df3](https://github.com/davidmigloz/ai_clients_dart/commit/2c403df34a842c07042dd4f64650096b7ffb974f))

## 4.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs `mistralai_dart` with the latest Mistral OpenAPI spec (+46 paths, +123 schemas over the 2026-06-05 baseline), cross-checked field-by-field against the official `mistralai/client-python` SDK. Adds four new beta surfaces — **Connectors** (`client.connectors`: full CRUD + auth + tools + credentials), **Observability** traces/spans/logs (`client.observability`), **RAG** (`client.rag`: ingestion pipelines + search index), and new **Workflow** operations (bulk archive/unarchive, schedule pause/resume/trigger, execution logs + SSE) — plus many additive fields and enum values (`ReasoningEffort.minimal`/`xhigh`, expanded `ModelCapabilities`, `ThinkContentPart.signature`, and more). **The breaking changes mirror server-side removals from the official Python SDK and affect a narrow surface:** `UsageInfo` drops cached-token detail fields, `OcrRequest` drops its `id`, `ChatChoice.message` becomes nullable (with `finishReason` now non-nullable), and the deleted `workers/whoami` endpoint plus a few workflow fields are removed. See the [Migration Guide](MIGRATION.md) for the full list and upgrade paths.

- **BREAKING** **FEAT**: Connectors, RAG, observability & workflow ops ([#263](https://github.com/davidmigloz/ai_clients_dart/issues/263)). ([00db1583](https://github.com/davidmigloz/ai_clients_dart/commit/00db158326a94d037629308f818f39e55a6a03ac))

## 3.1.1

Migrates deprecated Mistral model identifiers to their current replacements (verified against Mistral's docs). The default `model` on the moderation/classification request classes (`ModerationRequest`, `ChatModerationRequest`, `ClassificationRequest`, `ChatClassificationRequest`) moves from the deprecated `mistral-moderation-latest` to [`mistral-moderation-2603`](https://docs.mistral.ai/models/model-cards/mistral-moderation-26-03) (Mistral Moderation 2) — so requests that omit `model` now target the current model — and the deprecated `mistral-large-2411` doc examples move to the live `mistral-large-latest` alias. No schema changes.

- **FIX**: Migrate deprecated model identifiers ([#252](https://github.com/davidmigloz/ai_clients_dart/issues/252)). ([5f0bf5d9](https://github.com/davidmigloz/ai_clients_dart/commit/5f0bf5d9ee851f02f8178a4380d54d3196d3254e))

## 3.1.0

Adds `promptCacheKey` to `AgentCompletionRequest`, `ChatCompletionRequest`, and `FimCompletionRequest` — tokens served from a cached prefix are billed at 10% of the standard input price. Re-introduces OCR confidence scores (`OcrConfidenceScore`, `OcrPageConfidenceScores`, the `OcrConfidenceScoresGranularity` enum, and the related fields on `OcrRequest`/`OcrPage`/`OcrTable`) following their return to the upstream spec, and adds the previously-missing `metadata` field on `FimCompletionRequest` for parity with the other completion requests. Refreshes the bundled OpenAPI spec to its 2026-05-09 snapshot. All changes are additive.

- **FEAT**: Prompt cache key and OCR confidence scores ([#222](https://github.com/davidmigloz/ai_clients_dart/issues/222)). ([099093e1](https://github.com/davidmigloz/ai_clients_dart/commit/099093e1fa08377cb828cfafac788b97ad0294f3))
- **CHORE**: Fix use_null_aware_elements lint flagged by Dart 3.12 ([#232](https://github.com/davidmigloz/ai_clients_dart/issues/232)). ([31ac5efc](https://github.com/davidmigloz/ai_clients_dart/commit/31ac5efcaf8367e844a3485f80a6c0e6219af7cb))

## 3.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs with the 2026-04-22 Mistral AI spec: 9 endpoints and 20 schemas were removed upstream with no additions. **Breaking:** the entire OCR confidence-score surface has been removed server-side, so `OcrConfidenceScore`, `OcrPageConfidenceScores`, `OcrConfidenceScoresGranularity`, and the related fields on `OcrRequest`, `OcrPage`, and `OcrTable` are gone from the client. The orphan `WorkflowListResponse` model is also deleted along with its retired `GET /v1/workflows` endpoint. This release also adds missing `copyWith` methods on `ObservabilityError` and `ObservabilityErrorDetail`.

- **BREAKING** **FEAT**: Sync with 2026-04-22 spec; drop OCR confidence ([#201](https://github.com/davidmigloz/ai_clients_dart/issues/201)). ([f255b63b](https://github.com/davidmigloz/ai_clients_dart/commit/f255b63b5840f940897b5fc3d888e5a9fec77c22))
- **FIX**: Add missing copyWith to ObservabilityError models ([#202](https://github.com/davidmigloz/ai_clients_dart/issues/202)). ([5d0ecfb5](https://github.com/davidmigloz/ai_clients_dart/commit/5d0ecfb5472b670a515212b1cbf82dd787a50c7d))

## 2.3.0

Adds support for OCR confidence scores with a new `confidenceScoresGranularity` request parameter (`page` or `word`) and per-page/per-word score response types. Also fills pre-existing spec gaps on `OcrPage` (tables, header, footer, hyperlinks) and `OcrRequest` (tableFormat, extractHeader, extractFooter, annotation formats).

- **FEAT**: Update OpenAPI spec with OCR confidence scores ([#188](https://github.com/davidmigloz/ai_clients_dart/issues/188)). ([443d3318](https://github.com/davidmigloz/ai_clients_dart/commit/443d3318f758a9a583f8470e3548ff6f24f94473))
- **FEAT**: Annotate llms.txt with token counts and tighten agent-facing docs ([#181](https://github.com/davidmigloz/ai_clients_dart/issues/181)). ([a1e82aca](https://github.com/davidmigloz/ai_clients_dart/commit/a1e82acad8b713afc5d6d67d6e8d34937ac3f6a8))

## 2.2.0

Adds two new beta API domains — Observability (41 endpoints for campaigns, datasets, judges, and chat completion monitoring) and Workflows (34 endpoints for workflow execution, scheduling, deployments, and tracing). Refreshes the OpenAPI spec with 75 new endpoints and 126 new schemas.

- **FEAT**: Add Observability and Workflows beta APIs ([#179](https://github.com/davidmigloz/ai_clients_dart/issues/179)). ([1895a02b](https://github.com/davidmigloz/ai_clients_dart/commit/1895a02ba756e38d849f6e0e12a2b4aa9d0dd812))

## 2.1.1

Adds an `extra` overflow field to `SpeechRequest` for passing additional properties to the Mistral speech API, and aligns the README layout with other packages.

- **FIX**: Add extra field to SpeechRequest for additionalProperties ([#170](https://github.com/davidmigloz/ai_clients_dart/issues/170)). ([6f2c4d4c](https://github.com/davidmigloz/ai_clients_dart/commit/6f2c4d4c7216430799ea4ac9da294112dcb967d5))
- **DOCS**: Align README TIP position with other packages ([#172](https://github.com/davidmigloz/ai_clients_dart/issues/172)). ([a6562b99](https://github.com/davidmigloz/ai_clients_dart/commit/a6562b994889d1b4f310a78a09d1d3a99955873e))

## 2.1.0

Adds `ToolFileContentPart` and `ToolReferenceContentPart` sealed variants to `ContentPart` for built-in tool output content (code interpreter files, web search references). Also adds `unknown` fallback values to `ReasoningEffort` and `SpeechOutputFormat` enums for forward compatibility.

- **FEAT**: Add tool content parts and enum fallbacks ([#158](https://github.com/davidmigloz/ai_clients_dart/issues/158)). ([248a7051](https://github.com/davidmigloz/ai_clients_dart/commit/248a7051b7b92d1a623c5ef339075dd6893e318b))
- **DOCS**: Overhaul root README and add semver bullet to all packages ([#151](https://github.com/davidmigloz/ai_clients_dart/issues/151)). ([e6af33dd](https://github.com/davidmigloz/ai_clients_dart/commit/e6af33dd9eee225777f9007b2da571da075c19d3))

## 2.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Major update to the latest Mistral AI spec. Renames `ModerationLLMV1Action` to `ModerationLLMAction`, adds Moderation V2 with 11 categories, guardrails on chat requests, `CustomConnectorTool`, 5 new `ContentPart` variants, and `UnknownContentPart` for forward compatibility. Replaces untyped `Object` fields with sealed union types (`MessageContent`, `EmbedInput`) for type safety across all `ChatMessage` variants. Adds [text-to-speech synthesis](https://mistral.ai/news/voxtral-tts) with streaming support, voice management with CRUD operations, `reasoningEffort` parameter, and [llms.txt](llms.txt) ecosystem files.

- **BREAKING** **FEAT**: Update to latest Mistral AI OpenAPI spec ([#130](https://github.com/davidmigloz/ai_clients_dart/issues/130)). ([ac07542b](https://github.com/davidmigloz/ai_clients_dart/commit/ac07542b073875bc111f74577846d6d35484e64a))
- **BREAKING** **REFACTOR**: Replace Object fields with sealed union types ([#119](https://github.com/davidmigloz/ai_clients_dart/issues/119)). ([014cc1dc](https://github.com/davidmigloz/ai_clients_dart/commit/014cc1dcf9cc5a29017caf9e050586d0bbc89e3f))
- **BREAKING** **FEAT**: Add TTS, voice management, and reasoning effort support ([#140](https://github.com/davidmigloz/ai_clients_dart/issues/140)). ([8c99bd48](https://github.com/davidmigloz/ai_clients_dart/commit/8c99bd480b3b96e75c910fcf0d9bc7a936ca66a5))
- **REFACTOR**: Standardize equality helpers location across packages ([#123](https://github.com/davidmigloz/ai_clients_dart/issues/123)). ([34086102](https://github.com/davidmigloz/ai_clients_dart/commit/340861028e0958a50bb142519046f26a8a569b7c))
- **DOCS**: Overhaul READMEs and add llms.txt ecosystem ([#149](https://github.com/davidmigloz/ai_clients_dart/issues/149)). ([98f11483](https://github.com/davidmigloz/ai_clients_dart/commit/98f114832f18f236ee4ab526ba2c34d53ad3d093))
- **TEST**: Add TTS and voice integration tests ([#148](https://github.com/davidmigloz/ai_clients_dart/issues/148)). ([f0ec0879](https://github.com/davidmigloz/ai_clients_dart/commit/f0ec08799fc81a6546b0bbf49df87530faea1f95))
- **CHORE**: Clean up documentation.json configs and lift fineTuningModels exclusion ([#117](https://github.com/davidmigloz/ai_clients_dart/issues/117)). ([fdd03bf2](https://github.com/davidmigloz/ai_clients_dart/commit/fdd03bf2ec41b116fb0cb25eb1bf994a4e1c4100))

## 1.3.0

This release adds inline streaming error detection and updates the API spec to the latest version with new models and capabilities including agent aliases, guardrail configuration, tool call confirmations, and batch request types.

- **FEAT**: Detect inline streaming errors ([#91](https://github.com/davidmigloz/ai_clients_dart/issues/91)). ([9f0eaf37](https://github.com/davidmigloz/ai_clients_dart/commit/9f0eaf37dfa2e1ce7d05c4d0ae1b00af2d8f78f6))
- **FEAT**: Update OpenAPI spec with new models (`AgentAliasResponse`, `BatchRequest`, `GuardrailConfig`, `ToolCallConfirmation`, `ToolConfiguration`), add agent alias CRUD methods, and update existing models with new fields ([#89](https://github.com/davidmigloz/ai_clients_dart/issues/89)). ([4aa455e7](https://github.com/davidmigloz/ai_clients_dart/commit/4aa455e736f0a33352c9984bd44e7a61924f7cc6))
- **DOCS**: Improve READMEs with badges, sponsor section, and vertex_ai deprecation ([#90](https://github.com/davidmigloz/ai_clients_dart/issues/90)). ([5741f2f3](https://github.com/davidmigloz/ai_clients_dart/commit/5741f2f3bcecdc947235aa10e9a7534baef95741))

## 1.2.1

Internal improvements to build tooling and package publishing configuration.

- **REFACTOR**: Migrate API skills to the shared api-toolkit CLI ([#74](https://github.com/davidmigloz/ai_clients_dart/issues/74)). ([923cc83e](https://github.com/davidmigloz/ai_clients_dart/commit/923cc83e9d72be370b2af8580a41970604df0787))
- **CHORE**: Add .pubignore to exclude .agents/ and specs/ from publishing ([#78](https://github.com/davidmigloz/ai_clients_dart/issues/78)). ([0ff199bf](https://github.com/davidmigloz/ai_clients_dart/commit/0ff199bf9c7b4cc090cde73b994cca5ae5d3eaf9))

## 1.2.0

Added `baseUrl` and `defaultHeaders` parameters to `withApiKey` constructors and unified equality helpers across packages.

- **FEAT**: Add baseUrl and defaultHeaders to withApiKey constructors ([#57](https://github.com/davidmigloz/ai_clients_dart/issues/57)). ([f0dd0caa](https://github.com/davidmigloz/ai_clients_dart/commit/f0dd0caac1247e065e4add236d7a6dca38ceea56))
- **REFACTOR**: Unify equality_helpers.dart across packages ([#67](https://github.com/davidmigloz/ai_clients_dart/issues/67)). ([ec2897f8](https://github.com/davidmigloz/ai_clients_dart/commit/ec2897f8e5b5370a78e8b95832fde503cfaa5dd7))

## 1.1.0

Added `withApiKey` convenience constructor and replaced `Object? stop` with a type-safe `StopSequence` sealed class for improved API safety.

- **FEAT**: Add withApiKey convenience constructors ([#56](https://github.com/davidmigloz/ai_clients_dart/issues/56)). ([b06e3df3](https://github.com/davidmigloz/ai_clients_dart/commit/b06e3df31cea2228489525b68b7d0055f678fecc))
- **REFACTOR**: Replace `Object? stop` with `StopSequence` sealed class ([#53](https://github.com/davidmigloz/ai_clients_dart/issues/53)). ([b6313f54](https://github.com/davidmigloz/ai_clients_dart/commit/b6313f541b28625cdabec3b9fbe7d90db37ecf24))
- **CHORE**: Bump googleapis from 15.0.0 to 16.0.0 and Dart SDK to 3.9.0 ([#52](https://github.com/davidmigloz/ai_clients_dart/issues/52)). ([eae130b7](https://github.com/davidmigloz/ai_clients_dart/commit/eae130b785d38074e85d460eefa9210f4acdf215))
- **CI**: Add GitHub Actions test workflow ([#50](https://github.com/davidmigloz/ai_clients_dart/issues/50)). ([6c5f079a](https://github.com/davidmigloz/ai_clients_dart/commit/6c5f079ac94e78cad66071ad9eb8ad51db974695))

## 1.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

**TL;DR**: Complete reimplementation with a new architecture, minimal dependencies, resource-based API, and improved developer experience. Hand-crafted models (no code generation), interceptor-driven architecture, comprehensive error handling, and full Mistral AI API coverage including stable and beta endpoints.

### What's new

- **Resource-based API organization**:
  - `client.chat` — Chat completions (streaming, tool calling, multimodal, JSON mode)
  - `client.embeddings` — Text embeddings for semantic search and clustering
  - `client.models` — Model listing and retrieval
  - `client.fim` — Fill-in-the-Middle code completions (Codestral)
  - `client.files` — File upload and management
  - `client.fineTuning` — Fine-tuning jobs and model management
  - `client.batch` — Asynchronous large-scale batch processing
  - `client.moderations` — Content moderation for safety
  - `client.classifications` — Text classification (spam, topic, sentiment)
  - `client.ocr` — OCR for documents and images
  - `client.audio` — Speech-to-text transcription with streaming
  - `client.agents` — Pre-configured AI assistants (beta)
  - `client.conversations` — Stateful multi-turn conversations (beta)
  - `client.libraries` — Document storage and retrieval for RAG (beta)
- **Architecture**:
  - Interceptor chain (Auth → Logging → Error → Transport with Retry wrapper).
  - **Authentication**: API key or custom via `AuthProvider` interface.
  - **Retry** with exponential backoff + jitter (only for idempotent methods on 429, 5xx, timeouts).
  - **Abortable** requests via `abortTrigger` parameter.
  - **SSE** streaming parser for real-time responses with `[DONE]` marker handling.
  - Central `MistralConfig` (timeouts, retry policy, log level, baseUrl, auth).
- **Hand-crafted models**:
  - No code generation dependencies (no freezed, json_serializable).
  - Minimal runtime dependencies (`http`, `logging` only).
  - Immutable models with `copyWith` using sentinel pattern for nullable fields.
  - Full type safety with sealed exception hierarchy.
  - Sealed classes for polymorphic types (`ChatMessage`, `ContentPart`, `ToolChoice`, `ResponseFormat`, `Tool`, `OcrDocument`).
- **Improved DX**:
  - Named constructors for common patterns (e.g., `ChatMessage.user()`, `ChatMessage.system()`, `Tool.function()`, `Tool.webSearch()`).
  - Explicit streaming methods (`createStream()` vs `create()`).
  - Extension methods for convenient response access (`response.text`, `response.toolCalls`, `response.hasToolCalls`).
  - Rich logging with field redaction for sensitive data.
  - Pagination utilities (`Paginator`) and job polling helpers (`FineTuningJobPoller`, `BatchJobPoller`).
- **Full API coverage**:
  - Chat completions with tool calling, multimodal inputs, and JSON schema validation.
  - Fill-in-the-Middle (FIM) code completions with streaming.
  - Text embeddings with dimension control and quantization options.
  - File management (upload, download, signed URLs).
  - Fine-tuning with hyperparameter control and W&B integration.
  - Batch processing for large-scale async operations.
  - Content moderation and text classification.
  - OCR for PDFs and images with markdown output.
  - Audio transcription with word-level timestamps.
  - Agents with built-in tools (web search, code interpreter, image generation).
  - Stateful conversations with context management.
  - Document libraries for RAG workflows.

See **[MIGRATION.md](MIGRATION.md)** for step-by-step examples and mapping tables.

### Commits

- **BREAKING** **FEAT**: Complete v1.0.0 reimplementation ([#8](https://github.com/davidmigloz/ai_clients_dart/issues/8)). ([e18581e5](https://github.com/davidmigloz/ai_clients_dart/commit/e18581e574e42a97fe7139a8c9cf6c573c51b487))
- **FEAT**: Update README and add classification/moderation examples ([#15](https://github.com/davidmigloz/ai_clients_dart/issues/15)). ([88b2064c](https://github.com/davidmigloz/ai_clients_dart/commit/88b2064c6002ad489ed7536d55a7ec8d659661c7))
- **FIX**: Pre-release documentation and code fixes ([#44](https://github.com/davidmigloz/ai_clients_dart/issues/44)). ([93c78871](https://github.com/davidmigloz/ai_clients_dart/commit/93c78871a9826eb6f7c8146d643d46cbfee5bc9b))
- **REFACTOR**: Align client package architecture across SDK packages ([#37](https://github.com/davidmigloz/ai_clients_dart/issues/37)). ([cf741ee1](https://github.com/davidmigloz/ai_clients_dart/commit/cf741ee12ac45667b86fe166b33dad37d85962b2))
- **REFACTOR**: Align API surface across all SDK packages ([#36](https://github.com/davidmigloz/ai_clients_dart/issues/36)). ([ed969cc7](https://github.com/davidmigloz/ai_clients_dart/commit/ed969cc7ad964da60702f2c97c14851ebe9aa992))
- **DOCS**: Refactors repository URLs to new location. ([76835268](https://github.com/davidmigloz/ai_clients_dart/commit/768352686cdc91529fd7d37a288d69a28cc825f9))

## 0.1.1+1

- **FIX**: Fix streaming tool calls deserialization error ([#913](https://github.com/davidmigloz/langchain_dart/issues/913)) ([#914](https://github.com/davidmigloz/langchain_dart/issues/914)). ([ec4d20bf](https://github.com/davidmigloz/langchain_dart/commit/ec4d20bfd966a6c04ab44d47fd9baa175343a990))

## 0.1.1

- **FEAT**: Align Chat API with latest Mistral spec ([#887](https://github.com/davidmigloz/langchain_dart/issues/887)). ([b5a12301](https://github.com/davidmigloz/langchain_dart/commit/b5a1230184e79df5cef1256527eebd352d1a3f6a))
- **FEAT**: Align embeddings API with latest Mistral spec ([#886](https://github.com/davidmigloz/langchain_dart/issues/886)). ([769edc49](https://github.com/davidmigloz/langchain_dart/commit/769edc4937ac611b9c8d4b65421e403012f565a1))

## 0.1.0+1

- **REFACTOR**: Fix pub format warnings ([#809](https://github.com/davidmigloz/langchain_dart/issues/809)). ([640cdefb](https://github.com/davidmigloz/langchain_dart/commit/640cdefbede9c0a0182fb6bb4005a20aa6f35635))

## 0.1.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **FIX**: Add missing usage field to ChatCompletionStreamResponse in mistralai_dart ([#795](https://github.com/davidmigloz/langchain_dart/issues/795)). ([4da75561](https://github.com/davidmigloz/langchain_dart/commit/4da75561b173313479f50441bf318bd4b948032d))
- **FIX**: Handle optional space after colon in SSE parser in mistralai_dart ([#791](https://github.com/davidmigloz/langchain_dart/issues/791)). ([cefb1d2f](https://github.com/davidmigloz/langchain_dart/commit/cefb1d2f124ba64da60e3f33ec16672542cae28c))
- **FEAT**: Upgrade to http v1.5.0 ([#785](https://github.com/davidmigloz/langchain_dart/issues/785)). ([f7c87790](https://github.com/davidmigloz/langchain_dart/commit/f7c8779011015b5a4a7f3a07dca32bde1bb2ea88))
- **BREAKING** **BUILD**: Require Dart >=3.8.0 ([#792](https://github.com/davidmigloz/langchain_dart/issues/792)). ([b887f5c6](https://github.com/davidmigloz/langchain_dart/commit/b887f5c62e307b3a510c5049e3d1fbe7b7b4f4c9))

## 0.0.6

- **FEAT**: Migrate to Freezed v3 ([#773](https://github.com/davidmigloz/langchain_dart/issues/773)). ([f87c8c03](https://github.com/davidmigloz/langchain_dart/commit/f87c8c03711ef382d2c9de19d378bee92e7631c1))

## 0.0.5

- **BUILD**: Update dependencies ([#751](https://github.com/davidmigloz/langchain_dart/issues/751)). ([250a3c6](https://github.com/davidmigloz/langchain_dart/commit/250a3c6a6c1815703a61a142ba839c0392a31015))

## 0.0.4

- **FEAT**: Update dependencies (requires Dart 3.6.0) ([#709](https://github.com/davidmigloz/langchain_dart/issues/709)). ([9e3467f7](https://github.com/davidmigloz/langchain_dart/commit/9e3467f7caabe051a43c0eb3c1110bc4a9b77b81))
- **REFACTOR**: Remove fetch_client dependency in favor of http v1.3.0 ([#659](https://github.com/davidmigloz/langchain_dart/issues/659)). ([0e0a685c](https://github.com/davidmigloz/langchain_dart/commit/0e0a685c376895425dbddb0f9b83758c700bb0c7))
- **FIX**: Fix linter issues ([#656](https://github.com/davidmigloz/langchain_dart/issues/656)). ([88a79c65](https://github.com/davidmigloz/langchain_dart/commit/88a79c65aad23bcf5859e58a7375a4b686cf02ef))

## 0.0.3+4

- **REFACTOR**: Add new lint rules and fix issues ([#621](https://github.com/davidmigloz/langchain_dart/issues/621)). ([60b10e00](https://github.com/davidmigloz/langchain_dart/commit/60b10e008acf55ebab90789ad08d2449a44b69d8))
- **REFACTOR**: Upgrade api clients generator version ([#610](https://github.com/davidmigloz/langchain_dart/issues/610)). ([0c8750e8](https://github.com/davidmigloz/langchain_dart/commit/0c8750e85b34764f99b6e34cc531776ffe8fba7c))

## 0.0.3+3

- **REFACTOR**: Migrate conditional imports to js_interop ([#453](https://github.com/davidmigloz/langchain_dart/issues/453)). ([a6a78cfe](https://github.com/davidmigloz/langchain_dart/commit/a6a78cfe05fb8ce68e683e1ad4395ca86197a6c5))

## 0.0.3+2

- **FIX**: Fix deserialization of sealed classes ([#435](https://github.com/davidmigloz/langchain_dart/issues/435)). ([7b9cf223](https://github.com/davidmigloz/langchain_dart/commit/7b9cf223e42eae8496f864ad7ef2f8d0dca45678))

## 0.0.3+1

- **FIX**: Have the == implementation use Object instead of dynamic ([#334](https://github.com/davidmigloz/langchain_dart/issues/334)). ([89f7b0b9](https://github.com/davidmigloz/langchain_dart/commit/89f7b0b94144c216de19ec7244c48f3c34c2c635))

## 0.0.3

- **FEAT**: Update meta and test dependencies ([#331](https://github.com/davidmigloz/langchain_dart/issues/331)). ([912370ee](https://github.com/davidmigloz/langchain_dart/commit/912370ee0ba667ee9153303395a457e6caf5c72d))
- **DOCS**: Update pubspecs. ([d23ed89a](https://github.com/davidmigloz/langchain_dart/commit/d23ed89adf95a34a78024e2f621dc0af07292f44))

## 0.0.2+3

- **DOCS**: Update CHANGELOG.md. ([d0d46534](https://github.com/davidmigloz/langchain_dart/commit/d0d46534565d6f52d819d62329e8917e00bc7030))

## 0.0.2+2

- **REFACTOR**: Update safe_mode and max temperature in Mistral chat ([#300](https://github.com/davidmigloz/langchain_dart/issues/300)). ([1a4ccd1e](https://github.com/davidmigloz/langchain_dart/commit/1a4ccd1e7d1907e340ce609cc6ba8d0543ee3421))

## 0.0.2+1

- **REFACTOR**: Make all LLM options fields nullable and add copyWith ([#284](https://github.com/davidmigloz/langchain_dart/issues/284)). ([57eceb9b](https://github.com/davidmigloz/langchain_dart/commit/57eceb9b47da42cf19f64ddd88bfbd2c9676fd5e))

## 0.0.2

 - Update a dependency to the latest release.

## 0.0.1+1

- **FIX**: Fetch web requests with big payloads dropping connection ([#273](https://github.com/davidmigloz/langchain_dart/issues/273)). ([425889dc](https://github.com/davidmigloz/langchain_dart/commit/425889dc24a74790a7072c75f0bdb0d19ab40cf6))

## 0.0.1

- **FEAT**: Implement Dart client for Mistral AI API ([#261](https://github.com/davidmigloz/langchain_dart/issues/261)). ([f4954c59](https://github.com/davidmigloz/langchain_dart/commit/f4954c59f17c6427d554db7b380073302fb08175))

## 0.0.1-dev.1

- Bootstrap project.
