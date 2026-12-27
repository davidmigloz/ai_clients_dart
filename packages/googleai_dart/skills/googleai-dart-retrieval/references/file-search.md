# Manage a Developer File Search store

Verify [File Search](https://ai.google.dev/gemini-api/docs/file-search)
support for the chosen generation route. These store resources are
Developer-only here. Check Vertex retrieval products separately.

## Ingest and wait

1. Resolve an authorized tenant store server-side or create one with
   `client.fileSearchStores.create`. Require its full resource name.
2. Choose one path. `client.files.upload` stages a file only. Verify
   readiness, then call `fileSearchStores.importFile(parent: store,
   request: ImportFileRequest(fileName: fileName))` with its Files name.
   Alternatively `fileSearchStores.upload` ingests directly into a store.
   Supply the correct MIME type and one supported source. Set trusted
   `customMetadata` at ingestion for later filters.
3. A successful upload is not proof of indexing. The service can return
   an operation envelope. These Dart methods decode direct responses
   with nullable `documentName` and do not expose the operation name.
   Never assume `.done` or poll a guessed ID. If missing, reconcile via
   paginated `listDocuments` and a unique ingestion marker within the
   authorized store. Fail closed on ambiguous or missing matches.
4. For a known document, poll with a deadline and attempt cap. The
   borrowed client below uses a full verified document name. A local
   timeout may leave remote work running. Reconcile before resubmitting.

```dart
import 'package:googleai_dart/googleai_dart.dart';

Future<void> waitForIndex(GoogleAIClient client, String name) async {
  for (var attempt = 0; attempt < 10; attempt++) {
    final doc = await client.fileSearchStores.getDocument(name: name)
        .timeout(const Duration(seconds: 5));
    if (doc.state == DocumentState.active) return;
    if (doc.state != DocumentState.pending) throw StateError('Check ingestion');
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  throw StateError('Index not ready');
}
```

## Query and verify evidence

Use an allowlisted filter supported by the store. Filters never replace
access control. This example returns supported claim and title pairs only.
Configure `category` with a string value when ingesting. Never interpolate
raw filter expressions supplied by an app or model.

```dart
import 'dart:convert';
import 'package:googleai_dart/googleai_dart.dart';

Future<Set<(String, String)>> sources(GoogleAIClient client, String model,
    String store, String question) async {
  final response = await client.models.generateContent(
    model: model,
    request: GenerateContentRequest(
      contents: [Content.text(question)],
      tools: [Tool(fileSearch: FileSearch(
        fileSearchStoreNames: [store],
        metadataFilter: 'category = "manual"',
      ))],
    ),
  );
  final c = response.candidates?.singleOrNull;
  if (response.promptFeedback?.blockReason != null || c == null ||
      c.safetyRatings?.any((r) => r.blocked == true) == true ||
      c.finishReason != FinishReason.stop || c.hasFunctionCalls) {
    throw StateError('No complete answer');
  }
  final metadata = c.groundingMetadata;
  final chunks = metadata?.groundingChunks ?? const <GroundingChunk>[];
  final verified = <(String, String)>{};
  final parts = c.content?.parts ?? const <Part>[];
  for (final support in metadata?.groundingSupports ?? const <GroundingSupport>[]) {
    final claim = support.segment?.text;
    final partIndex = support.segment?.partIndex ?? 0;
    if (claim == null || claim.trim().isEmpty ||
        partIndex < 0 || partIndex >= parts.length) continue;
    final part = parts[partIndex];
    if (part is! TextPart || part.thought == true) continue;
    final start = support.segment?.startIndex ?? 0;
    final end = support.segment?.endIndex;
    final bytes = utf8.encode(part.text);
    if (start < 0 || end == null || end <= start || end > bytes.length) continue;
    try {
      if (utf8.decode(bytes.sublist(start, end)) != claim) continue;
    } on FormatException {
      continue;
    }
    for (final i in support.groundingChunkIndices ?? const <int>[]) {
      if (i < 0 || i >= chunks.length) continue;
      final context = chunks[i].retrievedContext;
      final title = context?.title;
      if (context?.fileSearchStore == store && title != null && title.trim().isNotEmpty) {
        verified.add((claim, title));
      }
    }
  }
  return verified;
}
```

Offsets are UTF-8 bytes within a part. This conservative example skips
missing end offsets or inconsistent spans. An empty set means no verified citations. Never invent a URL, source or
page number. Check source text before relying on claims. Render titles
as untrusted text. For Interactions use `FileSearchTool` and inspect
returned `TextContent.annotations` for actual citations instead.

Track ownership across partial failures. Delete owned test documents with
`deleteDocument`, empty temporary stores with `delete` and staged files
with `client.files.delete` when no longer needed. Respect retention rules.
Never force-delete a shared store.
