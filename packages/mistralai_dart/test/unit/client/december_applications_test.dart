import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mistralai_dart/mistralai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object?> _webhook = {
  'id': 'source-1',
  'creator_id': 'creator-1',
  'organization_id': 'org-1',
  'workspace_id': 'workspace-1',
  'owner_type': 'workspace',
  'provider': 'github',
  'name': 'Provider deliveries',
  'url': 'https://example.test/providers/github/sources/source-1',
  'http_method': 'POST',
  'url_verified': true,
  'signature_hash_algorithm': 'sha256',
  'signature_header_name': 'X-Hub-Signature-256',
  'validity_period_second': null,
  'signature_extractor_regex': null,
  'timestamp_extractor_regex': null,
  'signature_payload_pattern': null,
  'signature_encoding': 'hex',
  'success_status_code': 200,
  'url_verification_token': 'fixture-provider-token',
  'expires_at': null,
  'created_at': '2026-11-27T10:00:00Z',
  'updated_at': '2026-11-27T10:00:00Z',
};
const Map<String, Object?> _trigger = {
  'id': 'trigger-1',
  'creator_id': 'creator-1',
  'workspace_id': 'workspace-1',
  'organization_id': 'org-1',
  'customer_id': 'customer-1',
  'owner_type': 'workspace',
  'event_source': _webhook,
  'handler': 'workflows',
  'action': {'type': 'start_workflow', 'primitive_id': 'workflow-1'},
  'filters': null,
  'title': 'Start workflow',
};

void main() {
  test('creator kinds, including service principals, survive nested reads', () {
    final data = Map<String, dynamic>.of(_trigger)
      ..addAll(const {
        'creator_type': 'service_account',
        'state': 'deactivated_by_mistral',
        'event_source': {..._webhook, 'creator_type': 'future'},
      });
    final trigger = Trigger.fromJson(data);
    expect(trigger.creatorType, 'service_account');
    expect(trigger.state, TriggerState.deactivatedByMistral);
    expect(trigger.copyWith().toJson()['creator_type'], 'service_account');
    expect(trigger.copyWith(creatorType: 'user'), isNot(trigger));
    expect(Trigger.fromJson(_trigger).creatorType, 'user');
    expect(
      trigger.copyWith().toJson()['event_source'],
      containsPair('creator_type', 'future'),
    );
    final hook = Webhook.fromJson(const {
      ..._webhook,
      'creator_type': 'service_account',
    });
    expect(hook.copyWith().toJson()['creator_type'], 'service_account');
    expect(hook.copyWith(creatorType: 'user'), isNot(hook));
    expect(Webhook.fromJson(_webhook).creatorType, 'user');
    expect(
      () => Webhook.fromJson(const {..._webhook, 'creator_type': null}),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => Trigger.fromJson(const {..._trigger, 'creator_type': null}),
      throwsA(isA<TypeError>()),
    );
  });
  late MistralClient client;
  late List<http.Request> calls;
  Object? result;
  int? status;
  setUp(() {
    calls = [];
    result = null;
    status = null;
    client = MistralClient.withApiKey(
      'workspace',
      httpClient: MockClient((request) async {
        calls.add(request);
        expect(request.headers['authorization'], 'Bearer workspace');
        if (result is String) {
          return http.Response(
            result! as String,
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }
        if (result == null) return http.Response('', 204);
        return http.Response(
          jsonEncode(result),
          status ?? 200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
  tearDown(() {
    client.close();
  });
  void check(String method, String path) {
    expect(calls.last.method, method);
    expect(calls.last.url.path, path);
  }

  test(
    'history resumes after the supplied event, stops on done and reports server errors',
    () async {
      result = {'namespace': 'worker'};
      expect(await client.workflows.core.getSchedulerNamespace(), 'worker');
      check('GET', '/v1/workflows/workers/whoami');
      result =
          'id: 42\nretry: 500\nevent: history_event\ndata: {"eventId":"42","eventType":"workflow"}\n\nevent: done\n\nevent: history_event\ndata: {"eventId":"43"}\n\n';
      final event = await client.workflows.runs
          .streamHistory(
            runId: 'run/a',
            decodePayloads: false,
            lastEventId: '38',
            lastEventIdHeader: '41',
          )
          .single;
      check('GET', '/v1/workflows/runs/run%2Fa/history/stream');
      expect(calls.last.url.queryParameters, {
        'last_event_id': '38',
        'decode_payloads': 'false',
      });
      expect(calls.last.headers['last-event-id'], '41');
      expect(calls.last.headers['accept'], 'text/event-stream');
      final streamed = StreamEventSsePayload.fromJson(const {
        'workflow_context': <String, dynamic>{},
        'timestamp_unix_nano': 123456789,
      });
      expect(streamed.toJson()['timestamp_unix_nano'], 123456789);
      expect(
        streamed.copyWith(timestampUnixNano: null).timestampUnixNano,
        isNull,
      );
      expect(event.retry, 500);
      expect(event.eventId, '42');
      expect(event.data, {'eventId': '42', 'eventType': 'workflow'});
      expect(WorkflowHistoryEvent.fromJson(event.toJson()), event.copyWith());
      result =
          'event: error\ndata: {"error":"terminated","reason":"server"}\n\n';
      await expectLater(
        client.workflows.runs.streamHistory(runId: 'r'),
        emitsError(isA<StreamException>()),
      );
    },
  );
  test(
    'prebuilt images do not send a Git revision or accept build sources',
    () {
      const image = DeploymentWorkerSpecInput(
        image: 'worker:v2',
        registrySecret: 'secret:workspace:registry',
      );
      const git = DeploymentWorkerSpecInput(repositoryUrl: 'repo');
      expect(git.toJson()['revision'], 'main');
      expect(
        git.copyWith(revision: null).toJson(),
        isNot(contains('revision')),
      );
      expect(image.toJson(), {
        'image': 'worker:v2',
        'registry_secret': 'secret:workspace:registry',
      });
      expect(DeploymentWorkerSpecInput.fromJson(image.toJson()), image);
      expect(image.copyWith(repositoryUrl: 'repo').toJson, throwsArgumentError);
      expect(
        const WorkflowsWorkerSpecUpdate(
          archiveId: 'a',
          skipSubmodules: true,
        ).toJson,
        throwsArgumentError,
      );
      expect(
        const WorkflowsWorkerSpecUpdate(
          secrets: [],
          buildDirectory: 'ops',
          dockerfilePath: 'build',
        ).toJson(),
        {
          'secrets': <Object>[],
          'build_directory': 'ops',
          'dockerfile_path': 'build',
        },
      );
      expect(
        ExecutionError.fromJson(const {
          'code': 'timeout',
          'detail': 'slow',
        }).code,
        'timeout',
      );
    },
  );
  test('legacy backend fields may coexist with matching worker settings', () {
    const legacy = DeploymentMistralCloudBackendSpec(
      buildDirectory: 'build',
      secrets: [],
    );
    const spec = DeploymentWorkerSpecInput(
      repositoryUrl: 'repo',
      backendSpec: legacy,
      buildDirectory: 'build',
      secrets: [],
      dockerfilePath: 'Dockerfile',
    );
    expect(spec.toJson()['build_directory'], 'build');
    expect(
      spec.copyWith(buildDirectory: 'different').toJson,
      throwsArgumentError,
    );
    const update = WorkflowsWorkerSpecUpdate(backendSpec: legacy, secrets: []);
    expect(update.toJson()['secrets'], isEmpty);
    expect(
      update.copyWith(buildDirectory: 'different').toJson,
      throwsArgumentError,
    );
  });
  test(
    'trigger state and protected responses support activation and deactivation',
    () async {
      result = {
        ..._trigger,
        'state': 'deactivated_after_repeated_failures',
        'metadata': {'team': 'blue'},
        'description': 'Push',
        'deactivated_at': 'now',
      };
      final trigger = await client.triggers.deactivate(triggerId: 't');
      check('POST', '/v1/triggers/t/deactivate');
      expect(trigger.state, TriggerState.deactivatedAfterRepeatedFailures);
      expect(trigger.copyWith(metadata: null).metadata, isNull);
      result = {..._trigger, 'state': 'active'};
      expect(
        (await client.triggers.activate(triggerId: 't')).state,
        TriggerState.active,
      );
      check('POST', '/v1/triggers/t/activate');
      expect(WebhookProvider.fromJson('gitlab'), WebhookProvider.gitlab);
      expect(TriggerStatus.fromJson('SKIPPED'), TriggerStatus.skipped);
      result = {'data': <Object>[]};
      await client.prompts.list(search: 'shared prompt');
      check('GET', '/v2/prompts');
      expect(calls.last.url.queryParameters, {'search': 'shared prompt'});
    },
  );
  test(
    'patch and filtered deletion encode exact fields and expose partial progress',
    () async {
      final search = client.managedSearchIndexes;
      result = {'chunk_count': 2, 'document_id': 'a/b'};
      final updated = await search.updateDocument(
        indexName: 'docs',
        documentId: 'a/b',
        fields: {'published': false},
      );
      expect(updated.chunkCount, 2);
      check('PATCH', '/v1/context/search-indexes/docs/documents/a%2Fb');
      expect(jsonDecode(calls.last.body), {'published': false});
      result = {
        'deleted_document_ids': ['a/b'],
        'matched': 2,
        'has_more': true,
      };
      const request = DeleteSearchDocumentsByFilterRequest(
        filter: SearchContainsFilter(
          field: 'tags',
          mode: 'all',
          values: ['old', 2],
        ),
      );
      expect(
        DeleteSearchDocumentsByFilterRequest.fromJson(request.toJson()),
        request,
      );
      final deleted = await search.deleteDocumentsByFilter(
        indexName: 'docs',
        request: request,
      );
      check('POST', '/v1/context/search-indexes/docs/documents/delete');
      expect(jsonDecode(calls.last.body), {
        'filter': {
          'type': 'contains',
          'field': 'tags',
          'mode': 'all',
          'values': ['old', 2],
        },
      });
      expect(deleted.hasMore, isTrue);
      Future<UpdateSearchDocumentResponse> patch(Map<String, dynamic> fields) =>
          search.updateDocument(
            indexName: 'docs',
            documentId: 'missing',
            fields: fields,
          );
      await expectLater(patch({}), throwsArgumentError);
      status = 404;
      result = {'type': 'document_not_found', 'document_id': 'missing'};
      await expectLater(
        patch({'tag': 'x'}),
        throwsA(
          isA<ManagedSearchQueryException>()
              .having(
                (e) => e.errors.single,
                'missing document',
                isA<SearchDocumentNotFound>(),
              )
              .having((e) => e.statusCode, 'status', 404),
        ),
      );
      result = {'detail': 'missing index'};
      await expectLater(
        patch({'tag': 'x'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e,
            'index',
            isNot(isA<ManagedSearchQueryException>()),
          ),
        ),
      );

      expect(
        const SearchContainsFilter(
          field: 'tags',
          mode: 'any',
          values: [],
        ).toJson,
        throwsArgumentError,
      );
      status = 400;
      result = [
        {'type': 'empty_filter_group'},
      ];
      await expectLater(
        search.deleteDocumentsByFilter(indexName: 'docs', request: request),
        throwsA(
          isA<ManagedSearchQueryException>().having(
            (e) => e.errors.single,
            'problem',
            isA<SearchEmptyFilterGroup>(),
          ),
        ),
      );
    },
  );
  test('record splits, templates and scorer versions', () async {
    final obs = client.observability;
    result = {
      'records': {'count': 0, 'results': <Object>[]},
    };
    await obs.datasets.listRecords(
      datasetId: 'data',
      split: 'dev',
      splitPath: 'properties.phase',
    );
    check('GET', '/v1/observability/datasets/data/records');
    expect(calls.last.url.queryParameters, {
      'split': 'dev',
      'split_path': 'properties.phase',
    });
    const config = {
      'model': 'judge',
      'output_spec': <String, dynamic>{},
      'prompt_template': 'test',
    };
    const template = {
      'name': 'Accuracy',
      'slug': 'accuracy',
      'description': 'scores',
      'config': config,
      'variables': [
        {'name': 'input', 'description': 'task'},
      ],
    };
    result = {
      'data': [template],
    };
    final templates = await obs.scorers.listTemplates();
    check('GET', '/v1/observability/scorer-templates');
    result = template;
    expect(
      await obs.scorers.getTemplate(slug: 'accuracy'),
      templates.data.single,
    );
    check('GET', '/v1/observability/scorer-templates/accuracy');
    result = {
      'config': config,
      'created_at': '2026-01-02T00:00:00Z',
      'creator_id': 'x',
      'variables': ['input'],
      'version': 3,
    };
    expect(
      (await obs.scorers.getVersion(scorerSlug: 'a/b', version: 3)).version,
      3,
    );
    check('GET', '/v1/observability/scorers/a%2Fb/versions/3');
    result = null;
    await obs.scorers.delete(scorerSlug: 'a/b');
    check('DELETE', '/v1/observability/scorers/a%2Fb');
  });
  test(
    'evaluation metrics, pass statistics, histograms and run filters retain new values',
    () {
      final score = ScoreSortInput.fromJson(const {
        'kind': 'score',
        'metric': 'pass_at_5',
        'evaluator_name': 'quality',
      });
      expect(score.toJson()['metric'], 'pass_at_5');
      final pass = EvaluatorStatisticSpec.fromJson({
        'kind': 'pass_at',
        'threshold': 1,
        'k': 5,
      });
      expect(pass, isA<PassStatisticSpec>());
      expect(
        const PassStatisticSpec(kind: 'pass_at', threshold: 1, k: 0).toJson,
        throwsArgumentError,
      );
      expect(
        const PassStatisticSpec(kind: 'bad', threshold: 1, k: 1).toJson,
        throwsArgumentError,
      );
      expect(EvaluatorStatisticSpec.fromJson(pass.toJson()), pass);
      final stats = NumericStatistics.fromJson(const {
        'expected_count': 5,
        'task_error_count': 1,
        'std_error': 0.1,
        'histogram': [
          {'start': 0, 'end': 1, 'count': 4},
        ],
      });
      expect(stats.histogram!.single.count, 4);
      expect(NumericStatistics.fromJson(stats.toJson()), stats);
      final filter = EvaluationRunFilterInput.fromJson(const {
        'statuses': ['completed'],
        'updated_since': '2026-01-01T00:00:00Z',
      });
      expect(filter.copyWith(statuses: null).statuses, isNull);
      expect(
        DatasetQuery.fromJson(const {
          'split': {'key': 'eval'},
        }).split!.key,
        'eval',
      );
      final sparse = RunProgressSnapshot.fromJson(const {
        'active_records': [
          {'input_record_id': 'r'},
        ],
      });
      expect(sparse.completedGenerations, 0);
      expect(sparse.totalGenerations, isNull);
      expect(
        sparse.activeRecords!.single,
        const ActiveRecordProgress(inputRecordId: 'r'),
      );
      expect(sparse.activeRecords!.single.totalGenerations, 1);
      expect(ScoreOperator.fromJson('in'), ScoreOperator.isIn);
    },
  );
  test(
    'OTLP destinations do not disclose header values in diagnostics',
    () async {
      final api = client.observability.destinations;
      const dest = {
        'workspace_id': 'w',
        'id': 'd',
        'name': 'trace',
        'slug': 'trace',
        'selectors': [
          {'source_kind': 'span'},
        ],
        'sampling': null,
        'enabled': true,
        'insecure': false,
        'protocol': 'grpc',
        'endpoint': 'https://example.test',
        'header_names': ['x-secret'],
        'created_at': 'now',
        'updated_at': 'now',
      };
      result = {
        'destinations': {
          'count': 1,
          'results': [dest],
        },
        'scope': 'workspace',
      };
      final listed = await api.list(q: 'trace', pageSize: 1);
      check('GET', '/v1/observability/destinations');
      expect(calls.last.url.queryParameters, {'q': 'trace', 'page_size': '1'});
      result = dest;
      const create = CreateDestinationRequest(
        name: 'trace',
        slug: 'trace',
        selectors: [
          PipelineConfigSelector(sourceKind: PipelineSourceKind.span),
        ],
        protocol: 'grpc',
        endpoint: 'https://example.test',
        headers: {'x-secret': 'private'},
      );
      expect(create.toString(), isNot(contains('private')));
      expect(
        await api.create(request: create),
        listed.destinations.results!.single,
      );
      check('POST', '/v1/observability/destinations');
      expect(calls.last.followRedirects, isFalse);
      const settings = {
        'name': 'trace',
        'slug': 'trace',
        'selectors': [
          {'source_kind': 'span'},
        ],
        'protocol': 'grpc',
        'endpoint': 'https://example.test',
      };
      expect(jsonDecode(calls.last.body), {
        ...settings,
        'headers': {'x-secret': 'private'},
      });
      await api.get(destinationId: 'd');
      check('GET', '/v1/observability/destinations/d');
      const update = {...settings, 'enabled': true, 'insecure': false};
      for (final body in <Map<String, dynamic>>[
        update,
        {...update, 'headers': <String, String>{}},
        {...update, 'headers': null},
        {
          ...update,
          'headers': {'x-new': 'value'},
        },
      ]) {
        final value = UpdateDestinationRequest.fromJson(body);
        expect(value.copyWith(), value);
        await api.update(destinationId: 'd', request: value);
        check('PUT', '/v1/observability/destinations/d');
        expect(jsonDecode(calls.last.body), body);
      }
      expect(
        () => create.copyWith(selectors: []).toJson(),
        throwsArgumentError,
      );
      expect(
        () => create.copyWith(slug: 'Bad slug').toJson(),
        throwsArgumentError,
      );
      expect(
        () => create.copyWith(headers: {'auth': 'invalid\nvalue'}).toJson(),
        throwsArgumentError,
      );
      expect(
        () => UpdateDestinationRequest.fromJson(
          update,
        ).copyWith(selectors: []).toJson(),
        throwsArgumentError,
      );
      final keep = UpdateDestinationRequest.fromJson(update);
      expect(keep.copyWith(headers: null), isNot(keep));
      expect(keep.copyWith(clearHeaders: true).toJson(), {
        ...update,
        'headers': null,
      });
      result = null;
      await api.delete(destinationId: 'd');
      check('DELETE', '/v1/observability/destinations/d');
      status = 400;
      result = {'message': 'private'};
      await expectLater(
        api.create(request: create),
        throwsA(
          isA<ApiException>().having(
            (e) => e.toString(),
            'diagnostics',
            isNot(contains('private')),
          ),
        ),
      );
    },
  );
}
