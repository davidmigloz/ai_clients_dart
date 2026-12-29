# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages. The following items are OpenAI-specific:

- [ ] When a public API named in `skills/` changes, update the affected skill in the same PR.
- [ ] Check [response parsing for OpenAI-compatible providers](implementation-patterns.md#response-parsing-for-openai-compatible-providers). Test a provider that already uses a newly typed key with a different value type.
- [ ] **Binary fields**: Follow the [field encoding table](implementation-patterns.md#binary-field-encodings). Test exact offline wire values and reject data URLs on Responses WebSocket audio append.
- [ ] **Multi-model response shapes**: When OpenAI has multiple model families (e.g., `text-moderation-*` vs `omni-moderation-*`), fields only returned by newer models must be nullable.
- [ ] **Sibling package check**: When modifying shared patterns (e.g., file content, tool choice), check `open_responses` for the same pattern.
- [ ] **Web WebSocket header limitation**: Browser WebSockets cannot set `Authorization` (or any custom) headers. The web connector must reject *any* non-empty `headers` map unconditionally (an `headers.isNotEmpty` check, not just the exact `Authorization` key — browsers drop every header, including lowercase `authorization` and `OpenAI-Project`) with an actionable error that lists the provided keys and points at the WebRTC flow (`realtimeSessions.calls.create(...)`) or a server-side proxy. Docs, examples, and exception messages must not suggest authenticating a browser WebSocket by passing an ephemeral secret as a bearer token. See [implementation-patterns.md](implementation-patterns.md#web-websocket-authentication).
