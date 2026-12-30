import 'package:meta/meta.dart';

import '../../utils/vector_contract.dart';
import '../assistants/tool_resources.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import '../responses/tools/response_tool.dart';
import 'vector_store.dart';
import 'vector_store_file.dart';

@immutable
abstract base class _VectorValue {
  _VectorValue(Map<String, dynamic> json)
    : _json = freezeFiniteJsonObject(json, 'Vector store');
  final Map<String, dynamic> _json;

  /// Returns the immutable wire representation.
  Map<String, dynamic> toJson() => _json;
  @override
  bool operator ==(Object other) =>
      other is _VectorValue &&
      runtimeType == other.runtimeType &&
      mapsDeepEqual(_json, other._json);
  @override
  int get hashCode => mapDeepHashCode(_json);
}

void _check(bool ok, String field) {
  if (!ok) throw FormatException('Invalid vector store $field');
}

void _keys(Map<String, dynamic> json, Set<String> names) {
  _check(names.containsAll(json.keys), 'request keys');
}

void _chunk(Map<String, dynamic> j) {
  if (!j.containsKey('chunking_strategy')) return;
  final shape = requireJsonObject(j['chunking_strategy'], 'chunking_strategy');
  if (shape['type'] == 'auto') {
    _keys(shape, {'type'});
    return;
  }
  _check(shape['type'] == 'static', 'chunking type');
  _keys(shape, {'type', 'static'});
  final sizes = requireJsonObject(shape['static'], 'static');
  _keys(sizes, {'max_chunk_size_tokens', 'chunk_overlap_tokens'});
  _check(
    sizes['max_chunk_size_tokens'] is int &&
        sizes['chunk_overlap_tokens'] is int,
    'static chunk size',
  );
  vectorChunking(ChunkingStrategy.fromJson(shape));
}

void _filter(Map<String, dynamic> json) {
  final type = json['type'];
  if (type == 'and' || type == 'or') {
    _keys(json, {'type', 'filters'});
    final children = json['filters'];
    _check(children is List, 'filters');
    for (final child in children as List) {
      _filter(requireJsonObject(child, 'filter'));
    }
    return;
  }
  _keys(json, {'type', 'key', 'value'});
  _check(
    json['key'] is String &&
        const {
          'eq',
          'ne',
          'gt',
          'gte',
          'lt',
          'lte',
          'in',
          'nin',
        }.contains(type),
    'comparison filter',
  );
  final value = json['value'];
  _check(
    value is String ||
        value is num ||
        value is bool ||
        value is List && value.every((Object? e) => e is String || e is num),
    'comparison value',
  );
}

/// A single semantic query or a list of queries with optional file filters.
final class VectorStoreSearchRequest extends _VectorValue {
  /// Searches for a string or a list of strings.
  factory VectorStoreSearchRequest({
    required Object query,
    bool? rewriteQuery,
    int? maxNumResults,
    FileSearchFilter? filters,
    String? ranker,
    double? scoreThreshold,
  }) => VectorStoreSearchRequest.fromJson({
    'query': query,
    'rewrite_query': ?rewriteQuery,
    'max_num_results': ?maxNumResults,
    'filters': ?filters?.toJson(),
    if (ranker != null || scoreThreshold != null)
      'ranking_options': {
        'ranker': ?ranker,
        'score_threshold': ?scoreThreshold,
      },
  });

  /// Reads a search body and checks nested filters and ranking options.
  VectorStoreSearchRequest.fromJson(super.json) : super() {
    final j = toJson();
    _keys(j, {
      'query',
      'rewrite_query',
      'max_num_results',
      'filters',
      'ranking_options',
    });
    final q = j['query'];
    _check(
      q is String ||
          q is List && q.isNotEmpty && q.every((Object? e) => e is String),
      'query',
    );
    final max = j['max_num_results'];
    _check(
      !j.containsKey('max_num_results') || max is int && max >= 1 && max <= 50,
      'max_num_results',
    );
    _check(
      !j.containsKey('rewrite_query') || j['rewrite_query'] is bool,
      'rewrite_query',
    );
    if (j.containsKey('filters')) {
      _filter(requireJsonObject(j['filters'], 'filters'));
    }
    if (j.containsKey('ranking_options')) {
      final opts = requireJsonObject(j['ranking_options'], 'ranking_options');
      _keys(opts, {'ranker', 'score_threshold'});
      _check(
        !opts.containsKey('ranker') ||
            const {
              'auto',
              'none',
              'default-2024-11-15',
            }.contains(opts['ranker']),
        'ranker',
      );
      final threshold = opts['score_threshold'];
      _check(
        !opts.containsKey('score_threshold') ||
            threshold is num && threshold >= 0 && threshold <= 1,
        'score_threshold',
      );
    }
  }

  /// Original query string or immutable list.
  Object get query => _json['query'] as Object;

  /// Whether to rewrite the query.
  bool? get rewriteQuery => _json['rewrite_query'] as bool?;

  /// Maximum results to return.
  int? get maxNumResults => _json['max_num_results'] as int?;

  /// File attribute constraints.
  FileSearchFilter? get filters => _json['filters'] == null
      ? null
      : FileSearchFilter.fromJson(
          requireJsonObject(_json['filters'], 'filters'),
        );

  /// Re-ranking strategy.
  String? get ranker =>
      (_json['ranking_options'] as Map?)?['ranker'] as String?;

  /// Minimum relevance.
  double? get scoreThreshold =>
      ((_json['ranking_options'] as Map?)?['score_threshold'] as num?)
          ?.toDouble();

  /// Replaces query or ranking options. Null removes an optional setting.
  VectorStoreSearchRequest copyWith({
    Object? query,
    Object? rewriteQuery = unsetCopyWithValue,
    Object? maxNumResults = unsetCopyWithValue,
    Object? filters = unsetCopyWithValue,
    Object? ranker = unsetCopyWithValue,
    Object? scoreThreshold = unsetCopyWithValue,
  }) {
    final edited = {...toJson()};
    if (query != null) edited['query'] = query;
    _editSetting(edited, 'rewrite_query', rewriteQuery);
    _editSetting(edited, 'max_num_results', maxNumResults);
    _editSetting(
      edited,
      'filters',
      filters is FileSearchFilter ? filters.toJson() : filters,
    );
    if (!identical(ranker, unsetCopyWithValue) ||
        !identical(scoreThreshold, unsetCopyWithValue)) {
      final ranking = {...?edited['ranking_options'] as Map<String, dynamic>?};
      _editSetting(ranking, 'ranker', ranker);
      _editSetting(ranking, 'score_threshold', scoreThreshold);
      _editSetting(edited, 'ranking_options', ranking.isEmpty ? null : ranking);
    }
    return VectorStoreSearchRequest.fromJson(edited);
  }
}

/// A text match returned by semantic search.
final class VectorStoreSearchText extends _VectorValue {
  /// Reads a text result.
  VectorStoreSearchText.fromJson(super.json) : super() {
    _check(_json['type'] == 'text' && _json['text'] is String, 'search text');
  }

  /// The matching text.
  String get text => _json['text'] as String;
}

/// A scored file and its matching chunks.
final class VectorStoreSearchResult extends _VectorValue {
  /// Reads a file match.
  VectorStoreSearchResult.fromJson(super.json) : super() {
    final n = _json['score'];
    _check(
      _json['file_id'] is String &&
          _json['filename'] is String &&
          n is num &&
          n >= 0 &&
          n <= 1 &&
          _json.containsKey('attributes'),
      'match',
    );
    attributes = vectorAttributes(_json['attributes']);
    content = _rows(_json['content'], VectorStoreSearchText.fromJson);
  }

  /// ID of the underlying file.
  String get fileId => _json['file_id'] as String;

  /// Original filename.
  String get filename => _json['filename'] as String;

  /// Relevance between zero and one.
  double get score => (_json['score'] as num).toDouble();

  /// File attributes.
  late final Map<String, Object>? attributes;

  /// Matching text chunks.
  late final List<VectorStoreSearchText> content;
}

List<T> _rows<T>(Object? rows, T Function(Map<String, dynamic>) decode) {
  if (rows is! List) {
    throw const FormatException('Expected a vector store list');
  }
  return List.unmodifiable(
    rows.map((Object? row) => decode(requireJsonObject(row, 'row'))),
  );
}

abstract base class _Page<T> extends _VectorValue {
  _Page(super.json, String tag, T Function(Map<String, dynamic>) decode) {
    _check(
      _json['object'] == tag &&
          _json['has_more'] is bool &&
          _json.containsKey('next_page') &&
          (_json['next_page'] == null || _json['next_page'] is String),
      'page',
    );
    data = _rows(_json['data'], decode);
  }

  /// Items on this page.
  late final List<T> data;

  /// Whether additional results exist.
  bool get hasMore => _json['has_more'] as bool;

  /// Server cursor, retained even though no continuation parameter is declared.
  String? get nextPage => _json['next_page'] as String?;
}

/// A semantic search response including the actual search terms.
final class VectorStoreSearchResultsPage
    extends _Page<VectorStoreSearchResult> {
  /// Reads the search results.
  VectorStoreSearchResultsPage.fromJson(Map<String, dynamic> json)
    : super(
        json,
        'vector_store.search_results.page',
        VectorStoreSearchResult.fromJson,
      ) {
    final queries = _json['search_query'];
    _check(
      queries is List && queries.every((Object? e) => e is String),
      'search_query',
    );
    searchQuery = List<String>.unmodifiable(queries as List);
  }

  /// Search queries after any rewrites.
  late final List<String> searchQuery;
}

/// One parsed file part. Older parts may omit text or type.
final class VectorStoreFileContent extends _VectorValue {
  /// Reads a parsed part.
  VectorStoreFileContent.fromJson(super.json) : super() {
    for (final k in ['type', 'text']) {
      _check(!_json.containsKey(k) || _json[k] is String, k);
    }
  }

  /// Part type, currently text.
  String? get type => _json['type'] as String?;

  /// Extracted text, if available.
  String? get text => _json['text'] as String?;
}

/// Parsed file content as stored for retrieval.
final class VectorStoreFileContentPage extends _Page<VectorStoreFileContent> {
  /// Reads a page of parsed content.
  VectorStoreFileContentPage.fromJson(Map<String, dynamic> json)
    : super(
        json,
        'vector_store.file_content.page',
        VectorStoreFileContent.fromJson,
      );
}

/// Add between 1 and 2,000 files in one request.
final class CreateVectorStoreFileBatchRequest extends _VectorValue {
  /// Shares attributes and chunking across a list of IDs.
  factory CreateVectorStoreFileBatchRequest({
    required List<String> fileIds,
    Map<String, Object>? attributes,
    ChunkingStrategy? chunkingStrategy,
  }) => CreateVectorStoreFileBatchRequest.fromJson({
    'file_ids': fileIds,
    'attributes': ?attributes,
    if (chunkingStrategy != null)
      'chunking_strategy': vectorChunking(chunkingStrategy),
  });

  /// Configures each file independently.
  factory CreateVectorStoreFileBatchRequest.files(
    List<CreateVectorStoreFileRequest> files,
  ) => CreateVectorStoreFileBatchRequest.fromJson({
    'files': files.map((f) => f.toJson()).toList(),
  });

  /// Checks mutually exclusive batch forms.
  CreateVectorStoreFileBatchRequest.fromJson(super.json) : super() {
    final j = toJson();
    final ids = j.containsKey('file_ids');
    _keys(j, ids ? {'file_ids', 'attributes', 'chunking_strategy'} : {'files'});
    final values = j[ids ? 'file_ids' : 'files'];
    _check(
      values is List && values.isNotEmpty && values.length <= 2000,
      'batch size',
    );
    for (final value in values as List) {
      if (ids) {
        _check(value is String && value.isNotEmpty, 'file_id');
      } else {
        final file = requireJsonObject(value, 'file');
        _keys(file, {'file_id', 'chunking_strategy', 'attributes'});
        _check(
          file['file_id'] is String && (file['file_id'] as String).isNotEmpty,
          'file_id',
        );
        vectorAttributes(file['attributes']);
        _chunk(file);
      }
    }
    _chunk(j);
    attributes = vectorAttributes(j['attributes']);
  }

  /// Shared file attributes.
  late final Map<String, Object>? attributes;

  /// File IDs in the shared configuration form.
  List<String>? get fileIds => (_json['file_ids'] as List?)?.cast<String>();

  /// Per-file configuration.
  List<CreateVectorStoreFileRequest>? get files => _json['files'] == null
      ? null
      : _rows(_json['files'], CreateVectorStoreFileRequest.fromJson);

  /// Shared chunking.
  ChunkingStrategy? get chunkingStrategy => _json['chunking_strategy'] == null
      ? null
      : ChunkingStrategy.fromJson(
          requireJsonObject(_json['chunking_strategy'], 'chunking_strategy'),
        );

  /// Replaces shared options or switches to independent per-file settings.
  /// A null shared option removes the corresponding key.
  CreateVectorStoreFileBatchRequest copyWith({
    List<String>? fileIds,
    List<CreateVectorStoreFileRequest>? files,
    Object? attributes = unsetCopyWithValue,
    Object? chunkingStrategy = unsetCopyWithValue,
  }) {
    if (files != null) {
      if (fileIds != null ||
          !identical(attributes, unsetCopyWithValue) ||
          !identical(chunkingStrategy, unsetCopyWithValue)) {
        throw ArgumentError(
          'Per-file and shared batch settings are mutually exclusive',
        );
      }
      return CreateVectorStoreFileBatchRequest.files(files);
    }
    final edited = {...toJson()};
    if (fileIds != null) {
      edited.remove('files');
      edited['file_ids'] = fileIds;
    }
    _editSetting(edited, 'attributes', attributes);
    _editSetting(
      edited,
      'chunking_strategy',
      chunkingStrategy is ChunkingStrategy
          ? vectorChunking(chunkingStrategy)
          : chunkingStrategy,
    );
    return CreateVectorStoreFileBatchRequest.fromJson(edited);
  }
}

/// Progress and terminal counts for a file ingestion batch.
final class VectorStoreFileBatch extends _VectorValue {
  /// Reads a file batch.
  VectorStoreFileBatch.fromJson(super.json, {this.requestId}) : super() {
    _check(
      const {
            'vector_store.file_batch',
            'vector_store.files_batch',
          }.contains(_json['object']) &&
          _json['id'] is String &&
          _json['vector_store_id'] is String &&
          _json['created_at'] is int,
      'file batch',
    );
    status = VectorStoreFileStatus.fromJson(
      requireJsonString(_json['status'], 'status'),
    );
    fileCounts = VectorStoreFileCounts.fromJson(
      requireJsonObject(_json['file_counts'], 'file_counts'),
    );
  }

  /// The original singular or legacy plural batch tag.
  String get object => _json['object'] as String;

  /// The HTTP request ID, when supplied. Excluded from the JSON body.
  final String? requestId;

  /// Batch ID.
  String get id => _json['id'] as String;

  /// Parent store.
  String get vectorStoreId => _json['vector_store_id'] as String;

  /// Creation time in Unix seconds.
  int get createdAt => _json['created_at'] as int;

  /// Current processing status.
  late final VectorStoreFileStatus status;

  /// Per-status file counts.
  late final VectorStoreFileCounts fileCounts;
}

void _editSetting(Map<String, dynamic> edited, String key, Object? value) {
  if (identical(value, unsetCopyWithValue)) return;
  if (value == null) {
    edited.remove(key);
  } else {
    edited[key] = value;
  }
}
