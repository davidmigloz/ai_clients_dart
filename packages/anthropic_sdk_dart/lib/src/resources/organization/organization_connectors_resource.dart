import '../../models/organization/organization_connectors.dart';
import '../../models/organization/organization_page.dart';
import '../../utils/path_segment.dart';
import 'organization_transport.dart';

/// Read installed Enterprise connectors by installation ID.
final class OrganizationConnectorsResource {
  /// Creates the resource on the organization transport.
  const OrganizationConnectorsResource(this._transport);
  final OrganizationTransport _transport;

  /// Lists installations, including custom connectors.
  Future<OrganizationCursorPage<Connector>> list({
    String? organizationId,
    String? page,
    int? limit,
    ConnectorInstallationSource? installationSource,
    List<String>? directoryConnectorIds,
    bool? enabled,
    String? createdAtGte,
    String? createdAtGt,
    String? createdAtLte,
    String? createdAtLt,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connectors',
      (json) => OrganizationCursorPage.fromJson(json, Connector.fromJson),
      query: {
        'organization_id': ?organizationId,
        'page': ?page,
        'limit': ?limit?.toString(),
        'installation_source': ?installationSource?.name,
        'directory_connector_ids[]': ?directoryConnectorIds,
        'enabled': ?enabled?.toString(),
        'created_at[gte]': ?createdAtGte,
        'created_at[gt]': ?createdAtGt,
        'created_at[lte]': ?createdAtLte,
        'created_at[lt]': ?createdAtLt,
      },
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Reads an installation by its connector ID.
  Future<Connector> retrieve(
    String connectorId, {
    String? organizationId,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connectors/${encodePathSegment(connectorId, 'connectorId')}',
      Connector.fromJson,
      query: {'organization_id': ?organizationId},
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Lists roles and the permissions they confer for this installation.
  Future<OrganizationCursorPage<ConnectorRbacRole>> listRbacRoles(
    String connectorId, {
    String? organizationId,
    String? page,
    int? limit,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connectors/${encodePathSegment(connectorId, 'connectorId')}/rbac_roles',
      (json) =>
          OrganizationCursorPage.fromJson(json, ConnectorRbacRole.fromJson),
      query: {
        'organization_id': ?organizationId,
        'page': ?page,
        'limit': ?limit?.toString(),
      },
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

/// Enterprise request decisions use directory IDs. Reads can lag writes.
final class OrganizationConnectorRequestsResource {
  /// Creates the resource on the organization transport.
  const OrganizationConnectorRequestsResource(this._transport);
  final OrganizationTransport _transport;

  /// Lists decisions. Repeat filters on each page and deduplicate changing requests.
  Future<OrganizationCursorPage<ConnectorRequest>> list({
    String? organizationId,
    String? page,
    int? limit,
    List<ConnectorRequestStatus>? status,
    List<String>? actorIds,
    List<String>? directoryConnectorIds,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connector_requests',
      (json) =>
          OrganizationCursorPage.fromJson(json, ConnectorRequest.fromJson),
      query: {
        'organization_id': ?organizationId,
        'page': ?page,
        'limit': ?limit?.toString(),
        'status[]': ?status?.map((e) => e.name).toList(),
        'actor_ids[]': ?actorIds,
        'directory_connector_ids[]': ?directoryConnectorIds,
      },
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Reads a request by directory ID.
  Future<ConnectorRequest> retrieve(
    String directoryConnectorId, {
    String? organizationId,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connector_requests/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}',
      ConnectorRequest.fromJson,
      query: {'organization_id': ?organizationId},
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Lists requesters, optionally filtered by actor or resolution.
  Future<OrganizationCursorPage<ConnectorRequestRequester>> listRequesters(
    String directoryConnectorId, {
    String? organizationId,
    String? page,
    int? limit,
    List<ConnectorRequestStatus>? status,
    List<String>? actorIds,
    List<String>? resolutionIds,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connector_requests/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}/requesters',
      (json) => OrganizationCursorPage.fromJson(
        json,
        ConnectorRequestRequester.fromJson,
      ),
      query: {
        'organization_id': ?organizationId,
        'page': ?page,
        'limit': ?limit?.toString(),
        'status[]': ?status?.map((e) => e.name).toList(),
        'actor_ids[]': ?actorIds,
        'resolution_ids[]': ?resolutionIds,
      },
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Enables the installation, approves all pending members and removes a block.
  /// A 503 can leave partial changes. With `block_not_removed`, only removing
  /// the block remains.
  Future<ConnectorRequest> approve(
    String directoryConnectorId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    _checkWriteScope(_transport);
    return _transport.send(
      'POST',
      '/connector_requests/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}/approve',
      ConnectorRequest.fromJson,
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Denies all pending members. Pass block to prevent new requests as well.
  /// Denials persist on HTTP 503 even if the block was not recorded.
  Future<ConnectorRequest> deny(
    String directoryConnectorId, {
    bool? block,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    _checkWriteScope(_transport);
    return _transport.send(
      'POST',
      '/connector_requests/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}/deny',
      ConnectorRequest.fromJson,
      body: {'block': ?block},
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

/// Manage blocks on requests for a directory connector.
final class OrganizationConnectorRequestBlocksResource {
  /// Creates the resource on the organization transport.
  const OrganizationConnectorRequestBlocksResource(this._transport);
  final OrganizationTransport _transport;

  /// Lists active blocks.
  Future<OrganizationCursorPage<ConnectorRequestBlock>> list({
    String? organizationId,
    String? page,
    int? limit,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connector_request_blocks',
      (json) =>
          OrganizationCursorPage.fromJson(json, ConnectorRequestBlock.fromJson),
      query: {
        'organization_id': ?organizationId,
        'page': ?page,
        'limit': ?limit?.toString(),
      },
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Looks up a block by directory ID.
  Future<ConnectorRequestBlock> retrieve(
    String directoryConnectorId, {
    String? organizationId,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    return _transport.send(
      'GET',
      '/connector_request_blocks/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}',
      ConnectorRequestBlock.fromJson,
      query: {'organization_id': ?organizationId},
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Denies every pending member and blocks new requests. A block on an
  /// installed connector takes effect once it is removed. HTTP 503 with
  /// `block_not_recorded` leaves denials in place without the block.
  Future<ConnectorRequestBlock> create(
    String directoryConnectorId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    _checkWriteScope(_transport);
    return _transport.send(
      'POST',
      '/connector_request_blocks/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}',
      ConnectorRequestBlock.fromJson,
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }

  /// Permits new requests without approving existing requests.
  Future<ConnectorRequestBlockDeletedResponse> delete(
    String directoryConnectorId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    _checkWriteScope(_transport);
    return _transport.send(
      'DELETE',
      '/connector_request_blocks/${encodePathSegment(directoryConnectorId, 'directoryConnectorId')}',
      ConnectorRequestBlockDeletedResponse.fromJson,
      requiredBeta: 'ce-connectors-2026-09-16',
      beta: betas.isEmpty ? null : betas.join(','),
      abortTrigger: abortTrigger,
    );
  }
}

// A read selector cannot scope a mutation. Reject it instead of silently
// performing the operation against the key's own organization.
void _checkWriteScope(OrganizationTransport transport) {
  final config = transport.requestBuilder.config;
  if (config.defaultQueryParams.containsKey('organization_id') ||
      Uri.parse(
        config.baseUrl,
      ).queryParametersAll.containsKey('organization_id')) {
    throw ArgumentError(
      'Connector writes require a client without an organization_id query parameter',
    );
  }
}
