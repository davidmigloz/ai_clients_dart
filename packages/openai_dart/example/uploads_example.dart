// ignore_for_file: avoid_print, unused_local_variable
/// Example demonstrating the Uploads API for large file uploads.
///
/// The Uploads API allows uploading files larger than 512 MB by splitting
/// them into parts.
///
/// Run with: dart run example/uploads_example.dart
library;

import 'dart:convert';

import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final client = OpenAIClient.fromEnvironment();

  try {
    // Create an upload
    print('=== Create Upload ===\n');

    final data = utf8.encode(
      '{"custom_id":"task-1","method":"POST","url":"/v1/responses","body":{"model":"gpt-6.2-sol","input":"Hello"}}\n',
    );

    // On native platforms use file.openRead() and await file.length()
    // to upload a large file without loading it all into memory.
    final completed = await client.uploads.uploadFileChunked(
      CreateUploadRequest(
        filename: 'batch-input.jsonl',
        purpose: FilePurpose.batch,
        bytes: data.length,
        mimeType: 'application/jsonl',
      ),
      data: Stream.value(data),
    );

    print('Status: ${completed.status}');
    if (completed.file != null) {
      print('File ID: ${completed.file!.id}');
    }
    print('');
  } on OpenAIException catch (e) {
    print('OpenAI error: ${e.message}');
    if (e is ApiException) {
      print('Status: ${e.statusCode}');
    }
  } finally {
    client.close();
    print('Done!');
  }
}
