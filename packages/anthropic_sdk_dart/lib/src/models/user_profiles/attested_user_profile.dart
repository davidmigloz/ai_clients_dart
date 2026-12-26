import '../../utils/admin_record.dart';
import 'current_user_profile.dart';

/// Writable policy evidence for approved platforms.
final class PolicyAttestationParams {
  /// Only for platforms approved to apply a policy definition themselves.
  const PolicyAttestationParams.policy() : eligibilityListId = null;

  /// Identify the eligibility list version in which the user was found.
  PolicyAttestationParams.list(String id) : eligibilityListId = id {
    if (id.trim().isEmpty) {
      throw ArgumentError('Provide an eligibility list ID');
    }
  }

  /// List version ID, or null when the platform applied the definition.
  final String? eligibilityListId;

  /// Encodes one attestation. Unspecified evidence cannot be sent.
  Map<String, dynamic> toJson() => {
    'type': eligibilityListId == null ? 'policy' : 'list',
    'eligibility_list_id': ?eligibilityListId,
  };
}

/// Recorded evidence. Responses can also contain unspecified or future types.
final class PolicyAttestation extends AdminRecord {
  /// Decodes recorded evidence.
  PolicyAttestation.fromJson(Map<String, dynamic> json)
    : type = switch (adminTag(json)) {
        'policy' => 'policy',
        'list' => 'list',
        _ => 'unspecified',
      },
      super(json) {
    eligibilityListId = type == 'list'
        ? readField<String>(json, 'eligibility_list_id')
        : null;
  }

  /// Unknown evidence counts as unspecified. The original tag survives in toJson().
  final String type;

  /// Matching list version for list evidence.
  late final String? eligibilityListId;
}

/// A current profile and the platform's recorded policy evidence.
final class AttestedUserProfile extends AdminRecord {
  /// Decodes the attestation-enabled response, preserving future fields.
  AttestedUserProfile.fromJson(Map<String, dynamic> json)
    : super(json, type: 'user_profile') {
    // The undated profile contract requires these even when name is null.
    readField<String?>(json, 'name');
    readField<String>(json, 'enforcement_status');
    final programs = readField<Map<String, dynamic>>(json, 'programs');
    readField<Map<String, dynamic>?>(programs, 'efs');
    final cyber = readField<Map<String, dynamic>?>(programs, 'cyber');
    if (cyber != null) readField<Map<String, dynamic>?>(cyber, 'requirements');
    final details = readField<Map<String, dynamic>>(
      json,
      'external_user_details',
    );
    for (final field in [
      'reference_id',
      'onboarded_at',
      'account_status',
      'entity_type',
      'country',
      'name_hash',
      'email_hash',
    ]) {
      readField<String?>(details, field);
    }
    for (final item in readField<List<dynamic>>(json, 'enforcement_actions')) {
      if (item is Map<String, dynamic> &&
          (item['type'] == 'ban' || item['type'] == 'restriction')) {
        readField<String?>(item, 'action');
        readField<String?>(item, 'expires_at');
      }
    }
    final evidence = readField<Map<String, dynamic>>(
      json,
      'policy_attestations',
    );
    policyAttestations = Map.unmodifiable({
      for (final key in evidence.keys)
        key: PolicyAttestation.fromJson(readField(evidence, key)),
    });
    profile = CurrentUserProfile.fromJson(toJson());
  }

  /// Current profile fields. Retrieve individually for full program status.
  late final CurrentUserProfile profile;

  /// Recorded evidence keyed by the published policy name.
  late final Map<String, PolicyAttestation> policyAttestations;
}

/// A page of profiles with evidence, including pages with no records.
final class AttestedUserProfilePage extends AdminRecord {
  /// Reads the continuation cursor and the profile records.
  AttestedUserProfilePage.fromJson(Map<String, dynamic> json) : super(json) {
    nextPage = readField<String?>(json, 'next_page');
    if (nextPage == '') {
      throw const FormatException('Empty user profile cursor');
    }
    data = List.unmodifiable(
      readField<List<dynamic>>(json, 'data').map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid user profile');
        }
        return AttestedUserProfile.fromJson(item);
      }),
    );
  }

  /// Current results with policy evidence.
  late final List<AttestedUserProfile> data;

  /// Pass back as page with the same filters. Null on the last page.
  late final String? nextPage;
}
