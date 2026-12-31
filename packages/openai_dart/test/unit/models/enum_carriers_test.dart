@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_admin.dart' as admin;
import 'package:openai_dart/openai_dart_assistants.dart' as history;
import 'package:test/test.dart';

void main() {
  late Map<String, dynamic> schemas;
  setUpAll(() async {
    final library = await Isolate.resolvePackageUri(
      Uri.parse('package:openai_dart/openai_dart.dart'),
    );
    final file = File.fromUri(library!.resolve('../specs/openapi.json'));
    final spec = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final components = spec['components'] as Map<String, dynamic>;
    schemas = components['schemas'] as Map<String, dynamic>;
  });

  void enumCase(String name, FutureOr<Object?> Function(String) project) {
    test(name, () async {
      final schema = schemas[name] as Map<String, dynamic>;
      final choices = (schema['enum'] as List).cast<String>();
      expect(choices, isNotEmpty);
      for (final value in choices) {
        expect(await project(value), value, reason: '$name.$value');
      }
    });
  }

  enumCase(
    'ApiKeyExpiryPolicySource',
    (v) => admin.AdminEffectiveApiKeyExpiryLimit.fromJson({
      'source': v,
      'value': 1,
    }).source,
  );
  enumCase(
    'ApiKeySpendLimitEnforcementStatus',
    (v) => admin.AdminApiKeySpendLimitEnforcementBody.fromJson({
      'status': v,
    }).status,
  );
  enumCase(
    'ProjectCyberAccessParam',
    (v) => admin.AdminUpdateProjectAccessProgramsParam.fromJson({
      'cyber': v,
    }).toJson()['cyber'],
  );
  enumCase(
    'PublicProjectCyberAccess',
    (v) => admin.AdminProjectAccessPrograms.fromJson({'cyber': v}).cyber,
  );
  enumCase(
    'PublicProjectResidency',
    (v) => admin.AdminProjectCreateRequest(
      name: 'test',
      residency: v,
    ).toJson()['residency'],
  );
  enumCase(
    'ProjectApiKeyStatus',
    (v) => admin.ProjectApiKey.fromJson({
      'object': 'organization.project.api_key',
      'id': 'key',
      'name': 'Key',
      'created_at': 1,
      'last_used_at': null,
      'redacted_value': 'x',
      'status': v,
      'owner_project_access': 'active',
      'owner': const {
        'type': 'service_account',
        'service_account': {
          'id': 'owner',
          'name': 'test',
          'created_at': 1,
          'role': 'member',
        },
      },
    }).status,
  );
  enumCase('ProjectApiKeyStatusFilter', (v) async {
    final client = _admin();
    await client.organization.projects.apiKeys.list('p', status: v);
    return client.query['status'];
  });
  enumCase('RuleType', (v) async {
    final client = _admin();
    await client.organization.health.list(type: v);
    return client.query['type'];
  });
  enumCase('PublicUsageApiSource', (v) async {
    final client = _admin();
    await client.organization.usage.costs(startTime: 1, apiSource: v);
    return client.query['api_source'];
  });
  enumCase(
    'ReportedCompletionWindow',
    (v) => admin.OrganizationCostResult.fromJson({
      'object': 'organization.costs.result',
      'completion_window': v,
      'amount': const {'value': 1.25, 'currency': 'usd'},
      'line_item': 'line',
      'project_id': 'project',
    }).toJson()['completion_window'],
  );
  enumCase(
    'HealthAlertObject',
    (v) =>
        admin.HealthAlert.fromJson({..._alert, 'object': v}).toJson()['object'],
  );
  enumCase(
    'TransitionType',
    (v) => admin.HealthAlert.fromJson({..._alert, 'type': v}).toJson()['type'],
  );
  enumCase(
    'ErrorStatusClass',
    (v) => admin.HealthAlertCondition.errorRate(
      threshold: 0.2,
      windowSeconds: 300,
      statusClass: v,
    ).toJson()['status_class'],
  );
  enumCase(
    'RateLimitMetric1',
    (v) => admin.HealthAlertCondition.rateLimitUtilization(
      metric: v,
    ).toJson()['metric'],
  );
  enumCase(
    'SourceTier',
    (v) => admin.HealthAlertCondition.serviceTierFallbackRate(
      threshold: 0.1,
      sourceTier: v,
    ).toJson()['source_tier'],
  );
  enumCase(
    'ServiceTier-2',
    (v) => admin.HealthAlertFilters.fromJson({
      'service_tiers': [v],
    }).serviceTiers!.single,
  );
  enumCase(
    'RateLimitMetric',
    (v) => admin.HealthAlertMeasurement.fromJson({
      'type': 'rate_limit_utilization',
      'metric': v,
      'rate_limit_scope': 'project',
      'consecutive_minutes': 2,
      'value': 0.1,
      'threshold': 0.1,
    }).metric,
  );
  enumCase(
    'FallbackSourceTier',
    (v) => admin.HealthAlertMeasurement.fromJson({
      'type': 'service_tier_fallback_rate',
      'source_tier': v,
      'eligible_attempt_count': 2,
      'fallback_count': 1,
      'value': 0.5,
      'threshold': 0.5,
    }).sourceTier,
  );

  // The retired Assistants API has its own ranker spelling.
  enumCase(
    'AssistantSupportedModels',
    (v) => history.CreateAssistantRequest(model: v).toJson()['model'],
  );
  enumCase(
    'FileSearchRanker',
    (v) => history.FileSearchRankingOptions.fromJson({
      'ranker': v,
      'score_threshold': 0.1,
    }).toJson()['ranker'],
  );
  enumCase('BetaRankerVersionType', (v) {
    final json = {
      'type': 'file_search',
      'vector_store_ids': ['vs'],
      'ranking_options': {
        'ranker': v,
        'hybrid_search': {'embedding_weight': 1, 'text_weight': 0.25},
      },
    };
    final tool = ResponseTool.fromJson(json) as FileSearchTool;
    expect(tool.toJson(), json);
    expect(tool.toRequestJson(), json);
    expect(
      tool.rankingOptions!.hybridSearch,
      const HybridSearchOptions(embeddingWeight: 1, textWeight: 0.25),
    );
    return tool.rankingOptions!.ranker;
  });
  enumCase(
    'BetaComputerEnvironment',
    (v) => ComputerUseTool.fromJson({
      'type': 'computer_use_preview',
      'environment': v,
      'display_width': 20,
      'display_height': 10,
    }).toJson()['environment'],
  );
  enumCase(
    'BetaGrammarSyntax1',
    (v) =>
        (CustomTool.fromJson({
              'type': 'custom',
              'name': 'test',
              'format': {'type': 'grammar', 'syntax': v, 'definition': 'x'},
            }).toJson()['format']
            as Map)['syntax'],
  );
  enumCase(
    'BetaImageBackground',
    (v) => ImageGenerationCallOutputItem.fromJson({
      'type': 'image_generation_call',
      'id': 'i',
      'status': 'completed',
      'result': 'data',
      'background': v,
    }).background!.toJson(),
  );
  enumCase(
    'BetaImageGenActionEnum',
    (v) => ImageGenerationTool.fromJson({
      'type': 'image_generation',
      'action': v,
    }).toJson()['action'],
  );
  enumCase(
    'BetaMessageStatus',
    (v) => MessageOutputItem.fromJson({
      'type': 'message',
      'id': 'm',
      'status': v,
      'role': 'assistant',
      'content': const <Object>[],
    }).status!.toJson(),
  );
  enumCase(
    'BetaModerationMode',
    (v) => ModerationConfigParam.fromJson({'mode': v}).toJson()['mode'],
  );
  enumCase('ImageModeration', (v) => ImageModerationLevel.fromJson(v).toJson());
  enumCase(
    'BetaSearchContextSize',
    (v) => WebSearchTool.fromJson({
      'type': 'web_search_preview',
      'search_context_size': v,
    }).toJson()['search_context_size'],
  );
  enumCase(
    'WebSearchContextSize',
    (v) => WebSearchOptions.fromJson({
      'search_context_size': v,
    }).toJson()['search_context_size'],
  );

  enumCase(
    'ChatCompletionRole',
    (v) => ChatMessage.fromJson({
      'role': v,
      'content': 'hi',
      if (v == 'tool') 'tool_call_id': 'call',
      if (v == 'function') 'name': 'f',
    }).toJson()['role'],
  );
  enumCase(
    'LiveDetailEnum',
    (v) => LiveDecisionInputImageParam.fromJson({
      'type': 'input_image',
      'image_url': 'https://example.invalid',
      'detail': v,
    }).toJson()['detail'],
  );
  enumCase(
    'LiveFunctionCallItemStatus',
    (v) => LiveDecisionFunctionCallParam.fromJson({
      'type': 'function_call',
      'call_id': 'c',
      'name': 'f',
      'arguments': '{}',
      'status': v,
    }).toJson()['status'],
  );
  enumCase(
    'LiveMessagePhase',
    (v) => LiveDecisionMessageParam.fromJson({
      'role': 'assistant',
      'content': 'hello',
      'phase': v,
    }).toJson()['phase'],
  );
  enumCase(
    'MessagePhaseParam-2',
    (v) => AgentSessionInitialMessage.fromJson({
      'role': 'assistant',
      'content': 'hello',
      'phase': v,
    }).toJson()['phase'],
  );
  enumCase(
    'ProvenanceCheckObject',
    (v) => ContentProvenanceCheck.fromJson({
      'object': v,
      'created_at': 1,
      'results': const <Object>[],
    }).toJson()['object'],
  );
  enumCase(
    'EvaluationStatusResource',
    (v) =>
        AgentOutcomeEvaluation.fromJson({..._evaluation, 'status': v}).status,
  );
  enumCase(
    'VerdictResource',
    (v) =>
        AgentOutcomeEvaluation.fromJson({..._evaluation, 'verdict': v}).verdict,
  );
  enumCase(
    'AttachmentType',
    (v) =>
        (ThreadItem.fromJson({
                  ..._thread,
                  'type': 'chatkit.user_message',
                  'content': const <Object>[],
                  'inference_options': null,
                  'attachments': [
                    {
                      'type': v,
                      'id': 'a',
                      'name': 'a',
                      'mime_type': 'image/png',
                      'preview_url': null,
                    },
                  ],
                })
                as ChatkitUserMessage)
            .attachments
            .single
            .type,
  );
  enumCase(
    'ClientToolCallStatus',
    (v) =>
        (ThreadItem.fromJson({
                  ..._thread,
                  'type': 'chatkit.client_tool_call',
                  'status': v,
                  'call_id': 'c',
                  'name': 'f',
                  'arguments': '{}',
                  'output': null,
                })
                as ChatkitClientToolCall)
            .status,
  );
  enumCase('TaskType', (v) {
    final item = ThreadItem.fromJson({
      ..._thread,
      'type': 'chatkit.task',
      'task_type': v,
      'summary': null,
      'heading': null,
    });
    expect(item.toJson()['task_type'], v);
    final group =
        ThreadItem.fromJson({
              ..._thread,
              'type': 'chatkit.task_group',
              'tasks': [
                {'type': v, 'summary': null, 'heading': null},
              ],
            })
            as ChatkitTaskGroup;
    return group.tasks.single.type;
  });

  String patch(String value, {bool returned = true}) =>
      ApplyPatchItem.fromJson({
        if (returned) 'id': 'patch',
        'type': 'apply_patch_call',
        'call_id': 'c',
        'status': value,
        'operation': const {'type': 'delete_file', 'path': 'file'},
      }, returned: returned).status;
  String result(String value, {bool returned = true}) =>
      ApplyPatchItem.fromJson({
        if (returned) 'id': 'patch',
        'type': 'apply_patch_call_output',
        'call_id': 'c',
        'status': value,
        'output': 'ok',
      }, returned: returned).status;
  enumCase('ApplyPatchCallStatus', patch);
  enumCase('ApplyPatchCallOutputStatus', result);
  enumCase('BetaApplyPatchCallStatus', patch);
  enumCase('BetaApplyPatchCallOutputStatus', result);
  enumCase('BetaApplyPatchCallStatusParam', (v) => patch(v, returned: false));
  enumCase(
    'BetaApplyPatchCallOutputStatusParam',
    (v) => result(v, returned: false),
  );
  String? deadline(String value) => ReasoningTimingItem.fromJson({
    'type': 'reasoning_deadline',
    'id': 'r',
    'deadline': '2026-01-01T00:00:00Z',
    'reason': value,
  }).reason;
  enumCase('ReasoningDeadlineReason', deadline);
  enumCase('BetaReasoningDeadlineReason', deadline);
  Object? error(String value) => ResponseError.fromJson({
    'message': 'error',
    'code': value,
  }).toJson()['code'];
  enumCase('ResponseErrorCode', error);
  enumCase('BetaResponseErrorCode', error);
  Object? audio(String value) => ResponsesAudioFormat.fromJson({
    'type': value,
    'sample_rate': 24000,
  }).toRequestJson()['type'];
  enumCase('_RawAudioFormatType', audio);
  enumCase('Beta_RawAudioFormatType', audio);
}

const Map<String, dynamic> _evaluation = {
  'id': 'e',
  'session_id': 's',
  'outcome_id': 'goal',
  'turn_id': 't',
  'iteration': 1,
  'status': 'completed',
  'usage': null,
  'verdict': null,
  'feedback': null,
  'error': null,
};
const Map<String, dynamic> _thread = {
  'object': 'chatkit.thread_item',
  'id': 'i',
  'thread_id': 't',
  'created_at': 1,
};
const Map<String, dynamic> _alert = {
  'id': 'a',
  'object': 'health.alert',
  'type': 'triggered',
  'alert_rule_id': 'r',
  'occurred_at': 300,
  'created_at': 301,
  'dimensions': {'project_id': 'p', 'model': null, 'service_tier': null},
  'window': {'started_at': 1, 'ended_at': 300},
  'measurement': {
    'type': 'error_rate',
    'value': 0.2,
    'threshold': 0.1,
    'request_count': 25,
    'error_count': 5,
  },
};

({admin.AdminOrganizationResource organization, Map<String, String> query})
_admin() {
  final query = <String, String>{};
  final client = admin.OpenAIAdminClient.withApiKey(
    'fixture',
    httpClient: MockClient((request) async {
      query.addAll(request.url.queryParameters);
      final page = {
        'object': request.url.path.endsWith('api_keys') ? 'list' : 'page',
        'data': <Object>[],
        'has_more': false,
        'next': null,
        'next_page': null,
        'first_id': null,
        'last_id': null,
      };
      return http.Response(
        jsonEncode(page),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
  addTearDown(client.close);
  return (organization: client.organization, query: query);
}
