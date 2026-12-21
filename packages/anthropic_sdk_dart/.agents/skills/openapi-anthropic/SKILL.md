---
name: openapi-anthropic
description: Align anthropic_sdk_dart with the public Claude API and official SDKs. Use for full SDK upgrades, source audits, spec refresh, change review, scaffolding, and release readiness.
---

# Anthropic OpenAPI Workflow

## Prerequisites

- Auth: No auth env vars required.
- CLI: `python3 .agents/shared/api-toolkit/scripts/api_toolkit.py`
- Existing-package commands: run the repo-relative examples from the repository root. If you run them elsewhere, invoke the script via an absolute path and pass an absolute `--config-dir`.

## Workflow

Read and follow the [shared SDK alignment workflow](../../../../../.agents/shared/api-toolkit/references/sdk-alignment.md)
and [package checklist](references/REVIEW_CHECKLIST.md). Use the commands below
at the corresponding stages of the shared workflow.

### Claude source audit

Prioritize Messages and compatibility. Cover streaming, tools, Batches, Files,
Skills, Models, Managed Agents, public betas, Admin, Compliance and cloud
providers. Check Claude Platform release notes, HTTP guides and version
migrations against explicit legacy and default behavior. Compare historical
bugs with `openai_dart`. See the [previous inventory](../../../specs/api-alignment-2026-11-11/).

- [Rust](https://github.com/anthropics/anthropic-sdk-rust) is the primary
  typed reference for request/response distinctions, unions, optionality,
  builders, serialization, streaming events and errors. Check feature gates.
- [TypeScript](https://github.com/anthropics/anthropic-sdk-typescript)
  cross-checks wire behavior, defaults, pagination, streaming and helpers.
- [Python](https://github.com/anthropics/anthropic-sdk-python) supplies
  the toolkit's Python resource and export adapters and an independent
  check for gaps or disagreements. Keep its audit pin synchronized.

Prepare the candidate as below before review. The toolkit expects
`/tmp/openapi-anthropic-dart/latest-<spec>.json`.

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py review --config-dir packages/anthropic_sdk_dart/.agents/skills/openapi-anthropic/config
```

At promotion, copy the verified candidate byte-for-byte to
`packages/anthropic_sdk_dart/specs/openapi.yaml`. Set `pinned_hash` in
`config/specs.json` to its decompressed SHA-256. Update manifest mappings
and `audit.reference_impl.ref` (Python). Retain prior pins in
`specs/spec_metadata.json` and record SDK revisions, actual bundle sources
and digests. Adapt the last reconciliation script to the new pins and counts.

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir packages/anthropic_sdk_dart/.agents/skills/openapi-anthropic/config --checks all --scope all
```

### Prepare a candidate

Anthropic's official SDKs publish the OpenAPI fixture at
`scripts/mock-spec.json.gz`. The [spec source change](https://github.com/anthropics/anthropic-sdk-python/commit/f9b0cf281932512e6b40cd1a887a44542c883468)
replaced the public Stainless URL in `.stats.yml`. Use immutable Git commit
references and compare the archives before updating the canonical snapshot.
For new rounds, download the Rust, TypeScript and Python bundles at frozen
SHAs into temporary files. Record compressed and decompressed SHA-256 for
each and compare bytes. Investigate differences (including SDK release lag
or gzip metadata) before promotion. Document the matching source pair and
any outlier. Never silently substitute a different revision or mix snapshots.

The example below demonstrates matching Rust v0.3.0, TypeScript sdk-v1.23.0
and Python v2.23.0 bundles. These are example inputs only. Read the actual
baseline from spec metadata and replace all five values for the new cutoff.

```bash
(
  set -eu
  rust_ref=4c7e9cec62687a9f728af1c75ce0462b2fbc01e2
  typescript_ref=bd0947d98665dabee7932e46e961d84e5fd3ece0
  python_ref=bf66a99f6773d0df1946f966f28df46e65737af8
  bundle_sha=ac55fb20118b50f20fe5ba9509a0b4575c76790b322a27829e72949edf1a4604
  spec_sha=0dc0dcab2da767df733d14c2201f577640a19a9e6134519fbb8e933841dad99b
  candidate_dir=/tmp/openapi-anthropic-dart
  mkdir -p "$candidate_dir"
  staging_dir=$(mktemp -d "$candidate_dir/.candidate.XXXXXX")
  trap 'rm -r "$staging_dir"' EXIT
  cd "$staging_dir"
  curl -fsSL --retry 2 -o python.json.gz "https://raw.githubusercontent.com/anthropics/anthropic-sdk-python/$python_ref/scripts/mock-spec.json.gz"
  curl -fsSL --retry 2 -o typescript.json.gz "https://raw.githubusercontent.com/anthropics/anthropic-sdk-typescript/$typescript_ref/scripts/mock-spec.json.gz"
  printf '%s  %s\n' "$bundle_sha" python.json.gz "$bundle_sha" typescript.json.gz | shasum -a 256 -c
  cmp python.json.gz typescript.json.gz
  curl -fsSL --retry 2 -o rust.json.gz "https://raw.githubusercontent.com/anthropics/anthropic-sdk-rust/$rust_ref/scripts/mock-spec.json.gz"
  cmp rust.json.gz typescript.json.gz
  gzip -dc rust.json.gz > latest-main.json
  printf '%s  %s\n' "$spec_sha" latest-main.json | shasum -a 256 -c
  python3 -m json.tool latest-main.json > /dev/null
  mv latest-main.json "$candidate_dir/latest-main.json"
)
```

The toolkit's `fetch` command in `local_file` mode stages the committed
`specs/openapi.yaml` for offline use. Run it when you need a copy of the current
snapshot. It writes to the same candidate path, so use the bundle preparation
above as the last preparation step before comparing a newer snapshot.

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py fetch --config-dir packages/anthropic_sdk_dart/.agents/skills/openapi-anthropic/config
```

## Specs

| Spec | Description |
| --- | --- |
| `main` | Anthropic API for Claude models |

## Package References

- [references/package-guide.md](references/package-guide.md)
- [references/implementation-patterns.md](references/implementation-patterns.md)
- [references/REVIEW_CHECKLIST.md](references/REVIEW_CHECKLIST.md)

## Documentation Artifacts

Lead with a basic Messages call.

1. **Example** — add an `example/<feature>_example.dart` if the change introduces a new tool, content block type, or API surface. Follow the pattern of existing examples (e.g., `web_search_example.dart`). Verify with `dart analyze`.
2. **README** — update `README.md`:
   - Features section: mention the new capability in the relevant bullet.
   - Examples table: index each runnable example exactly once. Check mappings in `config/documentation.json`.
3. **llms.txt** — regenerate with the toolkit so the new example is indexed with its token count:
   ```bash
   python3 .agents/shared/api-toolkit/scripts/api_toolkit.py generate-llms-txt \
     --config-dir packages/anthropic_sdk_dart/.agents/skills/openapi-anthropic/config
   ```
