import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/rag/summary_field_response.dart';
import '../models/rag/summary_language.dart';
import '../models/rag/summary_stream_event.dart';
import '../models/rag/update_summary_request.dart';
import '../models/search/document_updates.dart';
import '../models/search/managed_index.dart';
import '../models/search/managed_search_query_error.dart';
import '../models/search/search_documents.dart';
import '../models/search/search_query.dart';
import '../utils/streaming_parser.dart';
import 'base_resource.dart';
import 'streaming_resource.dart';

/// The search service reported one or more query validation issues.
final class ManagedSearchQueryException extends ApiException {
  ManagedSearchQueryException._(
    ApiException error,
    List<ManagedSearchQueryError> errors,
  ) : errors = List.unmodifiable(errors),
      super(
        statusCode: error.statusCode,
        message: error.message,
        details: error.details,
        requestMetadata: error.requestMetadata,
        responseMetadata: error.responseMetadata,
        stackTrace: error.stackTrace,
        cause: error.cause,
      );

  /// Validation issues in server order.
  final List<ManagedSearchQueryError> errors;
}

/// Managed Search indexes and their documents (Mistral-hosted Public Preview).
///
/// Use a workspace API key with permissions for the index. Creation, update,
/// and deletion start asynchronous changes. Read the returned status or call
/// [get] to check whether an index is ready.
class ManagedSearchIndexesResource extends ResourceBase with StreamingResource {
  /// Creates the managed Search resource.
  ManagedSearchIndexesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _collection = '/v1/context/search-indexes';

  String _index(String name) => '$_collection/${Uri.encodeComponent(name)}';

  String _summary(String name, SummaryLanguage language) =>
      '${_index(name)}/summary_field/${language.toJson()}';

  /// Lists indexes using cursor pagination.
  Future<ManagedSearchIndexPage> list({
    int? pageSize,
    String? pageToken,
    String? name,
    ManagedSearchIndexStatus? status,
    String? creatorId,
  }) => _json(
    'GET',
    _collection,
    ManagedSearchIndexPage.fromJson,
    query: {
      'page_size': ?pageSize?.toString(),
      'page_token': ?pageToken,
      'name': ?name,
      'status': ?status?.toJson(),
      'creator_id': ?creatorId,
    },
  );

  /// Starts provisioning a new index.
  Future<ManagedSearchIndex> create({
    required CreateManagedIndexRequest request,
  }) => _json(
    'POST',
    _collection,
    ManagedSearchIndex.fromJson,
    body: request.toJson(),
  );

  /// Gets the current configuration and provisioning status of an index.
  Future<ManagedSearchIndex> get({required String indexName}) =>
      _json('GET', _index(indexName), ManagedSearchIndex.fromJson);

  /// Updates the schema of an index.
  Future<ManagedSearchIndex> update({
    required String indexName,
    required UpdateManagedIndexRequest request,
  }) => _json(
    'PUT',
    _index(indexName),
    ManagedSearchIndex.fromJson,
    body: request.toJson(),
  );

  /// Starts deletion of an index.
  Future<DeleteManagedIndexResponse> delete({required String indexName}) =>
      _json('DELETE', _index(indexName), DeleteManagedIndexResponse.fromJson);

  /// Ingests documents and returns accepted and rejected results.
  Future<IngestSearchDocumentsResponse> ingestDocuments({
    required String indexName,
    required IngestSearchDocumentsRequest request,
  }) => _json(
    'POST',
    '${_index(indexName)}/documents',
    IngestSearchDocumentsResponse.fromJson,
    body: request.toJson(),
  );

  /// Removes the supplied document IDs.
  Future<DeleteSearchDocumentsResponse> deleteDocuments({
    required String indexName,
    required DeleteSearchDocumentsRequest request,
  }) => _json(
    'DELETE',
    '${_index(indexName)}/documents',
    DeleteSearchDocumentsResponse.fromJson,
    body: request.toJson(),
  );

  /// Sets declared document fields on all chunks without touching embeddings.
  Future<UpdateSearchDocumentResponse> updateDocument({
    required String indexName,
    required String documentId,
    required Map<String, dynamic> fields,
  }) async {
    if (fields.isEmpty) {
      throw ArgumentError('Supply at least one document field.');
    }
    try {
      return await _json(
        'PATCH',
        '${_index(indexName)}/documents/${Uri.encodeComponent(documentId)}',
        UpdateSearchDocumentResponse.fromJson,
        body: fields,
      );
    } on ApiException catch (error, stack) {
      if (error.statusCode != 404 || error.details.isNotEmpty) rethrow;
      // A missing index has a detail message. A missing document carries
      // its ID in a top-level object retained by the interceptor.
      Object? body;
      try {
        body = jsonDecode(error.message);
      } on FormatException {
        body = null;
      }
      if (body case {
        'type': 'document_not_found',
        'document_id': final String id,
      }) {
        Error.throwWithStackTrace(
          ManagedSearchQueryException._(error, [
            SearchDocumentNotFound(documentId: id),
          ]),
          stack,
        );
      }
      rethrow;
    }
  }

  /// Deletes up to 1000 matching documents. Repeat while `hasMore` is true.
  Future<DeleteSearchDocumentsByFilterResponse> deleteDocumentsByFilter({
    required String indexName,
    required DeleteSearchDocumentsByFilterRequest request,
  }) => _json(
    'POST',
    '${_index(indexName)}/documents/delete',
    DeleteSearchDocumentsByFilterResponse.fromJson,
    queryErrors: true,
    body: request.toJson(),
  );

  /// Runs a keyword, vector, or hybrid search.
  ///
  /// Throws [ManagedSearchQueryException] when the server returns a validation
  /// array. Each entry identifies a problem with the query or its index fields.
  Future<ManagedSearchResults> search({
    required String indexName,
    required ManagedSearchRequest request,
  }) {
    return _json(
      'POST',
      '${_index(indexName)}/search',
      ManagedSearchResults.fromJson,
      queryErrors: true,
      body: request.toJson(),
    );
  }

  /// Finds chunks before or after a selected range.
  Future<SearchNavigationResponse> navigate({
    required String indexName,
    required SearchNavigateRequest request,
  }) => _json(
    'POST',
    '${_index(indexName)}/navigate',
    SearchNavigationResponse.fromJson,
    body: request.toJson(),
  );

  /// Reads chunks within a selected range.
  Future<SearchNavigationResponse> read({
    required String indexName,
    required SearchReadRequest request,
  }) => _json(
    'POST',
    '${_index(indexName)}/read',
    SearchNavigationResponse.fromJson,
    body: request.toJson(),
  );

  /// Finds chunks containing a term or phrase.
  Future<SearchNavigationResponse> grep({
    required String indexName,
    required SearchGrepRequest request,
  }) => _json(
    'POST',
    '${_index(indexName)}/grep',
    SearchNavigationResponse.fromJson,
    body: request.toJson(),
  );

  /// Retrieves a chunk by ID.
  Future<SearchNavigationResponse> getChunk({
    required String indexName,
    required String chunkId,
  }) => _json(
    'GET',
    '${_index(indexName)}/chunks/${Uri.encodeComponent(chunkId)}',
    SearchNavigationResponse.fromJson,
  );

  /// Gets the index summary in the requested language.
  Future<SummaryFieldResponse> getSummary({
    required String indexName,
    required SummaryLanguage language,
  }) => _json(
    'GET',
    _summary(indexName, language),
    SummaryFieldResponse.fromJson,
  );

  /// Sets the index summary in the requested language.
  Future<void> setSummary({
    required String indexName,
    required SummaryLanguage language,
    required UpdateSummaryRequest request,
  }) async {
    await _send('PUT', _summary(indexName, language), body: request.toJson());
  }

  /// Generates a summary and streams its metadata, chunks, and errors.
  ///
  /// The server sends newline-delimited JSON. [abortTrigger] cancels this
  /// request without closing the shared client.
  Stream<SummaryStreamEvent> generateSummary({
    required String indexName,
    required SummaryLanguage language,
    bool? force,
    Future<void>? abortTrigger,
  }) {
    ensureNotClosed?.call();
    return streamRequest(
      () =>
          http.Request(
              'POST',
              requestBuilder.buildUrl(
                _summary(indexName, language),
                queryParams: {'force': ?force?.toString()},
              ),
            )
            ..headers.addAll(
              requestBuilder.buildHeaders(
                additionalHeaders: {'Accept': 'application/x-ndjson'},
              ),
            ),
      SummaryStreamEvent.fromJson,
      parseEvents: parseNDJSON,
      checkInlineErrors: false,
      abortTrigger: abortTrigger,
    );
  }

  Future<T> _json<T>(
    String method,
    String path,
    T Function(Map<String, dynamic>) decode, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    bool queryErrors = false,
  }) async {
    try {
      final response = await _send(method, path, query: query, body: body);
      return decode(jsonDecode(response.body) as Map<String, dynamic>);
    } on ApiException catch (error, stack) {
      if (!queryErrors ||
          error.statusCode != 400 ||
          error.responseMetadata == null ||
          error.details.isNotEmpty) {
        rethrow;
      }
      final errors = _queryErrors(error.message);
      if (errors == null) rethrow;
      Error.throwWithStackTrace(
        ManagedSearchQueryException._(error, errors),
        stack,
      );
    }
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) {
    ensureNotClosed?.call();
    final request =
        http.Request(method, requestBuilder.buildUrl(path, queryParams: query))
          ..headers.addAll(
            requestBuilder.buildHeaders(
              additionalHeaders: {
                'Accept': 'application/json',
                if (body != null) 'Content-Type': 'application/json',
              },
            ),
          );
    if (body != null) request.body = jsonEncode(body);
    return interceptorChain.execute(request);
  }
}

List<ManagedSearchQueryError>? _queryErrors(String message) {
  // The shared interceptor retains top-level JSON arrays as the complete
  // error message. ResponseMetadata.bodyExcerpt can be truncated.
  try {
    final decoded = jsonDecode(message);
    if (decoded is! List<Object?>) return null;
    final errors = <ManagedSearchQueryError>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) return null;
      errors.add(ManagedSearchQueryError.fromJson(entry));
    }
    return errors;
  } on FormatException {
    return null;
  }
}
