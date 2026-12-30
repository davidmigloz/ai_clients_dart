---
name: ollama-dart-embeddings
description: >-
  Generate and search native Ollama embeddings from Dart or Flutter with
  ollama_dart. Use for client.embeddings.create, EmbedRequest, /api/embed,
  batching documents, matching query vectors, truncation, dimensions
  and rebuilding an index when the embedding model changes.
metadata:
  install-from: package
---

# Search a small collection with Ollama embeddings

Use `client.embeddings.create` for native `/api/embed`. The nullable
`embeddings` result is a list of vectors even for a single string.
Avoid the legacy singular endpoint and OpenAI response shapes.
On newer revisions, pass `abortTrigger` to `embeddings.create` to
cancel an obsolete batch. Discard its results on `AbortedException`.

## Establish compatibility first

1. Read the resolved package version, exports and matching documentation.
   Check the intended server version and exact embedding model tag and
   digest. Use `client.models.list()` and `client.models.show(request: ...)`
   on the approved daemon. Verify support for the requested input type.
2. Confirm where the app, server, inference and index run. A local
   server can forward requests. Keep private documents, queries, vectors
   and derived indexes inside the approved boundary. Never send inputs to
   a different host to fix a missing model. Stop if locality is unknown.
3. Use a compatible query and document encoder pair. Follow the model's
   prefix and normalization instructions on both paths. Equal dimensions
   alone cannot make two embedding spaces comparable.

## Preserve order and validate every row

This example borrows a reusable client and a verified embedding tag.
It assumes a model that embeds plain text on both paths. The caller
closes the client when finished. Replace the synthetic text only after
confirming the processing boundary.

```dart
import 'dart:math' as math;
import 'package:ollama_dart/ollama_dart.dart';

Future<String> nearest(OllamaClient client, String tag) async {
  const documents = [
    'A pear tree blooms in spring.',
    'A bicycle has two wheels.',
    'An oak produces acorns.',
  ];
  const query = 'Which tree bears pears?';
  int? dimensions;

  Future<List<List<double>>> encode(EmbedInput input, int count) async {
    final result = await client.embeddings.create(
      request: EmbedRequest(model: tag, input: input, truncate: false),
    );
    final rows = result.embeddings;
    if (rows == null || rows.length != count) {
      throw StateError('Unexpected vector count');
    }
    return rows.map((row) {
      dimensions ??= row.length;
      if (row.isEmpty || row.length != dimensions ||
          row.any((x) => !x.isFinite)) {
        throw StateError('Invalid vector');
      }
      final norm = math.sqrt(row.fold<double>(0, (s, x) => s + x * x));
      if (!norm.isFinite || norm == 0) throw StateError('Invalid norm');
      return row.map((x) => x / norm).toList();
    }).toList();
  }

  final vectors = await encode(const EmbedInput.list(documents), documents.length);
  final target = (await encode(const EmbedInput.string(query), 1)).single;
  var best = double.negativeInfinity;
  var match = 0;
  for (var i = 0; i < vectors.length; i++) {
    var score = 0.0;
    for (var j = 0; j < target.length; j++) {
      score += vectors[i][j] * target[j];
    }
    if (score > best) {
      best = score;
      match = i;
    }
  }
  return documents[match];
}
```

The dot product of unit vectors gives cosine similarity. This returns
the first best match, even for a poor query. Calibrate a rejection
threshold with representative fixtures before relying on relevance.

## Keep the index reproducible

- Batch by input count and token budget. Retain the document ID at each
  position. Validate the whole batch before saving any rows. If requests
  complete out of order, use their original offsets.
- [Embed](https://docs.ollama.com/api/embed) can truncate oversized inputs.
  Set `truncate: false` to surface overlong inputs on compatible servers.
  Split deliberately with stable boundaries. Record your chunking rules.
- Use `dimensions` only if the server and model support it. Verify the
  actual width on both paths. Never pad or silently slice a mismatch.
- Persist the digest, exact tag, preprocessing, task prefixes, dimension
  and distance metric alongside the index. Re-embed documents when the
  space or document processing changes. Revalidate retrieval before
  switching indexes. A mutable tag can hide a model replacement.
- For media, `EmbedInput.multimodal` and mixed `EmbedInput.batch` arrived
  in ollama_dart 5.0.0, aligned with Ollama v0.40.14. Verify the running
  server accepts these shapes and the selected model supports each
  modality. Use base64 file contents for supported image or audio fields.
  Text embedding support alone is insufficient.
