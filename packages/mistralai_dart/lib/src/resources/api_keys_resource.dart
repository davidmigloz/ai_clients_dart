import 'base_resource.dart';
import 'platform_resource.dart';

/// Workspace API key lifecycle operations.
class ApiKeysResource extends ResourceBase with PlatformResource {
  /// Creates an [ApiKeysResource].
  ApiKeysResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Permanently revokes the workspace API key authenticating this request.
  Future<void> selfRevoke() => requestPlatform(
    'POST',
    '/v1/api-keys/self-revoke',
    (_) {},
    redactErrorBody: true,
  );
}
