part of 'user_profiles_resource.dart';

/// Additional profile APIs without changing existing GA method signatures.
extension CurrentProfileActions on CurrentUserProfilesResource {
  /// Record policy evidence on approved platforms.
  UserProfileAttestationsResource get attestations =>
      UserProfileAttestationsResource._(this);

  /// Create a short-lived Verification Portal link on Claude Platform on AWS.
  /// Use createActionUrl on the direct Claude API.
  Future<EnrollmentUrl> createEnrollmentUrl(
    String userProfileId, {
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) => _send(
    'POST',
    (json) {
      if (json['type'] != 'enrollment_url') {
        throw const FormatException('Expected enrollment URL');
      }
      return EnrollmentUrl.fromJson(json);
    },
    profileId: userProfileId,
    subpath: '/enrollment_url',
    betas: betas,
    workspaceId: workspaceId,
    abortTrigger: abortTrigger,
  );
}

/// Restricted attestation beta using the current user profile contract.
final class UserProfileAttestationsResource {
  const UserProfileAttestationsResource._(this._current);
  final CurrentUserProfilesResource _current;

  /// Creates a new profile with evidence. A null value records nothing.
  Future<AttestedUserProfile> create(
    CreateCurrentUserProfileRequest request, {
    required Map<String, PolicyAttestationParams?> policyAttestations,
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) => _current._send(
    'POST',
    AttestedUserProfile.fromJson,
    body: () => _body(request.toJson(), policyAttestations),
    attestations: true,
    betas: betas,
    workspaceId: workspaceId,
    abortTrigger: abortTrigger,
  );

  /// Merges evidence by policy key. Null withdraws a policy. Omission retains it.
  Future<AttestedUserProfile> update(
    String userProfileId, {
    required Map<String, PolicyAttestationParams?> policyAttestations,
    UpdateCurrentUserProfileRequest? request,
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) => _current._send(
    'POST',
    AttestedUserProfile.fromJson,
    profileId: userProfileId,
    body: () => _body(request?.toJson() ?? {}, policyAttestations),
    attestations: true,
    betas: betas,
    workspaceId: workspaceId,
    abortTrigger: abortTrigger,
  );

  /// Gets recorded evidence and the full program status.
  Future<AttestedUserProfile> retrieve(
    String userProfileId, {
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) => _current._send(
    'GET',
    AttestedUserProfile.fromJson,
    profileId: userProfileId,
    attestations: true,
    betas: betas,
    workspaceId: workspaceId,
    abortTrigger: abortTrigger,
  );

  /// Lists evidence. Retrieve one profile to check its EFS program status.
  Future<AttestedUserProfilePage> list({
    int? limit,
    String? page,
    UserProfileListOrder? order,
    UserProfileListOrderBy? orderBy,
    List<UserProfileEnforcementStatus>? enforcementStatuses,
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) => _current._send(
    'GET',
    AttestedUserProfilePage.fromJson,
    query: () => {
      ..._listQuery(limit, page, order, orderBy),
      if (enforcementStatuses != null)
        'enforcement_status[]': enforcementStatuses.map(_filterStatus).toList(),
    },
    attestations: true,
    betas: betas,
    workspaceId: workspaceId,
    abortTrigger: abortTrigger,
  );

  Map<String, dynamic> _body(
    Map<String, dynamic> request,
    Map<String, PolicyAttestationParams?> evidence,
  ) => {
    ...request,
    'policy_attestations': evidence.map(
      (key, value) => MapEntry(key, value?.toJson()),
    ),
  };
}
