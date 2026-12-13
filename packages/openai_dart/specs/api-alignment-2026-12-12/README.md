# OpenAI API alignment for December 12, 2026

[Epic #692](https://github.com/davidmigloz/ai_clients_dart/issues/692) covers
the upstream changes since the [November 17 alignment](../api-alignment-2026-11-17/README.md).
The Dart baseline is the published `openai_dart` 13.0.0 plus the Responses,
Chat and speech wire changes in [#691](https://github.com/davidmigloz/ai_clients_dart/pull/691),
at [`6b11fb56`](https://github.com/davidmigloz/ai_clients_dart/commit/6b11fb568ff08e0a88f9821e9e3ca694cf7a6215).

## Source pins

- The API changelog and dated deprecations establish release and retirement
  scope. [API changelog](https://developers.openai.com/api/docs/changelog) ·
  [Deprecations](https://developers.openai.com/api/docs/deprecations)
- OpenAPI `f74d8bb2` contains 425 HTTP operations, 33 webhook entries and 2,584
  schemas. The toolkit candidate matches the immutable source as parsed JSON.
  [OpenAPI source](https://github.com/openai/openai-openapi/blob/f74d8bb259ed286efbe570540c2d7afbf6eff4d0/openapi.json)
- Python 3.68.0 and Node 7.74.0 are the reference releases. The inventory stores
  their exact commits plus the raw and normalized OpenAPI digests.
  [Python changes since 3.53.0](https://github.com/openai/openai-python/compare/v3.53.0...v3.68.0) ·
  [Node changes since 7.58.0](https://github.com/openai/openai-node/compare/v7.58.0...v7.74.0)

## Implementation order

| Issue | Outcome | Prerequisites |
| --- | --- | --- |
| [#693](https://github.com/davidmigloz/ai_clients_dart/issues/693) | Responses audio inputs and WebSocket content-part buffers | Independent |
| [#694](https://github.com/davidmigloz/ai_clients_dart/issues/694) | Hosted and client-side video understanding, including tool round trips and cache breakpoints | #693 |
| [#695](https://github.com/davidmigloz/ai_clients_dart/issues/695) | Persistent reasoning beta, clocks and deadlines | #694 |
| [#696](https://github.com/davidmigloz/ai_clients_dart/issues/696) | Responses compaction and search parity on top of #691 | #695 |
| [#697](https://github.com/davidmigloz/ai_clients_dart/issues/697) | Agent memory and history stores, notes and tool configuration | Independent |
| [#698](https://github.com/davidmigloz/ai_clients_dart/issues/698) | Agent session expiry, messages, usage and vault updates | #697 |
| [#699](https://github.com/davidmigloz/ai_clients_dart/issues/699) | Live standby, pause/resume and SIP audio settings | Independent |
| [#700](https://github.com/davidmigloz/ai_clients_dart/issues/700) | Organization profile, policies and organization/project text watermarking | Independent |
| [#701](https://github.com/davidmigloz/ai_clients_dart/issues/701) | Health alerts, webhook events, costs and usage grouping | Independent |
| [#702](https://github.com/davidmigloz/ai_clients_dart/issues/702) | Project key lifecycle and limits, spend notifications and external storage | Independent |
| [#703](https://github.com/davidmigloz/ai_clients_dart/issues/703) | Image edit moderation and model reporting | Independent |
| [#704](https://github.com/davidmigloz/ai_clients_dart/issues/704) | Retired API surface, migration and remaining SDK compatibility | #696 |
| [#705](https://github.com/davidmigloz/ai_clients_dart/issues/705) | Snapshot promotion, coverage reconciliation and release-readiness verification | #693–#704 |

Start with #693. The four Responses tickets are sequenced because they edit the
same input, output and transport unions. Reuse the public transport and
wire-data paths from #691.

## Changelog dispositions

| Announcement | Dart work |
| --- | --- |
| Dec 11 GPT-6.3 Astra and audio | Responses audio goes in #693. Responses and Chat Completions already accept string IDs. Verify sample model choices in #705. |
| Dec 11 video understanding and persistent reasoning beta | #694 and #695 cover the typed contracts and workflow guidance. |
| Dec 11 Healthcare model configurations and Nov 24 Healthcare variants | Existing Responses model strings support the IDs. Record eligibility and model behavior from upstream references where relevant in #705. |
| Dec 11 text watermarking and Dec 4 organization settings | #700 covers the new Admin routes. |
| Dec 6 Java 5.0, Dec 2 Go 4.0, Nov 21 Ruby 1.0 | #704 checks relevant wire behavior and retirements. Each SDK retains its language-specific surface. |
| Dec 3 Health alerts | #701 covers Admin rules, notification retrieval and webhook decoding. |
| Nov 24 chat-latest snapshot | Existing model strings accept the alias. Check guidance in #705. |
| Nov 19 GPT-Live-1.1 and WebRTC standby | #699 covers the protocol changes and example. Existing Live model strings accept the ID. |

## Contract decisions to verify

- **Responses media.** Check HTTP and WebSocket input variants independently.
  The pinned OpenAPI defines cache breakpoints on audio and video references.
  Confirm the December SDK video types against the late OpenAPI change before
  choosing the public surface. Verify hosted reads and client-supplied results,
  plus event ordering, input replay and buffer cleanup.
  [Audio guide](https://developers.openai.com/api/docs/guides/audio-understanding) ·
  [Video guide](https://developers.openai.com/api/docs/guides/tools-video-understanding) ·
  [Pinned Node Responses types](https://github.com/openai/openai-node/blob/c407729b6b24a1752ff38ab63407c4bd5703be7d/src/resources/responses/responses.ts)
- **Reasoning.** Preserve existing background windows. Verify beta deadlines,
  clock items and applied reasoning through request, stream and response
  models, including continuation and cancellation.
  [Persistent reasoning guide](https://developers.openai.com/api/docs/guides/persistent-reasoning)
- **Existing wire coverage.** #691 already models image search results and
  image settings and preserves extra response payload data. Check preview
  variants, typed compaction fields, requiredness and transport paths before
  introducing additional models. #583 already models the dedicated image
  classifier response. Verify that branch against the formalized schema with
  synthetic fixtures. [#691](https://github.com/davidmigloz/ai_clients_dart/pull/691) ·
  [#583](https://github.com/davidmigloz/ai_clients_dart/pull/583)
- **Agents.** Expiration needs independent coverage from existing budgets.
  Verify terminal behavior through the run helpers, old event decoding and
  current compaction semantics against SDK source. Check store pagination,
  note paths and reusable tool settings through the public package.
  [Python Agent resources](https://github.com/openai/openai-python/tree/36545fd1769e316cf140b31551c54b6e4629743c/src/openai/resources/beta/agents)
- **Admin.** Preserve the distinct organization and project settings paths.
  Verify missing values, inherited defaults and reset behavior, key visibility,
  cost groups, notification routing and webhook decoding. The 22 new Admin
  operations comprise 10 profile/policy/watermarking operations and 12 health
  operations. [Pinned Admin resources](https://github.com/openai/openai-python/tree/36545fd1769e316cf140b31551c54b6e4629743c/src/openai/resources/admin/organization)
- **Retirements.** Reconcile Local Shell, Evals, saved prompts, Videos Batch
  input and the announced December 15 self-serve fine-tuning shutdown. Where a
  public change is warranted, include the migration and preserve applicable
  historical decoding and fine-tuned model inference.
  [Deprecations](https://developers.openai.com/api/docs/deprecations)
- **HTTP/2.** [#408](https://github.com/davidmigloz/ai_clients_dart/issues/408)
  remains the separate adoption tracker. Its 3.2.0 retest still found request
  cancellation and full upload buffering blockers.

## Inventory and validation

See the [verification receipt](verification.md) for merged work and final validation.

The [inventory](inventory.json) assigns one primary ticket to every raw
operation, webhook and named schema delta. The raw comparison includes 37 added
and 117 modified HTTP operation objects, two new webhook entries, and 310
added, 860 modified and nine removed schemas. It separates descriptive changes
and equivalent fixed literals. Shared envelopes also receive regression
coverage in the feature tickets that exercise them.

The toolkit reports 37 additions, five endpoint changes and 393 schema
changes at its extraction level. Its 338 missing manifest entries are planning
diagnostics and include new aliases and schema variants. #705 reconciles the
diagnostics against the November snapshot and promotes the pinned candidate
after implementation.

Each implementation PR should exercise the public API through deterministic
unit fixtures, follow the create-pr template, address independent adversarial
review findings and pass CI on the reviewed commit. Update README usage in
concise collapsible sections with a basic Responses call first. Add examples
where they demonstrate a new workflow. Use migration guidance for targeted
breaking changes and leave changelog generation to the release workflow.
Close out after toolkit verification, VM and applicable browser coverage, and a
publication dry run. Release preparation and publication follow separately.
