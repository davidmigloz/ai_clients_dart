import '../../utils/admin_record.dart';
import '../../utils/deletion_id.dart';

/// Customer-owned storage bucket registration.
final class ExternalStorageParams extends AdminRecord {
  /// Register an S3 bucket.
  ExternalStorageParams.aws({
    required String accountId,
    required String bucketName,
    required String region,
  }) : super({
         'type': 'aws',
         'account_id': accountId,
         'bucket_name': bucketName,
         'region': region,
       });

  /// Register a Google Cloud Storage bucket.
  ExternalStorageParams.gcp({
    required String projectNumber,
    required String bucketName,
    required String region,
  }) : super({
         'type': 'gcp',
         'project_number': projectNumber,
         'bucket_name': bucketName,
         'region': region,
       });
}

/// Registered provider configuration. Future variants retain their original JSON.
final class ExternalStorageConfig extends AdminRecord {
  /// Decodes AWS or Google Cloud bucket metadata.
  ExternalStorageConfig.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    final known = type == 'aws' || type == 'gcp';
    region = known ? readField<String>(json, 'region') : null;
    bucketName = known ? readField<String>(json, 'bucket_name') : null;
    accountId = type == 'aws' ? readField<String>(json, 'account_id') : null;
    projectNumber = type == 'gcp'
        ? readField<String>(json, 'project_number')
        : null;
  }

  /// Raw provider type.
  final String type;

  /// AWS account identifier.
  late final String? accountId;

  /// Google Cloud project number.
  late final String? projectNumber;

  /// Bucket name for known providers.
  late final String? bucketName;

  /// Bucket location for known providers.
  late final String? region;
}

/// Registration and availability status of a storage bucket.
final class ExternalStorageStatus extends AdminRecord {
  /// Reads pending, available, active, draining or future status.
  ExternalStorageStatus.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    final checked = const {'available', 'active', 'draining'}.contains(type);
    healthy = checked ? readField<bool>(json, 'healthy') : null;
    lastCheckedAt = checked
        ? DateTime.parse(readField<String>(json, 'last_checked_at'))
        : null;
    removalStarted = type == 'draining'
        ? readField<bool>(json, 'removal_started')
        : null;
  }

  /// Original state name.
  final String type;

  /// Result of the latest health check.
  late final bool? healthy;

  /// Time of the last check, if applicable.
  late final DateTime? lastCheckedAt;

  /// Whether removal has begun for a draining registration.
  late final bool? removalStarted;
}

/// Confirmation that a registration was deleted.
final class DeletedExternalStorage extends AdminRecord {
  /// Checks the named identifier and any historical alias.
  DeletedExternalStorage.fromJson(super.json)
    : externalStorageId = deletionId(json, 'external_storage_id'),
      super(type: 'external_storage_deleted');

  /// Registration ID.
  final String externalStorageId;

  /// Legacy spelling.
  String get id => externalStorageId;

  /// Deletion discriminator.
  String get type => 'external_storage_deleted';
}

/// A storage bucket in the organization's own cloud account.
final class ExternalStorage extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ExternalStorage.fromJson(Map<String, dynamic> json)
    : super(json, type: 'external_storage') {
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    displayName = readField<String?>(json, 'display_name');
    id = readField<String>(json, 'id');
    providerConfig = ExternalStorageConfig.fromJson(
      readField<Map<String, dynamic>>(json, 'provider_config'),
    );
    setupTemplateVersion = readField<String?>(json, 'setup_template_version');
    status = ExternalStorageStatus.fromJson(
      readField<Map<String, dynamic>>(json, 'status'),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
    userProfileId = readField<String?>(json, 'user_profile_id');
  }

  /// Created at.
  late final DateTime createdAt;

  /// Human-friendly display name.
  late final String? displayName;

  /// The External Storage ID, which starts with `estrg_`.
  late final String id;

  /// Provider config.
  late final ExternalStorageConfig providerConfig;

  /// The version of Anthropic's setup template whose IAM role names this storage was found to use at activation.
  late final String? setupTemplateVersion;

  /// Status.
  late final ExternalStorageStatus status;

  /// Wire discriminator.
  String get type => 'external_storage';

  /// Updated at.
  late final DateTime updatedAt;

  /// The user profile the storage is bound to, or null.
  late final String? userProfileId;
}
