# Implementation Patterns

- Extend the shared core patterns in [implementation-patterns-core.md](../../../../../../.agents/shared/api-toolkit/references/implementation-patterns-core.md).
- Keep package-specific layering consistent with `packages/mistralai_dart/lib/src/`.
- Use `describe` before adding new manifest entries or scaffolds.

## Model and capability matrix

Keep model IDs open unless the contract explicitly closes them. For each
family and API surface check release and retirement dates, reasoning effort,
sampling and tier restrictions, text/image/audio/document inputs, function
and built-in tools, tool choice, structured formats and JSON Schema placement.
Include multimodal embeddings, OCR confidence, Voxtral timestamp variants
and structured FIM assistant content. Test valid and unsupported combinations.

Compare Chat, Agents, Conversations and Responses serializers independently.
Do not infer background execution or server-side continuation from OpenAI.
Follow content unions and tool-call IDs, argument fragments and partial updates
through accumulation, history and replay. Assert usage details, logprobs and
finish reasons. Start with `test/unit/client/{completions_alignment,responses_wire,inference_alignment}_test.dart`.

## Transport conventions

Chat, FIM and Agent completions copy the request and force `stream: false`
or `stream: true` according to the method. Test both conflicting flags and
reuse the original request unchanged. Exercise multipart fields and binary
bytes directly. Keep SSE, NDJSON, socket frames and LiveKit events distinct.
Extend `test/unit/client/streaming_cancellation_test.dart` and its IO companion
for new HTTP streams. For socket streams test the corresponding cancellation
and ownership behavior with the transport's own fixtures.

Admin uses a dedicated `x-api-key` without ordinary bearer authorization.
Check the Admin guide and `test/unit/client/admin_usage_wire_test.dart` when
the published schema disagrees. Keep workspace credentials, browser
transcription tokens, native speech bearer auth and Voice Agent browser
handoff separate. Verify server-side exchange and webhook delivery contracts
independently for each platform.
