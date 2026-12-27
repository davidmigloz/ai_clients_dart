# Extract a title and clean up the temporary file

For an existing file pass its ID to `OcrRequest.fromFile` and leave its
lifecycle with its owner. For a new upload use `FilePurpose.ocr`. Supply
one of `bytes`, `filePath` or `contentStream`. Byte and stream uploads
require `fileName`. Validate file type, size and permission on the server.

This example borrows a server client configured with
`RetryPolicy(maxRetries: 0)` to avoid automatic duplicate submissions.
It expects an OCR 4.1 document with a title on the first page.
Use the full constructor for confidence or annotation settings.

```dart
import 'package:mistralai_dart/mistralai_dart.dart';

Future<String> readTitle(MistralClient client, String model,
    List<int> approvedPdf) async {
  final file = await client.files.upload(
    bytes: approvedPdf,
    fileName: 'sample.pdf',
    mimeType: 'application/pdf',
    purpose: FilePurpose.ocr,
  );
  if (file.id.trim().isEmpty) throw StateError('Missing temporary file ID');
  try {
    final result = await client.ocr.process(
      request: OcrRequest(
        model: model,
        document: OcrDocument.file(file.id),
        pages: const OcrPages.list([0]),
        includeBlocks: true,
        includeImageBase64: false,
        confidenceScoresGranularity: OcrConfidenceScoresGranularity.block,
      ),
    );
    final page = result.pages.single;
    final title = page.blocks?.whereType<OcrTitleBlock>().firstOrNull;
    final score = title?.confidenceScores?.blockTypeConfidenceScore;
    if (page.index != 0 || title == null || title.content.trim().isEmpty ||
        title.topLeftX < 0 || title.topLeftY < 0 ||
        title.bottomRightX <= title.topLeftX ||
        title.bottomRightY <= title.topLeftY ||
        score == null || !score.isFinite || score < 0.9 || score > 1) {
      throw StateError('Title needs review');
    }
    return title.content;
  } finally {
    final deleted = await client.files.delete(fileId: file.id);
    if (deleted.id != file.id || deleted.deleted != true) {
      throw StateError('Verify temporary file cleanup');
    }
  }
}
```

The threshold is an example policy for block classification. It says
nothing about spelling accuracy. Check coordinates against page dimensions
before drawing overlays. For document fields, supply a supported
`documentAnnotationFormat` and inspect the nullable `documentAnnotation`
string. Decode JSON only for a JSON contract and validate keys and types.

A failed delete in `finally` can mask extraction failure. In production
track both outcomes separately and reconcile orphaned temporary uploads
in a protected job ledger, including timeouts without a returned ID.
Never guess an ID, delete a shared source or expose a signed URL.
