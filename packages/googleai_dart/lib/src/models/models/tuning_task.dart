import '../copy_with_sentinel.dart';
import 'dataset.dart';

/// Record of a tuning task.
class TuningTask {
  /// Training examples supplied on creation.
  final Dataset? trainingData;

  /// The timestamp when tuning started.
  final DateTime? startTime;

  /// The timestamp when tuning completed.
  final DateTime? completeTime;

  /// Number of tuning steps completed.
  final int? snapshots;

  /// Server-reported metrics. Older stored payloads only include a count.
  final List<Map<String, dynamic>>? snapshotMetrics;

  /// Hyperparameters used for tuning.
  final Map<String, dynamic>? hyperparameters;

  /// Creates a [TuningTask].
  const TuningTask({
    this.trainingData,
    this.startTime,
    this.completeTime,
    this.snapshots,
    this.snapshotMetrics,
    this.hyperparameters,
  });

  /// Creates a [TuningTask] from JSON.
  factory TuningTask.fromJson(Map<String, dynamic> json) => TuningTask(
    trainingData: json['trainingData'] == null
        ? null
        : Dataset.fromJson(json['trainingData'] as Map<String, dynamic>),
    startTime: json['startTime'] != null
        ? DateTime.parse(json['startTime'] as String)
        : null,
    completeTime: json['completeTime'] != null
        ? DateTime.parse(json['completeTime'] as String)
        : null,
    snapshots: json['snapshots'] is List
        ? (json['snapshots'] as List).length
        : json['snapshots'] as int?,
    snapshotMetrics: json['snapshots'] is List
        ? (json['snapshots'] as List).cast<Map<String, dynamic>>()
        : null,
    hyperparameters: json['hyperparameters'] as Map<String, dynamic>?,
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'trainingData': ?trainingData?.toJson(),
    if (startTime != null) 'startTime': startTime!.toIso8601String(),
    if (completeTime != null) 'completeTime': completeTime!.toIso8601String(),
    'snapshots': ?snapshotMetrics ?? snapshots,
    if (hyperparameters != null) 'hyperparameters': hyperparameters,
  };

  /// Creates a copy with replaced values.
  TuningTask copyWith({
    Object? trainingData = unsetCopyWithValue,
    Object? startTime = unsetCopyWithValue,
    Object? completeTime = unsetCopyWithValue,
    Object? snapshotMetrics = unsetCopyWithValue,
    Object? snapshots = unsetCopyWithValue,
    Object? hyperparameters = unsetCopyWithValue,
  }) {
    return TuningTask(
      trainingData: trainingData == unsetCopyWithValue
          ? this.trainingData
          : trainingData as Dataset?,
      startTime: startTime == unsetCopyWithValue
          ? this.startTime
          : startTime as DateTime?,
      completeTime: completeTime == unsetCopyWithValue
          ? this.completeTime
          : completeTime as DateTime?,
      snapshotMetrics: snapshotMetrics == unsetCopyWithValue
          ? (snapshots == unsetCopyWithValue ? this.snapshotMetrics : null)
          : snapshotMetrics as List<Map<String, dynamic>>?,
      snapshots: snapshotMetrics is List
          ? snapshotMetrics.length
          : snapshots == unsetCopyWithValue
          ? this.snapshots
          : snapshots as int?,
      hyperparameters: hyperparameters == unsetCopyWithValue
          ? this.hyperparameters
          : hyperparameters as Map<String, dynamic>?,
    );
  }
}
