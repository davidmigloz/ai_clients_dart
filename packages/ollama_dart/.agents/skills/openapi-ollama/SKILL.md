---
name: openapi-ollama
description: Update ollama_dart from Ollama OpenAPI changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# Ollama OpenAPI Workflow

## Prerequisites

- Auth: No auth env vars required for public spec retrieval. Localhost Ollama is a live service and needs explicit authorization.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

### Freeze the server and documentation separately

Read the [source guide](references/package-guide.md) before preparation.
Pin the previous and target [Go releases](https://github.com/ollama/ollama/releases)
by tag and SHA. Record upstream main, the commit supplying `docs/openapi.yaml`,
the docs cutoff and released [Python](https://github.com/ollama/ollama-python)
and [JavaScript](https://github.com/ollama/ollama-js) tags and commits.
Compare stable with main separately. Keep unreleased behavior out of the
stable contract unless explicitly scoped.

### Prepare and audit

In the isolated worktree set `source_commit` to the resolved full YAML SHA.
Use one shell from repo root. Ignore the mutable discovery URL during replay.

```bash
config_dir=packages/ollama_dart/.agents/skills/openapi-ollama/config
spec_name=main
source_url="https://raw.githubusercontent.com/ollama/ollama/${source_commit:?}/docs/openapi.yaml"
```

Run the [shared YAML normalization recipe](../../../../../.agents/shared/api-toolkit/references/yaml-candidate.md).
Set `specs.main.audit.reference_impl.ref` in [config/specs.json](config/specs.json)
to the pinned Python commit. Archive the reports and check the global method
mapping in the source guide. Reference audit downloads source. For offline
replay use `--checks schema` and compare archived client sources manually.

```bash
mkdir -p /tmp/openapi-ollama-dart
candidate=/tmp/openapi-ollama-dart/latest-main.json
cp "${archive:?}/openapi.json" "$candidate"
cmp "$archive/openapi.json" "$candidate"
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir "${config_dir:?}" --spec-name main
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py audit --config-dir "$config_dir" --spec-name main --checks all --scope all --include-excluded
```

At promotion verify `latest-<spec>.json` against the archive and copy the
reviewed JSON to `packages/ollama_dart/specs/openapi.json`. Rebuild
`spec_metadata.json` from the baseline including source URL, source_commit,
target_release and target_release_commit, reference_clients, source files,
coverage, exclusions and hashes. If YAML is identical, record changed server,
docs and client pins in the dated inventory without duplicating snapshot
history. Run [both verification scopes](../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md#verification)
with the variables above and the frozen baseline SHA.

## Specs

| Spec | Description |
| --- | --- |
| `main` | Native, scoped compatibility and hosted APIs |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
