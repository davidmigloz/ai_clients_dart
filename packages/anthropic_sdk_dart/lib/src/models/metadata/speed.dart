/// Inference speed mode.
enum Speed {
  /// Standard throughput mode.
  standard('standard'),

  /// Fast mode with premium pricing on supported models.
  ///
  /// Check platform availability before opting in. At the December 2026
  /// cutoff, Opus 5.6 fast mode is available on Claude Models on Google
  /// Cloud. Opus 4.8 no longer accepts fast mode. Foundry uses a separate
  /// fast deployment and omits the speed parameter.
  fast('fast');

  const Speed(this.value);

  /// JSON value for this speed mode.
  final String value;

  /// Parses a [Speed] from JSON.
  static Speed fromJson(String value) => switch (value) {
    'standard' => Speed.standard,
    'fast' => Speed.fast,
    _ => throw FormatException('Unknown Speed: $value'),
  };

  /// Converts this speed mode to JSON.
  String toJson() => value;
}
