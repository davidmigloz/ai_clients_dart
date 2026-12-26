# Migrate only the requested Messages code

First identify the requested change, source, target and affected projects.
Explain incompatibilities, cost or latency changes and behavior that cannot
be preserved before editing. Resolve ambiguous intent with the user.
Keep prompts, routing, provider, data policy and unrelated settings intact.

## Separate three independent choices

1. **Dart package.** Inspect `pubspec.yaml`, the lockfile, overrides and
   the actual source from `.dart_tool/package_config.json`. For path and Git
   dependencies check the revision too. Read the matching `MIGRATION.md`
   section and changelog for every crossed version. A section marked next
   major may describe unpublished code. Verify symbols in the public library
   and refresh installed skills with `dart run skills@ get` after upgrading.
2. **Claude API version.** Compare `AnthropicConfig.apiVersion`, header
   overrides and observed mock requests with
   [API versions](https://platform.claude.com/docs/en/api/versioning).
   This client defaults to `2026-10-21`. It rejects sampling fields locally
   under that version. `legacyApiVersion` selects `2023-06-01`. A legacy
   header cannot restore features removed by a model.
3. **Model.** Check [model IDs and availability](https://platform.claude.com/docs/en/models/overview),
   [deprecations](https://platform.claude.com/docs/en/about-claude/model-deprecations)
   and the target model's own migration guide. Confirm access, regional
   routing and provider-specific IDs. Avoid a blanket string replacement.

Search for model strings, aliases, shared constants, config defaults,
wrappers, serialized options, stream and batch calls, tests and fixtures.
Record which paths inherit each default. A dependency upgrade can change
a default API header even if call sites stay the same.

## Example of a model-only change

For a requested Sonnet 5.5 to 5.6 move, compare the package's migration
example with the [Sonnet guide](https://platform.claude.com/docs/en/models/sonnet-5-6/migration-guide).
The following request keeps explicit high effort and the original messages.
It assumes approval to increase the token cap for adaptive thinking.

```diff
 final request = MessageCreateRequest(
-  model: 'claude-sonnet-5-5',
-  maxTokens: 1024,
-  thinking: const ThinkingConfig.betweenTools(),
+  model: 'claude-sonnet-5-6',
+  maxTokens: 2048,
   outputConfig: const OutputConfig(effort: EffortLevel.high),
   messages: history,
 );
```

Sonnet 5.6 always uses adaptive thinking. It cannot preserve a restriction
to thinking only between tools. Removing explicit effort would select
medium by default. Keep a hard output cap unless the user approves more.
Plan for a longer wait before visible text and handle `maxTokens`.

## Verify the affected paths offline

- Check fixed thinking budgets, sampling, trailing assistant prefill,
  tool versions and choice. For Sonnet 5.6 omit budgets, sampling and
  prefill. Use auto or none. Replace required forced calls with a check
  that an authorized lookup succeeded before accepting an answer.
- Review `output_config.format`, supported schema keywords and
  `schemaEnforcementFailed` handling. Recheck each beta selector against
  the feature guide and SDK-added headers. Remove obsolete flags only
  after checking response shape and compatibility.
- Check context and batch output limits. Preserve signed history with
  `toInputMessage()`, including empty thinking blocks in their original
  order. Keep the earlier prefix unchanged. Check whether old signatures
  can be replayed across the selected models before continuing sessions.
- Compare before and after mock URLs, headers, JSON and serialized history.
  Test accepted, refused, truncated, tool and schema stops, partial SSE,
  cancellations and changed limits. Run `dart analyze` and affected unit
  tests. Report any behavior that still requires provider verification.
