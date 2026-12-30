# ollama_dart OpenAPI Package Guide

## Core Paths

- Package root: `packages/ollama_dart`
- Skill config: `packages/ollama_dart/.agents/skills/openapi-ollama/config`
- Canonical specs: `packages/ollama_dart/specs/`

## Sources and Coverage

Compare released route tables by verb and path in `server/routes.go`.
Follow middleware, delegated handlers (including images, speech and
transcription), validation, defaults, errors, events and upstream tests.
Compare `api/types.go`, `api/client.go`, `template/template.go`,
`openai/openai.go`, [docs index](https://docs.ollama.com/llms.txt),
Modelfile options and release notes. Account for heartbeat, HEAD variants,
copy warnings and alternate show helpers even without a schema change.

Separate accepted wire shapes, advertised support and Dart compatibility.
Prefer released executable paths over declarations for that local version.
Use hosted guides and supported examples for hosted behavior. Use SDKs
for client conventions and independent comparisons. Record unresolved
conflicts and classify new public routes even if excluded. For example,
compare native stop encoding with `Options.FromMap`, preserve mixed embedding
inputs and require handler evidence before advertising videos.

- Reviewed baseline: stable v0.40.26; source SHAs and official Python/JavaScript client revisions are recorded in `specs/spec_metadata.json`. System One text starts at v0.35.0, image input at v0.40.0, cloud routing at v0.40.5, and audio translation at v0.40.12.
- Public native coverage includes generation, chat, multimodal embed, model manifest management, blobs, version/heartbeat, daemon identity and System One. Package support also includes OpenAI-compatible audio speech/transcription/translation, plus documented read-only balance/usage reporting. Hosted web search/fetch are exposed through a client explicitly configured with `baseUrl: 'https://ollama.com'` and bearer authentication.
- Exclude internal debug fields, experimental server controls/local web proxies, account mutation controls, superseded `/api/embeddings`, and other OpenAI/Anthropic compatibility adapters unless the user explicitly expands scope. Preserve existing experimental image fields and older-server compatibility fields.
- Image generation was temporarily removed in v0.32.6 and remains rejected by v0.40.26 with HTTP 400, even when model metadata advertises the image capability. Keep the fields and example for compatible servers, but document this limitation. Source: [v0.32.6 release notes](https://github.com/ollama/ollama/releases/tag/v0.32.6) and stable `server/routes.go`.

Resources use the configured client base URL. The default local server has no `/api/web_search` or `/api/web_fetch` route; its similarly named proxy routes are experimental and use different paths.

## Toolkit Commands

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py describe --config-dir packages/ollama_dart/.agents/skills/openapi-ollama/config
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py scaffold --config-dir packages/ollama_dart/.agents/skills/openapi-ollama/config --target schema --name ExampleSchema --dry-run
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir packages/ollama_dart/.agents/skills/openapi-ollama/config --checks exports --scope all
```

## Historical API supplement

- Go native types expose runner selectors, `CreateRequest.list` and capabilities,
  show manifest summaries, effective template source, speech voices, and a separate
  all-manifests response. Keep `show` and `showManifests` response shapes distinct.
- Embedding input accepts text, multimodal objects (`text`, base64 `image`/`audio`),
  or mixed batches. Preserve existing string/list factories and batch order.
- Audio compatibility routes are binary speech and multipart transcription/translation.
  Speech streams raw bytes; transcription/translation use SSE rather than NDJSON.
  Stable server validation is narrower than the generic compatibility docs: WAV/PCM
  speech, speed 1, empty instructions, audio stream format; JSON/text/verbose JSON
  transcription. Timestamp granularities are not parsed in v0.40.26.
- Read-only balance/usage use the configured host. Local proxy routes deliberately
  select the server's signed-in account, ignoring caller bearer tokens; explicit
  cloud configuration is needed for API-key account selection.

Recheck every version threshold, temporary removal and replacement each
round, including System One, cloud and translation-only `to_language`.
Record unknown dates, backend limits and recheck triggers. Classify by
contract. Native `/v1/systemone` returns one JSON response, while
`/v1/audio/*` is a scoped compatibility family.

## Account and destination matrix

Assert configured origin, subpath, query, credential presence and absence,
redirect and retry boundaries with mocks. Cite server-side account selection
and forwarding separately. Client headers alone cannot establish billing.

| Mode | Positive and negative cases |
| --- | --- |
| Local or self-hosted | No implicit cloud credentials or hosted web fallback. Test model creation, runner, blob HEAD/POST and proxy paths. |
| Signed-in daemon | Test cloud model routing, signed-out failures and unavailable proxy. Check reporting account selection and whether embedding runner is cleared on forwarding. |
| Direct cloud | Explicit host and bearer for web and reporting. Check omitted selectors, 401/403, quotas, model limits, structured output and System One independently. |

## Reference audit

Record effective Python SHA, status, mode, method/type counts, warnings
and dispositions. Global mode can report zero grouped resources. It compares
the synchronous Python Client with configured public paths and direct names.
Check method_evidence and the superseded embeddings decision. Confirm wire
semantics and omitted helpers with fixtures before adding APIs.
Inspect Python async behavior and JavaScript serializers and cancellation
independently. Compare in reverse from Go and docs for audio, reporting and
helpers absent from Python.

| Python | Dart evidence |
| --- | --- |
| chat, generate, embed | `chat.create/createStream`, `completions.generate/generateStream`, `embeddings.create` |
| copy, create, delete, list, ps, pull, push, show | `models` methods, streams and `showManifests` |
| create_blob, systemone | `blobs.create`, separate exists semantics and `systemOne.create` |
| Go Whoami | `whoami()` uses the daemon’s account. Never auto-open signin_url. |
| web_search, web_fetch | `web.search/fetch` with configured host and omitted default limit |
| embeddings | Document exclusion of superseded `/api/embeddings` separately from embed |
