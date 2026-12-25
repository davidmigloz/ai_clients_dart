import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

GoogleAIClient _client(
  List<String> paths, [
  GoogleAIConfig config = const GoogleAIConfig(),
]) {
  final transport = MockClient((request) async {
    expect(request.method, 'GET');
    paths.add(request.url.path);
    return http.Response(
      request.url.path.contains('/operations/') ? '{"done":true}' : '{}',
      200,
    );
  });
  final client = GoogleAIClient(config: config, httpClient: transport);
  addTearDown(transport.close);
  addTearDown(client.close);
  return client;
}

void main() {
  test(
    'nested operation polls use complete names across Developer families',
    () async {
      final paths = <String>[];
      final client = _client(paths);
      for (final parent in [
        'corpora/c',
        'fileSearchStores/f',
        'fileSearchStores/f/upload',
        'generatedFiles/g',
        'models/m',
        'tunedModels/t',
      ]) {
        final name = '$parent/operations/op';
        expect((await client.getOperation(name: name)).done, isTrue);
        expect(paths.last, '/v1beta/$name');
      }
      final stable = _client(
        paths,
        const GoogleAIConfig(apiVersion: ApiVersion.v1),
      );
      await stable.getOperation(name: 'models/m/operations/op');
      expect(paths.last, '/v1/models/m/operations/op');
    },
  );
  test('nested lists use caller parent or model ID once', () async {
    final paths = <String>[];
    final client = _client(paths);
    await client.corpora.documents(corpus: 'corpora/c').list();
    await client.corpora.permissions(parent: 'corpora/c').list();
    await client.tunedModels.permissions(parent: 'tunedModels/t').list();
    await client.models.operations(model: 'm').list();
    await client.tunedModels.operations(tunedModel: 't').list();
    await client.generatedFiles.list();
    expect(paths, [
      '/v1beta/corpora/c/documents',
      '/v1beta/corpora/c/permissions',
      '/v1beta/tunedModels/t/permissions',
      '/v1beta/models/m/operations',
      '/v1beta/tunedModels/t/operations',
      '/v1beta/generatedFiles',
    ]);
  });
  test(
    'qualified Cloud operation preserves numeric project exactly once',
    () async {
      final paths = <String>[];
      const name = 'projects/123/locations/global/operations/op';
      final cloud = _client(
        paths,
        GoogleAIConfig.vertexAI(
          projectId: 'alias',
          location: 'global',
          authProvider: const NoAuthProvider(),
        ),
      );
      await cloud.getOperation(name: name);
      await cloud.models.operations(model: 'm').get(name: name);
      expect(paths, ['/v1/$name', '/v1/$name']);
      final express = _client(
        paths,
        const GoogleAIConfig(
          apiVersion: ApiVersion.v1,
          apiMode: ApiMode.vertexAI,
          baseUrl: 'https://example.test',
        ),
      );
      await expectLater(
        express.getOperation(name: name),
        throwsUnsupportedError,
      );
      expect(paths, hasLength(2));
    },
  );
}
