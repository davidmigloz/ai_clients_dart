import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import 'online_evaluation.dart';

void _validateDestination({
  required String name,
  required String slug,
  required String endpoint,
  required List<PipelineConfigSelector> selectors,
  required String protocol,
  required Map<String, String>? headers,
}) {
  if (!const {'grpc', 'http/protobuf', 'http/json'}.contains(protocol)) {
    throw ArgumentError('Invalid OTLP protocol.');
  }
  if (name.isEmpty ||
      name.runes.length > 200 ||
      endpoint.isEmpty ||
      endpoint.runes.length > 1000 ||
      slug.length > 240 ||
      !RegExp(r'^[a-z0-9][a-z0-9_-]*$').hasMatch(slug)) {
    throw ArgumentError('Invalid destination name, endpoint or slug.');
  }
  if (selectors.isEmpty) {
    throw ArgumentError('At least one selector is required.');
  }
  if (headers != null &&
      (headers.length > 32 ||
          headers.values.any(
            (v) =>
                v.isEmpty ||
                v.length > 4096 ||
                v.codeUnits.any((c) => c < 32 || c > 126),
          ))) {
    throw ArgumentError('Invalid destination headers.');
  }
}

/// Creates an OTLP export destination. Header values are sensitive and are sent
/// only on writes.
@immutable
class CreateDestinationRequest {
  /// Creates a [CreateDestinationRequest].
  const CreateDestinationRequest({
    required this.name,
    required this.slug,
    required this.selectors,
    this.sampling,
    required this.protocol,
    this.insecure,
    required this.endpoint,
    this.enabled,
    this.workspaceId,
    this.headers,
  });

  /// Name.
  final String name;

  /// Slug.
  final String slug;

  /// Selectors.
  final List<PipelineConfigSelector> selectors;

  /// Sampling.
  final PipelineConfigSampling? sampling;

  /// Transport protocol, one of `grpc`, `http/protobuf`, or `http/json`.
  final String protocol;

  /// Insecure.
  final bool? insecure;

  /// Endpoint.
  final String endpoint;

  /// Enabled.
  final bool? enabled;

  /// Workspace id.
  final String? workspaceId;

  /// Headers.
  final Map<String, String>? headers;

  /// Decodes a complete API payload.
  factory CreateDestinationRequest.fromJson(Map<String, dynamic> json) {
    if (json['name'] == null) {
      throw const FormatException('CreateDestinationRequest: missing name');
    }
    if (json['slug'] == null) {
      throw const FormatException('CreateDestinationRequest: missing slug');
    }
    if (json['selectors'] == null) {
      throw const FormatException(
        'CreateDestinationRequest: missing selectors',
      );
    }
    if (json['protocol'] == null) {
      throw const FormatException('CreateDestinationRequest: missing protocol');
    }
    if (json['endpoint'] == null) {
      throw const FormatException('CreateDestinationRequest: missing endpoint');
    }
    return CreateDestinationRequest(
      name: json['name'] as String,
      slug: json['slug'] as String,
      selectors: (json['selectors'] as List)
          .map(
            (item) =>
                PipelineConfigSelector.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      sampling: json['sampling'] == null
          ? null
          : PipelineConfigSampling.fromJson(
              json['sampling'] as Map<String, dynamic>,
            ),
      protocol: json['protocol'] as String,
      insecure: json['insecure'] == null ? null : json['insecure'] as bool,
      endpoint: json['endpoint'] as String,
      enabled: json['enabled'] == null ? null : json['enabled'] as bool,
      workspaceId: json['workspace_id'] == null
          ? null
          : json['workspace_id'] as String,
      headers: json['headers'] == null
          ? null
          : (json['headers'] as Map).cast<String, String>(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    _validateDestination(
      name: name,
      slug: slug,
      endpoint: endpoint,
      selectors: selectors,
      protocol: protocol,
      headers: headers,
    );
    return {
      'name': name,
      'slug': slug,
      'selectors': selectors.map((item) => item.toJson()).toList(),
      'sampling': ?sampling?.toJson(),
      'protocol': protocol,
      'insecure': ?insecure,
      'endpoint': endpoint,
      'enabled': ?enabled,
      'workspace_id': ?workspaceId,
      'headers': ?headers,
    };
  }

  /// Creates a copy with the supplied values.
  CreateDestinationRequest copyWith({
    String? name,
    String? slug,
    List<PipelineConfigSelector>? selectors,
    Object? sampling = unsetCopyWithValue,
    String? protocol,
    Object? insecure = unsetCopyWithValue,
    String? endpoint,
    Object? enabled = unsetCopyWithValue,
    Object? workspaceId = unsetCopyWithValue,
    Object? headers = unsetCopyWithValue,
  }) => CreateDestinationRequest(
    name: name ?? this.name,
    slug: slug ?? this.slug,
    selectors: selectors ?? this.selectors,
    sampling: sampling == unsetCopyWithValue
        ? this.sampling
        : sampling as PipelineConfigSampling?,
    protocol: protocol ?? this.protocol,
    insecure: insecure == unsetCopyWithValue
        ? this.insecure
        : insecure as bool?,
    endpoint: endpoint ?? this.endpoint,
    enabled: enabled == unsetCopyWithValue ? this.enabled : enabled as bool?,
    workspaceId: workspaceId == unsetCopyWithValue
        ? this.workspaceId
        : workspaceId as String?,
    headers: headers == unsetCopyWithValue
        ? this.headers
        : headers as Map<String, String>?,
  );

  @override
  bool operator ==(Object other) =>
      other is CreateDestinationRequest &&
      name == other.name &&
      slug == other.slug &&
      valuesDeepEqual(selectors, other.selectors) &&
      sampling == other.sampling &&
      protocol == other.protocol &&
      insecure == other.insecure &&
      endpoint == other.endpoint &&
      enabled == other.enabled &&
      workspaceId == other.workspaceId &&
      valuesDeepEqual(headers, other.headers);

  @override
  int get hashCode => Object.hashAll([
    name,
    slug,
    valueDeepHashCode(selectors),
    sampling,
    protocol,
    insecure,
    endpoint,
    enabled,
    workspaceId,
    valueDeepHashCode(headers),
  ]);

  @override
  String toString() =>
      'CreateDestinationRequest('
      'nameLength: ${name.length}, '
      'slugLength: ${slug.length}, '
      'selectors: ${selectors.length}, '
      'hasSampling: ${sampling != null}, '
      'protocol: $protocol, '
      'insecure: $insecure, '
      'endpointLength: ${endpoint.length}, '
      'enabled: $enabled, '
      'hasWorkspaceId: ${workspaceId != null}, '
      'headers: ${headers?.length})';
}

/// Replaces export settings for an OTLP destination. Omitted or empty headers
/// preserve stored values unless protocol, endpoint or insecure changes.
/// Supply nonempty headers to replace all values, or set [clearHeaders]
/// to send explicit null and remove them.
@immutable
class UpdateDestinationRequest {
  /// Creates a [UpdateDestinationRequest].
  const UpdateDestinationRequest({
    required this.name,
    required this.slug,
    required this.selectors,
    this.sampling,
    required this.protocol,
    required this.insecure,
    required this.endpoint,
    required this.enabled,
    this.headers,
    this.clearHeaders = false,
  });

  /// Name.
  final String name;

  /// Slug.
  final String slug;

  /// Selectors.
  final List<PipelineConfigSelector> selectors;

  /// Sampling.
  final PipelineConfigSampling? sampling;

  /// Transport protocol, one of `grpc`, `http/protobuf`, or `http/json`.
  final String protocol;

  /// Insecure.
  final bool insecure;

  /// Endpoint.
  final String endpoint;

  /// Enabled.
  final bool enabled;

  /// Explicitly remove all stored headers.
  final bool clearHeaders;

  /// Replacement header values.
  final Map<String, String>? headers;

  /// Decodes a complete API payload.
  factory UpdateDestinationRequest.fromJson(Map<String, dynamic> json) {
    if (json['name'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing name');
    }
    if (json['slug'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing slug');
    }
    if (json['selectors'] == null) {
      throw const FormatException(
        'UpdateDestinationRequest: missing selectors',
      );
    }
    if (json['protocol'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing protocol');
    }
    if (json['insecure'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing insecure');
    }
    if (json['endpoint'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing endpoint');
    }
    if (json['enabled'] == null) {
      throw const FormatException('UpdateDestinationRequest: missing enabled');
    }
    return UpdateDestinationRequest(
      name: json['name'] as String,
      slug: json['slug'] as String,
      selectors: (json['selectors'] as List)
          .map(
            (item) =>
                PipelineConfigSelector.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      sampling: json['sampling'] == null
          ? null
          : PipelineConfigSampling.fromJson(
              json['sampling'] as Map<String, dynamic>,
            ),
      protocol: json['protocol'] as String,
      insecure: json['insecure'] as bool,
      endpoint: json['endpoint'] as String,
      enabled: json['enabled'] as bool,
      clearHeaders: json.containsKey('headers') && json['headers'] == null,
      headers: json['headers'] == null
          ? null
          : (json['headers'] as Map).cast<String, String>(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    if (clearHeaders && headers != null) {
      throw ArgumentError('Choose headers or clearHeaders.');
    }
    _validateDestination(
      name: name,
      slug: slug,
      endpoint: endpoint,
      selectors: selectors,
      protocol: protocol,
      headers: headers,
    );
    return {
      'name': name,
      'slug': slug,
      'selectors': selectors.map((item) => item.toJson()).toList(),
      'sampling': ?sampling?.toJson(),
      'protocol': protocol,
      'insecure': insecure,
      'endpoint': endpoint,
      'enabled': enabled,
      if (clearHeaders || headers != null) 'headers': headers,
    };
  }

  /// Creates a copy with the supplied values.
  UpdateDestinationRequest copyWith({
    String? name,
    String? slug,
    List<PipelineConfigSelector>? selectors,
    Object? sampling = unsetCopyWithValue,
    String? protocol,
    bool? insecure,
    String? endpoint,
    bool? enabled,
    bool? clearHeaders,
    Object? headers = unsetCopyWithValue,
  }) => UpdateDestinationRequest(
    name: name ?? this.name,
    slug: slug ?? this.slug,
    selectors: selectors ?? this.selectors,
    sampling: sampling == unsetCopyWithValue
        ? this.sampling
        : sampling as PipelineConfigSampling?,
    protocol: protocol ?? this.protocol,
    insecure: insecure ?? this.insecure,
    endpoint: endpoint ?? this.endpoint,
    enabled: enabled ?? this.enabled,
    clearHeaders:
        clearHeaders ??
        (headers == unsetCopyWithValue ? this.clearHeaders : headers == null),
    headers: headers == unsetCopyWithValue
        ? (clearHeaders == true ? null : this.headers)
        : headers as Map<String, String>?,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateDestinationRequest &&
      name == other.name &&
      slug == other.slug &&
      valuesDeepEqual(selectors, other.selectors) &&
      sampling == other.sampling &&
      protocol == other.protocol &&
      insecure == other.insecure &&
      endpoint == other.endpoint &&
      enabled == other.enabled &&
      clearHeaders == other.clearHeaders &&
      valuesDeepEqual(headers, other.headers);

  @override
  int get hashCode => Object.hashAll([
    name,
    slug,
    valueDeepHashCode(selectors),
    sampling,
    protocol,
    insecure,
    endpoint,
    enabled,
    clearHeaders,
    valueDeepHashCode(headers),
  ]);

  @override
  String toString() =>
      'UpdateDestinationRequest('
      'nameLength: ${name.length}, '
      'slugLength: ${slug.length}, '
      'selectors: ${selectors.length}, '
      'hasSampling: ${sampling != null}, '
      'protocol: $protocol, '
      'insecure: $insecure, '
      'endpointLength: ${endpoint.length}, '
      'enabled: $enabled, '
      'clearHeaders: $clearHeaders, '
      'headers: ${headers?.length})';
}

/// An OTLP export destination, with header names only.
@immutable
class ObservabilityDestination {
  /// Creates a [ObservabilityDestination].
  const ObservabilityDestination({
    required this.name,
    required this.slug,
    required this.selectors,
    required this.sampling,
    required this.protocol,
    required this.insecure,
    required this.endpoint,
    required this.enabled,
    required this.id,
    required this.workspaceId,
    required this.headerNames,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Name.
  final String name;

  /// Slug.
  final String slug;

  /// Selectors.
  final List<PipelineConfigSelector> selectors;

  /// Sampling.
  final PipelineConfigSampling? sampling;

  /// Transport protocol, one of `grpc`, `http/protobuf`, or `http/json`.
  final String protocol;

  /// Insecure.
  final bool insecure;

  /// Endpoint.
  final String endpoint;

  /// Enabled.
  final bool enabled;

  /// Id.
  final String id;

  /// Workspace id.
  final String workspaceId;

  /// Header names.
  final List<String> headerNames;

  /// Created at.
  final String createdAt;

  /// Updated at.
  final String updatedAt;

  /// Decodes a complete API payload.
  factory ObservabilityDestination.fromJson(Map<String, dynamic> json) {
    if (json['name'] == null) {
      throw const FormatException('ObservabilityDestination: missing name');
    }
    if (json['slug'] == null) {
      throw const FormatException('ObservabilityDestination: missing slug');
    }
    if (json['selectors'] == null) {
      throw const FormatException(
        'ObservabilityDestination: missing selectors',
      );
    }
    if (!json.containsKey('sampling')) {
      throw const FormatException('ObservabilityDestination: missing sampling');
    }
    if (json['protocol'] == null) {
      throw const FormatException('ObservabilityDestination: missing protocol');
    }
    if (json['insecure'] == null) {
      throw const FormatException('ObservabilityDestination: missing insecure');
    }
    if (json['endpoint'] == null) {
      throw const FormatException('ObservabilityDestination: missing endpoint');
    }
    if (json['enabled'] == null) {
      throw const FormatException('ObservabilityDestination: missing enabled');
    }
    if (json['id'] == null) {
      throw const FormatException('ObservabilityDestination: missing id');
    }
    if (json['workspace_id'] == null) {
      throw const FormatException(
        'ObservabilityDestination: missing workspace_id',
      );
    }
    if (json['header_names'] == null) {
      throw const FormatException(
        'ObservabilityDestination: missing header_names',
      );
    }
    if (json['created_at'] == null) {
      throw const FormatException(
        'ObservabilityDestination: missing created_at',
      );
    }
    if (json['updated_at'] == null) {
      throw const FormatException(
        'ObservabilityDestination: missing updated_at',
      );
    }
    return ObservabilityDestination(
      name: json['name'] as String,
      slug: json['slug'] as String,
      selectors: (json['selectors'] as List)
          .map(
            (item) =>
                PipelineConfigSelector.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      sampling: json['sampling'] == null
          ? null
          : PipelineConfigSampling.fromJson(
              json['sampling'] as Map<String, dynamic>,
            ),
      protocol: json['protocol'] as String,
      insecure: json['insecure'] as bool,
      endpoint: json['endpoint'] as String,
      enabled: json['enabled'] as bool,
      id: json['id'] as String,
      workspaceId: json['workspace_id'] as String,
      headerNames: (json['header_names'] as List).cast<String>(),
      createdAt: json['created_at'] as String,
      updatedAt: json['updated_at'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slug': slug,
      'selectors': selectors.map((item) => item.toJson()).toList(),
      'sampling': sampling?.toJson(),
      'protocol': protocol,
      'insecure': insecure,
      'endpoint': endpoint,
      'enabled': enabled,
      'id': id,
      'workspace_id': workspaceId,
      'header_names': headerNames,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  /// Creates a copy with the supplied values.
  ObservabilityDestination copyWith({
    String? name,
    String? slug,
    List<PipelineConfigSelector>? selectors,
    Object? sampling = unsetCopyWithValue,
    String? protocol,
    bool? insecure,
    String? endpoint,
    bool? enabled,
    String? id,
    String? workspaceId,
    List<String>? headerNames,
    String? createdAt,
    String? updatedAt,
  }) => ObservabilityDestination(
    name: name ?? this.name,
    slug: slug ?? this.slug,
    selectors: selectors ?? this.selectors,
    sampling: sampling == unsetCopyWithValue
        ? this.sampling
        : sampling as PipelineConfigSampling?,
    protocol: protocol ?? this.protocol,
    insecure: insecure ?? this.insecure,
    endpoint: endpoint ?? this.endpoint,
    enabled: enabled ?? this.enabled,
    id: id ?? this.id,
    workspaceId: workspaceId ?? this.workspaceId,
    headerNames: headerNames ?? this.headerNames,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is ObservabilityDestination &&
      name == other.name &&
      slug == other.slug &&
      valuesDeepEqual(selectors, other.selectors) &&
      sampling == other.sampling &&
      protocol == other.protocol &&
      insecure == other.insecure &&
      endpoint == other.endpoint &&
      enabled == other.enabled &&
      id == other.id &&
      workspaceId == other.workspaceId &&
      valuesDeepEqual(headerNames, other.headerNames) &&
      createdAt == other.createdAt &&
      updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hashAll([
    name,
    slug,
    valueDeepHashCode(selectors),
    sampling,
    protocol,
    insecure,
    endpoint,
    enabled,
    id,
    workspaceId,
    valueDeepHashCode(headerNames),
    createdAt,
    updatedAt,
  ]);

  @override
  String toString() =>
      'ObservabilityDestination('
      'nameLength: ${name.length}, '
      'slugLength: ${slug.length}, '
      'selectors: ${selectors.length}, '
      'hasSampling: ${sampling != null}, '
      'protocol: $protocol, '
      'insecure: $insecure, '
      'endpointLength: ${endpoint.length}, '
      'enabled: $enabled, '
      'id: $id, '
      'workspaceId: $workspaceId, '
      'headerNames: ${headerNames.length}, '
      'createdAt: $createdAt, '
      'updatedAt: $updatedAt)';
}

/// Destination Page.
@immutable
class DestinationPage {
  /// Creates a [DestinationPage].
  const DestinationPage({
    this.results,
    required this.count,
    this.next,
    this.previous,
  });

  /// Results.
  final List<ObservabilityDestination>? results;

  /// Count.
  final int count;

  /// Next.
  final String? next;

  /// Previous.
  final String? previous;

  /// Decodes a complete API payload.
  factory DestinationPage.fromJson(Map<String, dynamic> json) {
    if (json['count'] == null) {
      throw const FormatException('DestinationPage: missing count');
    }
    return DestinationPage(
      results: json['results'] == null
          ? null
          : (json['results'] as List)
                .map(
                  (item) => ObservabilityDestination.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList(),
      count: json['count'] as int,
      next: json['next'] == null ? null : json['next'] as String,
      previous: json['previous'] == null ? null : json['previous'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'results': ?results?.map((item) => item.toJson()).toList(),
      'count': count,
      'next': ?next,
      'previous': ?previous,
    };
  }

  /// Creates a copy with the supplied values.
  DestinationPage copyWith({
    Object? results = unsetCopyWithValue,
    int? count,
    Object? next = unsetCopyWithValue,
    Object? previous = unsetCopyWithValue,
  }) => DestinationPage(
    results: results == unsetCopyWithValue
        ? this.results
        : results as List<ObservabilityDestination>?,
    count: count ?? this.count,
    next: next == unsetCopyWithValue ? this.next : next as String?,
    previous: previous == unsetCopyWithValue
        ? this.previous
        : previous as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is DestinationPage &&
      valuesDeepEqual(results, other.results) &&
      count == other.count &&
      next == other.next &&
      previous == other.previous;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(results), count, next, previous]);

  @override
  String toString() =>
      'DestinationPage('
      'results: ${results?.length}, '
      'count: $count, '
      'hasNext: ${next != null}, '
      'hasPrevious: ${previous != null})';
}

/// Destinations Response.
@immutable
class DestinationsResponse {
  /// Creates a [DestinationsResponse].
  const DestinationsResponse({required this.destinations, required this.scope});

  /// Destinations.
  final DestinationPage destinations;

  /// Scope.
  final String scope;

  /// Decodes a complete API payload.
  factory DestinationsResponse.fromJson(Map<String, dynamic> json) {
    if (json['destinations'] == null) {
      throw const FormatException('DestinationsResponse: missing destinations');
    }
    if (json['scope'] == null) {
      throw const FormatException('DestinationsResponse: missing scope');
    }
    return DestinationsResponse(
      destinations: DestinationPage.fromJson(
        json['destinations'] as Map<String, dynamic>,
      ),
      scope: json['scope'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'destinations': destinations.toJson(), 'scope': scope};
  }

  /// Creates a copy with the supplied values.
  DestinationsResponse copyWith({
    DestinationPage? destinations,
    String? scope,
  }) => DestinationsResponse(
    destinations: destinations ?? this.destinations,
    scope: scope ?? this.scope,
  );

  @override
  bool operator ==(Object other) =>
      other is DestinationsResponse &&
      destinations == other.destinations &&
      scope == other.scope;

  @override
  int get hashCode => Object.hashAll([destinations, scope]);

  @override
  String toString() =>
      'DestinationsResponse('
      'destinations: ${destinations.count}, '
      'scope: $scope)';
}
