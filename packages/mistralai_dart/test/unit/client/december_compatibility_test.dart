import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'agent copies preserve identity, timestamps and history across edits',
    () {
      final agent = Agent.fromJson(const {
        'id': 'a',
        'name': 'A',
        'model': 'm',
        'versions': [1, 2],
        'handoffs': ['other'],
        'metadata': {'team': 'blue'},
        'description': 'original',
        'created_at': '2026-01-01T00:00:00Z',
      });
      final edited = agent.copyWith(
        name: 'B',
        description: null,
        handoffs: null,
      );
      expect(edited, agent);
      expect(edited.hashCode, agent.hashCode);
      expect(edited.name, 'B');
      expect(edited.description, isNull);
      expect(edited.handoffs, isNull);
      expect(edited.metadata, agent.metadata);
      expect(edited.createdAt, agent.createdAt);
      expect(Agent.fromJson(edited.toJson()).versions, [1, 2]);
      expect(edited.copyWith(id: 'other'), isNot(agent));
    },
  );
  test('tool indices can be cleared before replay', () {
    const call = ToolCall(
      id: 'call',
      function: FunctionCall(name: 'test', arguments: '{}'),
      index: 2,
    );
    expect(call.copyWith(), call);
    final history = call.copyWith(index: null);
    expect(history.toJson(), {
      'type': 'function',
      'id': 'call',
      'function': {'name': 'test', 'arguments': '{}'},
    });
    expect(ToolCall.fromJson(history.toJson()), history);
  });
  test('offset pagination stays consistent through copy and replay', () {
    const direct = LibraryList(
      data: [],
      pagination: PaginationInfo(
        totalItems: 3,
        totalPages: 2,
        currentPage: 1,
        pageSize: 2,
        hasMore: true,
      ),
    );
    expect(direct.total, 3);
    expect(direct.hasMore, isTrue);
    expect(direct.copyWith(), direct);
    final original = LibraryList.fromJson(const {
      'object': 'list',
      'data': <dynamic>[],
      'pagination': {
        'total_items': 3,
        'total_pages': 2,
        'current_page': 1,
        'page_size': 2,
        'has_more': true,
      },
    });
    expect(original, direct);
    expect(LibraryList.fromJson(direct.toJson()), direct);
    final updated = original.copyWith(
      pagination: original.pagination!.copyWith(
        totalItems: 2,
        totalPages: 1,
        hasMore: false,
      ),
    );
    expect(updated.total, 2);
    expect(updated.hasMore, isFalse);
    expect(LibraryList.fromJson(updated.toJson()), updated);
    expect(() => original.copyWith(total: 5), throwsArgumentError);
    expect(() => original.copyWith(hasMore: null), throwsArgumentError);
    final cleared = original.copyWith(pagination: null);
    expect(cleared.total, isNull);
    expect(cleared.hasMore, isNull);
    expect(cleared.toJson(), {'object': 'list', 'data': <dynamic>[]});
    final flat = original.copyWith(pagination: null, total: 5, hasMore: true);
    expect(flat.toJson()['total'], 5);
    expect(LibraryList.fromJson(flat.toJson()), flat);
  });

  test('distinct sharing targets survive grant, list and replay', () async {
    const group = {
      'org_id': 'org',
      'library_id': 'l',
      'role': 'Viewer',
      'share_with_type': 'Group',
      'share_with_uuid': 'g1',
    };
    final other = {...group, 'share_with_uuid': 'g2'};
    final general = {
      ...group,
      'share_with_type': 'Workspace',
      'share_with_uuid': null,
    };
    final client = MistralClient.withApiKey(
      'workspace',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/v1/libraries/l/share');
        if (request.method == 'PUT') {
          expect(jsonDecode(request.body), {
            'level': 'Viewer',
            'share_with_uuid': 'g1',
            'share_with_type': 'Group',
          });
          return http.Response(jsonEncode(group), 200);
        }
        expect(request.method, 'GET');
        return http.Response(
          jsonEncode({
            'data': [group, other, general],
          }),
          200,
        );
      }),
    );
    addTearDown(client.close);
    final grant = await client.libraries.share(
      libraryId: 'l',
      request: const SharingRequest(
        level: ShareLevel.viewer,
        shareWithUuid: 'g1',
        shareWithType: EntityType.group,
      ),
    );
    final grants = await client.libraries.listSharing(libraryId: 'l');
    expect(grants.data.first, grant);
    expect(grants.data.toSet(), hasLength(3));
    expect(grants.data.last.toJson(), general);
    expect(
      grant.copyWith(shareWithUuid: null).toJson()['share_with_uuid'],
      isNull,
    );
    expect(grants.copyWith(data: [grant]), isNot(grants));
    expect(grant.copyWith(shareWithUuid: 'g2'), grants.data[1]);
    expect(SharingList.fromJson(grants.toJson()), grants);
    expect(
      SharingResponse.fromJson(const {...group, 'user_id': 'id'}),
      isNot(grant),
    );
    expect(grant.copyWith(shareWithType: 'User'), isNot(grant));
  });

  test('group sharing round-trips and legacy org records remain readable', () {
    const page = LibraryList(
      data: [],
      nextPageToken: 'next',
      total: 3,
      hasMore: true,
    );
    expect(
      page.copyWith(nextPageToken: null, total: null).nextPageToken,
      isNull,
    );
    expect(page.copyWith().toJson(), page.toJson());
    const give = SharingRequest(
      orgId: 'org',
      level: ShareLevel.viewer,
      shareWithUuid: 'g',
      shareWithType: EntityType.group,
    );
    expect(give.toJson()['share_with_type'], 'Group');
    expect(
      SharingRequest.fromJson(give.toJson()).copyWith(orgId: null).toJson(),
      isNot(contains('org_id')),
    );
    final remove = SharingDeleteRequest.fromJson(give.toJson());
    expect(remove.copyWith(orgId: null).toJson(), {
      'share_with_type': 'Group',
      'share_with_uuid': 'g',
    });
    expect(
      remove
          .copyWith(shareWithType: EntityType.org)
          .toJson()['share_with_type'],
      'Org',
    );
    expect(EntityType.fromString('Future'), EntityType.unknown);
  });
  test(
    'document and status endpoints retain processing errors and clear stale reasons',
    () async {
      final client = MistralClient.withApiKey(
        'workspace',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.headers['authorization'], 'Bearer workspace');
          const state = {
            'process_error_code': 'billing_refused',
            'process_status': 'error',
            'processing_status': 'Failed',
          };
          const path = '/v1/libraries/l/documents/d';
          if (request.url.path == '$path/status') {
            return http.Response(
              jsonEncode({'document_id': 'd', ...state}),
              200,
            );
          }
          expect(request.url.path, path);
          return http.Response(
            jsonEncode({'id': 'd', 'name': 'Doc', 'library_id': 'l', ...state}),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final docs = client.libraries.documents;
      final document = await docs.retrieve(libraryId: 'l', documentId: 'd');
      expect(document.processErrorCode, 'billing_refused');
      expect(
        document
            .copyWith(status: LibraryDocumentStatus.completed)
            .processErrorCode,
        isNull,
      );
      expect(
        LibraryDocument.fromJson(document.toJson()).processErrorCode,
        'billing_refused',
      );
      final status = await docs.getStatus(libraryId: 'l', documentId: 'd');
      expect(status.toJson()['process_error_code'], 'billing_refused');
      expect(status.copyWith(processStatus: 'done').processErrorCode, isNull);
      expect(status.copyWith(processErrorCode: null), isNot(status));
      expect(
        ProcessingStatusOut.fromJson(const {
          'document_id': 'd',
          'processing_status': 'Failed',
        }).processErrorCode,
        isNull,
      );
    },
  );
}
