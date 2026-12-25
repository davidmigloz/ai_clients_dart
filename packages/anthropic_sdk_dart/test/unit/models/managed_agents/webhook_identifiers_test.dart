import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  void check<T extends WebhookEventData>(
    T Function(Map<String, dynamic>) decode,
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
        expect(decode(data), event.data);
        expect(
          () => decode({...data, 'type': 'future.other'}),
          throwsFormatException,
        );
        expect(() => decode({...data}..remove('type')), throwsFormatException);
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

  check<WebhookAgentArchivedEventData>(
    WebhookAgentArchivedEventData.fromJson,
    'agent.archived',
    'agent_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.agentId,
  );
  check<WebhookAgentCreatedEventData>(
    WebhookAgentCreatedEventData.fromJson,
    'agent.created',
    'agent_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.agentId,
  );
  check<WebhookAgentDeletedEventData>(
    WebhookAgentDeletedEventData.fromJson,
    'agent.deleted',
    'agent_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.agentId,
  );
  check<WebhookAgentUpdatedEventData>(
    WebhookAgentUpdatedEventData.fromJson,
    'agent.updated',
    'agent_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.agentId,
  );
  check<WebhookDeploymentArchivedEventData>(
    WebhookDeploymentArchivedEventData.fromJson,
    'deployment.archived',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentCreatedEventData>(
    WebhookDeploymentCreatedEventData.fromJson,
    'deployment.created',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentDeletedEventData>(
    WebhookDeploymentDeletedEventData.fromJson,
    'deployment.deleted',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentPausedEventData>(
    WebhookDeploymentPausedEventData.fromJson,
    'deployment.paused',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentRunFailedEventData>(
    WebhookDeploymentRunFailedEventData.fromJson,
    'deployment_run.failed',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentRunStartedEventData>(
    WebhookDeploymentRunStartedEventData.fromJson,
    'deployment_run.started',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentRunSucceededEventData>(
    WebhookDeploymentRunSucceededEventData.fromJson,
    'deployment_run.succeeded',
    'deployment_run_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentRunId,
  );
  check<WebhookDeploymentUnpausedEventData>(
    WebhookDeploymentUnpausedEventData.fromJson,
    'deployment.unpaused',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookDeploymentUpdatedEventData>(
    WebhookDeploymentUpdatedEventData.fromJson,
    'deployment.updated',
    'deployment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.deploymentId,
  );
  check<WebhookEnvironmentArchivedEventData>(
    WebhookEnvironmentArchivedEventData.fromJson,
    'environment.archived',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentCreatedEventData>(
    WebhookEnvironmentCreatedEventData.fromJson,
    'environment.created',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentDeletedEventData>(
    WebhookEnvironmentDeletedEventData.fromJson,
    'environment.deleted',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookEnvironmentUpdatedEventData>(
    WebhookEnvironmentUpdatedEventData.fromJson,
    'environment.updated',
    'environment_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.environmentId,
  );
  check<WebhookExternalResourceEventData>(
    WebhookExternalResourceEventData.fromJson,
    'external_key.failed',
    'external_key_id',
    const {},
    (data) => data.externalKeyId,
  );
  check<WebhookExternalResourceEventData>(
    WebhookExternalResourceEventData.fromJson,
    'external_key.recovered',
    'external_key_id',
    const {},
    (data) => data.externalKeyId,
  );
  check<WebhookExternalResourceEventData>(
    WebhookExternalResourceEventData.fromJson,
    'external_storage.failed',
    'external_storage_id',
    const {},
    (data) => data.externalStorageId,
  );
  check<WebhookExternalResourceEventData>(
    WebhookExternalResourceEventData.fromJson,
    'external_storage.recovered',
    'external_storage_id',
    const {},
    (data) => data.externalStorageId,
  );
  check<WebhookMemoryStoreArchivedEventData>(
    WebhookMemoryStoreArchivedEventData.fromJson,
    'memory_store.archived',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookMemoryStoreCreatedEventData>(
    WebhookMemoryStoreCreatedEventData.fromJson,
    'memory_store.created',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookMemoryStoreDeletedEventData>(
    WebhookMemoryStoreDeletedEventData.fromJson,
    'memory_store.deleted',
    'memory_store_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.memoryStoreId,
  );
  check<WebhookSessionArchivedEventData>(
    WebhookSessionArchivedEventData.fromJson,
    'session.archived',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionBudgetReachedEventData>(
    WebhookSessionBudgetReachedEventData.fromJson,
    'session.budget_reached',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionCreatedEventData>(
    WebhookSessionCreatedEventData.fromJson,
    'session.created',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionDeletedEventData>(
    WebhookSessionDeletedEventData.fromJson,
    'session.deleted',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionIdledEventData>(
    WebhookSessionIdledEventData.fromJson,
    'session.idled',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionOutcomeEvaluationEndedEventData>(
    WebhookSessionOutcomeEvaluationEndedEventData.fromJson,
    'session.outcome_evaluation_ended',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionPendingEventData>(
    WebhookSessionPendingEventData.fromJson,
    'session.pending',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionRequiresActionEventData>(
    WebhookSessionRequiresActionEventData.fromJson,
    'session.requires_action',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionRunningEventData>(
    WebhookSessionRunningEventData.fromJson,
    'session.running',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusIdledEventData>(
    WebhookSessionStatusIdledEventData.fromJson,
    'session.status_idled',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusRescheduledEventData>(
    WebhookSessionStatusRescheduledEventData.fromJson,
    'session.status_rescheduled',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusRunStartedEventData>(
    WebhookSessionStatusRunStartedEventData.fromJson,
    'session.status_run_started',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionStatusTerminatedEventData>(
    WebhookSessionStatusTerminatedEventData.fromJson,
    'session.status_terminated',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadCreatedEventData>(
    WebhookSessionThreadCreatedEventData.fromJson,
    'session.thread_created',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadIdledEventData>(
    WebhookSessionThreadIdledEventData.fromJson,
    'session.thread_idled',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionThreadTerminatedEventData>(
    WebhookSessionThreadTerminatedEventData.fromJson,
    'session.thread_terminated',
    'session_id',
    const {
      'workspace_id': 'aux_workspace_id',
      'session_thread_id': 'aux_session_thread_id',
    },
    (data) => data.sessionId,
  );
  check<WebhookSessionUpdatedEventData>(
    WebhookSessionUpdatedEventData.fromJson,
    'session.updated',
    'session_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.sessionId,
  );
  check<WebhookUserProfileEventData>(
    WebhookUserProfileEventData.fromJson,
    'user_profile.enforcement_action_opened',
    'user_profile_id',
    const {'enforcement_action_id': 'aux_enforcement_action_id'},
    (data) => data.userProfileId,
  );
  check<WebhookUserProfileEventData>(
    WebhookUserProfileEventData.fromJson,
    'user_profile.enforcement_action_resolved',
    'user_profile_id',
    const {'enforcement_action_id': 'aux_enforcement_action_id'},
    (data) => data.userProfileId,
  );
  check<WebhookUserProfileEventData>(
    WebhookUserProfileEventData.fromJson,
    'user_profile.program_status_updated',
    'user_profile_id',
    const {},
    (data) => data.userProfileId,
  );
  check<WebhookVaultArchivedEventData>(
    WebhookVaultArchivedEventData.fromJson,
    'vault.archived',
    'vault_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.vaultId,
  );
  check<WebhookVaultCreatedEventData>(
    WebhookVaultCreatedEventData.fromJson,
    'vault.created',
    'vault_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.vaultId,
  );
  check<WebhookVaultCredentialArchivedEventData>(
    WebhookVaultCredentialArchivedEventData.fromJson,
    'vault_credential.archived',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialCreatedEventData>(
    WebhookVaultCredentialCreatedEventData.fromJson,
    'vault_credential.created',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialDeletedEventData>(
    WebhookVaultCredentialDeletedEventData.fromJson,
    'vault_credential.deleted',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultCredentialRefreshFailedEventData>(
    WebhookVaultCredentialRefreshFailedEventData.fromJson,
    'vault_credential.refresh_failed',
    'vault_credential_id',
    const {'workspace_id': 'aux_workspace_id', 'vault_id': 'aux_vault_id'},
    (data) => data.vaultCredentialId,
  );
  check<WebhookVaultDeletedEventData>(
    WebhookVaultDeletedEventData.fromJson,
    'vault.deleted',
    'vault_id',
    const {'workspace_id': 'aux_workspace_id'},
    (data) => data.vaultId,
  );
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

  test('malformed tags cannot be interpreted as future events', () {
    const valid = {
      'type': 'event',
      'id': 'evt',
      'created_at': '2026-12-01T12:00:00Z',
      'data': {'type': 'future'},
    };
    for (final invalid in [
      {...valid}..remove('type'),
      {...valid, 'type': 'other'},
      {...valid, 'data': <String, dynamic>{}},
      for (final type in [null, 1, '', '  '])
        {
          ...valid,
          'data': {'type': type},
        },
    ]) {
      expect(() => WebhookEvent.fromJson(invalid), throwsFormatException);
      expect(
        () => WebhookEvent.parseUnverified(jsonEncode(invalid)),
        throwsFormatException,
      );
    }
    expect(
      WebhookEvent.parseUnverified(jsonEncode(valid)).data,
      isA<UnknownWebhookEventData>(),
    );
  });

  test('unknown events keep payload data out of diagnostics', () {
    const data = {'type': 'unknown', 'note': 'private'};
    final event = WebhookEventData.fromJson(data);
    expect(event, isA<UnknownWebhookEventData>());
    expect(event.toJson(), data);
    expect(event.toString(), isNot(contains('private')));
  });
}
