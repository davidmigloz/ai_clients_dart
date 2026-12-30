# December 30 release candidate checks

[Parent #856](https://github.com/davidmigloz/ai_clients_dart/issues/856) tracks
the independent reviews, exact commit checks, final package dry run and
integrated main results. This is the candidate record for #860.

## Contract and implementation

| Ticket | Integrated change | Reproduction |
| --- | --- | --- |
| #857 | [#861](https://github.com/davidmigloz/ai_clients_dart/pull/861) at 8f155917 | [Source pins and commands](README.md). All three archives match and the entire contract is unchanged. |
| #858 | [#863](https://github.com/davidmigloz/ai_clients_dart/pull/863) at be0e1b43 | resources/fallback_credit_test.dart covers credit redemption, streamed usage, failed sends and retries. The guide wins over implicit resumption. Fifteen initial failures on the old library. |
| #859 | [#865](https://github.com/davidmigloz/ai_clients_dart/pull/865) at 7a736d2f and #863 | [Incident checks](regressions.md) include cross-client comparison, redaction and ten failing parser cases before the fix. |
| #868 | [#869](https://github.com/davidmigloz/ai_clients_dart/pull/869) at 311f8953 | resources/mcp_connector_test.dart covers late image input, successful forks and preserved beta headers. Four cases failed before the fix. |
| #860 | Consumer checks below | Examples now stop on in-band errors. The accumulator example requires a complete message. |

Additional guide inputs used during review, SHA-256 of the Markdown versions.

- [Message threads](https://platform.claude.com/docs/en/build-with-claude/message-threads)
  49322f3fbdd563b10a0b2cf59236bd556db6842206fe9a19ef39f5f2fa2fd2a7
  requires a fixed set of betas. The helper now rejects late MCP image inputs
  that would add a beta to an existing continuation. Select the November 21
  MCP version at creation when future inputs may contain images. Manual
  callers still own the flags on their low-level requests.
- [Fallback models](https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback/reference/fallback-models)
  f5dd1554743fa0bb7634d631423182f938cd97552e33f9fae2866290885dd1b3
  confirms the Fable 5.1 to Opus 5 example.

Reconstructed 3,532 rows covering 551 operation variants and guide routes,
2,925 current schemas plus one historical schema, 51 webhooks and four
rows for shared responses, info, OpenAPI version and servers. See the [previous verification](../api-alignment-2026-12-25/verification.md)
for coverage limits. The reconciliation script checks negative controls
and analyzes 1,122 public types and one extension. Keep the existing
snapshot, mappings, history and pins. No change to release files.

## Toolkit results

The full, changed, review, supplemental schema and Python reference reports
match the frozen baseline byte for byte. All commands exited zero.

| Check | Result |
| --- | --- |
| Full main spec | 1,688 selected, 957 acknowledged skips. Zero errors or missing exports. 23 implementation warnings, 565 infos and seven consistency warnings. |
| Changed against 92ae77a8 | Empty self-control and staged selection. No changed operations or schemas. |
| Schema audit | 550 property and 313 name warnings. Use the [prior classification](../api-alignment-2026-12-25/verification.md#diagnostic-comparison) and fixture rows for inherited serializers and name collisions. |
| Python reference | 147 warnings. 143 resource names, three method groups and one type list. Compare grouped Dart resources and named aliases from the [inventory](README.md). |

These are structural checks. See #722 and #724 for adapter and schema
limitations. The unchanged snapshot missed the runtime defects. Use the
public-client fixtures even when changed scope selects nothing.

## Consumer matrix

- Dart 3.14.2 on macOS ARM64. Format, dry fixes and fatal-info analysis
  passed. All 3,274 offline VM tests passed including skill lint and examples.
  Use Dart 3.12 and stable package jobs on each PR for minimum and current SDKs.
- Chrome passed 423 focused tests including MCP and cumulative usage.
  Examples and skill instructions were checked separately. No native device
  tests or hosted requests. The offline async tools program printed a completed
  job result. Messages, streaming and fallback compiled to kernel.
- All 83 programs passed analysis and appear once in each example index.
  The README leads with Messages and has 44 Usage topics with 49 collapsible
  sections. Regenerated llms.txt includes all three shipped skills.
- Checked the public import with 15 standalone README programs and 39
  fragments wrapped with typed application inputs. Checked the current
  migration examples in 12 blocks, using the updated portions and any
  setup they require. No analyzer errors. Snippet style and unused symbols
  were outside this check. Older migration examples target older clients.
- Local document targets resolved and 55 public Claude documentation URLs
  returned HTTP 200. Dartdoc reported zero warnings and errors.
  The first dry run warned about uncommitted examples and llms.txt.
  The clean candidate passed with zero warnings. README, migration,
  examples and three consumer skills ship and specs stay excluded.

The [streaming guide](https://platform.claude.com/docs/en/build-with-claude/streaming)
shows input usage rising from 2,679 to 10,682 after web search. The example
now reads usage from the final message. The public stream regression checks
both updated totals and failure if the stop event is absent.

From the package directory, repeat the browser selection with Bash.

```bash
dart test -p chrome --reporter=failures-only --timeout 3m \
  test/unit/resources/{mcp_connector,fallback_credit,message_stream_error_regression,message_resumption,message_options,message_thread,message_tool_runner,api_version_migration,required_betas,structured_messages,managed_agents_resource,streaming_cancellation,streaming_http_error_metadata}_test.dart \
  test/unit/utils/sse_parser_test.dart test/unit/models/{fallback,metadata/fallback_credit_usage}_test.dart \
  test/unit/providers/bedrock_sessions_test.dart
```

## Release recommendation

Propose **12.0.0** from the published 11.0.0. The December 25 work already
changed stop details, incomplete stream replay, async tools, MCP results,
managed tool permissions, webhook variants and deletion interfaces.
A kernel probe against the 11.0.0 tag and this client produced identical
basic request JSON and ping events. An old consumer expecting only refusal
stop details and overriding the stop event copy method compiled on 11.0.0
and failed on both signatures here, as expected.
Review exhaustive switches and regenerate custom mocks. See the
[before and after examples](../../MIGRATION.md). Keep the 2026-10-21
default and opt into 2023-06-01 for legacy requests where supported.
For manual credit, use full history without enabled resumption, a server
fallback chain or a thread continuation. Inspect final usage. Treat errors
as terminal and verify stream completion before replay.

[#558](https://github.com/davidmigloz/ai_clients_dart/issues/558) retains
host-dependent runners, middleware and adapters pending platform and
lifecycle decisions. Hosted verification needs separate authorization,
credentials and access. Release approval remains separate.
