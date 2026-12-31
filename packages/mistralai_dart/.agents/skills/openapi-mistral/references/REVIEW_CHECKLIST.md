# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages.

## Mistral evidence

- [ ] Update affected consumer skills and references in `skills/` in the same PR as public API or documented behavior changes. Check model compatibility, retries and stream behavior.
- [ ] Compare pinned Python and TypeScript releases, public guides and separately labeled supplemental sources. Inspect the actual Python audit and YAML scalar comparison, raw and normalized hashes and preserved metadata.
- [ ] Map every fragment variant to a physical request and fixture using the [transport table](package-guide.md#api-variants-and-transports). Exercise the [capability matrix](implementation-patterns.md#model-and-capability-matrix) across tools, structured outputs, multimodal inputs and replay.
- [ ] Verify conflicting stream flags, stalled cancellation, structured chunks and independent framing for SSE, NDJSON and sockets. Run affected browser JavaScript and Wasm fixtures.
- [ ] For each deployment test required and forbidden credentials, workspace, organization and Enterprise requirements, hosted-only operations, browser restrictions, exchanges and redaction in errors, diagnostics and object strings. Reassess [Voice provisioning](https://github.com/davidmigloz/ai_clients_dart/issues/627) and [browser speech](https://github.com/davidmigloz/ai_clients_dart/issues/628) against their unblock conditions.
- [ ] Revisit uploads (#304), browser headers (#314), usage (#410), cancellation (#438), structured streams (#594), Search errors (#630), empty 204 deletes (#631), secret redaction (#632) and classification routes (#633). Compare HTTP, multipart, pagination, cancellation and Responses with pinned `openai_dart`, unions and tool deltas with `anthropic_sdk_dart`, and other clients sharing the browser or transport mechanism.
- [ ] Reconcile the [November diagnostics](../../../../specs/api-alignment-2026-11-27/verification.md) by symbol. Missing `copyWith` on Agent, ToolCall, LibraryList, SharingDeleteRequest and SharingRequest is real convenience debt. Revisit Agent and LibraryList on their next contract changes. Preserve Agent ID equality unless separately reviewed for compatibility.
- [ ] Verify Admin operations individually through public accessors and fixtures. The November filename heuristic missed 49 endpoints across split resources. Inspect method_routes and recheck all acknowledged skips, including alternative digests, fixture links and unverified_skips.
