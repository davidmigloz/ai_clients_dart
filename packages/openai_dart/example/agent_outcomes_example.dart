// ignore_for_file: avoid_print
/// Build session criteria and inspect a synthetic evaluation without API calls.
library;

import 'package:openai_dart/openai_dart.dart';

void main() {
  final request = CreateAgentSessionRequest(
    agentId: 'agent_demo',
    events: [
      AgentSessionInput.setOutcome(
        outcome: AgentOutcome(
          model: 'evaluation-model',
          input: AgentOutcomeInput.text('Check that every total has a unit.'),
          maxIterations: 2,
        ),
      ),
    ],
    input: AgentSessionInitialInput.text('Summarize the survey.'),
  );
  final evaluation = AgentOutcomeEvaluation.fromJson(const {
    'id': 'eval_1',
    'session_id': 'session_1',
    'outcome_id': 'outcome_1',
    'turn_id': 'turn_1',
    'iteration': 1,
    'status': 'completed',
    'usage': null,
    'verdict': 'needs_revision',
    'feedback': 'Include the number of participants.',
    'error': null,
  });
  if (request.toJson().containsKey('environment')) {
    throw StateError('Expected saved defaults');
  }
  print('Iteration ${evaluation.iteration} returned ${evaluation.verdict}');
}
