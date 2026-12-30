import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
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
