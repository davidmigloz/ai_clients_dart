import '../copy_with_sentinel.dart';

/// Hyperparameters for tuning a model.
class Hyperparameters {
  /// Multiplier applied to the default learning rate.
  final double? learningRateMultiplier;

  /// The number of training epochs.
  final int? epochCount;

  /// The batch size for training.
  final int? batchSize;

  /// The learning rate for training.
  final double? learningRate;

  /// Creates a [Hyperparameters].
  const Hyperparameters({
    this.learningRateMultiplier,
    this.epochCount,
    this.batchSize,
    this.learningRate,
  });

  /// Creates a [Hyperparameters] from JSON.
  factory Hyperparameters.fromJson(Map<String, dynamic> json) =>
      Hyperparameters(
        learningRateMultiplier: (json['learningRateMultiplier'] as num?)
            ?.toDouble(),
        epochCount: json['epochCount'] as int?,
        batchSize: json['batchSize'] as int?,
        learningRate: (json['learningRate'] as num?)?.toDouble(),
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'learningRateMultiplier': ?learningRateMultiplier,
    if (epochCount != null) 'epochCount': epochCount,
    if (batchSize != null) 'batchSize': batchSize,
    if (learningRate != null) 'learningRate': learningRate,
  };

  /// Creates a copy with replaced values.
  Hyperparameters copyWith({
    Object? learningRateMultiplier = unsetCopyWithValue,
    Object? epochCount = unsetCopyWithValue,
    Object? batchSize = unsetCopyWithValue,
    Object? learningRate = unsetCopyWithValue,
  }) {
    return Hyperparameters(
      learningRateMultiplier: learningRateMultiplier == unsetCopyWithValue
          ? this.learningRateMultiplier
          : (learningRateMultiplier as num?)?.toDouble(),
      epochCount: epochCount == unsetCopyWithValue
          ? this.epochCount
          : epochCount as int?,
      batchSize: batchSize == unsetCopyWithValue
          ? this.batchSize
          : batchSize as int?,
      learningRate: learningRate == unsetCopyWithValue
          ? this.learningRate
          : learningRate as double?,
    );
  }
}
