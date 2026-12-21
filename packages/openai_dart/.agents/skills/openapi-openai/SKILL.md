---
name: openapi-openai
description: Update openai_dart from OpenAI OpenAPI changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# OpenAI OpenAPI Workflow

## Prerequisites

- Auth: No auth env vars required.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

### Freeze and compare sources

- Date announcements and retirement milestones with the [API changelog](https://developers.openai.com/api/docs/changelog) and [deprecations](https://developers.openai.com/api/docs/deprecations).
- Resolve [OpenAPI](https://github.com/openai/openai-openapi) to a commit. In the isolated preparation worktree set `specs.main.url` in [config/specs.json](config/specs.json) to the raw `openapi.json` at that SHA.
- Pin [Python](https://github.com/openai/openai-python) for request and response types, serializers and resources. Set `specs.main.audit.reference_impl.ref` to the Python release commit in the actual audit config. Check the effective revision, resource and export coverage and any download warnings before accepting audit results.
- Independently pin [Node](https://github.com/openai/openai-node) for streaming, WebSocket events and helpers. Compare other official SDKs when announcements or disagreements warrant it. Reconcile release lag using endpoint guides, beta declarations, actual event definitions, serializers and historical wire fixtures. A receive type alone cannot authorize a request or subscription.

### OpenAI compatibility and closeout

Map changed types across Responses, Conversations, input items, compaction,
token counting, SSE accumulation, WebSockets, Live, Realtime, Agents and
webhooks. Verify stored history can be read and replayed where supported.
Assess model snapshots and aliases separately from service retirements.
Distinguish hosted availability, existing model inference, writable requests,
compatible backends and historical decoding. See the [December decisions](../../../specs/api-alignment-2026-12-12/sdk-compatibility.md).

Compare overlapping features with `open_responses` and `openai_realtime_dart`,
and transport, lifecycle, streaming and security patterns with `anthropic_sdk_dart`.
Start README Usage with a basic Responses request and extracting the answer.
Put common workflows before advanced Agents, Admin and specialist topics.

At closeout run the VM suite, focused JavaScript and Wasm tests, browser
execution on both targets for browser-sensitive changes, applicable sibling
tests including `open_responses`, offline examples and `dart pub publish --dry-run`.
See [December verification](../../../specs/api-alignment-2026-12-12/verification.md).

### Toolkit steps

1. Fetch:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch   --config-dir packages/openai_dart/.agents/skills/openapi-openai/config
```
Fetch writes the candidate spec to the configured `output_dir` as `latest-<spec>.json`.
Confirm parsed JSON equality with the immutable upstream document, recording
both raw and normalized SHA-256 digests and the fetched URL. Investigate any
mismatch before continuing.

2. Review and audit with the pinned config:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py audit --checks all --include-excluded --config-dir packages/openai_dart/.agents/skills/openapi-openai/config
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir packages/openai_dart/.agents/skills/openapi-openai/config
```
3. Follow package references and use `scaffold` where suitable. Promote the reviewed candidate from `output_dir/latest-<spec>.json` into `packages/openai_dart/specs/` before final verification.
4. Verify both scopes with `baseline_sha` set to the frozen pre-upgrade main SHA:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify   --config-dir packages/openai_dart/.agents/skills/openapi-openai/config   --checks all --scope all
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir packages/openai_dart/.agents/skills/openapi-openai/config --checks all --scope changed --git-ref "${baseline_sha:?}"
```

## Specs

| Spec | Description |
| --- | --- |
| `main` | OpenAI API for GPT, DALL-E, Whisper, and more |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
