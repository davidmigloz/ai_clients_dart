## 15.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

This release includes [5 coding agent skills](skills/) for setup, error handling, Gemini generation, Live voice sessions and retrieval. Run `dart run skills@ get` from your project root to install them.

Use `client.interactions.live` for [Live Interactions](https://aistudio.google.com/docs/live-api/live-interactions) and [Duplex](https://aistudio.google.com/docs/live-api/duplex) over WebSocket or WebRTC. You can request PNG images and update the context of an active Live session. Add cases for PNG, system input steps and image annotations to exhaustive switches.

- **BREAKING** **FEAT**: Request PNG images and update context during Live sessions ([#884](https://github.com/davidmigloz/ai_clients_dart/issues/884)) ([#796](https://github.com/davidmigloz/ai_clients_dart/issues/796)). ([fde8c483](https://github.com/davidmigloz/ai_clients_dart/commit/fde8c4837ed40a57af1a071843bf680d3d8263f2))
- **BREAKING** **FEAT**: Support Live Interactions and Duplex ([#791](https://github.com/davidmigloz/ai_clients_dart/issues/791)) ([#760](https://github.com/davidmigloz/ai_clients_dart/issues/760)) ([#728](https://github.com/davidmigloz/ai_clients_dart/issues/728)). ([2207cb77](https://github.com/davidmigloz/ai_clients_dart/commit/2207cb77655535d7b20a6b490842a36efee8d8fd))
- **BREAKING** **FEAT**: Support system steps and image annotations ([#786](https://github.com/davidmigloz/ai_clients_dart/issues/786)) ([#759](https://github.com/davidmigloz/ai_clients_dart/issues/759)). ([ad577da5](https://github.com/davidmigloz/ai_clients_dart/commit/ad577da535df31272a5b5237ede4dfb74b6a2c11))
- **BREAKING** **FEAT**: Control cache writes, identify image masks and count tokens on Vertex AI ([#781](https://github.com/davidmigloz/ai_clients_dart/issues/781)) ([#757](https://github.com/davidmigloz/ai_clients_dart/issues/757)). ([6a363bf3](https://github.com/davidmigloz/ai_clients_dart/commit/6a363bf34d0c57d1fab9935961592c5920a1976e))
- **FEAT**: Ship agent skills with the package ([#840](https://github.com/davidmigloz/ai_clients_dart/issues/840)). ([4078916e](https://github.com/davidmigloz/ai_clients_dart/commit/4078916ebc0f0671a14b30740a8af0689487e7af))
- **FEAT**: Manage templates and update agents ([#778](https://github.com/davidmigloz/ai_clients_dart/issues/778)) ([#758](https://github.com/davidmigloz/ai_clients_dart/issues/758)). ([d6da0424](https://github.com/davidmigloz/ai_clients_dart/commit/d6da042465244d2869c1948818db2dbda06b9e5e))
- **FIX**: Enforce request and streaming timeouts ([#848](https://github.com/davidmigloz/ai_clients_dart/issues/848)). ([789f1d53](https://github.com/davidmigloz/ai_clients_dart/commit/789f1d533359fae7e6208c848d46e02ee842c5e5))
- **FIX**: Use the configured API version when polling operations ([#798](https://github.com/davidmigloz/ai_clients_dart/issues/798)) ([#761](https://github.com/davidmigloz/ai_clients_dart/issues/761)) ([#726](https://github.com/davidmigloz/ai_clients_dart/issues/726)) ([#727](https://github.com/davidmigloz/ai_clients_dart/issues/727)). ([d5739245](https://github.com/davidmigloz/ai_clients_dart/commit/d57392450ed3a037c80f2d33e6a42528fc06c998))
- **TEST**: Check the bundled agent skills and examples offline ([#841](https://github.com/davidmigloz/ai_clients_dart/issues/841)). ([996576f1](https://github.com/davidmigloz/ai_clients_dart/commit/996576f16af6cda37d0d89ea1b3aa7c53f386280))

## 14.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md#migrating-from-v13x-to-v1400) for upgrade instructions.

Set `interactionsApiVersion` to use [Gemini Developer Interactions v1](https://aistudio.google.com/api-reference/interactions-api?api-version=v1) without changing the client-wide API version. This release adds the [Deferred tier](https://docs.cloud.google.com/gemini-enterprise-agent-platform/models/deferred-tier) for Vertex AI Interactions, [Genie 4](https://aistudio.google.com/docs/genie) sessions over WebSocket and WebRTC, and live [Lyria music](https://aistudio.google.com/docs/realtime-music-generation). Before upgrading, update exhaustive switches, handle nullable file timestamps, and check any custom gateways that match specific routes or request fields.

- **BREAKING** **FEAT**: Stream video from prebuilt Vertex Live avatars ([#687](https://github.com/davidmigloz/ai_clients_dart/issues/687)). ([0b60f71e](https://github.com/davidmigloz/ai_clients_dart/commit/0b60f71e86120f7f199456bbfc7267cde116df20))
- **BREAKING** **FEAT**: Expose Interactions diagnostics and structured code output ([#684](https://github.com/davidmigloz/ai_clients_dart/issues/684)). ([979c739e](https://github.com/davidmigloz/ai_clients_dart/commit/979c739e0981ce0f105f131c74b4c5f97ce1e6ba))
- **BREAKING** **FEAT**: Send Live context updates and media options ([#681](https://github.com/davidmigloz/ai_clients_dart/issues/681)). ([325ec42d](https://github.com/davidmigloz/ai_clients_dart/commit/325ec42dd93bafa9c76f087ef76ed581a88baf81))
- **BREAKING** **FEAT**: Expand Live setup and generation settings ([#675](https://github.com/davidmigloz/ai_clients_dart/issues/675)). ([0212b313](https://github.com/davidmigloz/ai_clients_dart/commit/0212b3130ceef3889a607f5ec7bcd6ac4737bf7e))
- **BREAKING** **FEAT**: Type Interactions speech annotations and processing events ([#676](https://github.com/davidmigloz/ai_clients_dart/issues/676)). ([50092c80](https://github.com/davidmigloz/ai_clients_dart/commit/50092c80c92728a283170d64a39b7cf54b5dc318))
- **BREAKING** **FEAT**: Expose speech instructions and audio transcripts ([#670](https://github.com/davidmigloz/ai_clients_dart/issues/670)). ([0d76f86b](https://github.com/davidmigloz/ai_clients_dart/commit/0d76f86ba5bdd4e9f1e5d6649053431cf55715ed))
- **BREAKING** **FEAT**: Align managed agents, triggers, and webhooks ([#672](https://github.com/davidmigloz/ai_clients_dart/issues/672)). ([7d0d47b9](https://github.com/davidmigloz/ai_clients_dart/commit/7d0d47b9cfb413fd762c1b75f9cb79d81d6e370e))
- **BREAKING** **FEAT**: Register Cloud Storage files with Gemini ([#660](https://github.com/davidmigloz/ai_clients_dart/issues/660)). ([4b4634a0](https://github.com/davidmigloz/ai_clients_dart/commit/4b4634a002eabab23556ab3bc36cc6f1f76f2670))
- **BREAKING** **FEAT**: Add generation labels and SMART transcription ([#663](https://github.com/davidmigloz/ai_clients_dart/issues/663)). ([01f96fb6](https://github.com/davidmigloz/ai_clients_dart/commit/01f96fb670ad9457863bb8f75a30c078765d0544))
- **BREAKING** **FEAT**: Slice Interactions media and tool results ([#661](https://github.com/davidmigloz/ai_clients_dart/issues/661)). ([8c967522](https://github.com/davidmigloz/ai_clients_dart/commit/8c967522d74b76c733598515fe1d9e1171881a4e))
- **BREAKING** **FEAT**: Add Genie 4 WebSocket sessions ([#659](https://github.com/davidmigloz/ai_clients_dart/issues/659)). ([c0f5ba90](https://github.com/davidmigloz/ai_clients_dart/commit/c0f5ba90835c2d71f3afcbd78b434e10ecf40319))
- **BREAKING** **FEAT**: Slice GenerateContent media and tool results ([#654](https://github.com/davidmigloz/ai_clients_dart/issues/654)). ([5d88a988](https://github.com/davidmigloz/ai_clients_dart/commit/5d88a988ebb9b4039cbb8c2e4019c92e43d4d593))
- **BREAKING** **FEAT**: Add Interactions tool retrieval ([#657](https://github.com/davidmigloz/ai_clients_dart/issues/657)). ([16b74c89](https://github.com/davidmigloz/ai_clients_dart/commit/16b74c8929c9228bc0732d15d6d6dbd6eac83746))
- **BREAKING** **FEAT**: Add Live speech transcription controls ([#658](https://github.com/davidmigloz/ai_clients_dart/issues/658)). ([27299ac5](https://github.com/davidmigloz/ai_clients_dart/commit/27299ac5c80ff9e6d677cc39d754cbfeda554a16))
- **BREAKING** **FEAT**: Add Vertex Interactions and Deferred tier ([#656](https://github.com/davidmigloz/ai_clients_dart/issues/656)). ([78a44289](https://github.com/davidmigloz/ai_clients_dart/commit/78a4428985ea6e056d66812edc8ace3223efa0d0))
- **BREAKING** **FEAT**: Add automatic Interactions continuation ([#652](https://github.com/davidmigloz/ai_clients_dart/issues/652)). ([6f4306a5](https://github.com/davidmigloz/ai_clients_dart/commit/6f4306a5b7c4977b0bcdb6b520a71bcd03255bcf))
- **BREAKING** **FEAT**: Support Interactions continuation checkpoints ([#651](https://github.com/davidmigloz/ai_clients_dart/issues/651)). ([0638c80c](https://github.com/davidmigloz/ai_clients_dart/commit/0638c80c250d5aaa32fd42975d06c9fe4007460e))
- **BREAKING** **FEAT**: Add GenerateContent long decode and XHIGH ([#650](https://github.com/davidmigloz/ai_clients_dart/issues/650)). ([14cb8158](https://github.com/davidmigloz/ai_clients_dart/commit/14cb815803d495ce04a6d3e44731bd97874b3ad3))
- **BREAKING** **FIX**: Send canonical Live activity detection values ([#665](https://github.com/davidmigloz/ai_clients_dart/issues/665)). ([965296aa](https://github.com/davidmigloz/ai_clients_dart/commit/965296aabb611df6a27421b9e271af9b33a63448))
- **BREAKING** **FIX**: Route constrained and Vertex Live sessions ([#653](https://github.com/davidmigloz/ai_clients_dart/issues/653)). ([7bb04f84](https://github.com/davidmigloz/ai_clients_dart/commit/7bb04f847d50b5c31251da1050c8f48e75384c42))
- **FEAT**: Download Gemini-generated media without forwarding API credentials to signed URLs ([#688](https://github.com/davidmigloz/ai_clients_dart/issues/688)). ([33c19d59](https://github.com/davidmigloz/ai_clients_dart/commit/33c19d59762bfc10fd461eb9a5325cac17708797))
- **FEAT**: Stream Vertex function call arguments ([#685](https://github.com/davidmigloz/ai_clients_dart/issues/685)). ([0ca2d3cc](https://github.com/davidmigloz/ai_clients_dart/commit/0ca2d3cc66efa6edd211306e028d50b70d60ee0b))
- **FEAT**: Configure blocking and asynchronous Live tools ([#683](https://github.com/davidmigloz/ai_clients_dart/issues/683)). ([430c9fee](https://github.com/davidmigloz/ai_clients_dart/commit/430c9fee456baf59c7d9dbbff59aa6bbccd5b1f2))
- **FEAT**: Attach credentials to environment egress rules ([#686](https://github.com/davidmigloz/ai_clients_dart/issues/686)). ([4661401e](https://github.com/davidmigloz/ai_clients_dart/commit/4661401e0102aff46636fabd5959428b9d09264e))
- **FEAT**: Poll Vertex AI prediction operations ([#682](https://github.com/davidmigloz/ai_clients_dart/issues/682)). ([e4627f35](https://github.com/davidmigloz/ai_clients_dart/commit/e4627f35e1aa0261d1fc909303addc0646a9e328))
- **FEAT**: Configure GenerateContent speech normalization ([#680](https://github.com/davidmigloz/ai_clients_dart/issues/680)). ([57de3d6d](https://github.com/davidmigloz/ai_clients_dart/commit/57de3d6dc3cd9ea93f5d8bb3ee687e382372c05c))
- **FEAT**: Continue GenerateContent across checkpoints ([#679](https://github.com/davidmigloz/ai_clients_dart/issues/679)). ([cecda7a3](https://github.com/davidmigloz/ai_clients_dart/commit/cecda7a34f2e9a8682b502793d383fc8ba34706e))
- **FEAT**: Support prediction request labels ([#677](https://github.com/davidmigloz/ai_clients_dart/issues/677)). ([fa5710f2](https://github.com/davidmigloz/ai_clients_dart/commit/fa5710f21f51fc379cc77825c4f4ee08bf4a3601))
- **FEAT**: Configure and fork managed environments ([#674](https://github.com/davidmigloz/ai_clients_dart/issues/674)). ([fdfb7cda](https://github.com/davidmigloz/ai_clients_dart/commit/fdfb7cdab7cf07b740a1c46dc69aec54f5b173f7))
- **FEAT**: Design and manage Gemini voices ([#669](https://github.com/davidmigloz/ai_clients_dart/issues/669)). ([c82715b2](https://github.com/davidmigloz/ai_clients_dart/commit/c82715b2a437ac765f4d535d41a008490d17f4f9))
- **FEAT**: Expose Live resumption and voice activity ([#671](https://github.com/davidmigloz/ai_clients_dart/issues/671)). ([f7b288a0](https://github.com/davidmigloz/ai_clients_dart/commit/f7b288a0d50d125f55dba134f2864689f5fc8196))
- **FEAT**: Upload managed environment files ([#673](https://github.com/davidmigloz/ai_clients_dart/issues/673)). ([1cf8df16](https://github.com/davidmigloz/ai_clients_dart/commit/1cf8df16a40d3eeba129794ba4d718ab7e4efaf2))
- **FEAT**: List and download agent workspace files ([#662](https://github.com/davidmigloz/ai_clients_dart/issues/662)). ([2202beed](https://github.com/davidmigloz/ai_clients_dart/commit/2202beedc0dadefa90ed355c31695bcf2e35a0fd))
- **FEAT**: Configure Interactions speech and video output ([#668](https://github.com/davidmigloz/ai_clients_dart/issues/668)). ([2fa8087c](https://github.com/davidmigloz/ai_clients_dart/commit/2fa8087cfc8d418bbfbc9f893897eb660299f806))
- **FEAT**: Stream and steer live Lyria music ([#667](https://github.com/davidmigloz/ai_clients_dart/issues/667)). ([2f887029](https://github.com/davidmigloz/ai_clients_dart/commit/2f887029e9d7aa2be38fb58d61ea6cad7bfa7a6e))
- **FEAT**: Add Genie 4 WebRTC signaling ([#664](https://github.com/davidmigloz/ai_clients_dart/issues/664)). ([d9444c64](https://github.com/davidmigloz/ai_clients_dart/commit/d9444c64abaf9584e6a9d8349d0f165dac92f01f))
- **FEAT**: Expose Live usage and turn metadata ([#666](https://github.com/davidmigloz/ai_clients_dart/issues/666)). ([b6da6a88](https://github.com/davidmigloz/ai_clients_dart/commit/b6da6a880472cef2c56a3a16ad479954db75e675))
- **FEAT**: Manage agent credentials ([#655](https://github.com/davidmigloz/ai_clients_dart/issues/655)). ([b687d86b](https://github.com/davidmigloz/ai_clients_dart/commit/b687d86bbc0c1c2e7794a8249862594a3a4f42df))
- **FEAT**: Add the Gemini Decisions API ([#649](https://github.com/davidmigloz/ai_clients_dart/issues/649)). ([ecff908e](https://github.com/davidmigloz/ai_clients_dart/commit/ecff908e49c8f13b02603a1604e94dc3d0e1a089))
- **FEAT**: Use stable Interactions and stream managed-agent interactions ([#648](https://github.com/davidmigloz/ai_clients_dart/issues/648)). ([2d3f28f4](https://github.com/davidmigloz/ai_clients_dart/commit/2d3f28f4d85180d356efe26a21cb829ac35fdc9e))
- **FIX**: Cancel pending Live connections on close ([#678](https://github.com/davidmigloz/ai_clients_dart/issues/678)). ([fc8f8c04](https://github.com/davidmigloz/ai_clients_dart/commit/fc8f8c04ae3ea0e93bd8acac8a7744b539c539f1))
- **CHORE**: Promote Gemini API snapshots and verify release readiness ([#689](https://github.com/davidmigloz/ai_clients_dart/issues/689)). ([e2e8d3bc](https://github.com/davidmigloz/ai_clients_dart/commit/e2e8d3bc1a0f3e4f1b690bbeccb198138c61ea2c))

## 13.1.0

Streaming cancellation now interrupts requests waiting for credentials, response headers, or stalled response bodies across model, dynamic-model, tuned-model and interaction streams. Interactions create/resume accept an optional `abortTrigger`, and listener cancellation releases request resources without closing shared HTTP clients.

- **FIX**: Cancel stalled streaming requests ([#434](https://github.com/davidmigloz/ai_clients_dart/issues/434)). ([cc410ce0](https://github.com/davidmigloz/ai_clients_dart/commit/cc410ce05c63bec76910698805511329ed86d730))

## 13.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Requires Dart 3.12 or later; upgrade your Dart SDK or the Dart SDK bundled with Flutter before updating this package.

- **BREAKING** **CHORE**: Require Dart >=3.12.0 and align compatible development tooling ([#309](https://github.com/davidmigloz/ai_clients_dart/issues/309)). ([804bf19b](https://github.com/davidmigloz/ai_clients_dart/commit/804bf19b499665aebfd40344def09a74a07a814b))

## 12.0.2

Fixes Vertex AI requests for the `us` and `eu` multi-regions by selecting their [dedicated regional endpoints](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/learn/locations#multi-region-endpoints), matching Google's official clients. The selected location is preserved in REST paths and Live API query parameters; `global`, regional locations, and explicit REST endpoint overrides retain their existing behavior.

- **FIX**: Use dedicated Vertex AI multi-region endpoints ([#306](https://github.com/davidmigloz/ai_clients_dart/issues/306)). ([bdf428b5](https://github.com/davidmigloz/ai_clients_dart/commit/bdf428b5588a7d75219044e9955f7e9cca1394e7))

## 12.0.1

Fixes embeddings on the Gemini Developer API, where a typed `EmbedContentConfig` was serialized as a nested object the API ignores — task type, title, and output dimensionality were silently dropped for callers using the canonical config API. Both `embedContent` and `batchEmbedContents` now flatten the config into the [top-level request fields](https://ai.google.dev/api/embeddings#method:-models.embedContent) the endpoint expects, matching Google's official clients, and raise an `ArgumentError` for `autoTruncate`, `documentOcr`, and `audioTrackExtraction`, which Google documents as unavailable outside Vertex AI. This is the Gemini Developer API counterpart to the Vertex AI embedding fix shipped in 12.0.0.

- **FIX**: Serialize Gemini embedding config ([#298](https://github.com/davidmigloz/ai_clients_dart/issues/298)). ([d5b710b4](https://github.com/davidmigloz/ai_clients_dart/commit/d5b710b488dc8d6a47eda8660dafc7a15e3400a2))

## 12.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Reworks Gemini `Part` handling so metadata survives an exact response-to-request round trip. Every typed part (`TextPart`, `InlineDataPart`, `FunctionCallPart`, and the rest) now carries the [common `thought`, `thoughtSignature`, `partMetadata`, `mediaResolution`, and `videoMetadata` fields](https://ai.google.dev/api/generate-content#Part) that the Gemini API models as siblings of the data discriminator — matching the flat representation used by the [official Python](https://googleapis.github.io/python-genai/genai.html#google.genai.types.Part) and [TypeScript](https://googleapis.github.io/js-genai/) SDKs, and required for [thought signatures](https://ai.google.dev/gemini-api/docs/generate-content/thought-signatures), which must be echoed back unchanged. Metadata-only payloads now canonicalize to a new `MetadataPart`, unknown or structurally ambiguous payloads decode to a lossless `UnknownPart` instead of throwing, and unrecognized non-reserved fields are retained through `additionalProperties`. Also fixes Vertex AI embeddings, where the typed `EmbedContentConfig` was ignored by the `predict` adapter — task type, title, output dimensionality, auto-truncation, document OCR, and audio extraction settings were silently dropped for callers following the current API.

- **BREAKING** **FEAT**: Preserve complete Part representations ([#292](https://github.com/davidmigloz/ai_clients_dart/issues/292)). ([914b9e6d](https://github.com/davidmigloz/ai_clients_dart/commit/914b9e6dde739643f77237553ac561ff12817775))
- **FIX**: Preserve embedding config in Vertex requests ([#294](https://github.com/davidmigloz/ai_clients_dart/issues/294)). ([de0b2c19](https://github.com/davidmigloz/ai_clients_dart/commit/de0b2c19afd84cee719a21bd023112ac7882c6e7))

## 11.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs `googleai_dart` to the latest main and interactions Gemini OpenAPI specs ([July 2026 updates](https://ai.google.dev/gemini-api/docs/changelog)), adding an Environments API for managing sandboxed [Managed Agent](https://ai.google.dev/gemini-api/docs/agents) environments, a Triggers API for scheduling agent interactions on a cron expression, new Antigravity and CodeMender agent configs, and Automatic Speech Recognition (ASR) transcription support with word-level annotations. Unknown annotation types now decode safely instead of throwing mid-stream. **Breaking:** the streaming `metadata` field is now only present on `step.delta` events (`StreamMetadata` is renamed to `StepDeltaMetadata`), `cachedContent` is removed from interactions, and `InteractionGenerationConfig.temperature`/`topP` are removed following their deprecation by the Gemini API.

- **BREAKING** **FEAT**: Environments/Triggers APIs, agent configs, ASR ([#286](https://github.com/davidmigloz/ai_clients_dart/issues/286)). ([2f0b4044](https://github.com/davidmigloz/ai_clients_dart/commit/2f0b4044f031b457ad836e8ac94517aafad91010))

## 10.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs `googleai_dart` to the latest main and interactions Gemini OpenAPI specs (June 2026 updates). Adds Interactions safety settings (`InteractionSafetySetting` with harm-category, threshold, and method enums) plus `labels` on interaction requests, [video generation](https://ai.google.dev/gemini-api/docs/changelog) support via a new `InteractionVideoConfig` (text-to-video, image-to-video, reference-to-video, edit), [Computer Use safety policies](https://ai.google.dev/gemini-api/docs/changelog) (`ComputerUseTool.disabledSafetyPolicies`), streaming retrieval-tool deltas for Vertex AI Search/RAG store/Exa AI/Parallel AI, and expands `HarmCategory` with `jailbreak` plus the legacy PaLM categories. **Breaking:** `InteractionGenerationConfig.frequencyPenalty` and `presencePenalty` are removed, matching their removal from the Interactions API spec and official SDKs.

- **BREAKING** **FEAT**: Sync clients to latest Gemini API specs ([#280](https://github.com/davidmigloz/ai_clients_dart/issues/280)). ([ba83b8cb](https://github.com/davidmigloz/ai_clients_dart/commit/ba83b8cb7bc336a2fb9a9c67dd378ca2d9ac4025))

## 9.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs to the latest Gemini core and interactions specs. Ephemeral auth tokens now use the correct `POST /v1beta/auth_tokens` endpoint with a flat `AuthToken` body, and new generation capabilities land: `GenerationConfig.translationConfig`, `ComputerUse` safety-policy controls and prompt-injection detection, `FinishReason.ESCALATION`, Live `historyConfig`, plus Interactions `frequencyPenalty`/`presencePenalty`, `cachedContent`, and SDK-derived `outputText`/`outputImage`/`outputAudio`/`outputVideo` accessors. **Breaking:** the auth-token endpoint/body shape changed (the `CreateAuthTokenRequest` wrapper is removed), `Interaction.role` is removed, and `StreamMetadata.usage` is renamed to `totalUsage`. Also normalizes base URL handling across request, upload, and Live WebSocket URLs — trailing slashes, proxy sub-paths, and base-URL query params (including repeated keys) now work consistently at every URL-construction site.

- **BREAKING** **FEAT**: Rework auth tokens + sync latest Gemini spec ([#270](https://github.com/davidmigloz/ai_clients_dart/issues/270)). ([e562404f](https://github.com/davidmigloz/ai_clients_dart/commit/e562404f8a96fed079e7300cb9bd678d0fe486c7))
- **FIX**: Normalize base URL handling across request, upload, and live URLs ([#275](https://github.com/davidmigloz/ai_clients_dart/issues/275)). ([49888d6c](https://github.com/davidmigloz/ai_clients_dart/commit/49888d6cb4ea1063f292109c5bfa7d5901b15403))

## 8.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs the experimental [Interactions API](https://ai.google.dev/api/interactions-api) to the latest Generative Language spec. `RetrievalTool` gains RAG retrieval via `ExaAISearchConfig`, `ParallelAISearchConfig`, and `RagStoreConfig` (with nested `RagResource`/`RagRetrievalConfig`/`Filter`/`HybridSearch`/`RankService`); every streamed SSE event now exposes optional `StreamMetadata` token usage; and `DeepResearchAgentConfig.enableBigqueryTool` and `InteractionStatus.budgetExceeded` are added. **Breaking:** the `signature` field is removed from the function- and MCP-call/result steps and deltas (`FunctionCallStep`, `FunctionResultStep`, `McpServerToolCallStep`, `McpServerToolResultStep`, `McpServerToolCallDelta`, `McpServerToolResultDelta`) following its removal from the spec — the other 23 step/delta types that still declare it are unchanged. This release also documents Google's [Vertex AI → Gemini Enterprise Agent Platform rebrand](https://docs.cloud.google.com/gemini-enterprise-agent-platform/vertex-ai-name-changes) (docs only — no code identifiers, endpoints, or the `vertex_ai` package changed).

- **BREAKING** **FEAT**: Sync experimental Interactions API to latest spec ([#255](https://github.com/davidmigloz/ai_clients_dart/issues/255)). ([e7c3798f](https://github.com/davidmigloz/ai_clients_dart/commit/e7c3798f5d93c196b9a8440d711e447c7e8eeae2))
- **DOCS**: Note the Gemini Enterprise Agent Platform rebrand for Vertex AI ([#256](https://github.com/davidmigloz/ai_clients_dart/issues/256)). ([e1b70573](https://github.com/davidmigloz/ai_clients_dart/commit/e1b7057344507952189517c88d77cdfcab260f62))

## 7.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Brings `googleai_dart` up to the May-2026 Gemini spec. The core API gains `GenerationConfig.responseFormat` for per-modality (text/audio/image) output configuration, and File Search adds multimodal RAG via `FileSearchStore.embeddingModel` (opt into `gemini-embedding-2`) plus a `downloadMedia(...)` endpoint. The [Interactions API](https://ai.google.dev/api/interactions-api) is migrated to its [May-2026 breaking-changes shape](https://ai.google.dev/gemini-api/docs/interactions-breaking-changes-may-2026) — tool calls/results now live in an `InteractionStep` sealed family, the SSE event stream is restructured, and a new `client.webhooks` resource (CRUD + ping + secret rotation) is added, with the client opting in via the `Api-Revision: 2026-05-20` header. `LiveSession.close()` is now idempotent. **Breaking:** the impact is confined to the experimental Interactions API — renamed types (the `ResponseFormat` family gains an `Interaction*` prefix, `Interaction.outputs` → `steps`, `ArgumentsDelta.partialArguments` → `arguments`, `AudioContent.rate` → `sampleRate`), the replaced tool-call/result step types, and the dropped `VideoResponseFormat`. Callers using only the core `generateContent`/embeddings/files surface are unaffected.

- **BREAKING** **FEAT**: Sync to latest spec (Agents, Environments, responseFormat) ([#239](https://github.com/davidmigloz/ai_clients_dart/issues/239)). ([e2318200](https://github.com/davidmigloz/ai_clients_dart/commit/e231820031a9b72d06237554dfda2d003a985a7f))
- **BREAKING** **FEAT**: Migrate Interactions API, add Webhooks resource ([#234](https://github.com/davidmigloz/ai_clients_dart/issues/234)). ([74b5a52e](https://github.com/davidmigloz/ai_clients_dart/commit/74b5a52e8aeb40537c863bae6d85e732aa2b7573))
- **FEAT**: Add file search embeddingModel and downloadMedia ([#219](https://github.com/davidmigloz/ai_clients_dart/issues/219)). ([85cf5f88](https://github.com/davidmigloz/ai_clients_dart/commit/85cf5f8824724c1a9ac53eb9b90af8db618e7a69))
- **FIX**: Make LiveSession.close idempotent ([#240](https://github.com/davidmigloz/ai_clients_dart/issues/240)). ([2855dd3b](https://github.com/davidmigloz/ai_clients_dart/commit/2855dd3b175a5075de62bc1ddec455259d4709ba))
- **CHORE**: Fix use_null_aware_elements lint flagged by Dart 3.12 ([#232](https://github.com/davidmigloz/ai_clients_dart/issues/232)). ([31ac5efc](https://github.com/davidmigloz/ai_clients_dart/commit/31ac5efcaf8367e844a3485f80a6c0e6219af7cb))

## 6.3.0

Syncs `googleai_dart` to the latest Gemini v1beta OpenAPI spec and adds an optional `mediaId` field to `RetrievedContext`. The Gemini API now returns a `mediaId` resource name (`fileSearchStores/{store_id}/media/{blob_id}`) on `RetrievedContext` chunks for multimodal file-search results, letting callers fetch the underlying blob from the `FileSearchStore`. The field is fully integrated into `fromJson` / `toJson` / `copyWith` / `toString`.

- **FEAT**: Add mediaId to RetrievedContext ([#212](https://github.com/davidmigloz/ai_clients_dart/issues/212)). ([17a668db](https://github.com/davidmigloz/ai_clients_dart/commit/17a668dbd23cff3ada4fc3567eff754f6d1bd8eb))

## 6.2.0

Adds support for the latest Gemini API surface. Introduces a new `EmbedContentConfig` schema that consolidates embedding request parameters — with new `autoTruncate`, `documentOcr`, and `audioTrackExtraction` fields — and deprecates the equivalent top-level `taskType`, `title`, and `outputDimensionality` fields on `EmbedContentRequest`. On the Interactions API, adds `collaborativePlanning` and `visualization` fields to `DeepResearchAgentConfig`, exposing the [next-generation Gemini Deep Research](https://blog.google/innovation-and-ai/models-and-research/gemini-models/next-generation-gemini-deep-research/) human-in-the-loop planning and inline visualization capabilities.

- **FEAT**: Update to latest Gemini OpenAPI spec ([#197](https://github.com/davidmigloz/ai_clients_dart/issues/197)). ([3d655ad9](https://github.com/davidmigloz/ai_clients_dart/commit/3d655ad988f91e6601cf6a0974671cd28f3827c6))

## 6.1.0

Adds a text-to-speech example for the new [Gemini 3.1 Flash TTS](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-3-1-flash-tts/) preview model, demonstrating single-speaker synthesis, audio-tag control for inline pacing and tone, and multi-speaker dialogue. Also adds a README FAQ section for speech generation, fixes the image-generation snippet to use the `ResponseModality` enum, and refreshes the main OpenAPI spec metadata with no schema changes.

- **FEAT**: Add Gemini 3.1 Flash TTS example ([#192](https://github.com/davidmigloz/ai_clients_dart/issues/192)). ([379e9cfe](https://github.com/davidmigloz/ai_clients_dart/commit/379e9cfecc878405542d47d9e625bfadf55bca90))

## 6.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Aligns with the latest upstream OpenAPI specs, adding `document` and `video` response modalities, a new `RetrievalTool` variant (with `VertexAISearchConfig`) for Vertex AI Search, `serviceTier` support for flex/standard/priority tier selection, `pageNumber` on `RetrievedContext`, and `channels`/`rate` on audio content and delta types. **Breaking:** `TextDelta.annotations` has been removed and moved to a dedicated `TextAnnotationDelta` variant of `InteractionDelta` — streaming callers that handle annotation deltas must update their sealed-class pattern matching.

- **BREAKING** **FEAT**: Update OpenAPI spec with new types and fields ([#185](https://github.com/davidmigloz/ai_clients_dart/issues/185)). ([ccc77d47](https://github.com/davidmigloz/ai_clients_dart/commit/ccc77d47204e3839121f6f616e7805da1d21274a))
- **FEAT**: Annotate llms.txt with token counts and tighten agent-facing docs ([#181](https://github.com/davidmigloz/ai_clients_dart/issues/181)). ([a1e82aca](https://github.com/davidmigloz/ai_clients_dart/commit/a1e82acad8b713afc5d6d67d6e8d34937ac3f6a8))

## 5.1.0

Adds `EmbeddingUsageMetadata` with `promptTokenCount` and `promptTokenDetails` fields to `EmbedContentResponse` and `BatchEmbedContentsResponse`, enabling token usage tracking for embedding requests.

- **FEAT**: Add EmbeddingUsageMetadata to embedding responses ([#175](https://github.com/davidmigloz/ai_clients_dart/issues/175)). ([f558312d](https://github.com/davidmigloz/ai_clients_dart/commit/f558312d43116de817874f27bd130ea1e26b1582))

## 5.0.1

Fixes the file search store upload URL (`:upload` → `:uploadToFileSearchStore`) which caused a 404 on every call, and adds an optional `force` parameter to `delete()` and `deleteDocument()` for cascading deletes of documents and chunks.

- **FIX**: Correct upload URL and add force param to file search stores ([#169](https://github.com/davidmigloz/ai_clients_dart/issues/169)). ([236a4ae8](https://github.com/davidmigloz/ai_clients_dart/commit/236a4ae8238a2d234ed7cf0e58422d19ef1ab0d7))
- **TEST**: Add Gemma 4 integration test ([#166](https://github.com/davidmigloz/ai_clients_dart/issues/166)). ([ebf1904f](https://github.com/davidmigloz/ai_clients_dart/commit/ebf1904f35e3b518c820383783c3c30dfdc5e656))
- **CHORE**: Update Veo model to veo-3.1-lite-generate-preview ([#163](https://github.com/davidmigloz/ai_clients_dart/issues/163)). ([f89bb3ae](https://github.com/davidmigloz/ai_clients_dart/commit/f89bb3ae0fc0f92d55995e0aa2a77bdc0e74e2aa))

## 5.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Updates the interactions OpenAPI spec with the new `ContentDeltaData` schema and `FileSearchResult.customMetadata` property, and makes 21 spec-required fields non-nullable across 15 interaction content types — aligned with the official Python SDK. Adds `InteractionMediaResolution` enum for type-safe resolution fields in image/video content and delta types. Also fixes list equality in `ListPermissionsResponse` to use deep comparison and replaces unnecessary lint ignores with proper fixes.

- **BREAKING** **FEAT**: Update interactions spec and enforce required fields ([#157](https://github.com/davidmigloz/ai_clients_dart/issues/157)). ([741bb991](https://github.com/davidmigloz/ai_clients_dart/commit/741bb99176f4d99b629f9675cf02a8463c263d53))
- **REFACTOR**: Remove unnecessary lint ignores ([#154](https://github.com/davidmigloz/ai_clients_dart/issues/154)). ([230f4929](https://github.com/davidmigloz/ai_clients_dart/commit/230f492914029a1754a1f00d3fcbd93cb46c8fb0))
- **DOCS**: Overhaul root README and add semver bullet to all packages ([#151](https://github.com/davidmigloz/ai_clients_dart/issues/151)). ([e6af33dd](https://github.com/davidmigloz/ai_clients_dart/commit/e6af33dd9eee225777f9007b2da571da075c19d3))

## 4.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Major update aligning with the latest Google AI spec. Adds `ToolType` enum, `ToolCall`/`ToolResponse` models, full Google Maps support in the Interactions API, and restructures `Annotation` from a flat class to a sealed class with `UrlCitation`, `FileCitation`, and `PlaceCitation` subtypes. Strengthens weak types across models by replacing raw `String?`, `List<String>?`, and `Map<String, dynamic>?` fields with proper Dart enums and typed classes (`ResponseModality`, `CodeExecution`, `UrlContext`, `MultiSpeakerVoiceConfig`). Also adds `ServiceTier` enum for generation request prioritization, fixes [Vertex AI base URL](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/learn/locations) handling for the `global` location, and adds [llms.txt](llms.txt) ecosystem files. The Live API client is compatible with the new [Gemini 3.1 Flash Live](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-3-1-flash-live/) model for building conversational, multimodal agents with improved tool use and lower latency.

- **BREAKING** **FEAT**: Align with latest Google AI spec ([#131](https://github.com/davidmigloz/ai_clients_dart/issues/131)). ([e4ab3166](https://github.com/davidmigloz/ai_clients_dart/commit/e4ab316645f054a8edbc77075af607d04fd73326))
- **BREAKING** **FEAT**: Strengthen weak types across models ([#113](https://github.com/davidmigloz/ai_clients_dart/issues/113)). ([c24d0897](https://github.com/davidmigloz/ai_clients_dart/commit/c24d08970b101bf4a3942ca475c8089858679e1b))
- **FEAT**: Add ServiceTier enum and serviceTier to GenerateContentRequest ([#139](https://github.com/davidmigloz/ai_clients_dart/issues/139)). ([253eb8e4](https://github.com/davidmigloz/ai_clients_dart/commit/253eb8e483e3c833581dca18cdc69ae40616f011))
- **FIX**: Update base URL for Vertex AI to handle global location ([#146](https://github.com/davidmigloz/ai_clients_dart/issues/146)). ([9d6cbdcb](https://github.com/davidmigloz/ai_clients_dart/commit/9d6cbdcb4cfc2cdcc8ef90255b7b95b76b640033))
- **DOCS**: Overhaul READMEs and add llms.txt ecosystem ([#149](https://github.com/davidmigloz/ai_clients_dart/issues/149)). ([98f11483](https://github.com/davidmigloz/ai_clients_dart/commit/98f114832f18f236ee4ab526ba2c34d53ad3d093))
- **TEST**: Migrate Live API tests to gemini-3.1-flash-live-preview ([#147](https://github.com/davidmigloz/ai_clients_dart/issues/147)). ([1ed72c01](https://github.com/davidmigloz/ai_clients_dart/commit/1ed72c01f3e61d7475aef80747d968775cee42da))
- **TEST**: Add TTS and STT integration tests ([#112](https://github.com/davidmigloz/ai_clients_dart/issues/112)). ([9c664da1](https://github.com/davidmigloz/ai_clients_dart/commit/9c664da17eaf5b8e894c0518f7850e6e4a58f00f))

## 3.6.0

Updated Interactions API with new content types (file search call, image config) and improved model fields. Also fixed interactions streaming by moving the `stream` flag from a query parameter to the request body, matching the official Python SDK behavior.

- **FEAT**: Update interactions API models ([#107](https://github.com/davidmigloz/ai_clients_dart/issues/107)). ([21677923](https://github.com/davidmigloz/ai_clients_dart/commit/21677923ba9c47b3a6fe7e32fa30370f87f417b2))
- **FIX**: Move stream flag to request body for interactions streaming ([#111](https://github.com/davidmigloz/ai_clients_dart/issues/111)). ([c8e8f133](https://github.com/davidmigloz/ai_clients_dart/commit/c8e8f133aa4dce368769f34eb99e44fc29f976a3))

## 3.5.0

Updated to the latest Google AI API spec with new model types (grounding metadata, model info, and image models) and added [Gemini Embedding 2](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-embedding-2/) support.

- **FEAT**: Add Gemini Embedding 2 support ([#95](https://github.com/davidmigloz/ai_clients_dart/issues/95)). ([b7276ae8](https://github.com/davidmigloz/ai_clients_dart/commit/b7276ae8c994623d61738d3f6f3df83b405dfe9a))
- **FEAT**: Update spec and implement new model types ([#93](https://github.com/davidmigloz/ai_clients_dart/issues/93)). ([b898d414](https://github.com/davidmigloz/ai_clients_dart/commit/b898d414e7978f8db4c6a7ee48520c4b852ba2d0))
- **FIX**: Rename Image class and ModelStage enum value to match spec ([#96](https://github.com/davidmigloz/ai_clients_dart/issues/96)). ([ea3fc432](https://github.com/davidmigloz/ai_clients_dart/commit/ea3fc43262248d91551b79225f9e7ba74fe85b5a))

## 3.4.0

This release adds inline streaming error detection for improved reliability when handling streamed responses.

- **FEAT**: Detect inline streaming errors ([#91](https://github.com/davidmigloz/ai_clients_dart/issues/91)). ([9f0eaf37](https://github.com/davidmigloz/ai_clients_dart/commit/9f0eaf37dfa2e1ce7d05c4d0ae1b00af2d8f78f6))
- **DOCS**: Improve READMEs with badges, sponsor section, and vertex_ai deprecation ([#90](https://github.com/davidmigloz/ai_clients_dart/issues/90)). ([5741f2f3](https://github.com/davidmigloz/ai_clients_dart/commit/5741f2f3bcecdc947235aa10e9a7534baef95741))

## 3.3.1

Internal improvements to build tooling and package publishing configuration.

- **REFACTOR**: Migrate API skills to the shared api-toolkit CLI ([#74](https://github.com/davidmigloz/ai_clients_dart/issues/74)). ([923cc83e](https://github.com/davidmigloz/ai_clients_dart/commit/923cc83e9d72be370b2af8580a41970604df0787))
- **CHORE**: Add .pubignore to exclude .agents/ and specs/ from publishing ([#78](https://github.com/davidmigloz/ai_clients_dart/issues/78)). ([0ff199bf](https://github.com/davidmigloz/ai_clients_dart/commit/0ff199bf9c7b4cc090cde73b994cca5ae5d3eaf9))

## 3.3.0

Added `baseUrl` and `defaultHeaders` parameters to `withApiKey` constructors for more flexible client initialization.

- **FEAT**: Add baseUrl and defaultHeaders to withApiKey constructors ([#57](https://github.com/davidmigloz/ai_clients_dart/issues/57)). ([f0dd0caa](https://github.com/davidmigloz/ai_clients_dart/commit/f0dd0caac1247e065e4add236d7a6dca38ceea56))

## 3.2.0

Added `withApiKey` convenience constructor for simplified client initialization.

- **FEAT**: Add withApiKey convenience constructors ([#56](https://github.com/davidmigloz/ai_clients_dart/issues/56)). ([b06e3df3](https://github.com/davidmigloz/ai_clients_dart/commit/b06e3df31cea2228489525b68b7d0055f678fecc))
- **CHORE**: Bump googleapis from 15.0.0 to 16.0.0 and Dart SDK to 3.9.0 ([#52](https://github.com/davidmigloz/ai_clients_dart/issues/52)). ([eae130b7](https://github.com/davidmigloz/ai_clients_dart/commit/eae130b785d38074e85d460eefa9210f4acdf215))
- **CI**: Add GitHub Actions test workflow ([#50](https://github.com/davidmigloz/ai_clients_dart/issues/50)). ([6c5f079a](https://github.com/davidmigloz/ai_clients_dart/commit/6c5f079ac94e78cad66071ad9eb8ad51db974695))

## 3.1.0

Added thoughtSignature support for FunctionCallPart and ThoughtPart, pre-release Gemini 3.1 migration and documentation fixes, and various architecture alignments.

- **FEAT**: Pre-release Gemini 3.1 migration and doc fixes ([#47](https://github.com/davidmigloz/ai_clients_dart/issues/47)). ([8fcfbd84](https://github.com/davidmigloz/ai_clients_dart/commit/8fcfbd840169491ffc44985f71d6e2fde4f1e9c4))
- **FEAT**: Add thoughtSignature support to FunctionCallPart and ThoughtPart ([#39](https://github.com/davidmigloz/ai_clients_dart/issues/39)). ([cd2f5bdc](https://github.com/davidmigloz/ai_clients_dart/commit/cd2f5bdc2811780f1502a9746fecb0cc97cce220))
- **FIX**: Fix linter issues. ([ad1e1f94](https://github.com/davidmigloz/ai_clients_dart/commit/ad1e1f9441fbc9a9b3b89ee92a2e3800d8f0dc4f))
- **REFACTOR**: Align client package architecture across SDK packages ([#37](https://github.com/davidmigloz/ai_clients_dart/issues/37)). ([cf741ee1](https://github.com/davidmigloz/ai_clients_dart/commit/cf741ee12ac45667b86fe166b33dad37d85962b2))
- **REFACTOR**: Align API surface across all SDK packages ([#36](https://github.com/davidmigloz/ai_clients_dart/issues/36)). ([ed969cc7](https://github.com/davidmigloz/ai_clients_dart/commit/ed969cc7ad964da60702f2c97c14851ebe9aa992))
- **REFACTOR**: Extract streaming helpers to StreamingResource mixin ([#2](https://github.com/davidmigloz/ai_clients_dart/issues/2)). ([0b6f0ed9](https://github.com/davidmigloz/ai_clients_dart/commit/0b6f0ed9cea3f2b9e4c06e9b0f494cb582646d0b))
- **DOCS**: Add image generation documentation and example ([#25](https://github.com/davidmigloz/ai_clients_dart/issues/25)). ([21602051](https://github.com/davidmigloz/ai_clients_dart/commit/2160205187b734003266735bae632e860c6220dc))
- **DOCS**: Add comprehensive examples ([#14](https://github.com/davidmigloz/ai_clients_dart/issues/14)). ([b3bade72](https://github.com/davidmigloz/ai_clients_dart/commit/b3bade723368c32b97caac500eb83d24987489ee))
- **DOCS**: Refactors repository URLs to new location. ([76835268](https://github.com/davidmigloz/ai_clients_dart/commit/768352686cdc91529fd7d37a288d69a28cc825f9))

## 3.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **FEAT**: add convenience helpers for improved DX ([#924](https://github.com/davidmigloz/langchain_dart/issues/924)). ([634b4f97](https://github.com/davidmigloz/langchain_dart/commit/634b4f970ec3264cddaa6e42d7d03fc8af3593ff))
- **FEAT**: Update default models to Gemini 3 family ([#922](https://github.com/davidmigloz/langchain_dart/issues/922)). ([62bca9da](https://github.com/davidmigloz/langchain_dart/commit/62bca9da1abc4a64267c2d3085ad969cad33f4d6))
- **FEAT**: Auto-populate batch.model from method parameter ([#921](https://github.com/davidmigloz/langchain_dart/issues/921)). ([abfeded8](https://github.com/davidmigloz/langchain_dart/commit/abfeded8f602b1db28d0f8f35f4e275982a7fed6))
- **BREAKING** **FEAT**: replace List<dynamic> with strongly-typed lists ([#923](https://github.com/davidmigloz/langchain_dart/issues/923)). ([403d5319](https://github.com/davidmigloz/langchain_dart/commit/403d5319d67fb39298cc6182d883a8e2f1b731f8))

## 2.1.0

- **FEAT**: Add Gemini Live API (WebSocket) support ([#920](https://github.com/davidmigloz/langchain_dart/issues/920)). ([4beb01dd](https://github.com/davidmigloz/langchain_dart/commit/4beb01dd532582257e3d06c1619da1ee1793c5f4))
- **FEAT**: Add missing model properties from OpenAPI spec ([#916](https://github.com/davidmigloz/langchain_dart/issues/916)). ([fc0e2f8a](https://github.com/davidmigloz/langchain_dart/commit/fc0e2f8ac70ccb8fc8bc3992f76aa05f90d81690))
- **DOCS**: Add documentation for grounding tools ([#917](https://github.com/davidmigloz/langchain_dart/issues/917)). ([b5a529fe](https://github.com/davidmigloz/langchain_dart/commit/b5a529fe015095e2a8c4dfff32c2b5155eb608fa))

## 2.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **BREAKING** **FEAT**: Remove deprecated schema fields ([#848](https://github.com/davidmigloz/langchain_dart/issues/848)). ([e6d07ec4](https://github.com/davidmigloz/langchain_dart/commit/e6d07ec4a94d1b09e9dbd71f30904d510fb749c6))
- **BREAKING** **FEAT**: Remove deprecated Chunks and query APIs ([#847](https://github.com/davidmigloz/langchain_dart/issues/847)). ([9cae76d5](https://github.com/davidmigloz/langchain_dart/commit/9cae76d534d45bcd36622216a0926bfbc8800d86))
- **BREAKING** **FEAT**: Remove deprecated RagStores resource ([#846](https://github.com/davidmigloz/langchain_dart/issues/846)). ([1ab553f1](https://github.com/davidmigloz/langchain_dart/commit/1ab553f1da173dbed72a1d9089e56ce11b78eac6))
- **FEAT**: Add InteractionsResource and client integration ([#905](https://github.com/davidmigloz/langchain_dart/issues/905)). ([af6b13ea](https://github.com/davidmigloz/langchain_dart/commit/af6b13ea3c91ca4f05196940505d3eddb5c55831))
- **FEAT**: Add Interactions API tool types ([#904](https://github.com/davidmigloz/langchain_dart/issues/904)). ([2258cfa1](https://github.com/davidmigloz/langchain_dart/commit/2258cfa187cb011eddfa204d7f2a68a2ab329a37))
- **FEAT**: Add Interactions API events and deltas ([#903](https://github.com/davidmigloz/langchain_dart/issues/903)). ([826d3f64](https://github.com/davidmigloz/langchain_dart/commit/826d3f64845eb7178b9567f5193951796f476ea1))
- **FEAT**: Add Interactions API content types ([#902](https://github.com/davidmigloz/langchain_dart/issues/902)). ([b8c61743](https://github.com/davidmigloz/langchain_dart/commit/b8c61743e2e6ffa9cd6cd44df289135f6250b30d))
- **FEAT**: Add Interactions API core models ([#901](https://github.com/davidmigloz/langchain_dart/issues/901)). ([65f5db17](https://github.com/davidmigloz/langchain_dart/commit/65f5db17d91282bfc7edaca7e9fcb97b505631c6))
- **FEAT**: Update existing models with new properties ([#856](https://github.com/davidmigloz/langchain_dart/issues/856)). ([dd3893e0](https://github.com/davidmigloz/langchain_dart/commit/dd3893e07e78f2ce852ba26fd7e67744402ec11a))
- **FEAT**: Add RetrievalConfig to ToolConfig ([#855](https://github.com/davidmigloz/langchain_dart/issues/855)). ([5e11aa70](https://github.com/davidmigloz/langchain_dart/commit/5e11aa7000d74dfc09201620e38670c505cc525b))
- **FEAT**: Add MediaResolution to Part ([#854](https://github.com/davidmigloz/langchain_dart/issues/854)). ([df76f8c5](https://github.com/davidmigloz/langchain_dart/commit/df76f8c5b967efd5ac11aa83760459b71e55a000))
- **FEAT**: Add GoogleMaps tool ([#853](https://github.com/davidmigloz/langchain_dart/issues/853)). ([54814614](https://github.com/davidmigloz/langchain_dart/commit/548146143cfe48c4f24c9644d27b88550b816904))
- **FEAT**: Add McpServers tool ([#852](https://github.com/davidmigloz/langchain_dart/issues/852)). ([97970687](https://github.com/davidmigloz/langchain_dart/commit/97970687d43ff8dea4c6a87633d0e82287eedc30))
- **FEAT**: Add FileSearch tool ([#851](https://github.com/davidmigloz/langchain_dart/issues/851)). ([a00895b1](https://github.com/davidmigloz/langchain_dart/commit/a00895b1e264164894b56f6cf7dccea5f3c6c5b6))
- **FEAT**: Add grounding models ([#850](https://github.com/davidmigloz/langchain_dart/issues/850)). ([bb1a6228](https://github.com/davidmigloz/langchain_dart/commit/bb1a62286d5e04b612e148a4e55bceacf289e57c))
- **FEAT**: Add FileSearchStores resource ([#849](https://github.com/davidmigloz/langchain_dart/issues/849)). ([acb63d72](https://github.com/davidmigloz/langchain_dart/commit/acb63d72f03af13c1e1d4ff62f3f5e43a3ec34fd))
- **FEAT**: Add ThinkingConfig support to GenerationConfig ([#817](https://github.com/davidmigloz/langchain_dart/issues/817)). ([36de62a9](https://github.com/davidmigloz/langchain_dart/commit/36de62a9c65b24d9db35589772e053bb9c090035))
- **FIX**: Complete alignment with target implementation ([#884](https://github.com/davidmigloz/langchain_dart/issues/884)). ([60476e8d](https://github.com/davidmigloz/langchain_dart/commit/60476e8db17ca9badba217269169f3f8eb11a318))
- **DOCS**: Add Interactions API docs and example ([#897](https://github.com/davidmigloz/langchain_dart/issues/897)). ([f4a04677](https://github.com/davidmigloz/langchain_dart/commit/f4a04677e1e0743f85ca7f06756ba148c49cad01))

## 1.1.0

- **FEAT**: Make googleai_dart fully WASM compatible ([#808](https://github.com/davidmigloz/langchain_dart/issues/808)). ([07e597f3](https://github.com/davidmigloz/langchain_dart/commit/07e597f3984b2c0396ebfb5ae7e981bb52872368))
- **REFACTOR**: Fix pub format warnings ([#809](https://github.com/davidmigloz/langchain_dart/issues/809)). ([640cdefb](https://github.com/davidmigloz/langchain_dart/commit/640cdefbede9c0a0182fb6bb4005a20aa6f35635))

## 1.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

**TL;DR**: Complete reimplementation with a new architecture, minimal dependencies, unified resource-based API, and full Gemini API coverage. Includes new Files, Batches, Caching, Corpora/RAG, RAG Stores, Dynamic Content, Permissions, Tuned Models, and Prediction (Veo) support.

### What's new

- **Unified client for both**:
  - Google AI Gemini Developer API
  - Vertex AI Gemini API
- **Complete API coverage**: 78 endpoints.
  - **Files API**: upload, list, get, delete, download.
  - **Generated Files API**: list, get, getOperation (video outputs).
  - **Cached Contents**: full CRUD.
  - **Batch operations**: batchGenerateContent, batchEmbedContents, asyncBatchEmbedContent with LRO polling.
  - **Corpora & RAG**: corpus CRUD (Google AI); documents/chunks/query, metadata filters, batch chunk ops (Vertex AI only).
  - **RAG Stores**: documents list/create/get/delete/query + operations.
  - **Dynamic Content**: generate/stream content with dynamic model IDs.
  - **Permissions**: create/list/get/update/delete/transferOwnership for eligible resources.
  - **Tuned Models**: list, get, listOperations, generation APIs.
  - **Prediction (Veo)**: predict, predictLongRunning, operation polling, RAI filtering.
- **Architecture**:
  - Interceptor chain (Auth → Logging → Error).
  - **Authentication**: API key, Bearer token, custom OAuth via `AuthProvider`.
  - **Retry** with exponential backoff + jitter.
  - **Abortable** requests via `abortTrigger` (streaming and non-streaming).
  - **SSE** streaming parser.
  - Central `GoogleAIConfig` (timeouts, retry policy, log level, baseUrl).
- **Testing**:
  - **560+ tests** covering all endpoints, error branches, streaming/abort flows.

### Breaking Changes

- **Resource-based API**: Methods reorganized under strongly-typed resources:
  - `client.models.*` (generation, streaming, embeddings, tokens, prediction)
  - `client.tunedModels.*`
  - `client.files.*`, `client.generatedFiles.*`
  - `client.cachedContents.*`
  - `client.batches.*`
  - `client.corpora.*`
  - `client.ragStores.*`
- **Parameter rename**: `modelId` → `model`.
- **Configuration**: New `GoogleAIConfig` with `AuthProvider` pattern (API key / bearer / custom OAuth).
- **Exceptions**: Replaced ad-hoc errors with a typed hierarchy:
  - `ApiException`, `ValidationException`, `RateLimitException`, `TimeoutException`, `AbortedException`.
- **Dependencies**: Removed `fetch_client`; now minimal (`http`, `logging`).

See **[MIGRATION.md](MIGRATION.md)** for step-by-step examples and mapping tables.

## 0.1.3

- **FEAT**: Migrate to Freezed v3 ([#773](https://github.com/davidmigloz/langchain_dart/issues/773)). ([f87c8c03](https://github.com/davidmigloz/langchain_dart/commit/f87c8c03711ef382d2c9de19d378bee92e7631c1))

## 0.1.2

- **BUILD**: Update dependencies ([#751](https://github.com/davidmigloz/langchain_dart/issues/751)). ([250a3c6](https://github.com/davidmigloz/langchain_dart/commit/250a3c6a6c1815703a61a142ba839c0392a31015))

## 0.1.1

- **FEAT**: Update dependencies (requires Dart 3.6.0) ([#709](https://github.com/davidmigloz/langchain_dart/issues/709)). ([9e3467f7](https://github.com/davidmigloz/langchain_dart/commit/9e3467f7caabe051a43c0eb3c1110bc4a9b77b81))
- **REFACTOR**: Remove fetch_client dependency in favor of http v1.3.0 ([#659](https://github.com/davidmigloz/langchain_dart/issues/659)). ([0e0a685c](https://github.com/davidmigloz/langchain_dart/commit/0e0a685c376895425dbddb0f9b83758c700bb0c7))
- **FIX**: Fix linter issues ([#656](https://github.com/davidmigloz/langchain_dart/issues/656)). ([88a79c65](https://github.com/davidmigloz/langchain_dart/commit/88a79c65aad23bcf5859e58a7375a4b686cf02ef))

## 0.1.0+3

- **REFACTOR**: Upgrade api clients generator version ([#610](https://github.com/davidmigloz/langchain_dart/issues/610)). ([0c8750e8](https://github.com/davidmigloz/langchain_dart/commit/0c8750e85b34764f99b6e34cc531776ffe8fba7c))

## 0.1.0+2

- **REFACTOR**: Migrate conditional imports to js_interop ([#453](https://github.com/davidmigloz/langchain_dart/issues/453)). ([a6a78cfe](https://github.com/davidmigloz/langchain_dart/commit/a6a78cfe05fb8ce68e683e1ad4395ca86197a6c5))

## 0.1.0+1

- **FIX**: Fix deserialization of sealed classes ([#435](https://github.com/davidmigloz/langchain_dart/issues/435)). ([7b9cf223](https://github.com/davidmigloz/langchain_dart/commit/7b9cf223e42eae8496f864ad7ef2f8d0dca45678))

## 0.1.0

- **REFACTOR**: Minor changes ([#407](https://github.com/davidmigloz/langchain_dart/issues/407)). ([fa4b5c37](https://github.com/davidmigloz/langchain_dart/commit/fa4b5c376a191fea50c3f8b1d6b07cef0480a74e))

## 0.0.4

- **FEAT**: Support generateContent for tuned model in googleai_dart client ([#358](https://github.com/davidmigloz/langchain_dart/issues/358)). ([b4641a09](https://github.com/davidmigloz/langchain_dart/commit/b4641a09af7f6d67d503d526451a370eca920c5c))
- **FEAT**: Support output dimensionality in Google AI Embeddings ([#373](https://github.com/davidmigloz/langchain_dart/issues/373)). ([6dcb27d8](https://github.com/davidmigloz/langchain_dart/commit/6dcb27d861fa65d2c882e31ce28e8c0a92b65cc1))
- **FEAT**: Support updating API key in Google AI client ([#357](https://github.com/davidmigloz/langchain_dart/issues/357)). ([b9b808e7](https://github.com/davidmigloz/langchain_dart/commit/b9b808e72f02b9f38ab355d581284a0d848d4bd1))
- **FIX**: Have the == implementation use Object instead of dynamic ([#334](https://github.com/davidmigloz/langchain_dart/issues/334)). ([89f7b0b9](https://github.com/davidmigloz/langchain_dart/commit/89f7b0b94144c216de19ec7244c48f3c34c2c635))

## 0.0.3

- **FEAT**: Add streaming support to googleai_dart client ([#299](https://github.com/davidmigloz/langchain_dart/issues/299)). ([2cbd538a](https://github.com/davidmigloz/langchain_dart/commit/2cbd538a3b67ef6bdd9ab7b92bebc3c8c7a1bea1))
- **FEAT**: Update meta and test dependencies ([#331](https://github.com/davidmigloz/langchain_dart/issues/331)). ([912370ee](https://github.com/davidmigloz/langchain_dart/commit/912370ee0ba667ee9153303395a457e6caf5c72d))
- **DOCS**: Update pubspecs. ([d23ed89a](https://github.com/davidmigloz/langchain_dart/commit/d23ed89adf95a34a78024e2f621dc0af07292f44))

## 0.0.2+2

- **DOCS**: Update CHANGELOG.md. ([d0d46534](https://github.com/davidmigloz/langchain_dart/commit/d0d46534565d6f52d819d62329e8917e00bc7030))

## 0.0.2+1

- **REFACTOR**: Make all LLM options fields nullable and add copyWith ([#284](https://github.com/davidmigloz/langchain_dart/issues/284)). ([57eceb9b](https://github.com/davidmigloz/langchain_dart/commit/57eceb9b47da42cf19f64ddd88bfbd2c9676fd5e))

## 0.0.2

- Update a dependency to the latest release.

## 0.0.1+1

- **FIX**: Fetch web requests with big payloads dropping connection ([#273](https://github.com/davidmigloz/langchain_dart/issues/273)). ([425889dc](https://github.com/davidmigloz/langchain_dart/commit/425889dc24a74790a7072c75f0bdb0d19ab40cf6))

## 0.0.1

- **FEAT**: Implement Dart client for Google AI API ([#267](https://github.com/davidmigloz/langchain_dart/issues/267)). ([99083cd2](https://github.com/davidmigloz/langchain_dart/commit/99083cd22ec35b3256b800ce76df328b9c9165e4))

## 0.0.1-dev.1

- Bootstrap project.
