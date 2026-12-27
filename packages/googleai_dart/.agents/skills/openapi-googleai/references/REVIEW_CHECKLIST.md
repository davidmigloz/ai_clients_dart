# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages.

### Package-Specific Checks

- [ ] Update affected consumer skills and references in `skills/` in the same PR as public API or documented behavior changes. Check model compatibility, retries and stream behavior.
- [ ] Apply the [joint regression and deployment matrix](../../../google-alignment.md).
  Verify version and beta headers, public replay, typed deltas, media,
  credentials and shared models in each applicable transport.
- [ ] Assert `alt=media` on raw downloads requiring it, update Dartdoc and
  verify final URLs, bytes and headers. Test native redirects, direct web
  bytes and explicit unsupported stubs according to platform capabilities.
- [ ] Recheck excluded PaLM and transferOwnership paths across backends.
  Audit dynamic, files:register, environments and upload aliases against
  physical verbs. Distinguish resumable workspace upload from direct PUT.
  Inspect docs exclusions including generated files, operations and permissions.
- [ ] Preserve namespaced mappings such as `interactions:Tool`, shared
  sentinel imports, File aliases, enum codecs and justified empty markers.
  Probe wrong thoughtSignature and previous_interaction_id keys. Distinguish
  retired mappings from delegated Bidi types and missing implementations.
