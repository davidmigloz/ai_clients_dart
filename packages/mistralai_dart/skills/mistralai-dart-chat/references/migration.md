# Migrate only the requested Chat code

Confirm the source and target revisions from the lockfile and resolved
package. Check the matching `MIGRATION.md` and `CHANGELOG.md`, including
whether sections are unreleased. Separate these decisions:

1. Upgrade the Dart package only if requested. Check SDK constraints,
   exports, constructors and serialized fixtures.
2. Change a model only with approval. Recheck capability, retirement,
   latency, cost and data policy for that deployment.
3. Moving Chat to Responses changes message, tool and event contracts.
   Keep the existing route for an ordinary streaming fix.

## Update a v8 text preview for v9

The [typed delta change](https://github.com/davidmigloz/ai_clients_dart/commit/78c1c7b1ad8448f752d02a98850a46ae9e5f933d)
changed `DeltaContent.content` from `String?` to `MessageContent?`.
Inside the existing per-choice loop, keep the same checks for tools,
choice index and terminal status.

```diff
 final delta = choice.delta;
-final String? piece = delta.content;
+final String? piece = delta.content?.text;
 if (piece != null) append(piece);
```

The getter skips non-text parts and can return null. Inspect
`MessagePartsContent.parts` separately for replay. Do not stringify the
union or display thinking. Update `ChatChoice.messages` consumers too.
Construct text fixtures with `DeltaContent(content: MessageContent.text('Hi'))`.

Search wrappers, persisted messages, test doubles and stream collectors.
Compare mock request paths, prompts, model options, tool IDs and history
before and after. Test strings, mixed parts, null, usage frames, split
tool arguments, cancellation, failure and early EOF. Run analysis and
affected offline unit tests. Preserve consent and retention rules.
