import '../common/json_helpers.dart';
import 'admin_json.dart';
import 'management.dart';

/// One cursor page of report buckets.
final class OrganizationReportPage<T extends AdminJsonValue>
    extends AdminJsonValue {
  OrganizationReportPage._(
    Iterable<OrganizationReportBucket<T>> data,
    this.hasMore,
    this.nextPage,
    this._hasCursor,
    this.rawJson,
  ) : data = List.unmodifiable(data);

  /// Report buckets in this result page.
  final List<OrganizationReportBucket<T>> data;

  /// Whether more pages are available.
  final bool hasMore;

  /// Cursor to pass with the same filters and grouping.
  final String? nextPage;
  final bool _hasCursor;

  /// Reads a usage or cost page with its report-specific result decoder.
  factory OrganizationReportPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) read, {
    bool mixedUsage = false,
  }) {
    adminTag(json, 'object', 'page', 'OrganizationReportPage');
    return OrganizationReportPage<T>._(
      adminList(json['data'], 'Report page data').map(
        (Object? row) => OrganizationReportBucket<T>.fromJson(
          adminObject(row, 'Report bucket'),
          read,
          mixedUsage: mixedUsage,
        ),
      ),
      responseHasMore(json, 'OrganizationReportPage', cursor: 'next_page'),
      adminOptional(
        json,
        'next_page',
        'Report page next_page',
        adminString,
        nullable: true,
      ),
      json.containsKey('next_page'),
      adminSnapshot(json, 'Report page'),
    );
  }

  /// Original fields, including response extensions.
  final Map<String, dynamic> rawJson;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': 'page',
    'data': data.map((bucket) => bucket.toJson()).toList(),
    'has_more': hasMore,
    if (_hasCursor) 'next_page': nextPage,
  };
}

/// Organization costs or usage during one time interval.
final class OrganizationReportBucket<T extends AdminJsonValue>
    extends AdminJsonValue {
  OrganizationReportBucket._(
    this.startTime,
    this.endTime,
    Iterable<AdminJsonValue> results,
    this.rawJson,
  ) : allResults = List.unmodifiable(results);

  /// Inclusive beginning of the interval in Unix seconds.
  final int startTime;

  /// Exclusive end of the interval in Unix seconds.
  final int endTime;

  /// All rows in server order, including other usage kinds.
  final List<AdminJsonValue> allResults;

  /// Endpoint-specific rows. For a heterogeneous bucket read [allResults]
  /// instead. Refuse to silently exclude charges from aggregates.
  List<T> get results {
    if (allResults.any((row) => row is! T)) {
      throw StateError('Mixed usage bucket. Read allResults.');
    }
    return allResults.cast<T>();
  }

  /// Reads a report bucket using its result decoder.
  factory OrganizationReportBucket.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) read, {
    bool mixedUsage = false,
  }) {
    adminTag(json, 'object', 'bucket', 'OrganizationReportBucket');
    return OrganizationReportBucket<T>._(
      adminInt(json['start_time'], 'Report bucket start_time'),
      adminInt(json['end_time'], 'Report bucket end_time'),
      adminList(json['results'], 'Report bucket results').map((Object? row) {
        final value = adminObject(row, 'Report result');
        return mixedUsage ? _usageResult(value) : read(value);
      }),
      adminSnapshot(json, 'Report bucket'),
    );
  }

  /// Original fields, including response extensions.
  final Map<String, dynamic> rawJson;

  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': 'bucket',
    'start_time': startTime,
    'end_time': endTime,
    'results': allResults.map((item) => item.toJson()).toList(),
  };
}

/// A cost result with billing amount and optional attribution dimensions.
final class OrganizationCostResult extends AdminJsonValue {
  /// Reads one cost row, preserving exact optional/null field presence.
  OrganizationCostResult.fromJson(Map<String, dynamic> json)
    : rawJson = adminSnapshot(json, 'OrganizationCostResult') {
    adminTag(
      rawJson,
      'object',
      'organization.costs.result',
      'OrganizationCostResult',
    );
    amountOrNull;
    listAmount;
    modelFamily;

    userId;
    apiKeyId;
    model;
    tokenType;
    apiSource;
    completionWindow;
    quantity;
    quantityUnit;
  }

  /// Original cost record, including future dimensions.
  final Map<String, dynamic> rawJson;

  /// Sparse SDK dimension rows can omit the billed amount.
  ({double value, String currency})? get amountOrNull =>
      rawJson.containsKey('amount') ? amount : null;

  /// Billed amount and ISO currency code. Use [amountOrNull] for sparse rows.
  ({double value, String currency}) get amount {
    final json = adminObject(rawJson['amount'], 'Cost amount');
    return (
      value: _reportNumber(json['value'], 'Cost amount.value'),
      currency: adminString(json['currency'], 'Cost amount.currency'),
    );
  }

  /// List prices before discounts, including adjustments. Unavailable before 17 December 2026 UTC.
  ({double value, String currency})? get listAmount {
    if (rawJson['list_amount'] == null) return null;
    final json = adminObject(rawJson['list_amount'], 'Cost list amount');
    return (
      value: _reportNumber(json['value'], 'Cost list amount.value'),
      currency: adminString(json['currency'], 'Cost list amount.currency'),
    );
  }

  /// Billing reporting family, if grouped and mapped.
  String? get modelFamily => _reportString(rawJson, 'model_family');

  /// Billing product line item.
  String? get lineItem => _reportString(rawJson, 'line_item');

  /// Project that incurred the cost.
  String? get projectId => _reportString(rawJson, 'project_id');

  /// User attribution, when grouped by user.
  String? get userId => _reportString(rawJson, 'user_id');

  /// API key attribution, when grouped by key.
  String? get apiKeyId => _reportString(rawJson, 'api_key_id');

  /// Model associated with the billed product.
  String? get model => _reportString(rawJson, 'model');

  /// Token category associated with the billed product.
  String? get tokenType => _reportString(rawJson, 'token_type');

  /// API source attribution.
  String? get apiSource => _reportString(rawJson, 'api_source');

  /// Background completion window when grouped, including unlabeled activity.
  String? get completionWindow => _reportString(rawJson, 'completion_window');

  /// Usage quantity associated with a billed amount.
  double? get quantity => rawJson['quantity'] == null
      ? null
      : _reportNumber(rawJson['quantity'], 'Cost quantity');

  /// Unit of the reported quantity, preserved exactly.
  String? get quantityUnit => _reportString(rawJson, 'quantity_unit');

  @override
  Map<String, dynamic> toJson() => {...rawJson};
}

/// A completions usage aggregate, including Responses activity.
final class OrganizationCompletionUsage extends AdminJsonValue {
  /// Reads a usage row with its raw dimension and token accounting fields.
  OrganizationCompletionUsage.fromJson(Map<String, dynamic> json)
    : rawJson = adminSnapshot(json, 'OrganizationCompletionUsage') {
    adminTag(
      rawJson,
      'object',
      'organization.usage.completions.result',
      'OrganizationCompletionUsage',
    );
    inputTokens;
    outputTokens;
    numModelRequests;
    completionWindow;
    apiSource;
    model;
    projectId;
    userId;
    apiKeyId;
    serviceTier;
    batch;
    inputCachedTokens;
    inputCacheWriteTokens;
    inputCacheWrite30mTokens;
    inputCacheWrite12hTokens;
    inputUncachedTokens;
    inputTextTokens;
    outputTextTokens;
    inputCachedTextTokens;
    inputAudioTokens;
    inputCachedAudioTokens;
    outputAudioTokens;
    inputImageTokens;
    inputCachedImageTokens;
    outputImageTokens;
  }

  /// Exact usage row as returned.
  final Map<String, dynamic> rawJson;

  /// Total input tokens.
  int get inputTokens =>
      adminInt(rawJson['input_tokens'], 'Completion usage input_tokens');

  /// Total output tokens.
  int get outputTokens =>
      adminInt(rawJson['output_tokens'], 'Completion usage output_tokens');

  /// Number of model requests in this group.
  int get numModelRequests => adminInt(
    rawJson['num_model_requests'],
    'Completion usage num_model_requests',
  );

  /// The grouped background completion window.
  String? get completionWindow => _reportString(rawJson, 'completion_window');

  /// API source attribution.
  String? get apiSource => _reportString(rawJson, 'api_source');

  /// Model attribution.
  String? get model => _reportString(rawJson, 'model');

  /// Project attribution.
  String? get projectId => _reportString(rawJson, 'project_id');

  /// User attribution.
  String? get userId => _reportString(rawJson, 'user_id');

  /// API key attribution.
  String? get apiKeyId => _reportString(rawJson, 'api_key_id');

  /// Service tier.
  String? get serviceTier => _reportString(rawJson, 'service_tier');

  /// Whether the row represents Batch API usage.
  bool? get batch => adminOptional(
    rawJson,
    'batch',
    'Completion usage batch',
    adminBool,
    nullable: true,
  );

  /// Cached input token count, when reported.
  int? get inputCachedTokens => _reportInt(rawJson, 'input_cached_tokens');

  /// Input tokens written into the cache, when reported.
  int? get inputCacheWriteTokens =>
      _reportInt(rawJson, 'input_cache_write_tokens');

  /// Input tokens written using the 30-minute cache.
  int? get inputCacheWrite30mTokens =>
      _reportInt(rawJson, 'input_cache_write_30m_tokens');

  /// Input tokens written using the 12-hour cache.
  int? get inputCacheWrite12hTokens =>
      _reportInt(rawJson, 'input_cache_write_12h_tokens');

  /// Uncached input token count.
  int? get inputUncachedTokens => _reportInt(rawJson, 'input_uncached_tokens');

  /// Input text tokens.
  int? get inputTextTokens => _reportInt(rawJson, 'input_text_tokens');

  /// Output text tokens.
  int? get outputTextTokens => _reportInt(rawJson, 'output_text_tokens');

  /// Cached input text tokens.
  int? get inputCachedTextTokens =>
      _reportInt(rawJson, 'input_cached_text_tokens');

  /// Input audio tokens.
  int? get inputAudioTokens => _reportInt(rawJson, 'input_audio_tokens');

  /// Cached input audio tokens.
  int? get inputCachedAudioTokens =>
      _reportInt(rawJson, 'input_cached_audio_tokens');

  /// Output audio tokens.
  int? get outputAudioTokens => _reportInt(rawJson, 'output_audio_tokens');

  /// Input image tokens.
  int? get inputImageTokens => _reportInt(rawJson, 'input_image_tokens');

  /// Cached input image tokens.
  int? get inputCachedImageTokens =>
      _reportInt(rawJson, 'input_cached_image_tokens');

  /// Output image tokens.
  int? get outputImageTokens => _reportInt(rawJson, 'output_image_tokens');

  @override
  Map<String, dynamic> toJson() => {...rawJson};
}

String? _reportString(Map<String, dynamic> json, String key) =>
    json[key] is String ? json[key] as String? : null;
int? _reportInt(Map<String, dynamic> json, String key) =>
    adminOptional(json, key, key, adminInt, nullable: true);

double _reportNumber(Object? value, String context) {
  if (value is! num || !value.isFinite) {
    throw FormatException('$context must be a finite number');
  }
  return value.toDouble();
}

AdminJsonValue _usageResult(Map<String, dynamic> json) =>
    switch (json['object']) {
      'organization.usage.audio_speeches.result' =>
        AdminUsageAudioSpeechesResult.fromJson(json),
      'organization.usage.audio_transcriptions.result' =>
        AdminUsageAudioTranscriptionsResult.fromJson(json),
      'organization.usage.code_interpreter_sessions.result' =>
        AdminUsageCodeInterpreterSessionsResult.fromJson(json),
      'organization.usage.embeddings.result' =>
        AdminUsageEmbeddingsResult.fromJson(json),
      'organization.usage.file_searches.result' =>
        AdminUsageFileSearchCallsResult.fromJson(json),
      'organization.usage.images.result' => AdminUsageImagesResult.fromJson(
        json,
      ),
      'organization.usage.moderations.result' =>
        AdminUsageModerationsResult.fromJson(json),
      'organization.usage.vector_stores.result' =>
        AdminUsageVectorStoresResult.fromJson(json),
      'organization.usage.web_searches.result' =>
        AdminUsageWebSearchCallsResult.fromJson(json),
      'organization.usage.completions.result' =>
        OrganizationCompletionUsage.fromJson(json),
      'organization.costs.result' => OrganizationUsageCost.fromJson(json),
      _ => throw const FormatException('Unknown usage result.object'),
    };

/// A usage dimension row. Unlike a billing report, even the amount's
/// currency and value can be supplied independently.
final class OrganizationUsageCost extends AdminJsonValue {
  /// Reads a sparse cost row without inferring an amount.
  OrganizationUsageCost.fromJson(Map<String, dynamic> json)
    : rawJson = adminSnapshot(json, 'OrganizationUsageCost') {
    adminTag(
      rawJson,
      'object',
      'organization.costs.result',
      'OrganizationUsageCost',
    );
    if (rawJson.containsKey('amount')) {
      final amount = adminObject(rawJson['amount'], 'Usage cost amount');
      if (amount.containsKey('value')) {
        _reportNumber(amount['value'], 'Usage cost amount.value');
      }
      if (amount.containsKey('currency')) {
        adminString(amount['currency'], 'Usage cost amount.currency');
      }
    }
    quantity;
  }

  /// All original dimensions, including omitted versus empty amounts.
  final Map<String, dynamic> rawJson;

  /// Numeric portion of the amount if provided.
  num? get value => (rawJson['amount'] as Map?)?['value'] as num?;

  /// Billing currency if provided.
  String? get currency => (rawJson['amount'] as Map?)?['currency'] as String?;

  /// Usage quantity.
  num? get quantity => rawJson['quantity'] == null
      ? null
      : _reportNumber(rawJson['quantity'], 'Usage cost quantity');

  /// Unit associated with [quantity].
  String? get quantityUnit => _reportString(rawJson, 'quantity_unit');

  /// API source used for grouping.
  String? get apiSource => _reportString(rawJson, 'api_source');

  /// Line item used for grouping.
  String? get lineItem => _reportString(rawJson, 'line_item');

  /// Project dimension.
  String? get projectId => _reportString(rawJson, 'project_id');

  /// User dimension.
  String? get userId => _reportString(rawJson, 'user_id');

  /// API key dimension.
  String? get apiKeyId => _reportString(rawJson, 'api_key_id');
  @override
  Map<String, dynamic> toJson() => rawJson;
}
