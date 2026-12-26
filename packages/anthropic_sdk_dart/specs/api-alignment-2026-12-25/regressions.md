# Historical regression audit

For [#740](https://github.com/davidmigloz/ai_clients_dart/issues/740), repeat the
[November checks](../api-alignment-2026-11-11/reviews/integrated-regressions.md)
with the December SDK pins. Paths in the table are relative to test/unit.
All probes use mocks, local servers or fixtures.

| Incident | December checks and decision |
| --- | --- |
| #432 cancellation (230b8dc3) | resources/streaming_cancellation{,_regression}_test.dart exercise idle and stalled streams. Keep cancellation registration before async work and release the underlying subscription. Session and thread GET streams build headers lazily. Test cancellation on Bedrock sessions too (#816). |
| #441 citations (8835eabb), #560 nested tools (355327ab) | models/citation_file_id_test.dart, resources/text_citation_presence_test.dart and resources/tool_result_content_wire_test.dart check absent fields and request projection. #777 and #804 cover incomplete output and nested MCP content on replay and SSE. |
| #445 stream IDs (1396797b), #447 resource IDs (f58ef563), #551 metadata (7db6d3ec) | resources/{streaming_http_error_metadata,http_error_metadata,message_response_metadata,message_stream_error_regression}_test.dart cover response headers, errors, JSONL, uploads and downloads. Preserve request-id, then envelope ID, then supported cloud hints. Keep successful response identifiers separate from local trace IDs. Exercise each affected header path on a 404 with a provider ID. |
| #547 malformed responses (819dd0b8) | resources/credential_error_redaction_test.dart and providers/provider_error_echo_test.dart exercise credential echoes. Check sensitive telemetry and Claude Tag data (#808, #823) separately from response status, and nested and streamed resumption tokens (#782). |
| #271, #278, #279 routing and headers | resources/{workspace_routing,files_skills_path,required_betas}_test.dart check path segments, query defaults, workspace and selectors. The earlier worker poll fix left the same bug on other resources. All 18 original new assertions failed on unpatched ce428a93, including both GET streams. The old workspace fixture explicitly expected loss of configured-feature on Agents. It now requires both flags. A scoped Files listing also mistook a similarly prefixed feature for a dated selector. |
| #260 omitted values, #553 profile metadata | resources/{current_user_profiles_resource,user_profiles_resource}_test.dart retain absent versus null values and empty maps. Also check grouped analytics nulls (#829) and omitted privacy settings (#830). |
| #447 and #808 transfer headers | File and skill multipart bodies own the boundary. Binary responses use endpoint-specific Accept values. Check plugin ZIP (#808), external storage list bytes (#824) and JSONL separately. JSONL preserves an explicit override and removes the synthesized JSON content type. |

## Comparison with openai_dart

At b88da475, openai_dart/lib/src/resources/streaming_resource.dart wires
cancellation before request construction and authentication and uses x-request-id first.
Anthropic uses its own ID ordering and keeps its subscription and abort path
for both SSE and JSONL. Compare client/request_builder.dart and
resources/files_resource.dart in OpenAI with Anthropic Files and Skills.
Both omit the generated JSON content type for multipart. OpenAI enforces
the streaming Accept and a single OpenAI-Beta selector last. Claude allows
a list. Follow the [TypeScript agents resource](https://github.com/anthropics/anthropic-sdk-typescript/blob/36669d1d1fb1e2fc17c687b97b3cf6291d5ee919/src/resources/beta/agents/agents.ts)
by composing the endpoint requirement with selected caller flags. Normal
Dart per-call betas replace defaults. Preserve explicit dated scope selectors
on Files. Bedrock has a separate transport with additive flags.

The five OpenAI suites below passed 144 tests in the frozen checkout.
They check cancellation, HTTP errors, retry guidance and transport cleanup.
The Anthropic unit suite also reruns client/retry_after_test.dart,
client/retry_wrapper_test.dart and client/abortable_multipart_test.dart.
No sibling code changed.

```sh
cd packages/openai_dart
dart test --reporter=failures-only test/unit/client/{retry_guidance,streaming_cancellation,streaming_http_error}_test.dart test/unit/interceptors/error_retry_guidance_test.dart test/unit/resources/retry_guidance_stream_test.dart
```
