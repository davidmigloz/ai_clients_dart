## 0.8.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Use `statusValue` to read the exact status a provider returned. Stream events can now carry input parts and plain text, so check the part type before reading it as output. If a provider hides a schema, supply it before you reuse the response format.

- **BREAKING** **FEAT**: Check for hidden schemas and validate metadata before replay ([#926](https://github.com/davidmigloz/ai_clients_dart/issues/926)). ([f14ed01e](https://github.com/davidmigloz/ai_clients_dart/commit/f14ed01e81fc95fb636d1f17a9cb57a1acf35292))
- **BREAKING** **FEAT**: Preserve provider status strings and validate allowed tool lists ([#923](https://github.com/davidmigloz/ai_clients_dart/issues/923)). ([b52b9dce](https://github.com/davidmigloz/ai_clients_dart/commit/b52b9dce02a5ce24d6b4090dce166370cd534475))
- **BREAKING** **FIX**: Decode text and input parts in content events and reasoning summaries ([#919](https://github.com/davidmigloz/ai_clients_dart/issues/919)). ([ae5f166f](https://github.com/davidmigloz/ai_clients_dart/commit/ae5f166f0db94634f344ab8c69d0cc472649a8d0))
- **FIX**: Preserve reasoning summary event types when copying or serializing events ([#913](https://github.com/davidmigloz/ai_clients_dart/issues/913)). ([d94d5cbe](https://github.com/davidmigloz/ai_clients_dart/commit/d94d5cbef733fe537b7acc8dfb93984b31b09e59))
- **FIX**: Enforce request and streaming timeouts ([#846](https://github.com/davidmigloz/ai_clients_dart/issues/846)). ([c4d014ce](https://github.com/davidmigloz/ai_clients_dart/commit/c4d014ceab29b10b556627cc8b8b3d00e1ba5775))

## 0.7.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Round-trips nullable provider errors without losing whether `type`, `code` and `param` were omitted or explicitly null; callers must handle the now-nullable `ErrorPayload.type`. Streaming abort signals and listener cancellation now interrupt pending authentication, response headers and stalled response bodies without closing shared HTTP clients.

- **BREAKING** **FEAT**: Preserve nullable provider errors and omitted fields ([#440](https://github.com/davidmigloz/ai_clients_dart/issues/440)). ([5061f42c](https://github.com/davidmigloz/ai_clients_dart/commit/5061f42cce2495e10bced8ac56090b506c59e513))
- **FIX**: Cancel stalled response streams ([#433](https://github.com/davidmigloz/ai_clients_dart/issues/433)). ([d754d662](https://github.com/davidmigloz/ai_clients_dart/commit/d754d662f38a34b0f8bdd54286e3c4218bd077c2))

## 0.6.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Corrects `OutputTextAnnotationAddedEvent.annotation` to `Annotation?`, matching the required nullable wire member. Guard annotation dereferences; explicit null is emitted, a missing/malformed member fails contextually, and `copyWith(annotation: null)` clears the value while retaining the key. Existing provider defaults for omitted sequence/index fields remain compatible; the HTTP transport and other API entry points are unchanged.

- **BREAKING** **FEAT**: Correct streaming annotation nullability ([#353](https://github.com/davidmigloz/ai_clients_dart/issues/353)). ([b1c7b023](https://github.com/davidmigloz/ai_clients_dart/commit/b1c7b0238921b25be1f3592f5f4b1cd9cc2479d6))

## 0.5.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Requires Dart 3.12 or later; upgrade your Dart SDK or the Dart SDK bundled with Flutter before updating this package.

- **BREAKING** **CHORE**: Require Dart >=3.12.0 and align compatible development tooling ([#309](https://github.com/davidmigloz/ai_clients_dart/issues/309)). ([804bf19b](https://github.com/davidmigloz/ai_clients_dart/commit/804bf19b499665aebfd40344def09a74a07a814b))

## 0.4.3

Fixes `buildUrl` producing a double slash (`/v1//responses`) when `OpenResponsesConfig.baseUrl` (or `OPENAI_BASE_URL`) has a trailing slash — especially likely here since the default base URL carries a `/v1` sub-path and alternate backends (Ollama, vLLM, proxies) are common. Also preserves query parameters carried by the base URL (including repeated keys), which were previously dropped or mangled into the path.

- **FIX**: Avoid double slash and preserve base URL query params in buildUrl ([#274](https://github.com/davidmigloz/ai_clients_dart/issues/274)). ([b0517469](https://github.com/davidmigloz/ai_clients_dart/commit/b0517469931c39b980b53315bac9f943a7fdd880))

## 0.4.2

Adds a canonically-named quick-start example (`example/open_responses_example.dart`) so pub.dev's analyzer recognizes the package's examples, and documents the `StreamingEventAccumulator` default constructor — together restoring the package's full documentation score on pub.dev. No API or behavior changes.

- **DOCS**: Add quick-start example to restore pub.dev points ([#249](https://github.com/davidmigloz/ai_clients_dart/issues/249)). ([141f20cc](https://github.com/davidmigloz/ai_clients_dart/commit/141f20ccd0aec60e3084fe7ca420d14d3c2fee2d))

## 0.4.1

Fixes a crash when streaming from [llama.cpp](https://github.com/ggml-org/llama.cpp/pull/18486) and other minimal OpenAI-compatible servers that omit the positional index fields the spec marks as required (`output_index`, `content_index`, `annotation_index`, `summary_index`): `StreamingEvent.fromJson` no longer throws `type 'Null' is not a subtype of type 'int'` and instead defaults these fields to `0`, matching the existing `sequence_number` handling. Behavior is unchanged for spec-compliant servers, and `llama.cpp` is now listed in the README's supported-providers table.

- **FIX**: Tolerate streaming events missing index fields ([#243](https://github.com/davidmigloz/ai_clients_dart/issues/243)). ([5d296e87](https://github.com/davidmigloz/ai_clients_dart/commit/5d296e87859f3df7f200ae3b91f90a17a8fbf0ce))

## 0.4.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Tracks [OpenResponses spec v2.3.0](https://www.openresponses.org/) ([openresponses#68](https://github.com/openresponses/openresponses/pull/68)) by adding response compaction, the assistant message phase, and broader output-item coverage. Adds `POST /responses/compact` via `ResponsesResource.compact()` along with new `CompactResource`, `CompactResponseRequest`, `CompactionItem` (input variant), and `CompactionOutputItem` (output variant) models. Adds `MessagePhase` (`commentary`/`final_answer`) with a new optional `phase` field on `AssistantMessageItem` and `MessageOutputItem` — required for follow-up requests on `gpt-5.3-codex` and similar models. Also adds `FunctionCallOutputResponseItem` so `OutputItem` covers all members of the spec's `ItemField` union, and supports `input_*` content parts in `MessageOutputItem.content` so echoed-back user messages in stored or compacted history parse correctly. **Breaking:** `MessageOutputItem.content` is retyped from `List<OutputContent>` to `List<MessageContentPart>` — type guards on leaf classes still narrow correctly, but callers that declare the intermediate list type must migrate.

- **BREAKING** **FEAT**: Add response compaction and assistant phase ([#214](https://github.com/davidmigloz/ai_clients_dart/issues/214)). ([af4bd2fe](https://github.com/davidmigloz/ai_clients_dart/commit/af4bd2fe1d177ce8705297e8be4fd6201c146435))

## 0.3.2

Adds support for [WebSocket mode](https://developers.openai.com/api/docs/guides/websocket-mode) in the Responses API via new `WebSocketResponseCreateEvent` and `WebSocketErrorEvent` types. The request wrapper composes an existing `CreateResponseRequest` with the required `response.create` discriminator and automatically strips the three HTTP-only fields (`background`, `stream`, `stream_options`) that must not be sent over WebSocket. Promotes the bundled OpenResponses spec to v2.3.0 ([openresponses#71](https://github.com/openresponses/openresponses/pull/71)).

- **FEAT**: Add WebSocket mode support ([#199](https://github.com/davidmigloz/ai_clients_dart/issues/199)). ([cb10f1d0](https://github.com/davidmigloz/ai_clients_dart/commit/cb10f1d0ad4a25d5b32e3139f80f171f58010e80))

## 0.3.1

Annotates `llms.txt` with per-link token counts and per-package totals so coding agents can budget context before fetching documentation, examples, or changelogs — inspired by Addy Osmani's [Agentic Engine Optimization](https://addyosmani.com/blog/agentic-engine-optimization/) article.

- **FEAT**: Annotate llms.txt with token counts and tighten agent-facing docs ([#181](https://github.com/davidmigloz/ai_clients_dart/issues/181)). ([a1e82aca](https://github.com/davidmigloz/ai_clients_dart/commit/a1e82acad8b713afc5d6d67d6e8d34937ac3f6a8))

## 0.3.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

The `InputFileContent.data()` factory now requires a `mediaType` parameter and constructs proper data URL format instead of passing raw base64 (which was rejected by the API). Also adds the missing `ReasoningItemParam` manifest entry and `copyWith` method to `ReasoningInputItem`.

- **BREAKING** **FEAT**: Require `mediaType` in `InputFileContent.data()` for data URL construction ([#152](https://github.com/davidmigloz/ai_clients_dart/issues/152)). ([821eea60](https://github.com/davidmigloz/ai_clients_dart/commit/821eea60a630daf17c14df3cf4c04ade8fe296b9))
- **FIX**: Add missing ReasoningItemParam manifest entry and copyWith ([#160](https://github.com/davidmigloz/ai_clients_dart/issues/160)). ([0752275b](https://github.com/davidmigloz/ai_clients_dart/commit/0752275b852ee2cb9efb345bf390f20bb1c4b1ad))
- **DOCS**: Overhaul root README and add semver bullet to all packages ([#151](https://github.com/davidmigloz/ai_clients_dart/issues/151)). ([e6af33dd](https://github.com/davidmigloz/ai_clients_dart/commit/e6af33dd9eee225777f9007b2da571da075c19d3))

## 0.2.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Replaces the `ServiceTier` enum with an extensible class to preserve provider-specific tier values on round-trip serialization, aligning with the [provider-agnostic OpenResponses specification](https://github.com/openresponses/openresponses/issues/51). Also standardizes equality helper locations, overhauls README documentation with [llms.txt](llms.txt) ecosystem files, and aligns compliance tests with the official OpenResponses CLI test runner.

- **BREAKING** **FEAT**: Improve spec compliance for ServiceTier and ResponseError ([#133](https://github.com/davidmigloz/ai_clients_dart/issues/133)). ([487231d2](https://github.com/davidmigloz/ai_clients_dart/commit/487231d27677866f077ce7324d7003e8494e7261))
- **REFACTOR**: Standardize equality helpers location across packages ([#123](https://github.com/davidmigloz/ai_clients_dart/issues/123)). ([34086102](https://github.com/davidmigloz/ai_clients_dart/commit/340861028e0958a50bb142519046f26a8a569b7c))
- **DOCS**: Overhaul READMEs and add llms.txt ecosystem ([#149](https://github.com/davidmigloz/ai_clients_dart/issues/149)). ([98f11483](https://github.com/davidmigloz/ai_clients_dart/commit/98f114832f18f236ee4ab526ba2c34d53ad3d093))
- **TEST**: Align compliance tests with official CLI test runner ([#134](https://github.com/davidmigloz/ai_clients_dart/issues/134)). ([f7919790](https://github.com/davidmigloz/ai_clients_dart/commit/f79197903518800357d096d8fe3fd7e13ff53037))

## 0.1.5

Added `StreamingEventAccumulator` for assembling streamed response events into a complete response, convenience factories on `Item` for creating common message types (`userMessage`, `assistantMessage`, `functionCall`, etc.), and type-safe `ResponseInput` for building request input with compile-time safety. Also added `copyWith` methods to streaming events and several model classes.

- **FEAT**: Add streaming accumulator, convenience factories, and type-safe input ([#109](https://github.com/davidmigloz/ai_clients_dart/issues/109)). ([61ffa87c](https://github.com/davidmigloz/ai_clients_dart/commit/61ffa87cfda05bd884d41c230f6f9e276cc053dd))

## 0.1.4

This release adds inline streaming error detection for improved reliability when handling streamed responses.

- **FEAT**: Detect inline streaming errors ([#91](https://github.com/davidmigloz/ai_clients_dart/issues/91)). ([9f0eaf37](https://github.com/davidmigloz/ai_clients_dart/commit/9f0eaf37dfa2e1ce7d05c4d0ae1b00af2d8f78f6))
- **DOCS**: Improve READMEs with badges, sponsor section, and vertex_ai deprecation ([#90](https://github.com/davidmigloz/ai_clients_dart/issues/90)). ([5741f2f3](https://github.com/davidmigloz/ai_clients_dart/commit/5741f2f3bcecdc947235aa10e9a7534baef95741))

## 0.1.3

Internal improvements to build tooling and package publishing configuration.

- **REFACTOR**: Migrate API skills to the shared api-toolkit CLI ([#74](https://github.com/davidmigloz/ai_clients_dart/issues/74)). ([923cc83e](https://github.com/davidmigloz/ai_clients_dart/commit/923cc83e9d72be370b2af8580a41970604df0787))
- **CHORE**: Add .pubignore to exclude .agents/ and specs/ from publishing ([#78](https://github.com/davidmigloz/ai_clients_dart/issues/78)). ([0ff199bf](https://github.com/davidmigloz/ai_clients_dart/commit/0ff199bf9c7b4cc090cde73b994cca5ae5d3eaf9))

## 0.1.2

Added `baseUrl` and `defaultHeaders` parameters to `withApiKey` constructors and unified equality helpers across packages.

- **FEAT**: Add baseUrl and defaultHeaders to withApiKey constructors ([#57](https://github.com/davidmigloz/ai_clients_dart/issues/57)). ([f0dd0caa](https://github.com/davidmigloz/ai_clients_dart/commit/f0dd0caac1247e065e4add236d7a6dca38ceea56))
- **REFACTOR**: Unify equality_helpers.dart across packages ([#67](https://github.com/davidmigloz/ai_clients_dart/issues/67)). ([ec2897f8](https://github.com/davidmigloz/ai_clients_dart/commit/ec2897f8e5b5370a78e8b95832fde503cfaa5dd7))

## 0.1.1

Added `withApiKey` convenience constructor for simplified client initialization.

- **FEAT**: Add withApiKey convenience constructors ([#56](https://github.com/davidmigloz/ai_clients_dart/issues/56)). ([b06e3df3](https://github.com/davidmigloz/ai_clients_dart/commit/b06e3df31cea2228489525b68b7d0055f678fecc))
- **CHORE**: Bump googleapis from 15.0.0 to 16.0.0 and Dart SDK to 3.9.0 ([#52](https://github.com/davidmigloz/ai_clients_dart/issues/52)). ([eae130b7](https://github.com/davidmigloz/ai_clients_dart/commit/eae130b785d38074e85d460eefa9210f4acdf215))

## 0.1.0

Initial release of the OpenResponses Dart client.

### Features

- **Core Client**: `OpenResponsesClient` with configurable base URL and authentication
- **Response Creation**: `responses.create()` for non-streaming requests
- **Streaming**: `responses.createStream()` and `responses.stream()` with builder pattern
- **Multi-provider Support**: Works with OpenAI, Ollama, Hugging Face, OpenRouter, and LM Studio

### Request Features

- String or message item list input
- System instructions via `instructions` parameter
- Multi-turn conversations with `previousResponseId`
- Temperature and max output tokens control
- Service tier selection

### Tools

- `FunctionTool`: Define custom functions with JSON Schema parameters
- `McpTool`: Remote Model Context Protocol server tools
- Tool choice configuration (auto, required, specific function)

### Structured Output

- `TextConfig` with format options
- `JsonSchemaFormat` for structured JSON responses with strict mode
- `TextResponseFormat` and `JsonObjectFormat`

### Reasoning Models

- `ReasoningConfig` with effort levels (low, medium, high)
- Reasoning summary modes (concise, detailed, auto)
- Access to reasoning items via `response.reasoningItems`

### Streaming Events

- Full SSE event parsing with 25+ event types
- Response lifecycle events (created, queued, in_progress, completed, failed)
- Output item and content part events
- Text delta and done events
- Function call argument streaming
- Reasoning delta and summary events
- Error events

### Content Types

- `InputTextContent`: Text input
- `InputImageContent`: Image URLs with detail level
- `InputFileContent`: File references
- `OutputTextContent`: Text output with annotations
- `RefusalContent`: Model refusal messages

### Message Items

- `MessageItem` with role (user, assistant, system, developer)
- Convenience factories: `userText()`, `systemText()`, `assistantText()`
- `FunctionCallItem` and `FunctionCallOutputItem`
- `ItemReference` for referencing previous items

### DX Extensions

- `response.outputText`: Concatenated text from output
- `response.functionCalls`: All function call items
- `response.reasoningItems`: All reasoning items
- `response.hasToolCalls`, `response.isCompleted`, `response.isFailed`
- `event.textDelta`, `event.isFinal`
- `stream.text`, `stream.finalResponse`

### Error Handling

- `OpenResponsesException` sealed class hierarchy
- `ApiException` with error code and details
- `AuthenticationException` for auth failures
- `RateLimitException` with retry-after duration
- `ValidationException` for invalid requests
- `TimeoutException` and `AbortedException`

### Authentication

- `BearerTokenProvider` for API key authentication
- `NoAuthProvider` for local providers (Ollama, LM Studio)
- Extensible `AuthProvider` interface

### Configuration

- `OpenResponsesConfig` with base URL, auth, headers, timeout
- `RetryPolicy` with exponential backoff and jitter
- Custom HTTP client support

### Commits

- **FEAT**: Initial implementation of OpenResponses Dart client ([#10](https://github.com/davidmigloz/ai_clients_dart/issues/10)). ([4fac8fa6](https://github.com/davidmigloz/ai_clients_dart/commit/4fac8fa684be13fea30c96a9481c415c3a1a5f66))
- **FEAT**: Comprehensive model improvements with new features ([#16](https://github.com/davidmigloz/ai_clients_dart/issues/16)). ([6b6450a7](https://github.com/davidmigloz/ai_clients_dart/commit/6b6450a7a23987dd7ba67aacef16ad8f67d6898d))
- **FEAT**: Add SummaryTextContent for reasoning models ([#23](https://github.com/davidmigloz/ai_clients_dart/issues/23)). ([93ce0a00](https://github.com/davidmigloz/ai_clients_dart/commit/93ce0a008c8c8d065c7c4ba475d55d96756e5e54))
- **FEAT**: Add ReasoningInputItem, UnknownEvent, and provider aliases ([#28](https://github.com/davidmigloz/ai_clients_dart/issues/28)). ([e1fa0afe](https://github.com/davidmigloz/ai_clients_dart/commit/e1fa0afe20fc8c45a5ded1c360a1507a7fa0fa2c))
- **REFACTOR**: Align client package architecture across SDK packages ([#37](https://github.com/davidmigloz/ai_clients_dart/issues/37)). ([cf741ee1](https://github.com/davidmigloz/ai_clients_dart/commit/cf741ee12ac45667b86fe166b33dad37d85962b2))
- **REFACTOR**: Align API surface across all SDK packages ([#36](https://github.com/davidmigloz/ai_clients_dart/issues/36)). ([ed969cc7](https://github.com/davidmigloz/ai_clients_dart/commit/ed969cc7ad964da60702f2c97c14851ebe9aa992))
