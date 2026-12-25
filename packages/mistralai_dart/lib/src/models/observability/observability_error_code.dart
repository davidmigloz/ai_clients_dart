/// Error codes for observability API errors.
enum ObservabilityErrorCode {
  /// An unknown error occurred.
  unknownError('UNKNOWN_ERROR'),

  /// Request validation failed.
  validationError('VALIDATION_ERROR'),

  /// Authorization forbidden.
  authForbidden('AUTH_FORBIDDEN'),

  /// Not a workspace admin.
  authForbiddenNotWorkspaceAdmin('AUTH_FORBIDDEN_NOT_WORKSPACE_ADMIN'),

  /// Workspace not found.
  authForbiddenWorkspaceNotFound('AUTH_FORBIDDEN_WORKSPACE_NOT_FOUND'),

  /// Role not found.
  authForbiddenRoleNotFound('AUTH_FORBIDDEN_ROLE_NOT_FOUND'),

  /// Unauthorized.
  authUnauthorized('AUTH_UNAUTHORIZED'),

  /// Feature not supported.
  featureNotSupported('FEATURE_NOT_SUPPORTED'),

  /// Bad request for fields.
  fieldsBadRequest('FIELDS_BAD_REQUEST'),

  /// Fields not found.
  fieldsNotFound('FIELDS_NOT_FOUND'),

  /// Search not found.
  searchNotFound('SEARCH_NOT_FOUND'),

  /// Bad search request.
  searchBadRequest('SEARCH_BAD_REQUEST'),

  /// Search service unavailable.
  searchServiceUnavailable('SEARCH_SERVICE_UNAVAILABLE'),

  /// Database error.
  databaseError('DATABASE_ERROR'),

  /// Database timeout.
  databaseTimeout('DATABASE_TIMEOUT'),

  /// Database unavailable.
  databaseUnavailable('DATABASE_UNAVAILABLE'),

  /// Database query error.
  databaseQueryError('DATABASE_QUERY_ERROR'),

  /// Filter to SQL conversion error.
  searchFilterToSqlConversionError('SEARCH_FILTER_TO_SQL_CONVERSION_ERROR'),

  /// Judge conversation format error.
  judgeConversationFormatError('JUDGE_CONVERSATION_FORMAT_ERROR'),

  /// Judge Mistral API error.
  judgeMistralApiError('JUDGE_MISTRAL_API_ERROR'),

  /// Judge Mistral API timeout.
  judgeMistralApiTimeout('JUDGE_MISTRAL_API_TIMEOUT'),

  /// Judge name already exists.
  judgeNameAlreadyExists('JUDGE_NAME_ALREADY_EXISTS'),

  /// Judge not found.
  judgeNotFound('JUDGE_NOT_FOUND'),

  /// Judge already has a new version.
  judgeAlreadyHasNewVersion('JUDGE_ALREADY_HAS_NEW_VERSION'),

  /// Judge used in campaign cannot be updated.
  judgeUsedInCampaignCannotBeUpdated(
    'JUDGE_USED_IN_CAMPAIGN_CANNOT_BE_UPDATED',
  ),

  /// Judge did not change.
  judgeDidNotChange('JUDGE_DID_NOT_CHANGE'),

  /// Campaign not found.
  campaignNotFound('CAMPAIGN_NOT_FOUND'),

  /// Campaign has no matching events.
  campaignNoMatchingEvents('CAMPAIGN_NO_MATCHING_EVENTS'),

  /// Dataset not found.
  datasetNotFound('DATASET_NOT_FOUND'),

  /// Dataset task not found.
  datasetTaskNotFound('DATASET_TASK_NOT_FOUND'),

  /// Dataset record not found.
  datasetRecordNotFound('DATASET_RECORD_NOT_FOUND'),

  /// Dataset record format error.
  datasetRecordFormatError('DATASET_RECORD_FORMAT_ERROR'),

  /// Agent not found.
  agentNotFound('AGENT_NOT_FOUND'),

  /// Agent Mistral API error.
  agentMistralApiError('AGENT_MISTRAL_API_ERROR'),

  /// Evaluation not found.
  evaluationNotFound('EVALUATION_NOT_FOUND'),

  /// Evaluation currently running.
  evaluationCurrentlyRunning('EVALUATION_CURRENTLY_RUNNING'),

  /// Evaluation record not found.
  evaluationRecordNotFound('EVALUATION_RECORD_NOT_FOUND'),

  /// Evaluation run not found.
  evaluationRunNotFound('EVALUATION_RUN_NOT_FOUND'),

  /// Evaluation run transition is invalid.
  evaluationRunTransitionIsInvalid('EVALUATION_RUN_TRANSITION_IS_INVALID'),

  /// Evaluation run is already running.
  evaluationRunTransitionIsRunningAlready(
    'EVALUATION_RUN_TRANSITION_IS_RUNNING_ALREADY',
  ),

  /// Evaluation run transition error.
  evaluationRunTransitionError('EVALUATION_RUN_TRANSITION_ERROR'),

  /// Evaluation name already exists.
  evaluationNameAlreadyExists('EVALUATION_NAME_ALREADY_EXISTS'),

  /// Project name already exists.
  projectNameAlreadyExists('PROJECT_NAME_ALREADY_EXISTS'),

  /// Span not found.
  spanNotFound('SPAN_NOT_FOUND'),

  /// Trace not found.
  traceNotFound('TRACE_NOT_FOUND'),

  /// Traces filter query parse error.
  tracesFilterQueryParseError('TRACES_FILTER_QUERY_PARSE_ERROR'),

  /// Template syntax error.
  templateSyntaxError('TEMPLATE_SYNTAX_ERROR'),

  /// Template error.
  templateError('TEMPLATE_ERROR'),

  /// Judge writes frozen.
  judgeWritesFrozen('JUDGE_WRITES_FROZEN'),

  /// Dataset record id conflict.
  datasetRecordIdConflict('DATASET_RECORD_ID_CONFLICT'),

  /// Evaluation run output record conflict.
  evaluationRunOutputRecordConflict('EVALUATION_RUN_OUTPUT_RECORD_CONFLICT'),

  /// Evaluation run input record conflict.
  evaluationRunInputRecordConflict('EVALUATION_RUN_INPUT_RECORD_CONFLICT'),

  /// Project not found.
  projectNotFound('PROJECT_NOT_FOUND'),

  /// Pipeline config not found.
  pipelineConfigNotFound('PIPELINE_CONFIG_NOT_FOUND'),

  /// Pipeline config already exists.
  pipelineConfigAlreadyExists('PIPELINE_CONFIG_ALREADY_EXISTS'),

  /// Pipeline not found.
  pipelineNotFound('PIPELINE_NOT_FOUND'),

  /// Pipeline already exists.
  pipelineAlreadyExists('PIPELINE_ALREADY_EXISTS'),

  /// Scorer not found.
  scorerNotFound('SCORER_NOT_FOUND'),

  /// Scorer already exists.
  scorerAlreadyExists('SCORER_ALREADY_EXISTS'),

  /// Scorer config kind mismatch.
  scorerConfigKindMismatch('SCORER_CONFIG_KIND_MISMATCH'),

  /// Optimization not found.
  optimizationNotFound('OPTIMIZATION_NOT_FOUND'),

  /// Optimization trial key already exists.
  optimizationTrialKeyAlreadyExists('OPTIMIZATION_TRIAL_KEY_ALREADY_EXISTS'),

  /// Optimization trial observation already exists.
  optimizationTrialObservationAlreadyExists(
    'OPTIMIZATION_TRIAL_OBSERVATION_ALREADY_EXISTS',
  ),

  /// Ocsf not enabled.
  ocsfNotEnabled('OCSF_NOT_ENABLED'),

  /// Wire value `DESTINATION_NOT_FOUND`.
  destinationNotFound('DESTINATION_NOT_FOUND'),

  /// Wire value `DESTINATION_ALREADY_EXISTS`.
  destinationAlreadyExists('DESTINATION_ALREADY_EXISTS'),

  /// Wire value `WORKSPACE_NOT_FOUND`.
  workspaceNotFound('WORKSPACE_NOT_FOUND'),

  /// Wire value `SCORER_IN_USE`.
  scorerInUse('SCORER_IN_USE'),

  /// Wire value `SCORER_TEMPLATE_NOT_FOUND`.
  scorerTemplateNotFound('SCORER_TEMPLATE_NOT_FOUND'),

  /// Wire value `EVALUATION_RUN_NOT_IN_EVALUATION`.
  evaluationRunNotInEvaluation('EVALUATION_RUN_NOT_IN_EVALUATION'),

  /// Wire value `COMPARISON_WORK_LIMIT_EXCEEDED`.
  comparisonWorkLimitExceeded('COMPARISON_WORK_LIMIT_EXCEEDED'),

  /// Wire value `COMPARISON_RUNS_CHANGED`.
  comparisonRunsChanged('COMPARISON_RUNS_CHANGED'),

  /// Unknown error code (forward-compatible fallback).
  unknown('UNKNOWN');

  const ObservabilityErrorCode(this.value);

  /// The string value of this error code.
  final String value;

  /// Converts to a JSON value.
  String toJson() => value;

  /// Creates an [ObservabilityErrorCode] from a JSON value.
  static ObservabilityErrorCode fromJson(String? value) => fromString(value);

  /// Creates an [ObservabilityErrorCode] from a string value.
  static ObservabilityErrorCode fromString(String? value) {
    if (value == null) return ObservabilityErrorCode.unknown;
    return ObservabilityErrorCode.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ObservabilityErrorCode.unknown,
    );
  }
}
