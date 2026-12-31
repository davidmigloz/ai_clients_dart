## 12.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

This release includes [3 coding agent skills](skills/) for setup, error handling, Claude Messages, streaming and tool use. Run `dart run skills@ get` from your project root to install them.

You can resume paused Messages and run Managed Agents on Amazon Bedrock. For [Sonnet 5.6](https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide) and [Opus 5.6](https://platform.claude.com/docs/en/models/opus-5-6/migration-guide), use adaptive thinking and preserve signed thinking blocks between turns. Check the type of `stopDetails` before treating a stop as a refusal.

- **BREAKING** **FIX**: Handle missing GitHub tokens and memory hashes ([#887](https://github.com/davidmigloz/ai_clients_dart/issues/887)). ([1e738137](https://github.com/davidmigloz/ai_clients_dart/commit/1e738137d3be45271d6eb4fd31d08b88353410ca))
- **BREAKING** **FEAT**: Use the stable plugin and telemetry endpoints by default ([#808](https://github.com/davidmigloz/ai_clients_dart/issues/808)). ([335cff60](https://github.com/davidmigloz/ai_clients_dart/commit/335cff6059b3327a66027637feb641b63e055087))
- **BREAKING** **FEAT**: Handle managed tool permissions ([#806](https://github.com/davidmigloz/ai_clients_dart/issues/806)). ([2816bff5](https://github.com/davidmigloz/ai_clients_dart/commit/2816bff54aa8fe2786695dcca0d8ee1e3c362765))
- **BREAKING** **FEAT**: Handle images in MCP tool results ([#804](https://github.com/davidmigloz/ai_clients_dart/issues/804)). ([ec251fe9](https://github.com/davidmigloz/ai_clients_dart/commit/ec251fe9d02007d2ab4f4fc1fa8c671316c4ba05))
- **BREAKING** **FEAT**: Report asynchronous tool results and handle the wait tool ([#801](https://github.com/davidmigloz/ai_clients_dart/issues/801)). ([8da87da8](https://github.com/davidmigloz/ai_clients_dart/commit/8da87da8193737b835642bf27ac7ed142cb2cbed))
- **BREAKING** **FEAT**: Decode key and storage webhook events ([#800](https://github.com/davidmigloz/ai_clients_dart/issues/800)). ([7a17c4d4](https://github.com/davidmigloz/ai_clients_dart/commit/7a17c4d4d677a69f7d604fed9a72dd36485b53ac))
- **BREAKING** **FEAT**: Expose resource IDs on deletion receipts ([#794](https://github.com/davidmigloz/ai_clients_dart/issues/794)). ([c5c8edc3](https://github.com/davidmigloz/ai_clients_dart/commit/c5c8edc376835637f1949184f0762dec2ac2cd86))
- **BREAKING** **FEAT**: Resume Messages and select linked customer billing ([#782](https://github.com/davidmigloz/ai_clients_dart/issues/782)). ([6e609543](https://github.com/davidmigloz/ai_clients_dart/commit/6e6095435c2b40461b0ad354c22b585c1f047728))
- **BREAKING** **FEAT**: Separate incomplete stream output ([#777](https://github.com/davidmigloz/ai_clients_dart/issues/777)). ([c195acdf](https://github.com/davidmigloz/ai_clients_dart/commit/c195acdfe62bc90864b99a473d2a3770874a20ed))
- **BREAKING** **FEAT**: Handle Claude generation stop details ([#772](https://github.com/davidmigloz/ai_clients_dart/issues/772)). ([b860dd2f](https://github.com/davidmigloz/ai_clients_dart/commit/b860dd2fa2c38c5e3574f443e8ee8f4486e9e63e))
- **FEAT**: Decode memory tool commands ([#888](https://github.com/davidmigloz/ai_clients_dart/issues/888)). ([0ed69a88](https://github.com/davidmigloz/ai_clients_dart/commit/0ed69a888cad8036932513bc1706e81bbc40a66a))
- **FEAT**: Ship agent skills with the package ([#837](https://github.com/davidmigloz/ai_clients_dart/issues/837)). ([db6ff262](https://github.com/davidmigloz/ai_clients_dart/commit/db6ff2623b8a87046186edb3b6b0c1a8a42faaf6))
- **FEAT**: Poll remote Compliance sessions ([#832](https://github.com/davidmigloz/ai_clients_dart/issues/832)). ([5830073e](https://github.com/davidmigloz/ai_clients_dart/commit/5830073ec4aeb6630997c4c4de8ceda5d036d65b))
- **FEAT**: Support profile attestations ([#831](https://github.com/davidmigloz/ai_clients_dart/issues/831)). ([43de90e4](https://github.com/davidmigloz/ai_clients_dart/commit/43de90e4e4cdba713bcf2378b7a9563f7ca300a0))
- **FEAT**: Expose workspace privacy and spend status ([#830](https://github.com/davidmigloz/ai_clients_dart/issues/830)). ([a73ef1e4](https://github.com/davidmigloz/ai_clients_dart/commit/a73ef1e41b5d9209758d4d1ed6987e41694dd419))
- **FEAT**: Report projects and tag dimensions ([#829](https://github.com/davidmigloz/ai_clients_dart/issues/829)). ([940a8870](https://github.com/davidmigloz/ai_clients_dart/commit/940a88707b137905ddd4ee234b0a9e17c856314a))
- **FEAT**: Add Compliance case review ([#827](https://github.com/davidmigloz/ai_clients_dart/issues/827)). ([efdbd842](https://github.com/davidmigloz/ai_clients_dart/commit/efdbd842c90d5b0715715c5f92758c4419969de5))
- **FEAT**: Add storage and profile controls ([#824](https://github.com/davidmigloz/ai_clients_dart/issues/824)). ([4b3acbc3](https://github.com/davidmigloz/ai_clients_dart/commit/4b3acbc322963e9a4af56a0df7ec96f409925b18))
- **FEAT**: Manage Claude Tag access bundles ([#823](https://github.com/davidmigloz/ai_clients_dart/issues/823)). ([254f296e](https://github.com/davidmigloz/ai_clients_dart/commit/254f296ec6afb95eb032a97c218b23e40080d4e2))
- **FEAT**: Manage Enterprise connector requests ([#819](https://github.com/davidmigloz/ai_clients_dart/issues/819)). ([02eac4de](https://github.com/davidmigloz/ai_clients_dart/commit/02eac4de2647c6cfc2f2ce548924ac53b7deebe5))
- **FEAT**: Add Academy and organization settings ([#818](https://github.com/davidmigloz/ai_clients_dart/issues/818)). ([520fc6b1](https://github.com/davidmigloz/ai_clients_dart/commit/520fc6b1db36f332435bed44c2f1b57900a5d59a))
- **FEAT**: Add Bedrock sessions and event streams ([#816](https://github.com/davidmigloz/ai_clients_dart/issues/816)). ([976b265f](https://github.com/davidmigloz/ai_clients_dart/commit/976b265fe81015696491c2218dfe2bd699ac7a39))
- **FEAT**: Manage Bedrock agent definitions ([#814](https://github.com/davidmigloz/ai_clients_dart/issues/814)). ([1a5af067](https://github.com/davidmigloz/ai_clients_dart/commit/1a5af06787a8f53d24ebc5e948ae147e90c03acc))
- **FEAT**: Add Bedrock Managed Agents memory ([#812](https://github.com/davidmigloz/ai_clients_dart/issues/812)). ([d47e9e6b](https://github.com/davidmigloz/ai_clients_dart/commit/d47e9e6b1320d775f54f58011c73ac1842e4b0ed))
- **FEAT**: Support Bedrock Runtime token counts ([#807](https://github.com/davidmigloz/ai_clients_dart/issues/807)). ([a672302e](https://github.com/davidmigloz/ai_clients_dart/commit/a672302ec36499058faf8bf7e25d41768e75a386))
- **FEAT**: Limit billable message continuations with `AutoResume` ([#792](https://github.com/davidmigloz/ai_clients_dart/issues/792)). ([ca0ecb2e](https://github.com/davidmigloz/ai_clients_dart/commit/ca0ecb2e353b1d24e5e21f45e4da553e39e378f4))
- **FEAT**: Resume paused message threads ([#787](https://github.com/davidmigloz/ai_clients_dart/issues/787)). ([16450c6e](https://github.com/davidmigloz/ai_clients_dart/commit/16450c6e78b4c96e1a77b1e72560892b64d60359))
- **FIX**: Preserve explicit resets in Messages requests ([#900](https://github.com/davidmigloz/ai_clients_dart/issues/900)). ([e7a9166b](https://github.com/davidmigloz/ai_clients_dart/commit/e7a9166ba43a178759c1f6c64c3517d5822a1148))
- **FIX**: Copy edited JSON maps on web ([#898](https://github.com/davidmigloz/ai_clients_dart/issues/898)). ([aa996848](https://github.com/davidmigloz/ai_clients_dart/commit/aa996848398be720520d391b9049f81db725f22c))
- **FIX**: Redact vault and MCP credentials in diagnostics ([#890](https://github.com/davidmigloz/ai_clients_dart/issues/890)). ([22694e6b](https://github.com/davidmigloz/ai_clients_dart/commit/22694e6b2ee6b10606c63a505e6ffa421b01bbc4))
- **FIX**: Compare nested tool JSON by value ([#885](https://github.com/davidmigloz/ai_clients_dart/issues/885)). ([69da8bca](https://github.com/davidmigloz/ai_clients_dart/commit/69da8bca5c8d0777c6c3d506bd6d6357838e6dee))
- **FIX**: Keep the MCP image beta header across thread turns ([#869](https://github.com/davidmigloz/ai_clients_dart/issues/869)). ([311f8953](https://github.com/davidmigloz/ai_clients_dart/commit/311f8953f757dc066a7a92df3bb59aad35ee37a1))
- **FIX**: Preserve multiline SSE error fields ([#865](https://github.com/davidmigloz/ai_clients_dart/issues/865)). ([7a736d2f](https://github.com/davidmigloz/ai_clients_dart/commit/7a736d2f43fdad39ec0ea38142edba7a9f196c68))
- **FIX**: Preserve fallback credit in Messages ([#863](https://github.com/davidmigloz/ai_clients_dart/issues/863)). ([be0e1b43](https://github.com/davidmigloz/ai_clients_dart/commit/be0e1b43ee6b2a8d4c16768e0a74572d5863951a))
- **FIX**: Preserve configured agent betas ([#833](https://github.com/davidmigloz/ai_clients_dart/issues/833)). ([73556cee](https://github.com/davidmigloz/ai_clients_dart/commit/73556cee8b40656d1d424e1d3c474c1e16d19c90))
- **DOCS**: Check that streams finish before building the final message ([#867](https://github.com/davidmigloz/ai_clients_dart/issues/867)). ([45c23e86](https://github.com/davidmigloz/ai_clients_dart/commit/45c23e8638810e2f5f692901283644d962b3b57f))
- **DOCS**: Explain how to migrate Messages to Claude 5.6 ([#834](https://github.com/davidmigloz/ai_clients_dart/issues/834)). ([5c82b037](https://github.com/davidmigloz/ai_clients_dart/commit/5c82b037b4bc7c8c65c74372133112a90508e529))
- **TEST**: Check the bundled agent skills and examples offline ([#841](https://github.com/davidmigloz/ai_clients_dart/issues/841)). ([996576f1](https://github.com/davidmigloz/ai_clients_dart/commit/996576f16af6cda37d0d89ea1b3aa7c53f386280))

## 11.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

The SDK now defaults to [Claude API `2026-10-21`](https://platform.claude.com/docs/en/api/migration-2026-10-21). Remove legacy sampling parameters or set `apiVersion` to `AnthropicConfig.legacyApiVersion` if you still need them. This release adds typed tool callbacks, [structured output](https://platform.claude.com/docs/en/build-with-claude/structured-outputs), and clients for Claude Platform on AWS, Bedrock, Google Cloud, Vertex AI, and Microsoft Foundry.

- **BREAKING** **FEAT**: Parse structured Messages output into Dart types ([#540](https://github.com/davidmigloz/ai_clients_dart/issues/540)). ([9d5ef592](https://github.com/davidmigloz/ai_clients_dart/commit/9d5ef592d8e2bbcd8961596cde485a5787073743))
- **BREAKING** **FEAT**: Manage Admin webhooks and decode User Profiles events ([#536](https://github.com/davidmigloz/ai_clients_dart/issues/536)). ([be976dd3](https://github.com/davidmigloz/ai_clients_dart/commit/be976dd3b4fff112c22e933aac84da4c4743b669))
- **BREAKING** **FIX**: Preserve unknown Managed Agents permissions and explicit nulls ([#535](https://github.com/davidmigloz/ai_clients_dart/issues/535)). ([ee603999](https://github.com/davidmigloz/ai_clients_dart/commit/ee60399977910fd3e2745190e702179b0ef10a1d))
- **BREAKING** **FEAT**: Add web fetch URL restrictions, custom documents, and uploaded image sources ([#533](https://github.com/davidmigloz/ai_clients_dart/issues/533)). ([bf1543a4](https://github.com/davidmigloz/ai_clients_dart/commit/bf1543a4bae2fd0a2f0df37939c9e853cb6632bb))
- **BREAKING** **FEAT**: Add inline tool definitions for mid-conversation tool changes ([#527](https://github.com/davidmigloz/ai_clients_dart/issues/527)). ([a80906ad](https://github.com/davidmigloz/ai_clients_dart/commit/a80906ad498f1ed51cf3ca5b2e5baa2d95f0c1bd))
- **BREAKING** **FIX**: Preserve unfamiliar stop reasons in Messages and batches ([#525](https://github.com/davidmigloz/ai_clients_dart/issues/525)). ([fd50cf79](https://github.com/davidmigloz/ai_clients_dart/commit/fd50cf7916b3b7c1c441af5238bc7ab04b57b433))
- **BREAKING** **FIX**: Preserve Messages stream errors and unknown batch results ([#522](https://github.com/davidmigloz/ai_clients_dart/issues/522)). ([78628568](https://github.com/davidmigloz/ai_clients_dart/commit/786285684f415615064b6cf439cdf87e225cea32))
- **BREAKING** **FEAT**: Authenticate with workload identity or OAuth bearer tokens ([#513](https://github.com/davidmigloz/ai_clients_dart/issues/513)). ([39a786dd](https://github.com/davidmigloz/ai_clients_dart/commit/39a786dd491cdc9de6496a5dc05b5a4a1fdd6ce1))
- **BREAKING** **FEAT**: Add the Messages MCP connector and pin tool listings ([#511](https://github.com/davidmigloz/ai_clients_dart/issues/511)). ([e4a5b594](https://github.com/davidmigloz/ai_clients_dart/commit/e4a5b5946bf0bb15408bc111ab7b144c87c5d1c1))
- **BREAKING** **FEAT**: Configure Managed Agents workflows and inspect thread snapshots ([#508](https://github.com/davidmigloz/ai_clients_dart/issues/508)). ([65d37f84](https://github.com/davidmigloz/ai_clients_dart/commit/65d37f840e5ebbdb0fd5044c8e51855a31e440e3))
- **BREAKING** **FEAT**: Configure Managed Agents identities and automatic tool permissions ([#504](https://github.com/davidmigloz/ai_clients_dart/issues/504)). ([73a1787d](https://github.com/davidmigloz/ai_clients_dart/commit/73a1787d3dc5e58de52d9c951a44918c93071adb))
- **BREAKING** **FEAT**: Continue server-held Messages threads and request signed compaction ([#497](https://github.com/davidmigloz/ai_clients_dart/issues/497)). ([e47e4eb9](https://github.com/davidmigloz/ai_clients_dart/commit/e47e4eb91517028ab73172d3bd219cbd1ab48a6b))
- **BREAKING** **FEAT**: Expose model capabilities and workspace routing ([#496](https://github.com/davidmigloz/ai_clients_dart/issues/496)). ([65b53e07](https://github.com/davidmigloz/ai_clients_dart/commit/65b53e07324c13973fa3045d919630bd79a144af))
- **BREAKING** **FEAT**: Default to Claude API `2026-10-21` and validate Messages inputs ([#495](https://github.com/davidmigloz/ai_clients_dart/issues/495)). ([4abc943e](https://github.com/davidmigloz/ai_clients_dart/commit/4abc943e7f411c2d93ea94d5a6caff64a488cacb))
- **FEAT**: Iterate through cursor pages and items lazily ([#557](https://github.com/davidmigloz/ai_clients_dart/issues/557)). ([e27db83c](https://github.com/davidmigloz/ai_clients_dart/commit/e27db83cfc4b36f343d945f68664e43a4c42ef0e))
- **FEAT**: Run browser and computer actions with application executors ([#554](https://github.com/davidmigloz/ai_clients_dart/issues/554)). ([256d60a2](https://github.com/davidmigloz/ai_clients_dart/commit/256d60a22e02633ea0b208319a4d44c7e4cb0c40))
- **FEAT**: Manage Claude Enterprise plugins and marketplaces ([#552](https://github.com/davidmigloz/ai_clients_dart/issues/552)). ([ec345e2f](https://github.com/davidmigloz/ai_clients_dart/commit/ec345e2f04952097523e7524db2856cf2c5aaf88))
- **FEAT**: Expose request, workspace, and trace IDs on Messages responses ([#551](https://github.com/davidmigloz/ai_clients_dart/issues/551)). ([7db6d3ec](https://github.com/davidmigloz/ai_clients_dart/commit/7db6d3ec11f6c2b92a81a9502bc67c464be904d6))
- **FEAT**: Compact replay history between Messages tool turns ([#550](https://github.com/davidmigloz/ai_clients_dart/issues/550)). ([441ab9d2](https://github.com/davidmigloz/ai_clients_dart/commit/441ab9d243576fbbf9058bc2d483648c044c1ebb))
- **FEAT**: Manage Claude Tag settings and access bundles ([#548](https://github.com/davidmigloz/ai_clients_dart/issues/548)). ([46eaa515](https://github.com/davidmigloz/ai_clients_dart/commit/46eaa51581d26b764eec8917cd9e0ae9e0c81102))
- **FEAT**: Manage OTLP telemetry destinations ([#546](https://github.com/davidmigloz/ai_clients_dart/issues/546)). ([db7ed347](https://github.com/davidmigloz/ai_clients_dart/commit/db7ed3472558d82429288f7f1b0ee89d76de6f7b))
- **FEAT**: Run Messages tools with typed Dart callbacks ([#545](https://github.com/davidmigloz/ai_clients_dart/issues/545)). ([80a66377](https://github.com/davidmigloz/ai_clients_dart/commit/80a663771509b989200f3a158fad03500175d80d))
- **FEAT**: Connect to Google Cloud, Vertex AI, and Microsoft Foundry ([#544](https://github.com/davidmigloz/ai_clients_dart/issues/544)). ([1bc8ddb2](https://github.com/davidmigloz/ai_clients_dart/commit/1bc8ddb2c9a29930e669d4e467430feeea8378b0))
- **FEAT**: Read Claude Enterprise activity analytics ([#543](https://github.com/davidmigloz/ai_clients_dart/issues/543)). ([0437ff24](https://github.com/davidmigloz/ai_clients_dart/commit/0437ff244c195a861888070f544c1cb687525c33))
- **FEAT**: Connect to Amazon Bedrock Mantle and Runtime ([#542](https://github.com/davidmigloz/ai_clients_dart/issues/542)). ([9f6e1990](https://github.com/davidmigloz/ai_clients_dart/commit/9f6e1990ac3687337a609461e54f5ffa9ee5fc55))
- **FEAT**: Read legacy Console and Enterprise reports ([#541](https://github.com/davidmigloz/ai_clients_dart/issues/541)). ([5b7535c1](https://github.com/davidmigloz/ai_clients_dart/commit/5b7535c1894d111b9d070dcc0b241130834e756b))
- **FEAT**: Connect to Claude Platform on AWS with an AWS key or SigV4 ([#538](https://github.com/davidmigloz/ai_clients_dart/issues/538)). ([0498003a](https://github.com/davidmigloz/ai_clients_dart/commit/0498003a862fdb9f05a18acf71f9bff91c291e7c))
- **FEAT**: Report usage and cost by model, actor, and workspace ([#534](https://github.com/davidmigloz/ai_clients_dart/issues/534)). ([5ddb35f8](https://github.com/davidmigloz/ai_clients_dart/commit/5ddb35f8306e9def67b08beb01e5266ff96d33cc))
- **FEAT**: Manage customer-managed encryption keys ([#532](https://github.com/davidmigloz/ai_clients_dart/issues/532)). ([f2e2ab8c](https://github.com/davidmigloz/ai_clients_dart/commit/f2e2ab8c1fa18d4bd4f09d0f330f50b03e9c118f))
- **FEAT**: Manage federation rules and workspace bindings ([#530](https://github.com/davidmigloz/ai_clients_dart/issues/530)). ([337256d3](https://github.com/davidmigloz/ai_clients_dart/commit/337256d3b013294d74d6bdab81a284a9a5660f30))
- **FEAT**: Decode browser and computer actions into Dart types ([#529](https://github.com/davidmigloz/ai_clients_dart/issues/529)). ([6a27698f](https://github.com/davidmigloz/ai_clients_dart/commit/6a27698ff4dabe7fa09bd8e8166e67233043399e))
- **FEAT**: Manage Admin service accounts and workspace memberships ([#528](https://github.com/davidmigloz/ai_clients_dart/issues/528)). ([f1995e68](https://github.com/davidmigloz/ai_clients_dart/commit/f1995e686f9c629b3ddb8790e5b131c5db93f019))
- **FEAT**: Manage Workload Identity Federation issuers ([#524](https://github.com/davidmigloz/ai_clients_dart/issues/524)). ([9cd09e70](https://github.com/davidmigloz/ai_clients_dart/commit/9cd09e70e1d65d2037b765e7017eb3aeb6427f2b))
- **FEAT**: Support Files uploads and downloads on Dart Web ([#520](https://github.com/davidmigloz/ai_clients_dart/issues/520)). ([f6c4d356](https://github.com/davidmigloz/ai_clients_dart/commit/f6c4d356d303710ad890eb3e36cd59a88cc3920e))
- **FEAT**: Add Files and Skills workspace routing and legacy Files cursors ([#518](https://github.com/davidmigloz/ai_clients_dart/issues/518)). ([9c52eeaf](https://github.com/davidmigloz/ai_clients_dart/commit/9c52eeafd9731e4906c14b444644899a7a0bc2f5))
- **FEAT**: Manage MCP tunnels and CA certificates ([#517](https://github.com/davidmigloz/ai_clients_dart/issues/517)). ([35f0734c](https://github.com/davidmigloz/ai_clients_dart/commit/35f0734c9a4ea60be1d4d82e62544f8e0ab84a8a))
- **FEAT**: Manage Enterprise RBAC, spend limits, and sign-out ([#514](https://github.com/davidmigloz/ai_clients_dart/issues/514)). ([bfc1a694](https://github.com/davidmigloz/ai_clients_dart/commit/bfc1a694ba1f38bc70e050eba4f61d3111f07f98))
- **FEAT**: Manage agent environments, worker queues, and work leases ([#512](https://github.com/davidmigloz/ai_clients_dart/issues/512)). ([50d39c4d](https://github.com/davidmigloz/ai_clients_dart/commit/50d39c4dfcfb15c02759848d7110d92145bbdbee))
- **FEAT**: Read Compliance app content and session transcripts ([#509](https://github.com/davidmigloz/ai_clients_dart/issues/509)). ([ceed6fd4](https://github.com/davidmigloz/ai_clients_dart/commit/ceed6fd4a814409fd9e60d30c37081f6e6e3d190))
- **FEAT**: Manage organization users, API keys, workspaces, and rate limits ([#510](https://github.com/davidmigloz/ai_clients_dart/issues/510)). ([17ace217](https://github.com/davidmigloz/ai_clients_dart/commit/17ace217d7b230f5dd2c73502754900c3ec256e1))
- **FEAT**: Read the Compliance Activity Feed and organization directory ([#505](https://github.com/davidmigloz/ai_clients_dart/issues/505)). ([6c0b26d1](https://github.com/davidmigloz/ai_clients_dart/commit/6c0b26d1960c5c83e03b1a13d02df055c5a44b4b))
- **FEAT**: Edit Messages context and recover thread history ([#500](https://github.com/davidmigloz/ai_clients_dart/issues/500)). ([2c4d9f88](https://github.com/davidmigloz/ai_clients_dart/commit/2c4d9f880bdd95c925c61cf9d6e72a7399d451de))
- **FEAT**: Add generally available User Profiles and enforcement details ([#499](https://github.com/davidmigloz/ai_clients_dart/issues/499)). ([ef483ed3](https://github.com/davidmigloz/ai_clients_dart/commit/ef483ed383f87bfadcbf36c1e5724c1f013e6e0d))
- **FIX**: Preserve citations and cache control in nested tool results ([#560](https://github.com/davidmigloz/ai_clients_dart/issues/560)). ([355327ab](https://github.com/davidmigloz/ai_clients_dart/commit/355327abe239e706e2ef2c0d97cbfa8d6386228a))
- **FIX**: Read OAuth tokens from the environment ([#555](https://github.com/davidmigloz/ai_clients_dart/issues/555)). ([d7ab8024](https://github.com/davidmigloz/ai_clients_dart/commit/d7ab8024e6cac003189dda7cc7059252ab78cfd0))
- **FIX**: Accept untyped empty metadata in legacy User Profiles updates ([#553](https://github.com/davidmigloz/ai_clients_dart/issues/553)). ([95a59e49](https://github.com/davidmigloz/ai_clients_dart/commit/95a59e49c15ebf2e88fbbcd18a446a1b9a170fea))
- **FIX**: Redact credentials from typed stream errors ([#549](https://github.com/davidmigloz/ai_clients_dart/issues/549)). ([dc55c434](https://github.com/davidmigloz/ai_clients_dart/commit/dc55c434ae1a8168fb5c2fc8d7143f31299022d4))
- **FIX**: Redact credentials from malformed response diagnostics ([#547](https://github.com/davidmigloz/ai_clients_dart/issues/547)). ([819dd0b8](https://github.com/davidmigloz/ai_clients_dart/commit/819dd0b82787028705030d9d8a43803429921573))
- **FIX**: Reject worker and tunnel redirects and filter Compliance metadata ([#539](https://github.com/davidmigloz/ai_clients_dart/issues/539)). ([174b3192](https://github.com/davidmigloz/ai_clients_dart/commit/174b319234977d8a2974ff82966a586385d63036))
- **FIX**: Preserve nullable collections and explicit null citations ([#537](https://github.com/davidmigloz/ai_clients_dart/issues/537)). ([f395170d](https://github.com/davidmigloz/ai_clients_dart/commit/f395170dd05d6c8b93624320dfb6ec7586142bc1))
- **FIX**: Preserve explicit nulls in legacy User Profiles responses ([#531](https://github.com/davidmigloz/ai_clients_dart/issues/531)). ([c295d78d](https://github.com/davidmigloz/ai_clients_dart/commit/c295d78d4dd9a81018fa40278c19c137ecfb7751))
- **FIX**: Redact credentials from streaming and file errors ([#526](https://github.com/davidmigloz/ai_clients_dart/issues/526)). ([458129a8](https://github.com/davidmigloz/ai_clients_dart/commit/458129a8681ac3b65d417448c8647cf9835d2979))
- **FIX**: Protect request credentials across redirects ([#523](https://github.com/davidmigloz/ai_clients_dart/issues/523)). ([63d32207](https://github.com/davidmigloz/ai_clients_dart/commit/63d32207f210e4d2587bfa0bac47ef6d4d8f3a47))
- **FIX**: Encode opaque resource IDs as single path segments ([#521](https://github.com/davidmigloz/ai_clients_dart/issues/521)). ([ace9110d](https://github.com/davidmigloz/ai_clients_dart/commit/ace9110db4813fa5550a0baa744a05c029641231))
- **FIX**: Preserve Managed Agents wire values and validate memory paths ([#519](https://github.com/davidmigloz/ai_clients_dart/issues/519)). ([4635874c](https://github.com/davidmigloz/ai_clients_dart/commit/4635874ced952fb2855bd9254f6ecbfca5ae04e2))
- **FIX**: Apply configured HTTP timeouts to streaming and file operations ([#515](https://github.com/davidmigloz/ai_clients_dart/issues/515)). ([c4cb8958](https://github.com/davidmigloz/ai_clients_dart/commit/c4cb89586b6072bb311bc91ab5ab1f3f3670dc8c))
- **FIX**: Prevent streaming and retry dispatch after client closure ([#506](https://github.com/davidmigloz/ai_clients_dart/issues/506)). ([ef0b8c27](https://github.com/davidmigloz/ai_clients_dart/commit/ef0b8c2759cb866d4c783f4a5cfeeb5cdb681553))
- **FIX**: Retain request IDs and typed errors when HTTP error bodies are malformed ([#502](https://github.com/davidmigloz/ai_clients_dart/issues/502)). ([c3c09c75](https://github.com/davidmigloz/ai_clients_dart/commit/c3c09c757afff5644d33a7cc8100083db859f7b4))
- **FIX**: Stop pending requests when canceled or when the client closes ([#501](https://github.com/davidmigloz/ai_clients_dart/issues/501)). ([456c511a](https://github.com/davidmigloz/ai_clients_dart/commit/456c511acb34433784011ce399048ed591645525))
- **DOCS**: Update API documentation and runnable examples ([#559](https://github.com/davidmigloz/ai_clients_dart/issues/559)). ([0170d469](https://github.com/davidmigloz/ai_clients_dart/commit/0170d4696843b6d21a80a6124347d2f05f65f302))
- **TEST**: Use platform JSON parser offsets in redaction tests ([#556](https://github.com/davidmigloz/ai_clients_dart/issues/556)). ([4fa65355](https://github.com/davidmigloz/ai_clients_dart/commit/4fa65355618055e3bff887733bb89e744cdf6492))

## 10.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Use uploaded files as [document sources](https://platform.claude.com/docs/en/build-with-claude/pdf-support) through `DocumentSource.file(fileId)`, and retain their file IDs in decoded and accumulated response citations. Streaming and batch-result cancellation now interrupts stalled requests promptly, while HTTP failures preserve provider request IDs and safe retry metadata for diagnostics. Exhaustive switches over `DocumentSource` must handle `FileDocumentSource`.

- **BREAKING** **FEAT**: Add file document sources ([#431](https://github.com/davidmigloz/ai_clients_dart/issues/431)). ([e719d02b](https://github.com/davidmigloz/ai_clients_dart/commit/e719d02b41624a134d55f86d1b5ee330ccda21b0))
- **FIX**: Retain resource error request IDs ([#447](https://github.com/davidmigloz/ai_clients_dart/issues/447)). ([f58ef563](https://github.com/davidmigloz/ai_clients_dart/commit/f58ef5636e6a6d624fb5bb90a63b873a6d525867))
- **FIX**: Retain stream error request IDs ([#445](https://github.com/davidmigloz/ai_clients_dart/issues/445)). ([1396797b](https://github.com/davidmigloz/ai_clients_dart/commit/1396797bbd70ddfd0b40c975e9929128c279144e))
- **FIX**: Retain document citation file IDs ([#441](https://github.com/davidmigloz/ai_clients_dart/issues/441)). ([8835eabb](https://github.com/davidmigloz/ai_clients_dart/commit/8835eabbce2725eb45840f8836613a88e55b6e36))
- **FIX**: Abort stalled streaming requests ([#432](https://github.com/davidmigloz/ai_clients_dart/issues/432)). ([230b8dc3](https://github.com/davidmigloz/ai_clients_dart/commit/230b8dc3f59e1b58462f66864cf6574c7bf76d9e))

## 9.0.1

Prevents Messages response deserialization from failing when `usage.service_tier` is empty or unrecognized. These values now deserialize to `null`, while known service tiers retain their existing behavior.

- **FIX**: tolerate unknown service_tier values in responses ([#412](https://github.com/davidmigloz/ai_clients_dart/issues/412)). ([67cb0bdc](https://github.com/davidmigloz/ai_clients_dart/commit/67cb0bdcaa2112ab944eaf642f58e9aca723e324))

## 9.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Requires Dart 3.12 or later; upgrade your Dart SDK or the Dart SDK bundled with Flutter before updating this package.

- **BREAKING** **CHORE**: Require Dart >=3.12.0 and align compatible development tooling ([#309](https://github.com/davidmigloz/ai_clients_dart/issues/309)). ([804bf19b](https://github.com/davidmigloz/ai_clients_dart/commit/804bf19b499665aebfd40344def09a74a07a814b))

## 8.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs to the Anthropic OpenAPI spec shipped with python SDK 1.3.0, covering the [Claude Fable 5.1 / Mythos 5.1](https://www.anthropic.com/claude-fable-and-mythos-5-1) launch and the July–September [release notes](https://platform.claude.com/docs/en/release-notes/overview): [preserved-thinking](https://platform.claude.com/docs/en/build-with-claude/thinking) controls (`ThinkingBlockBinding`, `Message.inputTransformations`, `ThinkingDisplayMode.updates` progress updates), turn-scoped and effort-only [mid-conversation system messages](https://platform.claude.com/docs/en/build-with-claude/mid-conversation-system-messages) (`InputMessage.system(clearAt:)`, `InputMessage.systemEffort`), the GA computer-use and [browser-use](https://platform.claude.com/docs/en/agents-and-tools/tool-use/browser-use-tool) toolsets with `browser_state` tool results, image `transformations`, container skills, `FallbacksParam.defaultMode()`, the now-GA Files and Skills APIs (cursor pagination, file expiration, multi-file `SkillFile` uploads), user-profile access types, and Managed Agents budgets, advisor roster entries and per-tool configs. It also adds the typed `ThinkingInputBlock`/`RedactedThinkingInputBlock` request variants and `Message.toInputMessage()` for replaying assistant turns with thinking intact (surfaced by [genkit-dart#400](https://github.com/genkit-ai/genkit-dart/pull/400)), and defaults docs and examples to `claude-sonnet-5`. **Breaking:** the `mid_conv_system` block is removed in favour of `InputMessage.system(...)`, the `fallbacks`/`container` request fields became typed unions, the Files, Skills and user-profile models follow the GA shapes, Managed Agents tool configs and rosters are sealed unions, and several exported sealed unions gained variants — see the Migration Guide.

- **BREAKING** **FEAT**: Fable 5.1, toolsets, Files/Skills GA ([#302](https://github.com/davidmigloz/ai_clients_dart/issues/302)). ([7adfe29c](https://github.com/davidmigloz/ai_clients_dart/commit/7adfe29c60c2a0c21b864e41854f265a9a1a350e))
- **BREAKING** **FEAT**: Thinking input blocks and replay helper ([#300](https://github.com/davidmigloz/ai_clients_dart/issues/300)). ([61a646e2](https://github.com/davidmigloz/ai_clients_dart/commit/61a646e275d67e2549424dfeddc3866aca3e47ad))

## 7.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds the beta [Dreams API](https://platform.claude.com/docs/en/managed-agents/dreams) (`client.dreams`) for asynchronous memory-consolidation jobs over memory stores and session transcripts, mid-conversation tool changes that add or remove tools between turns via `tool_addition`/`tool_removal` blocks while preserving the prompt cache, and a `strict`/`best_effort` [redemption mode](https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback) for fallback credit tokens, with the outcome reported on the new `Usage.fallbackCredit` field. **Breaking:** `MessageCreateRequest.fallbackCreditToken` changed from `String?` to `FallbackCreditTokenParam?` to carry the new redemption mode. Also adds managed-agent [effort levels](https://platform.claude.com/docs/en/build-with-claude/effort#effort-levels), `initialEvents` session seeding, and new environment/memory-store webhook events, and switches memory store endpoints to the `agent-memory-2026-07-22` beta header (replacing `managed-agents-2026-04-01`).

- **BREAKING** **FEAT**: Dreams API, tool changes, fallback credits ([#283](https://github.com/davidmigloz/ai_clients_dart/issues/283)). ([9dde9c91](https://github.com/davidmigloz/ai_clients_dart/commit/9dde9c915052c21c46920457d938007bc16e2c88))
- **FIX**: Adopt agent-memory-2026-07-22 beta header ([#279](https://github.com/davidmigloz/ai_clients_dart/issues/279)). ([7e57914f](https://github.com/davidmigloz/ai_clients_dart/commit/7e57914f4349d6463890b7ef02f315a8374388a7))

## 6.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs to Anthropic OpenAPI spec `506a5ad7`, adding [Claude Sonnet 5](https://platform.claude.com/docs/en/about-claude/models/whats-new-sonnet-5) (`claude-sonnet-5`), the `web_search_20260318`/`web_fetch_20260318` built-in tool versions with the new `responseInclusion` control, and Managed Agents parity: [event-delta streaming](https://platform.claude.com/docs/en/managed-agents/events-and-streaming#event-deltas), credential injection location for env-var vault credentials, per-session agent overrides, backward session pagination, and 13 new agent/deployment webhook events. **Breaking:** `user_profile_id` moved from the message request body to the `anthropic-user-profile-id` header (now a `userProfileId` method parameter), and two closed-enum `String` fields are now typed enums (`SpanModelUsage.speed`, `WebSearchResultError.errorCode`). Also fixes two `buildUrl` edge cases with custom base URLs: a trailing slash no longer produces a double slash in the path (which some gateways 404 on), and query params embedded in the base URL (including repeated keys) are now preserved instead of being dropped or collapsed.

- **BREAKING** **FEAT**: Sonnet 5, web tool 20260318 & Managed Agents parity ([#268](https://github.com/davidmigloz/ai_clients_dart/issues/268)). ([04d74218](https://github.com/davidmigloz/ai_clients_dart/commit/04d742186d64b43e8a7e622ae8a4f5042abe1a1d))
- **FIX**: Preserve repeated base URL query params in buildUrl ([#278](https://github.com/davidmigloz/ai_clients_dart/issues/278)). ([b5dbb725](https://github.com/davidmigloz/ai_clients_dart/commit/b5dbb7250cee269cdd26aac734296406c72d2c61))
- **FIX**: Avoid double slash when base URL has a trailing slash ([#271](https://github.com/davidmigloz/ai_clients_dart/issues/271)). ([d35d49bf](https://github.com/davidmigloz/ai_clients_dart/commit/d35d49bffa9d4be45659d1fa2f65f5b9a8c33292))

## 5.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Syncs to the latest Anthropic OpenAPI spec (cross-checked field-for-field against `anthropic-sdk-python`). Adds the new `code_execution_20260521` code-execution tool version — now the default for both the GA `BuiltInTool.codeExecution(...)` and the beta `CodeExecutionTool` — plus the **fallback refusal trigger** (`FallbackBlock.trigger`, a new `FallbackRefusalTrigger` that explains *why* a model handed over at a fallback hop) and the `session.updated` webhook event (`WebhookSessionUpdatedEventData`). **The breaking surface is small and won't affect most users:** `FallbackBlock`/`FallbackInputBlock` are normally consumed via `fromJson`, so pure-deserialization callers are unaffected; the only behavioral change is the code-execution default version, which you can pin by passing `type` explicitly. See the [Migration Guide](MIGRATION.md) for details.

- **BREAKING** **FEAT**: Fallback refusal trigger + code-exec tool ([#262](https://github.com/davidmigloz/ai_clients_dart/issues/262)). ([d2a57c88](https://github.com/davidmigloz/ai_clients_dart/commit/d2a57c8803f1a987231702bffc3aef16dacac42e))

## 4.2.0

Adds [scheduled deployments](https://platform.claude.com/docs/en/managed-agents/scheduled-deployments) for Managed Agents — run an agent session on a cron schedule (or on demand) through the new `client.deployments` and `client.deploymentRuns` beta resources, with each firing producing a deployment run. Also introduces the beta [Fallback API](https://platform.claude.com/docs/en/build-with-claude/handling-stop-reasons) for Messages — supply a `fallbacks` chain to automatically re-run a refused request on another model (e.g. [Fable 5](https://platform.claude.com/docs/en/about-claude/models/introducing-claude-fable-5-and-claude-mythos-5)) or retry manually with a refusal credit token — plus environment-variable vault credentials for Managed Agents. Also fixes a latent runtime crash where passing an untyped empty literal (e.g. `UpdateSessionParams(vaultIds: [])`) to the `Update*Params` family threw a `TypeError`.

- **FEAT**: Scheduled deployments (Managed Agents) ([#259](https://github.com/davidmigloz/ai_clients_dart/issues/259)). ([a784bc63](https://github.com/davidmigloz/ai_clients_dart/commit/a784bc63c942142ad9ecb4eca77d835b18b60f6e))
- **FEAT**: Fallback API and env-var vault credentials ([#258](https://github.com/davidmigloz/ai_clients_dart/issues/258)). ([5b2ca762](https://github.com/davidmigloz/ai_clients_dart/commit/5b2ca7628563b24d24b9d7148c209ce93320bcd7))
- **FIX**: Safe casts for Update*Params sentinel collections ([#260](https://github.com/davidmigloz/ai_clients_dart/issues/260)). ([34e24c73](https://github.com/davidmigloz/ai_clients_dart/commit/34e24c738dfc4f1fa5fa8e72eeae450b07470898))

## 4.1.0

Completes field-level parity for the **advisor** and **computer-use** built-in beta tools, whose parameters were previously dropped on the Dart side and silently lost on serialization. `AdvisorTool` now carries `allowedCallers`, `deferLoading`, and `strict`; `ComputerUseTool` adds those plus `inputExamples` (all versions) and `enableZoom` (only on the `computer_20251124` tool version). See the [Anthropic API release notes](https://platform.claude.com/docs/en/release-notes/overview) for the underlying tool updates.

- **FEAT**: Add advisor & computer-use tool fields ([#253](https://github.com/davidmigloz/ai_clients_dart/issues/253)). ([9cc55a80](https://github.com/davidmigloz/ai_clients_dart/commit/9cc55a80130350409f76f2c3f493de7b0a3d2494))

## 4.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Refreshes the package to the latest Anthropic OpenAPI spec for the [Claude Opus 4.8](https://www.anthropic.com/news/claude-opus-4-8) release. Adds **mid-conversation system messages** — the new `mid_conv_system` content block (via `InputContentBlock.midConversationSystem`) updates system instructions inside the `messages` array without a separate user turn or disrupting prompt caching — plus the spec's new `system` message role (`MessageRole.system`, `InputMessage.system(...)` / `systemBlocks(...)`), an `outputTokensDetails` reasoning-token breakdown on `Usage`/`MessageDeltaUsage`, and a nullable `stopReason` on advisor results. **The breaking surface is very small and won't affect most users:** the only breaks are one new variant on the exported sealed union `InputContentBlock` and one new value (`system`) on the `MessageRole` enum, which affect only code that `switch`es over those types *exhaustively* without a wildcard or `Unknown*`/`default` branch. Pure-deserialization consumers are unaffected.

- **BREAKING** **FEAT**: Mid-conversation system + token details ([#241](https://github.com/davidmigloz/ai_clients_dart/issues/241)). ([e833e07f](https://github.com/davidmigloz/ai_clients_dart/commit/e833e07f8088d90c25b7cc0e3f6f9c028d833ddf))

## 3.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Completes the four-part Anthropic spec refresh and layers on several beta capabilities: [prompt-cache diagnostics](https://platform.claude.com/docs/en/build-with-claude/cache-diagnostics) (pass `DiagnosticsParam.previousMessageId` and read `Message.diagnostics?.cacheMissReason` to learn *why* a cache prefix diverged), full request- and response-side [search-result citations](https://docs.anthropic.com/en/docs/build-with-claude/search-results) for grounding answers in your own RAG content, multiagent orchestration with outcome evaluations and rubrics, Session Threads (CRUD + streaming), inbound webhook event parsing, and MCP-OAuth credential validation. Also tolerates missing/null `signature` on streamed `ThinkingBlock`s from Anthropic-compatible servers (e.g. MiniMax). **Breaking:** the surface is small and mostly forward-compatibility hardening — new variants were added to the exported sealed unions `Citation`, `InputContentBlock`, `SessionEvent`, and `EventParams`, so only code with exhaustive `switch` statements that lack a wildcard/`Unknown*` branch needs updating; additionally `UserProfile.relationship` is now a required constructor parameter. Pure-deserialization consumers are unaffected.

- **BREAKING** **FEAT**: Cache diagnostics, session & skill updates ([#236](https://github.com/davidmigloz/ai_clients_dart/issues/236)). ([6d1d488f](https://github.com/davidmigloz/ai_clients_dart/commit/6d1d488f7d0ff3f768dc21da4342dc7cff81694c))
- **BREAKING** **FEAT**: Request-side search_result blocks & per-citation locations ([#235](https://github.com/davidmigloz/ai_clients_dart/issues/235)). ([1f10a79f](https://github.com/davidmigloz/ai_clients_dart/commit/1f10a79fbdfc8c267e3125413cb265b9e7dce540))
- **BREAKING** **FEAT**: Support search_result_location citations and add Unknown fallback ([#233](https://github.com/davidmigloz/ai_clients_dart/issues/233)). ([68e0f797](https://github.com/davidmigloz/ai_clients_dart/commit/68e0f7972ca93d40038f4969b27a0f05fa3e66dd))
- **BREAKING** **FEAT**: Add multiagent orchestration, outcome evaluations & rubrics ([#230](https://github.com/davidmigloz/ai_clients_dart/issues/230)). ([d7ac4376](https://github.com/davidmigloz/ai_clients_dart/commit/d7ac4376119b0e3fd2f3b3139ba7ce371e6198b6))
- **BREAKING** **FEAT**: Spec refresh, relationship + thread IDs ([#223](https://github.com/davidmigloz/ai_clients_dart/issues/223)). ([3c6a4bdc](https://github.com/davidmigloz/ai_clients_dart/commit/3c6a4bdc85d59b6a076e9141bee7ff839cc570bd))
- **FEAT**: Add webhook events & credential validation ([#231](https://github.com/davidmigloz/ai_clients_dart/issues/231)). ([075005a6](https://github.com/davidmigloz/ai_clients_dart/commit/075005a6a0d0a18abb9c5eba38b49406441d0213))
- **FEAT**: Add Session Threads (CRUD + streaming) ([#224](https://github.com/davidmigloz/ai_clients_dart/issues/224)). ([5367e35b](https://github.com/davidmigloz/ai_clients_dart/commit/5367e35bf9f95ee74981130325d4b4cedbdf8109))
- **FIX**: Tolerate missing/null signature on ThinkingBlock.fromJson ([#226](https://github.com/davidmigloz/ai_clients_dart/issues/226)). ([9e17743a](https://github.com/davidmigloz/ai_clients_dart/commit/9e17743a6293e51e165aee4863d77f4998e6c72d))
- **CHORE**: Fix use_null_aware_elements lint flagged by Dart 3.12 ([#232](https://github.com/davidmigloz/ai_clients_dart/issues/232)). ([31ac5efc](https://github.com/davidmigloz/ai_clients_dart/commit/31ac5efcaf8367e844a3485f80a6c0e6219af7cb))

## 2.2.0

Adds the [Memory Stores beta API](https://docs.claude.com/en/docs/build-with-claude/memory-stores) — 14 new endpoints exposed under `client.memoryStores` with child accessors for memories and memory versions. Memory Stores let you persist named memories that can be mounted into agent sessions, with append-only versioning, content-SHA preconditions, view modes (`basic`/`full`), and per-version redaction. Surfaces the full data model (`MemoryStore`, `Memory`, `MemoryVersion`, sealed `MemoryListItem`/`MemoryPrecondition`, `ManagedAgentActor`), three new enums, patch-style update params with null-as-delete metadata semantics, and three memory-specific error classes. `SessionResource` is extended with a new `memory_store` variant for mounting stores into agent sessions.

- **FEAT**: Add Memory Stores beta API ([#207](https://github.com/davidmigloz/ai_clients_dart/issues/207)). ([3e8d88d3](https://github.com/davidmigloz/ai_clients_dart/commit/3e8d88d3d9985d32ae6df6303bc2b786c5d2b781))

## 2.1.0

Adds support for [Claude Opus 4.7](https://www.anthropic.com/news/claude-opus-4-7) and refreshes the package to the latest Anthropic OpenAPI spec. Introduces the User Profiles beta API — 5 endpoints exposed as `client.userProfiles` for registering end-user profiles with metadata, per-feature trust grants, and short-lived enrollment URLs. Also extends `EffortLevel` with `xhigh`, adds `TokenTaskBudget` and `OutputConfig.taskBudget` for client-side compaction budgets, wires optional `encrypted_content` through compaction blocks, and adds `MessageCreateRequest.userProfileId` for end-user profile routing.

- **FEAT**: Add User Profiles beta API ([#193](https://github.com/davidmigloz/ai_clients_dart/issues/193)). ([c2d74a9f](https://github.com/davidmigloz/ai_clients_dart/commit/c2d74a9f438d878cad43ab0457ab3d6f651b563e))
- **FEAT**: Add Claude Opus 4.7 and refresh OpenAPI spec ([#191](https://github.com/davidmigloz/ai_clients_dart/issues/191)). ([b291f445](https://github.com/davidmigloz/ai_clients_dart/commit/b291f445e1c3760dd0686b421e779fdc95aa6e34))

## 2.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

Adds the beta [advisor tool](https://claude.com/blog/the-advisor-strategy) for pairing a faster executor model with a stronger advisor model in a single request, plus `MCPToolUseBlock`/`MCPToolResultBlock` content types for mid-generation MCP tool calls. All examples migrate from deprecated `claude-sonnet-4-20250514` to `claude-sonnet-4-6` ahead of the June 15, 2026 end-of-life. **Breaking:** six `Session` fields moved from nullable to required non-nullable in the constructor — direct instantiation requires updates.

- **BREAKING** **FEAT**: Fix verify gaps and add MCP content blocks ([#184](https://github.com/davidmigloz/ai_clients_dart/issues/184)). ([85177cc3](https://github.com/davidmigloz/ai_clients_dart/commit/85177cc3e3296f201d7da6530e6c1a9d2024ab69))
- **FEAT**: Add advisor tool support ([#182](https://github.com/davidmigloz/ai_clients_dart/issues/182)). ([f5268a38](https://github.com/davidmigloz/ai_clients_dart/commit/f5268a383794e520fadeda7f01b38767c5e08bf0))
- **FEAT**: Annotate llms.txt with token counts and tighten agent-facing docs ([#181](https://github.com/davidmigloz/ai_clients_dart/issues/181)). ([a1e82aca](https://github.com/davidmigloz/ai_clients_dart/commit/a1e82acad8b713afc5d6d67d6e8d34937ac3f6a8))
- **CHORE**: Update OpenAPI spec and migrate deprecated model IDs ([#183](https://github.com/davidmigloz/ai_clients_dart/issues/183)). ([e5876e22](https://github.com/davidmigloz/ai_clients_dart/commit/e5876e22e3f7d5cd887f0f7286f437217b2e44aa))

## 1.5.0

Adds full support for the [Managed Agents API](https://claude.com/blog/claude-managed-agents) (beta) with 33 endpoints across agents, sessions, vaults, and credentials — including SSE streaming for session events. Also adds structured refusal details (`RefusalStopDetails`, `RefusalCategory`) to messages and deltas when `stopReason` is `refusal`, and session-scoped file filtering via `FileScope` and `scopeId`.

- **FEAT**: Add managed agents API support ([#180](https://github.com/davidmigloz/ai_clients_dart/issues/180)). ([edb3d6df](https://github.com/davidmigloz/ai_clients_dart/commit/edb3d6df64b1f9444e3b9fe485426f7a8176163a))
- **FEAT**: Add stop_details, file scope, and refresh spec ([#177](https://github.com/davidmigloz/ai_clients_dart/issues/177)). ([e03084c5](https://github.com/davidmigloz/ai_clients_dart/commit/e03084c5a835897e4b331d2cedf4da4ec3b69062))

## 1.4.2

Adds an `extra` overflow field to `InputSchema` for passing additional JSON Schema keywords (like `additionalProperties: false`) that the Anthropic API now requires on object-type tool input schemas. All examples and integration tests have been updated accordingly.

- **FIX**: Add extra field to InputSchema for additionalProperties ([#168](https://github.com/davidmigloz/ai_clients_dart/issues/168)). ([164cad60](https://github.com/davidmigloz/ai_clients_dart/commit/164cad604dc848435b5ca3e2bf9e98a556d03aea))

## 1.4.1

Adds README Usage sections for models, files, and skills resources, and adds a strict semver bullet to the package README.

- **DOCS**: Add models, files, and skills Usage sections ([#156](https://github.com/davidmigloz/ai_clients_dart/issues/156)). ([d9b683cc](https://github.com/davidmigloz/ai_clients_dart/commit/d9b683cc7b8f90ef5ec17e9bbcc9d737637ebe3e))
- **DOCS**: Overhaul root README and add semver bullet to all packages ([#151](https://github.com/davidmigloz/ai_clients_dart/issues/151)). ([e6af33dd](https://github.com/davidmigloz/ai_clients_dart/commit/e6af33dd9eee225777f9007b2da571da075c19d3))

## 1.4.0

Aligns with the latest Anthropic OpenAPI spec, adding model capabilities (`ModelCapabilities`, `CapabilitySupport`), thinking display modes (`ThinkingDisplayMode`), and `WebFetchTool` v20260309 with cache bypass control. Also standardizes equality helper locations and overhauls documentation with [llms.txt](llms.txt) ecosystem files.

- **FEAT**: Align with latest Anthropic OpenAPI spec ([#129](https://github.com/davidmigloz/ai_clients_dart/issues/129)). ([9160bb13](https://github.com/davidmigloz/ai_clients_dart/commit/9160bb13a35d2a65e052deb9a29a4bae6ab284c3))
- **REFACTOR**: Standardize equality helpers location across packages ([#123](https://github.com/davidmigloz/ai_clients_dart/issues/123)). ([34086102](https://github.com/davidmigloz/ai_clients_dart/commit/340861028e0958a50bb142519046f26a8a569b7c))
- **DOCS**: Overhaul READMEs and add llms.txt ecosystem ([#149](https://github.com/davidmigloz/ai_clients_dart/issues/149)). ([98f11483](https://github.com/davidmigloz/ai_clients_dart/commit/98f114832f18f236ee4ab526ba2c34d53ad3d093))

## 1.3.2

Complete `McpToolset.toString()` to include all fields (`authorizationToken`, `cacheControl`) that were previously missing.

- **FIX**: Complete toString() and update spec metadata ([#103](https://github.com/davidmigloz/ai_clients_dart/issues/103)). ([7b316954](https://github.com/davidmigloz/ai_clients_dart/commit/7b31695482d0077e08942ed06bfcfa4d7ba9ff4e))

## 1.3.1

Fixed verification warnings in generated model classes.

- **FIX**: Resolve verification warnings ([#97](https://github.com/davidmigloz/ai_clients_dart/issues/97)). ([a145eca1](https://github.com/davidmigloz/ai_clients_dart/commit/a145eca19d848f897115ff8af8109f0f96bfa788))

## 1.3.0

This release adds inline streaming error detection and top-level cache control support for request parameters.

- **FEAT**: Detect inline streaming errors ([#91](https://github.com/davidmigloz/ai_clients_dart/issues/91)). ([9f0eaf37](https://github.com/davidmigloz/ai_clients_dart/commit/9f0eaf37dfa2e1ce7d05c4d0ae1b00af2d8f78f6))
- **FEAT**: Add top-level cache control to request params ([#86](https://github.com/davidmigloz/ai_clients_dart/issues/86)). ([e619516e](https://github.com/davidmigloz/ai_clients_dart/commit/e619516e14c404e351f5e6bdcbce4ac5c309c03d))
- **DOCS**: Improve READMEs with badges, sponsor section, and vertex_ai deprecation ([#90](https://github.com/davidmigloz/ai_clients_dart/issues/90)). ([5741f2f3](https://github.com/davidmigloz/ai_clients_dart/commit/5741f2f3bcecdc947235aa10e9a7534baef95741))

## 1.2.1

Internal improvements to build tooling and package publishing configuration.

- **REFACTOR**: Migrate API skills to the shared api-toolkit CLI ([#74](https://github.com/davidmigloz/ai_clients_dart/issues/74)). ([923cc83e](https://github.com/davidmigloz/ai_clients_dart/commit/923cc83e9d72be370b2af8580a41970604df0787))
- **CHORE**: Add .pubignore to exclude .agents/ and specs/ from publishing ([#78](https://github.com/davidmigloz/ai_clients_dart/issues/78)). ([0ff199bf](https://github.com/davidmigloz/ai_clients_dart/commit/0ff199bf9c7b4cc090cde73b994cca5ae5d3eaf9))

## 1.2.0

Added `baseUrl` and `defaultHeaders` parameters to `withApiKey` constructors, fixed `WebSearchToolResultBlock.fromJson` crash, and improved `hashCode` for list fields.

- **FEAT**: Add baseUrl and defaultHeaders to withApiKey constructors ([#57](https://github.com/davidmigloz/ai_clients_dart/issues/57)). ([f0dd0caa](https://github.com/davidmigloz/ai_clients_dart/commit/f0dd0caac1247e065e4add236d7a6dca38ceea56))
- **FIX**: Fix WebSearchToolResultBlock.fromJson crash ([#63](https://github.com/davidmigloz/ai_clients_dart/issues/63)). ([227b44f3](https://github.com/davidmigloz/ai_clients_dart/commit/227b44f30fc0bf9324b8eae2f56476ef22c404e4))
- **FIX**: Use Object.hashAll() for list fields in hashCode ([#65](https://github.com/davidmigloz/ai_clients_dart/issues/65)). ([4b19abd9](https://github.com/davidmigloz/ai_clients_dart/commit/4b19abd99904d4409fd729a631ff510a02f2c3bc))
- **REFACTOR**: Unify equality_helpers.dart across packages ([#67](https://github.com/davidmigloz/ai_clients_dart/issues/67)). ([ec2897f8](https://github.com/davidmigloz/ai_clients_dart/commit/ec2897f8e5b5370a78e8b95832fde503cfaa5dd7))

## 1.1.0

Added `withApiKey` convenience constructors for simplified client initialization and convenience methods for common API patterns like single-message responses and streaming text.

- **FEAT**: Add withApiKey convenience constructors ([#56](https://github.com/davidmigloz/ai_clients_dart/issues/56)). ([b06e3df3](https://github.com/davidmigloz/ai_clients_dart/commit/b06e3df31cea2228489525b68b7d0055f678fecc))
- **FEAT**: Add convenience methods for common API patterns ([#55](https://github.com/davidmigloz/ai_clients_dart/issues/55)). ([68cb17d3](https://github.com/davidmigloz/ai_clients_dart/commit/68cb17d3ce642f5cca6b026eabff9f31f71e004b))
- **CHORE**: Bump googleapis from 15.0.0 to 16.0.0 and Dart SDK to 3.9.0 ([#52](https://github.com/davidmigloz/ai_clients_dart/issues/52)). ([eae130b7](https://github.com/davidmigloz/ai_clients_dart/commit/eae130b785d38074e85d460eefa9210f4acdf215))

## 1.0.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

**TL;DR**: Complete reimplementation with a new architecture, minimal dependencies, resource-based API, and improved developer experience. Hand-crafted models (no code generation), interceptor-driven architecture, comprehensive error handling, full Anthropic API coverage, and alignment with the latest Anthropic OpenAPI (2026-02-19).

### What's new

- **Resource-based API organization**:
  - `client.messages` — Message creation, streaming, token counting
  - `client.messages.batches` — Batch message processing
  - `client.models` — Model listing and retrieval
  - `client.files` — File upload/management
  - `client.skills` — Custom skills management
- **Architecture**:
  - Interceptor chain (Auth → Logging → Error → Transport with Retry wrapper).
  - **Authentication**: API key or custom via `AuthProvider` interface.
  - **Retry** with exponential backoff + jitter (only for idempotent methods on 429, 5xx, timeouts).
  - **Abortable** requests via `abortTrigger` parameter.
  - **SSE** streaming parser for real-time responses.
  - Central `AnthropicConfig` (timeouts, retry policy, log level, baseUrl, auth).
- **Hand-crafted models**:
  - No code generation dependencies (no freezed, json_serializable).
  - Minimal runtime dependencies (`http`, `logging`, `meta` only).
  - Immutable models with `copyWith` using sentinel pattern.
  - Full type safety with sealed exception hierarchy.
- **Improved DX**:
  - Simplified message creation (e.g., `InputMessage.user()`, `InputMessage.assistant()`).
  - Explicit streaming methods (`createStream()` vs `create()`).
  - Response helpers (`.text`, `.hasToolUse`, `.toolUseBlocks`, `.thinkingBlocks`).
  - Rich logging with field redaction for sensitive data.
- **Full API coverage**:
  - Messages with tool calling, vision, documents, and citations.
  - Extended thinking with budget control.
  - Built-in tools (web search, bash, text editor, computer use, code execution, MCP).
  - Message batches with JSONL results streaming.
  - Files and Skills APIs (Beta).

### Breaking Changes

- **Resource-based API**: Methods reorganized under strongly-typed resources:
  - `client.createMessage()` → `client.messages.create()`
  - `client.createMessageStream()` → `client.messages.createStream()`
  - `client.countMessageTokens()` → `client.messages.countTokens()`
  - `client.createMessageBatch()` → `client.messages.batches.create()`
  - `client.listMessageBatches()` → `client.messages.batches.list()`
  - `client.listModels()` → `client.models.list()`
  - `client.retrieveModel()` → `client.models.retrieve()`
- **Model class renames**:
  - `CreateMessageRequest` → `MessageCreateRequest`
  - `Message` → `InputMessage`
  - `MessageContent.text()` → `InputMessage.user()` / `InputMessage.assistant()`
  - `Block.text()` → `TextInputBlock`
  - `Block.image()` → `ImageInputBlock`
  - `Block.toolResult()` → `InputContentBlock.toolResult()`
  - `Model.model(Models.xxx)` → String model ID (e.g., `'claude-sonnet-4-20250514'`)
- **Configuration**: New `AnthropicConfig` with `AuthProvider` pattern:
  - `AnthropicClient(apiKey: 'KEY')` → `AnthropicClient(config: AnthropicConfig(authProvider: ApiKeyProvider('KEY')))`
  - Or use `AnthropicClient.fromEnvironment()` to read `ANTHROPIC_API_KEY`.
- **Exceptions**: Replaced `AnthropicClientException` with typed hierarchy:
  - `ApiException`, `AuthenticationException`, `RateLimitException`, `ValidationException`, `TimeoutException`, `AbortedException`.
- **Streaming**: Pattern matching replaces `.map()` callbacks:
  - `event.map(contentBlockDelta: (e) => ...)` → `if (event is ContentBlockDeltaEvent) ...`
- **Enum type changes** for better type safety:
  - `Skill.source`: `String` → `SkillSource` enum (`SkillSource.custom`, `SkillSource.anthropic`)
  - `Message.role`: `String` → `MessageRole` enum (`MessageRole.assistant`)
  - `SkillsResource.list()` `source` parameter: `String?` → `SkillSource?`
- **Tooling API changes** for improved type safety:
  - `tools` parameter: `List<Map<String, dynamic>>` → `List<ToolDefinition>`
  - `toolChoice` parameter: `Map<String, dynamic>` → `ToolChoice`
- **Session cleanup**: `endSession()` → `close()`.
- **Dependencies**: Removed `freezed`, `json_serializable`; now minimal (`http`, `logging`, `meta`).

See **[MIGRATION.md](MIGRATION.md)** for step-by-step examples and mapping tables.

### Commits

- **BREAKING** **FEAT**: Complete v1.0.0 reimplementation ([#5](https://github.com/davidmigloz/ai_clients_dart/issues/5)). ([a0623960](https://github.com/davidmigloz/ai_clients_dart/commit/a06239605e279b2cf52f6002757de8062d427dc3))
- **BREAKING** **FEAT**: Add typed ToolDefinition and SkillSource for improved type safety ([#19](https://github.com/davidmigloz/ai_clients_dart/issues/19)). ([48311502](https://github.com/davidmigloz/ai_clients_dart/commit/48311502cb5290e966ce0f00975726ff2c53d3b7))
- **FEAT**: Add speed controls, new built-in tools, tool governance, and ToolCaller type ([#35](https://github.com/davidmigloz/ai_clients_dart/issues/35)). ([ad3c34c6](https://github.com/davidmigloz/ai_clients_dart/commit/ad3c34c61bb7a563354e1d8e9c13958e752323e6))
- **FEAT**: Enhance models with documentation and add examples ([#13](https://github.com/davidmigloz/ai_clients_dart/issues/13)). ([bfd99bc6](https://github.com/davidmigloz/ai_clients_dart/commit/bfd99bc684a9e823b4cbb4d52d47cb53a5a6dce7))
- **FIX**: Pre-release documentation and test fixes ([#42](https://github.com/davidmigloz/ai_clients_dart/issues/42)). ([2fb37b06](https://github.com/davidmigloz/ai_clients_dart/commit/2fb37b0635f609cbd8929efb57e22e20e7e91c98))
- **REFACTOR**: Align client package architecture across SDK packages ([#37](https://github.com/davidmigloz/ai_clients_dart/issues/37)). ([cf741ee1](https://github.com/davidmigloz/ai_clients_dart/commit/cf741ee12ac45667b86fe166b33dad37d85962b2))
- **REFACTOR**: Align API surface across all SDK packages ([#36](https://github.com/davidmigloz/ai_clients_dart/issues/36)). ([ed969cc7](https://github.com/davidmigloz/ai_clients_dart/commit/ed969cc7ad964da60702f2c97c14851ebe9aa992))
- **DOCS**: Refactors repository URLs to new location. ([76835268](https://github.com/davidmigloz/ai_clients_dart/commit/768352686cdc91529fd7d37a288d69a28cc825f9))

## 0.3.1

- **FIX**: Add signature_delta support to BlockDelta (fixes [#811](https://github.com/davidmigloz/langchain_dart/issues/811)) ([#878](https://github.com/davidmigloz/langchain_dart/issues/878)). ([1d281837](https://github.com/davidmigloz/langchain_dart/commit/1d281837f64ec8d5ce6cdf3d00bcdbdba6451ebe))
- **FIX**: Update tool types and fix analyzer warnings ([#876](https://github.com/davidmigloz/langchain_dart/issues/876)). ([17613b1e](https://github.com/davidmigloz/langchain_dart/commit/17613b1e6dd6dcf420e914fe0e56ca972ec303ce))
- **FEAT**: Add citations_delta support to BlockDelta ([#880](https://github.com/davidmigloz/langchain_dart/issues/880)). ([4da916bf](https://github.com/davidmigloz/langchain_dart/commit/4da916bf81094799d1b28fb7cfce5b5ade72cea0))
- **FEAT**: Add beta features support ([#874](https://github.com/davidmigloz/langchain_dart/issues/874)). ([28e4a23a](https://github.com/davidmigloz/langchain_dart/commit/28e4a23ae996d9828f2b6e7b404e6d942613bb34))
- **FEAT**: Add schema enhancements ([#873](https://github.com/davidmigloz/langchain_dart/issues/873)). ([424d3225](https://github.com/davidmigloz/langchain_dart/commit/424d32253c15d57752f9a75423d69dddec05642e))
- **FEAT**: Add Models API ([#872](https://github.com/davidmigloz/langchain_dart/issues/872)). ([7962a867](https://github.com/davidmigloz/langchain_dart/commit/7962a867b5cca399364a65960fcb4b16c79e3dbb))
- **FEAT**: Add get message batch results endpoint ([#871](https://github.com/davidmigloz/langchain_dart/issues/871)). ([46fb2a5d](https://github.com/davidmigloz/langchain_dart/commit/46fb2a5d1bd6efd53bd6dc73d21d82ecd5ff7a1f))
- **FEAT**: Add delete message batch endpoint ([#870](https://github.com/davidmigloz/langchain_dart/issues/870)). ([6611e175](https://github.com/davidmigloz/langchain_dart/commit/6611e1758781e568442a9dec41a5e0b1eaeb13f4))
- **FEAT**: Add cancel message batch endpoint ([#869](https://github.com/davidmigloz/langchain_dart/issues/869)). ([b7aa8602](https://github.com/davidmigloz/langchain_dart/commit/b7aa8602f5474c6a32ef39ce3a52c3568081dc13))
- **FEAT**: Add list message batches endpoint ([#868](https://github.com/davidmigloz/langchain_dart/issues/868)). ([745e369d](https://github.com/davidmigloz/langchain_dart/commit/745e369d07a71d66de508ab5b7933f18693eee9c))
- **FEAT**: Add token counting API ([#858](https://github.com/davidmigloz/langchain_dart/issues/858)). ([b0d61c92](https://github.com/davidmigloz/langchain_dart/commit/b0d61c9204fe959bd16eca842ab98292e723822a))

## 0.3.0+1

- **REFACTOR**: Fix pub format warnings ([#809](https://github.com/davidmigloz/langchain_dart/issues/809)). ([640cdefb](https://github.com/davidmigloz/langchain_dart/commit/640cdefbede9c0a0182fb6bb4005a20aa6f35635))

## 0.3.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **FIX**: Handle optional space after colon in SSE parser ([#790](https://github.com/davidmigloz/langchain_dart/issues/790)). ([b31fbead](https://github.com/davidmigloz/langchain_dart/commit/b31fbead3ad4cb3ca9aabd6d8fee5e523df82d65))
- **FEAT**: Add extended thinking support ([#803](https://github.com/davidmigloz/langchain_dart/issues/803)). ([1ccb74a6](https://github.com/davidmigloz/langchain_dart/commit/1ccb74a639d63325a7fcac8474ed0500dedd657e))
- **FEAT**: Upgrade to http v1.5.0 ([#785](https://github.com/davidmigloz/langchain_dart/issues/785)). ([f7c87790](https://github.com/davidmigloz/langchain_dart/commit/f7c8779011015b5a4a7f3a07dca32bde1bb2ea88))
- **BREAKING** **BUILD**: Require Dart >=3.8.0 ([#792](https://github.com/davidmigloz/langchain_dart/issues/792)). ([b887f5c6](https://github.com/davidmigloz/langchain_dart/commit/b887f5c62e307b3a510c5049e3d1fbe7b7b4f4c9))

## 0.2.3

- **FEAT**: Migrate to Freezed v3 ([#773](https://github.com/davidmigloz/langchain_dart/issues/773)). ([f87c8c03](https://github.com/davidmigloz/langchain_dart/commit/f87c8c03711ef382d2c9de19d378bee92e7631c1))

## 0.2.2

- **BUILD**: Update dependencies ([#751](https://github.com/davidmigloz/langchain_dart/issues/751)). ([250a3c6](https://github.com/davidmigloz/langchain_dart/commit/250a3c6a6c1815703a61a142ba839c0392a31015))

## 0.2.1

- **FEAT**: Update dependencies (requires Dart 3.6.0) ([#709](https://github.com/davidmigloz/langchain_dart/issues/709)). ([9e3467f7](https://github.com/davidmigloz/langchain_dart/commit/9e3467f7caabe051a43c0eb3c1110bc4a9b77b81))
- **REFACTOR**: Remove fetch_client dependency in favor of http v1.3.0 ([#659](https://github.com/davidmigloz/langchain_dart/issues/659)). ([0e0a685c](https://github.com/davidmigloz/langchain_dart/commit/0e0a685c376895425dbddb0f9b83758c700bb0c7))
- **FIX**: Fix linter issues ([#656](https://github.com/davidmigloz/langchain_dart/issues/656)). ([88a79c65](https://github.com/davidmigloz/langchain_dart/commit/88a79c65aad23bcf5859e58a7375a4b686cf02ef))

## 0.2.0+1

- **REFACTOR**: Add new lint rules and fix issues ([#621](https://github.com/davidmigloz/langchain_dart/issues/621)). ([60b10e00](https://github.com/davidmigloz/langchain_dart/commit/60b10e008acf55ebab90789ad08d2449a44b69d8))
- **REFACTOR**: Upgrade api clients generator version ([#610](https://github.com/davidmigloz/langchain_dart/issues/610)). ([0c8750e8](https://github.com/davidmigloz/langchain_dart/commit/0c8750e85b34764f99b6e34cc531776ffe8fba7c))

## 0.2.0

> [!CAUTION]
> This release has breaking changes. See the [Migration Guide](MIGRATION.md) for upgrade instructions.

- **FEAT**: Add support for Message Batches ([#585](https://github.com/davidmigloz/langchain_dart/issues/585)). ([a41270a0](https://github.com/davidmigloz/langchain_dart/commit/a41270a06135112afce0fa4da985c92e2282ba08))
- **FEAT**: Add claude-3-5-sonnet-20241022 to model catalog ([#583](https://github.com/davidmigloz/langchain_dart/issues/583)). ([0cc59e13](https://github.com/davidmigloz/langchain_dart/commit/0cc59e137b69b19c31eeefdad28e5cf757abe8d3))
- **BREAKING** **FEAT**: Add support for prompt caching ([#587](https://github.com/davidmigloz/langchain_dart/issues/587)). ([79dabaa5](https://github.com/davidmigloz/langchain_dart/commit/79dabaa509fd37188999a2ee7282b8b334cce322))
- **BREAKING** **FEAT**: Add computer use support ([#586](https://github.com/davidmigloz/langchain_dart/issues/586)). ([36c4a3e3](https://github.com/davidmigloz/langchain_dart/commit/36c4a3e39728398e885fe229c60aed33e645fa9a))
- **DOCS**: Update anthropic_sdk_dart readme. ([78b7bccf](https://github.com/davidmigloz/langchain_dart/commit/78b7bccf277b147a230f9ec5eea61965baab0323))

## 0.1.0

- **FEAT**: Add support for tool use ([#469](https://github.com/davidmigloz/langchain_dart/issues/469)). ([81896cfd](https://github.com/davidmigloz/langchain_dart/commit/81896cfdfce116b010dd51391994251d2a836333))
- **FEAT**: Add extensions on ToolResultBlockContent ([#476](https://github.com/davidmigloz/langchain_dart/issues/476)). ([8d92d9b0](https://github.com/davidmigloz/langchain_dart/commit/8d92d9b008755ff9b9ca3545eb26fc49a296a909))
- **REFACTOR**: Improve schemas names ([#475](https://github.com/davidmigloz/langchain_dart/issues/475)). ([8ebeacde](https://github.com/davidmigloz/langchain_dart/commit/8ebeacded02ab92885354c9447b1a55e024b56d1))
- **REFACTOR**: Migrate conditional imports to js_interop ([#453](https://github.com/davidmigloz/langchain_dart/issues/453)). ([a6a78cfe](https://github.com/davidmigloz/langchain_dart/commit/a6a78cfe05fb8ce68e683e1ad4395ca86197a6c5))

## 0.0.1

- **FEAT**: Implement anthropic_sdk_dart, a Dart client for Anthropic API ([#433](https://github.com/davidmigloz/langchain_dart/issues/433)). ([e5412b](https://github.com/davidmigloz/langchain_dart/commit/e5412bdedc7de911f7de88eb51e9d41cd85ab4ae))

## 0.0.1-dev.1

 - Bootstrap package.
