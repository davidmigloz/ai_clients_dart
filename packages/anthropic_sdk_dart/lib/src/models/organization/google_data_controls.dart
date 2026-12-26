import '../../utils/admin_record.dart';
import '../common/equality_helpers.dart';

/// Customer-managed encryption key settings by region.
final class GoogleCmekParams {
  /// Enable the control. Null entries remove region assignments.
  GoogleCmekParams.enabled({Map<String, String?>? externalKeyIds})
    : _data = deepUnmodifiableMap({
        'type': 'enabled',
        'external_key_ids': ?externalKeyIds,
      });

  /// Send an explicit null key map. Only profile updates accept this form.
  /// Use individual null entries to remove specific regional assignments.
  const GoogleCmekParams.profileNullKeyMap()
    : _data = const {'type': 'enabled', 'external_key_ids': null};

  /// Disable this control.
  const GoogleCmekParams.disabled() : _data = const {'type': 'disabled'};
  final Map<String, dynamic> _data;

  /// Encodes the update.
  Map<String, dynamic> toJson() => Map.of(_data);
}

/// Customer-owned storage by region.
final class GoogleStorageParams {
  /// Enable the control. Null entries remove region assignments.
  GoogleStorageParams.enabled({Map<String, GoogleBucketReference?>? buckets})
    : _data = deepUnmodifiableMap({
        'type': 'enabled',
        'buckets': ?buckets?.map((k, v) => MapEntry(k, v?.toJson())),
      });

  /// Disable this control.
  const GoogleStorageParams.disabled() : _data = const {'type': 'disabled'};
  final Map<String, dynamic> _data;

  /// Encodes the update.
  Map<String, dynamic> toJson() => Map.of(_data);
}

/// Change only the specified Google Cloud data controls.
final class GoogleDataControlsUpdate {
  /// At least one control must be given.
  GoogleDataControlsUpdate({
    GoogleCmekParams? cmek,
    GoogleStorageParams? storage,
  }) : _data = deepUnmodifiableMap({
         'cmek': ?cmek?.toJson(),
         'storage': ?storage?.toJson(),
       }) {
    if (_data.isEmpty) {
      throw ArgumentError('Provide cmek or storage');
    }
  }
  final Map<String, dynamic> _data;

  /// Serializes only selected control updates.
  Map<String, dynamic> toJson() => Map.of(_data);
}

/// A Cloud Storage bucket, named by the project that holds it and by its own name.
final class GoogleBucketReference extends AdminRecord {
  /// References a bucket in a Google Cloud project.
  GoogleBucketReference({
    required String projectNumber,
    required String bucketName,
  }) : this.fromJson({
         'project_number': projectNumber,
         'bucket_name': bucketName,
       });

  /// Decodes a server response and retains future fields.
  GoogleBucketReference.fromJson(Map<String, dynamic> json) : super(json) {
    projectNumber = readField<String>(json, 'project_number');
    bucketName = readField<String>(json, 'bucket_name');
  }

  /// The number of the Google Cloud project that holds the bucket, in decimal.
  late final String projectNumber;

  /// The bucket's Cloud Storage name.
  late final String bucketName;
}

/// The bucket configured for a region.
final class GoogleStorageBucket extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleStorageBucket.fromJson(Map<String, dynamic> json) : super(json) {
    projectNumber = readField<String>(json, 'project_number');
    bucketName = readField<String>(json, 'bucket_name');
    projectId = readField<String?>(json, 'project_id');
    kmsKeyName = readField<String?>(json, 'kms_key_name');
    location = readField<String?>(json, 'location');
  }

  /// The number of the Google Cloud project that holds the bucket, in decimal.
  late final String projectNumber;

  /// The bucket's Cloud Storage name.
  late final String bucketName;

  /// The ID of the project that holds the bucket.
  late final String? projectId;

  /// The resource name of the Cloud KMS key that the bucket encrypts objects under by default.
  late final String? kmsKeyName;

  /// The bucket's location, as Cloud Storage reports it.
  late final String? location;
}

/// A key that a region has retired.
final class GoogleRetiredKey extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleRetiredKey.fromJson(Map<String, dynamic> json) : super(json) {
    externalKeyId = readField<String>(json, 'external_key_id');
    region = readField<String>(json, 'region');
    expiresAt = DateTime.parse(readField<String>(json, 'expires_at'));
  }

  /// The ID of the retired External Key (`ekey_...`).
  late final String externalKeyId;

  /// The code of the region that retired the key.
  late final String region;

  /// When this entry is removed, in RFC 3339 format.
  late final DateTime expiresAt;
}

/// A bucket that a region has retired.
final class GoogleRetiredBucket extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleRetiredBucket.fromJson(Map<String, dynamic> json) : super(json) {
    projectNumber = readField<String>(json, 'project_number');
    bucketName = readField<String>(json, 'bucket_name');
    region = readField<String>(json, 'region');
    expiresAt = DateTime.parse(readField<String>(json, 'expires_at'));
  }

  /// The number of the Google Cloud project that holds the bucket, in decimal.
  late final String projectNumber;

  /// The bucket's Cloud Storage name.
  late final String bucketName;

  /// The code of the region that retired the bucket.
  late final String region;

  /// When this entry is removed, in RFC 3339 format.
  late final DateTime expiresAt;
}

/// One check that a verification attempt failed.
final class GoogleStorageFailedCheck extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleStorageFailedCheck.fromJson(Map<String, dynamic> json) : super(json) {
    check = readField<String>(json, 'check');
    role = readField<String?>(json, 'role');
    message = readField<String>(json, 'message');
  }

  /// Which check failed, such as `label_mismatch` or `grant_mismatch`.
  late final String check;

  /// On a check about one of the accounts that Anthropic uses to reach the bucket, that account's kind of access, such as `ingest`.
  late final String? role;

  /// What failed and, where the end customer can fix it, what to change.
  late final String message;
}

Map<String, T> _regions<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) parse,
) => Map.unmodifiable(
  readField<Map<String, dynamic>>(json, key).map(
    (region, data) => MapEntry(region, parse(data as Map<String, dynamic>)),
  ),
);
List<T> _items<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic>) parse,
) => List.unmodifiable(
  readField<List<dynamic>>(
    json,
    key,
  ).map((item) => parse(item as Map<String, dynamic>)),
);
const _states = {'not_configured', 'pending', 'active', 'failed', 'suspended'};

/// Effective encryption key and validation status for a region.
final class GoogleCmekRegion extends AdminRecord {
  /// Retains unknown lifecycle states.
  GoogleCmekRegion.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    effectiveExternalKeyId = _states.contains(type)
        ? readField<String?>(json, 'effective_external_key_id')
        : null;
    validatedAt = type == 'active'
        ? DateTime.parse(readField<String>(json, 'validated_at'))
        : null;
    lastCheckedAt = type == 'active'
        ? switch (readField<String?>(json, 'last_checked_at')) {
            final String t => DateTime.parse(t),
            null => null,
          }
        : null;
    error = switch (type) {
      'active' || 'pending' => readField<String?>(json, 'error'),
      'failed' => readField<String>(json, 'error'),
      _ => null,
    };
  }

  /// Raw lifecycle state.
  final String type;

  /// Effective key while validation proceeds.
  late final String? effectiveExternalKeyId;

  /// Validation time for an active region.
  late final DateTime? validatedAt;

  /// Last health check if known.
  late final DateTime? lastCheckedAt;

  /// Validation error if supplied.
  late final String? error;
}

/// Effective bucket and validation results for a region.
final class GoogleStorageRegion extends AdminRecord {
  /// Retains unknown lifecycle states.
  GoogleStorageRegion.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    effectiveBucket = _states.contains(type)
        ? switch (readField<Map<String, dynamic>?>(json, 'effective_bucket')) {
            final Map<String, dynamic> data => GoogleBucketReference.fromJson(
              data,
            ),
            null => null,
          }
        : null;
    validatedAt = type == 'active'
        ? DateTime.parse(readField<String>(json, 'validated_at'))
        : null;
    failedChecks = const {'active', 'failed', 'pending'}.contains(type)
        ? _items(json, 'failed_checks', GoogleStorageFailedCheck.fromJson)
        : null;
  }

  /// Raw lifecycle state.
  final String type;

  /// Bucket currently in use, if any.
  late final GoogleBucketReference? effectiveBucket;

  /// Validation time for an active region.
  late final DateTime? validatedAt;

  /// Individual failed checks when available.
  late final List<GoogleStorageFailedCheck>? failedChecks;
}

/// Encryption configuration and effective regional state.
final class GoogleCmekControl extends AdminRecord {
  /// Reads active configuration and retired keys even when disabled.
  GoogleCmekControl.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    externalKeyIds = type == 'enabled'
        ? Map<String, String>.unmodifiable(
            readField<Map<String, dynamic>>(json, 'external_key_ids'),
          )
        : null;
    status = type == 'enabled'
        ? _regions(json, 'status', GoogleCmekRegion.fromJson)
        : null;
    retiredKeys = const {'enabled', 'disabled'}.contains(type)
        ? _items(json, 'retired_keys', GoogleRetiredKey.fromJson)
        : null;
  }

  /// Raw control state.
  final String type;

  /// Configured keys by region.
  late final Map<String, String>? externalKeyIds;

  /// Effective state by region.
  late final Map<String, GoogleCmekRegion>? status;

  /// Retired keys and their expiration times.
  late final List<GoogleRetiredKey>? retiredKeys;
}

/// Storage configuration and effective regional state.
final class GoogleStorageControl extends AdminRecord {
  /// Reads active configuration and retired buckets even when disabled.
  GoogleStorageControl.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    buckets = type == 'enabled'
        ? _regions(json, 'buckets', GoogleStorageBucket.fromJson)
        : null;
    status = type == 'enabled'
        ? _regions(json, 'status', GoogleStorageRegion.fromJson)
        : null;
    retiredBuckets = const {'enabled', 'disabled'}.contains(type)
        ? _items(json, 'retired_buckets', GoogleRetiredBucket.fromJson)
        : null;
  }

  /// Raw control state.
  final String type;

  /// Configured buckets by region.
  late final Map<String, GoogleStorageBucket>? buckets;

  /// Effective state by region.
  late final Map<String, GoogleStorageRegion>? status;

  /// Retired buckets and their expiration times.
  late final List<GoogleRetiredBucket>? retiredBuckets;
}

/// A Google Cloud project's encryption key and storage bucket settings for Claude on Google Cloud's Agent Platform.
final class GoogleProjectDataControls extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleProjectDataControls.fromJson(Map<String, dynamic> json)
    : super(json, type: 'google_managed_project_data_controls') {
    cmek = GoogleCmekControl.fromJson(
      readField<Map<String, dynamic>>(json, 'cmek'),
    );
    projectNumber = readField<String>(json, 'project_number');
    storage = GoogleStorageControl.fromJson(
      readField<Map<String, dynamic>>(json, 'storage'),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// The encryption key in your Google Cloud KMS that is set for each region.
  late final GoogleCmekControl cmek;

  /// The number of the Google Cloud project that these controls belong to, in decimal.
  late final String projectNumber;

  /// Your Cloud Storage bucket that is set for each region.
  late final GoogleStorageControl storage;

  /// Wire discriminator.
  String get type => 'google_managed_project_data_controls';

  /// When an update last changed a control, or a region's status last changed, in RFC 3339 format.
  late final DateTime updatedAt;
}

/// A user profile's encryption key and storage bucket settings for Claude on Google Cloud's Agent Platform.
final class GoogleProfileDataControls extends AdminRecord {
  /// Decodes a server response and retains future fields.
  GoogleProfileDataControls.fromJson(Map<String, dynamic> json)
    : super(json, type: 'google_managed_data_controls') {
    userProfileId = readField<String>(json, 'user_profile_id');
    cmek = GoogleCmekControl.fromJson(
      readField<Map<String, dynamic>>(json, 'cmek'),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
    storage = GoogleStorageControl.fromJson(
      readField<Map<String, dynamic>>(json, 'storage'),
    );
    bucketLabelValue = readField<String>(json, 'bucket_label_value');
  }

  /// Wire discriminator.
  String get type => 'google_managed_data_controls';

  /// The ID of the user profile that these controls belong to (`uprof_...`).
  late final String userProfileId;

  /// The encryption key in the end customer's Google Cloud KMS that is set for each region.
  late final GoogleCmekControl cmek;

  /// When an update last changed a control, or a region's status last changed, in RFC 3339 format.
  late final DateTime updatedAt;

  /// The end customer's Cloud Storage bucket that is set for each region.
  late final GoogleStorageControl storage;

  /// The label value that every bucket set up for this profile must have.
  late final String bucketLabelValue;
}
