# December 12 OpenAI alignment verification

The canonical snapshot contains 425 HTTP operations, 33 webhook entries and
2,584 schemas. Its parsed JSON matches the immutable upstream file. The
[metadata](../spec_metadata.json) records the canonical and upstream byte
digests, both SDK commits and the previous November pin.

## Implementation and review evidence

| Issue | Public-path evidence |
| --- | --- |
| [#693](https://github.com/davidmigloz/ai_clients_dart/issues/693) | Inline, file and URL input audio, returned items, lane-scoped audio buffers and WebSocket framing. [PR #707](https://github.com/davidmigloz/ai_clients_dart/pull/707) |
| [#694](https://github.com/davidmigloz/ai_clients_dart/issues/694) | Video references, hosted and client execution, tool results and historical replay. [PR #710](https://github.com/davidmigloz/ai_clients_dart/pull/710) |
| [#695](https://github.com/davidmigloz/ai_clients_dart/issues/695) | Persistent reasoning, deadlines, hosted clocks and timing item replay. [PR #711](https://github.com/davidmigloz/ai_clients_dart/pull/711) |
| [#696](https://github.com/davidmigloz/ai_clients_dart/issues/696) | Compaction, Conversations and token counts, typed search text and image results, nullable settings and preview variants. [PR #713](https://github.com/davidmigloz/ai_clients_dart/pull/713) |
| [#697](https://github.com/davidmigloz/ai_clients_dart/issues/697) | Fifteen Agent stores and note operations, session history and saved tool configuration. [PR #712](https://github.com/davidmigloz/ai_clients_dart/pull/712) |
| [#698](https://github.com/davidmigloz/ai_clients_dart/issues/698) | Terminal expiry and handler cancellation, detailed create input, vault updates, session and subagent usage, retained budget events and compaction guidance. [PR #716](https://github.com/davidmigloz/ai_clients_dart/pull/716) |
| [#699](https://github.com/davidmigloz/ai_clients_dart/issues/699) | Live standby and wake policy, pause, connected usage and SIP codec preferences. [PR #714](https://github.com/davidmigloz/ai_clients_dart/pull/714) |
| [#700](https://github.com/davidmigloz/ai_clients_dart/issues/700) | Ten Admin profile, policy and watermarking operations at organization and project scope. [PR #709](https://github.com/davidmigloz/ai_clients_dart/pull/709) |
| [#701](https://github.com/davidmigloz/ai_clients_dart/issues/701) | Twelve Health Alert operations, both webhook payload types, costs and completions reporting. [PR #715](https://github.com/davidmigloz/ai_clients_dart/pull/715) |
| [#702](https://github.com/davidmigloz/ai_clients_dart/issues/702) | Project key lifecycle and monthly limits, organization and project spend alerts, and custom HTTPS storage. [PR #717](https://github.com/davidmigloz/ai_clients_dart/pull/717) |
| [#703](https://github.com/davidmigloz/ai_clients_dart/issues/703) | Effective image model IDs in HTTP and terminal SSE; multipart and JSON moderation coverage. [PR #708](https://github.com/davidmigloz/ai_clients_dart/pull/708) |
| [#704](https://github.com/davidmigloz/ai_clients_dart/issues/704) | Retirement guidance, stream diagnostic redaction and finite local tool arguments. [SDK comparison](sdk-compatibility.md) [PR #718](https://github.com/davidmigloz/ai_clients_dart/pull/718) |

Every implementation received independent adversarial review, with re-review
after fixes. Release readiness is recorded separately from publishing.

## Inventory dispositions

The [inventory](inventory.json) assigns 548 structural or metadata records to
feature owners in the evidence table. The other 787 entries belong to #705.
There are 89 annotation-only changes and 698 equivalent singleton-enum and
const substitutions. Follow the owning receipt for structural changes,
including shared types represented by containing models. The manifest maps
concrete public carriers where the verifier can follow them. For the 49
modified Agent operations in #698, the shared rate-limit decoder already
handles the added HTTP 429 responses. The three success page changes use
equivalent list discriminators, and the Vault rotation addition is an example.

The following source deltas remain outside the bounded implementation.

- Agent session access-program authoring and the separate organization and
  project hard-spend-limit administration endpoints remain deferred. The
  project key limit and monthly spend-alert routes are implemented.
- Operations and schemas for retired hosted Evals retain compatibility
  bindings. Local Shell records and old webhook deliveries still decode.
- The SDK conveniences listed in the [SDK comparison](sdk-compatibility.md)
  are separate from shared wire contracts. The dated October and November
  receipts still document earlier Admin and legacy coverage limits.
- Healthcare configurations, Chat model snapshots and GPT-Live-1.1 use
  existing string model IDs. Account restrictions apply to Healthcare
  features, including its dedicated web-search index.
  [OpenAI API changelog](https://developers.openai.com/api/docs/changelog)
- [HTTP/2 #408](https://github.com/davidmigloz/ai_clients_dart/issues/408)
  remains the separate adoption tracker.

## Integrated validation

Formatting left 933 Dart files unchanged. Fatal-info analysis passed for
`openai_dart` and `open_responses`. Their VM unit suites passed 27,531 tests
combined, with five credential-dependent configuration skips. The Admin
alerts, Admin and Live media examples ran offline. The package publication
dry run reported zero warnings.

Focused compiled tests passed 390 cases across the Dart JavaScript and
WebAssembly targets in Node. An additional headless Chrome smoke probe
exercised the public Responses SSE mock and malformed field redaction on both
targets. The general browser test runner did not complete locally, so the
Chrome result covers the standalone smoke probe. No live OpenAI requests ran.

The November verifier baseline below uses commit `99d89814`, before the last
three implementation PRs merged. December full and changed checks use the
assembled client and promoted source. Admin routes excluded by the verifier's
historical prefix rule have public MockClient fixtures in their PRs.

| Toolkit check | November baseline | December full | December changed scope |
| --- | ---: | ---: | ---: |
| Implementation errors / warnings / infos | 1317 / 230 / 375 | 1522 / 270 / 442 | 649 / 62 / 130 |
| Consistency errors / warnings | 0 / 129 | 0 / 129 | 270 / 65 |
| Private helper export findings | 12 | 12 | 12 |
| Docs errors / warnings | 1 / 0 | 0 / 0 | 0 / 0 |
| README errors / warnings | 0 / 4 | 0 / 0 | 0 / 0 |

The toolkit still exits with findings. It identifies 393 changed
types and 270 missing manifest entries, compared
with 338 before the focused mappings. Some missing entries are aliases,
composed fragments and the deferred contracts above. The generic verifier also
reports conventions such as variant getters, copy methods and fragments
implemented by shared codecs. The 12 export findings are the same internal
helper files in both full runs. No coverage exclusion was added during closeout.
