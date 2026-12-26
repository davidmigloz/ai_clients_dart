import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const _efs = 'efs-2026-10-01';
const _google = 'google-managed-data-controls-2026-09-01';
const _profile = 'user-profiles-2026-09-04,$_google';
const _policy = 'platform-efs-attestation-2026-11-05';
const _aws = {
  'type': 'aws',
  'account_id': '123456789012',
  'bucket_name': 'notes',
  'region': 'us-west-2',
};
const _gcp = {
  'type': 'gcp',
  'project_number': '123',
  'bucket_name': 'data',
  'region': 'us',
};
const Map<String, dynamic> _storage = {
  'type': 'external_storage',
  'id': 'store',
  'display_name': null,
  'provider_config': _aws,
  'setup_template_version': null,
  'status': {'type': 'pending_configuration'},
  'user_profile_id': null,
  'created_at': _time,
  'updated_at': _time,
};
const _bucket = {'project_number': '123', 'bucket_name': 'data'};
const Map<String, dynamic> _state = {
  'updated_at': _time,
  'cmek': {
    'type': 'enabled',
    'external_key_ids': {'us': 'key'},
    'status': {
      'us': {
        'type': 'active',
        'effective_external_key_id': 'key',
        'error': null,
        'last_checked_at': null,
        'validated_at': _time,
      },
      'eu': {
        'type': 'failed',
        'effective_external_key_id': null,
        'error': 'unavailable',
      },
      'future': {'type': 'future', 'error': true},
    },
    'retired_keys': [
      {'region': 'eu', 'external_key_id': 'old', 'expires_at': _time},
    ],
  },
  'storage': {
    'type': 'enabled',
    'buckets': {
      'us': {
        ..._bucket,
        'project_id': null,
        'kms_key_name': null,
        'location': 'US',
      },
    },
    'status': {
      'us': {
        'type': 'pending',
        'effective_bucket': _bucket,
        'failed_checks': [
          {'check': 'label_mismatch', 'role': null, 'message': 'update label'},
        ],
      },
    },
    'retired_buckets': [
      {
        'region': 'us',
        'expires_at': _time,
        'project_number': '123',
        'bucket_name': 'old',
      },
    ],
  },
};
const Map<String, dynamic> _project = {
  ..._state,
  'type': 'google_managed_project_data_controls',
  'project_number': '123',
};
const Map<String, dynamic> _controls = {
  ..._state,
  'type': 'google_managed_data_controls',
  'user_profile_id': 'up',
  'bucket_label_value': 'label',
};
const _digest =
    '7214bada360bca63a0a8698d4c4f17bc6037b5baa896ed771f91f0619ac69401';
const Map<String, dynamic> _list = {
  'type': 'eligibility_list',
  'id': 'elst_id',
  'policy': 'efs_edc_20261119',
  'file': {'size_bytes': 4, 'sha256': _digest},
  'created_at': _time,
};
const config = AnthropicConfig(
  authProvider: ApiKeyProvider('fixture-admin'),
  workspaceId: 'default',
  retryPolicy: RetryPolicy(maxRetries: 0),
);
void main() {
  late MockHttpClient transport;
  late AnthropicClient client;
  test(
    'regional diagnostics exclude request credentials on both routes',
    () async {
      for (final body in [_project, _controls]) {
        transport.queueJsonResponse(
          jsonDecode(
                jsonEncode(body)
                    .replaceAll('unavailable', 'unavailable fixture-admin')
                    .replaceAll('update label', 'update label fixture-admin'),
              )
              as Map<String, dynamic>,
        );
      }
      final project = await client.organization.googleDataControls.retrieve(
        '123',
      );
      final profile = await client.userProfiles.current.googleDataControls
          .retrieve('up');
      for (final result in [project.toJson(), profile.toJson()]) {
        expect(jsonEncode(result), isNot(contains('fixture-admin')));
        expect(jsonEncode(result), contains('update label'));
      }
    },
  );

  setUp(() {
    transport = MockHttpClient();
    client = AnthropicClient(config: config, httpClient: transport);
    addTearDown(client.close);
  });
  void check(
    String method,
    String path,
    String beta, {
    Map<String, dynamic>? body,
    Map<String, dynamic> query = const {},
    String? workspace,
  }) {
    final req = transport.lastRequest! as http.Request;
    expect(req.method, method);
    expect(req.url.path, '/v1/$path');
    expect(
      req.url.queryParametersAll,
      query.map((k, v) => MapEntry(k, v is String ? [v] : v)),
    );
    expect(req.body.isEmpty ? null : jsonDecode(req.body), body);
    expect(req.headers['anthropic-beta'], beta);
    expect(req.headers['anthropic-workspace-id'], workspace);
    expect(req.headers['x-api-key'], 'fixture-admin');
  }

  test(
    'bucket registration, empty profile sentinel, activation and deletion',
    () async {
      final stores = client.organization.externalStorage;
      const path = 'organizations/external_storage';
      transport.queueJsonResponse(_storage);
      final pending = await stores.create(
        providerConfig: ExternalStorageParams.aws(
          accountId: '123456789012',
          bucketName: 'notes',
          region: 'us-west-2',
        ),
      );
      check('POST', path, _efs, body: {'provider_config': _aws});
      expect(pending.providerConfig.accountId, '123456789012');
      expect(pending.status.healthy, isNull);
      final registered = {
        ..._storage,
        'provider_config': _gcp,
        'user_profile_id': 'up',
      };
      transport.queueJsonResponse(registered);
      await stores.create(
        providerConfig: ExternalStorageParams.gcp(
          projectNumber: '123',
          bucketName: 'data',
          region: 'us',
        ),
        userProfileId: 'up',
        displayName: 'Data',
      );
      check(
        'POST',
        path,
        _efs,
        body: {
          'provider_config': _gcp,
          'user_profile_id': 'up',
          'display_name': 'Data',
        },
      );
      transport.queueJsonResponse({
        'data': [registered],
        'next_page': 'next',
      });
      final page = await stores.list(
        page: 'p',
        limit: 1,
        userProfileIds: const ['', 'up'],
        betas: const ['extra'],
      );
      check(
        'GET',
        path,
        'extra,$_efs',
        query: {
          'page': 'p',
          'limit': '1',
          'user_profile_ids[]': ['', 'up'],
        },
      );
      expect(page.nextPage, 'next');
      expect(page.data.single.providerConfig.projectNumber, '123');
      transport.queueJsonResponse({
        ..._storage,
        'status': {'type': 'future', 'healthy': 42},
      });
      expect((await stores.retrieve('s/x')).status.type, 'future');
      check('GET', '$path/s%2Fx', _efs);
      transport.queueJsonResponse(_storage);
      await stores.update('s', displayName: null);
      check('POST', '$path/s', _efs, body: {'display_name': null});
      transport.queueJsonResponse({
        ..._storage,
        'status': {
          'type': 'available',
          'healthy': true,
          'last_checked_at': _time,
        },
      });
      expect((await stores.activate('s')).status.healthy, isTrue);
      check('POST', '$path/s/activate', _efs);
      transport.queueJsonResponse({
        'type': 'external_storage_deleted',
        'external_storage_id': 's',
        'id': 's',
      });
      expect((await stores.delete('s')).externalStorageId, 's');
      check('DELETE', '$path/s', _efs);
      expect(
        () => DeletedExternalStorage.fromJson(const {
          'type': 'external_storage_deleted',
          'external_storage_id': 's',
          'id': 'wrong',
        }),
        throwsFormatException,
      );
      expect(
        () => stores.list(userProfileIds: List.filled(11, 'up')),
        throwsArgumentError,
      );
    },
  );
  test(
    'Google project and profile selectors, regional status, omissions and clears',
    () async {
      final project = client.organization.googleDataControls;
      final profile = client.userProfiles.current.googleDataControls;
      const path = 'organizations/providers/google/projects/123/data_controls';
      const userPath = 'user_profiles/u%2Fp/providers/google/data_controls';
      transport.queueJsonResponse(_project);
      final result = await project.retrieve('123');
      check('GET', path, _google);
      expect(result.cmek.status!['us']!.validatedAt, DateTime.parse(_time));
      expect(result.cmek.status!['eu']!.error, 'unavailable');
      expect(result.cmek.status!['future']!.type, 'future');
      expect(result.cmek.retiredKeys!.single.externalKeyId, 'old');
      expect(result.storage.buckets!['us']!.location, 'US');
      expect(result.storage.status!['us']!.effectiveBucket!.bucketName, 'data');
      expect(
        result.storage.status!['us']!.failedChecks!.single.check,
        'label_mismatch',
      );
      expect(result.storage.retiredBuckets!.single.bucketName, 'old');
      expect(result.toJson(), _project);
      transport.queueJsonResponse(_project);
      await project.update(
        '123',
        GoogleDataControlsUpdate(
          cmek: GoogleCmekParams.enabled(
            externalKeyIds: const {'us': 'key', 'eu': null},
          ),
          storage: GoogleStorageParams.enabled(
            buckets: {
              'eu': null,
              'us': GoogleBucketReference(
                projectNumber: '123',
                bucketName: 'data',
              ),
            },
          ),
        ),
      );
      check(
        'POST',
        path,
        _google,
        body: {
          'cmek': {
            'type': 'enabled',
            'external_key_ids': {'us': 'key', 'eu': null},
          },
          'storage': {
            'type': 'enabled',
            'buckets': {'us': _bucket, 'eu': null},
          },
        },
      );
      transport.queueJsonResponse(_controls);
      final user = await profile.retrieve(
        'u/p',
        workspaceId: 'w',
        betas: const ['caller', 'user-profiles-2026-08-18'],
      );
      check('GET', userPath, 'caller,$_profile', workspace: 'w');
      expect(user.bucketLabelValue, 'label');
      expect(user.userProfileId, 'up');
      expect(user.toJson(), _controls);
      transport.queueJsonResponse({
        ..._controls,
        'storage': {'type': 'disabled', 'retired_buckets': <Object?>[]},
      });
      final updated = await profile.update(
        'u/p',
        GoogleDataControlsUpdate(storage: const GoogleStorageParams.disabled()),
      );
      check(
        'POST',
        userPath,
        _profile,
        body: {
          'storage': {'type': 'disabled'},
        },
        workspace: 'default',
      );
      expect(updated.storage.retiredBuckets, isEmpty);
      expect(updated.storage.buckets, isNull);
      expect(GoogleDataControlsUpdate.new, throwsArgumentError);
      for (final (params, fields) in [
        (GoogleCmekParams.enabled(), <String, dynamic>{}),
        (
          GoogleCmekParams.enabled(externalKeyIds: {}),
          {'external_key_ids': <String, dynamic>{}},
        ),
        (
          const GoogleCmekParams.profileNullKeyMap(),
          {'external_key_ids': null},
        ),
      ]) {
        transport.queueJsonResponse(_controls);
        await profile.update('u/p', GoogleDataControlsUpdate(cmek: params));
        check(
          'POST',
          userPath,
          _profile,
          body: {
            'cmek': {'type': 'enabled', ...fields},
          },
          workspace: 'default',
        );
      }
      expect(
        () => project.update(
          '123',
          GoogleDataControlsUpdate(
            cmek: const GoogleCmekParams.profileNullKeyMap(),
          ),
        ),
        throwsArgumentError,
      );
    },
  );
  test(
    'policy version list and metadata, retired content includes request ID',
    () async {
      final lists = client.userProfiles.current.eligibilityLists;
      const path = 'user_profiles/eligibility_lists';
      transport.queueJsonResponse({
        'data': [_list],
        'next_page': null,
      });
      final page = await lists.list(
        policy: 'efs_edc_20261119',
        page: 'x',
        limit: 1,
      );
      check(
        'GET',
        path,
        _policy,
        query: {'policy': 'efs_edc_20261119', 'page': 'x', 'limit': '1'},
        workspace: 'default',
      );
      expect(page.hasMore, isFalse);
      transport.queueJsonResponse(_list);
      final info = await lists.retrieve('v/a', workspaceId: 'workspace');
      check('GET', '$path/v%2Fa', _policy, workspace: 'workspace');
      expect(info.file.sha256, _digest);
      expect(info.file.sizeBytes, 4);
      transport.queueJsonResponse(
        {
          'type': 'error',
          'error': {'type': 'not_found_error', 'message': 'retired'},
        },
        statusCode: 404,
        headers: {'request-id': 'req'},
      );
      await expectLater(
        lists.content('v/a'),
        throwsA(isA<ApiException>().having((e) => e.requestId, 'id', 'req')),
      );
      check('GET', '$path/v%2Fa/content', _policy, workspace: 'default');
    },
  );
  test('byte-exact content rejects both corruption and truncation', () async {
    const data = [255, 0, 254, 1];
    final copies = <List<int>>[
      data,
      [255, 0, 254, 0],
      [255, 0, 254],
    ];
    final binary = AnthropicClient(
      config: config,
      httpClient: MockClient((request) async {
        expect(request.headers['accept'], 'application/octet-stream');
        expect(request.headers['content-type'], isNull);
        expect(request.headers['anthropic-beta'], 'extra,$_policy');
        expect(request.headers['anthropic-workspace-id'], 'w');
        expect(request.followRedirects, isFalse);
        return http.Response.bytes(copies.removeAt(0), 200);
      }),
    );
    addTearDown(binary.close);
    final info = EligibilityList.fromJson(_list);
    Future<List<int>> read() =>
        binary.userProfiles.current.eligibilityLists.content(
          info.id,
          expected: info.file,
          workspaceId: 'w',
          betas: const ['extra'],
        );
    expect(await read(), data);
    await expectLater(read(), throwsFormatException);
    await expectLater(read(), throwsFormatException);
  });
}
