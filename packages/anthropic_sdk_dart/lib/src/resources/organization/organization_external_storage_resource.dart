import '../../models/organization/external_storage.dart';
import '../../models/organization/organization_page.dart';
import '../../utils/path_segment.dart';
import 'organization_transport.dart';

/// Admin API for external storage registrations.
final class OrganizationExternalStorageResource {
  /// Creates the resource on the organization transport.
  const OrganizationExternalStorageResource(this._transport);
  final OrganizationTransport _transport;

  /// Registers a bucket. Activation checks its configuration.
  Future<ExternalStorage> create({
    required ExternalStorageParams providerConfig,
    String? displayName,
    String? userProfileId,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/external_storage',
      ExternalStorage.fromJson,
      body: {
        'provider_config': providerConfig.toJson(),
        'display_name': ?displayName,
        'user_profile_id': ?userProfileId,
      },
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Lists registrations. An empty profile ID matches registrations without a profile.
  Future<OrganizationCursorPage<ExternalStorage>> list({
    String? page,
    int? limit,
    List<String>? userProfileIds,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    if (userProfileIds != null && userProfileIds.length > 10) {
      throw ArgumentError('At most ten user profile IDs');
    }
    return _transport.send(
      'GET',
      '/external_storage',
      (json) => OrganizationCursorPage.fromJson(json, ExternalStorage.fromJson),
      query: {
        'limit': ?limit?.toString(),
        'page': ?page,
        'user_profile_ids[]': ?userProfileIds,
      },
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Gets a registration and current health.
  Future<ExternalStorage> retrieve(
    String externalStorageId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/external_storage/${encodePathSegment(externalStorageId, 'externalStorageId')}',
      ExternalStorage.fromJson,
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Renames a registration or explicitly clears its name with null.
  Future<ExternalStorage> update(
    String externalStorageId, {
    required String? displayName,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/external_storage/${encodePathSegment(externalStorageId, 'externalStorageId')}',
      ExternalStorage.fromJson,
      body: {'display_name': displayName},
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Verifies a pending bucket. Other statuses return without a new check.
  Future<ExternalStorage> activate(
    String externalStorageId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'POST',
      '/external_storage/${encodePathSegment(externalStorageId, 'externalStorageId')}/activate',
      ExternalStorage.fromJson,
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Deletes a registration when permitted by attachment and workspace policy.
  ///
  /// On draining storage even an HTTP 400 can start irreversible removal.
  /// Call [retrieve] and inspect `status.removalStarted` before retrying.
  /// If true, delete again later to finish.
  Future<DeletedExternalStorage> delete(
    String externalStorageId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'DELETE',
      '/external_storage/${encodePathSegment(externalStorageId, 'externalStorageId')}',
      DeletedExternalStorage.fromJson,
      requiredBeta: 'efs-2026-10-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}
