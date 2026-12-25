import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/workflows/workflow_execution_list_response.dart';
import '../../models/workflows/workflow_execution_response.dart';
import '../../models/workflows/workflow_history_event.dart';
import '../../utils/streaming_parser.dart';
import '../base_resource.dart';
import '../streaming_resource.dart';

/// Resource for workflow run operations.
///
/// Provides methods to list, get, and view history of workflow runs.
class RunsResource extends ResourceBase with StreamingResource {
  /// Streams individual Temporal events until the server announces completion.
  ///
  /// Resume after the last [WorkflowHistoryEvent.eventId] for this run with
  /// [lastEventId]. The optional [lastEventIdHeader] takes precedence. An
  /// inline error terminates the stream with a stream exception.
  Stream<WorkflowHistoryEvent> streamHistory({
    required String runId,
    bool? decodePayloads,
    String? lastEventId,
    String? lastEventIdHeader,
    Future<void>? abortTrigger,
  }) => streamRequest(
    () {
      final uri = requestBuilder.buildUrl(
        '/v1/workflows/runs/${Uri.encodeComponent(runId)}/history/stream',
        queryParams: {
          'decode_payloads': ?decodePayloads?.toString(),
          'last_event_id': ?lastEventId,
        },
      );
      return http.Request('GET', uri)
        ..headers.addAll(
          requestBuilder.buildHeaders(
            additionalHeaders: {
              'Accept': 'text/event-stream',
              'Last-Event-ID': ?lastEventIdHeader,
            },
          ),
        );
    },
    (json) {
      final data = Map<String, dynamic>.of(json)
        ..remove('_event')
        ..remove('_event_id');
      return WorkflowHistoryEvent(
        eventId: json['_event_id'] as String?,
        data: data,
      );
    },
    parseEvents: (bytes) => parseSSE(
      bytes,
      includeEventId: true,
    ).takeWhile((json) => json['_event'] != 'done'),
    abortTrigger: abortTrigger,
  );

  /// Creates a [RunsResource].
  RunsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Lists workflow runs.
  ///
  /// Supports filtering by workflow identifier, search query, status,
  /// deployment, time ranges, user, sorting, and pagination.
  ///
  /// - [status] or [statuses] filters by one or more run statuses.
  /// - [deploymentName] filters by deployment name.
  /// - [sortBy] is the field to sort by (`start_time` or `end_time`).
  /// - [order] is the sort order.
  /// - [startTimeAfter]/[startTimeBefore] bound the start time (ISO 8601).
  /// - [endTimeAfter]/[endTimeBefore] bound the end time (ISO 8601).
  /// - [userId] filters by user ID (`current` for the authenticated user).
  /// - [rootExecutionId] filters by root execution ID, returning the whole
  ///   execution tree (the root and all its descendant sub-workflows).
  /// - [includeInternal] includes runs of internal/technical workflows (e.g.
  ///   `parallel-execution`); defaults to `true` server-side.
  /// - [searchKey] filters by key presence (`key`), similar value (`key:value`),
  ///   null value (`key==`), or exact value (`key==:value`). Conditions are
  ///   combined with AND, up to three conditions.
  /// - [workflowTags] filters to runs of workflows tagged with all listed
  ///   tags (AND); max 20.
  /// - [excludeWorkflowTags] omits runs matching any listed tag.
  Future<WorkflowExecutionListResponse> list({
    String? workflowIdentifier,
    String? search,
    String? status,
    List<String>? statuses,
    String? deploymentName,
    String? sortBy,
    String? order,
    String? startTimeAfter,
    String? startTimeBefore,
    String? endTimeAfter,
    String? endTimeBefore,
    String? userId,
    int? pageSize,
    String? nextPageToken,
    String? rootExecutionId,
    bool? includeInternal,
    List<String>? searchKey,
    List<String>? workflowTags,
    List<String>? excludeWorkflowTags,
  }) async {
    ensureNotClosed?.call();
    if (status != null && statuses != null) {
      throw ArgumentError('Use status or statuses, not both');
    }
    // Array query params (search_key/workflow_tags) use form/explode
    // serialization — each value is sent as a repeated parameter, not
    // comma-joined.
    final queryParams = <String, dynamic>{};
    if (workflowIdentifier != null) {
      queryParams['workflow_identifier'] = workflowIdentifier;
    }
    if (search != null) queryParams['search'] = search;
    if (status != null) queryParams['status'] = status;
    if (statuses != null) queryParams['status'] = statuses;
    if (deploymentName != null) queryParams['deployment_name'] = deploymentName;
    if (sortBy != null) queryParams['sort_by'] = sortBy;
    if (order != null) queryParams['order'] = order;
    if (startTimeAfter != null) {
      queryParams['start_time_after'] = startTimeAfter;
    }
    if (startTimeBefore != null) {
      queryParams['start_time_before'] = startTimeBefore;
    }
    if (endTimeAfter != null) queryParams['end_time_after'] = endTimeAfter;
    if (endTimeBefore != null) queryParams['end_time_before'] = endTimeBefore;
    if (userId != null) queryParams['user_id'] = userId;
    if (pageSize != null) queryParams['page_size'] = pageSize.toString();
    if (nextPageToken != null) queryParams['next_page_token'] = nextPageToken;
    if (rootExecutionId != null) {
      queryParams['root_execution_id'] = rootExecutionId;
    }
    if (includeInternal != null) {
      queryParams['include_internal'] = includeInternal.toString();
    }
    if (searchKey != null) queryParams['search_key'] = searchKey;
    if (workflowTags != null) queryParams['workflow_tags'] = workflowTags;
    if (excludeWorkflowTags != null) {
      queryParams['exclude_workflow_tags'] = excludeWorkflowTags;
    }

    final url = requestBuilder.buildUrl(
      '/v1/workflows/runs',
      queryParams: queryParams,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowExecutionListResponse.fromJson(responseBody);
  }

  /// Gets a run by ID.
  Future<WorkflowExecutionResponse> get({required String runId}) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('/v1/workflows/runs/$runId');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowExecutionResponse.fromJson(responseBody);
  }

  /// Gets the history of a run.
  ///
  /// Returns raw JSON as the response schema is unspecified.
  Future<Map<String, dynamic>> history({
    required String runId,
    bool? decodePayloads,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (decodePayloads != null) {
      queryParams['decode_payloads'] = decodePayloads.toString();
    }
    final url = requestBuilder.buildUrl(
      '/v1/workflows/runs/$runId/history',
      queryParams: queryParams,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
