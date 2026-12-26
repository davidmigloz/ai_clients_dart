# Migrate only the requested layer

Inventory direct imports, wrappers, model constants, configuration,
deployment targets, tests and recorded fixtures. Capture the old request,
response and failure behavior with redacted local fixtures. Change one
dimension at a time.

| Requested change | Verify before editing |
| --- | --- |
| Deprecated `google_generative_ai` to this community client | Replace `GenerativeModel` construction with a server-owned `GoogleAIClient`. Map content roles, safety settings and generation options explicitly. Keep the existing GenerateContent route. |
| Upgrade `googleai_dart` | Compare locked and target versions. Read each applicable section of the target migration guide and changelog. Inspect exports and exhaustive switches. |
| GenerateContent to Interactions | Map system instructions, parts, signatures, tool results and terminal conditions. Decide storage explicitly. IDs cannot substitute for application history. |
| Model replacement | Check [provider notices](https://ai.google.dev/gemini-api/docs/deprecations), region, route, modality, limits, schema, tools and cost. Preserve working IDs until verified. |
| Provider change | Reassess project, location, IAM, version, availability, retention and residency. Obtain explicit agreement. |

For a requested version upgrade, this checkout's migration guide describes
typed system steps. Apply this diff **only** if the resolved target exports
`SystemInputStep` and decodes that discriminator. Keep unknown variants in
exhaustive handling.

```diff
-bool isSystem(InteractionStep step) => step.type == 'system_input';
+bool isSystem(InteractionStep step) => step is SystemInputStep;
```

A heading about upgrading from 14.x does not prove a feature shipped in
14.0.0. Check the actual package. Never redirect a Firebase AI Logic app,
substitute this repository's `vertex_ai` client or copy non-Dart SDK calls.

Analyze all changed callers. With mocks compare host, path, body, auth
placement, history, tool IDs, prompt and safety policy. Test blocking,
malformed JSON, early EOF, cancellation and repeated tool events. Check
that retries cannot duplicate effects and that storage stays unchanged.
