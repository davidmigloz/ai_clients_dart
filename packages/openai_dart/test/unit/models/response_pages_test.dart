import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'vector store file discriminators, extensions and explicit container size',
    () {
      final row = <String, dynamic>{
        'object': 'vector_store.file',
        'id': 'f',
        'usage_bytes': 0,
        'created_at': 1,
        'vector_store_id': 'vs',
        'status': 'future',
        'last_error': {
          'code': 'invalid_file',
          'message': 'invalid',
          'trace': {'provider': 'test'},
        },
      };
      for (final chunk in <Map<String, dynamic>>[
        {},
        {'type': 7},
        {'type': ' '},
        {
          'type': 'static',
          'static': {'max_chunk_size_tokens': 1024},
        },
      ]) {
        expect(
          () => VectorStoreFile.fromJson({...row, 'chunking_strategy': chunk}),
          throwsFormatException,
        );
      }
      expect(
        () => VectorStoreFile.fromJson({
          ...row,
          'last_error': const <String, dynamic>{},
        }),
        throwsFormatException,
      );
      for (final chunk in [
        {'type': 'future', 'future': 1},
        {
          'type': 'static',
          'static': {
            'max_chunk_size_tokens': 1024,
            'chunk_overlap_tokens': 128,
            'future': 42,
          },
          'future': 1,
        },
      ]) {
        final input = {...row, 'chunking_strategy': chunk};
        final file = VectorStoreFile.fromJson(input);
        expect(file.status, VectorStoreFileStatus.unknown);
        expect(file.toJson(), input);
      }
      const file = ContainerFile(
        object: 'container.file',
        id: 'f',
        containerId: 'c',
        createdAt: 1,
        path: 'file',
      );
      expect(ContainerFile.fromJson(file.toJson()).bytes, isNull);
    },
  );

  test('partial usage costs keep sparse values distinct from billing', () {
    const json = {
      'object': 'organization.costs.result',
      'amount': {'value': 1},
    };
    final cost = OrganizationUsageCost.fromJson(json);
    expect(cost.value, 1);
    expect(cost.currency, isNull);
    expect(cost.toJson(), json);
    expect(() => OrganizationCostResult.fromJson(json), throwsFormatException);
    expect(
      () => OrganizationUsageCost.fromJson(const {
        'object': 'organization.costs.result',
        'amount': {'value': 'zero'},
      }),
      throwsFormatException,
    );
    expect(
      const SkillList(object: 'list', data: [], hasMore: false).toJson(),
      containsPair('last_id', null),
    );
  });
  test('constructor nulls, cursor edits and future file purpose', () {
    const value = VectorStore(
      id: 'vs',
      object: 'vector_store',
      createdAt: 1,
      usageBytes: 0,
      metadata: {},
      name: null,
      status: VectorStoreStatus.completed,
      expiresAtWasNull: true,
      fileCounts: VectorStoreFileCounts(
        inProgress: 0,
        completed: 0,
        failed: 0,
        cancelled: 0,
        total: 0,
      ),
    );
    for (final key in ['name', 'expires_at', 'last_active_at']) {
      expect(value.toJson(), containsPair(key, null));
    }
    final legacy = ModelList.fromJson(const {'data': <Object>[]});
    expect(() => legacy.copyWith(lastId: () => 'c'), throwsArgumentError);
    const json = {
      'id': 'f',
      'object': 'file',
      'filename': 'f',
      'created_at': 1,
      'purpose': 'future',
      'bytes': null,
    };
    final file = FileObject.fromJson(json);
    expect(file.purpose, FilePurpose.unknown);
    expect(file.toJson(), json);
    expect(file.purpose.toJson, throwsArgumentError);
    expect(
      () => ContainerFile.fromJson(const {
        'id': 'f',
        'container_id': 'cntr',
        'created_at': 1,
        'path': 'f',
        'source': 'user',
      }),
      throwsFormatException,
    );
  });
  const skill = {
    'object': 'skill',
    'id': 's',
    'name': 'name',
    'description': 'desc',
    'created_at': 1,
    'default_version': '1',
    'latest_version': '1',
  };
  const store = {
    'id': 'vs',
    'object': 'vector_store',
    'usage_bytes': 0,
    'created_at': 1,
    'status': 'completed',
    'last_active_at': null,
    'name': 'a',
    'file_counts': {
      'completed': 0,
      'failed': 0,
      'cancelled': 0,
      'in_progress': 0,
      'total': 0,
    },
    'metadata': null,
  };
  const page = {'object': 'list', 'data': <Object>[], 'has_more': true};
  test('unusable cursors and malformed rows fail with context', () {
    for (final read in <Object Function(Map<String, dynamic>)>[
      SkillList.fromJson,
      SkillVersionList.fromJson,
      ContainerFileList.fromJson,
      VectorStoreList.fromJson,
      VectorStoreFileList.fromJson,
      ResponseList.fromJson,
      InputItemList.fromJson,
      ConversationItemList.fromJson,
      FileList.fromJson,
    ]) {
      for (final cursor in [null, ' ', 3]) {
        expect(() => read({...page, 'last_id': cursor}), throwsFormatException);
      }
      expect(
        () => read({
          ...page,
          'last_id': 'ok',
          'data': [false],
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'field',
            contains('data[0]'),
          ),
        ),
      );
    }
    expect(
      () => Skill.fromJson(Map<String, dynamic>.of(skill)..['object'] = null),
      throwsFormatException,
    );
    expect(
      () => Skill.fromJson(Map<String, dynamic>.of(skill)..['id'] = null),
      throwsFormatException,
    );
    expect(
      () =>
          Skill.fromJson(Map<String, dynamic>.of(skill)..['object'] = 'other'),
      throwsFormatException,
    );
    expect(
      () => OrganizationReportPage.fromJson(
        Map.of(page)..['object'] = 'page',
        OrganizationCostResult.fromJson,
      ),
      throwsFormatException,
    );
  });
  test(
    'mixed provider metadata remains immutable across page and model copies',
    () {
      final nested = [1];
      final input = {
        'object': 'list',
        'data': [
          {
            ...store,
            'status': 'future',
            'metadata': {'nested': nested},
          },
          store,
        ],
        'has_more': false,
        'first_id': null,
      };
      final parsed = VectorStoreList.fromJson(input);
      expect(parsed.data.first.status, VectorStoreStatus.unknown);
      expect(parsed.data.last.isReady, isTrue);
      expect(parsed.toJson(), input);
      nested.clear();
      final metadata = parsed.data.first.rawJson['metadata'] as Map;
      expect(metadata['nested'], [1]);
      expect(
        () => (metadata['nested'] as List).clear(),
        throwsUnsupportedError,
      );
      final model = ModelList.fromJson(const {
        'data': [
          {'id': 'one', 'shutdown_date': 3, 'owned_by': null},
        ],
        'future': true,
      });
      expect(model.copyWith().toJson(), model.toJson());
      final edited = model.data.single.copyWith(shutdownDate: () => 'tomorrow');
      expect(edited.toJson()['shutdown_date'], 'tomorrow');
      expect(
        edited.copyWith(shutdownDate: () => null).toJson(),
        containsPair('shutdown_date', null),
      );
      expect(model.copyWith(data: [edited]).toJson()['future'], true);
    },
  );
  test(
    'file, token count and store responses retain fields, validate payloads',
    () {
      final f = {
        'id': 'f',
        'filename': 'f',
        'object': 'file',
        'purpose': 'assistants',
        'bytes': null,
        'created_at': 1,
        'status': 'staging',
        'status_details': {'x': 1},
      };
      expect(FileObject.fromJson(f).toJson(), f);
      expect(
        () => FileObject.fromJson({...f, 'bytes': 1.5}),
        throwsFormatException,
      );
      final a = {
        'id': 's',
        'created_at': 1,
        'metadata': {'future': 1},
        'name': null,
        'extra': true,
      };
      expect(AgentStore.fromJson(a).metadata, isNull);
      expect(AgentStore.fromJson(a).toJson(), a);
      expect(
        () => InputTokenCountResponse.fromJson(const {}),
        throwsFormatException,
      );
      expect(
        () => InputTokenCountResponse.fromJson(const {
          'input_tokens': 2,
          'object': null,
        }),
        throwsFormatException,
      );
      expect(
        InputTokenCountResponse.fromJson(const {'input_tokens': 0}).inputTokens,
        0,
      );
    },
  );
  test('usage preserves every row and extension in server order', () async {
    const completion = {
      'object': 'organization.usage.completions.result',
      'input_tokens': 2,
      'output_tokens': 3,
      'num_model_requests': 1,
      'model': 42,
    };
    const embedding = {
      'object': 'organization.usage.embeddings.result',
      'input_tokens': 1,
      'num_model_requests': 1,
    };
    const json = {
      'object': 'page',
      'extra': true,
      'has_more': false,
      'data': [
        {
          'object': 'bucket',
          'start_time': 1,
          'end_time': 2,
          'extra': null,
          'results': [completion, embedding],
        },
      ],
    };
    final transport = MockClient(
      (_) async => http.Response(
        jsonEncode(json),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    final admin = OpenAIAdminClient.withApiKey(
      'synthetic',
      httpClient: transport,
    );
    addTearDown(admin.close);
    final result = await admin.organization.usage.completions(startTime: 1);
    expect(result.toJson(), json);
    final b = result.data.single;
    expect(() => b.results, throwsStateError);
    expect((b.allResults.first as OrganizationCompletionUsage).model, isNull);
    expect((b.allResults.last as AdminUsageEmbeddingsResult).inputTokens, 1);
    expect(
      () => OrganizationCompletionUsage.fromJson(
        Map<String, dynamic>.of(completion)..['output_tokens'] = null,
      ),
      throwsFormatException,
    );
  });
  test(
    'skills upload distinguishes directories from a single archive',
    () async {
      final requests = <http.Request>[];
      final transport = MockClient((r) async {
        requests.add(r);
        return http.Response(
          jsonEncode(
            r.url.path.endsWith('versions')
                ? {
                    ...skill,
                    'object': 'skill.version',
                    'version': '1',
                    'skill_id': 's',
                  }
                : skill,
          ),
          200,
        );
      });
      final client = OpenAIClient(
        config: const OpenAIConfig(baseUrl: 'https://fixture.invalid/v1'),
        httpClient: transport,
      );
      addTearDown(client.close);
      const file = SkillUploadFile(filename: 'dir/SKILL.md', bytes: [1, 2]);
      await client.skills.create([file, file]);
      await client.skills.versions.create('x/y', [file], isDefault: true);
      await client.skills.create([
        const SkillUploadFile(filename: 'skill.ZIP', bytes: [255]),
      ]);
      expect('name="files[]"'.allMatches(requests.first.body).length, 2);
      expect(requests[1].body, contains('name="files[]"'));
      expect(requests[1].url.pathSegments, contains('x/y'));
      expect(latin1.decode(requests.last.bodyBytes), contains('name="files"'));
      for (final files in [
        List.filled(501, file),
        [
          const SkillUploadFile(filename: 'x', bytes: [300]),
        ],
      ]) {
        await expectLater(client.skills.create(files), throwsArgumentError);
        await expectLater(
          client.skills.versions.create('s', files),
          throwsArgumentError,
        );
      }
      expect(requests, hasLength(3));
    },
  );
}
