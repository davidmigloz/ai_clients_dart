import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;

import '../auth/request_auth.dart';
import '../errors/response_error.dart';
import '../models/organization/google_data_controls.dart';
import '../models/organization/organization_page.dart';
import '../models/user_profiles/eligibility_list.dart';
import '../utils/google_diagnostics.dart';
import '../utils/path_segment.dart';
import 'base_resource.dart';
import 'user_profiles_resource.dart';

/// Restricted profile operations with independent beta selectors.
extension ProfileControls on CurrentUserProfilesResource {
  /// Attestation policy lists for approved platforms.
  EligibilityListsResource get eligibilityLists =>
      EligibilityListsResource._(this);

  /// End customer controls for Claude on Google Cloud Agent Platform.
  ProfileGoogleDataControlsResource get googleDataControls =>
      ProfileGoogleDataControlsResource._(this);
}

const _google = [
  'user-profiles-2026-09-04',
  'google-managed-data-controls-2026-09-01',
];
const _eligibility = ['platform-efs-attestation-2026-11-05'];

Future<http.Response> _request(
  ResourceBase resource,
  String path,
  List<String> requiredBetas,
  List<String> betas,
  String? workspaceId,
  Future<void>? abortTrigger, {
  Map<String, dynamic>? query,
  Map<String, dynamic>? body,
  bool binary = false,
}) {
  resource.ensureNotClosed?.call();
  final builder = resource.requestBuilder;
  final headers = builder.buildHeaders(betas: betas, workspaceId: workspaceId);
  final features = {
    for (final value
        in headers['anthropic-beta']?.split(',') ?? const <String>[])
      if (value.trim().isNotEmpty &&
          !RegExp(r'^user-profiles-\d{4}-\d{2}-\d{2}$').hasMatch(value.trim()))
        value.trim(),
    ...requiredBetas,
  };
  headers['anthropic-beta'] = features.join(',');
  final request =
      http.Request(
          body == null ? 'GET' : 'POST',
          builder.buildUrl('/v1/user_profiles/$path', queryParams: query),
        )
        ..followRedirects = false
        ..headers.addAll(headers);
  if (binary) {
    request.headers.remove('content-type');
    request.headers['accept'] = 'application/octet-stream';
  }
  if (body != null) request.body = jsonEncode(body);
  return resource.interceptorChain.execute(
    request,
    abortTrigger: abortTrigger,
    redirectErrorMessage: 'Unexpected profile redirect',
  );
}

GoogleProfileDataControls _decodeGoogle(http.Response response) =>
    decodeApiJsonResponse(response, (json) {
      sanitizeGoogleDiagnostics(json, responseCredentialValues(response));
      return GoogleProfileDataControls.fromJson(json);
    }, utf8Body: true);

/// Workspace-aware profile data controls.
final class ProfileGoogleDataControlsResource {
  const ProfileGoogleDataControlsResource._(this._resource);
  final ResourceBase _resource;
  String _path(String id) =>
      "${encodePathSegment(id, 'userProfileId')}/providers/google/data_controls";

  /// Reads configured and effective regional controls.
  Future<GoogleProfileDataControls> retrieve(
    String userProfileId, {
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) async => _decodeGoogle(
    await _request(
      _resource,
      _path(userProfileId),
      _google,
      betas,
      workspaceId,
      abortTrigger,
    ),
  );

  /// Updates just the supplied controls and region assignments.
  Future<GoogleProfileDataControls> update(
    String userProfileId,
    GoogleDataControlsUpdate changes, {
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) async => _decodeGoogle(
    await _request(
      _resource,
      _path(userProfileId),
      _google,
      betas,
      workspaceId,
      abortTrigger,
      body: changes.toJson(),
    ),
  );
}

/// Lists used by approved platforms for policy attestations.
final class EligibilityListsResource {
  const EligibilityListsResource._(this._resource);
  final ResourceBase _resource;
  String _path(String id) =>
      "eligibility_lists/${encodePathSegment(id, 'eligibilityListId')}";

  /// Lists versions of a policy, newest first.
  Future<OrganizationCursorPage<EligibilityList>> list({
    required String policy,
    String? page,
    int? limit,
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) async => decodeApiJsonResponse(
    await _request(
      _resource,
      'eligibility_lists',
      _eligibility,
      betas,
      workspaceId,
      abortTrigger,
      query: {'policy': policy, 'page': ?page, 'limit': ?limit?.toString()},
    ),
    (json) => OrganizationCursorPage.fromJson(json, EligibilityList.fromJson),
    utf8Body: true,
  );

  /// Retrieves one version's file metadata.
  Future<EligibilityList> retrieve(
    String eligibilityListId, {
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) async => decodeApiJsonResponse(
    await _request(
      _resource,
      _path(eligibilityListId),
      _eligibility,
      betas,
      workspaceId,
      abortTrigger,
    ),
    EligibilityList.fromJson,
    utf8Body: true,
  );

  /// Downloads the original bytes. Supply [expected] to reject length or
  /// SHA-256 mismatches before using the file.
  Future<Uint8List> content(
    String eligibilityListId, {
    EligibilityListFile? expected,
    List<String> betas = const [],
    String? workspaceId,
    Future<void>? abortTrigger,
  }) async {
    final response = await _request(
      _resource,
      '${_path(eligibilityListId)}/content',
      _eligibility,
      betas,
      workspaceId,
      abortTrigger,
      binary: true,
    );
    final bytes = response.bodyBytes;
    if (expected != null &&
        (bytes.length != expected.sizeBytes ||
            crypto.sha256.convert(bytes).toString() != expected.sha256)) {
      throw const FormatException('Eligibility list size or digest mismatch');
    }
    return bytes;
  }
}
