# Implementation Patterns

- Extend the shared core patterns in [implementation-patterns-core.md](../../../../../../.agents/shared/api-toolkit/references/implementation-patterns-core.md).
- Keep package-specific layering consistent with `packages/googleai_dart/lib/src/`.
- Use `describe` before adding new manifest entries or scaffolds.

## Direction and delivery

A generated message class cannot prove dispatch. Scaffolding searches client
before server. Verify direction, parent, subtype, wrapper key, nested payload
and export separately. Include typed cancellation checks even when the
unknown fallback retains the raw map. Assert both public outbound frames and
inbound dispatch where applicable. Mutate a discriminator or nested value
in isolation and require the fixture to fail.

Register listeners before sending setup. Distinguish socket termination,
session disposal and reusable LiveClient.close(). For avatar startup retain
first-listener order, setup and MP4 initialization data through peer close.
Check both configured bounds (currently 64 events and 16 MiB), explicit
overflow, terminal errors and delayed draining. Test slow consumers, double
close and late callbacks. Deliver complete text or binary messages at the
WebSocket API and respect batching. Test SSE byte splitting below its parser.
