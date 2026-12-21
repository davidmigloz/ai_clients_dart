---
name: openapi-open-responses
description: Update open_responses from OpenResponses OpenAPI changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# OpenResponses OpenAPI Workflow

## Prerequisites

- Auth: No auth env vars required.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

1. Fetch:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch   --config-dir packages/open_responses/.agents/skills/openapi-open-responses/config
```
Fetch writes the candidate spec to the configured `output_dir` as `latest-<spec>.json`.
2. Review:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review   --config-dir packages/open_responses/.agents/skills/openapi-open-responses/config
```
3. Follow package references and use `scaffold` where suitable. Promote the reviewed candidate from `output_dir/latest-<spec>.json` into `packages/open_responses/specs/` before final verification.
4. Verify:
```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify   --config-dir packages/open_responses/.agents/skills/openapi-open-responses/config   --checks all --scope all
```

## Specs

| Spec | Description |
| --- | --- |
| `main` | OpenResponses unified LLM API specification |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
