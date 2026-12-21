---
name: websocket-googleai
description: Update googleai_dart from Google AI WebSocket schema changes. Use for full SDK alignment, live schema refresh, change review, scaffolding, and verification.
---

# Google AI WebSocket Workflow

## Prerequisites

- Auth: No auth env vars required for fetch/review; runtime WebSocket usage still uses Google AI credentials.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md).

For full alignment start with the [joint Google guide](../../google-alignment.md)
and [openapi-googleai](../openapi-googleai/SKILL.md). Read both checklists.
Use one inventory and release report for main, interactions and live.
For scoped work trace cross-surface consumers. Run the [paired checks](../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md#verification)
with the named config and spec below for each affected row. Never rely on
the default spec or promote an unrelated scratch file.

### Prepare Live independently

Build the [protocol inventory](references/live-api-schema.md) **before**
editing the maintained source. Local fetch parses and reserializes JSON.
It neither discovers upstream changes nor writes source metadata.

```bash
config_dir=packages/googleai_dart/.agents/skills/websocket-googleai/config
spec_name=live
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch --config-dir "$config_dir" --spec-name live
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir "$config_dir" --spec-name live
```

Compare parsed source, `latest-<spec>.json` and canonical data. Record three
independent byte digests. For formatting-only differences retain canonical
bytes and history and verify with clean scratch. For contract changes
promote the reviewed normalized bytes to `packages/googleai_dart/specs/live-api-schema.json`
alongside the maintained source edit. Check semantic equality, source_sha256,
sha256 and embedded evidence pins separately. Reconcile pin-only changes
explicitly. No reference adapter runs for Live.

## Specs

| Spec | Description |
| --- | --- |
| `live` | Real-time bidirectional audio/video streaming via WebSocket |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
- [references/live-api-schema.md](references/live-api-schema.md)
