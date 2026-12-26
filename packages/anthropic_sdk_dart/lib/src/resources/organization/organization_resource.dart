import '../../client/interceptor_chain.dart';
import '../../client/request_builder.dart';
import '../../models/organization/organization_records.dart';
import 'organization_access_resources.dart';
import 'organization_admin_settings.dart';
import 'organization_analytics_resource.dart';
import 'organization_claude_tag_resource.dart';
import 'organization_connectors_resource.dart';
import 'organization_external_keys_resource.dart';
import 'organization_external_storage_resource.dart';
import 'organization_federation_resource.dart';
import 'organization_google_controls_resource.dart';
import 'organization_plugins_resource.dart';
import 'organization_rbac_resources.dart';
import 'organization_service_accounts_resource.dart';
import 'organization_settings_resources.dart';
import 'organization_spend_resources.dart';
import 'organization_telemetry_destinations_resource.dart';
import 'organization_transport.dart';
import 'organization_webhooks_resource.dart';
import 'organization_workspaces_resource.dart';

/// Organization-scoped Claude Admin API operations.
///
/// Use an Admin API key or another credential with the documented scope.
final class OrganizationResource {
  /// Creates an organization resource on the shared client transport.
  OrganizationResource({
    required RequestBuilder requestBuilder,
    required InterceptorChain interceptorChain,
    void Function()? ensureNotClosed,
  }) : this._(
         OrganizationTransport(
           requestBuilder: requestBuilder,
           interceptorChain: interceptorChain,
           ensureNotClosed: ensureNotClosed,
         ),
       );

  OrganizationResource._(this._transport)
    : academy = OrganizationAcademyResource(_transport),
      managedSettings = OrganizationManagedSettingsResource(_transport),
      ipAllowlist = OrganizationIpAllowlistResource(_transport),
      projectTags = OrganizationProjectTagsResource(_transport),
      apiKeys = OrganizationApiKeysResource(_transport),
      connectors = OrganizationConnectorsResource(_transport),
      connectorRequests = OrganizationConnectorRequestsResource(_transport),
      connectorRequestBlocks = OrganizationConnectorRequestBlocksResource(
        _transport,
      ),
      externalStorage = OrganizationExternalStorageResource(_transport),
      googleDataControls = OrganizationGoogleDataControlsResource(_transport),
      invites = OrganizationInvitesResource(_transport),
      users = OrganizationUsersResource(_transport),
      workspaces = OrganizationWorkspacesResource(_transport),
      rateLimits = OrganizationRateLimitsResource(_transport),
      rbacGroups = OrganizationRbacGroupsResource(_transport),
      rbacRoles = OrganizationRbacRolesResource(_transport),
      spendLimits = OrganizationSpendLimitsResource(_transport),
      webhooks = OrganizationWebhooksResource(_transport),
      plugins = OrganizationPluginsResource(_transport),
      pluginMarketplaces = OrganizationPluginMarketplacesResource(_transport),
      claudeTag = OrganizationClaudeTagResource(_transport),
      telemetryDestinations = OrganizationTelemetryDestinationsResource(
        _transport,
      ),
      complianceSettings = OrganizationComplianceSettingsResource(_transport),
      federation = OrganizationFederationResource(_transport),
      serviceAccounts = OrganizationServiceAccountsResource(_transport),
      externalKeys = OrganizationExternalKeysResource(_transport),
      analytics = OrganizationAnalyticsResource(_transport);

  final OrganizationTransport _transport;

  /// Claude Academy enrollment progress.
  final OrganizationAcademyResource academy;

  /// Claude Code group settings and precedence.
  final OrganizationManagedSettingsResource managedSettings;

  /// Enterprise IP ranges and enforcement policy.
  final OrganizationIpAllowlistResource ipAllowlist;

  /// Claude project tag keys, values and assignments.
  final OrganizationProjectTagsResource projectTags;

  /// Installed connectors and access roles.
  final OrganizationConnectorsResource connectors;

  /// Directory connector requests and decisions.
  final OrganizationConnectorRequestsResource connectorRequests;

  /// Blocks on new connector requests.
  final OrganizationConnectorRequestBlocksResource connectorRequestBlocks;

  /// Customer-owned buckets.
  final OrganizationExternalStorageResource externalStorage;

  /// Encryption keys and storage for a verified Google Cloud project.
  final OrganizationGoogleDataControlsResource googleDataControls;

  /// API key metadata and lifecycle.
  final OrganizationApiKeysResource apiKeys;

  /// Organization invitations.
  final OrganizationInvitesResource invites;

  /// Organization membership.
  final OrganizationUsersResource users;

  /// Organization rate limits.
  final OrganizationRateLimitsResource rateLimits;

  /// Organization compliance settings.
  final OrganizationComplianceSettingsResource complianceSettings;

  /// Workload Identity Federation configuration.
  final OrganizationFederationResource federation;

  /// Service accounts and their workspace memberships.
  final OrganizationServiceAccountsResource serviceAccounts;

  /// Customer-managed encryption keys.
  final OrganizationExternalKeysResource externalKeys;

  /// Organization usage and cost reports.
  final OrganizationAnalyticsResource analytics;

  /// Role-based access groups and their members.
  final OrganizationRbacGroupsResource rbacGroups;

  /// Built-in and custom roles and permissions.
  final OrganizationRbacRolesResource rbacRoles;

  /// Configured and effective spend limits and increase requests.
  final OrganizationSpendLimitsResource spendLimits;

  /// Server-side OpenTelemetry destinations.
  final OrganizationTelemetryDestinationsResource telemetryDestinations;

  /// Claude Tag Slack settings and access bundles.
  final OrganizationClaudeTagResource claudeTag;

  /// Claude Enterprise plugin inventory and version management.
  final OrganizationPluginsResource plugins;

  /// Claude Enterprise marketplace inventory and validation.
  final OrganizationPluginMarketplacesResource pluginMarketplaces;

  /// Organization webhook subscriptions and signing secret rotation.
  final OrganizationWebhooksResource webhooks;

  /// Workspaces and workspace membership.
  final OrganizationWorkspacesResource workspaces;

  /// Retrieves the organization associated with the credential.
  Future<OrganizationInfo> retrieve({Future<void>? abortTrigger}) =>
      _transport.send(
        'GET',
        '/me',
        OrganizationInfo.fromJson,
        abortTrigger: abortTrigger,
      );
}
