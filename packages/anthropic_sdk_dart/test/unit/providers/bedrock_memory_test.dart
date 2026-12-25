import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00Z';
const _role = {'type': 'role_actor', 'role_id': 'rid', 'arn': 'private-role'};
const Map<String, dynamic> _summary = {
  'type': 'memory_store',
  'id': 'store',
  'name': 'notes',
  'created_at': _time,
  'updated_at': _time,
  'archived_at': null,
  'resource_arn': 'store-arn',
};
const Map<String, dynamic> _store = {
  ..._summary,
  'description': '',
  'metadata': {'topic': 'notes'},
  'backend': {'type': 'managed'},
  'created_by': _role,
};
const Map<String, dynamic> _entry = {
  'type': 'memory',
  'id': 'mem',
  'memory_store_id': 'store',
  'path': '/note',
  'content': 'hello',
  'content_size_bytes': 5,
  'content_sha256': 'abc',
  'memory_version_id': 'version',
  'created_at': _time,
  'updated_at': _time,
};
const Map<String, dynamic> _version = {
  'type': 'memory_version',
  'id': 'version',
  'memory_store_id': 'store',
  'memory_id': 'mem',
  'path': '/note',
  'operation': 'created',
  'content': 'hello',
  'content_size_bytes': 5,
  'content_sha256': 'abc',
  'created_by': {
    'type': 'session_actor',
    'session_id': 's',
    'session_thread_id': 'thread',
    'tool_use_id': 'tool',
  },
  'created_at': _time,
  'redacted_at': null,
  'redacted_by': null,
};

void main() {
  late MockHttpClient transport;
  late AnthropicBedrockAgentsClient client;
  late BedrockMemoryStoresResource stores;
  setUp(() {
    transport = MockHttpClient();
    client = AnthropicBedrockAgentsClient(
      region: 'us-west-2',
      credentials: () => const ClaudeAwsCredentials(
        accessKeyId: 'fixture',
        secretAccessKey: 'test-value',
      ),
      httpClient: transport,
      config: const AnthropicConfig(
        workspaceId: 'work',
        defaultHeaders: {
          'Anthropic-Beta': 'extra, extra',
          'Anthropic-User-Profile-Id': 'user',
        },
      ),
    );
    addTearDown(client.close);
    stores = client.memoryStores;
  });
  test(
    'future actors survive field collisions and session authors cannot redact',
    () {
      final future = {
        'type': 'future',
        'issuer': {'name': 'new'},
        'arn': 42,
      };
      final caller = BedrockActor.fromJson(future);
      expect(caller.issuer, isNull);
      expect(caller.arn, isNull);
      expect(caller.toJson(), future);
      expect(
        () => BedrockActor.fromJson(const {'type': ' '}),
        throwsFormatException,
      );
      final asCreator = {..._store, 'created_by': _version['created_by']};
      final asRedactor = {..._version, 'redacted_by': _version['created_by']};
      expect(
        () => BedrockMemoryStore.fromJson(asCreator),
        throwsFormatException,
      );
      expect(
        () => BedrockMemoryVersion.fromJson(asRedactor),
        throwsFormatException,
      );
      expect(
        BedrockActor.fromJson(const {
          'type': 'person_actor',
          'issuer': 'i',
          'subject': 's',
        }).subject,
        's',
      );
      expect(
        BedrockActor.fromJson(const {
          'type': 'root_user_actor',
          'arn': 'root',
        }).arn,
        'root',
      );
    },
  );
  void check(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
    String beta = 'extra,managed-agents-2026-04-01',
  }) {
    final r = transport.lastRequest! as http.Request;
    expect(r.method, method);
    expect(r.url.origin, 'https://bedrock.us-west-2.amazonaws.com');
    expect(r.url.path, '/anthropic/v1/memory_stores$path');
    expect(r.url.queryParameters, query);
    expect(r.headers['anthropic-beta'], beta);
    expect(r.headers['anthropic-version'], '2026-10-21');
    expect(r.headers['anthropic-workspace-id'], isNull);
    expect(r.headers['anthropic-user-profile-id'], isNull);
    expect(
      r.headers['authorization'],
      contains('/us-west-2/bedrock/aws4_request'),
    );
    expect(r.followRedirects, isFalse);
    expect(r.body.isEmpty ? null : jsonDecode(r.body), body);
  }

  test(
    'store lifecycle uses the control plane and preserves caller and AWS identity',
    () async {
      transport.queueJsonResponse(_store);
      final item = await stores.create(
        name: 'notes',
        backend: BedrockMemoryBackend.managed,
        betas: const ['next,extra'],
      );
      check(
        'POST',
        '',
        body: {
          'name': 'notes',
          'backend': {'type': 'managed'},
        },
        beta: 'extra,next,managed-agents-2026-04-01',
      );
      expect(item.createdBy?.roleId, 'rid');
      expect(item.backendType, 'managed');
      expect(item.resourceArn, 'store-arn');
      expect(item.toJson(), _store);
      expect(item.toString(), isNot(contains('private-role')));
      transport.queueJsonResponse({
        'data': [
          {..._summary, 'created_by_me': true},
        ],
        'next_page': 'next',
      });
      final page = await stores.list(
        includeArchived: false,
        createdAtGte: _time,
        createdByMe: true,
        limit: 1,
      );
      check(
        'GET',
        '',
        query: {
          'include_archived': 'false',
          'created_by_me': 'true',
          'created_at[gte]': _time,
          'limit': '1',
        },
      );
      expect(page.data.single.createdByMe, isTrue);
      transport.queueJsonResponse({'data': <Object?>[], 'next_page': null});
      expect(
        (await stores.list(
          page: page.nextPage,
          includeArchived: false,
          createdAtGte: _time,
          createdByMe: true,
          limit: 1,
        )).nextPage,
        isNull,
      );
      check(
        'GET',
        '',
        query: {
          'page': 'next',
          'include_archived': 'false',
          'created_by_me': 'true',
          'created_at[gte]': _time,
          'limit': '1',
        },
      );
      transport.queueJsonResponse(_store);
      expect(await stores.retrieve('s/t'), item);
      check('GET', '/s%2Ft');
      transport.queueJsonResponse(_store);
      await stores.update(
        's',
        const UpdateMemoryStoreParams(
          description: '',
          metadata: {'topic': null},
        ),
      );
      check(
        'POST',
        '/s',
        body: {
          'description': '',
          'metadata': {'topic': null},
        },
      );
      transport.queueJsonResponse({..._store, 'archived_at': _time});
      expect((await stores.archive('s')).archivedAt, DateTime.parse(_time));
      check('POST', '/s/archive');
      transport.queueJsonResponse({'type': 'memory_store_deleted', 'id': 's'});
      expect((await stores.delete('s')).id, 's');
      check('DELETE', '/s');
    },
  );
  test(
    'entries carry content, view, prefixes, preconditions and clears',
    () async {
      final entries = stores.memories('s');
      transport.queueJsonResponse(_entry);
      expect(
        (await entries.create(
          const CreateMemoryParams(path: '/note', content: 'hello'),
          view: MemoryView.full,
        )).content,
        'hello',
      );
      check(
        'POST',
        '/s/memories',
        query: {'view': 'full'},
        body: {'path': '/note', 'content': 'hello'},
      );
      transport.queueJsonResponse({
        'data': [
          _entry,
          {'type': 'memory_prefix', 'path': '/dir/'},
        ],
        'next_page': 'more',
      });
      final page = await entries.list(
        pathPrefix: '/',
        depth: 1,
        view: MemoryView.basic,
        limit: 2,
        page: 'next',
      );
      expect(page.data.last, isA<MemoryPrefix>());
      expect(page.nextPage, 'more');
      check(
        'GET',
        '/s/memories',
        query: {
          'path_prefix': '/',
          'depth': '1',
          'view': 'basic',
          'limit': '2',
          'page': 'next',
        },
      );
      transport.queueJsonResponse(_entry);
      await entries.retrieve('m', view: MemoryView.full);
      check('GET', '/s/memories/m', query: {'view': 'full'});
      transport.queueJsonResponse({..._entry, 'content': null});
      expect(
        (await entries.update(
          'm',
          const UpdateMemoryParams(
            content: null,
            precondition: ContentSha256Precondition(contentSha256: 'abc'),
          ),
        )).content,
        isNull,
      );
      check(
        'POST',
        '/s/memories/m',
        body: {
          'content': null,
          'precondition': {'type': 'content_sha256', 'content_sha256': 'abc'},
        },
      );
      transport.queueJsonResponse({'type': 'memory_deleted', 'id': 'm'});
      expect((await entries.delete('m', expectedContentSha256: 'abc')).id, 'm');
      check(
        'DELETE',
        '/s/memories/m',
        query: {'expected_content_sha256': 'abc'},
      );
      expect(
        () => entries.create(
          const CreateMemoryParams(path: '/..', content: null),
        ),
        throwsArgumentError,
      );
      expect(() => entries.list(depth: 2), throwsArgumentError);
      expect(transport.requests, hasLength(5));
    },
  );
  test(
    'version filters and redactions preserve typed actors and future fields',
    () async {
      final versions = stores.memoryVersions('s');
      transport.queueJsonResponse({
        'data': [_version],
        'next_page': null,
      });
      final page = await versions.list(
        memoryId: 'm',
        sessionId: 's',
        sessionThreadId: 'thread',
        toolUseId: 'tool',
        operation: MemoryVersionOperation.created,
        createdByMe: false,
        createdAtLte: _time,
        view: MemoryView.full,
      );
      check(
        'GET',
        '/s/memory_versions',
        query: {
          'memory_id': 'm',
          'session_id': 's',
          'session_thread_id': 'thread',
          'tool_use_id': 'tool',
          'operation': 'created',
          'created_by_me': 'false',
          'created_at[lte]': _time,
          'view': 'full',
        },
      );
      expect(page.data.single.createdBy.sessionThreadId, 'thread');
      expect(page.data.single.createdBy.toolUseId, 'tool');
      expect(page.data.single.toJson(), _version);
      final newer = {
        ..._version,
        'operation': 'future',
        'created_by': {
          'type': 'future',
          'x': [1],
        },
      };
      transport.queueJsonResponse(newer);
      final v = await versions.retrieve('v', view: MemoryView.full);
      check('GET', '/s/memory_versions/v', query: {'view': 'full'});
      expect(v.operation, MemoryVersionOperation.unknown);
      expect(v.toJson(), newer);
      expect(v.hashCode, BedrockMemoryVersion.fromJson(newer).hashCode);
      transport.queueJsonResponse({
        ..._version,
        'path': null,
        'content': null,
        'content_size_bytes': null,
        'content_sha256': null,
        'redacted_at': _time,
        'redacted_by': _role,
      });
      final receipt = await versions.redact('v');
      check('POST', '/s/memory_versions/v/redact');
      expect(receipt.redactedBy?.arn, 'private-role');
      expect(receipt.path, isNull);
      expect(receipt.content, isNull);
    },
  );
  test('reject malformed success and propagate provider request ID', () async {
    transport.queueJsonResponse(
      {'message': 'denied'},
      statusCode: 403,
      headers: {'x-amzn-requestid': 'aws-id'},
    );
    await expectLater(
      stores.list(),
      throwsA(isA<ApiException>().having((e) => e.requestId, 'id', 'aws-id')),
    );
    transport.queueJsonResponse({..._store, 'type': 'agent'});
    await expectLater(stores.retrieve('s'), throwsFormatException);
    transport.queueJsonResponse({'data': <Object?>[]});
    await expectLater(stores.list(), throwsFormatException);
    transport.queueJsonResponse(_store);
    await expectLater(stores.delete('s'), throwsFormatException);
    expect(() => stores.memories('..'), throwsArgumentError);
    client.close();
    await expectLater(stores.list(), throwsStateError);
    expect(transport.requests, hasLength(4));
  });
  test('explicit proxy base keeps its prefix and signs once', () async {
    var calls = 0;
    final proxy = AnthropicBedrockAgentsClient(
      baseUrl: 'https://fixture.invalid/proxy/?x=a&x=b',
      region: 'us-west-2',
      credentials: () {
        calls++;
        return const ClaudeAwsCredentials(
          accessKeyId: 'fixture',
          secretAccessKey: 'test-value',
        );
      },
      httpClient: transport,
    );
    addTearDown(proxy.close);
    transport.queueJsonResponse(_store);
    await proxy.memoryStores.retrieve('s');
    final r = transport.lastRequest!;
    expect(r.url.path, '/proxy/v1/memory_stores/s');
    expect(r.url.queryParametersAll, {
      'x': ['a', 'b'],
    });
    expect(
      r.headers['authorization'],
      contains('/us-west-2/bedrock/aws4_request'),
    );
    expect(calls, 1);
  });
}
