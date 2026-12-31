import 'base_resource.dart';
import 'cloud_path.dart';
import 'platform_resource.dart';

/// Updates secrets for managed deployments. Use only from a trusted backend.
final class WorkspaceSecretsResource extends ResourceBase
    with PlatformResource {
  /// Creates a workspace secrets resource.
  WorkspaceSecretsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Sets or replaces a workspace secret. Supply the value as a string,
  /// including for a JSON-encoded registry configuration.
  Future<void> put({
    required String workspaceId,
    required String name,
    required String value,
  }) => requestPlatform(
    'PUT',
    '/v1/secrets/workspaces/${cloudSegment(workspaceId)}/${cloudSegment(name)}',
    (_) {},
    body: {'value': value},
    redactErrorBody: true,
  );
}
