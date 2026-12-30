import 'dart:typed_data';

import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'detached metadata remains stable on constructed pages and copied values',
    () {
      final values = ['future'];
      final extras = {'extra': values};
      final page = WorkloadIdentityCursorPage<WorkloadIdentityProvider>(
        additionalProperties: extras,
        data: const [],
        firstId: null,
        lastId: null,
        hasMore: false,
      );
      final copy = page.copyWith();
      final session = ChatSessionHistory(
        enabled: true,
        additionalProperties: extras,
      ).copyWith();
      final hash = page.hashCode;
      values.clear();
      extras.clear();
      expect(page.hashCode, hash);
      for (final data in [page.toJson(), copy.toJson(), session.toJson()]) {
        expect(data['extra'], ['future']);
        expect((data['extra'] as List).clear, throwsUnsupportedError);
      }
    },
  );

  test('stored custom results keep provider fields out of requests', () {
    final data = {
      'type': 'custom_tool_call_output',
      'id': 'r',
      'call_id': 'call',
      'output': 'yes',
      'caller': null,
      'status': 'future',
      'created_by': {'agent': 'x'},
      'extension': [1],
    };
    final result = Item.fromResourceJson(data) as CustomToolCallOutputInputItem;
    expect(result.copyWith().toJson(), data);
    expect(result.copyWith(callId: 'edited').toJson(), {
      ...data,
      'call_id': 'edited',
    });
    expect(
      result.copyWith(status: null, createdBy: null).toJson(),
      {...data}
        ..remove('status')
        ..remove('created_by'),
    );
    expect(result.toInputJson(), {
      'type': 'custom_tool_call_output',
      'id': 'r',
      'call_id': 'call',
      'output': 'yes',
    });
    for (final key in ['call_id', 'output', 'type']) {
      expect(
        () => CustomToolCallOutputInputItem.fromJson({...data, key: null}),
        throwsFormatException,
      );
    }
  });
  test('typed page copies keep continuation and collection invariants', () {
    final raw = {
      'object': 'list',
      'data': <Object>[],
      'has_more': true,
      'last_id': 'f',
      'first_id': 'f',
    };
    final files = FileList.fromJson(raw);
    final list = <FileObject>[];
    final page = files.copyWith(data: list);
    expect(page.data.clear, throwsUnsupportedError);
    expect(identical(list, page.data), isFalse);
    expect(() => files.copyWith(lastId: null), throwsFormatException);
    expect(() => files.copyWith(hasMore: null), throwsFormatException);
    expect(
      () => VectorStoreList.fromJson(raw).copyWith(lastId: ' '),
      throwsFormatException,
    );
    expect(
      () => VectorStoreFileList.fromJson(raw).copyWith(lastId: null),
      throwsFormatException,
    );
    expect(
      () => ThreadItemList.fromJson(raw).copyWith(lastId: null),
      throwsFormatException,
    );
    expect(
      () => ChatkitThreadList.fromJson(raw).copyWith(lastId: null),
      throwsFormatException,
    );
    final WorkloadIdentityCursorPage<WorkloadIdentityProvider> providers =
        WorkloadIdentityCursorPage<WorkloadIdentityProvider>.fromJson({
          ...raw,
          'future': 1,
        }, WorkloadIdentityProvider.fromJson).copyWith();
    expect(providers.toJson()['future'], 1);
    expect(() => providers.copyWith(lastId: null), throwsFormatException);
    final AgentStorePage<AgentStore> stores =
        AgentStorePage<AgentStore>.fromJson(const {
          'object': 'page',
          'data': <Object>[],
          'has_more': true,
          'next': 'a',
        }, AgentStore.fromJson).copyWith();
    expect(() => stores.copyWith(next: null), throwsFormatException);
  });
  test('copied requests detach buffers and collection literals', () {
    final bytes = Uint8List.fromList([42]);
    final part = AddUploadPartRequest(data: bytes).copyWith();
    bytes[0] = 255;
    expect(part.data.first, 42);
    expect(() => part.data[0] = 1, throwsUnsupportedError);
    final ids = ['one'];
    final metadata = {'a': 'b'};
    final completed = CompleteUploadRequest(partIds: ids).copyWith();
    final vector = CreateVectorStoreRequest(
      fileIds: ids,
      metadata: metadata,
    ).copyWith();
    ids.clear();
    metadata.clear();
    expect(completed.partIds, ['one']);
    expect(vector.metadata, {'a': 'b'});
    expect(vector.fileIds, ['one']);
    expect(vector.copyWith(fileIds: [], metadata: {}).metadata, isEmpty);
    expect(AgentStoreRequest().copyWith(metadata: {}).metadata, isEmpty);
    expect(
      UpdateOrganizationTextWatermarkingRequest()
          .copyWith(enabledModelIds: [])
          .enabledModelIds,
      isEmpty,
    );
    expect(() => vector.copyWith(fileIds: [1]), throwsArgumentError);
    final variables = {
      'v': [1],
    };
    final workflow = const ChatkitWorkflow(
      id: 'w',
    ).copyWith(stateVariables: variables);
    final schema = const JsonSchemaFormat(
      name: 'schema',
      schema: {},
    ).copyWith(schema: variables);
    variables['v']!.clear();
    expect(workflow.stateVariables!['v'], [1]);
    expect(schema.schema['v'], [1]);
    final frames = [const VideoFrame(timestampSeconds: 1)];
    expect(
      VideoMedia(
        frames: frames,
      ).copyWith(frames: frames.where((_) => true)).frames,
      frames,
    );
  });
  test(
    'credential clears reject conflicts and webhook edits retain siblings',
    () {
      final settings = CreateProjectServiceAccountApiKeyRequest();
      expect(
        () => settings.copyWith(
          expiresInSeconds: 120,
          clearExpiresInSeconds: true,
        ),
        throwsFormatException,
      );
      expect(
        () => settings.copyWith(
          spendLimit: ProjectKeySpendLimit(thresholdAmount: 100),
          clearSpendLimit: true,
        ),
        throwsFormatException,
      );
      expect(
        settings
            .copyWith(expiresInSeconds: 120)
            .copyWith(clearExpiresInSeconds: true)
            .toJson(),
        {'expires_in_seconds': null},
      );
      final data = {
        'webhook': {'enabled': false, 'future': 42},
        'ext': 1,
      };
      expect(
        HealthAlertNotifications.fromJson(
          data,
        ).copyWith(webhookEnabled: true).toJson(),
        {
          'webhook': {'enabled': true, 'future': 42},
          'ext': 1,
        },
      );
    },
  );
  test(
    'assigning current enum fallback retains the original upload tokens',
    () {
      final data = {
        'id': 'f',
        'object': 'upload',
        'filename': 'f.txt',
        'bytes': 123,
        'created_at': 1,
        'purpose': 'future',
        'status': 'future_complete',
      };
      final upload = Upload.fromJson(data);
      expect(
        upload
            .copyWith(purpose: upload.purpose, status: upload.status)
            .toJson(),
        data,
      );
    },
  );

  test(
    'generated images preserve descriptive metadata but validate payloads',
    () {
      final data = {
        'url': null,
        'b64_json': 'AQ==',
        'revised_prompt': 42,
        'ext': [1],
      };
      final image = GeneratedImage.fromJson(data);
      expect(image.revisedPrompt, isNull);
      expect(image.copyWith().toJson(), data);
      expect(
        image.copyWith(revisedPrompt: null).toJson(),
        isNot(contains('revised_prompt')),
      );
      expect(
        image.copyWith(revisedPrompt: 'a').toJson()['revised_prompt'],
        'a',
      );
      expect(
        () => ImageResponse.fromJson({
          'created': 1,
          'data': [
            data,
            const {'b64_json': 42},
          ],
        }),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'field',
            contains('data[1]'),
          ),
        ),
      );
      final usage = {
        'model': 'm',
        'input_tokens': 1,
        'output_tokens': 2,
        'reasoning_tokens': 1,
        'total_tokens': 3,
        'vendor': false,
      };
      expect(SvgUsage.fromJson(usage).copyWith().toJson(), usage);
    },
  );

  test('file copies retain future status and extensions until replaced', () {
    final data = {
      'id': 'f',
      'object': 'file',
      'filename': 'f.txt',
      'bytes': null,
      'created_at': 1,
      'purpose': 'future',
      'status': {'type': 'private'},
      'status_details': null,
      'future': [1],
    };
    final file = FileObject.fromJson(data);
    expect(file.copyWith().toJson(), data);
    final copy = file.copyWith(
      filename: 'copy.txt',
      bytes: 3,
      status: null,
      statusDetails: 'updated',
    );
    expect(
      copy.toJson(),
      {...data, 'filename': 'copy.txt', 'bytes': 3, 'status_details': 'updated'}
        ..remove('status'),
    );
    expect(file.toJson(), data);
    expect((copy.rawJson['future'] as List).clear, throwsUnsupportedError);
  });
  test('vector copies preserve unknown statuses and nested values', () {
    final row = {
      'id': 'f',
      'object': 'vector_store.file',
      'vector_store_id': 'vs',
      'created_at': 1,
      'usage_bytes': 0,
      'attributes': null,
      'status': 'future',
      'last_error': {
        'code': 'invalid_file',
        'message': 'invalid',
        'trace': true,
      },
      'chunking_strategy': {'type': 'other', 'future': 1},
    };
    final file = VectorStoreFile.fromJson(row);
    expect(file.copyWith().toJson(), row);
    expect(
      file.copyWith(lastError: null, attributes: const {'key': 'a'}).toJson(),
      {
        ...row,
        'last_error': null,
        'attributes': {'key': 'a'},
      },
    );
    final store = {
      'id': 'vs',
      'object': 'vector_store',
      'usage_bytes': 0,
      'created_at': 1,
      'name': 'a',
      'metadata': null,
      'expires_at': null,
      'status': 'future',
      'file_counts': {
        'completed': 0,
        'in_progress': 0,
        'failed': 0,
        'cancelled': 0,
        'total': 0,
        'future': true,
      },
    };
    final received = VectorStore.fromJson(store);
    expect(received.copyWith().toJson(), store);
    expect(
      received
          .copyWith(metadata: const <String, String>{}, name: null)
          .toJson(),
      {...store, 'metadata': <String, String>{}, 'name': null},
    );
  });
  test('vector writes distinguish omission, null and replacements', () {
    const request = ModifyVectorStoreRequest(name: 'draft');
    expect(request.copyWith().toJson(), {'name': 'draft'});
    expect(request.copyWith(name: null).toJson(), {'name': null});
    expect(request.copyWith(clearName: true).toJson(), {'name': null});
    expect(request.copyWith(name: null, clearName: false).toJson(), isEmpty);
    expect(request.copyWith(name: null).copyWith(name: 'final').toJson(), {
      'name': 'final',
    });
    final search = VectorStoreSearchRequest(
      query: 'q',
      ranker: 'auto',
      scoreThreshold: 0.1,
    );
    expect(search.copyWith().toJson(), search.toJson());
    expect(search.copyWith(ranker: null).toJson()['ranking_options'], {
      'score_threshold': 0.1,
    });
    expect(search.copyWith(ranker: null, scoreThreshold: null).toJson(), {
      'query': 'q',
    });
    final batch = CreateVectorStoreFileBatchRequest(fileIds: const ['a']);
    final files = batch.copyWith(
      files: [const CreateVectorStoreFileRequest(fileId: 'b')],
    );
    expect(files.copyWith().toJson(), files.toJson());
    expect(files.copyWith(fileIds: ['a']).toJson(), batch.toJson());
    expect(
      () => batch.copyWith(fileIds: ['a'], files: []),
      throwsArgumentError,
    );
  });
  test('compaction copies apply edits only to selected response fields', () {
    final compact = {
      'id': 'c',
      'object': 'response.compaction',
      'created_at': 1,
      'output': <Object>[],
      'usage': {'input_tokens': 2, 'output_tokens': 1, 'total_tokens': 3},
      'service_tier': 7,
      'image': 'custom',
      'extra': [1],
    };
    final value = ResponseCompaction.fromJson(compact);
    expect(value.serviceTier, isNull);
    expect(value.copyWith().toJson(), compact);
    final changed = value
        .copyWith(serviceTier: 'fast', image: null)
        .copyWith(createdAt: 2);
    expect(
      changed.toJson(),
      {...compact, 'service_tier': 'fast', 'created_at': 2}..remove('image'),
    );
    for (final key in ['id', 'created_at', 'usage', 'output', 'object']) {
      expect(
        () => ResponseCompaction.fromJson({...compact, key: null}),
        throwsFormatException,
        reason: key,
      );
    }
    expect(
      () => ResponseCompaction.fromJson({
        ...compact,
        'output': const [42],
      }),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'context',
          contains('output[0]'),
        ),
      ),
    );
  });
  test('received video and generated tool edits leave siblings untouched', () {
    final raw = {
      'timestamp_seconds': 1.5,
      'image_url': 'before',
      'vendor': true,
    };
    final frame = VideoFrame.fromJson(raw);
    expect(frame.copyWith().toJson(), raw);
    expect(
      frame.copyWith(timestampSeconds: 2).copyWith(imageUrl: null).toJson(),
      {'timestamp_seconds': 2, 'vendor': true},
    );
    final image = ResolvedImageOptions.fromJson(const {
      'context_compression': 'enabled',
      'extra': true,
    });
    expect(
      image
          .copyWith(
            contextCompression: ResolvedImageContextCompression.disabled,
          )
          .toJson(),
      {'context_compression': 'disabled', 'extra': true},
    );
    final tool = ApplyPatchTool();
    expect(tool.copyWith().toJson(), tool.toJson());
    expect(tool.copyWith(allowedCallers: null).toJson(), {
      'type': 'apply_patch',
      'allowed_callers': null,
    });
  });
  test(
    'agent metadata clears explicitly and optional workload edits retain presence',
    () {
      final raw = {
        'id': 's',
        'created_at': 1,
        'name': 'demo',
        'metadata': {'a': 'b'},
        'ext': 1,
      };
      final store = AgentStore.fromJson(raw);
      expect(store.copyWith(metadata: null).toJson(), {
        ...raw,
        'metadata': null,
      });
      final update = UpdateWorkloadIdentityProviderRequest(enabled: true);
      expect(update.copyWith().toJson(), {'enabled': true});
      final cleared = update.copyWith(description: null);
      expect(cleared.copyWith().toJson(), {
        'enabled': true,
        'description': null,
      });
      expect(cleared.copyWith(description: 'a').toJson()['description'], 'a');
      final alert = UpdateHealthAlertRuleRequest(
        expectedVersion: 1,
        enabled: false,
      );
      expect(alert.copyWith(expectedVersion: 2).toJson(), {
        'expected_version': 2,
        'enabled': false,
      });
      expect(alert.copyWith(removeEnabled: true).toJson(), {
        'expected_version': 1,
      });
    },
  );
  test('Live filter changes do not resurrect nulls or drop extensions', () {
    final data = {
      'tool_names': ['a'],
      'read_only': null,
      'extra': true,
    };
    final filter = LiveMCPToolFilter.fromJson(data);
    expect(filter.copyWith().toJson(), data);
    expect(filter.copyWith(toolNames: null, readOnly: true).toJson(), {
      'read_only': true,
      'extra': true,
    });
  });
}
