import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  void check<T>(
    String key,
    String type,
    T Function(Map<String, dynamic>) decode,
    String? Function(T) read,
    String Function(T) old,
    Map<String, dynamic> Function(T) encode,
  ) {
    test('preserve $key and its legacy form', () {
      for (final fields in [
        {'id': 'fixture'},
        {key: 'fixture'},
        if (key != 'telemetry_destination_id')
          {'id': 'fixture', key: 'fixture'},
      ]) {
        final json = <String, dynamic>{'type': type, ...fields};
        final record = decode(json);
        expect(read(record), 'fixture');
        expect(old(record), 'fixture');
        expect(encode(record), json);
      }
      for (final fields in [
        {key: 'fixture'},
        {key: 'fixture', 'type': null},
        {key: 'fixture', 'type': 'live'},
        {'id': 'fixture', 'type': 'live'},
      ]) {
        expect(() => decode(fields), throwsFormatException);
      }
      for (final fields in [
        <String, dynamic>{},
        {key: ''},
        {key: null, 'id': 'old'},
        {key: 'conflict', 'id': 'old'},
      ]) {
        expect(() => decode({'type': type, ...fields}), throwsFormatException);
      }
    });
  }

  check(
    'message_batch_id',
    'message_batch_deleted',
    DeletedMessageBatch.fromJson,
    (value) => value.messageBatchId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'skill_id',
    'skill_deleted',
    DeletedSkill.fromJson,
    (value) => value.skillId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'skill_version_id',
    'skill_version_deleted',
    DeletedSkillVersion.fromJson,
    (value) => value.skillVersionId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'vault_credential_id',
    'vault_credential_deleted',
    DeletedCredential.fromJson,
    (value) => value.vaultCredentialId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'vault_id',
    'vault_deleted',
    DeletedVault.fromJson,
    (value) => value.vaultId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'session_resource_id',
    'session_resource_deleted',
    DeletedSessionResource.fromJson,
    (value) => value.sessionResourceId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'environment_id',
    'environment_deleted',
    EnvironmentDeleteResponse.fromJson,
    (value) => value.environmentId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'user_profile_id',
    'user_profile_deleted',
    DeletedUserProfile.fromJson,
    (value) => value.userProfileId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'invite_id',
    'invite_deleted',
    DeletedOrganizationInvite.fromJson,
    (value) => value.inviteId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'user_id',
    'user_deleted',
    DeletedOrganizationUser.fromJson,
    (value) => value.userId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'external_key_id',
    'external_key_deleted',
    DeletedExternalKey.fromJson,
    (value) => value.externalKeyId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'rbac_group_id',
    'rbac_group_deleted',
    DeletedOrganizationRbacGroup.fromJson,
    (value) => value.rbacGroupId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'webhook_endpoint_id',
    'webhook_endpoint_deleted',
    DeletedOrganizationWebhookEndpoint.fromJson,
    (value) => value.webhookEndpointId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'spend_limit_id',
    'spend_limit_deleted',
    DeletedOrganizationSpendLimit.fromJson,
    (value) => value.spendLimitId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'plugin_id',
    'plugin_deleted',
    DeletedOrganizationPlugin.fromJson,
    (value) => value.pluginId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'telemetry_destination_id',
    'telemetry_destination_deleted',
    DeletedTelemetryDestination.fromJson,
    (value) => value.telemetryDestinationId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'slack_channel_id',
    'slack_channel_deleted',
    (json) =>
        DeletedClaudeTagRecord.fromJson(json, type: 'slack_channel_deleted'),
    (value) => value.slackChannelId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  check(
    'bundle_target_id',
    'bundle_target_deleted',
    (json) =>
        DeletedClaudeTagRecord.fromJson(json, type: 'bundle_target_deleted'),
    (value) => value.bundleTargetId,
    (value) => value.id,
    (value) => value.toJson(),
  );
  test('a live vault is not a deletion confirmation', () async {
    final transport = MockHttpClient()
      ..queueJsonResponse({'type': 'vault', 'vault_id': 'v'});
    final client = AnthropicClient(
      config: const AnthropicConfig(authProvider: ApiKeyProvider('mock')),
      httpClient: transport,
    );
    addTearDown(client.close);
    await expectLater(client.vaults.delete('v'), throwsFormatException);
    expect(DeletedVault.fromJson(const {'id': 'v'}).vaultId, 'v');
  });

  test('future Claude Tag receipts retain their generic ID', () {
    const json = {'type': 'future_deleted', 'id': 'generic'};
    final receipt = DeletedClaudeTagRecord.fromJson(
      json,
      type: 'future_deleted',
    );
    expect(receipt.id, 'generic');
    expect(receipt.slackChannelId, isNull);
    expect(receipt.bundleTargetId, isNull);
    expect(receipt.toJson(), json);
  });

  test('copy preserves received keys while replacing both IDs', () {
    final record = DeletedSkill.fromJson(const {
      'type': 'skill_deleted',
      'skill_id': 'first',
      'id': 'first',
    });
    expect(record.copyWith(id: 'next').toJson(), {
      'type': 'skill_deleted',
      'skill_id': 'next',
      'id': 'next',
    });
    expect(const DeletedSkill(id: 'first').skillId, 'first');
    expect(const DeletedSkill(id: 'first').toJson(), {
      'type': 'skill_deleted',
      'id': 'first',
    });
  });

  test(
    'delete through public batches, skills and Managed Agents resources',
    () async {
      final transport = MockHttpClient();
      final client = AnthropicClient(
        config: const AnthropicConfig(authProvider: ApiKeyProvider('mock')),
        httpClient: transport,
      );
      addTearDown(client.close);
      for (final kind in [
        'message_batch',
        'skill',
        'skill_version',
        'environment',
        'session_resource',
        'vault_credential',
        'vault',
      ]) {
        transport.queueJsonResponse({
          'type': '${kind}_deleted',
          '${kind}_id': 'demo',
        });
      }
      expect(
        (await client.messages.batches.deleteBatch('demo')).messageBatchId,
        'demo',
      );
      expect(
        (await client.skills.deleteSkill(skillId: 'demo')).skillId,
        'demo',
      );
      expect(
        (await client.skills.deleteVersion(
          skillId: 'skill',
          version: 'demo',
        )).skillVersionId,
        'demo',
      );
      expect((await client.environments.delete('demo')).environmentId, 'demo');
      expect(
        (await client.sessions.resources('session').delete('demo'))
            .sessionResourceId,
        'demo',
      );
      expect(
        (await client.vaults.credentials('vault').delete('demo'))
            .vaultCredentialId,
        'demo',
      );
      expect((await client.vaults.delete('demo')).vaultId, 'demo');
      for (final req in transport.requests) {
        expect(req.method, 'DELETE');
        expect(req.url.pathSegments.last, 'demo');
      }
    },
  );
}
