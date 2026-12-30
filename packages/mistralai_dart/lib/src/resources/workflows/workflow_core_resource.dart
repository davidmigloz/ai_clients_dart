import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/workflows/workflow_archive_response.dart';
import '../../models/workflows/workflow_bulk_archive_request.dart';
import '../../models/workflows/workflow_bulk_archive_response.dart';
import '../../models/workflows/workflow_bulk_unarchive_request.dart';
import '../../models/workflows/workflow_bulk_unarchive_response.dart';
import '../../models/workflows/workflow_execution_request.dart';
import '../../models/workflows/workflow_execution_response.dart';
import '../../models/workflows/workflow_execution_sync_response.dart';
import '../../models/workflows/workflow_get_response.dart';
import '../../models/workflows/workflow_list_response.dart';
import '../../models/workflows/workflow_registration_list_response.dart';
import '../../models/workflows/workflow_tags_add_request.dart';
import '../../models/workflows/workflow_unarchive_response.dart';
import '../../models/workflows/workflow_update_request.dart';
import '../../models/workflows/workflow_update_response.dart';
import '../base_resource.dart';

/// Resource for core workflow operations.
///
/// Provides methods to list, get, update, archive/unarchive, and execute
/// workflows.
class WorkflowCoreResource extends ResourceBase {
  /// Gets the scheduler namespace associated with this workspace key.
  Future<String> getSchedulerNamespace() async {
    ensureNotClosed?.call();
    final uri = requestBuilder.buildUrl('/v1/workflows/workers/whoami');
    final response = await interceptorChain.execute(
      http.Request('GET', uri)..headers.addAll(requestBuilder.buildHeaders()),
    );
    final info = jsonDecode(response.body) as Map<String, dynamic>;
    return info['namespace'] as String;
  }

  /// Creates a [WorkflowCoreResource].
  WorkflowCoreResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Lists workflows.
  ///
  /// Use [archived] to filter by archive status, [search] for text search,
  /// and [cursor]/[limit] for pagination.
  Future<WorkflowRegistrationListResponse> list({
    bool? archived,
    String? search,
    String? workflowName,
    List<String>? excludeTags,
    int? limit,
    String? cursor,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, Object>{};
    if (archived != null) queryParams['archived'] = archived.toString();
    if (search != null) queryParams['workflow_search'] = search;
    if (workflowName != null) queryParams['workflow_name'] = workflowName;
    if (excludeTags != null) queryParams['exclude_tags'] = excludeTags;
    if (limit != null) queryParams['limit'] = limit.toString();
    if (cursor != null) queryParams['cursor'] = cursor;

    final url = requestBuilder.buildUrl(
      '/v1/workflows/registrations',
      queryParams: queryParams,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowRegistrationListResponse.fromJson(responseBody);
  }

  /// Lists workflows via `GET /v1/workflows`.
  ///
  /// Maps to the official Python SDK's `workflows.get_workflows`.
  ///
  /// - [status] filters by workflow execution status.
  /// - [includeShared] includes workflows shared with the caller.
  /// - [availableInChatAssistant] returns only workflows available in chat.
  /// - [deploymentName] filters by deployment name(s).
  /// - [deploymentStatus] filters by deployment activity (`active`/`inactive`).
  /// - [archived] filters by archived state.
  /// - [tags] filters to workflows tagged with all listed tags.
  /// - [excludeTags] omits workflows tagged with any listed tag.
  /// - [sortBy] is the field to sort by.
  /// - [order] is the sort order.
  /// - [cursor] is the pagination cursor.
  /// - [limit] is the maximum number of items to return.
  /// - [activeOnly] is deprecated; use [deploymentStatus] instead.
  /// - [search] is a fuzzy search query for workflow name, display name,
  ///   description, or ID.
  Future<WorkflowListResponse> listWorkflows({
    List<String>? status,
    bool? includeShared,
    bool? availableInChatAssistant,
    List<String>? deploymentName,
    String? deploymentStatus,
    bool? archived,
    List<String>? tags,
    List<String>? excludeTags,
    String? sortBy,
    String? order,
    String? cursor,
    int? limit,
    @Deprecated('Use deploymentStatus instead.') bool? activeOnly,
    String? search,
  }) async {
    ensureNotClosed?.call();
    // Array query params (status/deployment_name/tags) use form/explode
    // serialization — each value is sent as a repeated parameter. Passing the
    // List through to Uri.replace produces `status=a&status=b`, not a single
    // comma-joined value (which the API would reject as one invalid value).
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;
    if (includeShared != null) {
      queryParams['include_shared'] = includeShared.toString();
    }
    if (availableInChatAssistant != null) {
      queryParams['available_in_chat_assistant'] = availableInChatAssistant
          .toString();
    }
    if (deploymentName != null) {
      queryParams['deployment_name'] = deploymentName;
    }
    if (deploymentStatus != null) {
      queryParams['deployment_status'] = deploymentStatus;
    }
    if (archived != null) queryParams['archived'] = archived.toString();
    if (tags != null) queryParams['tags'] = tags;
    if (excludeTags != null) queryParams['exclude_tags'] = excludeTags;
    if (sortBy != null) queryParams['sort_by'] = sortBy;
    if (order != null) queryParams['order'] = order;
    if (cursor != null) queryParams['cursor'] = cursor;
    if (limit != null) queryParams['limit'] = limit.toString();
    if (activeOnly != null) queryParams['active_only'] = activeOnly.toString();
    if (search != null) queryParams['search'] = search;

    final url = requestBuilder.buildUrl(
      '/v1/workflows',
      queryParams: queryParams,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowListResponse.fromJson(responseBody);
  }

  /// Gets a workflow by identifier.
  Future<WorkflowGetResponse> get({required String workflowIdentifier}) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('/v1/workflows/$workflowIdentifier');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowGetResponse.fromJson(responseBody);
  }

  /// Updates a workflow.
  Future<WorkflowUpdateResponse> update({
    required String workflowIdentifier,
    required WorkflowUpdateRequest request,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('/v1/workflows/$workflowIdentifier');
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );
    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowUpdateResponse.fromJson(responseBody);
  }

  /// Adds tags to a workflow.
  Future<void> addTags({
    required String workflowIdentifier,
    required WorkflowTagsAddRequest request,
  }) async {
    ensureNotClosed?.call();
    final identifier = Uri.encodeComponent(workflowIdentifier);
    final url = requestBuilder.buildUrl('/v1/workflows/$identifier/tags');
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(
        requestBuilder.buildHeaders(
          additionalHeaders: {'Content-Type': 'application/json'},
        ),
      )
      ..body = jsonEncode(request.toJson());
    await interceptorChain.execute(httpRequest);
  }

  /// Archives a workflow.
  Future<WorkflowArchiveResponse> archive({
    required String workflowIdentifier,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/workflows/$workflowIdentifier/archive',
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('PUT', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowArchiveResponse.fromJson(responseBody);
  }

  /// Unarchives a workflow.
  Future<WorkflowUnarchiveResponse> unarchive({
    required String workflowIdentifier,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/workflows/$workflowIdentifier/unarchive',
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('PUT', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowUnarchiveResponse.fromJson(responseBody);
  }

  /// Bulk archives workflows.
  ///
  /// Maps to the official Python SDK's `workflows.bulk_archive_workflows`
  /// (`PUT /v1/workflows/archive`).
  Future<WorkflowBulkArchiveResponse> bulkArchive({
    required WorkflowBulkArchiveRequest request,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('/v1/workflows/archive');
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );
    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowBulkArchiveResponse.fromJson(responseBody);
  }

  /// Bulk unarchives workflows.
  ///
  /// Maps to the official Python SDK's `workflows.bulk_unarchive_workflows`
  /// (`PUT /v1/workflows/unarchive`).
  Future<WorkflowBulkUnarchiveResponse> bulkUnarchive({
    required WorkflowBulkUnarchiveRequest request,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('/v1/workflows/unarchive');
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );
    final httpRequest = http.Request('PUT', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    final responseBody = jsonDecode(response.body) as Map<String, dynamic>;
    return WorkflowBulkUnarchiveResponse.fromJson(responseBody);
  }

  /// Executes a workflow.
  ///
  /// If [WorkflowExecutionRequest.waitForResult] is true, returns a
  /// [WorkflowExecutionSyncResponse] with the result. Otherwise returns a
  /// [WorkflowExecutionResponse] with status information.
  Future<Map<String, dynamic>> execute({
    required String workflowIdentifier,
    required WorkflowExecutionRequest request,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/workflows/$workflowIdentifier/execute',
    );
    final headers = requestBuilder.buildHeaders(
      additionalHeaders: {'Content-Type': 'application/json'},
    );
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());
    final response = await interceptorChain.execute(httpRequest);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Executes a workflow and returns a typed response.
  ///
  /// When [WorkflowExecutionRequest.waitForResult] is false (default),
  /// returns a [WorkflowExecutionResponse].
  Future<WorkflowExecutionResponse> executeAsync({
    required String workflowIdentifier,
    required WorkflowExecutionRequest request,
  }) async {
    final json = await execute(
      workflowIdentifier: workflowIdentifier,
      request: request.copyWith(waitForResult: false),
    );
    return WorkflowExecutionResponse.fromJson(json);
  }

  /// Executes a workflow and waits for the result.
  ///
  /// Returns a [WorkflowExecutionSyncResponse] with the execution result.
  Future<WorkflowExecutionSyncResponse> executeSync({
    required String workflowIdentifier,
    required WorkflowExecutionRequest request,
  }) async {
    final json = await execute(
      workflowIdentifier: workflowIdentifier,
      request: request.copyWith(waitForResult: true),
    );
    return WorkflowExecutionSyncResponse.fromJson(json);
  }
}
