# Field coverage audit

[Tracker #871](https://github.com/davidmigloz/ai_clients_dart/issues/871)
continues #856 at 2af049a09bf67044d1d8f9a412b4ed5cfda915ab on
2026-12-30 16:57 UTC. Keep the [same contract and pins](../README.md),
11.0.0 consumer baseline and existing [route and incident checks](../regressions.md).
The three SDK bundles still match, full and changed checks match the prior
round and 3,274 offline tests pass. No refresh, live calls or release.

## Plan

1. #872 indexes all 2,925 component schemas and 8,484 declared properties.
   Keep the [earlier rows](../../api-alignment-2026-12-25/schemas.tsv)
   for per-schema sources and fixtures. Retain the existing operation,
   webhook and metadata evidence and its negative controls.
2. #873 checks nested JSON, equality, hashing, diagnostics, mutation,
   copying and replay in tool inputs, outputs, examples and schemas.
3. #874 checks field fidelity by direction, optional and unknown data,
   typed and raw coverage, variants, pagination and cloud behavior.
   The [Rust session request](https://github.com/anthropics/anthropic-sdk-rust/blob/cbd6d0425d26d8bfa6bb083ccfaff1932111d39c/src/types/beta/sessions/mod.rs#L519-L551)
   permits public GitHub repositories without authorization_token. Dart
   currently requires it. Confirm the request boundary and preserve private
   repository support. Add deterministic public fixtures for confirmed gaps.
4. #875 compares exact findings, checks false positives against actual codecs,
   records limits and verifies consumer documentation and integrated behavior.
   Each implementation ticket depends on #872. Closeout depends on both.

## Reproduction

From the repository root at the frozen revision with this audit directory
available, follow the [bundle steps](../README.md#reproduction-and-limits)
and stage the verified candidate. Use the same toolkit dependencies.
Keep the separate schema and reference outputs. Run in Bash.

```bash
pkg=packages/anthropic_sdk_dart
fields=$pkg/specs/api-alignment-2026-12-30/fields
cfg=$pkg/.agents/skills/openapi-anthropic/config
tool=.agents/shared/api-toolkit/scripts/api_toolkit.py
base=2af049a09bf67044d1d8f9a412b4ed5cfda915ab
tmp=$(mktemp -d)
python3 "$tool" review --config-dir "$cfg" --git-ref "$base" > "$tmp/base.review"
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope all > "$tmp/base.full"
python3 "$tool" verify --config-dir "$cfg" --spec-name main --checks all --scope changed --git-ref "$base" > "$tmp/base.changed"
for check in schema reference; do
  python3 "$tool" audit --config-dir "$cfg" --spec-name main --checks "$check" > "$tmp/base.$check"
done
python3 -B "$fields/index.py" "$tmp/base" --out "$tmp"
```

The generated schemas.tsv follows the [OpenAI lookup](https://github.com/davidmigloz/ai_clients_dart/blob/2af049a09bf67044d1d8f9a412b4ed5cfda915ab/packages/openai_dart/specs/api-alignment-2026-12-25/verify.py#L61-L83).
All lookup tuples were compared independently. Of the 360 previous shared
rows, five have matching manifest keys without an explicit schema reference,
277 have a reference chain and 78 have neither. All 78 still have carrier
assignments. The schema audit's 313 unmatched names overlap 62 of these.
Directions follow explicit references. Standalone includes stream and
SDK shapes that need separate inspection. An enclosing class, a matching
key or a fixture anchor alone cannot establish field support.

The baseline pins lookup paths, all 957 skip entries including 21 outside
the current skip classification, and the complete multiset of 1,605 findings.
diagnostics.jsonl retains group, severity, name, message and file where given.
One reference finding can contain many names. Do not equate warning counts
with distinct defects. Review report differences before updating expectations.
