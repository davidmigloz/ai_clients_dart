# Implementation Patterns

- Extend the shared core patterns in [implementation-patterns-core.md](../../../../../../.agents/shared/api-toolkit/references/implementation-patterns-core.md).
- Keep package-specific layering consistent with `packages/ollama_dart/lib/src/`.
- Use `describe` before adding new manifest entries or scaffolds.

## Native API Patterns

- Keep optional response fields nullable for older-server compatibility. Chat and generate share Go metrics; update both responses and both stream events even when OpenAPI omits streaming-chat metrics.
- Thinking is a boolean or model-defined string; null uses the model default. Preserve unknown string values, existing enum factories, and `ShowResponse.thinking` metadata instead of limiting future values to an enum.
- Replay an assistant message's content, thinking, and tool calls together; preserve tool IDs, function indices, and tool result names/IDs.
- Model metadata can contain arbitrary nested JSON. Use deep equality and hashing for maps/lists; keep tensor shape values as integer lists.
- Preserve legacy fields that old Ollama servers accepted, documenting current deprecations rather than removing public APIs during a refresh.

## Binary and Hosted Requests

- Blob uploads use `http.Request.bodyBytes` with `application/octet-stream`; never read/reassign `.body` while cloning binary requests in authentication, logging, or retry layers. Preserve headers and transport settings.
- Blob HEAD 404 means `false`; other failures propagate. Upload 200 (already present) and 201 (created) both succeed without decoding JSON.
- Hosted web resources use the configured base URL and existing auth/retry/error pipeline. Require explicit cloud configuration in examples; do not silently reroute credentials from a local host.
- Web fetch accepts scheme-less URL strings advertised in upstream examples. Omit an unset `max_results` to preserve the service default.

## System One

- Use typed string/object/array content, named question maps, sealed choice/noul/score variants, and typed answers. Objects and arrays are JSON content, not chat messages. Shared base64 image/audio input belongs in the separate `images` field, in request order.
- Preserve question/criterion insertion order: tied choices select the first candidate. Validate JSON field shapes, leaving blank text, question/candidate counts, request size, and context limits to the server. Do not invent probabilities or normalize scores.
- A `noul` is a probability of true; a score is a weighted average of zero-based criterion indices. Confidence is distribution concentration, not calibrated correctness.
- System One returns one JSON response and reuses the normal transport pipeline; it does not have a streaming variant. Local and direct/proxied cloud requests use the configured base URL. Keep optional runner and cached-token response metrics nullable.

## Audio and model variants

- Use `StreamingResource.streamBytes` for binary audio and SSE byte input. Keep
  cancellation active before headers, during authentication, and through the body.
  Preserve transport flags when cloning authenticated/request-ID requests.
- Buffer multipart request bytes once before the shared auth/retry pipeline, so
  retries clone bytes instead of re-finalizing a consumed MultipartRequest.
- `showManifests` forces `all_manifests` and rejects runner selection; `show` rejects
  all-manifests responses. Preserve copy warnings and older empty 200 responses.

## Native completion and framing

For each NDJSON method document its success signal and malformed-line
policy. Preserve existing leniency unless intentionally migrating callers.
Test a valid final record without newline, truncated JSON, EOF before the
expected terminal, stalled body after terminal, HTTP 200 inline errors after
partial output, duplicate or late records, pause/resume and cancellation.
Assert delivered output, error and close counts and cleanup separately.
Transport EOF alone cannot establish operation success.

- Chat and generate retain final text, reasoning, indexed calls, reason and
  metrics including older omissions. Accumulate exactly once and replay tool
  results with name and ID on the next request.
- Model create, pull and push use status and digest. Exercise multiple layers,
  reset counters, missing or zero totals, terminal status, subsequent errors
  and cancelled pulls. A server-side pull does not imply a binary blob GET.
- Keep speech bytes separate from transcription and translation SSE delta
  and done events. Check non-streamed results, idle teardown, nested errors
  and multipart retries. Do not assume a generic terminal sentinel.

## Cross-consumer fixtures

- Pass omitted format, `json` and nested schemas through buffered and streaming
  Chat and Generate. Join partial JSON before decoding. Preserve arbitrary
  thinking levels, runner selectors and tool schemas.
- Embed text, lists, single media and ordered mixed batches. Verify invalid
  nesting, base64 bytes, dimensions, truncation, result order and optional runner.
- Compare every ModelOptions key (31 at the previous alignment) with released
  Options, Runner, FromMap, Modelfile and saved model rules. Test defaults,
  explicit zero and false, obsolete and unsupported settings. Decide whether
  to preserve, reject or drop unknown options. Exercise scalar and list stop
  and numeric copy sentinels across all relevant consumers. See [#723](https://github.com/davidmigloz/ai_clients_dart/issues/723).
