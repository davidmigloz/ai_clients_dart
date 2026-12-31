import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/files/files.dart';
import '../utils/file_segment.dart';
import 'base_resource.dart';

/// Resource for multipart upload operations.
///
/// The Uploads API allows uploading large files in parts, which is useful
/// for files larger than 512 MB.
///
/// Access this resource through [OpenAIClient.uploads].
///
/// ## Example
///
/// ```dart
/// // Create an upload
/// final upload = await client.uploads.create(
///   CreateUploadRequest(
///     filename: 'large-file.jsonl',
///     purpose: FilePurpose.batch,
///     bytes: fileSize,
///     mimeType: 'application/jsonl',
///   ),
/// );
///
/// // Add parts
/// final partIds = <String>[];
/// for (final chunk in chunks) {
///   final part = await client.uploads.addPart(upload.id, data: chunk);
///   partIds.add(part.id);
/// }
///
/// // Complete the upload
/// final file = await client.uploads.complete(upload.id, partIds: partIds);
/// ```
class UploadsResource extends ResourceBase {
  /// Creates an [UploadsResource].
  UploadsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _endpoint = '/uploads';

  /// Splits [data] into sequential parts and completes them in input order.
  ///
  /// Pass a cold byte stream such as File.openRead() on native platforms.
  /// Supply the exact byte count in [request]. The default [partSize] is
  /// 64 MiB. Each source chunk crossing a part boundary is copied before
  /// sending. Keep source chunks small to limit peak memory. A source must
  /// finish or signal an error. Apply a timeout to the source if needed.
  ///
  /// On input or part failure, attempts to cancel the pending upload before
  /// rethrowing the original error. A failed completion can be ambiguous,
  /// so this helper never cancels or repeats a completion itself.
  Future<Upload> uploadFileChunked(
    CreateUploadRequest request, {
    required Stream<List<int>> data,
    int partSize = 64 * 1024 * 1024,
    String? md5,
  }) async {
    ensureNotClosed?.call();
    RangeError.checkValueInInterval(partSize, 1, 64 * 1024 * 1024, 'partSize');
    RangeError.checkValueInInterval(
      request.bytes,
      1,
      8 * 1024 * 1024 * 1024,
      'bytes',
    );
    if (!const {
      FilePurpose.batch,
      FilePurpose.assistants,
      FilePurpose.fineTune,
      FilePurpose.vision,
    }.contains(request.purpose)) {
      throw ArgumentError('Unsupported multipart upload purpose');
    }
    final upload = await create(request);
    if (!upload.isPending || upload.id.isEmpty) {
      throw const FormatException('Expected a pending upload with an ID');
    }
    final ids = <String>{};
    final chunks = StreamIterator(data);
    try {
      if (upload.bytes != request.bytes) {
        throw const FormatException('Upload size differs from the request');
      }
      var remaining = request.bytes;
      var buffer = Uint8List(min(partSize, remaining));
      var offset = 0;
      while (await chunks.moveNext()) {
        final source = chunks.current;
        final length = source.length;
        if (length > remaining) {
          throw const FormatException('Upload exceeds declared size');
        }
        // The producer can reuse or grow a buffer while addPart awaits HTTP.
        // Consume or own every byte before the first suspension.
        final Uint8List chunk;
        if (source is Uint8List) {
          chunk = length > buffer.length - offset
              ? Uint8List.fromList(source)
              : source;
        } else {
          chunk = Uint8List(length);
          for (var i = 0; i < length; i++) {
            final value = source[i];
            if (value < 0 || value > 255) {
              throw const FormatException('Upload data must contain bytes');
            }
            chunk[i] = value;
          }
        }
        var start = 0;
        while (start < length) {
          final count = min(buffer.length - offset, length - start);
          buffer.setRange(offset, offset + count, chunk, start);
          start += count;
          offset += count;
          remaining -= count;
          if (offset == buffer.length) {
            final part = await addPart(upload.id, data: buffer);
            if (part.uploadId != upload.id ||
                part.id.isEmpty ||
                !ids.add(part.id)) {
              throw const FormatException('Invalid upload part identity');
            }
            offset = 0;
            buffer = Uint8List(min(partSize, remaining));
          }
        }
      }
      if (remaining != 0) {
        throw const FormatException('Upload ended before declared size');
      }
    } catch (_) {
      // A failing or stalled source cleanup must not mask a part failure
      // or prevent cancellation of the remote upload.
      Future<void>.sync(chunks.cancel).ignore();
      try {
        await cancel(upload.id);
      } catch (_) {
        // Cleanup is best effort. Preserve the initiating failure.
      }
      rethrow;
    }
    final result = await complete(upload.id, partIds: ids.toList(), md5: md5);
    if (result.id != upload.id || !result.isCompleted) {
      throw const FormatException('Expected the completed upload');
    }
    return result;
  }

  /// Creates a new upload for a large file.
  ///
  /// After creating an upload, add parts using [addPart], then
  /// finalize with [complete].
  ///
  /// ## Parameters
  ///
  /// - [request] - The upload creation request.
  ///
  /// ## Returns
  ///
  /// An [Upload] object with the upload ID and status.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final upload = await client.uploads.create(
  ///   CreateUploadRequest(
  ///     filename: 'large-batch-input.jsonl',
  ///     purpose: FilePurpose.batch,
  ///     bytes: 1024 * 1024 * 100, // 100 MB
  ///     mimeType: 'application/jsonl',
  ///   ),
  /// );
  ///
  /// print('Upload ID: ${upload.id}');
  /// ```
  Future<Upload> create(CreateUploadRequest request) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_endpoint);
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return Upload.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Adds a part to an upload.
  ///
  /// Parts can be added in any order, up to 64 MB each and 8 GB total.
  ///
  /// ## Parameters
  ///
  /// - [uploadId] - The ID of the upload.
  /// - [data] - The part data as bytes.
  ///
  /// ## Returns
  ///
  /// An [UploadPart] with the part information.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final part = await client.uploads.addPart(
  ///   upload.id,
  ///   data: chunkBytes,
  /// );
  ///
  /// print('Added part: ${part.id}');
  /// ```
  Future<UploadPart> addPart(String uploadId, {required List<int> data}) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(uploadId)}/parts',
    );
    final request = http.MultipartRequest('POST', url);

    request.files.add(
      http.MultipartFile.fromBytes('data', data, filename: 'part'),
    );
    request.headers.addAll(requestBuilder.buildMultipartHeaders());

    final response = await interceptorChain.execute(request);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return UploadPart.fromJson(json);
  }

  /// Completes an upload and creates a file.
  ///
  /// The parts are assembled in the order specified by [partIds].
  ///
  /// ## Parameters
  ///
  /// - [uploadId] - The ID of the upload to complete.
  /// - [partIds] - The ordered list of part IDs.
  /// - [md5] - Optional MD5 checksum for verification.
  ///
  /// ## Returns
  ///
  /// An [Upload] with status "completed" and a file reference.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final completed = await client.uploads.complete(
  ///   upload.id,
  ///   partIds: ['part-abc', 'part-def', 'part-ghi'],
  /// );
  ///
  /// print('File ID: ${completed.file?.id}');
  /// ```
  Future<Upload> complete(
    String uploadId, {
    required List<String> partIds,
    String? md5,
  }) async {
    ensureNotClosed?.call();
    final request = CompleteUploadRequest(partIds: partIds, md5: md5);
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(uploadId)}/complete',
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return Upload.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Cancels an upload.
  ///
  /// No parts can be added after cancellation, and any uploaded
  /// parts will be deleted.
  ///
  /// ## Parameters
  ///
  /// - [uploadId] - The ID of the upload to cancel.
  ///
  /// ## Returns
  ///
  /// An [Upload] with status "cancelled".
  ///
  /// ## Example
  ///
  /// ```dart
  /// final cancelled = await client.uploads.cancel(upload.id);
  /// print('Status: ${cancelled.status}');
  /// ```
  Future<Upload> cancel(String uploadId) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(uploadId)}/cancel',
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(<String, dynamic>{});
    final response = await interceptorChain.execute(httpRequest);
    return Upload.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }
}
