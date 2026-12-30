part of 'agent_session_models.dart';

/// Evaluation criteria supplied as text or as typed text and image parts.
final class AgentOutcomeInput extends AgentJsonModel {
  /// Creates a plain instruction.
  AgentOutcomeInput.text(String this.text) : content = null {
    validate();
  }

  /// Creates multimodal instructions.
  AgentOutcomeInput.items(List<AgentSessionInputContent> items)
    : text = null,
      content = List.unmodifiable(items) {
    validate();
  }

  /// Criteria as plain text, if supplied.
  final String? text;

  /// Ordered content when the request uses the array form.
  final List<AgentSessionInputContent>? content;

  /// Parses either input form.
  factory AgentOutcomeInput.fromJson(Object? value) => value is String
      ? AgentOutcomeInput.text(value)
      : AgentOutcomeInput.items(
          requireAgentList(value, 'input')
              .map(
                (e) => AgentSessionInputContent.fromJson(
                  requireAgentObject(e, 'input part'),
                ),
              )
              .toList(),
        );
  @override
  void validate() {
    if (text != null) validateAgentLength(text!, 'input', max: 1048576);
    validateAgentCount(content?.length ?? 0, 'input', max: 16384);
    for (final item in content ?? const <AgentSessionInputContent>[]) {
      item.validate();
    }
  }

  @override
  Object toJson() => text ?? content!.map((i) => i.toJson()).toList();
}

/// Evaluation criteria returned with stored session state.
final class AgentOutcomeInputResource extends AgentJsonModel {
  const AgentOutcomeInputResource._(this.text, this.content);

  /// Returned plain text, when present.
  final String? text;

  /// Returned text and image parts.
  final List<AgentSessionInputContentResource>? content;

  /// Preserves the distinct receive-side content union.
  factory AgentOutcomeInputResource.fromJson(Object? value) => value is String
      ? AgentOutcomeInputResource._(value, null)
      : AgentOutcomeInputResource._(
          null,
          List.unmodifiable(
            requireAgentList(value, 'input').map(
              (e) => AgentSessionInputContentResource.fromJson(
                requireAgentObject(e, 'input part'),
              ),
            ),
          ),
        );
  @override
  Object toJson() => text ?? content!.map((i) => i.toJson()).toList();
}

/// Criteria for judging the result of a session turn.
final class AgentOutcome extends AgentJsonModel {
  /// Validates the evaluation model, criteria and iteration cap.
  AgentOutcome({
    required this.model,
    required this.input,
    required this.maxIterations,
  }) {
    validate();
  }

  /// Model that evaluates the turn.
  final String model;

  /// Evaluation criteria.
  final AgentOutcomeInput input;

  /// Maximum feedback iterations, from 1 to 10.
  final int maxIterations;

  /// Parses the writable request.
  factory AgentOutcome.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const [
      'model',
      'input',
      'max_iterations',
    ], 'AgentOutcome');
    return AgentOutcome(
      model: requireAgentString(json['model'], 'model'),
      input: AgentOutcomeInput.fromJson(json['input']),
      maxIterations: requireAgentInt(json['max_iterations'], 'max_iterations'),
    );
  }
  @override
  void validate() {
    validateAgentLength(model, 'model', max: 1048576);
    validateAgentInt(maxIterations, 'max_iterations', min: 1, max: 10);
    input.validate();
  }

  @override
  Map<String, dynamic> toJson() => {
    'model': model,
    'input': input.toJson(),
    'max_iterations': maxIterations,
  };

  /// Replaces selected criteria.
  AgentOutcome copyWith({
    String? model,
    AgentOutcomeInput? input,
    int? maxIterations,
  }) => AgentOutcome(
    model: model ?? this.model,
    input: input ?? this.input,
    maxIterations: maxIterations ?? this.maxIterations,
  );
}

/// Installs evaluation criteria for a session.
final class AgentSessionSetOutcomeInput extends AgentSessionInput {
  /// Sets or replaces the current outcome.
  const AgentSessionSetOutcomeInput({required this.outcome});

  /// Model and criteria.
  final AgentOutcome outcome;
  @override
  String get type => 'agent.session.input.set_outcome';

  /// Decodes the command.
  factory AgentSessionSetOutcomeInput.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const ['type', 'outcome'], 'set_outcome');
    requireAgentTag(
      json,
      'type',
      'agent.session.input.set_outcome',
      'set_outcome',
    );
    return AgentSessionSetOutcomeInput(
      outcome: AgentOutcome.fromJson(
        requireAgentObject(json['outcome'], 'outcome'),
      ),
    );
  }
  @override
  void validate() => outcome.validate();
  @override
  Map<String, dynamic> toJson() => {'type': type, 'outcome': outcome.toJson()};

  /// Copies this value, retaining fields that are omitted.
  AgentSessionSetOutcomeInput copyWith({AgentOutcome? outcome}) =>
      AgentSessionSetOutcomeInput(outcome: outcome ?? this.outcome);
}

/// Removes evaluation criteria from a session.
final class AgentSessionClearOutcomeInput extends AgentSessionInput {
  /// Creates the empty command.
  const AgentSessionClearOutcomeInput();
  @override
  String get type => 'agent.session.input.clear_outcome';

  /// Decodes the command.
  factory AgentSessionClearOutcomeInput.fromJson(Map<String, dynamic> json) {
    requireClosedAgentJson(json, const ['type'], 'clear_outcome');
    requireAgentTag(
      json,
      'type',
      'agent.session.input.clear_outcome',
      'clear_outcome',
    );
    return const AgentSessionClearOutcomeInput();
  }
  @override
  Map<String, dynamic> toJson() => {'type': type};
}

/// Active criteria and remaining feedback iterations.
final class AgentSessionOutcome extends AgentJsonModel {
  /// The `id` value.
  final String id;

  /// The `model` value.
  final String model;

  /// The `input` value.
  final AgentOutcomeInputResource input;

  /// The `max_iterations` value.
  final int maxIterations;

  /// The `remaining_iterations` value.
  final int remainingIterations;

  /// Additional immutable response fields.
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcome._({
    required this.id,
    required this.model,
    required this.input,
    required this.maxIterations,
    required this.remainingIterations,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcome.fromJson(Map<String, dynamic> json) {
    validateAgentInt(
      requireAgentInt(
        json['max_iterations'],
        'AgentSessionOutcome.max_iterations',
      ),
      'AgentSessionOutcome.max_iterations',
      min: 0,
      max: 4294967295,
    );
    validateAgentInt(
      requireAgentInt(
        json['remaining_iterations'],
        'AgentSessionOutcome.remaining_iterations',
      ),
      'AgentSessionOutcome.remaining_iterations',
      min: 0,
      max: 4294967295,
    );

    return AgentSessionOutcome._(
      id: requireAgentString(json['id'], 'AgentSessionOutcome.id'),
      model: requireAgentString(json['model'], 'AgentSessionOutcome.model'),
      input: AgentOutcomeInputResource.fromJson(json['input']),
      maxIterations: requireAgentInt(
        json['max_iterations'],
        'AgentSessionOutcome.max_iterations',
      ),
      remainingIterations: requireAgentInt(
        json['remaining_iterations'],
        'AgentSessionOutcome.remaining_iterations',
      ),
      rawJson: _outcomeExtras(json, const [
        'id',
        'model',
        'input',
        'max_iterations',
        'remaining_iterations',
      ], 'AgentSessionOutcome'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'model': model,
    'input': input.toJson(),
    'max_iterations': maxIterations,
    'remaining_iterations': remainingIterations,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcome copyWith({
    String? id,
    String? model,
    AgentOutcomeInputResource? input,
    int? maxIterations,
    int? remainingIterations,
  }) {
    final value = AgentSessionOutcome._(
      id: id ?? this.id,
      model: model ?? this.model,
      input: input ?? this.input,
      maxIterations: maxIterations ?? this.maxIterations,
      remainingIterations: remainingIterations ?? this.remainingIterations,
      rawJson: rawJson,
    );
    return AgentSessionOutcome.fromJson(value.toJson());
  }
}

/// Error reported by an outcome evaluation.
final class AgentOutcomeError extends AgentJsonModel {
  /// The `code` value.
  final String code;

  /// The `message` value.
  final String message;

  /// Additional immutable response fields.
  final Map<String, dynamic> rawJson;
  const AgentOutcomeError._({
    required this.code,
    required this.message,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentOutcomeError.fromJson(Map<String, dynamic> json) {
    return AgentOutcomeError._(
      code: requireAgentString(json['code'], 'AgentOutcomeError.code'),
      message: requireAgentString(json['message'], 'AgentOutcomeError.message'),
      rawJson: _outcomeExtras(json, const [
        'code',
        'message',
      ], 'AgentOutcomeError'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'code': code,
    'message': message,
  };

  /// Returns a validated copy, preserving additional data.
  AgentOutcomeError copyWith({String? code, String? message}) {
    final value = AgentOutcomeError._(
      code: code ?? this.code,
      message: message ?? this.message,
      rawJson: rawJson,
    );
    return AgentOutcomeError.fromJson(value.toJson());
  }
}

/// One evaluation snapshot. Status and verdict retain future wire values.
final class AgentOutcomeEvaluation extends AgentJsonModel {
  /// The `id` value.
  final String id;

  /// The `session_id` value.
  final String sessionId;

  /// The `outcome_id` value.
  final String outcomeId;

  /// The `turn_id` value.
  final String turnId;

  /// The `iteration` value.
  final int iteration;

  /// The `status` value.
  final String status;

  /// Tokens used by this evaluation alone, or null when unavailable.
  final AgentSessionTokenUsageResource? usage;

  /// The `verdict` value.
  final String? verdict;

  /// The `feedback` value.
  final String? feedback;

  /// The `error` value.
  final AgentOutcomeError? error;

  /// Additional immutable response fields.
  final Map<String, dynamic> rawJson;
  const AgentOutcomeEvaluation._({
    required this.id,
    required this.sessionId,
    required this.outcomeId,
    required this.turnId,
    required this.iteration,
    required this.status,
    required this.usage,
    required this.verdict,
    required this.feedback,
    required this.error,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentOutcomeEvaluation.fromJson(Map<String, dynamic> json) {
    validateAgentInt(
      requireAgentInt(json['iteration'], 'AgentOutcomeEvaluation.iteration'),
      'AgentOutcomeEvaluation.iteration',
      min: 0,
      max: 4294967295,
    );
    if (!json.containsKey('usage')) {
      throw const FormatException('Missing usage');
    }
    if (!json.containsKey('verdict')) {
      throw const FormatException('Missing verdict');
    }
    if (!json.containsKey('feedback')) {
      throw const FormatException('Missing feedback');
    }
    if (!json.containsKey('error')) {
      throw const FormatException('Missing error');
    }

    return AgentOutcomeEvaluation._(
      id: requireAgentString(json['id'], 'AgentOutcomeEvaluation.id'),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentOutcomeEvaluation.session_id',
      ),
      outcomeId: requireAgentString(
        json['outcome_id'],
        'AgentOutcomeEvaluation.outcome_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentOutcomeEvaluation.turn_id',
      ),
      iteration: requireAgentInt(
        json['iteration'],
        'AgentOutcomeEvaluation.iteration',
      ),
      status: requireAgentString(
        json['status'],
        'AgentOutcomeEvaluation.status',
      ),
      usage: json['usage'] == null
          ? null
          : AgentSessionTokenUsageResource.fromJson(
              requireAgentObject(json['usage'], 'AgentOutcomeEvaluation.usage'),
            ),
      verdict: json['verdict'] == null
          ? null
          : requireAgentString(
              json['verdict'],
              'AgentOutcomeEvaluation.verdict',
            ),
      feedback: json['feedback'] == null
          ? null
          : requireAgentString(
              json['feedback'],
              'AgentOutcomeEvaluation.feedback',
            ),
      error: json['error'] == null
          ? null
          : AgentOutcomeError.fromJson(
              requireAgentObject(json['error'], 'AgentOutcomeEvaluation.error'),
            ),
      rawJson: _outcomeExtras(json, const [
        'id',
        'session_id',
        'outcome_id',
        'turn_id',
        'iteration',
        'status',
        'usage',
        'verdict',
        'feedback',
        'error',
      ], 'AgentOutcomeEvaluation'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'session_id': sessionId,
    'outcome_id': outcomeId,
    'turn_id': turnId,
    'iteration': iteration,
    'status': status,
    'usage': usage?.toJson(),
    'verdict': verdict,
    'feedback': feedback,
    'error': error?.toJson(),
  };

  /// Returns a validated copy, preserving additional data.
  AgentOutcomeEvaluation copyWith({
    String? id,
    String? sessionId,
    String? outcomeId,
    String? turnId,
    int? iteration,
    String? status,
    Object? usage = unsetCopyWithValue,
    Object? verdict = unsetCopyWithValue,
    Object? feedback = unsetCopyWithValue,
    Object? error = unsetCopyWithValue,
  }) {
    final value = AgentOutcomeEvaluation._(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      outcomeId: outcomeId ?? this.outcomeId,
      turnId: turnId ?? this.turnId,
      iteration: iteration ?? this.iteration,
      status: status ?? this.status,
      usage: identical(usage, unsetCopyWithValue)
          ? this.usage
          : usage as AgentSessionTokenUsageResource?,
      verdict: identical(verdict, unsetCopyWithValue)
          ? this.verdict
          : verdict as String?,
      feedback: identical(feedback, unsetCopyWithValue)
          ? this.feedback
          : feedback as String?,
      error: identical(error, unsetCopyWithValue)
          ? this.error
          : error as AgentOutcomeError?,
      rawJson: rawJson,
    );
    return AgentOutcomeEvaluation.fromJson(value.toJson());
  }
}

/// A cursor page of evaluations.
final class AgentOutcomeEvaluationList extends AgentJsonModel {
  /// The resources returned in this page, in the requested sort order.
  final List<AgentOutcomeEvaluation> data;

  /// The ID of the first resource in `data`, or `null` if the page is empty.
  final String? firstId;

  /// The ID of the last resource in `data`, or `null` if the page is empty. Pass this as `after` with the same order and filters.
  final String? lastId;

  /// Whether there are more resources to retrieve after this page.
  final bool hasMore;

  /// Fixed wire discriminator.
  String get object => 'list';

  /// Additional immutable response fields.
  final Map<String, dynamic> rawJson;
  const AgentOutcomeEvaluationList._({
    required this.data,
    required this.firstId,
    required this.lastId,
    required this.hasMore,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentOutcomeEvaluationList.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('first_id')) {
      throw const FormatException('Missing first_id');
    }
    if (!json.containsKey('last_id')) {
      throw const FormatException('Missing last_id');
    }
    requireAgentTag(json, 'object', 'list', 'AgentOutcomeEvaluationList');

    return AgentOutcomeEvaluationList._(
      data: List.unmodifiable(
        requireAgentList(json['data'], 'AgentOutcomeEvaluationList.data').map(
          (v) => AgentOutcomeEvaluation.fromJson(
            requireAgentObject(v, 'AgentOutcomeEvaluationList.data'),
          ),
        ),
      ),
      firstId: json['first_id'] == null
          ? null
          : requireAgentString(
              json['first_id'],
              'AgentOutcomeEvaluationList.first_id',
            ),
      lastId: json['last_id'] == null
          ? null
          : requireAgentString(
              json['last_id'],
              'AgentOutcomeEvaluationList.last_id',
            ),
      hasMore: requireAgentBool(
        json['has_more'],
        'AgentOutcomeEvaluationList.has_more',
      ),
      rawJson: _outcomeExtras(json, const [
        'data',
        'first_id',
        'last_id',
        'has_more',
        'object',
      ], 'AgentOutcomeEvaluationList'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'data': data.map((v) => v.toJson()).toList(),
    'first_id': firstId,
    'last_id': lastId,
    'has_more': hasMore,
    'object': object,
  };

  /// Returns a validated copy, preserving additional data.
  AgentOutcomeEvaluationList copyWith({
    List<AgentOutcomeEvaluation>? data,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
    bool? hasMore,
  }) {
    final value = AgentOutcomeEvaluationList._(
      data: data ?? this.data,
      firstId: identical(firstId, unsetCopyWithValue)
          ? this.firstId
          : firstId as String?,
      lastId: identical(lastId, unsetCopyWithValue)
          ? this.lastId
          : lastId as String?,
      hasMore: hasMore ?? this.hasMore,
      rawJson: rawJson,
    );
    return AgentOutcomeEvaluationList.fromJson(value.toJson());
  }
}

/// Spending cap in USD cents at the time of a threshold notification.
final class AgentOutcomeBudget extends AgentJsonModel {
  /// The currency of the limit, always USD.
  final String currency;

  /// The positive limit in USD cents at the time of this event.
  final int limit;

  /// Additional immutable response fields.
  final Map<String, dynamic> rawJson;
  const AgentOutcomeBudget._({
    required this.currency,
    required this.limit,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentOutcomeBudget.fromJson(Map<String, dynamic> json) {
    validateAgentInt(
      requireAgentInt(json['limit'], 'AgentOutcomeBudget.limit'),
      'AgentOutcomeBudget.limit',
      min: 1,
      max: 4503599627370495,
    );
    requireAgentTag(json, 'currency', 'usd', 'AgentOutcomeBudget');

    return AgentOutcomeBudget._(
      currency: requireAgentString(
        json['currency'],
        'AgentOutcomeBudget.currency',
      ),
      limit: requireAgentInt(json['limit'], 'AgentOutcomeBudget.limit'),
      rawJson: _outcomeExtras(json, const [
        'currency',
        'limit',
      ], 'AgentOutcomeBudget'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'currency': currency,
    'limit': limit,
  };

  /// Returns a validated copy, preserving additional data.
  AgentOutcomeBudget copyWith({int? limit}) {
    final value = AgentOutcomeBudget._(
      currency: currency,
      limit: limit ?? this.limit,
      rawJson: rawJson,
    );
    return AgentOutcomeBudget.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.set` event.
final class AgentSessionOutcomeSetEvent extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `outcome_id` value.
  final String outcomeId;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.set';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeSetEvent._({
    required this.eventId,
    required this.sessionId,
    required this.outcomeId,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeSetEvent.fromJson(Map<String, dynamic> json) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.set',
      'AgentSessionOutcomeSetEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeSetEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeSetEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeSetEvent.session_id',
      ),
      outcomeId: requireAgentString(
        json['outcome_id'],
        'AgentSessionOutcomeSetEvent.outcome_id',
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'outcome_id',
        'type',
      ], 'AgentSessionOutcomeSetEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'outcome_id': outcomeId,
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeSetEvent copyWith({
    String? eventId,
    String? sessionId,
    String? outcomeId,
  }) {
    final value = AgentSessionOutcomeSetEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      outcomeId: outcomeId ?? this.outcomeId,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeSetEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.cleared` event.
final class AgentSessionOutcomeClearedEvent extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `outcome_id` value.
  final String outcomeId;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.cleared';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeClearedEvent._({
    required this.eventId,
    required this.sessionId,
    required this.outcomeId,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeClearedEvent.fromJson(Map<String, dynamic> json) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.cleared',
      'AgentSessionOutcomeClearedEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeClearedEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeClearedEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeClearedEvent.session_id',
      ),
      outcomeId: requireAgentString(
        json['outcome_id'],
        'AgentSessionOutcomeClearedEvent.outcome_id',
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'outcome_id',
        'type',
      ], 'AgentSessionOutcomeClearedEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'outcome_id': outcomeId,
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeClearedEvent copyWith({
    String? eventId,
    String? sessionId,
    String? outcomeId,
  }) {
    final value = AgentSessionOutcomeClearedEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      outcomeId: outcomeId ?? this.outcomeId,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeClearedEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.evaluation.started` event.
final class AgentSessionOutcomeEvaluationStartedEvent
    extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `turn_id` value.
  final String turnId;

  /// The `evaluation` value.
  final AgentOutcomeEvaluation evaluation;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.evaluation.started';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeEvaluationStartedEvent._({
    required this.eventId,
    required this.sessionId,
    required this.turnId,
    required this.evaluation,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeEvaluationStartedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.evaluation.started',
      'AgentSessionOutcomeEvaluationStartedEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeEvaluationStartedEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeEvaluationStartedEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeEvaluationStartedEvent.session_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentSessionOutcomeEvaluationStartedEvent.turn_id',
      ),
      evaluation: AgentOutcomeEvaluation.fromJson(
        requireAgentObject(
          json['evaluation'],
          'AgentSessionOutcomeEvaluationStartedEvent.evaluation',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'turn_id',
        'evaluation',
        'type',
      ], 'AgentSessionOutcomeEvaluationStartedEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'turn_id': turnId,
    'evaluation': evaluation.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeEvaluationStartedEvent copyWith({
    String? eventId,
    String? sessionId,
    String? turnId,
    AgentOutcomeEvaluation? evaluation,
  }) {
    final value = AgentSessionOutcomeEvaluationStartedEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      turnId: turnId ?? this.turnId,
      evaluation: evaluation ?? this.evaluation,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeEvaluationStartedEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.evaluation.heartbeat` event.
final class AgentSessionOutcomeEvaluationHeartbeatEvent
    extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `turn_id` value.
  final String turnId;

  /// The `evaluation` value.
  final AgentOutcomeEvaluation evaluation;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.evaluation.heartbeat';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeEvaluationHeartbeatEvent._({
    required this.eventId,
    required this.sessionId,
    required this.turnId,
    required this.evaluation,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeEvaluationHeartbeatEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.evaluation.heartbeat',
      'AgentSessionOutcomeEvaluationHeartbeatEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeEvaluationHeartbeatEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeEvaluationHeartbeatEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeEvaluationHeartbeatEvent.session_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentSessionOutcomeEvaluationHeartbeatEvent.turn_id',
      ),
      evaluation: AgentOutcomeEvaluation.fromJson(
        requireAgentObject(
          json['evaluation'],
          'AgentSessionOutcomeEvaluationHeartbeatEvent.evaluation',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'turn_id',
        'evaluation',
        'type',
      ], 'AgentSessionOutcomeEvaluationHeartbeatEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'turn_id': turnId,
    'evaluation': evaluation.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeEvaluationHeartbeatEvent copyWith({
    String? eventId,
    String? sessionId,
    String? turnId,
    AgentOutcomeEvaluation? evaluation,
  }) {
    final value = AgentSessionOutcomeEvaluationHeartbeatEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      turnId: turnId ?? this.turnId,
      evaluation: evaluation ?? this.evaluation,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeEvaluationHeartbeatEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.evaluation.completed` event.
final class AgentSessionOutcomeEvaluationCompletedEvent
    extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `turn_id` value.
  final String turnId;

  /// The `evaluation` value.
  final AgentOutcomeEvaluation evaluation;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.evaluation.completed';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeEvaluationCompletedEvent._({
    required this.eventId,
    required this.sessionId,
    required this.turnId,
    required this.evaluation,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeEvaluationCompletedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.evaluation.completed',
      'AgentSessionOutcomeEvaluationCompletedEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeEvaluationCompletedEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeEvaluationCompletedEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeEvaluationCompletedEvent.session_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentSessionOutcomeEvaluationCompletedEvent.turn_id',
      ),
      evaluation: AgentOutcomeEvaluation.fromJson(
        requireAgentObject(
          json['evaluation'],
          'AgentSessionOutcomeEvaluationCompletedEvent.evaluation',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'turn_id',
        'evaluation',
        'type',
      ], 'AgentSessionOutcomeEvaluationCompletedEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'turn_id': turnId,
    'evaluation': evaluation.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeEvaluationCompletedEvent copyWith({
    String? eventId,
    String? sessionId,
    String? turnId,
    AgentOutcomeEvaluation? evaluation,
  }) {
    final value = AgentSessionOutcomeEvaluationCompletedEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      turnId: turnId ?? this.turnId,
      evaluation: evaluation ?? this.evaluation,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeEvaluationCompletedEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.evaluation.failed` event.
final class AgentSessionOutcomeEvaluationFailedEvent extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `turn_id` value.
  final String turnId;

  /// The `evaluation` value.
  final AgentOutcomeEvaluation evaluation;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.evaluation.failed';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeEvaluationFailedEvent._({
    required this.eventId,
    required this.sessionId,
    required this.turnId,
    required this.evaluation,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeEvaluationFailedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.evaluation.failed',
      'AgentSessionOutcomeEvaluationFailedEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeEvaluationFailedEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeEvaluationFailedEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeEvaluationFailedEvent.session_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentSessionOutcomeEvaluationFailedEvent.turn_id',
      ),
      evaluation: AgentOutcomeEvaluation.fromJson(
        requireAgentObject(
          json['evaluation'],
          'AgentSessionOutcomeEvaluationFailedEvent.evaluation',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'turn_id',
        'evaluation',
        'type',
      ], 'AgentSessionOutcomeEvaluationFailedEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'turn_id': turnId,
    'evaluation': evaluation.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeEvaluationFailedEvent copyWith({
    String? eventId,
    String? sessionId,
    String? turnId,
    AgentOutcomeEvaluation? evaluation,
  }) {
    final value = AgentSessionOutcomeEvaluationFailedEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      turnId: turnId ?? this.turnId,
      evaluation: evaluation ?? this.evaluation,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeEvaluationFailedEvent.fromJson(value.toJson());
  }
}

/// Received `agent.session.outcome.evaluation.interrupted` event.
final class AgentSessionOutcomeEvaluationInterruptedEvent
    extends AgentSessionEvent {
  /// The `event_id` value.
  final String eventId;

  /// The `session_id` value.
  final String sessionId;

  /// The `turn_id` value.
  final String turnId;

  /// The `evaluation` value.
  final AgentOutcomeEvaluation evaluation;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.outcome.evaluation.interrupted';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionOutcomeEvaluationInterruptedEvent._({
    required this.eventId,
    required this.sessionId,
    required this.turnId,
    required this.evaluation,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionOutcomeEvaluationInterruptedEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    requireAgentTag(
      json,
      'type',
      'agent.session.outcome.evaluation.interrupted',
      'AgentSessionOutcomeEvaluationInterruptedEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionOutcomeEvaluationInterruptedEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionOutcomeEvaluationInterruptedEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionOutcomeEvaluationInterruptedEvent.session_id',
      ),
      turnId: requireAgentString(
        json['turn_id'],
        'AgentSessionOutcomeEvaluationInterruptedEvent.turn_id',
      ),
      evaluation: AgentOutcomeEvaluation.fromJson(
        requireAgentObject(
          json['evaluation'],
          'AgentSessionOutcomeEvaluationInterruptedEvent.evaluation',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'turn_id',
        'evaluation',
        'type',
      ], 'AgentSessionOutcomeEvaluationInterruptedEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'turn_id': turnId,
    'evaluation': evaluation.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionOutcomeEvaluationInterruptedEvent copyWith({
    String? eventId,
    String? sessionId,
    String? turnId,
    AgentOutcomeEvaluation? evaluation,
  }) {
    final value = AgentSessionOutcomeEvaluationInterruptedEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      turnId: turnId ?? this.turnId,
      evaluation: evaluation ?? this.evaluation,
      rawJson: rawJson,
    );
    return AgentSessionOutcomeEvaluationInterruptedEvent.fromJson(
      value.toJson(),
    );
  }
}

/// Received `agent.session.budget_consumed_percentage` event.
final class AgentSessionBudgetConsumedPercentageEvent
    extends AgentSessionEvent {
  /// The unique event ID. Retries of this crossing retain the same ID.
  final String eventId;

  /// The session whose spending crossed the threshold.
  final String sessionId;

  /// The highest newly crossed integer percentage. Additional values may be enabled.
  final int thresholdPercentage;

  /// The limit used for this crossing, unaffected by later budget edits.
  final AgentOutcomeBudget spendControl;

  /// Fixed wire discriminator.
  @override
  String get type => 'agent.session.budget_consumed_percentage';
  @override
  final Map<String, dynamic> rawJson;
  const AgentSessionBudgetConsumedPercentageEvent._({
    required this.eventId,
    required this.sessionId,
    required this.thresholdPercentage,
    required this.spendControl,
    required this.rawJson,
  });

  /// Decodes a received value and retains additional fields.
  factory AgentSessionBudgetConsumedPercentageEvent.fromJson(
    Map<String, dynamic> json,
  ) {
    validateAgentInt(
      requireAgentInt(
        json['threshold_percentage'],
        'AgentSessionBudgetConsumedPercentageEvent.threshold_percentage',
      ),
      'AgentSessionBudgetConsumedPercentageEvent.threshold_percentage',
      min: 1,
      max: 100,
    );
    requireAgentTag(
      json,
      'type',
      'agent.session.budget_consumed_percentage',
      'AgentSessionBudgetConsumedPercentageEvent',
    );
    if (json.containsKey('obfuscation')) {
      requireAgentString(json['obfuscation'], 'obfuscation');
    }

    return AgentSessionBudgetConsumedPercentageEvent._(
      eventId: requireAgentString(
        json['event_id'],
        'AgentSessionBudgetConsumedPercentageEvent.event_id',
      ),
      sessionId: requireAgentString(
        json['session_id'],
        'AgentSessionBudgetConsumedPercentageEvent.session_id',
      ),
      thresholdPercentage: requireAgentInt(
        json['threshold_percentage'],
        'AgentSessionBudgetConsumedPercentageEvent.threshold_percentage',
      ),
      spendControl: AgentOutcomeBudget.fromJson(
        requireAgentObject(
          json['spend_control'],
          'AgentSessionBudgetConsumedPercentageEvent.spend_control',
        ),
      ),
      rawJson: _outcomeExtras(json, const [
        'event_id',
        'session_id',
        'threshold_percentage',
        'spend_control',
        'type',
      ], 'AgentSessionBudgetConsumedPercentageEvent'),
    );
  }
  @override
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'event_id': eventId,
    'session_id': sessionId,
    'threshold_percentage': thresholdPercentage,
    'spend_control': spendControl.toJson(),
    'type': type,
  };

  /// Returns a validated copy, preserving additional data.
  AgentSessionBudgetConsumedPercentageEvent copyWith({
    String? eventId,
    String? sessionId,
    int? thresholdPercentage,
    AgentOutcomeBudget? spendControl,
  }) {
    final value = AgentSessionBudgetConsumedPercentageEvent._(
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      thresholdPercentage: thresholdPercentage ?? this.thresholdPercentage,
      spendControl: spendControl ?? this.spendControl,
      rawJson: rawJson,
    );
    return AgentSessionBudgetConsumedPercentageEvent.fromJson(value.toJson());
  }
}

Map<String, dynamic> _outcomeExtras(
  Map<String, dynamic> source,
  List<String> fields,
  String context,
) => snapshotAgentJson({
  for (final entry in source.entries)
    if (!fields.contains(entry.key)) entry.key: entry.value,
}, context);
