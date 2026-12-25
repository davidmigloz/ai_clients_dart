import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import 'search_query.dart';

/// Delete Search Documents By Filter Request.
@immutable
class DeleteSearchDocumentsByFilterRequest {
  /// Creates a [DeleteSearchDocumentsByFilterRequest].
  const DeleteSearchDocumentsByFilterRequest({required this.filter});

  /// Filter.
  final ManagedSearchFilter filter;

  /// Decodes a complete API payload.
  factory DeleteSearchDocumentsByFilterRequest.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['filter'] == null) {
      throw const FormatException(
        'DeleteSearchDocumentsByFilterRequest: missing filter',
      );
    }
    return DeleteSearchDocumentsByFilterRequest(
      filter: ManagedSearchFilter.fromJson(
        json['filter'] as Map<String, dynamic>,
      ),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'filter': filter.toJson()};
  }

  /// Creates a copy with the supplied values.
  DeleteSearchDocumentsByFilterRequest copyWith({
    ManagedSearchFilter? filter,
  }) => DeleteSearchDocumentsByFilterRequest(filter: filter ?? this.filter);

  @override
  bool operator ==(Object other) =>
      other is DeleteSearchDocumentsByFilterRequest && filter == other.filter;

  @override
  int get hashCode => Object.hashAll([filter]);

  @override
  String toString() =>
      'DeleteSearchDocumentsByFilterRequest('
      'filter: ${filter.runtimeType})';
}

/// Delete Search Documents By Filter Response.
@immutable
class DeleteSearchDocumentsByFilterResponse {
  /// Creates a [DeleteSearchDocumentsByFilterResponse].
  const DeleteSearchDocumentsByFilterResponse({
    required this.deletedDocumentIds,
    required this.hasMore,
    required this.matched,
  });

  /// Ids of the documents deleted by this request, at most 1000, sorted.
  final List<String> deletedDocumentIds;

  /// Whether documents matching the filter remain past those this request
  /// deleted.
  final bool hasMore;

  /// Number of documents matching the filter when the request ran, including
  /// those past the limit of documents deleted per request.
  final int matched;

  /// Decodes a complete API payload.
  factory DeleteSearchDocumentsByFilterResponse.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['deleted_document_ids'] == null) {
      throw const FormatException(
        'DeleteSearchDocumentsByFilterResponse: missing deleted_document_ids',
      );
    }
    if (json['has_more'] == null) {
      throw const FormatException(
        'DeleteSearchDocumentsByFilterResponse: missing has_more',
      );
    }
    if (json['matched'] == null) {
      throw const FormatException(
        'DeleteSearchDocumentsByFilterResponse: missing matched',
      );
    }
    return DeleteSearchDocumentsByFilterResponse(
      deletedDocumentIds: (json['deleted_document_ids'] as List).cast<String>(),
      hasMore: json['has_more'] as bool,
      matched: json['matched'] as int,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'deleted_document_ids': deletedDocumentIds,
      'has_more': hasMore,
      'matched': matched,
    };
  }

  /// Creates a copy with the supplied values.
  DeleteSearchDocumentsByFilterResponse copyWith({
    List<String>? deletedDocumentIds,
    bool? hasMore,
    int? matched,
  }) => DeleteSearchDocumentsByFilterResponse(
    deletedDocumentIds: deletedDocumentIds ?? this.deletedDocumentIds,
    hasMore: hasMore ?? this.hasMore,
    matched: matched ?? this.matched,
  );

  @override
  bool operator ==(Object other) =>
      other is DeleteSearchDocumentsByFilterResponse &&
      valuesDeepEqual(deletedDocumentIds, other.deletedDocumentIds) &&
      hasMore == other.hasMore &&
      matched == other.matched;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(deletedDocumentIds), hasMore, matched]);

  @override
  String toString() =>
      'DeleteSearchDocumentsByFilterResponse('
      'deletedDocumentIds: ${deletedDocumentIds.length}, '
      'hasMore: $hasMore, '
      'matched: $matched)';
}

/// Update Search Document Response.
@immutable
class UpdateSearchDocumentResponse {
  /// Creates a [UpdateSearchDocumentResponse].
  const UpdateSearchDocumentResponse({
    required this.chunkCount,
    required this.documentId,
  });

  /// Chunk count.
  final int chunkCount;

  /// Document id.
  final String documentId;

  /// Decodes a complete API payload.
  factory UpdateSearchDocumentResponse.fromJson(Map<String, dynamic> json) {
    if (json['chunk_count'] == null) {
      throw const FormatException(
        'UpdateSearchDocumentResponse: missing chunk_count',
      );
    }
    if (json['document_id'] == null) {
      throw const FormatException(
        'UpdateSearchDocumentResponse: missing document_id',
      );
    }
    return UpdateSearchDocumentResponse(
      chunkCount: json['chunk_count'] as int,
      documentId: json['document_id'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'chunk_count': chunkCount, 'document_id': documentId};
  }

  /// Creates a copy with the supplied values.
  UpdateSearchDocumentResponse copyWith({
    int? chunkCount,
    String? documentId,
  }) => UpdateSearchDocumentResponse(
    chunkCount: chunkCount ?? this.chunkCount,
    documentId: documentId ?? this.documentId,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateSearchDocumentResponse &&
      chunkCount == other.chunkCount &&
      documentId == other.documentId;

  @override
  int get hashCode => Object.hashAll([chunkCount, documentId]);

  @override
  String toString() =>
      'UpdateSearchDocumentResponse('
      'chunkCount: $chunkCount, '
      'documentId: $documentId)';
}
