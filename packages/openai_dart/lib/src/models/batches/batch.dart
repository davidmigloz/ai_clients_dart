import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import '../files/upload.dart';

/// A batch job for processing many requests asynchronously.
///
/// Batches allow you to send large volumes of requests at a 50% discount
/// with a 24-hour turnaround time.
///
/// ## Example
///
/// ```dart
/// var batch = await client.batches.create(
///   CreateBatchRequest(
///     inputFileId: 'file-abc123',
///     endpoint: BatchEndpoint.chatCompletions,
///     completionWindow: CompletionWindow.hours24,
///   ),
/// );
///
/// // Poll for completion
/// while (batch.isProcessing) {
///   await Future.delayed(Duration(minutes: 1));
///   batch = await client.batches.retrieve(batch.id);
/// }
/// ```
@immutable
class Batch {
  /// Creates a [Batch].
  const Batch({
    required this.id,
    required this.object,
    required this.endpoint,
    required this.inputFileId,
    required this.completionWindow,
    required this.status,
    required this.createdAt,
    this.errors,
    this.outputFileId,
    this.errorFileId,
    this.inProgressAt,
    this.expiresAt,
    this.finalizingAt,
    this.completedAt,
    this.failedAt,
    this.expiredAt,
    this.cancellingAt,
    this.cancelledAt,
    this.requestCounts,
    this.metadata,
    this.model,
    this.usage,
  }) : additionalProperties = const {};

  const Batch._({
    required this.id,
    required this.object,
    required this.endpoint,
    required this.inputFileId,
    required this.completionWindow,
    required this.status,
    required this.createdAt,
    this.errors,
    this.outputFileId,
    this.errorFileId,
    this.inProgressAt,
    this.expiresAt,
    this.finalizingAt,
    this.completedAt,
    this.failedAt,
    this.expiredAt,
    this.cancellingAt,
    this.cancelledAt,
    this.requestCounts,
    this.metadata,
    this.model,
    this.usage,
    required this.additionalProperties,
  });

  /// Creates a [Batch] from JSON.
  factory Batch.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'batch') {
      throw const FormatException('Batch.object: expected batch');
    }
    final rawStatus = requireJsonString(json['status'], 'Batch.status');
    final status = BatchStatus.fromJson(rawStatus);
    final model = json['model'];
    final usage = json['usage'];
    final extra = Map.of(json)
      ..removeWhere((key, _) => _batchKeys.contains(key));
    if (status == BatchStatus.unknown) extra['status'] = rawStatus;
    if (model is! String?) extra['model'] = model;
    // Some compatible hosts use this key for provider-specific billing.
    // Once any token field appears, require the entire accounting record.
    final hasCounts =
        usage is Map &&
        usage.keys.any(
          const {
            'input_tokens',
            'input_tokens_details',
            'output_tokens',
            'output_tokens_details',
            'total_tokens',
          }.contains,
        );
    if (usage != null && !hasCounts) extra['usage'] = usage;
    return Batch._(
      model: model is String ? model : null,
      usage: hasCounts
          ? BatchUsage.fromJson(requireJsonObject(usage, 'Batch.usage'))
          : null,
      additionalProperties: freezeFiniteJsonObject(
        extra,
        'Batch.additionalProperties',
      ),
      id: requireJsonString(json['id'], 'Batch.id'),
      object: 'batch',
      endpoint: requireJsonString(json['endpoint'], 'Batch.endpoint'),
      inputFileId: requireJsonString(
        json['input_file_id'],
        'Batch.input_file_id',
      ),
      completionWindow: requireJsonString(
        json['completion_window'],
        'Batch.completion_window',
      ),
      status: status,
      createdAt: requireJsonInt(json['created_at'], 'Batch.created_at'),
      errors: json['errors'] != null
          ? BatchErrors.fromJson(
              requireJsonObject(json['errors'], 'Batch.errors'),
            )
          : null,
      outputFileId: json['output_file_id'] == null
          ? null
          : requireJsonString(json['output_file_id'], 'Batch.output_file_id'),
      errorFileId: json['error_file_id'] == null
          ? null
          : requireJsonString(json['error_file_id'], 'Batch.error_file_id'),
      inProgressAt: json['in_progress_at'] == null
          ? null
          : requireJsonInt(json['in_progress_at'], 'Batch.in_progress_at'),
      expiresAt: json['expires_at'] == null
          ? null
          : requireJsonInt(json['expires_at'], 'Batch.expires_at'),
      finalizingAt: json['finalizing_at'] == null
          ? null
          : requireJsonInt(json['finalizing_at'], 'Batch.finalizing_at'),
      completedAt: json['completed_at'] == null
          ? null
          : requireJsonInt(json['completed_at'], 'Batch.completed_at'),
      failedAt: json['failed_at'] == null
          ? null
          : requireJsonInt(json['failed_at'], 'Batch.failed_at'),
      expiredAt: json['expired_at'] == null
          ? null
          : requireJsonInt(json['expired_at'], 'Batch.expired_at'),
      cancellingAt: json['cancelling_at'] == null
          ? null
          : requireJsonInt(json['cancelling_at'], 'Batch.cancelling_at'),
      cancelledAt: json['cancelled_at'] == null
          ? null
          : requireJsonInt(json['cancelled_at'], 'Batch.cancelled_at'),
      requestCounts: json['request_counts'] != null
          ? BatchRequestCounts.fromJson(
              requireJsonObject(json['request_counts'], 'Batch.request_counts'),
            )
          : null,
      metadata: json['metadata'] == null
          ? null
          : Map.unmodifiable(
              requireJsonObject(json['metadata'], 'Batch.metadata').map(
                (key, value) => MapEntry(
                  key,
                  requireJsonString(value, 'Batch.metadata value'),
                ),
              ),
            ),
    );
  }

  /// The batch identifier.
  final String id;

  /// The object type (always "batch").
  final String object;

  /// The API endpoint for this batch.
  final String endpoint;

  /// The input file ID containing the batch requests.
  final String inputFileId;

  /// The completion window for the batch.
  final String completionWindow;

  /// The current status of the batch.
  final BatchStatus status;

  /// The Unix timestamp when the batch was created.
  final int createdAt;

  /// Errors that occurred during batch processing.
  final BatchErrors? errors;

  /// The output file ID (when completed).
  final String? outputFileId;

  /// The error file ID (contains failed requests).
  final String? errorFileId;

  /// The Unix timestamp when processing started.
  final int? inProgressAt;

  /// The Unix timestamp when the batch expires.
  final int? expiresAt;

  /// The Unix timestamp when finalization started.
  final int? finalizingAt;

  /// The Unix timestamp when the batch completed.
  final int? completedAt;

  /// The Unix timestamp when the batch failed.
  final int? failedAt;

  /// The Unix timestamp when the batch expired.
  final int? expiredAt;

  /// The Unix timestamp when cancellation started.
  final int? cancellingAt;

  /// The Unix timestamp when the batch was cancelled.
  final int? cancelledAt;

  /// Request counts for the batch.
  final BatchRequestCounts? requestCounts;

  /// Custom metadata for the batch.
  final Map<String, String>? metadata;

  /// Reported processing model, when available.
  final String? model;

  /// Accounting for batches created after September 7, 2025, when available.
  /// Objects without token fields are retained in [additionalProperties].
  /// A partial token breakdown raises [FormatException] during decoding.
  final BatchUsage? usage;

  /// Immutable provider fields and incompatible model or usage values.
  final Map<String, dynamic> additionalProperties;

  /// Original status, including values newer than [BatchStatus].
  String get statusValue =>
      additionalProperties['status'] as String? ?? status.toJson();

  /// Whether the batch is still processing.
  bool get isProcessing =>
      status == BatchStatus.validating ||
      status == BatchStatus.inProgress ||
      status == BatchStatus.finalizing;

  /// Whether the batch completed successfully.
  bool get isCompleted => status == BatchStatus.completed;

  /// Whether the batch failed.
  bool get isFailed => status == BatchStatus.failed;

  /// Whether the batch was cancelled.
  bool get isCancelled => status == BatchStatus.cancelled;

  /// Whether the batch has expired.
  bool get isExpired => status == BatchStatus.expired;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'model': ?model,
    'usage': ?usage?.toJson(),
    'id': id,
    'object': object,
    'endpoint': endpoint,
    'input_file_id': inputFileId,
    'completion_window': completionWindow,
    'status': statusValue,
    'created_at': createdAt,
    if (errors != null) 'errors': errors!.toJson(),
    if (outputFileId != null) 'output_file_id': outputFileId,
    if (errorFileId != null) 'error_file_id': errorFileId,
    if (inProgressAt != null) 'in_progress_at': inProgressAt,
    if (expiresAt != null) 'expires_at': expiresAt,
    if (finalizingAt != null) 'finalizing_at': finalizingAt,
    if (completedAt != null) 'completed_at': completedAt,
    if (failedAt != null) 'failed_at': failedAt,
    if (expiredAt != null) 'expired_at': expiredAt,
    if (cancellingAt != null) 'cancelling_at': cancellingAt,
    if (cancelledAt != null) 'cancelled_at': cancelledAt,
    if (requestCounts != null) 'request_counts': requestCounts!.toJson(),
    if (metadata != null) 'metadata': metadata,
  };

  /// Copies this Batch with selected replacements.
  Batch copyWith({
    String? id,
    String? endpoint,
    String? inputFileId,
    String? completionWindow,
    BatchStatus? status,
    int? createdAt,
    Object? errors = unsetCopyWithValue,
    Object? outputFileId = unsetCopyWithValue,
    Object? errorFileId = unsetCopyWithValue,
    Object? inProgressAt = unsetCopyWithValue,
    Object? expiresAt = unsetCopyWithValue,
    Object? finalizingAt = unsetCopyWithValue,
    Object? completedAt = unsetCopyWithValue,
    Object? failedAt = unsetCopyWithValue,
    Object? expiredAt = unsetCopyWithValue,
    Object? cancellingAt = unsetCopyWithValue,
    Object? cancelledAt = unsetCopyWithValue,
    Object? requestCounts = unsetCopyWithValue,
    Object? metadata = unsetCopyWithValue,
    Object? model = unsetCopyWithValue,
    Object? usage = unsetCopyWithValue,
  }) => Batch._(
    id: id ?? this.id,
    endpoint: endpoint ?? this.endpoint,
    inputFileId: inputFileId ?? this.inputFileId,
    completionWindow: completionWindow ?? this.completionWindow,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    errors: identical(errors, unsetCopyWithValue)
        ? this.errors
        : errors as BatchErrors?,
    outputFileId: identical(outputFileId, unsetCopyWithValue)
        ? this.outputFileId
        : outputFileId as String?,
    errorFileId: identical(errorFileId, unsetCopyWithValue)
        ? this.errorFileId
        : errorFileId as String?,
    inProgressAt: identical(inProgressAt, unsetCopyWithValue)
        ? this.inProgressAt
        : inProgressAt as int?,
    expiresAt: identical(expiresAt, unsetCopyWithValue)
        ? this.expiresAt
        : expiresAt as int?,
    finalizingAt: identical(finalizingAt, unsetCopyWithValue)
        ? this.finalizingAt
        : finalizingAt as int?,
    completedAt: identical(completedAt, unsetCopyWithValue)
        ? this.completedAt
        : completedAt as int?,
    failedAt: identical(failedAt, unsetCopyWithValue)
        ? this.failedAt
        : failedAt as int?,
    expiredAt: identical(expiredAt, unsetCopyWithValue)
        ? this.expiredAt
        : expiredAt as int?,
    cancellingAt: identical(cancellingAt, unsetCopyWithValue)
        ? this.cancellingAt
        : cancellingAt as int?,
    cancelledAt: identical(cancelledAt, unsetCopyWithValue)
        ? this.cancelledAt
        : cancelledAt as int?,
    requestCounts: identical(requestCounts, unsetCopyWithValue)
        ? this.requestCounts
        : requestCounts as BatchRequestCounts?,
    metadata: identical(metadata, unsetCopyWithValue)
        ? this.metadata
        : metadata as Map<String, String>?,
    model: identical(model, unsetCopyWithValue) ? this.model : model as String?,
    usage: identical(usage, unsetCopyWithValue)
        ? this.usage
        : usage as BatchUsage?,
    object: object,
    additionalProperties: Map.unmodifiable(
      Map.of(additionalProperties)..removeWhere(
        (key, _) =>
            (key == 'status' && status != null) ||
            (key == 'model' && !identical(model, unsetCopyWithValue)) ||
            (key == 'usage' && !identical(usage, unsetCopyWithValue)),
      ),
    ),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Batch && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Batch(id: $id, status: $status)';
}

/// A list of batches.
@immutable
class BatchList {
  /// Creates a [BatchList].
  const BatchList({
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    required this.hasMore,
  });

  /// Creates a [BatchList] from JSON.
  factory BatchList.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'list') {
      throw const FormatException('BatchList.object: expected list');
    }
    final data = json['data'];
    if (data is! List) {
      throw const FormatException('BatchList.data: expected list');
    }
    if (json['has_more'] is! bool) {
      throw const FormatException('BatchList.has_more: expected bool');
    }
    return BatchList(
      object: 'list',
      data: List.unmodifiable(
        data.indexed.map(
          (entry) => Batch.fromJson(
            requireJsonObject(entry.$2, 'BatchList.data[${entry.$1}]'),
          ),
        ),
      ),
      firstId: optionalJsonString(
        json,
        'first_id',
        'BatchList',
        nullable: true,
      ),
      lastId: optionalJsonString(json, 'last_id', 'BatchList', nullable: true),
      hasMore: json['has_more'] as bool,
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of batches.
  final List<Batch> data;

  /// The ID of the first batch in the list.
  final String? firstId;

  /// The ID of the last batch in the list.
  final String? lastId;

  /// Whether there are more batches to retrieve.
  final bool hasMore;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'object': object,
    'data': data.map((b) => b.toJson()).toList(),
    if (firstId != null) 'first_id': firstId,
    if (lastId != null) 'last_id': lastId,
    'has_more': hasMore,
  };

  /// Copies this BatchList with selected replacements.
  BatchList copyWith({
    List<Batch>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) => BatchList(
    data: data ?? this.data,
    firstId: identical(firstId, unsetCopyWithValue)
        ? this.firstId
        : firstId as String?,
    lastId: identical(lastId, unsetCopyWithValue)
        ? this.lastId
        : lastId as String?,
    hasMore: hasMore ?? this.hasMore,
    object: object,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchList &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          firstId == other.firstId &&
          lastId == other.lastId &&
          hasMore == other.hasMore &&
          listsEqual(data, other.data);

  @override
  int get hashCode =>
      Object.hash(object, firstId, lastId, hasMore, listHash(data));

  @override
  String toString() => 'BatchList(${data.length} batches)';
}

/// A request to create a batch.
@immutable
class CreateBatchRequest {
  /// Creates a [CreateBatchRequest].
  const CreateBatchRequest({
    required this.inputFileId,
    required this.endpoint,
    required this.completionWindow,
    this.metadata,
    this.outputExpiresAfter,
  });

  /// Creates a [CreateBatchRequest] from JSON.
  factory CreateBatchRequest.fromJson(Map<String, dynamic> json) {
    return CreateBatchRequest(
      outputExpiresAfter: json.containsKey('output_expires_after')
          ? FileExpirationAfter.fromJson(
              requireJsonObject(
                json['output_expires_after'],
                'CreateBatchRequest.output_expires_after',
              ),
            )
          : null,
      inputFileId: requireJsonString(
        json['input_file_id'],
        'CreateBatchRequest.input_file_id',
      ),
      endpoint: BatchEndpoint.fromJson(
        requireJsonString(json['endpoint'], 'CreateBatchRequest.endpoint'),
      ),
      completionWindow: CompletionWindow.fromJson(
        requireJsonString(
          json['completion_window'],
          'CreateBatchRequest.completion_window',
        ),
      ),
      metadata: json['metadata'] == null
          ? null
          : Map.unmodifiable(
              requireJsonObject(
                json['metadata'],
                'CreateBatchRequest.metadata',
              ).map(
                (key, value) => MapEntry(
                  key,
                  requireJsonString(value, 'CreateBatchRequest.metadata value'),
                ),
              ),
            ),
    );
  }

  /// Expiration of generated output and error files from each file's creation.
  final FileExpirationAfter? outputExpiresAfter;

  /// The ID of the input file containing batch requests.
  ///
  /// The file must be in JSONL format with each line being a request object.
  final String inputFileId;

  /// The API endpoint to use for processing.
  final BatchEndpoint endpoint;

  /// The time window for completing the batch.
  final CompletionWindow completionWindow;

  /// Custom metadata for the batch.
  final Map<String, String>? metadata;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'input_file_id': inputFileId,
    'endpoint': endpoint.toJson(),
    'output_expires_after': ?outputExpiresAfter?.toJson(),
    'completion_window': completionWindow.toJson(),
    if (metadata != null) 'metadata': metadata,
  };

  /// Copies this CreateBatchRequest with selected replacements.
  CreateBatchRequest copyWith({
    Object? outputExpiresAfter = unsetCopyWithValue,
    String? inputFileId,
    BatchEndpoint? endpoint,
    CompletionWindow? completionWindow,
    Object? metadata = unsetCopyWithValue,
  }) => CreateBatchRequest(
    outputExpiresAfter: identical(outputExpiresAfter, unsetCopyWithValue)
        ? this.outputExpiresAfter
        : outputExpiresAfter as FileExpirationAfter?,
    inputFileId: inputFileId ?? this.inputFileId,
    endpoint: endpoint ?? this.endpoint,
    completionWindow: completionWindow ?? this.completionWindow,
    metadata: identical(metadata, unsetCopyWithValue)
        ? this.metadata
        : metadata as Map<String, String>?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateBatchRequest &&
          runtimeType == other.runtimeType &&
          inputFileId == other.inputFileId &&
          endpoint == other.endpoint &&
          completionWindow == other.completionWindow &&
          outputExpiresAfter == other.outputExpiresAfter &&
          mapsEqual(metadata, other.metadata);

  @override
  int get hashCode => Object.hash(
    inputFileId,
    endpoint,
    completionWindow,
    outputExpiresAfter,
    mapHash(metadata),
  );

  @override
  String toString() => 'CreateBatchRequest(inputFileId: $inputFileId)';
}

/// Errors that occurred during batch processing.
@immutable
class BatchErrors {
  /// Creates a [BatchErrors].
  const BatchErrors({required this.object, required this.data});

  /// Creates a [BatchErrors] from JSON.
  factory BatchErrors.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('object') && json['object'] != 'list') {
      throw const FormatException('BatchErrors.object: expected list');
    }
    final data = json.containsKey('data') ? json['data'] : const <Object?>[];
    if (data is! List) {
      throw const FormatException('BatchErrors.data: expected list');
    }
    return BatchErrors(
      object: 'list',
      data: List.unmodifiable(
        data.indexed.map(
          (entry) => BatchError.fromJson(
            requireJsonObject(entry.$2, 'BatchErrors.data[${entry.$1}]'),
          ),
        ),
      ),
    );
  }

  /// The object type.
  final String object;

  /// The list of errors.
  final List<BatchError> data;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'object': object,
    'data': data.map((e) => e.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchErrors &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          listsEqual(data, other.data);

  @override
  int get hashCode => Object.hash(object, listHash(data));

  @override
  String toString() => 'BatchErrors(${data.length} errors)';
}

/// A single batch error.
@immutable
class BatchError {
  /// Creates a [BatchError].
  const BatchError({this.code, this.message, this.param, this.line});

  /// Creates a [BatchError] from JSON.
  factory BatchError.fromJson(Map<String, dynamic> json) {
    return BatchError(
      code: json['code'] == null
          ? null
          : requireJsonString(json['code'], 'BatchError.code'),
      message: json['message'] == null
          ? null
          : requireJsonString(json['message'], 'BatchError.message'),
      param: json['param'] == null
          ? null
          : requireJsonString(json['param'], 'BatchError.param'),
      line: json['line'] == null
          ? null
          : requireJsonInt(json['line'], 'BatchError.line'),
    );
  }

  /// The error code.
  final String? code;

  /// The error message.
  final String? message;

  /// The parameter that caused the error.
  final String? param;

  /// The line number in the input file.
  final int? line;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (code != null) 'code': code,
    if (message != null) 'message': message,
    if (param != null) 'param': param,
    if (line != null) 'line': line,
  };

  /// Copies this BatchError with selected replacements.
  BatchError copyWith({
    Object? code = unsetCopyWithValue,
    Object? message = unsetCopyWithValue,
    Object? param = unsetCopyWithValue,
    Object? line = unsetCopyWithValue,
  }) => BatchError(
    code: identical(code, unsetCopyWithValue) ? this.code : code as String?,
    message: identical(message, unsetCopyWithValue)
        ? this.message
        : message as String?,
    param: identical(param, unsetCopyWithValue) ? this.param : param as String?,
    line: identical(line, unsetCopyWithValue) ? this.line : line as int?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchError &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          message == other.message &&
          param == other.param &&
          line == other.line;

  @override
  int get hashCode => Object.hash(code, message, param, line);

  @override
  String toString() => 'BatchError(code: $code, line: $line)';
}

/// Request counts for a batch.
@immutable
class BatchRequestCounts {
  /// Creates a [BatchRequestCounts].
  const BatchRequestCounts({
    required this.total,
    required this.completed,
    required this.failed,
  });

  /// Creates a [BatchRequestCounts] from JSON.
  factory BatchRequestCounts.fromJson(Map<String, dynamic> json) {
    return BatchRequestCounts(
      total: requireJsonInt(json['total'], 'BatchRequestCounts.total'),
      completed: requireJsonInt(
        json['completed'],
        'BatchRequestCounts.completed',
      ),
      failed: requireJsonInt(json['failed'], 'BatchRequestCounts.failed'),
    );
  }

  /// The total number of requests.
  final int total;

  /// The number of completed requests.
  final int completed;

  /// The number of failed requests.
  final int failed;

  /// The number of pending requests.
  int get pending => total - completed - failed;

  /// The completion percentage.
  double get completionPercentage =>
      total > 0 ? (completed + failed) / total * 100 : 0;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'total': total,
    'completed': completed,
    'failed': failed,
  };

  /// Copies this BatchRequestCounts with selected replacements.
  BatchRequestCounts copyWith({int? total, int? completed, int? failed}) =>
      BatchRequestCounts(
        total: total ?? this.total,
        completed: completed ?? this.completed,
        failed: failed ?? this.failed,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BatchRequestCounts &&
          runtimeType == other.runtimeType &&
          total == other.total &&
          completed == other.completed &&
          failed == other.failed;

  @override
  int get hashCode => Object.hash(total, completed, failed);

  @override
  String toString() =>
      'BatchRequestCounts(completed: $completed/$total, failed: $failed)';
}

/// Batch status values.
enum BatchStatus {
  /// The batch is being validated.
  validating._('validating'),

  /// The batch failed validation.
  failed._('failed'),

  /// The batch is queued for processing.
  inProgress._('in_progress'),

  /// The batch is being finalized.
  finalizing._('finalizing'),

  /// The batch completed successfully.
  completed._('completed'),

  /// The batch has expired.
  expired._('expired'),

  /// The batch is being cancelled.
  cancelling._('cancelling'),

  /// The batch was cancelled.
  cancelled._('cancelled'),

  /// Unrecognized status. [Batch.statusValue] retains the received value.
  unknown._('unknown');

  const BatchStatus._(this._value);

  /// Creates from JSON string.
  factory BatchStatus.fromJson(String json) {
    return values.firstWhere((e) => e._value == json, orElse: () => unknown);
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

/// Batch endpoint options.
enum BatchEndpoint {
  /// Responses endpoint.
  responses._('/v1/responses'),

  /// Chat completions endpoint.
  chatCompletions._('/v1/chat/completions'),

  /// Embeddings endpoint.
  embeddings._('/v1/embeddings'),

  /// Completions endpoint (legacy).
  completions._('/v1/completions'),

  /// Moderations endpoint.
  moderations._('/v1/moderations'),

  /// Image generations endpoint.
  imagesGenerations._('/v1/images/generations'),

  /// Image edits endpoint.
  imagesEdits._('/v1/images/edits');

  const BatchEndpoint._(this._value);

  /// Creates from JSON string.
  factory BatchEndpoint.fromJson(String json) {
    return values.firstWhere(
      (e) => e._value == json,
      orElse: () => throw FormatException('Unknown endpoint: $json'),
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

/// Completion window options.
enum CompletionWindow {
  /// 24-hour completion window.
  hours24._('24h');

  const CompletionWindow._(this._value);

  /// Creates from JSON string.
  factory CompletionWindow.fromJson(String json) {
    return values.firstWhere(
      (e) => e._value == json,
      orElse: () => throw FormatException('Unknown window: $json'),
    );
  }

  final String _value;

  /// Converts to JSON string.
  String toJson() => _value;

  @override
  String toString() => _value;
}

const _batchKeys = {
  'cancelled_at',
  'cancelling_at',
  'completed_at',
  'completion_window',
  'created_at',
  'endpoint',
  'error_file_id',
  'errors',
  'expired_at',
  'expires_at',
  'failed_at',
  'finalizing_at',
  'id',
  'in_progress_at',
  'input_file_id',
  'metadata',
  'model',
  'object',
  'output_file_id',
  'request_counts',
  'status',
  'usage',
};

/// Token accounting for a batch. All five counts are reported independently.
@immutable
final class BatchUsage {
  /// Creates token accounting from the reported totals and breakdowns.
  const BatchUsage({
    required this.inputTokens,
    required this.cachedTokens,
    required this.outputTokens,
    required this.reasoningTokens,
    required this.totalTokens,
  });

  /// Decodes a complete usage record without inferring missing counts.
  factory BatchUsage.fromJson(Map<String, dynamic> json) {
    final input = requireJsonObject(
      json['input_tokens_details'],
      'BatchUsage.input_tokens_details',
    );
    final output = requireJsonObject(
      json['output_tokens_details'],
      'BatchUsage.output_tokens_details',
    );
    return BatchUsage(
      inputTokens: requireJsonInt(
        json['input_tokens'],
        'BatchUsage.input_tokens',
      ),
      cachedTokens: requireJsonInt(
        input['cached_tokens'],
        'BatchUsage.input_tokens_details.cached_tokens',
      ),
      outputTokens: requireJsonInt(
        json['output_tokens'],
        'BatchUsage.output_tokens',
      ),
      reasoningTokens: requireJsonInt(
        output['reasoning_tokens'],
        'BatchUsage.output_tokens_details.reasoning_tokens',
      ),
      totalTokens: requireJsonInt(
        json['total_tokens'],
        'BatchUsage.total_tokens',
      ),
    );
  }

  /// Input tokens across requests.
  final int inputTokens;

  /// Cached input tokens.
  final int cachedTokens;

  /// Output tokens across requests.
  final int outputTokens;

  /// Reasoning tokens in the output.
  final int reasoningTokens;

  /// Total tokens reported by the service.
  final int totalTokens;

  /// Restores the nested detail objects.
  Map<String, dynamic> toJson() => {
    'input_tokens': inputTokens,
    'input_tokens_details': {'cached_tokens': cachedTokens},
    'output_tokens': outputTokens,
    'output_tokens_details': {'reasoning_tokens': reasoningTokens},
    'total_tokens': totalTokens,
  };

  /// Replaces selected counts.
  BatchUsage copyWith({
    int? inputTokens,
    int? cachedTokens,
    int? outputTokens,
    int? reasoningTokens,
    int? totalTokens,
  }) => BatchUsage(
    inputTokens: inputTokens ?? this.inputTokens,
    cachedTokens: cachedTokens ?? this.cachedTokens,
    outputTokens: outputTokens ?? this.outputTokens,
    reasoningTokens: reasoningTokens ?? this.reasoningTokens,
    totalTokens: totalTokens ?? this.totalTokens,
  );

  @override
  bool operator ==(Object other) =>
      other is BatchUsage &&
      inputTokens == other.inputTokens &&
      cachedTokens == other.cachedTokens &&
      outputTokens == other.outputTokens &&
      reasoningTokens == other.reasoningTokens &&
      totalTokens == other.totalTokens;
  @override
  int get hashCode => Object.hash(
    inputTokens,
    cachedTokens,
    outputTokens,
    reasoningTokens,
    totalTokens,
  );
  @override
  String toString() => 'BatchUsage(totalTokens: $totalTokens)';
}
