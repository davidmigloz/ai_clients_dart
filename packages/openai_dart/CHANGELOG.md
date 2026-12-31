## 15.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

This release includes [3 coding agent skills](skills/) for setup, error handling, Chat Completions and the Responses API. Run `dart run skills@ get` from your project root to install them.

You can use custom tools in Chat Completions and resume a stored Responses stream from the last event you received. The client preserves unfamiliar model metadata and Chat annotations from compatible providers. Check `call.custom` before reading `call.function`, and point `baseUrl` at the final URL because the client no longer follows redirects.

- **BREAKING** **FEAT**: Decode base64 embeddings and add vector store upload and polling helpers ([#926](https://github.com/davidmigloz/ai_clients_dart/issues/926)). ([f14ed01e](https://github.com/davidmigloz/ai_clients_dart/commit/f14ed01e81fc95fb636d1f17a9cb57a1acf35292))
- **BREAKING** **FEAT**: Support custom Chat tools and optional Realtime session expiry ([#923](https://github.com/davidmigloz/ai_clients_dart/issues/923)). ([b52b9dce](https://github.com/davidmigloz/ai_clients_dart/commit/b52b9dce02a5ce24d6b4090dce166370cd534475))
- **BREAKING** **FIX**: Validate Web Search and MCP calls before replay ([#921](https://github.com/davidmigloz/ai_clients_dart/issues/921)). ([82098231](https://github.com/davidmigloz/ai_clients_dart/commit/82098231d4859737592f87bd994c01026d896851))
- **BREAKING** **FIX**: Preserve stored tool roles, search weights and reasoning settings ([#919](https://github.com/davidmigloz/ai_clients_dart/issues/919)). ([ae5f166f](https://github.com/davidmigloz/ai_clients_dart/commit/ae5f166f0db94634f344ab8c69d0cc472649a8d0))
- **BREAKING** **FIX**: Decode stored tool results and preserve Chat metadata ([#902](https://github.com/davidmigloz/ai_clients_dart/issues/902)). ([a41920f4](https://github.com/davidmigloz/ai_clients_dart/commit/a41920f4742812dde134273ac561b9f997e85625))
- **BREAKING** **FIX**: Distinguish omitted fields from explicit clears in model copies ([#901](https://github.com/davidmigloz/ai_clients_dart/issues/901)). ([c98fd63c](https://github.com/davidmigloz/ai_clients_dart/commit/c98fd63c8e94fcc323cf3778d500eefcdf7580db))
- **BREAKING** **FIX**: Replay Live timing information and stored computer results ([#896](https://github.com/davidmigloz/ai_clients_dart/issues/896)). ([e9fd28e5](https://github.com/davidmigloz/ai_clients_dart/commit/e9fd28e52fc7d024972f695bee7a185dc1eefeec))
- **BREAKING** **FIX**: Preserve Realtime and streamed event payloads ([#891](https://github.com/davidmigloz/ai_clients_dart/issues/891)). ([99a96d9f](https://github.com/davidmigloz/ai_clients_dart/commit/99a96d9f6e16325d109efcf7a52f33713f356e51))
- **BREAKING** **FIX**: Retain Chat and Responses history ([#878](https://github.com/davidmigloz/ai_clients_dart/issues/878)). ([520349bf](https://github.com/davidmigloz/ai_clients_dart/commit/520349bf46a8851c36bc9f7a73d6faf54c926678))
- **BREAKING** **FIX**: Correct skill uploads and preserve mixed Admin usage rows ([#870](https://github.com/davidmigloz/ai_clients_dart/issues/870)). ([c67c36fa](https://github.com/davidmigloz/ai_clients_dart/commit/c67c36fa16bf3fe6121c4acdae1bdbb01686c46b))
- **BREAKING** **FEAT**: Support Responses conversations and MCP filters ([#866](https://github.com/davidmigloz/ai_clients_dart/issues/866)). ([2af049a0](https://github.com/davidmigloz/ai_clients_dart/commit/2af049a09bf67044d1d8f9a412b4ed5cfda915ab))
- **BREAKING** **FEAT**: Add batch retention, usage and chunked uploads ([#862](https://github.com/davidmigloz/ai_clients_dart/issues/862)). ([3b8876a8](https://github.com/davidmigloz/ai_clients_dart/commit/3b8876a8007f4037c95ebe7b32cab68913c073b0))
- **BREAKING** **FEAT**: Support raw and partial Responses API replies ([#845](https://github.com/davidmigloz/ai_clients_dart/issues/845)). ([c415647c](https://github.com/davidmigloz/ai_clients_dart/commit/c415647c618fdb85b845be95e8b82ef04148f697))
- **BREAKING** **FIX**: Keep credentials and call data out of Realtime HTTP diagnostics ([#828](https://github.com/davidmigloz/ai_clients_dart/issues/828)) ([#826](https://github.com/davidmigloz/ai_clients_dart/issues/826)). ([febf8973](https://github.com/davidmigloz/ai_clients_dart/commit/febf897325aac6fb0f2820c73b6d57b54d0cc85d))
- **BREAKING** **FEAT**: Decode Realtime notifications and retrieve conversation items ([#822](https://github.com/davidmigloz/ai_clients_dart/issues/822)) ([#821](https://github.com/davidmigloz/ai_clients_dart/issues/821)). ([71066aa9](https://github.com/davidmigloz/ai_clients_dart/commit/71066aa9aeb4ddae899113d622652e2a5105d8e4))
- **BREAKING** **FEAT**: Resume stored Responses event streams ([#817](https://github.com/davidmigloz/ai_clients_dart/issues/817)) ([#815](https://github.com/davidmigloz/ai_clients_dart/issues/815)). ([0e4a7d60](https://github.com/davidmigloz/ai_clients_dart/commit/0e4a7d605909503dfbece2b319d731e05cd5877e))
- **BREAKING** **FIX**: Correct ChatKit session expiry and filter threads by user ([#813](https://github.com/davidmigloz/ai_clients_dart/issues/813)) ([#811](https://github.com/davidmigloz/ai_clients_dart/issues/811)). ([bb2decb6](https://github.com/davidmigloz/ai_clients_dart/commit/bb2decb676dfb4fee572039ae0487ebeb9b79af5))
- **BREAKING** **FEAT**: Search vector stores and poll file batches from the main client ([#810](https://github.com/davidmigloz/ai_clients_dart/issues/810)) ([#809](https://github.com/davidmigloz/ai_clients_dart/issues/809)). ([630d7fc1](https://github.com/davidmigloz/ai_clients_dart/commit/630d7fc1127126ed86441679dfdda4e62b8dc32b))
- **BREAKING** **FEAT**: Download original files and authenticate with workload identities ([#805](https://github.com/davidmigloz/ai_clients_dart/issues/805)) ([#769](https://github.com/davidmigloz/ai_clients_dart/issues/769)). ([9cbb2154](https://github.com/davidmigloz/ai_clients_dart/commit/9cbb215468fe961be1b0ada651dccdb4b324cae4))
- **BREAKING** **FEAT**: Track Agent outcomes and session defaults ([#799](https://github.com/davidmigloz/ai_clients_dart/issues/799)) ([#767](https://github.com/davidmigloz/ai_clients_dart/issues/767)). ([81e01796](https://github.com/davidmigloz/ai_clients_dart/commit/81e0179681468dab94ca5498494763a1587ad694))
- **BREAKING** **FEAT**: Support Live camera events and speech controls ([#795](https://github.com/davidmigloz/ai_clients_dart/issues/795)) ([#766](https://github.com/davidmigloz/ai_clients_dart/issues/766)). ([6e7916cc](https://github.com/davidmigloz/ai_clients_dart/commit/6e7916cc348a883aff9947b89cdf04f4fada3564))
- **BREAKING** **FEAT**: Change tools during a conversation and send audio results ([#790](https://github.com/davidmigloz/ai_clients_dart/issues/790)) ([#764](https://github.com/davidmigloz/ai_clients_dart/issues/764)). ([4a5d636e](https://github.com/davidmigloz/ai_clients_dart/commit/4a5d636e38a2494d812dd5f658cad40ab2dd1aed))
- **BREAKING** **FEAT**: Continue image edits and upload multiple images ([#785](https://github.com/davidmigloz/ai_clients_dart/issues/785)) ([#765](https://github.com/davidmigloz/ai_clients_dart/issues/765)). ([99fcf8b5](https://github.com/davidmigloz/ai_clients_dart/commit/99fcf8b59a03beb930d52fb424afc47c94baaef0))
- **BREAKING** **FEAT**: Manage stored Chat and page through models ([#779](https://github.com/davidmigloz/ai_clients_dart/issues/779)) ([#763](https://github.com/davidmigloz/ai_clients_dart/issues/763)). ([a092bf6e](https://github.com/davidmigloz/ai_clients_dart/commit/a092bf6eaddfdced6ca2b3b0e769778dd4246363))
- **FEAT**: Ship agent skills with the package ([#836](https://github.com/davidmigloz/ai_clients_dart/issues/836)). ([5dcfc36f](https://github.com/davidmigloz/ai_clients_dart/commit/5dcfc36f60ad8afeeed7ac5c92515518eaf7ac65))
- **FEAT**: Manage project access, webhooks and spend limits through `OpenAIAdminClient` ([#802](https://github.com/davidmigloz/ai_clients_dart/issues/802)) ([#768](https://github.com/davidmigloz/ai_clients_dart/issues/768)). ([8610df9e](https://github.com/davidmigloz/ai_clients_dart/commit/8610df9e04a3cefe3776049d69ecf9bf252e7477))
- **FIX**: Check Live values and reject invalid tool history on replay ([#913](https://github.com/davidmigloz/ai_clients_dart/issues/913)). ([d94d5cbe](https://github.com/davidmigloz/ai_clients_dart/commit/d94d5cbef733fe537b7acc8dfb93984b31b09e59))
- **FIX**: Preserve explicit empty SSE data fields ([#855](https://github.com/davidmigloz/ai_clients_dart/issues/855)). ([038994ae](https://github.com/davidmigloz/ai_clients_dart/commit/038994aeea7c3f66f52c2c437e0183b7beb65c3a))
- **FIX**: Time out idle generation and audio streams ([#850](https://github.com/davidmigloz/ai_clients_dart/issues/850)). ([4b6357b7](https://github.com/davidmigloz/ai_clients_dart/commit/4b6357b731ae75c53836b92a1e0a49ee8a766185))
- **FIX**: Preserve provider chat metadata and annotations ([#844](https://github.com/davidmigloz/ai_clients_dart/issues/844)). ([c5d71f1b](https://github.com/davidmigloz/ai_clients_dart/commit/c5d71f1b1784c1625d1a4067ca0f32c602db0a90))
- **FIX**: Tolerate unexpected model metadata ([#843](https://github.com/davidmigloz/ai_clients_dart/issues/843)). ([8476f9a5](https://github.com/davidmigloz/ai_clients_dart/commit/8476f9a58c349482091cfb52a6f559aa41683aa2))
- **FIX**: Reject unexpected fields in tool arguments in the city examples ([#841](https://github.com/davidmigloz/ai_clients_dart/issues/841)). ([996576f1](https://github.com/davidmigloz/ai_clients_dart/commit/996576f16af6cda37d0d89ea1b3aa7c53f386280))
- **DOCS**: Handle missing error messages in the Realtime example ([#908](https://github.com/davidmigloz/ai_clients_dart/issues/908)). ([35014624](https://github.com/davidmigloz/ai_clients_dart/commit/35014624a8fa0d321e640facec5f6e04544cafa8))
- **CHORE**: Update the HTTP/2 benchmarks to 3.2.1 ([#732](https://github.com/davidmigloz/ai_clients_dart/issues/732)). ([f1fa05ad](https://github.com/davidmigloz/ai_clients_dart/commit/f1fa05ad01967ec3c7f3439fcb543a3bd2951998))
- **CHORE**: Update the OpenAI API specification used for validation ([#825](https://github.com/davidmigloz/ai_clients_dart/issues/825)) ([#771](https://github.com/davidmigloz/ai_clients_dart/issues/771)). ([04752520](https://github.com/davidmigloz/ai_clients_dart/commit/04752520cd901402f6acbbd5a4a2304589d7523d))

## 14.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.
> Update exhaustive switches and Responses overrides. Check for null before reading tool item IDs and incomplete response reasons.

You can now ask [GPT-6.3 Astra](https://openai.com/index/introducing-gpt-6-3-astra/) questions about a video through the Responses API. Use the [file ID of an uploaded video](https://github.com/davidmigloz/ai_clients_dart/blob/openai_dart-v14.0.0/packages/openai_dart/example/responses_video_example.dart), or keep the video local and send only the frames and audio Astra requests. Astra also supports audio input and persistent reasoning with a hosted clock.

### OpenAI-compatible APIs

- **Chat Completions**. Read the original finish reason with `finishReasonValue` in buffered and streamed responses. You can distinguish xAI’s `sensitive`, DeepSeek’s `insufficient_system_resource`, and OpenRouter’s `error` even when the enum reports `unknown`.
- **Model discovery**. Read provider fields such as Mistral’s `capabilities` from `model.additionalProperties` without a separate request to `/models`.
- **Responses**. Pass provider options through `extraBody`, as you can with Chat Completions. When you replay output, the client preserves unfamiliar fields, explicit nulls, and unknown item types.
- **Speech**. Use `client.audio.speech.createWithResponse` to get the audio bytes and the server’s `Content-Type` in one call.

### Commits

- **BREAKING** **FEAT**: Manage project keys, spending limits, email alerts, and custom HTTPS storage ([#717](https://github.com/davidmigloz/ai_clients_dart/issues/717)). ([ca0398b3](https://github.com/davidmigloz/ai_clients_dart/commit/ca0398b34520721c78076cf08fb6868fd1f4f3c0))
- **BREAKING** **FIX**: Redact stream diagnostics and throw `FormatException` for invalid event field types ([#718](https://github.com/davidmigloz/ai_clients_dart/issues/718)). ([4b0d9f9e](https://github.com/davidmigloz/ai_clients_dart/commit/4b0d9f9e9bfcf1c271f27ff9e15bf7167c2ea042))
- **BREAKING** **FEAT**: Handle expired Agent sessions and supply detailed history when creating a session ([#716](https://github.com/davidmigloz/ai_clients_dart/issues/716)). ([7d4f4a56](https://github.com/davidmigloz/ai_clients_dart/commit/7d4f4a56b61f50825eb68d5c1d86ef1bd103ed83))
- **BREAKING** **FEAT**: Subscribe to health alerts and report organization costs and completions ([#715](https://github.com/davidmigloz/ai_clients_dart/issues/715)). ([99d89814](https://github.com/davidmigloz/ai_clients_dart/commit/99d898142e5d7536d42e1439c497d21c5a756974))
- **BREAKING** **FEAT**: Pause and resume Live sessions and configure SIP audio codecs ([#714](https://github.com/davidmigloz/ai_clients_dart/issues/714)). ([4f563070](https://github.com/davidmigloz/ai_clients_dart/commit/4f563070a3f519a998da905c18971f90ba3c8012))
- **BREAKING** **FEAT**: Configure compaction tools and reasoning, and decode text and image search results ([#713](https://github.com/davidmigloz/ai_clients_dart/issues/713)). ([62a025c4](https://github.com/davidmigloz/ai_clients_dart/commit/62a025c48edc5ffa22676b673b71de861a4411d9))
- **BREAKING** **FEAT**: Give Agents access to history and memory stores ([#712](https://github.com/davidmigloz/ai_clients_dart/issues/712)). ([ad12ea1a](https://github.com/davidmigloz/ai_clients_dart/commit/ad12ea1a609f77b073807069cef05de14f2d7143))
- **BREAKING** **FEAT**: Set a deadline and use a hosted clock for persistent reasoning with GPT-6.3 Astra ([#711](https://github.com/davidmigloz/ai_clients_dart/issues/711)). ([2a0c4148](https://github.com/davidmigloz/ai_clients_dart/commit/2a0c414865012b50c9f21dc88707afc1cf56f437))
- **BREAKING** **FEAT**: Inspect uploaded and local videos with the Responses video tool ([#710](https://github.com/davidmigloz/ai_clients_dart/issues/710)). ([1fc74645](https://github.com/davidmigloz/ai_clients_dart/commit/1fc7464539b8e8d62c63205d6dd5b5c6749bfcdf))
- **BREAKING** **FEAT**: Send audio clips and manage temporary audio buffers over WebSockets ([#707](https://github.com/davidmigloz/ai_clients_dart/issues/707)). ([8e2c6057](https://github.com/davidmigloz/ai_clients_dart/commit/8e2c60573a413c1a98b6de537e56505c4ff4b95a))
- **BREAKING** **FEAT**: Preserve provider data, Chat annotations, and speech headers, and handle cancelled Responses ([#691](https://github.com/davidmigloz/ai_clients_dart/issues/691)). ([6b11fb56](https://github.com/davidmigloz/ai_clients_dart/commit/6b11fb568ff08e0a88f9821e9e3ca694cf7a6215))
- **FEAT**: Manage organization policies and project watermarking settings ([#709](https://github.com/davidmigloz/ai_clients_dart/issues/709)). ([0cc61631](https://github.com/davidmigloz/ai_clients_dart/commit/0cc61631d480ad1ee0f0720f6e7ced86102922b0))
- **FEAT**: Read the model ID used for image generation and edits ([#708](https://github.com/davidmigloz/ai_clients_dart/issues/708)). ([5a4c7bf9](https://github.com/davidmigloz/ai_clients_dart/commit/5a4c7bf9fe1d72f76cad6bd4ff2f100a37577174))
- **CHORE**: Update the December API specification and examples ([#719](https://github.com/davidmigloz/ai_clients_dart/issues/719)). ([9b378788](https://github.com/davidmigloz/ai_clients_dart/commit/9b3787880dd3b863109d28c3bf9dee6d81b5485b))
- **CHORE**: Test HTTP/2 connection reuse and flow control with `http2` 3.2.0 ([#592](https://github.com/davidmigloz/ai_clients_dart/issues/592)). ([cf42f639](https://github.com/davidmigloz/ai_clients_dart/commit/cf42f6398d29d524e187f0c3630bc5f2d280b8f5))

## 13.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.
> Check custom resource overrides and exhaustive switches for new parameters and cases. Responses cache options and conversation image calls use new enum types.

Responses adds a 12-hour cache TTL and [discounted background completion windows](https://developers.openai.com/api/docs/guides/background#use-discounted-completion-windows). [GPT Image 2.6](https://developers.openai.com/api/docs/guides/image-generation#gpt-image-26) adds GIF and SVG output. Agent sessions report spending pauses and MCP approvals, and Live can delegate to Responses.

- **BREAKING** **FEAT**: Add regional routes and permanent spend errors ([#589](https://github.com/davidmigloz/ai_clients_dart/issues/589)). ([9686a9ef](https://github.com/davidmigloz/ai_clients_dart/commit/9686a9ef8fdf5e65004b6e5f5ffee6d30d5d8900))
- **BREAKING** **FEAT**: Add project service tiers and OCI keys ([#587](https://github.com/davidmigloz/ai_clients_dart/issues/587)). ([d955dd02](https://github.com/davidmigloz/ai_clients_dart/commit/d955dd02058ae2ee19fcb586ee6783ab3debf80b))
- **BREAKING** **FEAT**: Align Live MCP delegation and WebRTC activation ([#586](https://github.com/davidmigloz/ai_clients_dart/issues/586)). ([d7bc1460](https://github.com/davidmigloz/ai_clients_dart/commit/d7bc1460db56fa989d9f94814022d2a304b909b2))
- **BREAKING** **FEAT**: Add Agent async tools and MCP approvals ([#585](https://github.com/davidmigloz/ai_clients_dart/issues/585)). ([dfe2868d](https://github.com/davidmigloz/ai_clients_dart/commit/dfe2868d1b2964fdffd19852d95b88e48af76b36))
- **BREAKING** **FEAT**: Add Agent session budgets and stream controls ([#584](https://github.com/davidmigloz/ai_clients_dart/issues/584)). ([92b55f04](https://github.com/davidmigloz/ai_clients_dart/commit/92b55f042c1d0cee6ac2d08c2a84b056ff316ba1))
- **BREAKING** **FEAT**: Decode image classifier moderation results ([#583](https://github.com/davidmigloz/ai_clients_dart/issues/583)). ([f651b8c0](https://github.com/davidmigloz/ai_clients_dart/commit/f651b8c082ec9986e03043e039a02210ad6a8851))
- **BREAKING** **FEAT**: Add GPT Image 2.6 formats and context controls ([#582](https://github.com/davidmigloz/ai_clients_dart/issues/582)). ([0c1c59f2](https://github.com/davidmigloz/ai_clients_dart/commit/0c1c59f2b476fdc84f5028c4943b97500d70122e))
- **BREAKING** **FEAT**: Add Responses background windows and cache TTLs ([#581](https://github.com/davidmigloz/ai_clients_dart/issues/581)). ([9a2078c8](https://github.com/davidmigloz/ai_clients_dart/commit/9a2078c8621c6781f9c49fc3ee572a9a4820e3f7))
- **BREAKING** **FEAT**: Support extraBody on Chat Completions ([#567](https://github.com/davidmigloz/ai_clients_dart/issues/567)). ([0770be9f](https://github.com/davidmigloz/ai_clients_dart/commit/0770be9fc76b56fbf3528d5ba7f3f276e18877be))
- **FEAT**: Manage workload identity federation ([#588](https://github.com/davidmigloz/ai_clients_dart/issues/588)). ([c821b492](https://github.com/davidmigloz/ai_clients_dart/commit/c821b49270c7f1695502c5c9c862f75df18aab6b))
- **DOCS**: Verify and close November API alignment ([#591](https://github.com/davidmigloz/ai_clients_dart/issues/591)). ([f0896e9c](https://github.com/davidmigloz/ai_clients_dart/commit/f0896e9c907b63607d0c1de6f42e423570837692))

## 12.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds multimodal questions and caching for [Decisions GA](https://developers.openai.com/api/docs/guides/decisions), typed reasoning replay and native MCP output, bounded [Responses WebSocket sessions](https://developers.openai.com/api/docs/guides/websocket-mode), Vertex Responses and regional routing.

Adds Agent settings, automations, environment webhooks, recovery, local function dispatch, validated results and file/artifact helpers, plus audio controls and opt-in WebSocket recovery for Live and Realtime.

Use the Migration Guide to update exhaustive switches and callers that use image/MCP types, nullable errors/search URLs, reasoning data, and Realtime delta/recovery options.

- **BREAKING** **FIX**: Align Live cache TTLs and search URLs ([#464](https://github.com/davidmigloz/ai_clients_dart/issues/464)). ([62f0f208](https://github.com/davidmigloz/ai_clients_dart/commit/62f0f20865b2ad5f94a5743178836019fc1cd33b))
- **BREAKING** **FEAT**: Add image safety markup and tool failures ([#458](https://github.com/davidmigloz/ai_clients_dart/issues/458)). ([6f08922b](https://github.com/davidmigloz/ai_clients_dart/commit/6f08922b4e4a40fcaa93d1f55d4ddf78f9fa283a))
- **BREAKING** **FEAT**: Add environment webhook notifications ([#456](https://github.com/davidmigloz/ai_clients_dart/issues/456)). ([7c811520](https://github.com/davidmigloz/ai_clients_dart/commit/7c8115209e7a0fab1ea0512b583a649b185a474b))
- **BREAKING** **FEAT**: Add runtime configuration snapshots. ([091972d4](https://github.com/davidmigloz/ai_clients_dart/commit/091972d402430b03daf4840faed4c445131649db))
- **BREAKING** **FEAT**: Add Agent context and review settings. ([aa8867cc](https://github.com/davidmigloz/ai_clients_dart/commit/aa8867ccaab68bba254b99272861c74c7bb0e954))
- **BREAKING** **FEAT**: Add Realtime input and audio controls ([#452](https://github.com/davidmigloz/ai_clients_dart/issues/452)). ([ebd626a2](https://github.com/davidmigloz/ai_clients_dart/commit/ebd626a2a7e39ba37493162ac9677ef4670da754))
- **BREAKING** **FEAT**: Add named custom tool choices ([#451](https://github.com/davidmigloz/ai_clients_dart/issues/451)). ([52cceefb](https://github.com/davidmigloz/ai_clients_dart/commit/52cceefbd87b55d89fd16331af28874c2acd65a5))
- **BREAKING** **FEAT**: Add Live audio fixtures and SIP DTMF ([#450](https://github.com/davidmigloz/ai_clients_dart/issues/450)). ([532a43e9](https://github.com/davidmigloz/ai_clients_dart/commit/532a43e9fb3094f026571636c3b017fc4a4272fd))
- **BREAKING** **FEAT**: Integrate Decisions with Live sessions ([#449](https://github.com/davidmigloz/ai_clients_dart/issues/449)). ([6e1e5313](https://github.com/davidmigloz/ai_clients_dart/commit/6e1e5313ae5bb24b5f61443acc8f69ce19f051e7))
- **BREAKING** **FEAT**: Add voice WebSocket recovery ([#446](https://github.com/davidmigloz/ai_clients_dart/issues/446)). ([a8d35249](https://github.com/davidmigloz/ai_clients_dart/commit/a8d35249d702140f4a95d733bfcc94baad97528a))
- **BREAKING** **FEAT**: Add typed reasoning replay ([#444](https://github.com/davidmigloz/ai_clients_dart/issues/444)). ([ceca52b8](https://github.com/davidmigloz/ai_clients_dart/commit/ceca52b8dff7fd193eb8886e0dff7cb9b68b79b6))
- **BREAKING** **FIX**: Decode native MCP response output items ([#443](https://github.com/davidmigloz/ai_clients_dart/issues/443)). ([eed64e89](https://github.com/davidmigloz/ai_clients_dart/commit/eed64e89576f9d977fb0cf7728d766cf898f079a))
- **BREAKING** **FIX**: Correct Responses image tool option types ([#436](https://github.com/davidmigloz/ai_clients_dart/issues/436)). ([35e2d435](https://github.com/davidmigloz/ai_clients_dart/commit/35e2d435bbe7f35ac40078b22c105c56c068fe23))
- **BREAKING** **FEAT**: Add cache TTL overrides and hosted tool usage ([#440](https://github.com/davidmigloz/ai_clients_dart/issues/440)). ([5061f42c](https://github.com/davidmigloz/ai_clients_dart/commit/5061f42cce2495e10bced8ac56090b506c59e513))
- **BREAKING** **FEAT**: Support Decisions GA inputs and caching ([#435](https://github.com/davidmigloz/ai_clients_dart/issues/435)). ([d7ef952f](https://github.com/davidmigloz/ai_clients_dart/commit/d7ef952f189fed842e309b47e1b0c818ab0d8512))
- **FEAT**: Add Agent file and artifact helpers ([#467](https://github.com/davidmigloz/ai_clients_dart/issues/467)). ([cc01bb59](https://github.com/davidmigloz/ai_clients_dart/commit/cc01bb596f600ba6adc036bf908fc5f3c540c7d8))
- **FEAT**: Collect and validate completed Agent results ([#466](https://github.com/davidmigloz/ai_clients_dart/issues/466)). ([223810a4](https://github.com/davidmigloz/ai_clients_dart/commit/223810a4cc96bc8167a4ae5d7ac4dc3e5250e393))
- **FEAT**: Add opt-in Agent function dispatch ([#465](https://github.com/davidmigloz/ai_clients_dart/issues/465)). ([d3dd201d](https://github.com/davidmigloz/ai_clients_dart/commit/d3dd201da7a0b0882eb98818cabb3d97f12ce8df))
- **FEAT**: Add lazy idle-session run observation ([#463](https://github.com/davidmigloz/ai_clients_dart/issues/463)). ([6c86883c](https://github.com/davidmigloz/ai_clients_dart/commit/6c86883c1b5501e008597fb309eae2ffb62c2291))
- **FEAT**: Add Vertex Responses and regional routing ([#460](https://github.com/davidmigloz/ai_clients_dart/issues/460)). ([45c92a72](https://github.com/davidmigloz/ai_clients_dart/commit/45c92a720bbbf9967b680d475a36b21379c381ae))
- **FEAT**: Add session recovery and browser workflows ([#459](https://github.com/davidmigloz/ai_clients_dart/issues/459)). ([29d2273f](https://github.com/davidmigloz/ai_clients_dart/commit/29d2273fb0e4fc8ecac348b1006911aaece106ff))
- **FEAT**: Add isolated Admin keys storage and usage APIs ([#457](https://github.com/davidmigloz/ai_clients_dart/issues/457)). ([fb211b05](https://github.com/davidmigloz/ai_clients_dart/commit/fb211b05590e68761c0866cb766771e879f4df8a))
- **FEAT**: Add Agent automations and invocations. ([cb68105f](https://github.com/davidmigloz/ai_clients_dart/commit/cb68105f33747ee9f78a88e9018b5cdac537e006))
- **FEAT**: Create prompt voices and delete saved voices ([#448](https://github.com/davidmigloz/ai_clients_dart/issues/448)). ([9a83b911](https://github.com/davidmigloz/ai_clients_dart/commit/9a83b911351b2985a0ce1fe045ed4731c724831b))
- **FEAT**: Add bounded Responses WebSocket sessions ([#442](https://github.com/davidmigloz/ai_clients_dart/issues/442)). ([b7b26957](https://github.com/davidmigloz/ai_clients_dart/commit/b7b26957b0aa24cca5aeaabb335afb140e1a1e45))
- **FIX**: Validate Live image replay errors ([#462](https://github.com/davidmigloz/ai_clients_dart/issues/462)). ([6fc4fc0a](https://github.com/davidmigloz/ai_clients_dart/commit/6fc4fc0a5a2f27d823ff169539af83b552a484b8))
- **FIX**: Propagate streaming request cancellation ([#439](https://github.com/davidmigloz/ai_clients_dart/issues/439)). ([bf50eb8d](https://github.com/davidmigloz/ai_clients_dart/commit/bf50eb8dfe946060c78f51e24e15aeab2b685fbe))
- **FIX**: Support computer-use Responses input items ([#430](https://github.com/davidmigloz/ai_clients_dart/issues/430)). ([6f72c9ba](https://github.com/davidmigloz/ai_clients_dart/commit/6f72c9ba75db30820f6b74c2f1d831afcc92b8c1))
- **DOCS**: Close verified October API alignment ([#469](https://github.com/davidmigloz/ai_clients_dart/issues/469)). ([c64ff1a1](https://github.com/davidmigloz/ai_clients_dart/commit/c64ff1a197461edb65ab7733b66608975a114874))

## 11.0.1

Simplified the README with collapsible usage topics, common Responses API examples first, and an updated example index.

- **FIX**: Support collapsible README topics and simplify OpenAI docs ([#409](https://github.com/davidmigloz/ai_clients_dart/issues/409)). ([d5b5db9a](https://github.com/davidmigloz/ai_clients_dart/commit/d5b5db9ac4e4ad900f5b5cd9898440eb2c386883))

## 11.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

### What changed

This release adds typed [Decisions](https://developers.openai.com/api/docs/guides/decisions), persistent [Responses WebSockets](https://developers.openai.com/api/docs/guides/websocket-mode), Live sessions, signed webhooks and Safety retrieval, plus the core saved-agent, durable-session, hosted-environment and Vault workflows. It also corrects request/response contracts across containers, caching, Chat audio, tools and file audio, so applications must review the migration guidance for the APIs they use. The minimum Dart SDK remains 3.12; existing HTTP/SSE and Realtime entry points remain available.

### Decisions: classification and scoring

Use `client.decisions.create(...)` to ask multiple typed questions about shared input and receive ordered predicate, choice, score or refusal answers. Inputs can be text, inline image bytes/data URLs, or publicly accessible HTTP(S) image references; string and boolean choices remain distinct, and scores can be fractional. Image references are preserved without a client-side download or normalization; the service checks validity and accessibility.

Responses expose cache-write usage for this workflow. Decisions have no model-event streaming mode, and tools, file IDs and audio are outside the supported input shape. See the [Decisions example](example/decisions_example.dart) and [remote/inline image example](example/decision_image_urls_example.dart).

### Responses: persistent connections and explicit orchestration

`client.responses.connect()` opens a persistent WebSocket connection with a default lane and named `streamId` lanes. Applications can warm state, continue from an actual returned response ID, interleave lane-aware events and await explicit connection cleanup. `streamId` selects routing; `previousResponseId` selects ancestry. Existing HTTP and SSE calls continue to work.

[Mid-turn steering](https://developers.openai.com/api/docs/guides/steering) sends corrections with typed accepted/pending/failed acknowledgments. Beta tool-result injection returns developer-owned results and distinguishes committed from uncommitted outcomes. Opt-in recovery requires a preparation callback, refreshes authentication and queues only newly unsent frames within a bounded UTF-8 byte budget; submitted or attempted work is never automatically replayed. The application remains responsible for deciding how to continue work whose outcome is unknown.

Native connections support configured authentication headers. Browser connections require an explicit headerless configuration and an authenticated backend WebSocket proxy because browsers cannot send custom handshake headers. Examples cover [persistent connections](example/responses_websocket_example.dart), [steering](example/responses_steering_example.dart), [recovery](example/responses_recovery_example.dart) and [multi-agent injection](example/responses_injection_example.dart).

### Responses tools, reasoning and cache controls

[Async function/custom tools](https://developers.openai.com/api/docs/guides/async-tool-calling) retain their execution flags and call metadata through returned calls, streams, conversations and replay. Typed custom-call input supports faithful continuation. [Reasoning configuration updates](https://developers.openai.com/api/docs/guides/reasoning#change-reasoning-mid-conversation) change subsequent effort through input history while keeping request-level settings stable.

GA web search becomes the default for the web-search factories, with domain filters, external-access settings, result budgets, image controls and exact includes. Explicit preview tools retain their wire values; use an explicit preview type if the application depends on preview behavior. Hosted, local and existing-container shell configurations gain typed calls/results, skills, writable replay models and command/output stream events with independent stdout/stderr fragments.

Compaction-in-progress events now have a typed variant. Access-program selection and effective response metadata are exposed without changing omitted-field behavior. Tool-search records preserve arbitrary returned arguments and nullable hosted IDs, while writable definitions and returned records enforce their separate contracts.

Responses cache options add prewarming/comparison controls and typed diagnostics; Chat and compaction retain their narrower options type. `PromptCacheRetention.inMemory` now serializes as `in_memory`, while legacy `in-memory` input remains readable. Retention and TTL describe different policies and are not interchangeable. See the [cache example](example/prompt_cache_example.dart) and the migration guide for the Responses options type change.

### Chat, images and container correctness

Chat completions now preserve audio output, replay assistant audio by ID, and accumulate audio fragments independently per choice. Detailed cache-write, image and text token counters survive ordinary and usage-only stream responses. Obfuscation remains metadata and does not enter accumulated output. Value equality, hashing and copies include the documented fields, so same-ID snapshots can compare differently when their contents differ.

Image generation and multipart image editing now require an explicit model, including their streaming variants. Raw model IDs remain supported; JSON image editing retains its separate optional-model/server-default contract. Container memory uses typed `1g`/`4g`/`16g`/`64g` values, network allowlists use `allowed_domains`, creation requires a name, and returned expiration/network information has distinct response types. Collection-bearing container models own immutable snapshots.

Structured permanent billing/spend/quota failures stop automatic replay. Valid server retry hints are minimum delays; a hint beyond the automatic wait bound returns the original error instead of retrying early. Transient/unknown-provider 429 behavior remains available. The [retry example](example/retry_guidance_example.dart) demonstrates the behavior locally.

### Speech, file audio, custom voices and Live

Speech supports instructions, typed named/custom voice references and built-in voice conveniences, plus raw byte streaming and typed SSE audio/usage alongside buffered generation. Chat voices use the same `AudioVoice` interface, with marin/cedar and AAC conveniences; Chat `pcm16` remains distinct from Speech `pcm`.

File-audio requests/responses retain strict parsing and immutable collection snapshots. Buffered methods support cancellation, and translation has explicit verbose and raw-output methods that preserve subtitle whitespace. Collection/byte/JSON-bearing constructors lose `const`; scalar-only constructors remain const. Voice-consent CRUD and custom voice creation preserve original recordings, enforce the documented limits and protect private sample/consent data in automatic diagnostics. Custom voice use still depends on service eligibility and permissions; the client does not provide microphone capture or invent consent.

`client.live.sessions` adds HTTP signaling and explicit WebRTC/SIP call controls, recording downloads and REST forks. Primary and sideband WebSockets expose typed events and role-safe commands. Stored-session forks use a separate connection, transcript helpers group captions with SDK timing semantics, and typed media data channels borrow caller media. Application task restoration, tool execution and media/hardware ownership remain explicit; forks do not automatically replay audio or side effects. See the [README Live workflows](README.md#how-do-i-signal-live-sessions-and-control-calls).

### Signed webhooks, Safety and monitoring

Verify original webhook strings/bytes locally through the standalone verifier or `client.webhooks`, without an API key or HTTP request. The parser covers 26 published received event variants and preserves future event/metadata JSON. Project endpoint management includes CRUD, rotation, testing and event-type discovery; revealed signing secrets remain caller-readable while built-in diagnostics redact them.

`client.safety` retrieves project alerts and organization cases referenced by verified notifications, including nullable detailed explanations. Shared monitoring details survive HTTP failures, failed Responses and WebSocket errors without changing the original failure or triggering continuation. Canonical SSE errors serialize as flat nullable fields, with documented legacy input compatibility. These are retrieval and inspection APIs, not automatic remediation workflows.

### Agents, durable sessions, environments and Vaults

`client.agents` provides saved-agent CRUD with persisted function, MCP, web-search and computer-use configuration. Durable sessions support JSON/SSE creation, persistent typed observation and explicit submission of messages, function results, browser approvals and cancellation. HTTP acceptance, observer closure and execution completion remain distinct. Root-session items, turns and turn items are readable; currently published OTLP traces use root-turn pagination. Subagent inspection and child history keep coordinator and child timelines separate, including closed children that resume.

Hosted environments can be prewarmed from reusable templates. File methods copy Files API references or bounded inline bytes into connected environments and page live workspace files; session artifacts are separately published immutable snapshots that can be downloaded incrementally, including after environment expiry. Inline configuration limits are 5 MiB per decoded file and 10 MiB per configuration.

`client.vaults` provides Vault CRUD and write-only credential creation/rotation, with safe returned authentication metadata. Secret writes and readable metadata use distinct models. No local function executor, automatic session runner/result collector, portable file convenience layer or environment-lifecycle webhook helper is added in this release. The implemented core HTTP operations remain usable directly, and the [README](README.md#how-do-i-save-and-update-an-agent-configuration) contains offline workflows.

### Compatibility and upgrade priorities

Upgrade the dependency to `openai_dart: ^11.0.0`, then run the analyzer and application tests. The [v10.x → v11.0.0 migration guide](MIGRATION.md#migrating-from-v10x-to-v1100) preserves detailed before/after examples for every reviewed contract correction, including:

- Required explicit image models, container names and returned nullable fields.
- Typed/open audio voices, nullable translation task/annotations/error fields, and explicit raw/verbose translation output methods.
- The Responses cache-options type split and canonical cache-retention spelling.
- GA web-search default selection, complete shell/tool-search returned contracts and request replay boundaries.
- New sealed variants for custom-call inputs, reasoning-update items, compaction, steering and injection; update exhaustive switches rather than treating these known events as unknown fallbacks.
- Immutable collection-bearing models, wider value equality/hash contracts, stricter malformed-known JSON rejection and changed retry timing/classification.

HTTP/2 adoption is **deferred**. The local evaluation demonstrated concurrent connection savings, but cancellation, buffering/backpressure and repeated SSE compatibility blocked a general recommendation; it did not change the production transport or demonstrate faster OpenAI inference. Follow-up [#408](https://github.com/davidmigloz/ai_clients_dart/issues/408) waits for released fixes and runtime evidence. Deferred Agents conveniences, Admin/legacy parity and runtime configuration changes also remain outside this release; completing the bounded milestone is not a claim of full API/SDK parity.

### Commits

- **BREAKING** **FEAT**: add speech voices and byte/SSE streaming ([#374](https://github.com/davidmigloz/ai_clients_dart/issues/374)). ([f76a2e8c](https://github.com/davidmigloz/ai_clients_dart/commit/f76a2e8cbb8de0469310c4c0c0f31fc1ad13bbeb))
- **BREAKING** **FEAT**: add beta WebSocket tool-result injection ([#356](https://github.com/davidmigloz/ai_clients_dart/issues/356)). ([1e63d6b9](https://github.com/davidmigloz/ai_clients_dart/commit/1e63d6b93bdf0028eb6925d45371b1f36deb5d7b))
- **BREAKING** **FEAT**: add mid-turn Responses steering ([#354](https://github.com/davidmigloz/ai_clients_dart/issues/354)). ([eeaa8e7b](https://github.com/davidmigloz/ai_clients_dart/commit/eeaa8e7b1b8e821fc518287167c5fb06b549cdd8))
- **BREAKING** **FEAT**: add persistent Responses WebSocket transport ([#353](https://github.com/davidmigloz/ai_clients_dart/issues/353)). ([b1c7b023](https://github.com/davidmigloz/ai_clients_dart/commit/b1c7b0238921b25be1f3592f5f4b1cd9cc2479d6))
- **BREAKING** **FEAT**: add typed compaction progress events ([#350](https://github.com/davidmigloz/ai_clients_dart/issues/350)). ([4110c174](https://github.com/davidmigloz/ai_clients_dart/commit/4110c174b6b84947cd609f59a0104cacc8b6373c))
- **BREAKING** **FEAT**: add hosted shell, replay and stream events ([#349](https://github.com/davidmigloz/ai_clients_dart/issues/349)). ([9e0b572b](https://github.com/davidmigloz/ai_clients_dart/commit/9e0b572b823f70056401e4bcdc87a1d716a62d11))
- **BREAKING** **FEAT**: add GA web search controls and results ([#348](https://github.com/davidmigloz/ai_clients_dart/issues/348)). ([43b826f3](https://github.com/davidmigloz/ai_clients_dart/commit/43b826f31c0629f588861a867ff9b997c63ec58e))
- **BREAKING** **FEAT**: add persistent reasoning updates ([#347](https://github.com/davidmigloz/ai_clients_dart/issues/347)). ([6b0a66f3](https://github.com/davidmigloz/ai_clients_dart/commit/6b0a66f32d0cc2384d909f4e86f25237fb7cd11a))
- **BREAKING** **FEAT**: support async function and custom tools ([#346](https://github.com/davidmigloz/ai_clients_dart/issues/346)). ([433cca33](https://github.com/davidmigloz/ai_clients_dart/commit/433cca3317abc4f1eabc89885798fb33f3a80065))
- **BREAKING** **FEAT**: support Chat audio output, replay, and streams ([#331](https://github.com/davidmigloz/ai_clients_dart/issues/331)). ([82232226](https://github.com/davidmigloz/ai_clients_dart/commit/82232226ec94ba7d37080f8a1b792ff86252e503))
- **BREAKING** **FEAT**: preserve Chat usage and stream obfuscation ([#330](https://github.com/davidmigloz/ai_clients_dart/issues/330)). ([c65f3e96](https://github.com/davidmigloz/ai_clients_dart/commit/c65f3e96a91d4a4045068bb31f1197bb2f011f3d))
- **BREAKING** **FEAT**: add cache controls and diagnostics ([#329](https://github.com/davidmigloz/ai_clients_dart/issues/329)). ([7da31335](https://github.com/davidmigloz/ai_clients_dart/commit/7da3133539b1e60cdd2a2fbaedbad566cbb6f764))
- **BREAKING** **FIX**: correct Chat voices and file audio contracts ([#375](https://github.com/davidmigloz/ai_clients_dart/issues/375)). ([98e67ac9](https://github.com/davidmigloz/ai_clients_dart/commit/98e67ac93bc524a6a40a49ffb04a3c38c00f89ec))
- **BREAKING** **FIX**: preserve monitoring errors and flat SSE ([#365](https://github.com/davidmigloz/ai_clients_dart/issues/365)). ([fca1a3f4](https://github.com/davidmigloz/ai_clients_dart/commit/fca1a3f4e453d88caed9ffa573d4ec665126c3cb))
- **BREAKING** **FIX**: preserve tool-search calls and definitions ([#352](https://github.com/davidmigloz/ai_clients_dart/issues/352)). ([9944b421](https://github.com/davidmigloz/ai_clients_dart/commit/9944b421e7bad565e0be20bc04e314e4571dd50e))
- **BREAKING** **FIX**: require generation and multipart image models ([#333](https://github.com/davidmigloz/ai_clients_dart/issues/333)). ([5eae6db7](https://github.com/davidmigloz/ai_clients_dart/commit/5eae6db755775d904cfe19df3f22e1bd26dedb73))
- **BREAKING** **FIX**: honor quota failures and server retry hints ([#332](https://github.com/davidmigloz/ai_clients_dart/issues/332)). ([aa6ebfaa](https://github.com/davidmigloz/ai_clients_dart/commit/aa6ebfaaa34192fa18985d5816cd846bd3dfbe95))
- **BREAKING** **FIX**: correct container configuration contracts ([#327](https://github.com/davidmigloz/ai_clients_dart/issues/327)). ([d92ab258](https://github.com/davidmigloz/ai_clients_dart/commit/d92ab258243f74390ac1e1111b7fc7032648771f))
- **FEAT**: add subagent inspection and history ([#406](https://github.com/davidmigloz/ai_clients_dart/issues/406)). ([750a4f45](https://github.com/davidmigloz/ai_clients_dart/commit/750a4f4582ebd5dc2e3e568c26bd708bd5fc33ae))
- **FEAT**: add environment files and session artifacts ([#405](https://github.com/davidmigloz/ai_clients_dart/issues/405)). ([7fcfb3f7](https://github.com/davidmigloz/ai_clients_dart/commit/7fcfb3f797347e16165f14eabd6381fc5c3ca07b))
- **FEAT**: add hosted environments and templates ([#404](https://github.com/davidmigloz/ai_clients_dart/issues/404)). ([435b4cf0](https://github.com/davidmigloz/ai_clients_dart/commit/435b4cf04155b665ebe8a8a6909dc8bce364a49b))
- **FEAT**: add Vaults and write-only credentials ([#403](https://github.com/davidmigloz/ai_clients_dart/issues/403)). ([9a31d51d](https://github.com/davidmigloz/ai_clients_dart/commit/9a31d51ddaf59f4a415cdea08c914accd5f255dd))
- **FEAT**: add session history and OTLP traces ([#402](https://github.com/davidmigloz/ai_clients_dart/issues/402)). ([c3a31911](https://github.com/davidmigloz/ai_clients_dart/commit/c3a3191121f3c32b760189801cb6ecb0cfe69753))
- **FEAT**: add durable sessions and raw event streams ([#401](https://github.com/davidmigloz/ai_clients_dart/issues/401)). ([7893afa2](https://github.com/davidmigloz/ai_clients_dart/commit/7893afa2ab07014dbeddd19e4bc017b5d6e507c2))
- **FEAT**: add saved agent CRUD and configuration ([#400](https://github.com/davidmigloz/ai_clients_dart/issues/400)). ([c1df2019](https://github.com/davidmigloz/ai_clients_dart/commit/c1df20199dd450c80a7ecb8ae65eb74f6afeb184))
- **FEAT**: expose Safety alert explanations ([#384](https://github.com/davidmigloz/ai_clients_dart/issues/384)). ([08f9594d](https://github.com/davidmigloz/ai_clients_dart/commit/08f9594dc73703e521aae4cb070a0be34509642a))
- **FEAT**: accept HTTP(S) Decisions image URLs ([#383](https://github.com/davidmigloz/ai_clients_dart/issues/383)). ([bc89ad9a](https://github.com/davidmigloz/ai_clients_dart/commit/bc89ad9a8fb79d889e7945030fa9f6524d73d781))
- **FEAT**: add Live forks and transcript helpers ([#380](https://github.com/davidmigloz/ai_clients_dart/issues/380)). ([a7907e4d](https://github.com/davidmigloz/ai_clients_dart/commit/a7907e4dc747190cc6ec36ede27b53fda9acb1c5))
- **FEAT**: add primary and sideband Live WebSockets ([#379](https://github.com/davidmigloz/ai_clients_dart/issues/379)). ([d00ee5cf](https://github.com/davidmigloz/ai_clients_dart/commit/d00ee5cfc4a61df04b4e7c59c6ea4e8e34c79648))
- **FEAT**: Live HTTP sessions and call controls ([#378](https://github.com/davidmigloz/ai_clients_dart/issues/378)). ([98b32e69](https://github.com/davidmigloz/ai_clients_dart/commit/98b32e699bd61532c948a910ad9869e91fb23a73))
- **FEAT**: add custom voice creation ([#377](https://github.com/davidmigloz/ai_clients_dart/issues/377)). ([3e2b488e](https://github.com/davidmigloz/ai_clients_dart/commit/3e2b488e896f820118b575108c50586ae08ec867))
- **FEAT**: add voice consent management ([#376](https://github.com/davidmigloz/ai_clients_dart/issues/376)). ([2856c21e](https://github.com/davidmigloz/ai_clients_dart/commit/2856c21eed697b7ec24a79e70e66800fe5ec0b79))
- **FEAT**: retrieve safety alerts and organization cases ([#364](https://github.com/davidmigloz/ai_clients_dart/issues/364)). ([a466e850](https://github.com/davidmigloz/ai_clients_dart/commit/a466e8500aae91347f9c2d004a0854c969c6e779))
- **FEAT**: manage project webhook endpoints ([#363](https://github.com/davidmigloz/ai_clients_dart/issues/363)). ([b5159171](https://github.com/davidmigloz/ai_clients_dart/commit/b5159171218e8feb9f720c5db7d1d82ea3cf1a80))
- **FEAT**: verify and parse signed webhook events ([#362](https://github.com/davidmigloz/ai_clients_dart/issues/362)). ([eea142bf](https://github.com/davidmigloz/ai_clients_dart/commit/eea142bf9b100448f5216572e4db2d50a7ad0f5b))
- **FEAT**: add opt-in Responses WebSocket recovery ([#355](https://github.com/davidmigloz/ai_clients_dart/issues/355)). ([22b8cfda](https://github.com/davidmigloz/ai_clients_dart/commit/22b8cfdace42edd8dbe54e88de0341ee2b73426a))
- **FEAT**: add Responses access-program selection ([#351](https://github.com/davidmigloz/ai_clients_dart/issues/351)). ([f5b8d085](https://github.com/davidmigloz/ai_clients_dart/commit/f5b8d0857ddbb765bea8a7b00b5fd7b28a9f8a88))
- **FEAT**: add Decisions API ([#319](https://github.com/davidmigloz/ai_clients_dart/issues/319)). ([0d852337](https://github.com/davidmigloz/ai_clients_dart/commit/0d85233700ba5f585e0a80ff1045957703e22eb4))
- **FIX**: use canonical cache retention wire values ([#328](https://github.com/davidmigloz/ai_clients_dart/issues/328)). ([6d378a0c](https://github.com/davidmigloz/ai_clients_dart/commit/6d378a0cb46c03b8c3c36fad92d13c6af7fba24c))
- **CHORE**: evaluate HTTP/2 transport compatibility ([#407](https://github.com/davidmigloz/ai_clients_dart/issues/407)). ([c23f36a8](https://github.com/davidmigloz/ai_clients_dart/commit/c23f36a8c9b9288bd9469a75198e6b1b5c8a4e08))

## 10.0.1

Fixes Responses parsing for compatible providers such as Agnes that return `prompt_tokens` and `completion_tokens`, preserving their reported counts and cached/reasoning token details. Standard Responses fields take precedence when present, and serialization continues to use standard Responses field names.

- **FIX**: Accept compatible Responses usage fields ([#315](https://github.com/davidmigloz/ai_clients_dart/issues/315)). ([62fd6bed](https://github.com/davidmigloz/ai_clients_dart/commit/62fd6bed36017e32506ca220c7caef6eed0d786f))

## 10.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds [GPT Image 2.5 Sunburst and Flare](https://openai.com/index/introducing-chatgpt-images-2-5/), including their dated snapshots, plus `xhigh`/`max` quality for image generation and editing. `ImageSize` becomes an immutable value class that accepts custom resolutions and preserves custom, transient, and future sizes in ordinary and streaming responses. Existing size constants remain available, but enum-only APIs and exhaustive size/quality switches require migration; see the [Migration Guide](MIGRATION.md).

- **BREAKING** **FEAT**: Add GPT Image 2.5 and custom image sizes ([#310](https://github.com/davidmigloz/ai_clients_dart/issues/310)). ([98908b76](https://github.com/davidmigloz/ai_clients_dart/commit/98908b76aafedd37d19796e38fc52d89b17d2c22))

## 9.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Requires Dart 3.12 or later; upgrade your Dart SDK or the Dart SDK bundled with Flutter before updating this package.

- **BREAKING** **CHORE**: Require Dart >=3.12.0 and align compatible development tooling ([#309](https://github.com/davidmigloz/ai_clients_dart/issues/309)). ([804bf19b](https://github.com/davidmigloz/ai_clients_dart/commit/804bf19b499665aebfd40344def09a74a07a814b))

## 8.1.0

`ReasoningDetail` now round-trips OpenRouter `reasoning_details` payloads exactly — explicit `null` values, nested unknown data, and ordered detail chunks all survive parsing and re-serialization, which [OpenRouter requires](https://openrouter.ai/docs/guides/best-practices/reasoning-tokens) when reasoning is replayed between requests. The type also exposes typed `id`, `format`, `index`, `summary`, and `signature` fields plus a `ReasoningDetail.withAdditionalProperties` factory for future non-reserved fields, stream accumulation retains explicitly empty reasoning arrays, and `ChatDelta` equality and hashing now account for tool calls and reasoning details.

- **FIX**: Preserve reasoning detail fidelity ([#299](https://github.com/davidmigloz/ai_clients_dart/issues/299)). ([6cc6bc03](https://github.com/davidmigloz/ai_clients_dart/commit/6cc6bc0375c2e6914d30bfdc18e27b61f62736e3))

## 8.0.1

Fixes a `LinkedHashMap` failure on Dart 3.13.2 that broke streaming multipart requests. The client added a JSON content-type header and later removed it, and `MultipartRequest.finalize()` reinserting the same case-insensitive key then threw. Streaming multipart requests now build their headers directly and add the required SSE `Accept` header, leaving the generated multipart boundary owned by `package:http`.

- **FIX**: Restore Dart 3.13 compatibility ([#293](https://github.com/davidmigloz/ai_clients_dart/issues/293)). ([9def8ac4](https://github.com/davidmigloz/ai_clients_dart/commit/9def8ac415b087b8b2f12a0a2198c1ae94bb32b3))

## 8.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds [Fast mode](https://developers.openai.com/api/docs/guides/fast-mode) (`ServiceTier.fast`, up to 2.5× faster processing, replacing Priority Processing) and a full modernization of the [GPT-Transcribe](https://developers.openai.com/api/docs/guides/transcription) generation — chunking strategy control, `logprobs`, keyword hints, multi-language input, speaker diarization, and new `createStream()`/`createDiarized()`/`createRaw()` methods on `client.audio.transcriptions`. Also adds a `client.contentProvenanceChecks` resource for detecting OpenAI C2PA and SynthID provenance signals, and syncs the pinned spec to GPT-5.6 with programmatic tool calling, explicit prompt caching, and a multi-agent Responses beta. **Breaking:** `TranscriptionResponseFormat` is renamed to `AudioResponseFormat` (a deprecated typedef keeps old code compiling), `TranslationRequest.responseFormat` now uses a dedicated `TranslationResponseFormat` enum, `TranscriptionVerboseResponse.task` is now `String?`, `InputAudioTranscriptionCompletedEvent.usage` is now a typed `TranscriptUsage?`, and multipart array fields switch to spec-correct bracket-repeated encoding. See the [Migration Guide](MIGRATION.md).

- **BREAKING** **FEAT**: Fast service tier, gpt-transcribe streaming/diarization, and content provenance checks ([#284](https://github.com/davidmigloz/ai_clients_dart/issues/284)). ([0b8d8d61](https://github.com/davidmigloz/ai_clients_dart/commit/0b8d8d619b513401e378930b4d04a1f080ef14aa))
- **FEAT**: GPT-5.6 spec sync with multi-agent Responses beta ([#281](https://github.com/davidmigloz/ai_clients_dart/issues/281)). ([e2764117](https://github.com/davidmigloz/ai_clients_dart/commit/e276411732506ea657e58c2b2a90c4412e4bce8c))

## 7.0.1

Fixes `buildUrl` collapsing repeated query keys carried by the base URL (`?k=a&k=b`) to the last value — a proxy/gateway base URL with duplicate keys now keeps all of them on every request. Single-value behavior (including Azure `api-version` handling) is unchanged.

- **FIX**: Preserve repeated base URL query params in buildUrl ([#277](https://github.com/davidmigloz/ai_clients_dart/issues/277)). ([5fff6c28](https://github.com/davidmigloz/ai_clients_dart/commit/5fff6c2897750a98733c580bd51dea99fe08a155))

## 7.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs `openai_dart` to the latest OpenAI OpenAPI spec. Adds a **reasoning context mode** — `ReasoningConfig.context` (new `ReasoningContext` enum: `auto`/`currentTurn`/`allTurns`) controls which reasoning items are rendered back to the model on later turns, and the effective mode is now surfaced on the response (which also carries `reasoning` + `truncation`, so it's no longer silently dropped). Also adds [MCP Secure Tunnel and connector](https://platform.openai.com/docs/guides/tools-remote-mcp) addressing for remote MCP tools via `McpTool.tunnelId` and `McpTool.connectorId`. **The single breaking change has limited real-world impact:** to express the spec's `server_url`/`connector_id`/`tunnel_id` one-of, `McpTool.serverUrl` is now nullable (`String?`) — existing code that always passed `serverUrl` continues to compile and behave the same; only callers that *read* `McpTool.serverUrl` must now handle `null`. See the [Migration Guide](MIGRATION.md).

- **BREAKING** **FEAT**: Reasoning context mode + MCP tunnel/connector ([#261](https://github.com/davidmigloz/ai_clients_dart/issues/261)). ([9c14d9ae](https://github.com/davidmigloz/ai_clients_dart/commit/9c14d9aeb2ddafa9b977c8685f389a20cf8fd422))

## 6.2.0

Adds support for the new [moderation scores](https://developers.openai.com/api/docs/guides/moderation#moderate-generated-content) feature on the Chat Completions and Responses APIs — pass a `moderation` object on a request to receive moderation results for both the model input and the generated output, surfaced as sealed input/output outcomes (`ChatCompletion.moderation`, `ChatStreamEvent.moderation`, `Response.moderation`) and captured by `ChatStreamAccumulator` for streaming. All new fields are additive and nullable. Also marks the image-model id constants OpenAI has [deprecated or removed](https://developers.openai.com/api/docs/deprecations) with `@Deprecated` (retained for compatibility), leaving `ImageModels.gptImage2` as the only recommended image model, and refreshes the canonical spec.

- **FEAT**: Add moderation scores and deprecate sunset image models ([#251](https://github.com/davidmigloz/ai_clients_dart/issues/251)). ([068d5a2b](https://github.com/davidmigloz/ai_clients_dart/commit/068d5a2b227895e0ea6a16fd47b40d6b15236dec))

## 6.1.0

Adds two new OpenAI Responses features from the latest spec: the `additional_tools` item — surfacing extra tool definitions mid-conversation — across the input, output, and conversation-item unions, and a `personality` style preset on the input-token-count request (`responses.inputTokens.count`), modeled as a sealed `Personality` type with `friendly`/`pragmatic` presets plus a `custom(...)` escape hatch for forward compatibility. Also completes the `MessageRole` enum with the spec's `critic`, `discriminator`, and `tool` values, which previously collapsed to `unknown`.

- **FEAT**: Add additional_tools item and personality preset ([#245](https://github.com/davidmigloz/ai_clients_dart/issues/245)). ([723b3725](https://github.com/davidmigloz/ai_clients_dart/commit/723b3725d2ee47e38922ace4d6dbd4806b4ec9d5))

## 6.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Migrates the Realtime API client to the GA shape from OpenAI's [Voice Intelligence](https://openai.com/index/advancing-voice-intelligence-with-new-models-in-the-api/) drop (2026-05-07): a nested `audio.{input,output}` config block, sealed unions for audio formats / turn detection / truncation / tracing, new `RealtimeReasoning`, `parallelToolCalls`, transcription `delay`, and the realtime **translation** surface (`gpt-realtime-translate` + `gpt-realtime-whisper`) via `connectTranslation(...)` and the new client-secret methods. Adds DX helpers `RealtimeConnection.sendUserMessage(text)` and `appendAudioBytes(...)`, plus a lenient event parser that returns `UnknownRealtimeEvent` instead of throwing. Also adds an optional `serviceTier` and a typed `CompactionTriggerItem` to the `/responses/compact` surface. **Breaking:** the impact is confined to the Realtime API (`client.realtime` / `client.realtimeSessions`) — audio fields moved under `audio.{input,output}`, several enums became sealed unions (`RealtimeAudioFormats`, `RealtimeAudioInputTurnDetection`), the legacy `create()`/`createTranscription()` HTTP methods are replaced by client-secret flows, and spec-dropped fields (`RealtimeSession.temperature`, `RealtimeSessionCreateResponse.clientSecret`) are removed. The Chat Completions and Responses APIs are unaffected.

- **BREAKING** **FEAT**: Migrate Realtime API to GA shape ([#220](https://github.com/davidmigloz/ai_clients_dart/issues/220)). ([53f3c47e](https://github.com/davidmigloz/ai_clients_dart/commit/53f3c47ef40b12323e1f722bc094629a841b612f))
- **FEAT**: Add compact service_tier & compaction_trigger item ([#238](https://github.com/davidmigloz/ai_clients_dart/issues/238)). ([1ded0dee](https://github.com/davidmigloz/ai_clients_dart/commit/1ded0dee346ebce3e15f0573a69451e26aa21e59))
- **CHORE**: Fix use_null_aware_elements lint flagged by Dart 3.12 ([#232](https://github.com/davidmigloz/ai_clients_dart/issues/232)). ([31ac5efc](https://github.com/davidmigloz/ai_clients_dart/commit/31ac5efcaf8367e844a3485f80a6c0e6219af7cb))

## 5.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds support for [GPT-5.5](https://openai.com/index/introducing-gpt-5-5/) (`gpt-5.5` and the `gpt-5.5-2026-04-23` snapshot) across the `ChatModel` enum and all examples, and exposes the new `prompt_cache_retention` field on the `/v1/responses/{response_id}/compact` endpoint via `CompactResponseRequest`. Also fixes a `StateError` that affected non-streaming requests using `abortTrigger` (#209). **Breaking:** `FunctionCallStatus` is realigned to match the OpenAI spec (`inProgress`/`completed`/`incomplete`) — the non-spec `failed` value is removed (#208). The breaking surface is intentionally small: any code that referenced `FunctionCallStatus.failed` was already rejected by the API at runtime, so the practical impact is limited — but we follow strict semver and ship the enum change as a major bump regardless.

- **BREAKING** **FIX**: Align FunctionCallStatus values with OpenAI spec ([#217](https://github.com/davidmigloz/ai_clients_dart/issues/217)). ([70a02fbd](https://github.com/davidmigloz/ai_clients_dart/commit/70a02fbd5308b3d68ddd6f844728703b1021aa3b))
- **FEAT**: Add prompt_cache_retention to compact endpoint ([#215](https://github.com/davidmigloz/ai_clients_dart/issues/215)). ([57d042c6](https://github.com/davidmigloz/ai_clients_dart/commit/57d042c6403c9cbabcfc1f7d0430464404158789))
- **FEAT**: Add GPT-5.5 model support ([#206](https://github.com/davidmigloz/ai_clients_dart/issues/206)). ([ca239826](https://github.com/davidmigloz/ai_clients_dart/commit/ca239826714808974c114738f96852ca8802bb58))
- **FIX**: Avoid StateError when non-streaming requests use abortTrigger ([#216](https://github.com/davidmigloz/ai_clients_dart/issues/216)). ([9228f357](https://github.com/davidmigloz/ai_clients_dart/commit/9228f357227c14a854ef26faa650b0dc4f34004b))

## 4.3.0

Adds support for [GPT Image 2](https://openai.com/index/introducing-chatgpt-images-2-0/#textmode) (`gpt-image-2`) — surfacing the full GPT-image parameter surface on `ImageGenerationRequest` and `ImageEditRequest` (background, moderation, output format/compression, streaming, input fidelity), expanded `ImageQuality` and `ImageSize` enums, token-based usage metadata on `ImageResponse`, and a new `ImageModels` constants class. Also expands the `ReasoningEffort` enum with `none`, `minimal`, and `xhigh` to match the latest OpenAI spec and the per-model support matrix for `gpt-5.1`, `gpt-5-pro`, and models after `gpt-5.1-codex-max`.

- **FEAT**: Support GPT Image 2 (gpt-image-2) ([#195](https://github.com/davidmigloz/ai_clients_dart/issues/195)). ([902b1317](https://github.com/davidmigloz/ai_clients_dart/commit/902b13170eb1c482338188fb48e3e90b3adab3a6))
- **FEAT**: Add none, minimal, xhigh to ReasoningEffort enum ([#194](https://github.com/davidmigloz/ai_clients_dart/issues/194)). ([8b8e0143](https://github.com/davidmigloz/ai_clients_dart/commit/8b8e0143450adb2c5a2476a073317f7327a206d0))

## 4.2.0

Re-introduces the `detail` field on `InputFileContent` via a new `FileInputDetail` enum (`high`/`low`) for controlling how thoroughly the model processes file inputs, following the same pattern as the existing `ImageDetail` enum. Also refreshes the OpenAPI spec to the latest upstream version.

- **FEAT**: Update OpenAPI spec and add file input detail ([#186](https://github.com/davidmigloz/ai_clients_dart/issues/186)). ([65aa7167](https://github.com/davidmigloz/ai_clients_dart/commit/65aa7167fe9248e1a0f9de0a5e643ce7bc44973b))
- **FEAT**: Annotate llms.txt with token counts and tighten agent-facing docs ([#181](https://github.com/davidmigloz/ai_clients_dart/issues/181)). ([a1e82aca](https://github.com/davidmigloz/ai_clients_dart/commit/a1e82acad8b713afc5d6d67d6e8d34937ac3f6a8))

## 4.1.0

Adds a `phase` property to `ConversationMessageItem` to match the latest OpenAI spec. The field labels assistant messages as either `commentary` (intermediate thinking) or `final_answer`, which prevents performance degradation when resending conversation history to models like `gpt-5.3-codex`.

- **FEAT**: Add phase field to conversation messages ([#174](https://github.com/davidmigloz/ai_clients_dart/issues/174)). ([2814aa89](https://github.com/davidmigloz/ai_clients_dart/commit/2814aa896ce97d32f5aa46f0e9f10a5b610665e5))

## 4.0.1

Aligns the README layout by moving the coding-agents TIP callout to the standard position after badges and description.

- **DOCS**: Align README TIP position with other packages ([#172](https://github.com/davidmigloz/ai_clients_dart/issues/172)). ([a6562b99](https://github.com/davidmigloz/ai_clients_dart/commit/a6562b994889d1b4f310a78a09d1d3a99955873e))

## 4.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds `FileContentPart` and `RefusalContentPart` to the Chat Completions API — completing the content part union with support for sending PDFs/documents and representing model refusals. The `InputFileContent.data()` and `InputContent.fileData()` factories now require a `mediaType` parameter and construct proper data URL format (raw base64 was rejected by the API). Also adds `ToolChoiceAllowedTools` and `ToolChoiceCustom` variants for constraining tool selection, and narrows `InputTokensResource.count` `toolChoice` from `Object?` to `ResponseToolChoice?`.

- **BREAKING** **FEAT**: Add FileContentPart and RefusalContentPart ([#152](https://github.com/davidmigloz/ai_clients_dart/issues/152)). ([821eea60](https://github.com/davidmigloz/ai_clients_dart/commit/821eea60a630daf17c14df3cf4c04ade8fe296b9))
- **FEAT**: Add ToolChoiceAllowedTools and ToolChoiceCustom variants ([#161](https://github.com/davidmigloz/ai_clients_dart/issues/161)). ([f0940801](https://github.com/davidmigloz/ai_clients_dart/commit/f0940801ef0964ad0bbb3b0c1e06e2bfdf6dbd1a))
- **DOCS**: Improve toolkit and skills from PR #152 lessons ([#153](https://github.com/davidmigloz/ai_clients_dart/issues/153)). ([f55de1ec](https://github.com/davidmigloz/ai_clients_dart/commit/f55de1ec14a1c4ecd4cf885fa7d0237ab996fa1a))
- **DOCS**: Overhaul root README and add semver bullet to all packages ([#151](https://github.com/davidmigloz/ai_clients_dart/issues/151)). ([e6af33dd](https://github.com/davidmigloz/ai_clients_dart/commit/e6af33dd9eee225777f9007b2da571da075c19d3))

## 3.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Replaces the `ServiceTier` enum with an extensible class to preserve provider-specific tier values on round-trip serialization. Adds missing `type` and `param` fields to `ResponseError` and makes `code` nullable. Adds custom tool call support to the Responses API, modifier `keys` for computer use actions, and expands the Video API with edit, extend, and character endpoints. Removes `FileInputDetail` enum and `detail` parameter from `InputFileContent`. Also fixes toolkit verification warnings, adds docs coverage for 14 resources with new example files, standardizes equality helper locations, and adds [llms.txt](llms.txt) ecosystem files.

- **BREAKING** **FEAT**: Improve spec compliance for ServiceTier and ResponseError ([#133](https://github.com/davidmigloz/ai_clients_dart/issues/133)). ([487231d2](https://github.com/davidmigloz/ai_clients_dart/commit/487231d27677866f077ce7324d7003e8494e7261))
- **BREAKING** **FEAT**: Update OpenAPI spec with custom tools, video expansion, and computer action keys ([#143](https://github.com/davidmigloz/ai_clients_dart/issues/143)). ([b08ba7b9](https://github.com/davidmigloz/ai_clients_dart/commit/b08ba7b9bd3582a7da3b7455b36f7cb1cac9eac0))
- **FIX**: Resolve toolkit verification warnings across packages ([#122](https://github.com/davidmigloz/ai_clients_dart/issues/122)). ([634bdda2](https://github.com/davidmigloz/ai_clients_dart/commit/634bdda24da986649e8738fa4aae13b79e17ad9c))
- **REFACTOR**: Standardize equality helpers location across packages ([#123](https://github.com/davidmigloz/ai_clients_dart/issues/123)). ([34086102](https://github.com/davidmigloz/ai_clients_dart/commit/340861028e0958a50bb142519046f26a8a569b7c))
- **DOCS**: Un-exclude 14 resources from docs verification ([#121](https://github.com/davidmigloz/ai_clients_dart/issues/121)). ([2a2966ad](https://github.com/davidmigloz/ai_clients_dart/commit/2a2966ad79a09f2390a58898faeb86e2f9cb4b20))
- **DOCS**: Overhaul READMEs and add llms.txt ecosystem ([#149](https://github.com/davidmigloz/ai_clients_dart/issues/149)). ([98f11483](https://github.com/davidmigloz/ai_clients_dart/commit/98f114832f18f236ee4ab526ba2c34d53ad3d093))
- **TEST**: Add OpenRouter integration test ([#114](https://github.com/davidmigloz/ai_clients_dart/issues/114)). ([46a75724](https://github.com/davidmigloz/ai_clients_dart/commit/46a757243a71624044bb912b53bdf8f9d3d71c0f))

## 2.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Made non-streaming response parsing robust for third-party OpenAI-compatible providers (AWS Bedrock proxies, Ollama, vLLM, TogetherAI, OpenRouter, etc.) by relaxing strict casts in `fromJson` while keeping constructor invariants strict. Added `ResponseStreamExtensions` for convenient stream event filtering/mapping, `copyWith` methods to all `ResponseStreamEvent` subtypes and `ChatMessage`/`ContentPart`, and updated `RunStep`, `Message`, `Tool`, and `EmbeddingRequest` models with additional fields from the latest API spec.

- **BREAKING** **FEAT**: Make parsing robust for third-party OpenAI-compatible APIs ([#110](https://github.com/davidmigloz/ai_clients_dart/issues/110)). ([3c3b2853](https://github.com/davidmigloz/ai_clients_dart/commit/3c3b285348b4509284302bbde358e8a99f35ca42))
- **FEAT**: Add copyWith, streaming extensions, and model improvements ([#108](https://github.com/davidmigloz/ai_clients_dart/issues/108)). ([b12109b2](https://github.com/davidmigloz/ai_clients_dart/commit/b12109b23efeb953fa698b0e4cffd84e381213ed))

## 1.4.0

This release improves streaming error handling by detecting and surfacing errors embedded in chat and other streaming responses. It also updates model references to the latest `gpt-realtime-1.5` and `gpt-audio-1.5` models, and documents WebRTC support for the Realtime API.

- **FEAT**: Detect inline streaming errors ([#91](https://github.com/davidmigloz/ai_clients_dart/issues/91)). ([9f0eaf37](https://github.com/davidmigloz/ai_clients_dart/commit/9f0eaf37dfa2e1ce7d05c4d0ae1b00af2d8f78f6))
- **FEAT**: Update model references to gpt-realtime-1.5 and gpt-audio-1.5 ([#83](https://github.com/davidmigloz/ai_clients_dart/issues/83)). ([30d27274](https://github.com/davidmigloz/ai_clients_dart/commit/30d2727472f525c10224013b057e5dcec2fcf3fd))
- **FIX**: Detect and throw errors embedded in chat streaming data ([#87](https://github.com/davidmigloz/ai_clients_dart/issues/87)). ([7bdeaaa5](https://github.com/davidmigloz/ai_clients_dart/commit/7bdeaaa50a63b17d754f1575514c5981a33d11ef))
- **DOCS**: Improve READMEs with badges, sponsor section, and vertex_ai deprecation ([#90](https://github.com/davidmigloz/ai_clients_dart/issues/90)). ([5741f2f3](https://github.com/davidmigloz/ai_clients_dart/commit/5741f2f3bcecdc947235aa10e9a7534baef95741))
- **DOCS**: Document WebRTC support in Realtime API ([#84](https://github.com/davidmigloz/ai_clients_dart/issues/84)). ([2f385378](https://github.com/davidmigloz/ai_clients_dart/commit/2f385378a032b390389924a9247914d5dd579bd3))

## 1.3.0

Added missing `containerId` field to `CodeInterpreterCallOutputItem` and made `ContainerFile.bytes` nullable to match the API response.

- **FIX**: Add missing containerId and fix ContainerFile.bytes crash ([#81](https://github.com/davidmigloz/ai_clients_dart/issues/81)). ([1dde0468](https://github.com/davidmigloz/ai_clients_dart/commit/1dde0468982ffae4c4d7ddbe9a5cc039cee267ad))

## 1.2.0

Added support for GPT-5.4 and the new Responses API agent capabilities released alongside it — tool search (deferred tool loading at runtime), built-in computer use, and 1M-token context with message phases. Also added multi-modal moderation, fine-tune management methods, and missing `ChatCompletionCreateRequest` fields. Fixed handling of unknown streaming event types.

- **FEAT**: GPT-5.4, tool search, computer use & message phase support ([#69](https://github.com/davidmigloz/ai_clients_dart/issues/69)). ([3dab848f](https://github.com/davidmigloz/ai_clients_dart/commit/3dab848fe035ef3b612fc6f156647c9290ba8554))
- **FEAT**: Add missing ChatCompletionCreateRequest fields ([#73](https://github.com/davidmigloz/ai_clients_dart/issues/73)). ([0b06b159](https://github.com/davidmigloz/ai_clients_dart/commit/0b06b159afaa996c51c6762a52b2589fe8af7294))
- **FEAT**: Add multi-modal moderation, fine-tune methods & missing fields ([#76](https://github.com/davidmigloz/ai_clients_dart/issues/76)). ([8b54049c](https://github.com/davidmigloz/ai_clients_dart/commit/8b54049c5eb51ba88bc9f144b7f4ed13bc5c10b8))
- **FIX**: Handle unknown streaming event types gracefully ([#72](https://github.com/davidmigloz/ai_clients_dart/issues/72)). ([28a49804](https://github.com/davidmigloz/ai_clients_dart/commit/28a4980477d6dfeb83eaf6bc499c8c9e3c87da20))
- **REFACTOR**: Migrate API skills to the shared api-toolkit CLI ([#74](https://github.com/davidmigloz/ai_clients_dart/issues/74)). ([923cc83e](https://github.com/davidmigloz/ai_clients_dart/commit/923cc83e9d72be370b2af8580a41970604df0787))
- **DOCS**: Update README with SOTA models and Responses API ([#68](https://github.com/davidmigloz/ai_clients_dart/issues/68)). ([ff6d2774](https://github.com/davidmigloz/ai_clients_dart/commit/ff6d2774f0b2ae35c7b94c4ffcddb81881094f9f))
- **CHORE**: Add .pubignore to exclude .agents/ and specs/ from publishing ([#78](https://github.com/davidmigloz/ai_clients_dart/issues/78)). ([0ff199bf](https://github.com/davidmigloz/ai_clients_dart/commit/0ff199bf9c7b4cc090cde73b994cca5ae5d3eaf9))

## 1.1.0

Added `baseUrl` and `defaultHeaders` parameters to `withApiKey` constructors, aligned Responses API models with the latest OpenAI spec, fixed null index handling in `ToolCallDelta.fromJson`, and improved `hashCode` for list fields.

- **FEAT**: Add baseUrl and defaultHeaders to withApiKey constructors ([#57](https://github.com/davidmigloz/ai_clients_dart/issues/57)). ([f0dd0caa](https://github.com/davidmigloz/ai_clients_dart/commit/f0dd0caac1247e065e4add236d7a6dca38ceea56))
- **FIX**: Align Responses API models with current OpenAI spec ([#59](https://github.com/davidmigloz/ai_clients_dart/issues/59)). ([a55a67b7](https://github.com/davidmigloz/ai_clients_dart/commit/a55a67b7d05e3db9defb495c2024025b33a72a57))
- **FIX**: Handle null index in ToolCallDelta.fromJson ([#64](https://github.com/davidmigloz/ai_clients_dart/issues/64)). ([9b3df8a4](https://github.com/davidmigloz/ai_clients_dart/commit/9b3df8a453de6d574b72025e86787b0533d64581))
- **FIX**: Use Object.hashAll() for list fields in hashCode ([#65](https://github.com/davidmigloz/ai_clients_dart/issues/65)). ([4b19abd9](https://github.com/davidmigloz/ai_clients_dart/commit/4b19abd99904d4409fd729a631ff510a02f2c3bc))
- **REFACTOR**: Unify equality_helpers.dart across packages ([#67](https://github.com/davidmigloz/ai_clients_dart/issues/67)). ([ec2897f8](https://github.com/davidmigloz/ai_clients_dart/commit/ec2897f8e5b5370a78e8b95832fde503cfaa5dd7))

## 1.0.1

Fixed Responses API model types to align with the latest OpenAI spec.

- **FIX**: Align Responses API model types with OpenAI spec ([#54](https://github.com/davidmigloz/ai_clients_dart/issues/54)). ([c200a489](https://github.com/davidmigloz/ai_clients_dart/commit/c200a4891938d7b16f3393cc6ba28234bdf28722))
- **CHORE**: Bump googleapis from 15.0.0 to 16.0.0 and Dart SDK to 3.9.0 ([#52](https://github.com/davidmigloz/ai_clients_dart/issues/52)). ([eae130b7](https://github.com/davidmigloz/ai_clients_dart/commit/eae130b785d38074e85d460eefa9210f4acdf215))

## 1.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

**TL;DR**: Complete reimplementation with a new architecture, minimal dependencies, resource-based API, and improved developer experience. Hand-crafted models (no code generation), interceptor-driven architecture, comprehensive error handling, full OpenAI API coverage, and alignment with the latest OpenAI OpenAPI (2026-02-19).

### What's new

- **Resource-based API organization**:
  - `client.chat.completions` — Chat completion creation, streaming
  - `client.responses` — Responses API (recommended unified API)
  - `client.conversations` — Conversation management
  - `client.embeddings` — Text embeddings
  - `client.audio.speech` / `audio.transcriptions` / `audio.translations` — Audio APIs
  - `client.images` — Image generation, editing, variations
  - `client.files` / `client.uploads` — File and large upload management
  - `client.batches` — Batch processing
  - `client.models` — Model listing and retrieval
  - `client.moderations` — Content moderation
  - `client.fineTuning.jobs` — Fine-tuning job management
  - `client.beta.assistants` / `beta.threads` / `beta.vectorStores` — Assistants API (Beta)
  - `client.videos` — Sora video generation
  - `client.containers` — Code execution containers
  - `client.chatkit` — ChatKit sessions and threads (Beta)
  - `client.evals` — Model evaluation
  - `client.realtime` — WebSocket-based Realtime API
  - `client.completions` — Legacy text completions
- **Architecture**:
  - Interceptor chain (Auth → Logging → Error → Transport with Retry wrapper).
  - **Authentication**: API key, organization+key, or Azure via `AuthProvider` interface (`ApiKeyProvider`, `OrganizationApiKeyProvider`, `AzureApiKeyProvider`).
  - **Retry** with exponential backoff + jitter (only for idempotent methods on 429, 5xx, timeouts).
  - **Abortable** requests via `abortTrigger` parameter.
  - **SSE** streaming parser for real-time responses.
  - **WebSocket** support for Realtime API.
  - Central `OpenAIConfig` (timeouts, retry policy, log level, baseUrl, auth).
- **Hand-crafted models**:
  - No code generation dependencies (no freezed, json_serializable).
  - Minimal runtime dependencies (`http`, `logging`, `meta`, `web_socket` only).
  - Immutable models with `copyWith` using sentinel pattern.
  - Full type safety with sealed exception hierarchy.
- **Improved DX**:
  - Simplified message creation (e.g., `ChatMessage.user()`, `ChatMessage.system()`).
  - Explicit streaming methods (`createStream()` vs `create()`).
  - Response helpers (`.text`, `.hasToolCalls`, `.allToolCalls`).
  - `ChatStreamAccumulator` and extension methods (`collectText()`, `textDeltas()`, `accumulate()`).
  - Rich logging with field redaction for sensitive data.
- **Full API coverage**:
  - Chat completions with tool calling, vision, structured outputs, audio, and predicted outputs.
  - Responses API with built-in tool output types (web search, file search, code interpreter, image generation, MCP).
  - Videos API (Sora) for video generation and remixing.
  - Conversations API for multi-turn conversation management.
  - Containers API for isolated code execution environments.
  - ChatKit API for session and thread management (Beta).
  - Evals API with multiple grader types and data source configurations.
  - Realtime API for WebSocket-based audio conversations.
  - Full Assistants, Threads, Messages, Runs, and Vector Stores API (Beta, separate import).

### Breaking Changes

- **Resource-based API**: Methods reorganized under strongly-typed resources:
  - `client.createChatCompletion()` → `client.chat.completions.create()`
  - `client.createChatCompletionStream()` → `client.chat.completions.createStream()`
  - `client.createEmbedding()` → `client.embeddings.create()`
  - `client.createImage()` → `client.images.generate()`
  - `client.createSpeech()` → `client.audio.speech.create()`
  - `client.createTranscription()` → `client.audio.transcriptions.create()`
  - `client.createFineTuningJob()` → `client.fineTuning.jobs.create()`
  - `client.uploadFile()` → `client.files.upload()`
  - `client.createBatch()` → `client.batches.create()`
- **Model class renames**:
  - `CreateChatCompletionRequest` → `ChatCompletionCreateRequest`
  - `ChatCompletionMessage.user(content: ChatCompletionUserMessageContent.string('...'))` → `ChatMessage.user('...')`
  - `ChatCompletionMessage.system(content: '...')` → `ChatMessage.system('...')`
  - `ChatCompletionTool(type: ..., function: FunctionObject(...))` → `Tool.function(...)`
  - `ChatCompletionModel.modelId('gpt-4o')` → `'gpt-4o'` (plain string)
  - `EmbeddingInput.string('...')` → `EmbeddingInput.text('...')`
  - `CreateImageRequest` → `ImageGenerationRequest`
  - `ImageSize.v1024x1024` → `ImageSize.size1024x1024`
- **Import structure**: Assistants and Realtime APIs moved to separate entry points:
  - `import 'package:openai_dart/openai_dart_assistants.dart'` for Assistants, Threads, Messages, Runs, Vector Stores
  - `import 'package:openai_dart/openai_dart_realtime.dart'` for Realtime API
- **Configuration**: New `OpenAIConfig` with `AuthProvider` pattern:
  - `OpenAIClient(apiKey: 'KEY')` → `OpenAIClient(config: OpenAIConfig(authProvider: ApiKeyProvider('KEY')))`
  - Or use `OpenAIClient.fromEnvironment()` to read `OPENAI_API_KEY`.
  - Or use `OpenAIClient.withApiKey('KEY')` for quick setup.
- **Exceptions**: Replaced `OpenAIClientException` with typed hierarchy:
  - `ApiException`, `AuthenticationException`, `RateLimitException`, `NotFoundException`, `RequestTimeoutException`, `AbortedException`, `ConnectionException`, `ParseException`, `StreamException`.
- **Streaming**: Use convenience getters and extension methods:
  - `event.choices.first.delta.content` → `event.textDelta`
  - `.map()` callbacks → Dart 3 switch expressions or `is` type checks.
- **Nullable fields**: `Model.created`, `Model.ownedBy`, `ChatCompletion.created` are now nullable for OpenAI-compatible provider support.
- **Session cleanup**: `endSession()` → `close()`.
- **Dependencies**: Removed `freezed`, `json_serializable`; now minimal (`http`, `logging`, `meta`, `web_socket`).

See **[MIGRATION.md](MIGRATION.md)** for step-by-step examples and mapping tables.

### Commits

- **BREAKING** **FEAT**: Complete v1.0.0 reimplementation ([#24](https://github.com/davidmigloz/ai_clients_dart/issues/24)). ([ed68e31b](https://github.com/davidmigloz/ai_clients_dart/commit/ed68e31b06b8084fe86e29936457e11e8c770f88))
- **BREAKING** **FEAT**: Add type-safe ResponseInput and convenience factories ([#29](https://github.com/davidmigloz/ai_clients_dart/issues/29)). ([015307ea](https://github.com/davidmigloz/ai_clients_dart/commit/015307ea73081751c85c421af5f524f4e7a699ff))
- **BREAKING** **FIX**: Make created and ownedBy nullable for provider compatibility ([#30](https://github.com/davidmigloz/ai_clients_dart/issues/30)). ([5c56f005](https://github.com/davidmigloz/ai_clients_dart/commit/5c56f0059b72a680427abf9b0c5492b683568ee1))
- **FEAT**: Add Skills API, response compaction, JSON image editing, and batch endpoints ([#34](https://github.com/davidmigloz/ai_clients_dart/issues/34)). ([98128ade](https://github.com/davidmigloz/ai_clients_dart/commit/98128ade066a2e30d3356eea4ce0d6e95c75f505))
- **FIX**: Pre-release documentation and code fixes ([#41](https://github.com/davidmigloz/ai_clients_dart/issues/41)). ([5616f8f3](https://github.com/davidmigloz/ai_clients_dart/commit/5616f8f3ead70f57031c66580ebb619861bc2d1f))
- **REFACTOR**: Align client package architecture across SDK packages ([#37](https://github.com/davidmigloz/ai_clients_dart/issues/37)). ([cf741ee1](https://github.com/davidmigloz/ai_clients_dart/commit/cf741ee12ac45667b86fe166b33dad37d85962b2))
- **REFACTOR**: Align API surface across all SDK packages ([#36](https://github.com/davidmigloz/ai_clients_dart/issues/36)). ([ed969cc7](https://github.com/davidmigloz/ai_clients_dart/commit/ed969cc7ad964da60702f2c97c14851ebe9aa992))
- **DOCS**: Refactors repository URLs to new location. ([76835268](https://github.com/davidmigloz/ai_clients_dart/commit/768352686cdc91529fd7d37a288d69a28cc825f9))

## 0.6.2

- **FEAT**: Fix formatting issues ([#922](https://github.com/davidmigloz/langchain_dart/issues/922)). ([62bca9da](https://github.com/davidmigloz/langchain_dart/commit/62bca9da1abc4a64267c2d3085ad969cad33f4d6))

## 0.6.1

- **FEAT**: Add image streaming and new GPT image models ([#827](https://github.com/davidmigloz/langchain_dart/issues/827)). ([1218d8c3](https://github.com/davidmigloz/langchain_dart/commit/1218d8c3d67531066ba9b1e9320699461a7e172d))
- **FEAT**: Add ImageGenStreamEvent schema for streaming ([#834](https://github.com/davidmigloz/langchain_dart/issues/834)). ([eb640052](https://github.com/davidmigloz/langchain_dart/commit/eb64005217cc632e6da7d222d257273dbf95cb41))
- **FEAT**: Add ImageGenUsage schema for image generation ([#833](https://github.com/davidmigloz/langchain_dart/issues/833)). ([aecf79a9](https://github.com/davidmigloz/langchain_dart/commit/aecf79a93de2f74d051cb4fde7a0363a06375e96))
- **FEAT**: Add metadata fields to ImagesResponse ([#831](https://github.com/davidmigloz/langchain_dart/issues/831)). ([bd94b4c6](https://github.com/davidmigloz/langchain_dart/commit/bd94b4c617555b3bbd7a3e97f4643a88ba128daa))
- **FEAT**: Add prompt_tokens_details to CompletionUsage ([#830](https://github.com/davidmigloz/langchain_dart/issues/830)). ([ede649d1](https://github.com/davidmigloz/langchain_dart/commit/ede649d1d70816ef172f32837f311ff0955a26d3))
- **FEAT**: Add fine-tuning method parameter and schemas ([#828](https://github.com/davidmigloz/langchain_dart/issues/828)). ([99d77425](https://github.com/davidmigloz/langchain_dart/commit/99d774252bf55e054602ee9b306cc32cb86e57eb))
- **FEAT**: Add Batch model and usage fields ([#826](https://github.com/davidmigloz/langchain_dart/issues/826)). ([b2933f50](https://github.com/davidmigloz/langchain_dart/commit/b2933f50045180500874241d1b7177488d0282bc))
- **FEAT**: Add OpenRouter-specific sampling parameters ([#825](https://github.com/davidmigloz/langchain_dart/issues/825)). ([3dd9075c](https://github.com/davidmigloz/langchain_dart/commit/3dd9075c7501dbf84713ca72d7506fd53c5bf1a4))
- **FIX**: Remove default value from image stream parameter ([#829](https://github.com/davidmigloz/langchain_dart/issues/829)). ([d94c7063](https://github.com/davidmigloz/langchain_dart/commit/d94c70631e818057299eaa75fa7f807a7ec121fe))
- **FIX**: Fix OpenRouter reasoning type enum parsing ([#810](https://github.com/davidmigloz/langchain_dart/issues/810)) ([#824](https://github.com/davidmigloz/langchain_dart/issues/824)). ([44ab2841](https://github.com/davidmigloz/langchain_dart/commit/44ab28414280c94e2599863770756ca8622650de))

## 0.6.0+1

- **REFACTOR**: Fix pub format warnings ([#809](https://github.com/davidmigloz/langchain_dart/issues/809)). ([640cdefb](https://github.com/davidmigloz/langchain_dart/commit/640cdefbede9c0a0182fb6bb4005a20aa6f35635))

## 0.6.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **FIX**: Correct text content serialization in CreateMessageRequest ([#805](https://github.com/davidmigloz/langchain_dart/issues/805)). ([e4569c96](https://github.com/davidmigloz/langchain_dart/commit/e4569c96ede23223ca23711579d2415bd05b4e27))
- **FIX**: Handle optional space after colon in SSE parser ([#779](https://github.com/davidmigloz/langchain_dart/issues/779)). ([9defa827](https://github.com/davidmigloz/langchain_dart/commit/9defa827ce145533a85ead2bccfc25f5fa069358))
- **FEAT**: Add OpenRouter provider routing support ([#794](https://github.com/davidmigloz/langchain_dart/issues/794)). ([6d306bc1](https://github.com/davidmigloz/langchain_dart/commit/6d306bc1f8e8fda8dcf581ec993eea0c755f9433))
- **FEAT**: Add OpenAI-compatible vendor reasoning content support ([#793](https://github.com/davidmigloz/langchain_dart/issues/793)). ([e0712c38](https://github.com/davidmigloz/langchain_dart/commit/e0712c3851377fae10a0b35606e1b5098abc575b))
- **FEAT**: Upgrade to http v1.5.0 ([#785](https://github.com/davidmigloz/langchain_dart/issues/785)). ([f7c87790](https://github.com/davidmigloz/langchain_dart/commit/f7c8779011015b5a4a7f3a07dca32bde1bb2ea88))
- **BREAKING** **BUILD**: Require Dart >=3.8.0 ([#792](https://github.com/davidmigloz/langchain_dart/issues/792)). ([b887f5c6](https://github.com/davidmigloz/langchain_dart/commit/b887f5c62e307b3a510c5049e3d1fbe7b7b4f4c9))

## 0.5.5

- **FEAT**: Migrate to Freezed v3 ([#773](https://github.com/davidmigloz/langchain_dart/issues/773)). ([f87c8c03](https://github.com/davidmigloz/langchain_dart/commit/f87c8c03711ef382d2c9de19d378bee92e7631c1))

## 0.5.4+1

- **FIX**: Change CreateChatCompletionRequest.verbosity default value to null ([#771](https://github.com/davidmigloz/langchain_dart/issues/771)). ([46d22905](https://github.com/davidmigloz/langchain_dart/commit/46d22905fee42dd7f1b149d676323d8bce57630f))

## 0.5.4

- **FEAT**: Add gpt-5 to model catalog ([#758](https://github.com/davidmigloz/langchain_dart/issues/758)). ([f92c94ed](https://github.com/davidmigloz/langchain_dart/commit/f92c94ed799ab49e988f97880017f041522216a6))
- **FEAT**: Add support for minimal reasoning effort ([#760](https://github.com/davidmigloz/langchain_dart/issues/760)). ([2ebc5506](https://github.com/davidmigloz/langchain_dart/commit/2ebc5506505e07f3d9b85ef60e1c54ed171a7480))
- **FEAT**: Add Verbosity support ([#759](https://github.com/davidmigloz/langchain_dart/issues/759)). ([3894da76](https://github.com/davidmigloz/langchain_dart/commit/3894da76229bb0fd4a5124b68cd02e2996a6854a))

## 0.5.3

- **FEAT**: Make CreateChatCompletionStreamResponse.choices field nullable to support Groq's OpenAI-compatible API ([#742](https://github.com/davidmigloz/langchain_dart/issues/742)). ([76fbbdc6](https://github.com/davidmigloz/langchain_dart/commit/76fbbdc6f78e83f1f622ed73ff4b27b37a4f744b))
- **BUILD**: Update dependencies ([#751](https://github.com/davidmigloz/langchain_dart/issues/751)). ([250a3c6](https://github.com/davidmigloz/langchain_dart/commit/250a3c6a6c1815703a61a142ba839c0392a31015))

## 0.5.2

- **FEAT**: Make Model.object/owned_by  fields nullable to support OpenRouter's OpenAI-compatible API ([#736](https://github.com/davidmigloz/langchain_dart/issues/736)). ([afa98b8c](https://github.com/davidmigloz/langchain_dart/commit/afa98b8c44c612126f2f6ee32d6aecdad41663b4))
- **FEAT**: Make Model.created field nullable to support Google's OpenAI-compatible API ([#735](https://github.com/davidmigloz/langchain_dart/issues/735)). ([d617e49f](https://github.com/davidmigloz/langchain_dart/commit/d617e49f9d5760e2714d27d76cf699364e9cfe51))

## 0.5.1

- **FEAT**: Make ToolCallChunk.index field nullable to support Gemini OpenAI-compatible API ([#733](https://github.com/davidmigloz/langchain_dart/issues/733)). ([19cb49c0](https://github.com/davidmigloz/langchain_dart/commit/19cb49c09e42204cc523fbbdd3941b3070146063))
- **FEAT**: Make Embedding.index field nullable to support Gemini OpenAI-compatible API ([#729](https://github.com/davidmigloz/langchain_dart/issues/729)). ([9d22f197](https://github.com/davidmigloz/langchain_dart/commit/9d22f1972d99b8b1f6dbcfcb3f7bfba2257fca5b))

## 0.5.0

- **BREAKING** **FEAT**: Align OpenAI API changes ([#706](https://github.com/davidmigloz/langchain_dart/issues/706)). ([b8b04ca6](https://github.com/davidmigloz/langchain_dart/commit/b8b04ca618ffbc6f84b935a89852767479da1611))
- **FEAT**: Add support for web search, gpt-image-1 and list chat completions ([#716](https://github.com/davidmigloz/langchain_dart/issues/716)). ([269dea03](https://github.com/davidmigloz/langchain_dart/commit/269dea035be679c8d2fcc03f526703c76c72c5d4))
- **FEAT**: Update OpenAI model catalog ([#714](https://github.com/davidmigloz/langchain_dart/issues/714)). ([68df4558](https://github.com/davidmigloz/langchain_dart/commit/68df4558a01e872c73ad465f4b85f1b5c61ddd50))
- **FEAT**: Change the default value of 'reasoning_effort' from medium to null ([#713](https://github.com/davidmigloz/langchain_dart/issues/713)). ([f224572e](https://github.com/davidmigloz/langchain_dart/commit/f224572eff249daa1971a7f287c150ee3779a6b2))
- **FEAT**: Update dependencies (requires Dart 3.6.0) ([#709](https://github.com/davidmigloz/langchain_dart/issues/709)). ([9e3467f7](https://github.com/davidmigloz/langchain_dart/commit/9e3467f7caabe051a43c0eb3c1110bc4a9b77b81))
- **REFACTOR**: Remove fetch_client dependency in favor of http v1.3.0 ([#659](https://github.com/davidmigloz/langchain_dart/issues/659)). ([0e0a685c](https://github.com/davidmigloz/langchain_dart/commit/0e0a685c376895425dbddb0f9b83758c700bb0c7))
- **REFACTOR**: Fix linter issues ([#708](https://github.com/davidmigloz/langchain_dart/issues/708)). ([652e7c64](https://github.com/davidmigloz/langchain_dart/commit/652e7c64776d92d309cbd708d9e477fc2ee1391c))
- **DOCS**: Fix TruncationObject docs typo. ([ee5ed4fd](https://github.com/davidmigloz/langchain_dart/commit/ee5ed4fdfdf4213ceec05d7a5a2b24cca95ae386))
- **DOCS**: Document Azure Assistants API base url ([#626](https://github.com/davidmigloz/langchain_dart/issues/626)). ([c3459eea](https://github.com/davidmigloz/langchain_dart/commit/c3459eea354f36a11f69145a7313b3feda7a15eb))

## 0.4.5

- **FEAT**: Support Predicted Outputs ([#613](https://github.com/davidmigloz/langchain_dart/issues/613)). ([315fe0fd](https://github.com/davidmigloz/langchain_dart/commit/315fe0fd3227e2c5a1a874be7fd01e25dcd7b33c))
- **FEAT**: Support streaming audio responses in chat completions ([#615](https://github.com/davidmigloz/langchain_dart/issues/615)). ([6da756a8](https://github.com/davidmigloz/langchain_dart/commit/6da756a87be35a34048c6671f7629b553bf0699e))
- **FEAT**: Add gpt-4o-2024-11-20 to model catalog ([#614](https://github.com/davidmigloz/langchain_dart/issues/614)). ([bf333081](https://github.com/davidmigloz/langchain_dart/commit/bf33308165869792446c3897db95e6ad7a7cb519))
- **FIX**: Default store field to null to support Azure and Groq APIs ([#608](https://github.com/davidmigloz/langchain_dart/issues/608)). ([21332960](https://github.com/davidmigloz/langchain_dart/commit/21332960c2c9928873b5b2948b86af31245f9312))
- **FIX**: Make first_id and last_id nullable in list endpoints ([#607](https://github.com/davidmigloz/langchain_dart/issues/607)). ([7cfc4ddf](https://github.com/davidmigloz/langchain_dart/commit/7cfc4ddf469846624d3dd6f3f86cab54c5333395))
- **DOCS**: Update OpenAI endpoints descriptions ([#612](https://github.com/davidmigloz/langchain_dart/issues/612)). ([10c66888](https://github.com/davidmigloz/langchain_dart/commit/10c6688884f8bc42ddaa771996030a42125333de))
- **REFACTOR**: Add new lint rules and fix issues ([#621](https://github.com/davidmigloz/langchain_dart/issues/621)). ([60b10e00](https://github.com/davidmigloz/langchain_dart/commit/60b10e008acf55ebab90789ad08d2449a44b69d8))
- **REFACTOR**: Upgrade api clients generator version ([#610](https://github.com/davidmigloz/langchain_dart/issues/610)). ([0c8750e8](https://github.com/davidmigloz/langchain_dart/commit/0c8750e85b34764f99b6e34cc531776ffe8fba7c))

## 0.4.4

- **FEAT**: Add five new voice types to Chat Completions API ([#594](https://github.com/davidmigloz/langchain_dart/issues/594)). ([543f2977](https://github.com/davidmigloz/langchain_dart/commit/543f2977ea1e6dd6e49fa4a2ae9a084ae525003e))

## 0.4.3

- **FEAT**: Add support for audio in chat completions ([#577](https://github.com/davidmigloz/langchain_dart/issues/577)). ([0fb058cd](https://github.com/davidmigloz/langchain_dart/commit/0fb058cd9215c83b0ec5a10c84b125bb44845bf5))
- **FEAT**: Add support for storing outputs for model distillation and metadata ([#578](https://github.com/davidmigloz/langchain_dart/issues/578)). ([c9b8bdf4](https://github.com/davidmigloz/langchain_dart/commit/c9b8bdf425b809a5b94a314173b57a43cc3fbc88))
- **FEAT**: Support multi-modal moderations ([#576](https://github.com/davidmigloz/langchain_dart/issues/576)). ([45b9f423](https://github.com/davidmigloz/langchain_dart/commit/45b9f423a0aef2a1f8cad4ddac73a6a7d8cd89d2))
- **FIX**: submitThreadToolOutputsToRunStream not returning any events ([#574](https://github.com/davidmigloz/langchain_dart/issues/574)). ([00803ac7](https://github.com/davidmigloz/langchain_dart/commit/00803ac7aedabcbca4c75e3918a4cb441f9e7b84))
- **DOCS**: Add xAI to list of OpenAI-compatible APIs ([#582](https://github.com/davidmigloz/langchain_dart/issues/582)). ([017cb74f](https://github.com/davidmigloz/langchain_dart/commit/017cb74fc0ca3510d07f9f02c1efade8d37aecac))
- **DOCS**: Fix assistants API outdated documentation ([#579](https://github.com/davidmigloz/langchain_dart/issues/579)). ([624c4128](https://github.com/davidmigloz/langchain_dart/commit/624c41287a65904db5c91d19c4305bf377b6b339))

## 0.4.2+2

- **DOCS**: Fix typo. ([e7ddd558](https://github.com/davidmigloz/langchain_dart/commit/e7ddd558da643e3cc59581b8b0e69473c7cb9779))

## 0.4.2+1

- **DOCS**: Add note about the new [openai_realtime_dart](https://pub.dev/packages/openai_realtime_dart) client. ([44672f0a](https://github.com/davidmigloz/langchain_dart/commit/44672f0a453a1b2e1b31bc5ef400f4c8ac7a4e76))

## 0.4.2

- **FEAT**: Add OpenAI o1-preview and o1-mini to model catalog ([#555](https://github.com/davidmigloz/langchain_dart/issues/555)). ([9ceb5ff9](https://github.com/davidmigloz/langchain_dart/commit/9ceb5ff9029cf1ae1967a32189f88c7a8215248e))
- **FEAT**: Add support for maxCompletionTokens and reasoningTokens ([#556](https://github.com/davidmigloz/langchain_dart/issues/556)). ([37d75b61](https://github.com/davidmigloz/langchain_dart/commit/37d75b612b0f42bbf8d092bdd81c554278716582))
- **FEAT**: Option to include file search results in assistants API ([#543](https://github.com/davidmigloz/langchain_dart/issues/543)). ([e916ad3c](https://github.com/davidmigloz/langchain_dart/commit/e916ad3c0c4e322319cedac8b06b5908f1c31935))

## 0.4.1

- **FEAT**: Add support for Structured Outputs ([#525](https://github.com/davidmigloz/langchain_dart/issues/525)). ([c7574077](https://github.com/davidmigloz/langchain_dart/commit/c7574077195acfc96e9ca9d526cc050788c23c1d))
- **FEAT**: Add log probabilities for refusal tokens ([#534](https://github.com/davidmigloz/langchain_dart/issues/534)). ([8470a24c](https://github.com/davidmigloz/langchain_dart/commit/8470a24cc42042e20ffffa4b67bc831e03efbc6c))
- **FEAT**: Add gpt-4o-2024-08-06 to model catalog ([#522](https://github.com/davidmigloz/langchain_dart/issues/522)). ([563200e0](https://github.com/davidmigloz/langchain_dart/commit/563200e0bb9d021d9cb3e46e7a77d96cf3860b1c))
- **FEAT**: Add chatgpt-4o-latest to model catalog ([#527](https://github.com/davidmigloz/langchain_dart/issues/527)). ([ec82c760](https://github.com/davidmigloz/langchain_dart/commit/ec82c760582eed123d6e5d3287c24f82ac251df7))

## 0.4.0

- **FEAT**: Add support for disabling parallel tool calls ([#492](https://github.com/davidmigloz/langchain_dart/issues/492)). ([a91e0719](https://github.com/davidmigloz/langchain_dart/commit/a91e07196278ae4da5917d52395f3c246fc35bf2))
- **FEAT**: Add GPT-4o-mini to model catalog ([#497](https://github.com/davidmigloz/langchain_dart/issues/497)). ([faa23aee](https://github.com/davidmigloz/langchain_dart/commit/faa23aeeecfb64dc7d018e642952e41cc7f9eeaf))
- **FEAT**: Support chunking strategy in file_search tool ([#496](https://github.com/davidmigloz/langchain_dart/issues/496)). ([cfa974a9](https://github.com/davidmigloz/langchain_dart/commit/cfa974a9e2fc4b79e5b66765b22d76710575d5bc))
- **FEAT**: Add support for overrides in the file search tool ([#491](https://github.com/davidmigloz/langchain_dart/issues/491)). ([89605638](https://github.com/davidmigloz/langchain_dart/commit/89605638c465be37c2738258d840c21d32fe9554))
- **FEAT**: Allow to customize OpenAI-Beta header ([#502](https://github.com/davidmigloz/langchain_dart/issues/502)). ([5fed8dbb](https://github.com/davidmigloz/langchain_dart/commit/5fed8dbb8205ba7925ca59d6f07a4f5e052b52b1))
- **FEAT**: Add support for service tier ([#494](https://github.com/davidmigloz/langchain_dart/issues/494)). ([0838e4b9](https://github.com/davidmigloz/langchain_dart/commit/0838e4b9f5bb25e29fbc163a0ff5cf3e64409d40))

## 0.3.3+1

- **REFACTOR**: Migrate conditional imports to js_interop ([#453](https://github.com/davidmigloz/langchain_dart/issues/453)). ([a6a78cfe](https://github.com/davidmigloz/langchain_dart/commit/a6a78cfe05fb8ce68e683e1ad4395ca86197a6c5))

## 0.3.3

- **FEAT**: Support FastChat OpenAI-compatible API ([#444](https://github.com/davidmigloz/langchain_dart/issues/444)). ([ddaf1f69](https://github.com/davidmigloz/langchain_dart/commit/ddaf1f69d8262210637999367690bf362f2dc5c3))
- **FIX**: Make vector store name optional ([#436](https://github.com/davidmigloz/langchain_dart/issues/436)). ([29a46c7f](https://github.com/davidmigloz/langchain_dart/commit/29a46c7fa645439e8f4acc10a16da904e7cf14ff))
- **FIX**: Fix deserialization of sealed classes ([#435](https://github.com/davidmigloz/langchain_dart/issues/435)). ([7b9cf223](https://github.com/davidmigloz/langchain_dart/commit/7b9cf223e42eae8496f864ad7ef2f8d0dca45678))

## 0.3.2+1

- **FIX**: Rename CreateRunRequestModel factories names ([#429](https://github.com/davidmigloz/langchain_dart/issues/429)). ([fd15793b](https://github.com/davidmigloz/langchain_dart/commit/fd15793b3c4ac94dfc90567b4a709e1458f4e0e8))
- **FIX**: Make quote nullable in MessageContentTextAnnotationsFileCitation ([#428](https://github.com/davidmigloz/langchain_dart/issues/428)). ([75b95645](https://github.com/davidmigloz/langchain_dart/commit/75b95645a58d51b369a01e261393e17f7463e1f5))

## 0.3.2

- **FEAT**: Add GPT-4o to model catalog ([#420](https://github.com/davidmigloz/langchain_dart/issues/420)). ([96214307](https://github.com/davidmigloz/langchain_dart/commit/96214307ec8ae045dade687d4c623bd4dc1be896))
- **FEAT**: Add support for different content types in Assistants API and other fixes ([#412](https://github.com/davidmigloz/langchain_dart/issues/412)). ([97acab45](https://github.com/davidmigloz/langchain_dart/commit/97acab45a5770422c666795ad3443c083fa08895))
- **FEAT**: Add support for completions and embeddings in batch API ([#425](https://github.com/davidmigloz/langchain_dart/issues/425)). ([16fe4c68](https://github.com/davidmigloz/langchain_dart/commit/16fe4c6814a828fb0d271a6793598f8369da259d))
- **FEAT**: Add incomplete status to RunObject ([#424](https://github.com/davidmigloz/langchain_dart/issues/424)). ([71b116e6](https://github.com/davidmigloz/langchain_dart/commit/71b116e6252a9dce5a92e979164e0af8fe96efc3))

## 0.3.1

- **FEAT**: Add support for stream_options ([#405](https://github.com/davidmigloz/langchain_dart/issues/405)). ([c15714ca](https://github.com/davidmigloz/langchain_dart/commit/c15714ca2df9e30873bc8e4901482faa2d858d8a))
- **FIX**: RunStepDetailsToolCalls deserialization in Assistants API v2 ([#404](https://github.com/davidmigloz/langchain_dart/issues/404)). ([d76c6aba](https://github.com/davidmigloz/langchain_dart/commit/d76c6aba321e666940614cbc90726500aa370c87))

## 0.3.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.
> If you are using the Assistants API v1, please refer to the [OpenAI docs](https://platform.openai.com/docs/api-reference/assistants) to see how to migrate to v2.

- **BREAKING** **FEAT**: Migrate OpenAI Assistants API to v2 and add support for vector stores ([#402](https://github.com/davidmigloz/langchain_dart/issues/402)). ([45de29a1](https://github.com/davidmigloz/langchain_dart/commit/45de29a1957caf2ef05c91e4c99144a4e73ceb91))
- **FEAT**: Add support for `ChatCompletionToolChoiceMode.required` ([#402](https://github.com/davidmigloz/langchain_dart/issues/402)). ([45de29a1](https://github.com/davidmigloz/langchain_dart/commit/45de29a1957caf2ef05c91e4c99144a4e73ceb91))

## 0.2.2

- **FEAT**: Add temperature, top_p and response format to Assistants API ([#384](https://github.com/davidmigloz/langchain_dart/issues/384)). ([1d18290f](https://github.com/davidmigloz/langchain_dart/commit/1d18290fdaba558e8661fed4f2316c795f20aef8))

## 0.2.1

- **FEAT**: Support for Batch API ([#383](https://github.com/davidmigloz/langchain_dart/issues/383)). ([6b89f4a2](https://github.com/davidmigloz/langchain_dart/commit/6b89f4a269417441df844545ab670fa67701e7b4))
- **FEAT**: Streaming support for Assistant API ([#379](https://github.com/davidmigloz/langchain_dart/issues/379)). ([6ef68196](https://github.com/davidmigloz/langchain_dart/commit/6ef68196fbfff233b37eda8f3d1b1d373252613f))
- **FEAT**: Option to specify tool choice in Assistant API ([#382](https://github.com/davidmigloz/langchain_dart/issues/382)). ([97d7977a](https://github.com/davidmigloz/langchain_dart/commit/97d7977a2666ed004c0e04d57114538e02849156))
- **FEAT**: JSON mode in Assistant API ([#381](https://github.com/davidmigloz/langchain_dart/issues/381)). ([a864dae3](https://github.com/davidmigloz/langchain_dart/commit/a864dae3d38f49f83975012ecadec5b859dc43c2))
- **FEAT**: Max tokens and truncation strategy in Assistant API ([#380](https://github.com/davidmigloz/langchain_dart/issues/380)). ([7153167b](https://github.com/davidmigloz/langchain_dart/commit/7153167b550549155cf7f68af2292d24036fc9f2))
- **FEAT**: Updated models catalog with GPT-4 Turbo with Vision ([#378](https://github.com/davidmigloz/langchain_dart/issues/378)). ([88537540](https://github.com/davidmigloz/langchain_dart/commit/88537540fbab3cd20fd611447519bbdfed950ebe))
- **FEAT**: Weights & Biases integration for fine-tuning and seed options ([#377](https://github.com/davidmigloz/langchain_dart/issues/377)). ([a5fff1bf](https://github.com/davidmigloz/langchain_dart/commit/a5fff1bf6ec8cc258174f1e7bcf12c00b7201e0e))
- **FEAT**: Support for checkpoints in fine-tuning jobs ([#376](https://github.com/davidmigloz/langchain_dart/issues/376)). ([69f8e2f9](https://github.com/davidmigloz/langchain_dart/commit/69f8e2f9137a92683a9eec79f2de1ad03452244a))

## 0.2.0

- **FEAT**: Sync OpenAI API ([#347](https://github.com/davidmigloz/langchain_dart/issues/347)). ([f296eef6](https://github.com/davidmigloz/langchain_dart/commit/f296eef68bfd81305f87475c802705fe3ef477c3))
- **FIX**: Have the == implementation use Object instead of dynamic ([#334](https://github.com/davidmigloz/langchain_dart/issues/334)). ([89f7b0b9](https://github.com/davidmigloz/langchain_dart/commit/89f7b0b94144c216de19ec7244c48f3c34c2c635))

## 0.1.7

- **FEAT**: Allow to specify OpenAI custom instance ([#327](https://github.com/davidmigloz/langchain_dart/issues/327)). ([4744648c](https://github.com/davidmigloz/langchain_dart/commit/4744648cdf02828b9182ebd34ba3d7db5313786e))
- **FEAT**: Update meta and test dependencies ([#331](https://github.com/davidmigloz/langchain_dart/issues/331)). ([912370ee](https://github.com/davidmigloz/langchain_dart/commit/912370ee0ba667ee9153303395a457e6caf5c72d))
- **DOCS**: Update pubspecs. ([d23ed89a](https://github.com/davidmigloz/langchain_dart/commit/d23ed89adf95a34a78024e2f621dc0af07292f44))

## 0.1.6+1

- **DOCS**: Update CHANGELOG.md. ([d0d46534](https://github.com/davidmigloz/langchain_dart/commit/d0d46534565d6f52d819d62329e8917e00bc7030))

## 0.1.6

- **FEAT**: Add `gpt-4-0125-preview` and `gpt-4-turbo-preview` in model catalog ([#309](https://github.com/davidmigloz/langchain_dart/issues/309)). ([f5a78867](https://github.com/davidmigloz/langchain_dart/commit/f5a78867e7fa61e03d7e7da101c939c38564454c))
- **FEAT**: Add `text-embedding-3-small` and `text-embedding-3-large` in model catalog ([#310](https://github.com/davidmigloz/langchain_dart/issues/310)). ([fda16024](https://github.com/davidmigloz/langchain_dart/commit/fda16024daa0b2b12999e628efe11d305d1abf4d))
- **FEAT**: Add support for shortening embeddings ([#311](https://github.com/davidmigloz/langchain_dart/issues/311)). ([c725db0b](https://github.com/davidmigloz/langchain_dart/commit/c725db0b07b41bee0f12981f956ed0f3cb3d73eb))

## 0.1.5

- **FEAT**: Support Anyscale API client ([#303](https://github.com/davidmigloz/langchain_dart/issues/303)). ([e0a3651c](https://github.com/davidmigloz/langchain_dart/commit/e0a3651c1457065808e1306c7f498eb716159583))
- **FEAT**: Support Together AI API ([#296](https://github.com/davidmigloz/langchain_dart/issues/296)). ([ca6f23d5](https://github.com/davidmigloz/langchain_dart/commit/ca6f23d53baebe8679b4bc67a7de9a705692dde3))
- **FEAT**: Support Together AI Embeddings API client ([#301](https://github.com/davidmigloz/langchain_dart/issues/301)). ([4a6e1045](https://github.com/davidmigloz/langchain_dart/commit/4a6e1045c13d712ec4da992dcaa097a7b5c2a626))
- **FEAT**: Add usage to Run/RunStep client ([#302](https://github.com/davidmigloz/langchain_dart/issues/302)). ([cc6538b5](https://github.com/davidmigloz/langchain_dart/commit/cc6538b53394d04084276d8687ec5d7cbb5b5506))

## 0.1.4

- **FEAT**: Support OpenRouter API ([#292](https://github.com/davidmigloz/langchain_dart/issues/292)). ([57699b32](https://github.com/davidmigloz/langchain_dart/commit/57699b328ee280bf9ac394d60013d6c2e969ab41))
- **FEAT**: Remove OpenAI deprecated models ([#290](https://github.com/davidmigloz/langchain_dart/issues/290)). ([893b1c51](https://github.com/davidmigloz/langchain_dart/commit/893b1c51abe0fff7955cac6d3cedaa85ccdbf3eb))

## 0.1.3

- **FEAT**: Add support for Assistants API ([#278](https://github.com/davidmigloz/langchain_dart/issues/278)). ([06de2d5e](https://github.com/davidmigloz/langchain_dart/commit/06de2d5e541aa79f8d54a8f9a33338c6a6edae3c))

## 0.1.2+1

- **FIX**: Make `ChatCompletionNamedToolChoice` fields required ([#259](https://github.com/davidmigloz/langchain_dart/issues/259)). ([4c7d0436](https://github.com/davidmigloz/langchain_dart/commit/4c7d0436070ede83369b9a667ca4c6d2cac99f1a))

## 0.1.2

- **FEAT**: Allow to update OpenAI key without having to recreate the wrapper ([#246](https://github.com/davidmigloz/langchain_dart/issues/246)). ([05739bd1](https://github.com/davidmigloz/langchain_dart/commit/05739bd1a43a82e1e5ba24543ccc985d48d48286))

## 0.1.1+2

- **FIX**: Decode JSON responses as UTF-8 ([#234](https://github.com/davidmigloz/langchain_dart/issues/234)). ([0bca67f4](https://github.com/davidmigloz/langchain_dart/commit/0bca67f4ea682ebd5a8b9d3c7319c9511229b0ba))

## 0.1.1+1

- **FIX**: Fetch requests with big payloads dropping connection ([#226](https://github.com/davidmigloz/langchain_dart/issues/226)). ([1e771098](https://github.com/davidmigloz/langchain_dart/commit/1e771098d1090dd79846fca6520a1195efc5ac1e))

## 0.1.1

- **FEAT**: Add Azure OpenAI API support ([#224](https://github.com/davidmigloz/langchain_dart/issues/224)). ([333fb7af](https://github.com/davidmigloz/langchain_dart/commit/333fb7af4b1edbdc716221609f2dc8f3923822cf))

## 0.1.0+1

- **FIX**: Add missing `name` param in ChatCompletionMessage ([#222](https://github.com/davidmigloz/langchain_dart/issues/222)). ([6f186775](https://github.com/davidmigloz/langchain_dart/commit/6f186775f67cf3db5e28e4a15f896927b9af50ce))
- **FIX**: Remove dependency on io.HttpException ([#221](https://github.com/davidmigloz/langchain_dart/issues/221)). ([95369e4c](https://github.com/davidmigloz/langchain_dart/commit/95369e4c1a9b8f277390b612df7d9bb21c19d82f))
- **DOCS**: Add `public_member_api_docs` lint rule and document missing APIs ([#223](https://github.com/davidmigloz/langchain_dart/issues/223)). ([52380433](https://github.com/davidmigloz/langchain_dart/commit/523804331783970870b023946c016be6c0797920))

## 0.1.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.
> Migration guides: [new factories](https://github.com/davidmigloz/langchain_dart/issues/215) and [multi-modal](https://github.com/davidmigloz/langchain_dart/issues/218)

- **BREAKING** **FEAT**: Add multi-modal support ([#218](https://github.com/davidmigloz/langchain_dart/issues/218)). ([14c8e7ef](https://github.com/davidmigloz/langchain_dart/commit/14c8e7ef7194400057d40422822df1127c4cb131))
- **BREAKING** **FEAT**: Rename factory const to more meaningful names ([#215](https://github.com/davidmigloz/langchain_dart/issues/215)). ([7e4602fa](https://github.com/davidmigloz/langchain_dart/commit/7e4602fa86c55bd6d82a0aac253b1165afa21aeb))
- **FEAT**: Add `gpt-3.5-turbo-1106` chat model ([#217](https://github.com/davidmigloz/langchain_dart/issues/217)). ([73f37915](https://github.com/davidmigloz/langchain_dart/commit/73f37915e99d83bd458f8f8500385a24a64d3948))
- **REFACTOR**: Improve request error handling ([#214](https://github.com/davidmigloz/langchain_dart/issues/214)). ([4a9f3d33](https://github.com/davidmigloz/langchain_dart/commit/4a9f3d335124526438651149e5b91c07921617a2))

## 0.0.2+2

- **REFACTOR**: Migrate to generated client stream methods ([#208](https://github.com/davidmigloz/langchain_dart/issues/208)). ([9122f551](https://github.com/davidmigloz/langchain_dart/commit/9122f5517bb12a9596d22acfa6e81251f6d9afe8))
- **FIX**: Fix integer overflow when targeting web ([#207](https://github.com/davidmigloz/langchain_dart/issues/207)). ([eaf69f32](https://github.com/davidmigloz/langchain_dart/commit/eaf69f32266abe4c8a4c99502fe9b1be2029d7d1))

## 0.0.2+1

- **REFACTOR**: Rename `ChatCompletionFunction` to `FunctionObject` ([#206](https://github.com/davidmigloz/langchain_dart/issues/206)). ([0f06df3f](https://github.com/davidmigloz/langchain_dart/commit/0f06df3f9b32e5887976936b5fd2e6aa5a4f4f5b))

## 0.0.2

- **FEAT**: Support new models API functionality ([#203](https://github.com/davidmigloz/langchain_dart/issues/203)). ([33ebe746](https://github.com/davidmigloz/langchain_dart/commit/33ebe746b509009ba41e417f36abf267d9d1c2ca))
- **FEAT**: Support new images API functionality ([#202](https://github.com/davidmigloz/langchain_dart/issues/202)). ([fcf21daf](https://github.com/davidmigloz/langchain_dart/commit/fcf21dafbbdf4b1598ed8ddbfe30ebd09da65ada))
- **FEAT**: Support new fine-tuning API functionality ([#201](https://github.com/davidmigloz/langchain_dart/issues/201)). ([f5f44ad8](https://github.com/davidmigloz/langchain_dart/commit/f5f44ad831c87c71ad995567748546b82ee231a4))
- **FEAT**: Support new embeddings API functionality ([#200](https://github.com/davidmigloz/langchain_dart/issues/200)). ([9b43d85b](https://github.com/davidmigloz/langchain_dart/commit/9b43d85b63ddf916c38e7c5d7c65d5be32fa3015))
- **FEAT**: Support new completion API functionality ([#199](https://github.com/davidmigloz/langchain_dart/issues/199)). ([f12f6f57](https://github.com/davidmigloz/langchain_dart/commit/f12f6f577c0e74db6160101796522c8786c4f37e))
- **FEAT**: Support new chat completion API functionality ([#198](https://github.com/davidmigloz/langchain_dart/issues/198)). ([01820d69](https://github.com/davidmigloz/langchain_dart/commit/01820d697c9ffac09f77d2a16a5db6b5e6ed6fc6))
- **FIX**: Handle nullable function call fields when streaming ([#191](https://github.com/davidmigloz/langchain_dart/issues/191)). ([8f23cf16](https://github.com/davidmigloz/langchain_dart/commit/8f23cf16c96f73d69a2abf17f2142b7eb4922a73))

## 0.0.1

- **FIX**: Fix static analysis warning ([#187](https://github.com/davidmigloz/langchain_dart/issues/187)). ([3fe91570](https://github.com/davidmigloz/langchain_dart/commit/3fe915705ca5a8b335333fa5ea94260040aaf0db))
- **FIX**: Several fixes and improvements ([#182](https://github.com/davidmigloz/langchain_dart/issues/182)). ([115e8bef](https://github.com/davidmigloz/langchain_dart/commit/115e8bef43c82d907ce94518fa382657a1237fcc))
- **FEAT**: Support different embedding response formats ([#180](https://github.com/davidmigloz/langchain_dart/issues/180)). ([4f676e87](https://github.com/davidmigloz/langchain_dart/commit/4f676e875f05a837343792c976701fa0cda0076e))
- **FEAT**: Implement openai_dart, a Dart client for OpenAI API ([#178](https://github.com/davidmigloz/langchain_dart/issues/178)). ([fa5d032a](https://github.com/davidmigloz/langchain_dart/commit/fa5d032a6225933a79d4ff039732d893156ac92d))

## 0.0.1-dev.1

- Bootstrap project
