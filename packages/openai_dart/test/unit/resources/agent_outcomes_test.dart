import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

import '../fixtures/agent_resource_fixtures.dart';
import '../fixtures/agent_session_wire_fixtures.dart';

const Map<String, Object> _criteria = {
  'model': 'judge',
  'input': 'private criteria',
  'max_iterations': 2,
};
const Map<String, Object> _outcome = {
  ..._criteria,
  'id': 'goal',
  'remaining_iterations': 1,
};
const Map<String, Object?> _result = {
  'id': 'e',
  'session_id': 's',
  'outcome_id': 'goal',
  'turn_id': 't',
  'iteration': 1,
  'status': 'completed',
  'usage': null,
  'verdict': 'needs_revision',
  'feedback': 'private feedback',
  'error': null,
};
const Map<String, Object> _start = {
  'type': 'agent.session.input.set_outcome',
  'outcome': _criteria,
};
const Map<String, Object> _message = {
  'type': 'agent.session.input.message',
  'input': [
    {
      'role': 'user',
      'type': 'message',
      'content': [
        {'type': 'input_text', 'text': 'hello'},
      ],
    },
  ],
};
const Map<String, Object> _initial = {
  'agent_id': 'agent',
  'events': [_start, _message],
  'access_programs': {'cyber': 'standard'},
};
const _access = {'cyber': 'standard'};
const Map<String, Object?> _env = {
  'type': 'openai_hosted',
  'packages': {'npm': <String>[], 'python': <String>[], 'system': <String>[]},
  'container_size': null,
  'network': null,
  'desktop': null,
  'setup_commands': [
    {'command': 'private command', 'cwd': null},
  ],
  'skills': [
    {'type': 'skill_reference', 'skill_id': 'skill', 'version': null},
  ],
};

Map<String, dynamic> _session() => {
  ...agentSessionWireFixtures
          .singleWhere((f) => f.schema == 'SessionResource')
          .minimal!
      as Map<String, dynamic>,
  'id': 's',
  'access_programs': _access,
  'outcome': _outcome,
};
http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

OpenAIClient _client(http.Response Function(http.Request) reply) {
  final client = OpenAIClient.withApiKey(
    'test',
    httpClient: MockClient((request) async {
      expect(request.headers['openai-beta'], 'agents=v1');
      expect(request.headers['authorization'], 'Bearer test');
      return reply(request);
    }),
  );
  addTearDown(client.close);
  return client;
}

void main() {
  test('Enforce documented evaluation and input limits on writes', () {
    final criteria = AgentOutcome.fromJson(_criteria);
    for (final n in [0, 11]) {
      expect(() => criteria.copyWith(maxIterations: n), throwsFormatException);
    }
    for (final n in [1, 10]) {
      expect(criteria.copyWith(maxIterations: n).maxIterations, n);
    }
    final part = AgentSessionInputContent.inputText(text: 'ok');
    expect(
      AgentOutcomeInput.items(List.filled(16384, part)).content,
      hasLength(16384),
    );
    expect(
      () => AgentOutcomeInput.items(List.filled(16385, part)),
      throwsFormatException,
    );
  });

  test('Hosted environments can hide commands and skills independently', () {
    for (final key in ['setup_commands', 'skills']) {
      final json = {..._env}..[key] = null;
      expect(AgentDefaultEnvironmentResource.fromJson(json).toJson(), json);
    }
    expect(
      () => AgentDefaultEnvironmentResource.fromJson(
        {..._env}..remove('setup_commands'),
      ),
      throwsFormatException,
    );
  });
  test('Session updates distinguish omission and both levels of reset', () {
    for (final value in [
      null,
      <String, dynamic>{},
      {'cyber': null},
      _access,
    ]) {
      final json = {'access_programs': value};
      final update = UpdateAgentSessionRequest.fromJson(json);
      expect(update.copyWith().toJson(), json);
      expect(update.copyWith(accessPrograms: null).toJson(), {
        'access_programs': null,
      });
    }
    expect(UpdateAgentSessionRequest().toJson(), isEmpty);
    expect(
      () => AccessProgramsUpdateParam.fromJson(const {'cyber': 'unknown'}),
      throwsFormatException,
    );
  });
  test('Automation agents retain their narrower contract', () {
    AgentAutomationNewSessionTarget parse(Map<String, dynamic> agent) =>
        AgentAutomationNewSessionTarget.fromJson({
          'type': 'new_session',
          'agent': agent,
          'environment': const {'type': 'none'},
          'input': _message['input'],
        });
    expect(parse({'model': 'm'}).agent!.model, 'm');
    for (final extra in [
      {'name': 'updated'},
      {'default_environment': null},
      {
        'multi_agent': {'enabled': false, 'max_concurrent_subagents': null},
      },
    ]) {
      expect(() => parse({'model': 'm', ...extra}), throwsFormatException);
    }
  });

  test(
    'evaluation history scopes opaque IDs, pages and validates errors',
    () async {
      const base = '/v1/agents/sessions/s%2F1/outcomes/g%3F/evaluations';
      var calls = 0;
      final client = _client((r) {
        calls++;
        expect(r.method, 'GET');
        expect(r.headers['x-test'], 'history');
        if (calls == 1) {
          expect(r.url.path, base);
          expect(r.url.queryParameters, {
            'after': 'id/2',
            'limit': '1',
            'order': 'asc',
          });
          return _json({
            'object': 'list',
            'data': [_result],
            'first_id': 'e',
            'last_id': 'e',
            'has_more': true,
          });
        }
        if (calls == 2) {
          expect(r.url.path, '$base/e%2F1');
          return _json({..._result, 'status': 'future', 'extra': true});
        }
        if (calls == 3) {
          return _json({
            'object': 'list',
            'data': <Object>[],
            'first_id': null,
            'last_id': null,
            'has_more': false,
          });
        }
        return _json({
          'error': {'message': 'missing', 'type': 'not_found'},
        }, 404);
      });
      final history = client.agents.sessions.evaluations;
      const headers = {'X-Test': 'history'};
      final page = await history.list(
        's/1',
        'g?',
        order: AgentListOrder.asc,
        limit: 1,
        after: 'id/2',
        additionalHeaders: headers,
      );
      expect(page.hasMore, isTrue);
      expect(page.copyWith(), page);
      expect(page.data.single.toJson(), _result);
      expect(page.data.single.toString(), isNot(contains('private')));
      final detail = await history.retrieve(
        's/1',
        'g?',
        'e/1',
        additionalHeaders: headers,
      );
      expect(detail.status, 'future');
      expect(detail.copyWith(feedback: null).toJson()['extra'], true);
      final next = await history.list(
        's/1',
        'g?',
        after: page.lastId,
        additionalHeaders: headers,
      );
      expect(next.data, isEmpty);
      expect(next.firstId, isNull);
      await expectLater(
        history.retrieve('s', 'g', 'missing', additionalHeaders: headers),
        throwsA(isA<OpenAIException>()),
      );
      expect(() => history.list('s', 'g', limit: 101), throwsFormatException);
      expect(() => history.retrieve('s', '..', 'e'), throwsFormatException);
      expect(calls, 4);
    },
  );
  test(
    'session creation events, outcome snapshot, clearing and fleet selection',
    () async {
      final client = _client((r) {
        if (r.method == 'GET') {
          expect(r.url.queryParameters, {'fleet_id': 'fleet/?'});
          return _json({
            'object': 'list',
            'data': [_session()],
            'first_id': 's',
            'last_id': 's',
            'has_more': false,
          });
        }
        if (r.url.path.endsWith('/events')) {
          expect(jsonDecode(r.body), {
            'events': [
              {'type': 'agent.session.input.clear_outcome'},
            ],
          });
          return http.Response('', 202);
        }
        expect(jsonDecode(r.body), _initial);
        return _json(_session(), 201);
      });
      final request = CreateAgentSessionRequest.fromJson(_initial);
      expect(request.copyWith().toJson(), _initial);
      final session = await client.agents.sessions.create(request);
      expect(session.outcome!.remainingIterations, 1);
      expect(session.accessPrograms!.cyber, CyberAccessProgram.standard);
      expect(session.copyWith().toJson(), _session());
      await client.agents.sessions.events.create(
        session.id,
        CreateAgentSessionEventsRequest(
          events: const [AgentSessionInput.clearOutcome()],
        ),
      );
      final list = await client.agents.sessions.list(fleetId: 'fleet/?');
      expect(list.data.single.outcome!.input.text, 'private criteria');
    },
  );
  test(
    'saved defaults and persistent reasoning, edited GET form and null clearing',
    () async {
      final client = _client((r) {
        if (r.url.path.endsWith('/agents')) {
          expect(jsonDecode(r.body), {
            'model': 'm',
            'default_environment': {'type': 'none'},
            'reasoning': {'effort': 'persistent'},
          });
          return _json({...savedAgentWire(), 'default_environment': _env}, 201);
        }
        expect(jsonDecode(r.body), {'default_environment': null});
        return _json({...savedAgentWire(), 'default_environment': null});
      });
      final saved = await client.agents.create(
        CreateAgentRequest(
          model: 'm',
          defaultEnvironment: AgentDefaultEnvironment.none(),
          reasoning: AgentReasoningConfig(
            effort: AgentReasoningEffortParam.persistent,
          ),
        ),
      );
      expect(saved.defaultEnvironment!.setupCommands!.single.cwd, isNull);
      expect(
        saved.copyWith().defaultEnvironment!.skills!.single.skillId,
        'skill',
      );
      final cleared = await client.agents.update(
        saved.id,
        UpdateAgentRequest(clearDefaultEnvironment: true),
      );
      expect(cleared.hasDefaultEnvironment, isTrue);
      expect(cleared.defaultEnvironment, isNull);
      final edited = AgentSessionAgentConfig.fromJson(
        savedAgentWire(),
      ).copyWith(model: 'override');
      expect(edited.toJson(), {...savedAgentWire(), 'model': 'override'});
      expect(
        () => CreateAgentSessionRequest(agent: edited, agentId: 'a'),
        throwsFormatException,
      );
      expect(
        AgentDefaultEnvironment.fromJson(const {
          'type': 'openai_hosted',
          'container_size': null,
        }).toJson(),
        {'type': 'openai_hosted', 'container_size': null},
      );
      expect(
        () => AgentDefaultEnvironment.fromJson(const {
          'type': 'openai_hosted',
          'environment_id': 'env_existing',
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'invalid initial sequence and required nullable evaluation members fail',
    () {
      for (final events in [
        [_message, _start],
        [_start, _start],
        [_message, _message],
        [
          {'type': 'agent.session.input.clear_outcome'},
        ],
      ]) {
        expect(
          () => CreateAgentSessionRequest.fromJson({
            ..._initial,
            'events': events,
          }),
          throwsFormatException,
        );
      }
      expect(
        () => CreateAgentSessionRequest.fromJson(const {
          ..._initial,
          'input': 'duplicate',
        }),
        throwsFormatException,
      );
      expect(
        () => CreateAgentSessionRequest.fromJson(const {
          'agent': {
            'model': 'm',
            'default_environment': {'type': 'none'},
          },
          'environment': {'type': 'none'},
          'input': 'message',
        }),
        throwsFormatException,
      );
      expect(
        CreateAgentSessionRequest.fromJson(const {
          'agent_id': 'a',
          'events': null,
        }).copyWith().toJson(),
        {'agent_id': 'a', 'events': null},
      );
      for (final key in _result.keys) {
        expect(
          () => AgentOutcomeEvaluation.fromJson({..._result}..remove(key)),
          throwsFormatException,
        );
      }
      expect(
        () => AgentOutcome.fromJson({..._criteria}..['max_iterations'] = -1),
        throwsFormatException,
      );
      expect(
        () => AgentSessionEvent.fromJson(const {
          'type': 'agent.session.budget_consumed_percentage',
          'event_id': 'id',
          'session_id': 's',
          'threshold_percentage': 101,
          'spend_control': {'currency': 'usd', 'limit': 20},
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'stream creation and observation retain all eight status events',
    () async {
      final events = [
        for (final stage in ['set', 'cleared'])
          {
            'type': 'agent.session.outcome.$stage',
            'event_id': stage,
            'obfuscation': 'padding',
            'session_id': 's',
            'outcome_id': 'goal',
          },
        for (final stage in [
          'started',
          'heartbeat',
          'completed',
          'failed',
          'interrupted',
        ])
          {
            'type': 'agent.session.outcome.evaluation.$stage',
            'event_id': stage,
            'session_id': 's',
            'turn_id': 't',
            'evaluation': {
              ..._result,
              'status': stage == 'started' || stage == 'heartbeat'
                  ? 'in_progress'
                  : stage,
              'error': stage == 'failed'
                  ? {'code': 'bad', 'message': 'private'}
                  : null,
            },
            'obfuscation': 'padding',
          },
        {
          'type': 'agent.session.budget_consumed_percentage',
          'event_id': 'spent',
          'obfuscation': 'padding',
          'session_id': 's',
          'threshold_percentage': 80,
          'spend_control': {'currency': 'usd', 'limit': 20},
        },
      ];
      final client = _client((r) {
        if (r.method == 'POST') {
          expect(jsonDecode(r.body), {..._initial, 'stream': true});
        }
        return http.Response(
          events.map((e) => 'data: ${jsonEncode(e)}\n\n').join(),
          r.method == 'POST' ? 201 : 200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      final sessions = client.agents.sessions;
      for (final stream in [
        sessions.createStream(CreateAgentSessionRequest.fromJson(_initial)),
        sessions.events.stream('s'),
      ]) {
        final data = await stream.toList();
        expect(data.map((e) => e.toJson()), events);
        expect(data.map((e) => e.obfuscation), everyElement('padding'));
        expect(data.whereType<UnknownAgentSessionEvent>(), isEmpty);
        expect(
          data
              .whereType<AgentSessionOutcomeEvaluationFailedEvent>()
              .single
              .evaluation
              .error!
              .code,
          'bad',
        );
        expect(
          (data.last as AgentSessionBudgetConsumedPercentageEvent)
              .thresholdPercentage,
          80,
        );
      }
    },
  );
}
