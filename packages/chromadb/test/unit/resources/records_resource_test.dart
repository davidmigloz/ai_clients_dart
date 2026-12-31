import 'dart:convert';

import 'package:chromadb/chromadb.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const Map<String, dynamic> _collectionJson = {
  'id': 'coll-uuid-123',
  'name': 'test-collection',
  'tenant': 'default_tenant',
  'database': 'default_database',
  'log_position': 0,
  'version': 1,
  'configuration_json': <String, dynamic>{},
};

class _FakeDataLoader implements DataLoader<Loadable> {
  final List<List<String>> calls = [];

  @override
  Future<Loadable> call(List<String> uris) async {
    calls.add(uris);
    return [for (final uri in uris) 'data:$uri'];
  }
}

void main() {
  group('Include.data', () {
    late List<Map<String, dynamic>> bodies;
    late ChromaClient client;

    setUp(() {
      bodies = [];
      client = ChromaClient(
        httpClient: MockClient((request) async {
          final path = request.url.path;
          Map<String, dynamic> json = _collectionJson;
          if (path.endsWith('/get') || path.endsWith('/query')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            bodies.add(body);
            final ids = ['a', 'b', 'c'];
            final uris = ['file:a', null, 'file:c'];
            final isQuery = path.endsWith('/query');
            json = {
              'ids': isQuery ? [ids] : ids,
              'uris': isQuery ? [uris] : uris,
              'include': body['include'],
            };
          }
          return http.Response(
            jsonEncode(json),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.close);
    });

    test('getRecords sends uris instead of data', () async {
      await client
          .records('coll-uuid-123')
          .getRecords(include: [Include.documents, Include.data]);

      expect(bodies.single['include'], ['documents', 'uris']);
    });

    test('query sends uris instead of data', () async {
      await client
          .records('coll-uuid-123')
          .query(
            queryEmbeddings: [
              [1.0],
            ],
            include: [Include.documents, Include.data],
          );

      expect(bodies.single['include'], ['documents', 'uris']);
    });

    test('does not duplicate uris', () async {
      await client
          .records('coll-uuid-123')
          .getRecords(include: [Include.uris, Include.data]);

      expect(bodies.single['include'], ['uris']);
    });

    test('get uses the fields requested before the first await', () async {
      final loader = _FakeDataLoader();
      final collection = await client.getCollection(
        name: 'test-collection',
        dataLoader: loader,
      );

      final include = [Include.data];
      final pending = collection.get(include: include);
      include.clear();
      final response = await pending;

      expect(loader.calls, [
        ['file:a', 'file:c'],
      ]);
      expect(response.data, ['data:file:a', '', 'data:file:c']);
      expect(response.uris, isNull);
      expect(response.include, [Include.data]);
      expect(GetResponse.fromJson(response.toJson()), response);
    });

    test('peek loads data and forwards the limit', () async {
      final collection = await client.getCollection(
        name: 'test-collection',
        dataLoader: _FakeDataLoader(),
      );

      final response = await collection.peek(limit: 3, include: [Include.data]);

      expect(bodies.single, {
        'limit': 3,
        'include': ['uris'],
      });
      expect(response.data, ['data:file:a', '', 'data:file:c']);
      expect(response.uris, isNull);
      expect(response.include, [Include.data]);
    });

    test('requesting only uris skips data loading', () async {
      final loader = _FakeDataLoader();
      final collection = await client.getCollection(
        name: 'test-collection',
        dataLoader: loader,
      );

      final response = await collection.get(include: [Include.uris]);

      expect(loader.calls, isEmpty);
      expect(response.data, isNull);
      expect(response.uris, ['file:a', null, 'file:c']);
      expect(response.include, [Include.uris]);
    });

    test('query loads data and keeps requested uris', () async {
      final collection = await client.getCollection(
        name: 'test-collection',
        dataLoader: _FakeDataLoader(),
      );

      final include = [Include.uris, Include.data];
      final pending = collection.query(
        queryEmbeddings: [
          [1.0],
        ],
        include: include,
      );
      include.clear();
      final response = await pending;

      expect(bodies.single['include'], ['uris']);
      expect(response.include, [Include.uris, Include.data]);
      expect(response.data, [
        ['data:file:a', '', 'data:file:c'],
      ]);
      expect(response.uris, [
        ['file:a', null, 'file:c'],
      ]);
      expect(QueryResponse.fromJson(response.toJson()), response);
    });

    test('get, peek and query throw without a data loader', () async {
      final collection = await client.getCollection(name: 'test-collection');

      await expectLater(
        collection.get(include: [Include.data]),
        throwsStateError,
      );
      await expectLater(
        collection.peek(include: [Include.data]),
        throwsStateError,
      );
      await expectLater(
        collection.query(
          queryEmbeddings: [
            [1.0],
          ],
          include: [Include.data],
        ),
        throwsStateError,
      );
      expect(bodies, isEmpty);
    });
  });
}
