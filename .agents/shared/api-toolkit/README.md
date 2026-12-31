# API Toolkit (Shared)

Unified shared toolkit for OpenAPI and WebSocket package maintenance.

For client upgrades follow the [shared SDK alignment workflow](references/sdk-alignment.md) and [core review checklist](references/REVIEW_CHECKLIST-core.md) alongside the package skill.

## Public CLI

```bash
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py <command> ...
```

Install Python dependencies first (required for `generate-llms-txt`):

```bash
pip install -r .agents/shared/api-toolkit/requirements.txt
```

Commands:
- `create` - bootstrap a new OpenAPI package, skill config, and creation plan
- `fetch` - fetch or copy the latest candidate spec/schema into scratch output
- `review` - diff canonical vs candidate specs and report implementation gaps
- `describe` - introspect config, specs, and manifest state
- `scaffold` - generate schema, enum, message, config, or barrel scaffolds
- `verify` - run implementation, export, docs, README, or combined verification

### Coverage evidence

Use the [verification depth guide](references/evidence.md) to configure and
interpret split resources, acknowledged alternatives, exact field keys and
global Python method mappings. Any skip now sets implementation
`partial_coverage`. Inspect the separate acknowledgment and evidence counts.

### Named enum verification

`verify --checks implementation --scope all` also checks unchanged named string-enum schemas against uniquely matched Dart declarations, even when no manifest entry exists. Explicit manifest mappings, schema aliases and skips retain precedence; discovery never writes the manifest. The result includes `enum_discovery` with inferred checks, unmatched schemas and explicit skips. Ambiguous matches receive a warning instead of an arbitrary selection.

Checks use exact values from the selected enum/value class, its typed top-level codecs/extensions, or actual sealed variants. Comments, unrelated types and substrings cannot supply missing wire values. Raw-string-preserving value classes need no invented `unknown` wire value; existing explicit enum entries retain their fallback checks. Automatic discovery checks completeness without imposing new unknown-value parsing behavior. Integer and manually mapped inline enums retain their existing checks.

Discovery is limited to `--scope all`; changed/critical/type scopes remain local. This is static representation evidence, not proof of parser control flow or full schema coverage. Reverse enum drift, automatic inline enum discovery and unrelated API repairs remain separate work.

### README verification

`verify --checks readme` follows the [shared README template](../readme-template.md). Usage topics can be flat `<details>` disclosures or grouped under H3 category headings. The legacy H3 task heading followed by `<details>` is also supported. The reported `usage_subsections` count measures topics, rather than category headings.

Each topic needs a nonempty summary, a closing `</details>` tag, and a link to an existing Dart example. Inline code is optional: a concise explanation plus a full example link is enough for an advanced workflow. Expanded topics and disclosures with an `open` attribute receive warnings. Every example link is checked independently; another topic's valid link cannot cover a missing link or file. Markup and links inside code or HTML comments do not count as topics or examples.

## Config Contract

Each migrated skill keeps exactly four config files in `config/`:
- `package.json`
- `specs.json`
- `manifest.json`
- `documentation.json`

Checked-in canonical specs live under the package `specs/` directory, not inside skill config.

`specs.json` may also define:
- `output_dir` for fetched candidate specs; when omitted, api-toolkit uses the OS temp directory
- per-spec auth with `requires_auth`, `auth_env_vars`, and optional `auth` transport config

Auth transport config shape:

```json
{
  "location": "header",
  "name": "Authorization",
  "prefix": "Bearer "
}
```

## Workflow

For existing clients use the package skill to prepare the frozen input.
Some providers require independent normalization instead of remote fetch.
Follow the [shared workflow](references/sdk-alignment.md) through review,
implementation and verification in both scopes. Use `scaffold` where suitable.

For new clients run `create`, complete the provider guidance, implement
the API and run full verification and the package checks.

## Path Resolution

- Existing-package commands resolve package and repo roots from `--config-dir`
- Use an absolute `--config-dir` when running outside the repo root
- `create` supports `--repo-root`; use it when bootstrapping from outside the repo root
- Multi-spec skills should use `--spec-name` for `review`, `describe`, `scaffold`, and `verify`

## CLI DX

- All commands support `--format text|json`
- `describe`, `review`, and `verify` support `--fields`
- JSON is the default when stdout is not a TTY
- Exit codes: `0` success, `1` actionable verification failure, `2` usage/config/runtime failure
- Use `--dry-run` where available before mutating workflows

## Shared References

- [Core Implementation Patterns](references/implementation-patterns-core.md)
- [Core Review Checklist](references/REVIEW_CHECKLIST-core.md)

### Contract fixtures

An OpenAPI manifest can register reviewed Dart unit suites under
`coverage.evidence.<spec>.contract_suites`. Full verification partitions
acknowledged skips into directional alternatives, linked fixtures, historical
exceptions and remaining unverified skips. All remain skips. Enum discovery
separates declarations, fixture carriers and unmatched names.

Use `skips.cases` to map a manifest key to an identifier in a direct
`test('Key', ...)` with an assertion. Use `enums.cases` for an unmatched
schema name and its `enumCase('Name', ...)` projection. These calls use the
standard two-space indentation inside main. Give each suite a unit test
`file`. Optional `skips.dispatch` entries specify class, factory and wire
discriminator for literal switch label checks. These do not validate nested
payloads or prove that each arm constructs the right variant. Historical
cases use `absent` or `retired` and require separate scope review.

Review the suite, its helpers, schema definitions and manifest bindings on
each change. Record the verifier's suggested SHA-256 only after checking
the diff and running the linked Dart suites. The fingerprint covers the
whole fixture file and each directly associated schema, not transitive
references or SDK source. Always run the Dart tests separately. The verifier
never executes package code. See the OpenAI manifest and test_contract_suites.py
for worked examples and negative controls.
