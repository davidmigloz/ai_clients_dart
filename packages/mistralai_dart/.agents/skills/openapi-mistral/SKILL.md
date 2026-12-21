---
name: openapi-mistral
description: Update mistralai_dart from Mistral AI OpenAPI changes. Use for full SDK alignment, spec refresh, change review, scaffolding, and verification.
---

# Mistral AI OpenAPI Workflow

## Prerequisites

- Auth: No auth env vars required.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

### Freeze and compare sources

Read [release notes](https://docs.mistral.ai/resources/release-notes),
[API reference](https://docs.mistral.ai/api), migrations, deprecations and
linked guides. Pin released tags and resolved SHAs for
[Python](https://github.com/mistralai/client-python) (resources, models,
serialization) and [TypeScript](https://github.com/mistralai/client-ts)
(streams, browser behavior, helpers and independent wire evidence).
Label supplemental unreleased commits separately and explain why they are
needed. Check guide-only Admin and Voice Agents contracts even if SDKs lag.
See the [November inventory](../../../specs/api-alignment-2026-11-27/inventory.json).

### Prepare one reproducible candidate

Run from the repository root in one shell. Set the [public OpenAPI YAML](https://docs.mistral.ai/openapi.yaml)
source and toolkit configuration.

```bash
config_dir=packages/mistralai_dart/.agents/skills/openapi-mistral/config
source_url=https://docs.mistral.ai/openapi.yaml
```

Follow the [shared YAML normalization recipe](../../../../../.agents/shared/api-toolkit/references/yaml-candidate.md) before staging.
In November three Admin maxima written as `1e+06` became strings under
PyYAML. Verify they remain numbers where present.

Set `specs.main.audit.reference_impl.ref` in [config/specs.json](config/specs.json)
to the pinned Python commit before auditing. Check the effective SHA, status,
nonempty resource and type inventories and extraction warnings. An unavailable
reference can return success. Resolve or document missing coverage.

```bash
mkdir -p /tmp/openapi-mistralai-dart
cp "${archive:?}/openapi.json" /tmp/openapi-mistralai-dart/latest-main.json
cmp "$archive/openapi.json" /tmp/openapi-mistralai-dart/latest-main.json
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir "${config_dir:?}"
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py audit --config-dir "$config_dir" --checks all --include-excluded
```

The toolkit expects `latest-<spec>.json`. At promotion check the staged digest
against the archive, then copy to `packages/mistralai_dart/specs/openapi.json`.
Build `spec_metadata.json` from the frozen baseline. Retain old provenance
in history even for unchanged version strings. Record cutoff, source, fetch
time, raw and normalized hashes, normalization recipe and SDK references.
Run both [verification scopes](../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md#verification)
with `spec_name=main` and the frozen baseline SHA.

## Specs

| Spec | Description |
| --- | --- |
| `main` | Mistral AI API for chat, embeddings, and more |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)
