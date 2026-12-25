import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';

/// Processing status of a library document.
@immutable
class ProcessingStatusOut {
  /// The document ID.
  final String documentId;

  /// The processing status (legacy).
  ///
  /// Common values include "pending", "processing", "completed", "failed".
  final String processingStatus;

  /// Cause external to a failed document, such as `billing_refused`.
  final String? processErrorCode;

  /// The process status.
  ///
  /// New field with more granular status values.
  final String? processStatus;

  /// Creates [ProcessingStatusOut].
  const ProcessingStatusOut({
    required this.documentId,
    required this.processingStatus,
    this.processErrorCode,
    this.processStatus,
  });

  /// Creates from JSON.
  factory ProcessingStatusOut.fromJson(Map<String, dynamic> json) =>
      ProcessingStatusOut(
        documentId: json['document_id'] as String,
        processingStatus: json['processing_status'] as String,
        processErrorCode: json['process_error_code'] as String?,
        processStatus: json['process_status'] as String?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'document_id': documentId,
    'processing_status': processingStatus,
    'process_error_code': ?processErrorCode,
    if (processStatus != null) 'process_status': processStatus,
  };

  /// Copies the status. Changing the machine state clears any stale reason.
  ProcessingStatusOut copyWith({
    String? documentId,
    String? processingStatus,
    Object? processStatus = unsetCopyWithValue,
    Object? processErrorCode = unsetCopyWithValue,
  }) {
    final next = processStatus == unsetCopyWithValue
        ? this.processStatus
        : processStatus as String?;
    return ProcessingStatusOut(
      documentId: documentId ?? this.documentId,
      processingStatus: processingStatus ?? this.processingStatus,
      processStatus: next,
      processErrorCode: processErrorCode == unsetCopyWithValue
          ? (next == this.processStatus ? this.processErrorCode : null)
          : processErrorCode as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProcessingStatusOut &&
          runtimeType == other.runtimeType &&
          processStatus == other.processStatus &&
          processErrorCode == other.processErrorCode &&
          documentId == other.documentId &&
          processingStatus == other.processingStatus;

  @override
  int get hashCode => Object.hash(
    documentId,
    processingStatus,
    processStatus,
    processErrorCode,
  );

  @override
  String toString() =>
      'ProcessingStatusOut('
      'documentId: $documentId, processingStatus: $processingStatus, processStatus: $processStatus, processErrorCode: $processErrorCode)';
}
