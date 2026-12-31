import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/assistants/tool_resources.dart';
import '../models/files/files.dart';
import '../models/vector_stores/vector_stores.dart';
import '../utils/file_segment.dart';
import '../utils/private_beta_headers.dart';
import '../utils/vector_contract.dart';
import 'base_resource.dart';
import 'files_resource.dart';

String _store(String id) => '/vector_stores/${fileSegment(id)}';

Future<T> _send<T>(
  ResourceBase resource,
  String method,
  String path,
  T Function(Map<String, dynamic>) decode, {
  Map<String, dynamic>? body,
  Map<String, String>? query,
  void Function(String?)? onPollHint,
  Duration? customInterval,
  Future<void>? abortTrigger,
}) async {
  resource.ensureNotClosed?.call();
  final req =
      http.Request(
          method,
          resource.requestBuilder.buildUrl(path, queryParams: query),
        )
        ..headers.addAll(
          privateBetaHeaders(resource.requestBuilder, 'assistants=v2'),
        );
  if (onPollHint != null) {
    req.headers['X-Stainless-Poll-Helper'] = 'true';
    if (customInterval != null) {
      req.headers['X-Stainless-Custom-Poll-Interval'] = customInterval
          .inMilliseconds
          .toString();
    }
  }
  if (body != null) req.bodyBytes = utf8.encode(jsonEncode(body));
  final response = await resource.interceptorChain.execute(
    req,
    redactDiagnostics: true,
    abortTrigger: abortTrigger,
  );
  String? header(String name) => response.headers.entries
      .where((e) => e.key.toLowerCase() == name)
      .firstOrNull
      ?.value;
  onPollHint?.call(header('openai-poll-after-ms'));
  try {
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (T == VectorStoreFileBatch) {
      return VectorStoreFileBatch.fromJson(
            json,
            requestId: header('x-request-id'),
          )
          as T;
    }
    return decode(json);
  } on Object {
    throw const FormatException('Invalid vector store response');
  }
}

FilesResource _uploads(ResourceBase resource) => FilesResource(
  config: resource.config,
  httpClient: resource.httpClient,
  interceptorChain: resource.interceptorChain,
  requestBuilder: resource.requestBuilder,
  ensureNotClosed: resource.ensureNotClosed,
);

void _validatePolling(Duration? interval, Duration? maxWait) {
  if (interval != null &&
      (interval.isNegative || interval.inMilliseconds > 2147483647)) {
    throw ArgumentError.value(interval, 'pollInterval');
  }
  if (maxWait != null && maxWait.isNegative) {
    throw ArgumentError.value(maxWait, 'maxWait');
  }
}

Future<T> _poll<T>(
  ResourceBase resource,
  String path,
  T Function(Map<String, dynamic>) decode,
  VectorStoreFileStatus Function(T) status,
  Duration? interval,
  Future<void>? abortTrigger,
  Duration? maxWait,
) async {
  _validatePolling(interval, maxWait);
  final elapsed = Stopwatch()..start();
  Duration? remaining() {
    if (maxWait == null) return null;
    final left = maxWait - elapsed.elapsed;
    if (left <= Duration.zero) {
      throw TimeoutException('Vector store polling expired', maxWait);
    }
    return left;
  }

  var cancelled = false;
  void Function()? interrupt;
  void stop() {
    cancelled = true;
    interrupt?.call();
  }

  abortTrigger?.then((_) => stop(), onError: (Object _) => stop()).ignore();
  await Future<void>.value();
  while (!cancelled) {
    remaining();
    var wait = interval ?? const Duration(seconds: 5);
    final value = await _send(
      resource,
      'GET',
      path,
      decode,
      abortTrigger: abortTrigger,
      customInterval: interval,
      onPollHint: (hint) {
        if (interval != null || hint == null) return;
        final ms = int.tryParse(hint);
        if (ms != null && ms >= 0 && ms <= 2147483647) {
          wait = Duration(milliseconds: ms);
        }
      },
    );
    if (status(value) != VectorStoreFileStatus.inProgress) return value;
    if (cancelled) break;
    final left = remaining();
    if (left != null && wait > left) wait = left;
    final next = Completer<void>();
    final timer = Timer(wait, next.complete);
    interrupt = () {
      if (!next.isCompleted) next.complete();
    };
    try {
      await next.future;
    } finally {
      timer.cancel();
      interrupt = null;
    }
  }
  throw const AbortedException(
    message: 'File polling cancelled',
    stage: AbortionStage.beforeRequest,
  );
}

/// Resource for Vector Stores API operations.
///
/// Vector stores are used by the file_search tool in Responses. As in the official SDKs,
/// requests retain the assistants=v2 compatibility header.
///
/// Access this resource through [OpenAIClient.vectorStores].
///
/// ## Example
///
/// ```dart
/// // Create a vector store
/// final store = await client.vectorStores.create(
///   CreateVectorStoreRequest(name: 'My Documents'),
/// );
///
/// // Add files
/// await client.vectorStores.files.create(
///   store.id,
///   CreateVectorStoreFileRequest(fileId: 'file_abc123'),
/// );
/// ```
class VectorStoresResource extends ResourceBase {
  /// Creates a [VectorStoresResource].
  VectorStoresResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _endpoint = '/vector_stores';

  VectorStoreFilesResource? _files;

  /// Access to vector store file operations.
  VectorStoreFilesResource get files => _files ??= VectorStoreFilesResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  VectorStoreFileBatchesResource? _batches;

  /// Batch ingestion and progress.
  VectorStoreFileBatchesResource get fileBatches =>
      _batches ??= VectorStoreFileBatchesResource(
        config: config,
        httpClient: httpClient,
        interceptorChain: interceptorChain,
        requestBuilder: requestBuilder,
        ensureNotClosed: ensureNotClosed,
      );

  /// Searches the store using file filters, ranking and query rewriting.
  Future<VectorStoreSearchResultsPage> search(
    String vectorStoreId,
    VectorStoreSearchRequest request, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'POST',
    '${_store(vectorStoreId)}/search',
    VectorStoreSearchResultsPage.fromJson,
    body: request.toJson(),
    abortTrigger: abortTrigger,
  );

  /// Creates a new vector store.
  Future<VectorStore> create(CreateVectorStoreRequest request) =>
      Future.sync(() {
        return _send(
          this,
          'POST',
          _endpoint,
          VectorStore.fromJson,
          body: request.toJson(),
        );
      });

  /// Lists vector stores.
  Future<VectorStoreList> list({
    int? limit,
    String? order,
    String? after,
    String? before,
  }) => Future.sync(() {
    if (limit != null && (limit < 1 || limit > 100)) {
      throw RangeError.range(limit, 1, 100, 'limit');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw ArgumentError.value(order, 'order');
    }
    final queryParams = <String, String>{};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;

    return _send(
      this,
      'GET',
      _endpoint,
      VectorStoreList.fromJson,
      query: queryParams,
    );
  });

  /// Retrieves a vector store by ID.
  Future<VectorStore> retrieve(String vectorStoreId) => Future.sync(() {
    return _send(this, 'GET', _store(vectorStoreId), VectorStore.fromJson);
  });

  /// Modifies a vector store.
  Future<VectorStore> update(
    String vectorStoreId,
    ModifyVectorStoreRequest request,
  ) => Future.sync(() {
    return _send(
      this,
      'POST',
      _store(vectorStoreId),
      VectorStore.fromJson,
      body: request.toJson(),
    );
  });

  /// Deletes a vector store.
  Future<DeleteVectorStoreResponse> delete(String vectorStoreId) =>
      Future.sync(() {
        return _send(
          this,
          'DELETE',
          _store(vectorStoreId),
          DeleteVectorStoreResponse.fromJson,
        );
      });
}

/// Resource for Vector Store Files operations.
class VectorStoreFilesResource extends ResourceBase {
  /// Creates a [VectorStoreFilesResource].
  VectorStoreFilesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  String _endpoint(String vectorStoreId) => '${_store(vectorStoreId)}/files';

  /// Creates a vector store file.
  Future<VectorStoreFile> create(
    String vectorStoreId,
    CreateVectorStoreFileRequest request, {
    Future<void>? abortTrigger,
  }) => Future.sync(() {
    return _send(
      this,
      'POST',
      _endpoint(vectorStoreId),
      VectorStoreFile.fromJson,
      abortTrigger: abortTrigger,
      body: request.toJson(),
    );
  });

  /// Attaches a file, then polls the returned ID. [maxWait] starts after attachment.
  Future<VectorStoreFile> createAndPoll(
    String vectorStoreId,
    CreateVectorStoreFileRequest request, {
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) async {
    _validatePolling(pollInterval, maxWait);
    final file = await create(
      vectorStoreId,
      request,
      abortTrigger: abortTrigger,
    );
    return poll(
      vectorStoreId,
      file.id,
      pollInterval: pollInterval,
      maxWait: maxWait,
      abortTrigger: abortTrigger,
    );
  }

  /// Uploads bytes and attaches the resulting file. An attachment failure
  /// leaves the uploaded file available for recovery or explicit deletion.
  Future<VectorStoreFile> upload(
    String vectorStoreId, {
    required List<int> bytes,
    required String filename,
    ChunkingStrategy? chunkingStrategy,
    Future<void>? abortTrigger,
  }) async {
    _store(vectorStoreId);
    if (chunkingStrategy != null) vectorChunking(chunkingStrategy);
    final file = await _uploads(this).upload(
      bytes: bytes,
      filename: filename,
      purpose: FilePurpose.assistants,
      redactDiagnostics: true,
      abortTrigger: abortTrigger,
    );
    return create(
      vectorStoreId,
      CreateVectorStoreFileRequest(
        fileId: file.id,
        chunkingStrategy: chunkingStrategy,
      ),
      abortTrigger: abortTrigger,
    );
  }

  /// Uploads and attaches a file, then waits for a terminal status.
  /// [maxWait] limits polling only. Processing continues after a timeout.
  Future<VectorStoreFile> uploadAndPoll(
    String vectorStoreId, {
    required List<int> bytes,
    required String filename,
    ChunkingStrategy? chunkingStrategy,
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) async {
    _validatePolling(pollInterval, maxWait);
    final file = await upload(
      vectorStoreId,
      bytes: bytes,
      filename: filename,
      chunkingStrategy: chunkingStrategy,
      abortTrigger: abortTrigger,
    );
    return poll(
      vectorStoreId,
      file.id,
      pollInterval: pollInterval,
      maxWait: maxWait,
      abortTrigger: abortTrigger,
    );
  }

  /// Lists files in a vector store.
  Future<VectorStoreFileList> list(
    String vectorStoreId, {
    int? limit,
    String? order,
    String? after,
    String? before,
    String? filter,
  }) => Future.sync(() {
    if (limit != null && (limit < 1 || limit > 100)) {
      throw RangeError.range(limit, 1, 100, 'limit');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw ArgumentError.value(order, 'order');
    }
    final queryParams = <String, String>{};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;
    if (filter != null) {
      final status = VectorStoreFileStatus.fromJson(filter);
      if (status == VectorStoreFileStatus.unknown) {
        throw const FormatException('Unknown vector file filter');
      }
      queryParams['filter'] = status.toJson();
    }

    return _send(
      this,
      'GET',
      _endpoint(vectorStoreId),
      VectorStoreFileList.fromJson,
      query: queryParams,
    );
  });

  /// Retrieves a vector store file.
  Future<VectorStoreFile> retrieve(
    String vectorStoreId,
    String fileId, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'GET',
    '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}',
    VectorStoreFile.fromJson,
    abortTrigger: abortTrigger,
  );

  /// Replaces file attributes. Pass null to clear them.
  Future<VectorStoreFile> update(
    String vectorStoreId,
    String fileId, {
    required Map<String, Object>? attributes,
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'POST',
    '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}',
    VectorStoreFile.fromJson,
    body: {'attributes': vectorAttributes(attributes)},
    abortTrigger: abortTrigger,
  );

  /// Reads parsed content. The API declares no page request parameter.
  Future<VectorStoreFileContentPage> content(
    String vectorStoreId,
    String fileId, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'GET',
    '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}/content',
    VectorStoreFileContentPage.fromJson,
    abortTrigger: abortTrigger,
  );

  /// Waits for any terminal file status. Inspect the result for failures.
  /// [pollInterval] overrides server hints and the five-second fallback.
  /// A zero [maxWait] skips all reads. A pending read can finish after the
  /// deadline. Expiry raises [TimeoutException] without cancelling ingestion.
  Future<VectorStoreFile> poll(
    String vectorStoreId,
    String fileId, {
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) => _poll(
    this,
    '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}',
    VectorStoreFile.fromJson,
    (file) => file.status,
    pollInterval,
    abortTrigger,
    maxWait,
  );

  /// Deletes a vector store file.
  Future<DeleteVectorStoreFileResponse> delete(
    String vectorStoreId,
    String fileId,
  ) => Future.sync(() {
    return _send(
      this,
      'DELETE',
      '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}',
      DeleteVectorStoreFileResponse.fromJson,
    );
  });
}

/// File batch operations for a vector store.
class VectorStoreFileBatchesResource extends ResourceBase {
  /// Creates a file batch resource.
  VectorStoreFileBatchesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  String _batch(String store, String batch) =>
      '${_store(store)}/file_batches/${fileSegment(batch)}';

  /// Starts ingestion of files with shared or individual configuration.
  Future<VectorStoreFileBatch> create(
    String vectorStoreId,
    CreateVectorStoreFileBatchRequest request, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'POST',
    '${_store(vectorStoreId)}/file_batches',
    VectorStoreFileBatch.fromJson,
    body: request.toJson(),
    abortTrigger: abortTrigger,
  );

  /// Starts a batch and polls for completion. Check the returned file counts.
  Future<VectorStoreFileBatch> createAndPoll(
    String vectorStoreId,
    CreateVectorStoreFileBatchRequest request, {
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) async {
    _validatePolling(pollInterval, maxWait);
    final batch = await create(
      vectorStoreId,
      request,
      abortTrigger: abortTrigger,
    );
    return poll(
      vectorStoreId,
      batch.id,
      pollInterval: pollInterval,
      maxWait: maxWait,
      abortTrigger: abortTrigger,
    );
  }

  /// Uploads with bounded concurrency, then attaches existing IDs followed
  /// by uploaded IDs in input order. A failed upload stops scheduling work.
  /// Keep byte buffers unchanged until the future completes.
  /// Files already uploaded remain on the server. [maxWait] limits polling only.
  Future<VectorStoreFileBatch> uploadAndPoll(
    String vectorStoreId, {
    required List<({String filename, List<int> bytes})> files,
    List<String> fileIds = const [],
    int maxConcurrency = 5,
    ChunkingStrategy? chunkingStrategy,
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) async {
    _store(vectorStoreId);
    _validatePolling(pollInterval, maxWait);
    if (maxConcurrency < 1) {
      throw ArgumentError.value(maxConcurrency, 'maxConcurrency');
    }
    if (files.length + fileIds.length > 2000 ||
        files.isEmpty && fileIds.isEmpty ||
        fileIds.any((id) => id.isEmpty) ||
        files.any((f) => f.filename.isEmpty)) {
      throw const FormatException('Expected 1 to 2000 files with names or IDs');
    }
    if (chunkingStrategy != null) vectorChunking(chunkingStrategy);
    // Keep references to caller-owned bytes and avoid duplicating a whole batch.
    final pending = files.toList(growable: false);
    final ids = [...fileIds, ...List.filled(pending.length, '')];
    final offset = fileIds.length;
    final resource = _uploads(this);
    var next = 0;
    var stopped = false;
    Future<void> worker() async {
      while (!stopped && next < pending.length) {
        final i = next++;
        final file = pending[i];
        try {
          final result = await resource.upload(
            bytes: file.bytes,
            filename: file.filename,
            purpose: FilePurpose.assistants,
            redactDiagnostics: true,
            abortTrigger: abortTrigger,
          );
          ids[offset + i] = result.id;
        } catch (_) {
          stopped = true;
          rethrow;
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < maxConcurrency && i < pending.length; i++) worker(),
    ]);
    return createAndPoll(
      vectorStoreId,
      CreateVectorStoreFileBatchRequest(
        fileIds: ids,
        chunkingStrategy: chunkingStrategy,
      ),
      pollInterval: pollInterval,
      maxWait: maxWait,
      abortTrigger: abortTrigger,
    );
  }

  /// Retrieves the batch and its file status counts.
  Future<VectorStoreFileBatch> retrieve(
    String vectorStoreId,
    String batchId, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'GET',
    _batch(vectorStoreId, batchId),
    VectorStoreFileBatch.fromJson,
    abortTrigger: abortTrigger,
  );

  /// Requests cancellation of a running batch.
  Future<VectorStoreFileBatch> cancel(
    String vectorStoreId,
    String batchId, {
    Future<void>? abortTrigger,
  }) => _send(
    this,
    'POST',
    '${_batch(vectorStoreId, batchId)}/cancel',
    VectorStoreFileBatch.fromJson,
    abortTrigger: abortTrigger,
  );

  /// Lists batch files with optional status and cursor filters.
  Future<VectorStoreFileList> listFiles(
    String vectorStoreId,
    String batchId, {
    int? limit,
    String? order,
    String? after,
    String? before,
    VectorStoreFileStatus? filter,
    Future<void>? abortTrigger,
  }) {
    if (limit != null && (limit < 1 || limit > 100)) {
      throw RangeError.range(limit, 1, 100, 'limit');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw ArgumentError.value(order, 'order');
    }
    if (filter == VectorStoreFileStatus.unknown) {
      throw ArgumentError('Unknown vector file filter');
    }
    return _send(
      this,
      'GET',
      '${_batch(vectorStoreId, batchId)}/files',
      VectorStoreFileList.fromJson,
      query: {
        'limit': ?limit?.toString(),
        'order': ?order,
        'after': ?after,
        'before': ?before,
        'filter': ?filter?.toJson(),
      },
      abortTrigger: abortTrigger,
    );
  }

  /// Waits for any terminal batch status. Inspect counts for partial failures.
  /// [pollInterval] overrides server hints and the five-second fallback.
  /// A zero [maxWait] skips all reads. A pending read can finish after the
  /// deadline. Expiry raises [TimeoutException] without cancelling ingestion.
  Future<VectorStoreFileBatch> poll(
    String vectorStoreId,
    String batchId, {
    Duration? pollInterval,
    Duration? maxWait,
    Future<void>? abortTrigger,
  }) => _poll(
    this,
    _batch(vectorStoreId, batchId),
    VectorStoreFileBatch.fromJson,
    (batch) => batch.status,
    pollInterval,
    abortTrigger,
    maxWait,
  );
}
