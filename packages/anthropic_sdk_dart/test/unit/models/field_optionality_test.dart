import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  test('echoed event data is detached and summarized', () {
    final values = ['marker'];
    final result = SendSessionEventsResponse.fromJson({
      'data': [
        {'input': values},
      ],
    });
    values.clear();
    expect(result.data.single['input'], ['marker']);
    expect(result.toString(), isNot(contains('marker')));
  });
  test('only an effort-only system message can omit content', () {
    const config = {'effort': 'high'};
    final system = InputMessage.fromJson(const {
      'role': 'system',
      'output_config': config,
    });
    expect(system, InputMessage.systemEffort(EffortLevel.high));
    expect(system.toJson(), {
      'role': 'system',
      'content': <Object>[],
      'output_config': config,
    });
    for (final invalid in [
      {'role': 'system'},
      {'role': 'system', 'output_config': <String, dynamic>{}},
      {'role': 'system', 'content': null, 'output_config': config},
      {'role': 'user', 'output_config': config},
      {'role': 'assistant', 'output_config': config},
    ]) {
      expect(() => InputMessage.fromJson(invalid), throwsFormatException);
    }
  });

  test('optional GitHub mount credentials support omission and clearing', () {
    const url = 'https://github.com/example/repo';
    const mount = GitHubRepositoryResourceParams(url: url);
    expect(mount.toJson(), {'type': 'github_repository', 'url': url});
    expect(SessionResourceParams.fromJson(mount.toJson()), mount);
    final private = mount.copyWith(authorizationToken: 'test-marker');
    expect(private.toJson()['authorization_token'], 'test-marker');
    expect(private.toString(), isNot(contains('test-marker')));
    expect(private.copyWith(), private);
    expect(private, isNot(mount));
    expect(private.copyWith(authorizationToken: null), mount);
    expect(
      () => SessionResourceParams.fromJson({
        ...mount.toJson(),
        'authorization_token': 1,
      }),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => UpdateSessionResourceParams.fromJson(const {}),
      throwsA(isA<TypeError>()),
    );
  });

  test(
    'preconditions retain the distinction between absent and provided hash',
    () {
      const empty = ContentSha256Precondition();
      expect(empty.toJson(), {'type': 'content_sha256'});
      expect(MemoryPrecondition.fromJson(empty.toJson()), empty);
      final value = empty.copyWith(contentSha256: 'a' * 64);
      expect(value.copyWith(), value);
      expect(value.toJson()['content_sha256'], 'a' * 64);
      expect(value.copyWith(contentSha256: null), empty);
      expect(value, isNot(empty));
    },
  );

  test(
    'omitted event and session arrays default to empty, malformed data fails',
    () {
      for (final parse in <Object Function(Map<String, dynamic>)>[
        ListSessionsResponse.fromJson,
        ListSessionThreadsResponse.fromJson,
        ListSessionEventsResponse.fromJson,
        SendSessionEventsResponse.fromJson,
      ]) {
        expect(parse({}), parse({'data': <Object>[]}));
        for (final value in [
          null,
          1,
          [false],
        ]) {
          expect(() => parse({'data': value}), throwsA(isA<TypeError>()));
        }
      }
      final page = ListSessionsResponse.fromJson(const {
        'next_page': 'next',
        'prev_page': 'prev',
      });
      expect(page.data, isEmpty);
      expect(page.toJson(), {
        'data': <Object>[],
        'next_page': 'next',
        'prev_page': 'prev',
      });
    },
  );

  test(
    'legacy tunnel workspace IDs round-trip through the shared list decoder',
    () {
      const current = {
        'id': 'tun',
        'type': 'tunnel',
        'domain': 'example.com',
        'created_at': '2026-12-01T00:00:00.000Z',
        'archived_at': null,
        'display_name': null,
      };
      final legacy = {...current, 'workspace_id': 'ws'};
      final defaultWorkspace = {...current, 'workspace_id': null};
      final page = {
        'data': [current, legacy, defaultWorkspace],
        'next_page': null,
      };
      final tunnels = TunnelListResponse.fromJson(page);
      expect(tunnels.toJson(), page);
      final scoped = tunnels.data[1];
      expect(scoped.workspaceId, 'ws');
      expect(scoped.copyWith(), scoped);
      expect(scoped.copyWith(workspaceId: null), tunnels.data.last);
      expect(tunnels.data.first, isNot(tunnels.data.last));
      expect(Tunnel.fromJson(legacy).hashCode, scoped.hashCode);
    },
  );
}
