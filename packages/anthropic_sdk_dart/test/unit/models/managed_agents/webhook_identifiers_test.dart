import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  void check<T extends WebhookEventData>(
    String type,
    String key,
    Map<String, String> extras,
    String? Function(T) read,
  ) {
    test('dispatch and preserve $type', () {
      final common = <String, dynamic>{
        'type': type,
        'organization_id': 'org',
        ...extras,
      };
      for (final keys in [
        {'id': 'resource'},
        {key: 'resource'},
        {'id': 'resource', key: 'resource'},
      ]) {
        final data = {...common, ...keys};
        final event = WebhookEvent.fromJson({
          'id': 'delivery',
          'type': 'event',
          'created_at': '2026-12-01T12:00:00Z',
          'data': data,
        });
        expect(event.id, 'delivery');
        expect(event.data, isA<T>());
        expect(read(event.data as T), 'resource');
        expect(event.toJson()['data'], data);
        final copy = WebhookEventData.fromJson(data);
        expect(copy, event.data);
        expect(copy.hashCode, event.data.hashCode);
      }
      for (final fields in [
        <String, dynamic>{},
        {key: null},
        {key: 'one', 'id': 'two'},
      ]) {
        expect(
          () => WebhookEventData.fromJson({...common, ...fields}),
          throwsFormatException,
        );
      }
    });
  }

  check<WebhookAgentArchivedEventData>('agent.archived', 'agent_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.agentId);
  check<WebhookAgentCreatedEventData>('agent.created', 'agent_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.agentId);
  check<WebhookAgentDeletedEventData>('agent.deleted', 'agent_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.agentId);
  check<WebhookAgentUpdatedEventData>('agent.updated', 'agent_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.agentId);
  check<WebhookDeploymentArchivedEventData>(
    'deployment.archived',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentCreatedEventData>(
    'deployment.created',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentDeletedEventData>(
    'deployment.deleted',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentPausedEventData>(
    'deployment.paused',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentRunFailedEventData>(
    'deployment_run.failed',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentRunStartedEventData>(
    'deployment_run.started',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentRunSucceededEventData>(
    'deployment_run.succeeded',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentUnpausedEventData>(
    'deployment.unpaused',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentUpdatedEventData>(
    'deployment.updated',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookEnvironmentArchivedEventData>(
    'environment.archived',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentCreatedEventData>(
    'environment.created',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentDeletedEventData>(
    'environment.deleted',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentUpdatedEventData>(
    'environment.updated',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookExternalResourceEventData>(
    'external_key.failed',
    'external_key_id',
    const {},
    (data) => data.externalKeyId,
  );
  check<WebhookExternalResourceEventData>(
    'external_key.recovered',
    'external_key_id',
    const {},
    (data) => data.externalKeyId,
  );
  check<WebhookExternalResourceEventData>(
    'external_storage.failed',
    'external_storage_id',
    const {},
    (data) => data.externalStorageId,
  );
  check<WebhookExternalResourceEventData>(
    'external_storage.recovered',
    'external_storage_id',
    const {},
    (data) => data.externalStorageId,
  );
  check<WebhookMemoryStoreArchivedEventData>(
    'memory_store.archived',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookMemoryStoreCreatedEventData>(
    'memory_store.created',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookMemoryStoreDeletedEventData>(
    'memory_store.deleted',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookSessionArchivedEventData>(
    'session.archived',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionBudgetReachedEventData>(
    'session.budget_reached',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionCreatedEventData>('session.created', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookSessionDeletedEventData>('session.deleted', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookSessionIdledEventData>('session.idled', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookSessionOutcomeEvaluationEndedEventData>(
    'session.outcome_evaluation_ended',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionPendingEventData>('session.pending', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookSessionRequiresActionEventData>(
    'session.requires_action',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionRunningEventData>('session.running', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookSessionStatusIdledEventData>(
    'session.status_idled',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusRescheduledEventData>(
    'session.status_rescheduled',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusRunStartedEventData>(
    'session.status_run_started',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusTerminatedEventData>(
    'session.status_terminated',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadCreatedEventData>(
    'session.thread_created',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadIdledEventData>(
    'session.thread_idled',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadTerminatedEventData>(
    'session.thread_terminated',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionUpdatedEventData>('session.updated', 'session_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.sessionId);
  check<WebhookUserProfileEventData>(
    'user_profile.enforcement_action_opened',
    'user_profile_id',
    const {'enforcement_action_id': 'aux_enforcement_action_id'},
    (data) => data.userProfileId,
  );
  check<WebhookUserProfileEventData>(
    'user_profile.enforcement_action_resolved',
    'user_profile_id',
    const {'enforcement_action_id': 'aux_enforcement_action_id'},
    (data) => data.userProfileId,
  );
  check<WebhookUserProfileEventData>(
    'user_profile.program_status_updated',
    'user_profile_id',
    const {},
    (data) => data.userProfileId,
  );
  check<WebhookVaultArchivedEventData>('vault.archived', 'vault_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.vaultId);
  check<WebhookVaultCreatedEventData>('vault.created', 'vault_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.vaultId);
  check<WebhookVaultCredentialArchivedEventData>(
    'vault_credential.archived',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialCreatedEventData>(
    'vault_credential.created',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialDeletedEventData>(
    'vault_credential.deleted',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialRefreshFailedEventData>(
    'vault_credential.refresh_failed',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultDeletedEventData>('vault.deleted', 'vault_id', const {
    'workspace_id': 'aux_workspace_id',
  }, (data) => data.vaultId);
  test('copy preserves parent and child identifiers', () {
    final event = WebhookSessionThreadCreatedEventData.fromJson(const {
      'type': 'session.thread_created',
      'session_id': 's',
      'id': 's',
      'session_thread_id': 'thread',
      'organization_id': 'org',
      'workspace_id': 'ws',
    });
    final copy = event.copyWith(id: 'other');
    expect(copy.toJson(), {
      ...event.toJson(),
      'id': 'other',
      'session_id': 'other',
    });
    expect(copy.sessionThreadId, 'thread');
  });

  test('unknown events keep payload data out of diagnostics', () {
    const data = {'type': 'unknown', 'note': 'private'};
    final event = WebhookEventData.fromJson(data);
    expect(event, isA<UnknownWebhookEventData>());
    expect(event.toJson(), data);
    expect(event.toString(), isNot(contains('private')));
  });
}
