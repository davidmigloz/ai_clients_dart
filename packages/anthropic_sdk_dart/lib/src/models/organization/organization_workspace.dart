import 'package:meta/meta.dart';

import '../../utils/admin_record.dart';
import '../../utils/organization_parsing.dart';
import '../common/equality_helpers.dart';

/// Inference locations allowed by a workspace.
@immutable
final class AllowedInferenceGeos {
  /// All supported inference locations are allowed.
  static const unrestricted = AllowedInferenceGeos._(null);

  const AllowedInferenceGeos._(this.values);

  /// A specific list of allowed inference locations.
  AllowedInferenceGeos.only(List<String> values)
    : this._(List.unmodifiable(values));

  /// The specified locations, or null for unrestricted.
  final List<String>? values;

  /// Parses the wire union of a string constant or a list of geos.
  factory AllowedInferenceGeos.fromJson(Object? json) => switch (json) {
    'unrestricted' => unrestricted,
    final List<Object?> values => AllowedInferenceGeos.only(
      values.cast<String>(),
    ),
    _ => throw const FormatException('Invalid allowed_inference_geos'),
  };

  /// Converts to the workspace API's wire union.
  Object toJson() => values ?? 'unrestricted';

  @override
  bool operator ==(Object other) =>
      other is AllowedInferenceGeos && listsEqual(values, other.values);

  @override
  int get hashCode => listHash(values);

  @override
  String toString() => toJson().toString();
}

/// Storage and default inference locations for a workspace.
@immutable
final class WorkspaceDataResidency {
  /// Creates a residency value returned by the API.
  const WorkspaceDataResidency({
    required this.allowedInferenceGeos,
    required this.defaultInferenceGeo,
    required this.workspaceGeo,
  });

  /// Parses the configured residency fields.
  factory WorkspaceDataResidency.fromJson(Map<String, dynamic> json) =>
      WorkspaceDataResidency(
        allowedInferenceGeos: AllowedInferenceGeos.fromJson(
          json['allowed_inference_geos'],
        ),
        defaultInferenceGeo: requiredOrganizationField<String>(
          json,
          'default_inference_geo',
          'WorkspaceDataResidency',
        ),
        workspaceGeo: requiredOrganizationField<String>(
          json,
          'workspace_geo',
          'WorkspaceDataResidency',
        ),
      );

  /// The geos that can be selected for inference.
  final AllowedInferenceGeos allowedInferenceGeos;

  /// The inference geo used when a request omits it.
  final String defaultInferenceGeo;

  /// The immutable storage geo.
  final String workspaceGeo;

  /// Converts the response fields to JSON.
  Map<String, dynamic> toJson() => {
    'allowed_inference_geos': allowedInferenceGeos.toJson(),
    'default_inference_geo': defaultInferenceGeo,
    'workspace_geo': workspaceGeo,
  };

  @override
  bool operator ==(Object other) =>
      other is WorkspaceDataResidency &&
      allowedInferenceGeos == other.allowedInferenceGeos &&
      defaultInferenceGeo == other.defaultInferenceGeo &&
      workspaceGeo == other.workspaceGeo;

  @override
  int get hashCode =>
      Object.hash(allowedInferenceGeos, defaultInferenceGeo, workspaceGeo);
}

/// A workspace returned by the Admin API.
@immutable
final class OrganizationWorkspace {
  const OrganizationWorkspace._({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.archivedAt,
    required this.compartmentId,
    required this.displayColor,
    required this.dataResidency,
    required this.externalKeyId,
    required this.userProfileId,
    required this.tags,
    required this.inferenceDataPrivacy,
  });

  /// Parses current workspace metadata.
  factory OrganizationWorkspace.fromJson(Map<String, dynamic> json) {
    checkOrganizationType(json, 'workspace');
    const model = 'OrganizationWorkspace';
    final archived = requiredOrganizationField<String?>(
      json,
      'archived_at',
      model,
    );
    return OrganizationWorkspace._(
      id: requiredOrganizationField<String>(json, 'id', model),
      name: requiredOrganizationField<String>(json, 'name', model),
      createdAt: DateTime.parse(
        requiredOrganizationField<String>(json, 'created_at', model),
      ),
      archivedAt: archived == null ? null : DateTime.parse(archived),
      compartmentId: requiredOrganizationField<String>(
        json,
        'compartment_id',
        model,
      ),
      displayColor: requiredOrganizationField<String>(
        json,
        'display_color',
        model,
      ),
      dataResidency: WorkspaceDataResidency.fromJson(
        requiredOrganizationField<Map<String, dynamic>>(
          json,
          'data_residency',
          model,
        ),
      ),
      externalKeyId: requiredOrganizationField<String?>(
        json,
        'external_key_id',
        model,
      ),
      userProfileId: json['user_profile_id'] as String?,
      inferenceDataPrivacy: json.containsKey('inference_data_privacy')
          ? WorkspaceInferenceDataPrivacy.fromJson(
              readField(json, 'inference_data_privacy'),
            )
          : null,
      tags: Map<String, String>.unmodifiable(
        requiredOrganizationField<Map<String, dynamic>>(json, 'tags', model),
      ),
    );
  }

  /// The workspace ID.
  final String id;

  /// The display name.
  final String name;

  /// When the workspace was created.
  final DateTime createdAt;

  /// When the workspace was archived, if archived.
  final DateTime? archivedAt;

  /// The cloud compartment ID.
  final String compartmentId;

  /// The color shown in the Console.
  final String displayColor;

  /// The workspace storage and inference geos.
  final WorkspaceDataResidency dataResidency;

  /// The external encryption key, if configured.
  final String? externalKeyId;

  /// The linked user profile ID, if configured.
  final String? userProfileId;

  /// EFS controls when requested and available.
  final WorkspaceInferenceDataPrivacy? inferenceDataPrivacy;

  /// The workspace's tags.
  final Map<String, String> tags;

  /// Converts this workspace to JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': 'workspace',
    'name': name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'archived_at': archivedAt?.toUtc().toIso8601String(),
    'compartment_id': compartmentId,
    'display_color': displayColor,
    'data_residency': dataResidency.toJson(),
    'external_key_id': externalKeyId,
    'user_profile_id': userProfileId,
    'tags': tags,
    'inference_data_privacy': ?inferenceDataPrivacy?.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is OrganizationWorkspace && mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() => 'OrganizationWorkspace(id: $id, name: $name)';
}

/// Where to send retained data or transcript copies.
@immutable
final class WorkspaceStorageParams {
  /// Use the platform's internal policy.
  const WorkspaceStorageParams.internal()
    : type = 'internal',
      externalStorageId = null;

  /// Apply zero data retention for safeguards storage only.
  const WorkspaceStorageParams.none() : type = 'none', externalStorageId = null;

  /// Use a registered external storage resource.
  WorkspaceStorageParams.external(String id)
    : type = 'external',
      externalStorageId = id {
    if (id.trim().isEmpty) {
      throw ArgumentError('Provide an external storage ID');
    }
  }

  /// Storage selection.
  final String type;

  /// Storage registration when external.
  final String? externalStorageId;

  /// Encodes the storage selection.
  Map<String, dynamic> toJson() => {
    'type': type,
    'external_storage_id': ?externalStorageId,
  };
}

/// EFS settings. A missing member uses the default on creation and is left
/// unchanged on update. Changing storage can change retention.
@immutable
final class WorkspacePrivacyParams {
  /// Select individual settings.
  const WorkspacePrivacyParams({
    this.humanReview,
    this.safeguardsStorage,
    this.transcriptsStorage,
  });

  /// Disabling human review requires Anthropic's approval.
  final bool? humanReview;

  /// Storage for data retained by safeguards.
  final WorkspaceStorageParams? safeguardsStorage;

  /// Storage for copies of transcripts and cases.
  final WorkspaceStorageParams? transcriptsStorage;

  /// Includes only supplied members.
  Map<String, dynamic> toJson() {
    if (transcriptsStorage?.type == 'none') {
      throw ArgumentError('Use internal to stop retaining transcript copies');
    }
    if (humanReview == true && safeguardsStorage?.type == 'external') {
      throw ArgumentError(
        'Human review is incompatible with external safeguards storage',
      );
    }
    return {
      if (humanReview case final enabled?)
        'human_review': {'type': enabled ? 'enabled' : 'disabled'},
      'safeguards_storage': ?safeguardsStorage?.toJson(),
      'transcripts_storage': ?transcriptsStorage?.toJson(),
    };
  }
}

/// Reported workspace storage, including future variants.
final class WorkspaceStorage extends AdminRecord {
  /// Reads the deployment's storage selection.
  WorkspaceStorage.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    externalStorageId = type == 'external'
        ? readField<String>(json, 'external_storage_id')
        : null;
  }

  /// Storage discriminator.
  final String type;

  /// External registration when selected.
  late final String? externalStorageId;
}

/// Workspace privacy controls visible with the EFS beta.
final class WorkspaceInferenceDataPrivacy extends AdminRecord {
  /// Reads only available settings, preserving future fields.
  WorkspaceInferenceDataPrivacy.fromJson(Map<String, dynamic> json)
    : super(json) {
    humanReview = json.containsKey('human_review')
        ? adminTag(readField(json, 'human_review'))
        : null;
    safeguardsStorage = json.containsKey('safeguards_storage')
        ? WorkspaceStorage.fromJson(readField(json, 'safeguards_storage'))
        : null;
    transcriptsStorage = json.containsKey('transcripts_storage')
        ? WorkspaceStorage.fromJson(readField(json, 'transcripts_storage'))
        : null;
  }

  /// Enabled or disabled when the feature is present.
  late final String? humanReview;

  /// Storage for safeguards data.
  late final WorkspaceStorage? safeguardsStorage;

  /// Storage for transcript copies.
  late final WorkspaceStorage? transcriptsStorage;
}
