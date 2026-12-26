import 'dart:convert';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

const _time = '2026-12-01T10:00:00.000Z';
const Map<String, dynamic> _base = {
  'organization_id': 'org',
  'created_at': _time,
};
const Map<String, dynamic> _case = {
  ..._base,
  'id': 'case',
  'type': 'compliance_review_case',
  'status': {'type': 'open'},
  'updated_at': _time,
  'workspace_id': null,
  'policy_categories': ['undetermined', 'future'],
  'enforcement_action': {'type': 'refusal'},
  'transcripts': [
    {'item_id': 'msg', 'user_profile_id': 'up'},
  ],
};
const Map<String, dynamic> _response = {
  'type': 'message',
  'role': 'assistant',
  'id': 'msg',
  'model': 'model',
  'content': [
    {'type': 'text', 'text': 'stored text'},
  ],
  'stop_reason': 'end_turn',
  'stop_sequence': null,
  'stop_details': null,
  'diagnostics': null,
  'container': null,
  'context_management': null,
  'usage': {'input_tokens': 2, 'output_tokens': 7},
};
const Map<String, dynamic> _content = {
  'type': 'create_message',
  'request': {'system': 'placeholder'},
  'response': _response,
};
const Map<String, dynamic> _details = {
  'type': 'message',
  'model': null,
  'content': _content,
  'content_unavailable_reason': null,
};
const Map<String, dynamic> _item = {
  ..._base,
  'id': 'msg',
  'type': 'compliance_review_item',
  'user_profile_id': 'up',
  'workspace_id': null,
  'actor': {'type': 'user_actor', 'user_id': 'u', 'email_address': null},
  'content_expires_at': _time,
  'details': _details,
  'read_reason': {'type': 'safeguards_review'},
};
const ComplianceReviewDetermination _no =
    ComplianceReviewDetermination.noViolation;
const ComplianceReviewDetermination _yes =
    ComplianceReviewDetermination.violation;
const ComplianceReviewViolatedPolicyCategory _fraud =
    ComplianceReviewViolatedPolicyCategory.fraud;

void main() {
  late MockHttpClient transport;
  late ComplianceReviewResource review;
  setUp(() {
    transport = MockHttpClient();
    final client = AnthropicClient(
      config: const AnthropicConfig(
        authProvider: ApiKeyProvider('test-review'),
        workspaceId: 'ws',
        retryPolicy: RetryPolicy(maxRetries: 0),
      ),
      httpClient: transport,
    );
    addTearDown(client.close);
    review = client.compliance.review;
  });
  void check(
    String path, {
    String method = 'GET',
    Map<String, String> query = const {},
    String? profile,
    String? beta,
  }) {
    final req = transport.lastRequest!;
    expect(req.url.path, '/v1/compliance/review/$path');
    expect(req.url.queryParametersAll, query.map((k, v) => MapEntry(k, [v])));
    expect(req.method, method);
    expect(req.followRedirects, isFalse);
    expect(req.headers['x-api-key'], 'test-review');
    expect(req.headers['anthropic-user-profile-id'], profile);
    expect(req.headers['anthropic-workspace-id'], isNull);
    expect(req.headers['anthropic-beta'], beta);
    expect(
      req.headers['content-type'],
      method == 'POST' ? 'application/json' : null,
    );
  }

  test(
    'case sync keeps filters through an empty page and retains unknown labels',
    () async {
      final time = DateTime.parse(_time);
      transport
        ..queueJsonResponse({'data': <Object>[], 'next_page': 'next+/'})
        ..queueJsonResponse({
          'data': [_case],
          'next_page': null,
        });
      String? cursor;
      do {
        final result = await review.listCases(
          userProfileId: 'up',
          status: ComplianceReviewCaseFilter.open,
          createdAt: ComplianceTimeRange(lt: time),
          updatedAt: ComplianceTimeRange(gte: time),
          orderBy: ComplianceReviewOrderBy.updatedAt,
          order: ComplianceOrder.asc,
          limit: 10,
          page: cursor,
        );
        check(
          'cases',
          query: {
            'user_profile_id': 'up',
            'status': 'open',
            'created_at[lt]': _time,
            'updated_at[gte]': _time,
            'order_by': 'updated_at',
            'order': 'asc',
            'limit': '10',
            'page': ?cursor,
          },
        );
        if (cursor == null) {
          expect(result.data, isEmpty);
          expect(result.hasMore, isTrue);
          expect(result.nextPage, 'next+/');
        } else {
          final entry = result.data.single;
          expect(entry.transcripts.single.userProfileId, 'up');
          expect(entry.policyCategories.last, 'future');
          expect(entry.enforcementAction!.type, 'refusal');
          expect(entry.toJson(), _case);
          expect(result.nextPage, isNull);
        }
        cursor = result.nextPage;
      } while (cursor != null);
      expect(transport.requests, hasLength(2));
    },
  );
  test(
    'profile header alone cannot widen searches or override explicit selection',
    () async {
      final client = AnthropicClient(
        config: const AnthropicConfig(
          authProvider: ApiKeyProvider('test-review'),
          defaultHeaders: {
            'Anthropic-User-Profile-Id': 'default',
            'Anthropic-Workspace-Id': 'default',
          },
        ),
        httpClient: transport,
      );
      addTearDown(client.close);
      final scoped = client.compliance.review;
      await expectLater(scoped.listCases(), throwsArgumentError);
      expect(transport.requests, isEmpty);
      transport.queueJsonResponse({'data': <Object>[], 'next_page': null});
      await scoped.listCases(userProfileId: 'chosen');
      check('cases', query: {'user_profile_id': 'chosen'});
      transport.queueJsonResponse(_item);
      await scoped.retrieveItem('msg', userProfileId: 'up');
      check('items/msg', profile: 'up');
      transport.queueJsonResponse({..._item, 'user_profile_id': null});
      await scoped.retrieveItem('msg');
      check('items/msg');
    },
  );
  test('case retrieval and independent per-message verdicts', () async {
    transport.queueJsonResponse(_case);
    expect(
      (await review.retrieveCase('a/b', betas: ['caller'])).status.type,
      'open',
    );
    check('cases/a%2Fb', beta: 'caller');
    for (final conclusion in [_yes, _no]) {
      transport.queueJsonResponse({
        ..._case,
        'status': {
          'type': 'closed',
          'reason': {'type': 'responded'},
        },
      });
      final closed = await review.respond(
        'a/b',
        determination: conclusion,
        policyCategories: conclusion == _yes ? [_fraud] : [],
        verdicts: [
          ComplianceReviewVerdict(
            itemId: 'a',
            determination: _yes,
            policyCategory: _fraud,
          ),
          ComplianceReviewVerdict(itemId: 'b', determination: _no),
          ComplianceReviewVerdict(itemId: 'c', determination: _yes),
        ],
      );
      check('cases/a%2Fb/respond', method: 'POST');
      expect(closed.status.reason!.type, 'responded');
      expect(jsonDecode((transport.lastRequest! as http.Request).body), {
        'determination': conclusion == _yes ? 'violation' : 'no_violation',
        if (conclusion == _yes) 'policy_categories': ['fraud'],
        'verdicts': [
          {
            'item_id': 'a',
            'determination': 'violation',
            'policy_category': 'fraud',
          },
          {'item_id': 'b', 'determination': 'no_violation'},
          {'item_id': 'c', 'determination': 'violation'},
        ],
      });
    }
  });
  test('invalid irreversible responses fail before dispatch', () {
    final verdict = ComplianceReviewVerdict(itemId: 'a', determination: _yes);
    for (final categories in <List<ComplianceReviewViolatedPolicyCategory>>[
      [],
      [_fraud, _fraud],
      ComplianceReviewViolatedPolicyCategory.values.take(5).toList(),
    ]) {
      expect(
        () => review.respond(
          'a',
          determination: _yes,
          policyCategories: categories,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => review.respond('a', determination: _no, policyCategories: [_fraud]),
      throwsArgumentError,
    );
    expect(
      () =>
          review.respond('a', determination: _no, verdicts: [verdict, verdict]),
      throwsArgumentError,
    );
    expect(
      () => ComplianceReviewVerdict(
        itemId: 'a',
        determination: _no,
        policyCategory: _fraud,
      ),
      throwsArgumentError,
    );
    expect(() => review.respond('..', determination: _no), throwsArgumentError);
    expect(transport.requests, isEmpty);
  });
  test('notices carry unknown kinds, Unicode and nullable deadlines', () async {
    transport.queueJsonResponse({
      'data': [
        {
          ..._base,
          'type': 'compliance_review_notice',
          'id': 'n',
          'case_ids': ['c'],
          'kind': {'type': 'future'},
          'message': 'Résumé',
          'respond_by': null,
        },
      ],
      'next_page': 'more',
    });
    final result = await review.listNotices(
      caseId: 'c',
      createdAt: ComplianceTimeRange(gt: DateTime.parse(_time)),
      order: ComplianceOrder.desc,
      page: 'p',
      limit: 1,
    );
    check(
      'notices',
      query: {
        'created_at[gt]': _time,
        'order': 'desc',
        'page': 'p',
        'case_id': 'c',
        'limit': '1',
      },
    );
    expect(result.nextPage, 'more');
    expect(result.data.single.kind.type, 'future');
    expect(result.data.single.message, 'Résumé');
    expect(result.data.single.respondBy, isNull);
  });
  test(
    'item returns typed message and preserves the redacted request',
    () async {
      transport.queueJsonResponse(_item);
      final item = await review.retrieveItem('m/1', userProfileId: 'up');
      check('items/m%2F1', profile: 'up');
      expect(item.actor!.userId, 'u');
      expect(item.details.content!.response!.usage.outputTokens, 7);
      expect(item.details.content!.request!['system'], 'placeholder');
      expect(item.toJson(), _item);
      expect(item.toString(), isNot(contains('stored text')));
      expect(
        () => item.details.content!.request!.clear(),
        throwsUnsupportedError,
      );
    },
  );
  test('unavailable, disconnected and future records retain exact source', () {
    for (final details in [
      {
        ..._details,
        'content': null,
        'content_unavailable_reason': {'type': 'stored_copy_unavailable'},
      },
      {
        ..._details,
        'content': {..._content, 'response': null},
      },
      {
        ..._details,
        'content': {'type': 'future', 'response': false},
      },
      {'type': 'future', 'model': 123},
    ]) {
      final json = {
        ..._item,
        'details': details,
        'actor': {'type': 'new', 'key': true},
      };
      final item = ComplianceReviewItem.fromJson(json);
      expect(item.toJson(), json);
      expect(item.actor!.type, 'new');
      expect(item.details.content?.response, isNull);
    }
  });
  test('malformed current variants and missing nullable keys fail', () {
    for (final json in [
      {..._item, 'type': 'wrong'},
      {..._item}..remove('user_profile_id'),
      {
        ..._item,
        'details': {..._details, 'content': null},
      },
      {
        ..._item,
        'details': {
          ..._details,
          'content': {
            ..._content,
            'response': {'type': 'wrong'},
          },
        },
      },
      {
        ..._item,
        'actor': {'type': 'service_account_actor'},
      },
    ]) {
      expect(() => ComplianceReviewItem.fromJson(json), throwsFormatException);
    }
    for (final key in ['policy_categories', 'transcripts']) {
      expect(
        () => ComplianceReviewCase.fromJson({..._case, key: const <Object>[]}),
        throwsFormatException,
      );
    }
    final missingReason = {
      ..._case,
      'status': {'type': 'closed'},
    };
    expect(
      () => ComplianceReviewCase.fromJson(missingReason),
      throwsFormatException,
    );
  });
  test('closed case errors keep machine code and request ID', () async {
    transport.queueJsonResponse(
      {
        'type': 'error',
        'error': {
          'type': 'invalid_request_error',
          'message': 'closed',
          'details': {'error_code': 'case_closed'},
        },
      },
      statusCode: 400,
      headers: {'request-id': 'req'},
    );
    await expectLater(
      review.respond('a', determination: _no),
      throwsA(
        isA<ApiException>()
            .having((e) => e.errorCode, 'code', 'case_closed')
            .having((e) => e.requestId, 'requestId', 'req'),
      ),
    );
  });
}
