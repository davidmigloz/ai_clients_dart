import 'dart:convert';

import 'package:http/http.dart' as http;

import '../client/config.dart';
import '../models/interactions/agent_config.dart';
import '../models/interactions/agents/agent.dart';
import '../models/interactions/agents/agent_template.dart';
import '../models/interactions/agents/list_agent_templates_response.dart';
import '../models/interactions/agents/list_agents_response.dart';
import '../models/interactions/tools/tools.dart';
import 'base_resource.dart';

/// Resource for the Agents API.
///
/// Provides CRUD operations on reusable [Agent] definitions that can be
/// referenced when creating interactions.
///
/// **Note:** the Agents API is part of the experimental Interactions API.
class AgentsResource extends ResourceBase {
  /// Creates an [AgentsResource].
  AgentsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// The Interactions API schema revision this client targets.
  ///
  /// Dart opts into this beta schema on agent requests for compatibility.
  ///
  /// See https://ai.google.dev/gemini-api/docs/interactions-breaking-changes-may-2026
  static const _apiRevision = '2026-05-20';

  /// Builds headers for an Agents API request, always opting into the
  /// [_apiRevision] schema via the `Api-Revision` header.
  Map<String, String> _buildHeaders([Map<String, String>? additionalHeaders]) {
    return requestBuilder.buildHeaders(
      // Spread additionalHeaders first so the Api-Revision opt-in always wins.
      additionalHeaders: {...?additionalHeaders, 'Api-Revision': _apiRevision},
    );
  }

  /// Versioned definitions for reusable Developer API agents (v1beta).
  late final AgentTemplatesResource templates = AgentTemplatesResource._(this);

  void _ensureDeveloperBeta() {
    if (config.apiMode != ApiMode.googleAI ||
        config.apiVersion != ApiVersion.v1beta) {
      throw UnsupportedError(
        'Agent templates and updates require the Developer API v1beta.',
      );
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    _ensureDeveloperBeta();
    final url = requestBuilder.buildUrl(
      '/{version}/agents$path',
      queryParams: query,
    );
    final request = http.Request(method, url)
      ..headers.addAll(
        _buildHeaders(
          body == null ? null : const {'Content-Type': 'application/json'},
        ),
      );
    if (body != null) request.body = jsonEncode(body);
    final response = await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
    );
    if (method == 'DELETE') return {};
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  /// Updates an agent. The ID is carried in the path. Provisioning is create-only.
  Future<Agent> update(
    String id, {
    required Agent agent,
    String? updateMask,
    Future<void>? abortTrigger,
  }) async {
    _checkId(id, agent.id);
    _checkVariants(agent.agentConfig, agent.tools);
    if (agent.environment != null) {
      throw ArgumentError('environment is create-only.');
    }
    final body = agent.toJson()
      ..remove('id')
      ..remove('environment_id');
    return Agent.fromJson(
      await _send(
        'PATCH',
        '/${encodeResourceId(id)}',
        query: {'update_mask': ?updateMask},
        body: body,
        abortTrigger: abortTrigger,
      ),
    );
  }

  /// Creates a new [Agent].
  ///
  /// Returns the created agent with its server-assigned [Agent.id] populated.
  /// Use [parent] to specify a scope like `projects/my-project/locations/global`.
  Future<Agent> create({required Agent agent, String? parent}) async {
    if (agent.environment != null || agent.template != null) {
      _ensureDeveloperBeta();
    }
    _checkVariants(agent.agentConfig, agent.tools);
    if (agent.environment != null && agent.baseEnvironment != null) {
      throw ArgumentError('Choose environment or baseEnvironment.');
    }
    final url = requestBuilder.buildUrl(
      '/{version}/agents',
      queryParams: {'parent': ?parent},
    );

    final headers = _buildHeaders(const {'Content-Type': 'application/json'});

    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(agent.toJson()..remove('environment_id'));

    final response = await interceptorChain.execute(httpRequest);

    final responseBody =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return Agent.fromJson(responseBody);
  }

  /// Lists agents, optionally filtering by [template] ID or version.
  ///
  /// [parent] optionally scopes the listing. [pageSize] caps the maximum number
  /// of agents per page and [pageToken] is used for pagination.
  Future<ListAgentsResponse> list({
    String? parent,
    String? template,
    int? pageSize,
    String? pageToken,
  }) async {
    if (template != null) _ensureDeveloperBeta();
    final queryParams = <String, String>{
      'parent': ?parent,
      'template': ?template,
      if (pageSize != null) 'page_size': pageSize.toString(),
      'page_token': ?pageToken,
    };

    final url = requestBuilder.buildUrl(
      '/{version}/agents',
      queryParams: queryParams,
    );

    final headers = _buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);

    final responseBody =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ListAgentsResponse.fromJson(responseBody);
  }

  /// Gets a specific agent by [id].
  Future<Agent> get(String id) async {
    final url = requestBuilder.buildUrl(
      '/{version}/agents/${encodeResourceId(id)}',
    );

    final headers = _buildHeaders();

    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(httpRequest);

    final responseBody =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return Agent.fromJson(responseBody);
  }

  /// Deletes an agent by [id].
  Future<void> delete(String id) async {
    final url = requestBuilder.buildUrl(
      '/{version}/agents/${encodeResourceId(id)}',
    );

    final headers = _buildHeaders();

    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);

    await interceptorChain.execute(httpRequest);
  }
}

void _checkVariants(AgentConfig? config, List<InteractionTool>? tools) {
  if (config is DynamicAgentConfig && config.type != 'dynamic' ||
      tools?.any((tool) => tool is UnknownInteractionTool) == true) {
    throw UnsupportedError(
      'Unknown agent configurations and tools are read-only.',
    );
  }
}

void _checkId(String id, String? bodyId) {
  if (bodyId != null && id != bodyId) {
    throw ArgumentError('Path and body IDs must match.');
  }
}

/// Operations on reusable Developer API agent templates in v1beta.
///
/// Use the templates accessor on the agents resource.
class AgentTemplatesResource {
  AgentTemplatesResource._(this._agents);
  final AgentsResource _agents;

  /// Creates a template from a definition or an existing agent.
  Future<AgentTemplate> create({
    required AgentTemplate template,
    Future<void>? abortTrigger,
  }) async {
    _checkVariants(template.agentConfig, template.tools);
    return AgentTemplate.fromJson(
      await _agents._send(
        'POST',
        '/templates',
        body: template.toJson()..remove('create_time'),
        abortTrigger: abortTrigger,
      ),
    );
  }

  /// Lists the latest version of each template. Pass the next page token to continue.
  Future<ListAgentTemplatesResponse> list({
    int? pageSize,
    String? pageToken,
    Future<void>? abortTrigger,
  }) async => ListAgentTemplatesResponse.fromJson(
    await _agents._send(
      'GET',
      '/templates',
      query: {'page_size': ?pageSize?.toString(), 'page_token': ?pageToken},
      abortTrigger: abortTrigger,
    ),
  );

  /// Retrieves a template by ID, optionally including a version suffix.
  Future<AgentTemplate> get(String id, {Future<void>? abortTrigger}) async =>
      AgentTemplate.fromJson(
        await _agents._send(
          'GET',
          '/templates/${_agents.encodeResourceId(id)}',
          abortTrigger: abortTrigger,
        ),
      );

  /// Updates a template and returns the resulting version.
  Future<AgentTemplate> update(
    String id, {
    required AgentTemplate template,
    String? updateMask,
    Future<void>? abortTrigger,
  }) async {
    _checkId(id, template.id);
    _checkVariants(template.agentConfig, template.tools);
    if (template.fromAgent != null) {
      throw ArgumentError('fromAgent is create-only.');
    }
    final body = template.toJson()
      ..remove('id')
      ..remove('create_time');
    return AgentTemplate.fromJson(
      await _agents._send(
        'PATCH',
        '/templates/${_agents.encodeResourceId(id)}',
        query: {'update_mask': ?updateMask},
        body: body,
        abortTrigger: abortTrigger,
      ),
    );
  }

  /// Deletes a template.
  Future<void> delete(String id, {Future<void>? abortTrigger}) async {
    await _agents._send(
      'DELETE',
      '/templates/${_agents.encodeResourceId(id)}',
      abortTrigger: abortTrigger,
    );
  }
}
