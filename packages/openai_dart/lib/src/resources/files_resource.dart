import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/files/files.dart';
import '../utils/file_segment.dart';
import '../utils/private_agent_inspection_http.dart';
import '../utils/private_audio_http.dart';
import 'base_resource.dart';

/// Resource for file operations.
///
/// Files can supply documents to Responses and input to the Batch API.
///
/// Access this resource through [OpenAIClient.files].
///
/// ## Example
///
/// ```dart
/// // Upload a file
/// final file = await client.files.upload(
///   bytes: fileBytes,
///   filename: 'records.jsonl',
///   purpose: FilePurpose.userData,
/// );
///
/// // List files
/// final files = await client.files.list();
/// ```
class FilesResource extends ResourceBase {
  /// Creates a [FilesResource].
  FilesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _endpoint = '/files';

  /// Lists all files that belong to the user's organization.
  ///
  /// ## Parameters
  ///
  /// - [purpose] - Only return files with the given purpose.
  /// - [limit] - Maximum number of files to return (1-10000, default 10000).
  /// - [order] - Sort order (asc or desc, default desc).
  /// - [after] - Cursor for pagination.
  ///
  /// ## Returns
  ///
  /// A [FileList] containing the files.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final files = await client.files.list(
  ///   purpose: FilePurpose.userData,
  /// );
  ///
  /// for (final file in files.data) {
  ///   print('${file.filename}: ${file.bytes} bytes');
  /// }
  /// ```
  Future<FileList> list({
    FilePurpose? purpose,
    int? limit,
    String? order,
    String? after,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (purpose != null) queryParams['purpose'] = purpose.toJson();
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;

    final url = requestBuilder.buildUrl(
      _endpoint,
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return FileList.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Uploads a file to OpenAI.
  ///
  /// ## Parameters
  ///
  /// - [bytes] - The file content as bytes.
  /// - [filename] - The filename with extension.
  /// - [purpose] - The intended purpose of the file.
  ///
  /// ## Returns
  ///
  /// A [FileObject] representing the uploaded file.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final file = await client.files.upload(
  ///   bytes: File('records.jsonl').readAsBytesSync(),
  ///   filename: 'records.jsonl',
  ///   purpose: FilePurpose.userData,
  /// );
  ///
  /// print('Uploaded: ${file.id}');
  /// ```
  /// [abortTrigger] uses the supplied transport's cancellation support.
  /// [redactDiagnostics] keeps package logs and error strings private while
  /// retaining explicit response/cause fields; it sends no marker header.
  Future<FileObject> upload({
    required List<int> bytes,
    required String filename,
    required FilePurpose purpose,
    FileExpirationAfter? expiresAfter,
    Map<String, String>? additionalHeaders,
    Future<void>? abortTrigger,
    bool redactDiagnostics = false,
  }) async {
    ensureNotClosed?.call();
    final url = privateAgentInspectionExternal(
      null,
      () => requestBuilder.buildUrl(_endpoint),
      redactDiagnostics: redactDiagnostics,
    );
    final request = http.MultipartRequest('POST', url);

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    request.fields['purpose'] = purpose.toUploadPurpose();
    if (expiresAfter != null) {
      request.fields['expires_after[anchor]'] = 'created_at';
      request.fields['expires_after[seconds]'] = expiresAfter.seconds
          .toString();
    }
    request.headers.addAll(
      privateAgentInspectionExternal(
        request,
        () => requestBuilder.buildMultipartHeaders(
          additionalHeaders: additionalHeaders,
        ),
        redactDiagnostics: redactDiagnostics,
      ),
    );

    final response = await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
      redactDiagnostics: redactDiagnostics,
    );
    if (redactDiagnostics) {
      return parsePrivateAudioResponse(
        response,
        FileObject.fromJson,
        'private file upload',
      );
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return FileObject.fromJson(json);
  }

  /// Retrieves information about a specific file.
  ///
  /// ## Parameters
  ///
  /// - [fileId] - The ID of the file to retrieve.
  ///
  /// ## Returns
  ///
  /// A [FileObject] with the file information.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final file = await client.files.retrieve('file-abc123');
  /// print('Status: ${file.status}');
  /// ```
  Future<FileObject> retrieve(String fileId) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('$_endpoint/${fileSegment(fileId)}');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return FileObject.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Deletes a file.
  ///
  /// ## Parameters
  ///
  /// - [fileId] - The ID of the file to delete.
  ///
  /// ## Returns
  ///
  /// A [DeleteFileResponse] confirming the deletion.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final result = await client.files.delete('file-abc123');
  /// print('Deleted: ${result.deleted}');
  /// ```
  Future<DeleteFileResponse> delete(String fileId) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('$_endpoint/${fileSegment(fileId)}');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return DeleteFileResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Retrieves the content of a file.
  ///
  /// ## Parameters
  ///
  /// - [fileId] - The ID of the file to download.
  ///
  /// ## Returns
  ///
  /// The file content as a string.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final content = await client.files.retrieveContent('file-abc123');
  /// print(content);
  /// ```
  Future<String> retrieveContent(String fileId) async {
    final response = await _download(fileId);
    final type = response.headers['content-type'] ?? '';
    if (RegExp(r'(?:^|;)\s*charset\s*=', caseSensitive: false).hasMatch(type)) {
      return response.body;
    }
    // The binary endpoint often has no charset. Prefer valid UTF-8 while
    // retaining the previous single-byte fallback for legacy files.
    try {
      return utf8.decode(response.bodyBytes);
    } on FormatException {
      return response.body;
    }
  }

  /// Returns the original file bytes, including non-text formats.
  Future<Uint8List> content(
    String fileId, {
    Future<void>? abortTrigger,
    Map<String, String>? additionalHeaders,
  }) async => (await _download(
    fileId,
    abortTrigger: abortTrigger,
    additionalHeaders: additionalHeaders,
  )).bodyBytes;

  Future<http.Response> _download(
    String fileId, {
    Future<void>? abortTrigger,
    Map<String, String>? additionalHeaders,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(fileId)}/content',
    );
    final request = http.Request('GET', url)..followRedirects = false;
    await checkPrivateAudioAbort(abortTrigger, 'File download');
    final headers = privateAgentInspectionExternal(
      request,
      () => requestBuilder.buildMultipartHeaders(
        additionalHeaders: additionalHeaders,
      ),
      redactDiagnostics: true,
    );
    request.headers
      ..addAll(headers)
      ..remove('content-type')
      ..['Accept'] = 'application/binary';
    final response = await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    if (response.statusCode != 200) {
      throw const FormatException('Unexpected file content status');
    }
    return response;
  }

  /// Polls until processed, deleted or failed. Returns the terminal record.
  /// The monotonic deadline covers polling delays and in-flight reads.
  Future<FileObject> waitForProcessing(
    String fileId, {
    Duration pollInterval = const Duration(seconds: 5),
    Duration maxWait = const Duration(minutes: 30),
  }) async {
    if (pollInterval <= Duration.zero || maxWait <= Duration.zero) {
      throw const FormatException('Polling durations must be positive');
    }
    final clock = Stopwatch()..start();
    Never expired() => throw RequestTimeoutException(
      message: 'File processing timed out',
      timeout: maxWait,
    );
    while (true) {
      ensureNotClosed?.call();
      final remaining = maxWait - clock.elapsed;
      if (remaining <= Duration.zero) expired();
      final stop = Completer<void>();
      final request = http.Request(
        'GET',
        requestBuilder.buildUrl('$_endpoint/${fileSegment(fileId)}'),
      )..headers.addAll(requestBuilder.buildHeaders());
      final response = await interceptorChain
          .execute(request, abortTrigger: stop.future, redactDiagnostics: true)
          .timeout(
            remaining,
            onTimeout: () {
              stop.complete();
              expired();
            },
          );
      final file = parsePrivateAudioResponse(
        response,
        FileObject.fromJson,
        'File processing',
      );
      if (clock.elapsed >= maxWait) expired();
      if (file.status == FileStatus.processed ||
          file.status == FileStatus.error ||
          file.status == FileStatus.deleted) {
        return file;
      }
      final left = maxWait - clock.elapsed;
      await Future<void>.delayed(left < pollInterval ? left : pollInterval);
    }
  }
}
