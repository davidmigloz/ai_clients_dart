import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart_admin.dart';
import 'package:test/test.dart';

void main() {
  test(
    'public Admin profile, tier and key policies use their exact routes',
    () async {
      final requests = <http.Request>[];
      final admin = OpenAIAdminClient.withApiKey(
        'synthetic-admin',
        httpClient: MockClient((req) async {
          requests.add(req);
          expect(req.headers['authorization'], 'Bearer synthetic-admin');
          return _json(switch (req.url.path) {
            '/v1/organization' => {
              'object': 'organization',
              'id': 'org-fixture',
              'created_at': 3,
              'title': req.method == 'POST' ? 'Library' : null,
              'name': null,
              'description': null,
              'personal': false,
            },
            '/v1/organization/service_tier_settings' => {
              'object': 'organization.service_tier_settings',
              'enabled_tiers': req.method == 'POST' ? ['fast'] : 'all',
            },
            '/v1/organization/api_key_settings' => {
              'object': 'organization.api_key_settings',
              'creation': req.method == 'POST'
                  ? {
                      'user_owned_project_keys': {'allowed': true},
                      'service_account_keys': {'allowed': false},
                    }
                  : null,
            },
            _ => fail('Unexpected path'),
          });
        }),
      );
      addTearDown(admin.close);
      final org = admin.organization;
      final profile = await org.profile.retrieve();
      expect(profile.id, 'org-fixture');
      expect(profile.toJson(), containsPair('title', null));
      expect(
        (await org.profile.update(
          const UpdateOrganizationProfileRequest(title: 'Library'),
        )).title,
        'Library',
      );
      expect(
        (await org.serviceTierSettings.retrieve()).enabledTiers,
        const ProjectEnabledServiceTiers.all(),
      );
      expect(
        (await org.serviceTierSettings.update(
          UpdateOrganizationServiceTierSettingsRequest(
            enabledTiers: ProjectEnabledServiceTiers.selected(const [
              ProjectOptionalServiceTier.fast,
            ]),
          ),
        )).enabledTiers.toJson(),
        ['fast'],
      );
      expect((await org.apiKeySettings.retrieve()).creation, isNull);
      expect(
        (await org.apiKeySettings.update(
          const UpdateOrganizationApiKeySettingsRequest(
            serviceAccountKeysAllowed: false,
          ),
        )).creation?.serviceAccountKeysAllowed,
        isFalse,
      );
      expect(requests.map((req) => req.method), [
        'GET',
        'POST',
        'GET',
        'POST',
        'GET',
        'POST',
      ]);
      expect(
        requests.where((req) => req.method == 'GET').map((req) => req.body),
        everyElement(isEmpty),
      );
      expect(
        requests
            .where((req) => req.method == 'POST')
            .map((req) => jsonDecode(req.body)),
        [
          {'title': 'Library'},
          {
            'enabled_tiers': ['fast'],
          },
          {
            'creation': {
              'service_account_keys': {'allowed': false},
            },
          },
        ],
      );
    },
  );

  test(
    'Admin watermarking preserves empty overrides and inheritance reset',
    () async {
      final requests = <http.Request>[];
      final admin = OpenAIAdminClient.withApiKey(
        'synthetic-admin',
        httpClient: MockClient((req) async {
          requests.add(req);
          final body = req.body.isEmpty
              ? const <String, Object?>{}
              : jsonDecode(req.body) as Map<String, Object?>;
          return _json(switch (req.url.path) {
            '/v1/organization/text_watermarking' => {
              'object': 'organization.text_watermarking',
              'enabled_model_ids':
                  body['enabled_model_ids'] ?? ['gpt-6.3-astra'],
            },
            '/v1/organization/projects/proj-fixture/text_watermarking' => {
              'object': 'project.text_watermarking',
              'source': body.containsKey('enabled_model_ids')
                  ? 'project_override'
                  : 'organization_default',
              'enabled_model_ids':
                  body['enabled_model_ids'] ?? ['gpt-6.3-astra'],
            },
            _ => fail('Unexpected path'),
          });
        }),
      );
      addTearDown(admin.close);
      final defaults = admin.organization.textWatermarking;
      final project = admin.organization.projects.textWatermarking;
      expect((await defaults.retrieve()).enabledModelIds, ['gpt-6.3-astra']);
      expect(
        (await defaults.update(
          UpdateOrganizationTextWatermarkingRequest(enabledModelIds: const []),
        )).enabledModelIds,
        isEmpty,
      );
      expect(
        (await project.retrieve('proj-fixture')).source,
        ProjectTextWatermarkingSource.organizationDefault,
      );
      final override = await project.update(
        'proj-fixture',
        UpdateProjectTextWatermarkingRequest(enabledModelIds: const []),
      );
      expect(override.source, ProjectTextWatermarkingSource.projectOverride);
      expect(override.enabledModelIds, isEmpty);
      final inherited = await project.update(
        'proj-fixture',
        const UpdateProjectTextWatermarkingRequest.inherit(),
      );
      expect(
        inherited.source,
        ProjectTextWatermarkingSource.organizationDefault,
      );
      expect(
        requests
            .where((req) => req.method == 'POST')
            .map((req) => jsonDecode(req.body)),
        [
          {'enabled_model_ids': <String>[]},
          {'enabled_model_ids': <String>[]},
          {'source': 'organization_default'},
        ],
      );
    },
  );

  test('invalid policy combinations are rejected before transport', () {
    final admin = OpenAIAdminClient.withApiKey(
      'synthetic-admin',
      httpClient: MockClient((_) async => fail('Unexpected request')),
    );
    addTearDown(admin.close);
    final org = admin.organization;
    expect(
      () => org.profile.update(const UpdateOrganizationProfileRequest()),
      throwsFormatException,
    );
    const clearDescription = UpdateOrganizationProfileRequest(description: '');
    expect(clearDescription.validate, returnsNormally);
    expect(clearDescription.toJson(), {'description': ''});
    expect(
      () => org.profile.update(
        const UpdateOrganizationProfileRequest(title: '   '),
      ),
      throwsFormatException,
    );
    expect(
      () => org.apiKeySettings.update(
        const UpdateOrganizationApiKeySettingsRequest(),
      ),
      throwsFormatException,
    );
    expect(
      () => org.projects.textWatermarking.update(
        'proj-fixture',
        UpdateProjectTextWatermarkingRequest(
          source: ProjectTextWatermarkingSource.organizationDefault,
          enabledModelIds: const [],
        ),
      ),
      throwsFormatException,
    );
    expect(
      () => org.textWatermarking.update(
        UpdateOrganizationTextWatermarkingRequest(
          enabledModelIds: List.generate(101, (i) => 'model-$i'),
        ),
      ),
      throwsFormatException,
    );
    expect(
      () => UpdateOrganizationTextWatermarkingRequest.fromJson(const {
        'enabled_model_ids': null,
      }),
      throwsFormatException,
    );
  });

  test('watermarking conflicts surface as an Admin API error', () async {
    final admin = OpenAIAdminClient.withApiKey(
      'synthetic-admin',
      httpClient: MockClient(
        (_) async => _json({
          'error': {
            'message': 'Project model selection is incomplete.',
            'type': 'conflict_error',
            'code': 'text_watermarking_selection_incomplete',
          },
        }, status: 409),
      ),
    );
    addTearDown(admin.close);
    await expectLater(
      admin.organization.projects.textWatermarking.update(
        'proj-fixture',
        const UpdateProjectTextWatermarkingRequest.inherit(),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'status', 409)
            .having(
              (e) => e.code,
              'code',
              'text_watermarking_selection_incomplete',
            ),
      ),
    );
  });
}

http.Response _json(Object body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);
