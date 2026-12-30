import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../models/libraries/entity_type.dart';
import '../../models/libraries/library.dart';
import '../../models/libraries/library_document.dart';
import '../../models/libraries/processing_status_out.dart';
import '../../models/libraries/sharing_list.dart';
import '../../models/libraries/sharing_request.dart';
import '../../models/libraries/sharing_response.dart';
import '../../models/libraries/update_document_request.dart';
import '../../models/libraries/update_library_request.dart';
import '../base_resource.dart';
import '../files/files_resource.dart';

/// Resource for managing document libraries (Beta).
///
/// Libraries provide document storage for RAG (Retrieval-Augmented Generation).
/// Documents in libraries can be accessed by agents through the document_library
/// tool for context-aware responses.
///
/// Example usage:
/// ```dart
/// // Create a new library
/// final library = await client.libraries.create(
///   name: 'My Knowledge Base',
///   description: 'Technical documentation for my product',
/// );
/// print('Library ID: ${library.id}');
///
/// // Add a document to the library
/// final document = await client.libraries.documents.upload(
///   libraryId: library.id,
///   bytes: utf8.encode('An excerpt from the documentation.'),
///   fileName: 'excerpt.txt',
/// );
/// print('Document: ${document.name}');
///
/// // List documents in the library
/// final docs = await client.libraries.documents.list(libraryId: library.id);
/// for (final doc in docs.data) {
///   print('  - ${doc.name} (${doc.status})');
/// }
/// ```
class LibrariesResource extends ResourceBase {
  /// Creates a [LibrariesResource].
  LibrariesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  }) : documents = LibraryDocumentsResource(
         config: config,
         httpClient: httpClient,
         interceptorChain: interceptorChain,
         requestBuilder: requestBuilder,
         ensureNotClosed: ensureNotClosed,
       );

  /// Sub-resource for managing documents within libraries.
  final LibraryDocumentsResource documents;

  /// Creates a new library.
  ///
  /// [name] is the name for the library.
  /// [description] is an optional description of the library contents.
  /// [chunkSize] is the document chunk size in tokens.
  /// [ownerType] allows User or Workspace ownership.
  Future<Library> create({
    required String name,
    String? description,
    int? chunkSize,
    EntityType? ownerType,
  }) async {
    final url = requestBuilder.buildUrl('/v1/libraries');
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final body = <String, dynamic>{
      'name': name,
      'description': ?description,
      'chunk_size': ?chunkSize,
      'owner_type': ?ownerType?.value,
    };

    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return Library.fromJson(responseBody);
  }

  /// Lists all libraries.
  ///
  /// [page] is the page number to retrieve (0-indexed). Deprecated: use
  /// [pageToken] instead.
  /// [pageSize] is the number of libraries per page.
  /// [pageToken] is a continuation token from a previous response's
  /// `next_page_token`. Preferred over [page].
  /// [filterOwnedByMe] filters to libraries owned by the caller (deprecated).
  Future<LibraryList> list({
    @Deprecated('Use pageToken from the previous page instead.') int? page,
    int? pageSize,
    String? pageToken,
    String? search,
    @Deprecated('Mistral plans to remove the ownership filter.')
    bool? filterOwnedByMe,
  }) async {
    final queryParams = <String, String>{
      if (page != null) 'page': page.toString(),
      if (pageSize != null) 'page_size': pageSize.toString(),
      'page_token': ?pageToken,
      'search': ?search,
      if (filterOwnedByMe != null)
        'filter_owned_by_me': filterOwnedByMe.toString(),
    };

    final url = requestBuilder.buildUrl(
      '/v1/libraries',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryList.fromJson(responseBody);
  }

  /// Retrieves a library by ID.
  ///
  /// [libraryId] is the unique identifier of the library.
  Future<Library> retrieve({required String libraryId}) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return Library.fromJson(responseBody);
  }

  /// Updates a library.
  ///
  /// [libraryId] is the unique identifier of the library.
  /// [name] is the new name for the library.
  /// [description] is the new description for the library.
  @Deprecated('Use updatePartial with UpdateLibraryRequest. PUT is deprecated.')
  Future<Library> update({
    required String libraryId,
    String? name,
    String? description,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final body = <String, dynamic>{'name': ?name, 'description': ?description};

    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return Library.fromJson(responseBody);
  }

  /// Partially updates a library.
  ///
  /// Maps to the official `PATCH /v1/libraries/{library_id}` operation
  /// (the Python SDK's `libraries.update`).
  ///
  /// [libraryId] is the unique identifier of the library.
  /// [request] contains the fields to update.
  Future<Library> updatePartial({
    required String libraryId,
    required UpdateLibraryRequest request,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final httpRequest = http.Request('PATCH', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return Library.fromJson(responseBody);
  }

  /// Deletes a library.
  ///
  /// [libraryId] is the unique identifier of the library to delete.
  Future<void> delete({required String libraryId}) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);

    await interceptorChain.execute(httpRequest);
  }

  /// Lists all sharing entries for a library.
  ///
  /// [libraryId] is the unique identifier of the library.
  Future<SharingList> listSharing({required String libraryId}) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/share',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SharingList.fromJson(responseBody);
  }

  /// Creates or updates sharing for a library.
  ///
  /// You must be the owner of the library to share it. An owner cannot
  /// change their own role. A library cannot be shared outside of the
  /// organization.
  ///
  /// [libraryId] is the unique identifier of the library.
  /// [request] contains the sharing configuration.
  Future<SharingResponse> share({
    required String libraryId,
    required SharingRequest request,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/share',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SharingResponse.fromJson(responseBody);
  }

  /// Removes sharing for a library.
  ///
  /// Returns the deleted sharing record on HTTP 200 and null on HTTP 204.
  ///
  /// Revoking any access requires permission to share the library, even
  /// when revoking your own access. Viewer or editor access alone returns
  /// HTTP 403. An owner cannot revoke their own access.
  ///
  /// [libraryId] is the unique identifier of the library.
  /// [shareWithUuid] is the UUID of the entity to remove access for.
  /// [shareWithType] is the type of entity to remove access for.
  /// [orgId] is the optional organization ID.
  Future<SharingResponse?> deleteSharing({
    required String libraryId,
    required String shareWithUuid,
    required EntityType shareWithType,
    String? orgId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/share',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final body = <String, dynamic>{
      'share_with_uuid': shareWithUuid,
      'share_with_type': shareWithType.value,
      'org_id': ?orgId,
    };

    final httpRequest = http.Request('DELETE', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);

    final response = await interceptorChain.execute(httpRequest);
    if (response.statusCode == 204) return null;
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SharingResponse.fromJson(responseBody);
  }
}

/// Resource for managing documents within a library.
class LibraryDocumentsResource extends ResourceBase {
  /// Creates a [LibraryDocumentsResource].
  LibraryDocumentsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Uploads a document directly into a library as multipart bytes.
  ///
  /// Pass the original [fileName] and optionally set [mimeType] for its file
  /// part. To update document metadata, call [updatePartial] after uploading.
  Future<LibraryDocument> upload({
    required String libraryId,
    required List<int> bytes,
    required String fileName,
    String? mimeType,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents',
    );
    final mediaType = mimeType == null ? null : MediaType.parse(mimeType);
    http.MultipartRequest buildRequest() => http.MultipartRequest('POST', url)
      ..headers.addAll(requestBuilder.buildHeaders())
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
          contentType: mediaType,
        ),
      );

    final response = await interceptorChain.execute(
      buildRequest(),
      requestFactory: buildRequest,
    );
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocument.fromJson(responseBody);
  }

  /// Copies a previously uploaded file into a library.
  ///
  /// Downloads the file and uploads its bytes as a library document. Use
  /// [upload] directly if you have the bytes. [documentName] overrides
  /// the uploaded filename.
  Future<LibraryDocument> create({
    required String libraryId,
    required String fileId,
    String? documentName,
  }) async {
    final files = FilesResource(
      config: config,
      httpClient: httpClient,
      interceptorChain: interceptorChain,
      requestBuilder: requestBuilder,
      ensureNotClosed: ensureNotClosed,
    );
    final file = await files.retrieve(fileId: fileId);
    final bytes = await files.download(fileId: fileId);
    return upload(
      libraryId: libraryId,
      bytes: bytes,
      fileName: documentName ?? file.filename,
      mimeType: file.mimetype,
    );
  }

  /// Lists documents in a library.
  ///
  /// [libraryId] is the ID of the library.
  /// [page] is the page number to retrieve (0-indexed).
  /// [pageSize] is the number of documents per page.
  Future<LibraryDocumentList> list({
    required String libraryId,
    int? page,
    int? pageSize,
    String? search,
    @Deprecated('Mistral plans to remove the document attributes filter.')
    String? filtersAttributes,
    String? sortBy,
    String? sortOrder,
  }) async {
    final queryParams = <String, String>{
      if (page != null) 'page': page.toString(),
      if (pageSize != null) 'page_size': pageSize.toString(),
      'search': ?search,
      'filters_attributes': ?filtersAttributes,
      'sort_by': ?sortBy,
      'sort_order': ?sortOrder,
    };

    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocumentList.fromJson(responseBody);
  }

  /// Retrieves a document by ID.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  Future<LibraryDocument> retrieve({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocument.fromJson(responseBody);
  }

  /// Updates a document's metadata.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  /// [documentName] is the new name for the document.
  @Deprecated(
    'Use updatePartial with UpdateDocumentRequest. PUT is deprecated.',
  )
  Future<LibraryDocument> update({
    required String libraryId,
    required String documentId,
    String? documentName,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final body = UpdateDocumentRequest(name: documentName).toJson();

    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocument.fromJson(responseBody);
  }

  /// Partially updates a document.
  ///
  /// Maps to the official
  /// `PATCH /v1/libraries/{library_id}/documents/{document_id}` operation
  /// (the Python SDK's `documents.update`).
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  /// [request] contains the fields to update.
  Future<LibraryDocument> updatePartial({
    required String libraryId,
    required String documentId,
    required UpdateDocumentRequest request,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );

    final httpRequest = http.Request('PATCH', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocument.fromJson(responseBody);
  }

  /// Deletes a document from a library.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document to delete.
  Future<void> delete({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);

    await interceptorChain.execute(httpRequest);
  }

  /// Retrieves the text content of a document.
  ///
  /// Returns the text content that was extracted from the document.
  /// For documents like PDF, DOCX, and PPTX, the text content results
  /// from processing using Mistral OCR.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  /// [pageStart] is the first page to include (0-indexed).
  /// [pageEnd] is the last page to include (0-indexed).
  Future<LibraryDocumentContent> getContent({
    required String libraryId,
    required String documentId,
    int? pageStart,
    int? pageEnd,
  }) async {
    final queryParams = <String, String>{
      if (pageStart != null) 'page_start': pageStart.toString(),
      if (pageEnd != null) 'page_end': pageEnd.toString(),
    };
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}/text_content',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return LibraryDocumentContent.fromJson(responseBody);
  }

  /// Gets the processing status of a document.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  Future<ProcessingStatusOut> getStatus({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}/status',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return ProcessingStatusOut.fromJson(responseBody);
  }

  /// Gets a signed URL for downloading the document.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  Future<String> getSignedUrl({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}/signed-url',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    return _decodeSignedUrl(response.body);
  }

  /// Gets a signed URL for the extracted text content.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  Future<String> getExtractedTextSignedUrl({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}/extracted-text-signed-url',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);
    return _decodeSignedUrl(response.body);
  }

  String _decodeSignedUrl(String body) => switch (jsonDecode(body)) {
    final String url => url,
    {'url': final String url} => url,
    _ => throw const FormatException('Expected a library document signed URL.'),
  };

  /// Reprocesses a document.
  ///
  /// Triggers re-extraction and processing of the document content.
  ///
  /// [libraryId] is the ID of the library.
  /// [documentId] is the unique identifier of the document.
  Future<void> reprocess({
    required String libraryId,
    required String documentId,
  }) async {
    final url = requestBuilder.buildUrl(
      '/v1/libraries/${Uri.encodeComponent(libraryId)}/documents/${Uri.encodeComponent(documentId)}/reprocess',
    );
    final headers = requestBuilder.buildHeaders();

    final httpRequest = http.Request('POST', url)..headers.addAll(headers);

    await interceptorChain.execute(httpRequest);
  }
}
