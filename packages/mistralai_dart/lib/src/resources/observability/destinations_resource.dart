import '../../models/observability/destinations.dart';
import '../base_resource.dart';
import '../platform_resource.dart';

/// Manages external OTLP destinations. Header values are write-only.
class DestinationsResource extends ResourceBase with PlatformResource {
  /// Creates the destination manager.
  DestinationsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _path = '/v1/observability/destinations';
  String _one(String id) => '$_path/${Uri.encodeComponent(id)}';

  /// Lists export destinations in the caller's scope.
  Future<DestinationsResponse> list({int? page, int? pageSize, String? q}) =>
      requestPlatform(
        'GET',
        _path,
        (json) => DestinationsResponse.fromJson(json! as Map<String, dynamic>),
        query: {
          'page': ?page?.toString(),
          'page_size': ?pageSize?.toString(),
          'q': ?q,
        },
        redactErrorBody: true,
      );

  /// Configures a destination, optionally with secret headers.
  Future<ObservabilityDestination> create({
    required CreateDestinationRequest request,
  }) => requestPlatform(
    'POST',
    _path,
    _decode,
    body: request.toJson(),
    redactErrorBody: true,
  );

  /// Reads a destination without its header values.
  Future<ObservabilityDestination> get({required String destinationId}) =>
      requestPlatform(
        'GET',
        _one(destinationId),
        _decode,
        redactErrorBody: true,
      );

  /// Replaces destination settings.
  Future<ObservabilityDestination> update({
    required String destinationId,
    required UpdateDestinationRequest request,
  }) => requestPlatform(
    'PUT',
    _one(destinationId),
    _decode,
    body: request.toJson(),
    redactErrorBody: true,
  );

  /// Removes an export destination.
  Future<void> delete({required String destinationId}) => requestPlatform(
    'DELETE',
    _one(destinationId),
    (_) {},
    redactErrorBody: true,
  );

  ObservabilityDestination _decode(Object? json) =>
      ObservabilityDestination.fromJson(json! as Map<String, dynamic>);
}
