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

Use the OpenAI API changelog, dated deprecations, OpenAPI and pinned Python
and Node releases. Compare Responses, Realtime and streaming behavior with
`open_responses` and `openai_realtime_dart` where they overlap. See the
[December inventory](../../../specs/api-alignment-2026-12-12/README.md).

1. Fetch:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch   --config-dir packages/openai_dart/.agents/skills/openapi-openai/config
```
Fetch writes the candidate spec to the configured `output_dir` as `latest-<spec>.json`.
2. Review:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review   --config-dir packages/openai_dart/.agents/skills/openapi-openai/config
```
3. Implement with `scaffold` plus the package references, then promote the reviewed candidate from `output_dir/latest-<spec>.json` into `packages/openai_dart/specs/` before final verification.
4. Verify:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify   --config-dir packages/openai_dart/.agents/skills/openapi-openai/config   --checks all --scope all
```

## Specs

| Spec | Description |
| --- | --- |
| `main` | OpenAI API for GPT, DALL-E, Whisper, and more |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
