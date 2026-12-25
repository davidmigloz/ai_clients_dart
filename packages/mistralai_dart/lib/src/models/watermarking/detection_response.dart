import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';

/// Independent watermark and Content Credentials checks.
///
/// A null verdict means the check did not run. See the corresponding reason.
@immutable
final class DetectionResponse {
  /// Creates a pair of detection results.
  const DetectionResponse({
    this.watermarked,
    this.watermarkedReason,
    this.metadataValid,
    this.metadataReason,
  });

  /// Whether Mistral detected an embedded watermark.
  final bool? watermarked;

  /// Explanation of the watermark verdict.
  final String? watermarkedReason;

  /// Whether the file has valid Content Credentials.
  final bool? metadataValid;

  /// Explanation of the metadata verdict.
  final String? metadataReason;

  /// Parses the API's string verdicts.
  factory DetectionResponse.fromJson(Map<String, dynamic> json) {
    bool? verdict(String key) => switch (json[key]) {
      'true' => true,
      'false' => false,
      null => null,
      _ => throw FormatException('Invalid detection verdict for $key'),
    };
    return DetectionResponse(
      watermarked: verdict('watermarked'),
      watermarkedReason: json['watermarked_reason'] as String?,
      metadataValid: verdict('metadata_valid'),
      metadataReason: json['metadata_reason'] as String?,
    );
  }

  /// Encodes the string verdicts.
  Map<String, dynamic> toJson() => {
    'watermarked': watermarked?.toString(),
    'watermarked_reason': watermarkedReason,
    'metadata_valid': metadataValid?.toString(),
    'metadata_reason': metadataReason,
  };

  /// Replaces supplied fields, allowing explicit nulls.
  DetectionResponse copyWith({
    Object? watermarked = unsetCopyWithValue,
    Object? watermarkedReason = unsetCopyWithValue,
    Object? metadataValid = unsetCopyWithValue,
    Object? metadataReason = unsetCopyWithValue,
  }) => DetectionResponse(
    watermarked: watermarked == unsetCopyWithValue
        ? this.watermarked
        : watermarked as bool?,
    watermarkedReason: watermarkedReason == unsetCopyWithValue
        ? this.watermarkedReason
        : watermarkedReason as String?,
    metadataValid: metadataValid == unsetCopyWithValue
        ? this.metadataValid
        : metadataValid as bool?,
    metadataReason: metadataReason == unsetCopyWithValue
        ? this.metadataReason
        : metadataReason as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is DetectionResponse &&
      other.watermarked == watermarked &&
      other.watermarkedReason == watermarkedReason &&
      other.metadataValid == metadataValid &&
      other.metadataReason == metadataReason;

  @override
  int get hashCode => Object.hash(
    watermarked,
    watermarkedReason,
    metadataValid,
    metadataReason,
  );

  @override
  String toString() =>
      'DetectionResponse(watermarked: $watermarked, metadataValid: $metadataValid)';
}
