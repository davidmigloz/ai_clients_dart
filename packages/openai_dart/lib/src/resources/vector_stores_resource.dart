import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/vector_stores/vector_contract.dart';
import '../models/vector_stores/vector_stores.dart';
import '../utils/file_segment.dart';
import 'base_resource.dart';

String _store(String id) => '/vector_stores/${fileSegment(id)}';

Future<T> _send<T>(
  ResourceBase resource,
  String method,
  String path,
  T Function(Map<String, dynamic>) decode, {
  Map<String, dynamic>? body,
  Map<String, String>? query,
  Future<void>? abortTrigger,
}) async {
  resource.ensureNotClosed?.call();
  final req =
      http.Request(
          method,
          resource.requestBuilder.buildUrl(path, queryParams: query),
        )
        ..headers.addAll(
          resource.requestBuilder.buildBetaHeaders(
            betaFeature: 'assistants=v2',
          ),
        );
  if (body != null) req.body = jsonEncode(body);
  final response = await resource.interceptorChain.execute(
    req,
    abortTrigger: abortTrigger,
  );
  return decode(
    jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
  );
}

Future<T> _poll<T>(
  Future<T> Function() get,
  VectorStoreFileStatus Function(T) status,
  Duration interval,
  Future<void>? abortTrigger,
) async {
  if (interval.isNegative) throw ArgumentError.value(interval, 'pollInterval');
  var cancelled = false;
  void Function()? interrupt;
  void stop() {
    cancelled = true;
    interrupt?.call();
  }

  abortTrigger?.then((_) => stop(), onError: (Object _) => stop()).ignore();
  await Future<void>.value();
  while (!cancelled) {
    final value = await get();
    if (status(value) != VectorStoreFileStatus.inProgress) return value;
    if (cancelled) break;
    final next = Completer<void>();
    final timer = Timer(interval, next.complete);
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
  static const _betaFeature = 'assistants=v2';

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
  Future<VectorStore> create(CreateVectorStoreRequest request) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_endpoint);
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return VectorStore.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Lists vector stores.
  Future<VectorStoreList> list({
    int? limit,
    String? order,
    String? after,
    String? before,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;

    final url = requestBuilder.buildUrl(
      _endpoint,
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return VectorStoreList.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Retrieves a vector store by ID.
  Future<VectorStore> retrieve(String vectorStoreId) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_store(vectorStoreId));
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return VectorStore.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Modifies a vector store.
  Future<VectorStore> update(
    String vectorStoreId,
    ModifyVectorStoreRequest request,
  ) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_store(vectorStoreId));
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return VectorStore.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Deletes a vector store.
  Future<DeleteVectorStoreResponse> delete(String vectorStoreId) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_store(vectorStoreId));
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return DeleteVectorStoreResponse.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }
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

  static const _betaFeature = 'assistants=v2';

  String _endpoint(String vectorStoreId) => '${_store(vectorStoreId)}/files';

  /// Creates a vector store file.
  Future<VectorStoreFile> create(
    String vectorStoreId,
    CreateVectorStoreFileRequest request,
  ) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_endpoint(vectorStoreId));
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return VectorStoreFile.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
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
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;
    if (filter != null) queryParams['filter'] = filter;

    final url = requestBuilder.buildUrl(
      _endpoint(vectorStoreId),
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return VectorStoreFileList.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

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
  Future<VectorStoreFile> poll(
    String vectorStoreId,
    String fileId, {
    Duration pollInterval = const Duration(seconds: 1),
    Future<void>? abortTrigger,
  }) => _poll(
    () => retrieve(vectorStoreId, fileId, abortTrigger: abortTrigger),
    (file) => file.status,
    pollInterval,
    abortTrigger,
  );

  /// Deletes a vector store file.
  Future<DeleteVectorStoreFileResponse> delete(
    String vectorStoreId,
    String fileId,
  ) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '${_endpoint(vectorStoreId)}/${fileSegment(fileId)}',
    );
    final headers = requestBuilder.buildBetaHeaders(betaFeature: _betaFeature);
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return DeleteVectorStoreFileResponse.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }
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
  Future<VectorStoreFileBatch> poll(
    String vectorStoreId,
    String batchId, {
    Duration pollInterval = const Duration(seconds: 1),
    Future<void>? abortTrigger,
  }) => _poll(
    () => retrieve(vectorStoreId, batchId, abortTrigger: abortTrigger),
    (batch) => batch.status,
    pollInterval,
    abortTrigger,
  );
}
