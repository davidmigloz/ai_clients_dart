import '../../utils/admin_record.dart';

/// The length and digest of the original file bytes.
final class EligibilityListFile extends AdminRecord {
  /// Decodes a server response and retains future fields.
  EligibilityListFile.fromJson(Map<String, dynamic> json) : super(json) {
    sizeBytes = readField<int>(json, 'size_bytes');
    sha256 = readField<String>(json, 'sha256');
  }

  /// The file's length in bytes.
  late final int sizeBytes;

  /// The SHA-256 of the file's bytes, as 64 lowercase hexadecimal characters.
  late final String sha256;
}

/// Eligibility List returned by the Admin API.
final class EligibilityList extends AdminRecord {
  /// Decodes a server response and retains future fields.
  EligibilityList.fromJson(Map<String, dynamic> json)
    : super(json, type: 'eligibility_list') {
    id = readField<String>(json, 'id');
    policy = readField<String>(json, 'policy');
    file = EligibilityListFile.fromJson(
      readField<Map<String, dynamic>>(json, 'file'),
    );
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
  }

  /// Wire discriminator.
  String get type => 'eligibility_list';

  /// Unique identifier for this version, prefixed `elst_`.
  late final String id;

  /// The policy attestation key that names this version's list.
  late final String policy;

  /// The length and hash of this version's file, for checking a downloaded copy.
  late final EligibilityListFile file;

  /// When Anthropic published this version, in RFC 3339 format.
  late final DateTime createdAt;
}
