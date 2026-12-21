---
name: openapi-googleai
description: Update googleai_dart from Google AI OpenAPI changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# Google AI OpenAPI Workflow

## Prerequisites

- Auth: `GEMINI_API_KEY` or `GOOGLE_AI_API_KEY` for authorized main discovery only. Interactions discovery is public. Runtime fromEnvironment defaults to `GOOGLE_GENAI_API_KEY`. Discovery permission is separate from permission to run live tests.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md).

For full alignment start with the [joint Google guide](../../google-alignment.md)
and [websocket-googleai](../websocket-googleai/SKILL.md). Read both checklists.
Use one inventory and release report for main, interactions and live.
For scoped work trace cross-surface consumers. Run the [paired checks](../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md#verification)
with the named config and spec below for each affected row. Never rely on
the default spec or promote an unrelated scratch file.

### Prepare one REST spec at a time

Choose `spec_name=main` or `spec_name=interactions`. Using the exact URL
and auth policy in [config/specs.json](config/specs.json), archive one raw
response as `$archive/$spec_name.raw.json` in an authorized environment.
Record UTC time, revision and raw SHA-256. Capture stable v1 discovery
separately. Avoid a second mutable fetch. Work in isolated scratch.

```bash
config_dir=packages/googleai_dart/.agents/skills/openapi-googleai/config
PYTHONPATH=.agents/shared/api-toolkit python3 - "${config_dir:?}" "${spec_name:?}" "${archive:?}" <<'PYTHON'
import json, sys
from pathlib import Path
from api_toolkit.config import load_toolkit_config, write_json
config = load_toolkit_config(Path(sys.argv[1]).resolve())
name = sys.argv[2]
if name not in ("main", "interactions"):
    raise ValueError(name)
raw = Path(sys.argv[3]) / (name + ".raw.json")
doc = json.loads(raw.read_bytes())
candidate = config.fetched_spec_path(name)
write_json(candidate, doc)
assert json.loads(candidate.read_bytes()) == doc
print(candidate, config.canonical_spec_path(name))
PYTHON
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir "$config_dir" --spec-name "$spec_name"
```

Record the normalization command, normalized digest and any semantic patches.
Pin both `audit.reference_impl.ref` entries to the resolved Python release.
Run `audit --checks all --include-excluded` with that config and explicit
spec name. Review the report and staged `latest-<spec>.json` against the
frozen capture. At promotion verify its digest and update only that spec's
configured file under `packages/googleai_dart/specs/`. Main maps to
`openapi.json` and interactions to `openapi-interactions.json`. Preserve
prior dates and metadata even at the same advertised version.

## Specs

| Spec | Description |
| --- | --- |
| `main` | Core Gemini API - generation, embeddings, files, models, etc. |
| `interactions` | Server-side state, agents, background execution |

Use `--spec-name interactions` when reviewing or verifying the interactions spec.

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)


## Pull Request

PR titles must enumerate the headline user-facing features shipped by the sync —
never generic activity wording like "sync clients to latest Gemini API specs".

- Good: `feat(googleai_dart)!: Environments & Triggers APIs, agent configs, ASR config`
- Bad: `feat(googleai_dart)!: sync clients to latest Gemini API specs`

Keep conventional-commit format, `!` when breaking, under 70 characters.
