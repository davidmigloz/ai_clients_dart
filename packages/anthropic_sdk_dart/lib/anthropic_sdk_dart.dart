/// Anthropic API client for Dart.
///
/// Provides type-safe access to Claude models via the Anthropic API.
///
/// ## Getting Started
///
/// ```dart
/// import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
///
/// final client = AnthropicClient(
///   config: AnthropicConfig(
///     authProvider: ApiKeyProvider('your-api-key'),
///   ),
/// );
///
/// // Use client.messages, client.models, etc.
///
/// client.close();
/// ```
///
/// ## Environment Configuration
///
/// ```dart
/// final client = AnthropicClient.fromEnvironment();
/// // Uses ANTHROPIC_API_KEY environment variable
/// ```
library;

// Authentication
export 'src/auth/auth_provider.dart'
    show
        ApiKeyCredentials,
        ApiKeyProvider,
        AuthCredentials,
        AuthProvider,
        BearerTokenCredentials,
        BearerTokenProvider,
        NoAuthCredentials,
        NoAuthProvider;
export 'src/auth/workload_identity.dart'
    show WorkloadIdentityAccessToken, WorkloadIdentityTokenExchange;

// Client
export 'src/client/anthropic_client.dart' show AnthropicClient;
export 'src/client/config.dart' show AnthropicConfig, RetryPolicy;

// Errors
export 'src/errors/exceptions.dart'
    show
        AbortedException,
        AbortionStage,
        AnthropicException,
        ApiException,
        AuthenticationException,
        RateLimitException,
        RequestMetadata,
        ResponseMetadata,
        TimeoutException,
        ValidationException;

// Extensions
export 'src/extensions/content_block_extensions.dart';
export 'src/extensions/message_extensions.dart';
export 'src/extensions/message_resumption.dart'
    show AutoResume, ResumableMessages, ResumableThread;
export 'src/extensions/message_tool_runner.dart';
export 'src/extensions/stream_extensions.dart';
export 'src/extensions/structured_messages.dart';

// Models - Batches
export 'src/models/batches/batch_request.dart';
export 'src/models/batches/message_batch.dart';

// Models - Amazon Bedrock
export 'src/models/bedrock/bedrock_agent.dart'
    hide bedrockCoordinator, bedrockModel, bedrockOptions;
export 'src/models/bedrock/bedrock_events.dart';
export 'src/models/bedrock/bedrock_memory.dart';
export 'src/models/bedrock/bedrock_session.dart';

// Models - Beta Config
export 'src/models/beta/config/container.dart';
export 'src/models/beta/config/output_config.dart';
export 'src/models/beta/config/token_task_budget.dart';

// Models - Beta Tools
// Note: ComputerUseTool and McpToolset are exported via built_in_tools.dart
// since they extend BuiltInTool (sealed class)
export 'src/models/beta/tools/code_execution_tool.dart';

// Models - Beta Common
export 'src/models/beta_timestamp.dart';

// Models - Completions (Legacy)
export 'src/models/completions/completion.dart';

// Models - Compliance
export 'src/models/compliance/compliance_models.dart';

// Models - Content
export 'src/models/content/browser_state.dart';
export 'src/models/content/citations_config.dart';
export 'src/models/content/content_block.dart';
export 'src/models/content/image_transformations.dart';
export 'src/models/content/incomplete_content_block.dart';
export 'src/models/content/input_content_block.dart';
export 'src/models/content/web_fetch_result_error.dart'
    show WebFetchToolResultErrorCode;

// Models - Dreams (Beta, research preview)
export 'src/models/dreams/create_dream_request.dart';
export 'src/models/dreams/dream.dart';
export 'src/models/dreams/dream_error.dart';
export 'src/models/dreams/dream_input.dart';
export 'src/models/dreams/dream_model_config.dart';
export 'src/models/dreams/dream_output.dart';
export 'src/models/dreams/dream_status.dart';
export 'src/models/dreams/dream_usage.dart';
export 'src/models/dreams/list_dreams_response.dart';
export 'src/models/dreams/output_behavior.dart';

// Models - Files
export 'src/models/files/file_delete_response.dart';
export 'src/models/files/file_list_response.dart';
export 'src/models/files/file_metadata.dart';

// Models - Managed Agents (Beta)
export 'src/models/managed_agents/agents/agent.dart';
export 'src/models/managed_agents/agents/agent_list_response.dart';
export 'src/models/managed_agents/agents/agent_version.dart';
export 'src/models/managed_agents/agents/create_agent_params.dart';
export 'src/models/managed_agents/agents/multiagent.dart';
export 'src/models/managed_agents/agents/multiagent_params.dart';
export 'src/models/managed_agents/agents/multiagent_settings.dart';
export 'src/models/managed_agents/agents/update_agent_params.dart';
export 'src/models/managed_agents/common/budget.dart';
export 'src/models/managed_agents/common/list_order.dart';
export 'src/models/managed_agents/common/managed_agent_actor.dart';
export 'src/models/managed_agents/common/session_async_tools.dart';
export 'src/models/managed_agents/config/agent_skill.dart';
export 'src/models/managed_agents/config/agent_tool.dart';
export 'src/models/managed_agents/config/effort_params.dart';
export 'src/models/managed_agents/config/execution_identity.dart';
export 'src/models/managed_agents/config/mcp_server.dart';
export 'src/models/managed_agents/config/model_config.dart';
export 'src/models/managed_agents/config/permission_policy.dart';
export 'src/models/managed_agents/config/web_fetch_url_sources.dart';
export 'src/models/managed_agents/credentials/create_credential_params.dart';
export 'src/models/managed_agents/credentials/credential.dart';
export 'src/models/managed_agents/credentials/credential_auth.dart';
export 'src/models/managed_agents/credentials/credential_list_response.dart';
export 'src/models/managed_agents/credentials/credential_networking.dart';
export 'src/models/managed_agents/credentials/credential_validation.dart';
export 'src/models/managed_agents/credentials/injection_location.dart';
export 'src/models/managed_agents/credentials/update_credential_params.dart';
export 'src/models/managed_agents/deployments/create_deployment_params.dart';
export 'src/models/managed_agents/deployments/deployment.dart';
export 'src/models/managed_agents/deployments/deployment_initial_event.dart';
export 'src/models/managed_agents/deployments/deployment_initial_event_params.dart';
export 'src/models/managed_agents/deployments/deployment_list_response.dart';
export 'src/models/managed_agents/deployments/deployment_paused_reason.dart';
export 'src/models/managed_agents/deployments/deployment_paused_reason_error.dart';
export 'src/models/managed_agents/deployments/deployment_run.dart';
export 'src/models/managed_agents/deployments/deployment_run_list_response.dart';
export 'src/models/managed_agents/deployments/deployment_status.dart';
export 'src/models/managed_agents/deployments/run_error.dart';
export 'src/models/managed_agents/deployments/schedule.dart';
export 'src/models/managed_agents/deployments/schedule_params.dart';
export 'src/models/managed_agents/deployments/session_resource_config.dart';
export 'src/models/managed_agents/deployments/trigger_context.dart';
export 'src/models/managed_agents/deployments/trigger_type.dart';
export 'src/models/managed_agents/deployments/update_deployment_params.dart';
export 'src/models/managed_agents/environments/agent_environment.dart';
export 'src/models/managed_agents/environments/environment_config.dart';
export 'src/models/managed_agents/environments/environment_params.dart';
export 'src/models/managed_agents/environments/environment_work.dart';
export 'src/models/managed_agents/errors/managed_agent_error.dart';
export 'src/models/managed_agents/errors/session_error_details.dart';
export 'src/models/managed_agents/events/agent_tool_evaluation.dart';
export 'src/models/managed_agents/events/send_event_params.dart';
export 'src/models/managed_agents/events/session_event.dart';
export 'src/models/managed_agents/events/session_event_list_response.dart';
export 'src/models/managed_agents/events/telemetry.dart';
export 'src/models/managed_agents/memory_stores/create_memory_params.dart';
export 'src/models/managed_agents/memory_stores/create_memory_store_params.dart';
export 'src/models/managed_agents/memory_stores/memory.dart';
export 'src/models/managed_agents/memory_stores/memory_list_response.dart';
export 'src/models/managed_agents/memory_stores/memory_store.dart';
export 'src/models/managed_agents/memory_stores/memory_store_list_response.dart';
export 'src/models/managed_agents/memory_stores/memory_version.dart';
export 'src/models/managed_agents/memory_stores/memory_version_list_response.dart';
export 'src/models/managed_agents/memory_stores/memory_view.dart';
export 'src/models/managed_agents/memory_stores/mount_mode.dart';
export 'src/models/managed_agents/memory_stores/update_memory_params.dart';
export 'src/models/managed_agents/memory_stores/update_memory_store_params.dart';
export 'src/models/managed_agents/outcomes/outcome_evaluation.dart';
export 'src/models/managed_agents/outcomes/rubric.dart';
export 'src/models/managed_agents/outcomes/rubric_params.dart';
export 'src/models/managed_agents/resources/session_resource.dart';
export 'src/models/managed_agents/resources/session_resource_params.dart';
export 'src/models/managed_agents/sessions/create_session_params.dart';
export 'src/models/managed_agents/sessions/session.dart';
export 'src/models/managed_agents/sessions/session_agent_update.dart';
export 'src/models/managed_agents/sessions/session_initial_event_params.dart';
export 'src/models/managed_agents/sessions/session_list_response.dart';
export 'src/models/managed_agents/sessions/session_thread.dart';
export 'src/models/managed_agents/sessions/session_thread_list_response.dart';
export 'src/models/managed_agents/sessions/update_session_params.dart';
export 'src/models/managed_agents/tunnels/tunnel.dart';
export 'src/models/managed_agents/vaults/create_vault_params.dart';
export 'src/models/managed_agents/vaults/update_vault_params.dart';
export 'src/models/managed_agents/vaults/vault.dart';
export 'src/models/managed_agents/vaults/vault_list_response.dart';
export 'src/models/managed_agents/webhooks/webhook_event.dart';

// Models - Messages
export 'src/models/messages/cache_miss_reason.dart';
export 'src/models/messages/compaction_config.dart';
export 'src/models/messages/context_management.dart';
export 'src/models/messages/diagnostics.dart';
export 'src/models/messages/diagnostics_param.dart';
export 'src/models/messages/fallback_config.dart';
export 'src/models/messages/fallback_credit_token_param.dart';
export 'src/models/messages/input_message.dart';
export 'src/models/messages/input_transformation.dart';
export 'src/models/messages/message.dart';
export 'src/models/messages/message_create_request.dart';
export 'src/models/messages/message_options.dart';
export 'src/models/messages/message_response.dart';
export 'src/models/messages/message_role.dart';
export 'src/models/messages/message_thread_param.dart';
export 'src/models/messages/thinking_config.dart';

// Models - Metadata
export 'src/models/metadata/cache_control.dart';
export 'src/models/metadata/fallback_credit_usage.dart';
export 'src/models/metadata/metadata.dart';
export 'src/models/metadata/processing_status.dart';
export 'src/models/metadata/service_tier.dart';
export 'src/models/metadata/speed.dart';
export 'src/models/metadata/stop_reason.dart';
export 'src/models/metadata/usage.dart';

// Models - Models Domain
export 'src/models/models/model_capabilities.dart';
export 'src/models/models/model_info.dart';

// Organization Admin API
export 'src/models/organization/admin_settings.dart';
export 'src/models/organization/analytics_query.dart';
export 'src/models/organization/analytics_reports.dart';
export 'src/models/organization/claude_tag.dart';
export 'src/models/organization/claude_tag_bundles.dart';
export 'src/models/organization/external_key.dart';
export 'src/models/organization/external_storage.dart';
export 'src/models/organization/federation_issuer.dart';
export 'src/models/organization/federation_rule.dart';
export 'src/models/organization/google_data_controls.dart';
export 'src/models/organization/organization_api_key.dart';
export 'src/models/organization/organization_connectors.dart';
export 'src/models/organization/organization_limits.dart';
export 'src/models/organization/organization_page.dart';
export 'src/models/organization/organization_plugin.dart';
export 'src/models/organization/organization_rbac.dart';
export 'src/models/organization/organization_records.dart';
export 'src/models/organization/organization_spend.dart';
export 'src/models/organization/organization_webhook.dart';
export 'src/models/organization/organization_workspace.dart';
export 'src/models/organization/service_account.dart';
export 'src/models/organization/telemetry_destination.dart';

// Models - Skills
export 'src/models/skills/deleted_skill.dart';
export 'src/models/skills/skill.dart';
export 'src/models/skills/skill_file.dart';
export 'src/models/skills/skill_list_response.dart';
export 'src/models/skills/skill_source.dart';
export 'src/models/skills/skill_version.dart';

// Models - Sources
export 'src/models/sources/document_source.dart';
export 'src/models/sources/image_source.dart';

// Models - Streaming
export 'src/models/streaming/content_block_delta.dart';
export 'src/models/streaming/message_delta.dart';
export 'src/models/streaming/message_stream_accumulator.dart';
export 'src/models/streaming/message_stream_event.dart';

// Models - Token Counting
export 'src/models/tokens/token_count.dart';

// Models - Tools
export 'src/models/tools/built_in_tools.dart';
export 'src/models/tools/input_schema.dart';
export 'src/models/tools/memory_command.dart';
export 'src/models/tools/response_inclusion.dart';
export 'src/models/tools/tool.dart';
export 'src/models/tools/tool_caller.dart';
export 'src/models/tools/tool_change_reference.dart';
export 'src/models/tools/tool_choice.dart';
export 'src/models/tools/tool_definition.dart';
export 'src/models/tools/toolset_action.dart';
export 'src/models/tools/toolsets.dart';

// Models - User Profiles (Beta)
export 'src/models/user_profiles/attested_user_profile.dart';
export 'src/models/user_profiles/create_user_profile_request.dart';
export 'src/models/user_profiles/current_user_profile.dart';
export 'src/models/user_profiles/current_user_profile_requests.dart';
export 'src/models/user_profiles/eligibility_list.dart';
export 'src/models/user_profiles/enrollment_url.dart';
export 'src/models/user_profiles/list_user_profiles_response.dart';
export 'src/models/user_profiles/update_user_profile_request.dart';
export 'src/models/user_profiles/user_profile.dart';
export 'src/models/user_profiles/user_profile_access_type.dart';
export 'src/models/user_profiles/user_profile_action.dart';
export 'src/models/user_profiles/user_profile_enforcement.dart';
export 'src/models/user_profiles/user_profile_external_user_details.dart';
export 'src/models/user_profiles/user_profile_list_order.dart';
export 'src/models/user_profiles/user_profile_list_order_by.dart';
export 'src/models/user_profiles/user_profile_programs.dart';
export 'src/models/user_profiles/user_profile_trust_grant.dart';

// Cloud provider transports
export 'src/providers/anthropic_aws_client.dart' show AnthropicAwsClient;
export 'src/providers/anthropic_bedrock_clients.dart'
    show
        AnthropicBedrockAgentsClient,
        AnthropicBedrockClient,
        AnthropicBedrockMantleClient;
export 'src/providers/anthropic_foundry_client.dart'
    show AnthropicFoundryClient;
export 'src/providers/anthropic_google_clients.dart'
    show AnthropicGoogleCloudClient, AnthropicVertexClient;
export 'src/providers/aws_signing.dart'
    show ClaudeAwsCredentialProvider, ClaudeAwsCredentials;
export 'src/providers/cloud_access_token.dart' show CloudAccessTokenProvider;

// Resources
export 'src/resources/agents_resource.dart';
export 'src/resources/bedrock/bedrock_agents_resource.dart';
export 'src/resources/bedrock/bedrock_memory_stores.dart';
export 'src/resources/bedrock/bedrock_sessions_resource.dart';
export 'src/resources/compliance_resource.dart';
export 'src/resources/deployment_runs_resource.dart';
export 'src/resources/deployments_resource.dart';
export 'src/resources/dreams_resource.dart';
export 'src/resources/environment_work_resource.dart';
export 'src/resources/environments_resource.dart' show EnvironmentsResource;
export 'src/resources/files_resource.dart';
export 'src/resources/memories_resource.dart' show MemoriesResource;
export 'src/resources/memory_stores_resource.dart';
export 'src/resources/memory_versions_resource.dart';
export 'src/resources/message_batches_resource.dart';
export 'src/resources/message_thread.dart'
    show MessageThread, MessageThreadResource;
export 'src/resources/messages_resource.dart';
export 'src/resources/models_resource.dart';
export 'src/resources/organization/organization_access_resources.dart';
export 'src/resources/organization/organization_admin_settings.dart';
export 'src/resources/organization/organization_analytics_resource.dart';
export 'src/resources/organization/organization_claude_tag_resource.dart';
export 'src/resources/organization/organization_connectors_resource.dart';
export 'src/resources/organization/organization_external_keys_resource.dart';
export 'src/resources/organization/organization_external_storage_resource.dart';
export 'src/resources/organization/organization_federation_resource.dart';
export 'src/resources/organization/organization_federation_rules_resource.dart';
export 'src/resources/organization/organization_google_controls_resource.dart';
export 'src/resources/organization/organization_plugins_resource.dart';
export 'src/resources/organization/organization_rbac_resources.dart';
export 'src/resources/organization/organization_resource.dart';
export 'src/resources/organization/organization_service_accounts_resource.dart';
export 'src/resources/organization/organization_settings_resources.dart';
export 'src/resources/organization/organization_spend_resources.dart';
export 'src/resources/organization/organization_telemetry_destinations_resource.dart';
export 'src/resources/organization/organization_webhooks_resource.dart';
export 'src/resources/organization/organization_workspaces_resource.dart';
export 'src/resources/profile_controls_resource.dart';
export 'src/resources/session_events_resource.dart';
export 'src/resources/session_resources_resource.dart';
export 'src/resources/session_thread_events_resource.dart';
export 'src/resources/session_threads_resource.dart';
export 'src/resources/sessions_resource.dart';
export 'src/resources/skills_resource.dart';
export 'src/resources/tunnels_resource.dart'
    show TunnelCertificatesResource, TunnelsResource;
export 'src/resources/user_profiles_resource.dart';
export 'src/resources/vault_credentials_resource.dart';
export 'src/resources/vaults_resource.dart';

// Utilities
export 'src/utils/cursor_pagination.dart' show CursorPagination;
export 'src/utils/streaming_parser.dart' show SseEventExtension, SseParser;
