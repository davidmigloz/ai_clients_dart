import '../../utils/admin_record.dart';

/// Who created, updated, or resolved a connector record.
final class ConnectorActor extends AdminRecord {
  /// Reads a member, API key, system service or unknown future actor.
  ConnectorActor.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    final user = type == 'user_actor';
    userId = user ? readField<String>(json, 'user_id') : null;
    emailAddress = user ? readField<String?>(json, 'email_address') : null;
    name = user ? readField<String?>(json, 'name') : null;
    apiKeyId = type == 'api_actor'
        ? readField<String>(json, 'api_key_id')
        : null;
    service = type == 'system_actor'
        ? readField<String?>(json, 'service')
        : null;
  }

  /// Raw actor kind.
  final String type;

  /// Member identifier.
  late final String? userId;

  /// Member email when available.
  late final String? emailAddress;

  /// Member name when available.
  late final String? name;

  /// API key identifier.
  late final String? apiKeyId;

  /// Internal service name, if available.
  late final String? service;
}

/// Filter by how an installed connector was added.
enum ConnectorInstallationSource {
  /// A manually configured connector.
  custom,

  /// Installed from the directory.
  directory,
}

/// Filter connector requests by resolution.
enum ConnectorRequestStatus {
  /// Request approved.
  approved,

  /// Request denied.
  denied,

  /// Awaiting review.
  pending,
}

/// Directory Connector returned by the Admin API.
final class DirectoryConnector extends AdminRecord {
  /// Decodes a server response and retains future fields.
  DirectoryConnector.fromJson(Map<String, dynamic> json)
    : super(json, type: 'directory_connector') {
    description = readField<String?>(json, 'description');
    directoryUrl = readField<String?>(json, 'directory_url');
    id = readField<String>(json, 'id');
    name = readField<String?>(json, 'name');
    url = readField<String?>(json, 'url');
  }

  /// The listing's one-line description. Null when the listing gives none, or once delisted.
  late final String? description;

  /// The listing's page in the connector directory on claude.ai. Null when the listing has no page yet, or once delisted.
  late final String? directoryUrl;

  /// Tagged ID of the directory listing (`mcpd_` prefix).
  late final String id;

  /// Name.
  late final String? name;

  /// Wire discriminator.
  String get type => 'directory_connector';

  /// Connector URL when available.
  late final String? url;
}

/// The most that members may allow for one tool, set by an owner.
final class ConnectorToolPolicy extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorToolPolicy.fromJson(Map<String, dynamic> json) : super(json) {
    maxPermission = readField<String>(json, 'max_permission');
    toolName = readField<String>(json, 'tool_name');
  }

  /// Max permission.
  late final String maxPermission;

  /// The tool's name, or `*` for the connector-wide default.
  late final String toolName;
}

/// A remote MCP server the organization has added.
final class Connector extends AdminRecord {
  /// Decodes a server response and retains future fields.
  Connector.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector') {
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    createdBy = readField<Object?>(json, 'created_by') != null
        ? ConnectorActor.fromJson(
            readField<Map<String, dynamic>>(json, 'created_by'),
          )
        : null;
    directoryConnector = readField<Object?>(json, 'directory_connector') != null
        ? DirectoryConnector.fromJson(
            readField<Map<String, dynamic>>(json, 'directory_connector'),
          )
        : null;
    enabled = readField<bool>(json, 'enabled');
    id = readField<String>(json, 'id');
    installationSource = readField<String>(json, 'installation_source');
    managedAuth = readField<bool>(json, 'managed_auth');
    name = readField<String?>(json, 'name');
    toolPolicies = List.unmodifiable(
      readField<List<dynamic>>(
        json,
        'tool_policies',
      ).map((e) => ConnectorToolPolicy.fromJson(e as Map<String, dynamic>)),
    );
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
    updatedBy = readField<Object?>(json, 'updated_by') != null
        ? ConnectorActor.fromJson(
            readField<Map<String, dynamic>>(json, 'updated_by'),
          )
        : null;
    url = readField<String?>(json, 'url');
  }

  /// When the organization added the connector.
  late final DateTime createdAt;

  /// Created by.
  late final ConnectorActor? createdBy;

  /// The directory listing the connector was added from. Null for a custom connector.
  late final DirectoryConnector? directoryConnector;

  /// False exactly when `tool_policies` has a `*` entry of `blocked`.
  late final bool enabled;

  /// Tagged ID of the connector (`mcpsrv_` prefix).
  late final String id;

  /// `directory` when added from a directory listing, otherwise `custom`.
  late final String installationSource;

  /// Whether managed sign-in through the organization's identity provider is on.
  late final bool managedAuth;

  /// Display name. Null when it cannot currently be read.
  late final String? name;

  /// The most the owner lets members allow for each tool.
  late final List<ConnectorToolPolicy> toolPolicies;

  /// Wire discriminator.
  String get type => 'connector';

  /// When the connector's name, URL or other settings last changed.
  late final DateTime updatedAt;

  /// Who last changed the connector's own settings. Null until someone has, or when the last change was Anthropic's.
  late final ConnectorActor? updatedBy;

  /// Connector URL when available.
  late final String? url;
}

/// One of the organization's RBAC Roles paired with what it grants for the connector.
final class ConnectorRbacRole extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorRbacRole.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector_rbac_role') {
    connectorId = readField<String>(json, 'connector_id');
    grantedVia = readField<String?>(json, 'granted_via');
    permission = readField<String>(json, 'permission');
    rbacRoleId = readField<String>(json, 'rbac_role_id');
  }

  /// Tagged ID of the connector (`mcpsrv_` prefix).
  late final String connectorId;

  /// Granted via.
  late final String? grantedVia;

  /// Permission.
  late final String permission;

  /// Tagged ID of the RBAC Role (`rbac_role_` prefix), as the RBAC Roles endpoints list it.
  late final String rbacRoleId;

  /// Wire discriminator.
  String get type => 'connector_rbac_role';
}

/// The requests the organization's current members made for one directory connector, gathered into one object.
final class ConnectorRequest extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorRequest.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector_request') {
    blocked = readField<bool>(json, 'blocked');
    connectorId = readField<String?>(json, 'connector_id');
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    directoryConnector = DirectoryConnector.fromJson(
      readField<Map<String, dynamic>>(json, 'directory_connector'),
    );
    latestRequestedAt = DateTime.parse(
      readField<String>(json, 'latest_requested_at'),
    );
    resolutionId = readField<String?>(json, 'resolution_id');
    resolvedAt = readField<Object?>(json, 'resolved_at') != null
        ? DateTime.parse(readField<String>(json, 'resolved_at'))
        : null;
    resolvedBy = readField<Object?>(json, 'resolved_by') != null
        ? ConnectorActor.fromJson(
            readField<Map<String, dynamic>>(json, 'resolved_by'),
          )
        : null;
    status = readField<String>(json, 'status');
  }

  /// Whether a Connector Request Block is set on the connector, so that members cannot ask for it.
  late final bool blocked;

  /// ID of the organization's Connector for this listing (prefixed `mcpsrv_`), however it was added.
  late final String? connectorId;

  /// When the earliest of its current requesters asked.
  late final DateTime createdAt;

  /// The directory connector the members asked for.
  late final DirectoryConnector directoryConnector;

  /// When a member most recently asked.
  late final DateTime latestRequestedAt;

  /// Identifies the decision that `status` reports (prefixed `rsln_`). The same on every requester that decision answered.
  late final String? resolutionId;

  /// When the decision that `status` reports was made. Null while `pending`.
  late final DateTime? resolvedAt;

  /// Resolved by.
  late final ConnectorActor? resolvedBy;

  /// Status.
  late final String status;

  /// Wire discriminator.
  String get type => 'connector_request';
}

/// One member's request for the connector, listed under its Connector Request.
final class ConnectorRequestRequester extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorRequestRequester.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector_request_requester') {
    actor = ConnectorActor.fromJson(
      readField<Map<String, dynamic>>(json, 'actor'),
    );
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    directoryConnectorId = readField<String>(json, 'directory_connector_id');
    resolutionId = readField<String?>(json, 'resolution_id');
    resolvedAt = readField<Object?>(json, 'resolved_at') != null
        ? DateTime.parse(readField<String>(json, 'resolved_at'))
        : null;
    resolvedBy = readField<Object?>(json, 'resolved_by') != null
        ? ConnectorActor.fromJson(
            readField<Map<String, dynamic>>(json, 'resolved_by'),
          )
        : null;
    status = readField<String>(json, 'status');
  }

  /// The member who asked, as a `user_actor`.
  late final ConnectorActor actor;

  /// When the member asked.
  late final DateTime createdAt;

  /// The Connector Request associated with this directory ID (prefixed `mcpd_`).
  late final String directoryConnectorId;

  /// Resolution id.
  late final String? resolutionId;

  /// When this request was decided. Null while `pending`.
  late final DateTime? resolvedAt;

  /// Who decided this request, as on a Connector Request's `resolved_by`, and null in the same cases.
  late final ConnectorActor? resolvedBy;

  /// `pending` until this request is decided, then `approved` or `denied`.
  late final String status;

  /// Wire discriminator.
  String get type => 'connector_request_requester';
}

/// Stops the organization's members from asking for one directory connector.
final class ConnectorRequestBlock extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorRequestBlock.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector_request_block') {
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    directoryConnector = DirectoryConnector.fromJson(
      readField<Map<String, dynamic>>(json, 'directory_connector'),
    );
  }

  /// When the block was last set.
  late final DateTime createdAt;

  /// The blocked directory connector.
  late final DirectoryConnector directoryConnector;

  /// Wire discriminator.
  String get type => 'connector_request_block';
}

/// Connector Request Block Deleted Response returned by the Admin API.
final class ConnectorRequestBlockDeletedResponse extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ConnectorRequestBlockDeletedResponse.fromJson(Map<String, dynamic> json)
    : super(json, type: 'connector_request_block_deleted') {
    directoryConnectorId = readField<String>(json, 'directory_connector_id');
  }

  /// The directory connector whose block was removed (prefixed `mcpd_`).
  late final String directoryConnectorId;

  /// Wire discriminator.
  String get type => 'connector_request_block_deleted';
}
