import '../../models/organization/google_data_controls.dart';
import '../../utils/google_diagnostics.dart';
import '../../utils/path_segment.dart';
import 'organization_transport.dart';

/// Project-level data controls for Claude on Google Cloud Agent Platform.
final class OrganizationGoogleDataControlsResource {
  /// Creates the resource on the organization transport.
  const OrganizationGoogleDataControlsResource(this._transport);
  final OrganizationTransport _transport;

  /// Reads regional configuration for a verified project.
  Future<GoogleProjectDataControls> retrieve(
    String projectNumber, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/providers/google/projects/${encodePathSegment(projectNumber, 'projectNumber')}/data_controls',
      GoogleProjectDataControls.fromJson,
      sanitizeResponseDiagnostics: sanitizeGoogleDiagnostics,
      requiredBeta: 'google-managed-data-controls-2026-09-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Changes selected controls or regions for a verified project.
  ///
  /// Only one organization may enable controls at once. Use an OAuth token
  /// with `org:admin` or an organization-scoped user or service account key
  /// with a sufficient role. An Admin API key gets HTTP 403.
  Future<GoogleProjectDataControls> update(
    String projectNumber,
    GoogleDataControlsUpdate changes, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    final body = changes.toJson();
    if (body case {'cmek': {'external_key_ids': null}}) {
      throw ArgumentError('A null key map is only valid for a profile');
    }
    return _transport.send(
      'POST',
      '/providers/google/projects/${encodePathSegment(projectNumber, 'projectNumber')}/data_controls',
      GoogleProjectDataControls.fromJson,
      body: body,
      sanitizeResponseDiagnostics: sanitizeGoogleDiagnostics,
      requiredBeta: 'google-managed-data-controls-2026-09-01',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}
