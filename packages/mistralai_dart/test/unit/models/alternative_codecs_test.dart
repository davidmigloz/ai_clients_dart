import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'confirmation expressions preserve nested logic and tool properties',
    () {
      const properties = {'read_only': true};
      const expression = {
        'type': 'or',
        'expressions': [
          {
            'type': 'and',
            'expressions': [
              properties,
              ['lookup'],
            ],
          },
          {'read_only': false},
        ],
      };
      for (final (requiredValue, skipValue) in [
        (expression, properties),
        (properties, expression),
      ]) {
        final json = {
          'requires_confirmation': requiredValue,
          'skip_confirmation': skipValue,
        };
        final decoded = ToolExecutionConfiguration.fromJson(json);
        expect(decoded.requiresConfirmation, requiredValue);
        expect(decoded.skipConfirmation, skipValue);
        expect(decoded.toJson(), json);
      }
    },
  );

  test('user group spending targets retain their group kind', () {
    for (final kind in ['pool', 'per_member']) {
      final json = {'type': 'user_group', 'id': 'group-id', 'group_kind': kind};
      final target = SpendingLimitTarget.fromJson(json);
      expect(target.groupKind, kind);
      expect(target.type, 'user_group');
      expect(target.toJson(), json);
    }
  });

  test('connector credential status retains the integer HTTP code', () {
    const json = {'status_type': 'error', 'error_http_code': 429};
    final status = CredentialsStatus.fromJson(json);
    expect(status.errorHttpCode, 429);
    expect(status.toJson(), json);
  });

  test('generic pages retain links and apply the item codec', () {
    const rows = [
      {'id': 42},
    ];
    int decode(Map<String, dynamic> item) => item['id'] as int;
    Map<String, dynamic> encode(int value) => {'id': value};
    const cursor = {'cursor': 'current', 'next': 'next', 'results': rows};
    final feed = FeedResult<int>.fromJson(cursor, decode);
    expect(feed.results, [42]);
    expect(feed.toJson(encode), cursor);
    const page = {
      'count': 3,
      'previous': '/pages/1',
      'next': '/pages/3',
      'results': rows,
    };
    final result = PaginatedResult<int>.fromJson(page, decode);
    expect(result.results, [42]);
    expect(result.toJson(encode), page);
  });
}
