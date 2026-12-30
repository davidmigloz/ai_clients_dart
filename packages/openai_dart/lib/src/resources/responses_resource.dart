import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:web_socket/web_socket.dart';

import '../errors/exceptions.dart';
import '../models/common/copy_with_sentinel.dart';
import '../models/common/equality_helpers.dart';
import '../models/common/json_helpers.dart';
import '../models/responses/config/experimental_reasoning.dart'
    show validatePersistentReasoning;
import '../models/responses/content/input_content.dart'
    show validateResponsesMediaInput;
import '../models/responses/responses.dart';
import '../utils/file_segment.dart';
import '../utils/private_beta_headers.dart';
import '../utils/responses_privacy.dart';
import 'base_resource.dart';
import 'input_tokens_resource.dart';
import 'responses/responses_connection.dart';
import 'streaming_resource.dart';

export 'responses/responses_connection.dart';

/// The `OpenAI-Beta` header value for the multi-agent Responses beta.
const _multiAgentBetaFeature = 'responses_multi_agent=v1';

/// Resource for responses operations.
///
/// The Responses API is OpenAI's next-generation interface that unifies
/// chat completions, reasoning, and tool use into a single API with
/// support for multi-turn conversations, built-in tools, and background
/// processing.
///
/// ## Example
///
/// ```dart
/// // Basic text response
/// final response = await client.responses.create(
///   CreateResponseRequest(
///     model: 'gpt-4o',
///     input: ResponseInput.text('Hello, how are you?'),
///   ),
/// );
/// print(response.outputText);
///
/// // Streaming response
/// final stream = client.responses.createStream(
///   CreateResponseRequest(
///     model: 'gpt-4o',
///     input: ResponseInput.text('Tell me a story'),
///   ),
/// );
///
/// await for (final event in stream) {
///   if (event is OutputTextDeltaEvent) {
///     stdout.write(event.delta);
///   }
/// }
///
/// // With tools
/// final response = await client.responses.create(
///   CreateResponseRequest(
///     model: 'gpt-4o',
///     input: ResponseInput.text('What is the weather in Paris?'),
///     tools: [
///       ResponseTool.function(
///         name: 'get_weather',
///         description: 'Get the current weather',
///         parameters: {
///           'type': 'object',
///           'properties': {
///             'location': {'type': 'string'},
///           },
///           'required': ['location'],
///         },
///       ),
///     ],
///   ),
/// );
/// ```
class ResponsesResource extends ResourceBase with StreamingResource {
  /// Creates a [ResponsesResource].
  ResponsesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  static const _endpoint = '/responses';
  static const _compactEndpoint = '/responses/compact';

  ResponseInputItemsResource? _inputItems;
  InputTokensResource? _inputTokens;

  /// Opens a persistent, caller-owned Responses WebSocket connection.
  ///
  /// Native Dart/Flutter supports authentication and custom handshake headers.
  /// Browsers reject any custom headers; use a headerless authenticated backend
  /// proxy instead. Realtime WebRTC/ephemeral authentication does not apply.
  ///
  /// Header precedence is global defaults, auth provider, configured organization/
  /// project/version, then [additionalHeaders], ignoring key case. [beta] forces
  /// `OpenAI-Beta: responses_multi_agent=v1` last. No content or request-ID header
  /// is inserted, so an unauthenticated config can connect to a headerless proxy.
  ///
  /// [connectionTimeout] defaults to `config.connectTimeout`. The injected
  /// [connector] receives the resolved URL and headers. Timed-out or late-opened
  /// sockets after client closure are disposed. The initial handshake is not
  /// retried. Existing connections stay caller-owned when the client closes:
  /// always await `connection.close()` in a finally block.
  ///
  /// [maxBufferedEvents] bounds messages/errors received before the first
  /// listener attaches. Overflow fails the connection explicitly.
  ///
  /// [reconnect] enables opt-in socket recovery. Its preparation callback runs
  /// before every retry; authentication is rebuilt for each dial. Query/header
  /// decisions replace their previous override maps, omission retains them and
  /// an empty map clears them. Base URL queries and configured auth/defaults
  /// remain subject to the normal precedence, with the beta header forced last.
  /// The connection's `recovery` helper exposes lifecycle and final never-attempted
  /// messages. Reopening does not restore conversation/cache/accepted steering.
  /// Already-attempted frames never replay; only new unsent frames can queue.
  Future<ResponsesConnection> connect({
    bool beta = false,
    ResponsesWebSocketConnector? connector,
    Map<String, String>? additionalHeaders,
    Duration? connectionTimeout,
    int maxBufferedEvents = 1024,
    ResponsesReconnectOptions? reconnect,
  }) {
    ensureNotClosed?.call();
    if (config.vertexProvider != null) {
      throw UnsupportedError(
        'Vertex Responses supports HTTP/SSE, not WebSocket.',
      );
    }
    reconnect?.validate();
    final timeout = connectionTimeout ?? config.connectTimeout;
    if (timeout <= Duration.zero) {
      throw ArgumentError('connectionTimeout must be positive.');
    }
    if (maxBufferedEvents < 1) {
      throw ArgumentError('maxBufferedEvents must be positive.');
    }
    return _connect(
      beta: beta,
      connector: connector ?? connectResponsesWebSocket,
      additionalHeaders: additionalHeaders,
      timeout: timeout,
      maxBufferedEvents: maxBufferedEvents,
      reconnect: reconnect,
    );
  }

  Future<ResponsesConnection> _connect({
    required bool beta,
    required ResponsesWebSocketConnector connector,
    required Map<String, String>? additionalHeaders,
    required Duration timeout,
    required int maxBufferedEvents,
    required ResponsesReconnectOptions? reconnect,
  }) async {
    final initialHeaders = reconnect == null || additionalHeaders == null
        ? additionalHeaders
        : Map<String, String>.unmodifiable(additionalHeaders);
    final socket = await _openWebSocket(
      beta: beta,
      connector: connector,
      additionalHeaders: initialHeaders,
      timeout: timeout,
    );
    // Ownership transfers only once every connection wrapper is ready. A
    // custom socket can fail while exposing its protocol or event stream.
    var ownedSocket = socket;
    try {
      ensureNotClosed?.call();
      if (reconnect == null) {
        return ResponsesConnection(
          socket,
          beta: beta,
          maxBufferedEvents: maxBufferedEvents,
        );
      }

      var currentHeaders = initialHeaders;
      Map<String, String>? currentQuery;
      final recoveryOptions = reconnect.copyWith(
        onReconnecting: (context) {
          ensureNotClosed?.call();
          return reconnect.onReconnecting(context);
        },
      );
      final recoveringSocket = ResponsesRecoveringWebSocket(
        socket,
        options: recoveryOptions,
        reconnect: (decision) {
          ensureNotClosed?.call();
          if (decision.headers != null) currentHeaders = decision.headers;
          if (decision.queryParameters != null) {
            currentQuery = decision.queryParameters;
          }
          return _openWebSocket(
            beta: beta,
            connector: connector,
            additionalHeaders: currentHeaders,
            queryParameters: currentQuery,
            timeout: timeout,
          );
        },
      );
      ownedSocket = recoveringSocket;
      return ResponsesConnection(
        recoveringSocket,
        recovery: recoveringSocket.recovery,
        beta: beta,
        maxBufferedEvents: maxBufferedEvents,
      );
    } catch (_) {
      await _disposeLateSocket(ownedSocket.close);
      rethrow;
    }
  }

  Future<WebSocket> _openWebSocket({
    required bool beta,
    required ResponsesWebSocketConnector connector,
    required Map<String, String>? additionalHeaders,
    required Duration timeout,
    Map<String, String>? queryParameters,
  }) async {
    ensureNotClosed?.call();
    final Uri endpoint;
    try {
      endpoint = requestBuilder.buildUrl(
        _endpoint,
        queryParams: queryParameters,
      );
    } on FormatException {
      throw ArgumentError('baseUrl must be a valid absolute WebSocket URL.');
    }
    final scheme = switch (endpoint.scheme) {
      'http' || 'ws' => 'ws',
      'https' || 'wss' => 'wss',
      _ => throw ArgumentError('baseUrl must use http, https, ws or wss.'),
    };
    if (endpoint.host.isEmpty || endpoint.hasFragment) {
      throw ArgumentError('baseUrl must have a host and no fragment.');
    }
    final url = endpoint.replace(scheme: scheme);
    final headers = <String, String>{};
    void merge(Map<String, String> values) {
      for (final entry in values.entries) {
        headers[entry.key.toLowerCase()] = entry.value;
      }
    }

    merge(config.defaultHeaders);
    if (config.authProvider case final provider?) {
      merge(provider.getHeaders());
    }
    merge({
      'OpenAI-Organization': ?config.organization,
      'OpenAI-Project': ?config.project,
      'OpenAI-Version': ?config.apiVersion,
    });
    if (additionalHeaders != null) merge(additionalHeaders);
    if (beta) headers['openai-beta'] = _multiAgentBetaFeature;

    var abandoned = false;
    final WebSocket socket;
    try {
      final opening = connector(
        url,
        headers: Map<String, String>.unmodifiable(headers),
      );
      // Consume both outcomes independently of timeout so a late successful
      // handshake is closed and a late failure never becomes unhandled.
      unawaited(
        opening.then<void>((socket) {
          if (abandoned) unawaited(_disposeLateSocket(socket.close));
        }, onError: (Object _, StackTrace _) {}),
      );
      socket = await opening.timeout(
        timeout,
        onTimeout: () {
          abandoned = true;
          throw TimeoutException('Responses WebSocket handshake timed out.');
        },
      );
    } on TimeoutException {
      throw const ConnectionException(
        message: 'Responses WebSocket handshake timed out.',
      );
    } on ResponsesBrowserHeadersException {
      rethrow;
    } catch (_) {
      // Dial failures can include credentials in native exception text or URLs.
      throw const ConnectionException(
        message: 'Responses WebSocket handshake failed.',
      );
    }
    try {
      ensureNotClosed?.call();
    } catch (_) {
      await _disposeLateSocket(socket.close);
      rethrow;
    }
    return socket;
  }

  static Future<void> _disposeLateSocket(
    Future<void> Function([int? code, String? reason]) close,
  ) async {
    try {
      await close(1000);
    } catch (_) {
      // A socket that failed during a late handshake may already be closed.
    }
  }

  /// Access to response input items operations.
  ResponseInputItemsResource get inputItems =>
      _inputItems ??= ResponseInputItemsResource(
        config: config,
        httpClient: httpClient,
        interceptorChain: interceptorChain,
        requestBuilder: requestBuilder,
        ensureNotClosed: ensureNotClosed,
      );

  /// Access to input tokens counting operations.
  ///
  /// Allows you to calculate token usage before sending a request.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final tokenCount = await client.responses.inputTokens.count(
  ///   model: 'gpt-4o',
  ///   input: ResponseInput.text('Hello, how are you?'),
  /// );
  /// print('Input tokens: ${tokenCount.inputTokens}');
  /// ```
  InputTokensResource get inputTokens => _inputTokens ??= InputTokensResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  /// Creates a response.
  ///
  /// ## Parameters
  ///
  /// - [request] - The response creation request parameters.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when using
  ///   `multiAgent` on the request.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// A [Response] containing the model's output.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response = await client.responses.create(
  ///   CreateResponseRequest(
  ///     model: 'gpt-4o',
  ///     input: ResponseInput.text('Explain quantum computing in simple terms.'),
  ///   ),
  /// );
  /// print(response.outputText);
  /// ```
  ///
  /// [extraBody] overlays top-level request fields. The stream methods own the
  /// `stream` flag, which is reserved in [extraBody].
  Future<Response> create(
    CreateResponseRequest request, {
    bool beta = false,
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) async {
    return Response.fromJson(
      await _postResponse(
        () => _createBody(request, extraBody),
        beta: beta,
        abortTrigger: abortTrigger,
      ),
    );
  }

  /// Posts a JSON object and returns the decoded response without constructing
  /// a [Response]. Useful when a compatible provider has its own schema.
  ///
  /// Pass the entire request in [body], omitting the reserved `stream` key.
  /// Uses the same authentication, retry policy and timeout as [create].
  Future<Map<String, dynamic>> createRaw(
    Map<String, Object?> body, {
    bool beta = false,
    Future<void>? abortTrigger,
  }) => _postResponse(
    () => _rawBody(body),
    beta: beta,
    abortTrigger: abortTrigger,
  );

  Future<Map<String, dynamic>> _postResponse(
    Map<String, dynamic> Function() buildBody, {
    required bool beta,
    required Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final body = buildBody();
    _validateBackgroundWindow(body);
    final url = requestBuilder.buildUrl(
      _endpoint,
      queryParams: beta ? const {'beta': 'true'} : null,
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);
    final response = await interceptorChain.execute(
      httpRequest,
      redactDiagnostics: containsMcpTool(httpRequest.body),
      abortTrigger: abortTrigger,
    );
    return decodeResponsesBody(response, forceUtf8: true);
  }

  /// Compacts response conversation state.
  ///
  /// Use this to reduce context length for long-running conversations while
  /// preserving enough state for follow-up turns.
  ///
  /// ## Parameters
  ///
  /// - [request] - The compaction request parameters.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when compacting a
  ///   response created with `multiAgent`.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  Future<ResponseCompaction> compact(
    CompactResponseRequest request, {
    bool beta = false,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      _compactEndpoint,
      queryParams: beta ? const {'beta': 'true'} : null,
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final body = request.toJson();
    validateResponsesMediaInput(body['input'], allowToolAudio: true);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(body);
    final response = await interceptorChain.execute(
      httpRequest,
      redactDiagnostics: containsMcpTool(httpRequest.body),
      abortTrigger: abortTrigger,
    );
    return ResponseCompaction.fromJson(decodeResponsesBody(response));
  }

  /// Creates a streaming response.
  ///
  /// Returns a stream of [ResponseStreamEvent] objects as the model generates
  /// the response. This is useful for long responses where you want to
  /// display output incrementally.
  ///
  /// ## Parameters
  ///
  /// - [request] - The response creation request parameters.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when using
  ///   `multiAgent` on the request.
  /// - [abortTrigger] - Optional future that cancels the stream when completed.
  ///
  /// ## Returns
  ///
  /// A [Stream] of [ResponseStreamEvent] objects.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final stream = client.responses.createStream(
  ///   CreateResponseRequest(
  ///     model: 'gpt-4o',
  ///     input: ResponseInput.text('Write a poem about the ocean.'),
  ///   ),
  /// );
  ///
  /// await for (final event in stream) {
  ///   switch (event) {
  ///     case OutputTextDeltaEvent(:final delta):
  ///       stdout.write(delta);
  ///     case ResponseCompletedEvent(:final response):
  ///       print('\nDone! Used ${response.usage?.totalTokens} tokens');
  ///   }
  /// }
  /// ```
  ///
  /// [extraBody] overlays top-level request fields. The stream methods own the
  /// `stream` flag, which is reserved in [extraBody].
  Stream<ResponseStreamEvent> createStream(
    CreateResponseRequest request, {
    bool beta = false,
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) {
    return _streamResponse(
      _createBody(request, extraBody),
      beta: beta,
      abortTrigger: abortTrigger,
      strictJson: false,
    ).map(ResponseStreamEvent.fromJson);
  }

  /// Streams the original JSON objects from SSE data, including error events.
  ///
  /// Pass the full request in [body] without `stream`. The SDK sets it to true.
  /// HTTP errors throw [ApiException]. Invalid event JSON ends the stream with
  /// a [FormatException]. The request timeout covers startup and idle gaps
  /// between response bytes, including the wait for the first chunk.
  Stream<Map<String, dynamic>> createStreamRaw(
    Map<String, Object?> body, {
    bool beta = false,
    Future<void>? abortTrigger,
  }) => _streamResponse(
    _rawBody(body),
    beta: beta,
    abortTrigger: abortTrigger,
    strictJson: true,
  );

  Stream<Map<String, dynamic>> _streamResponse(
    Map<String, dynamic> requestBody, {
    required bool beta,
    required Future<void>? abortTrigger,
    required bool strictJson,
  }) {
    requestBody['stream'] = true;
    _validateBackgroundWindow(requestBody);

    return streamSseEvents(
      endpoint: _endpoint,
      body: requestBody,
      queryParams: beta ? const {'beta': 'true'} : null,
      additionalHeaders: beta ? {'OpenAI-Beta': _multiAgentBetaFeature} : null,
      abortTrigger: abortTrigger,
      includeEventType: false,
      strictJson: strictJson,
    );
  }

  Map<String, dynamic> _rawBody(Map<String, Object?> body) {
    if (body.containsKey('stream')) {
      throw ArgumentError('The stream key is reserved for the SDK.');
    }
    final snapshot = freezeFiniteJsonObject(body, 'Responses request');
    return _validateCreateBody({...snapshot});
  }

  Map<String, dynamic> _createBody(
    CreateResponseRequest request,
    Map<String, Object?>? extraBody,
  ) {
    if (extraBody?.containsKey('stream') ?? false) {
      throw ArgumentError('extraBody cannot contain the stream key.');
    }
    final body = {...request.toJson(), ...?extraBody};
    if (body['conversation'] != null && body['previous_response_id'] != null) {
      throw ArgumentError('Choose conversation or previous_response_id');
    }
    return _validateCreateBody(body);
  }

  Map<String, dynamic> _validateCreateBody(Map<String, dynamic> body) {
    validatePersistentReasoning(body['reasoning']);
    validateResponsesMediaInput(body['input'], allowToolAudio: true);
    return body;
  }

  void _validateBackgroundWindow(Map<String, dynamic> body) {
    if (body['background_options'] case {
      'completion_window': '2h' || '8h',
    } when body['stream'] == true || body['background'] != true) {
      throw ArgumentError(
        'Discounted background completion windows require background: true '
        'and a nonstreaming request.',
      );
    }
  }

  /// Creates a streaming response with accumulated events.
  ///
  /// Similar to [createStream], but wraps events in a [ResponseStreamAccumulator]
  /// that provides access to the accumulated state, making it easier to
  /// reconstruct the full response.
  ///
  /// ## Parameters
  ///
  /// - [request] - The response creation request parameters.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when using
  ///   `multiAgent` on the request.
  /// - [abortTrigger] - Optional future that cancels the stream when completed.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final stream = client.responses.createStreamWithAccumulator(
  ///   CreateResponseRequest(
  ///     model: 'gpt-4o',
  ///     input: ResponseInput.text('Hello!'),
  ///   ),
  /// );
  ///
  /// await for (final accumulator in stream) {
  ///   print('Current text: ${accumulator.text}');
  /// }
  /// ```
  ///
  /// [extraBody] overlays top-level request fields. The stream methods own the
  /// `stream` flag, which is reserved in [extraBody].
  Stream<ResponseStreamAccumulator> createStreamWithAccumulator(
    CreateResponseRequest request, {
    bool beta = false,
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) {
    final accumulator = ResponseStreamAccumulator();
    return createStream(
      request,
      beta: beta,
      extraBody: extraBody,
      abortTrigger: abortTrigger,
    ).map((event) {
      accumulator.add(event);
      return accumulator;
    });
  }

  /// Retrieves a response by ID.
  ///
  /// ## Parameters
  ///
  /// - [responseId] - The ID of the response to retrieve.
  /// - [include] - Additional data to include in the response.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when retrieving a
  ///   response created with `multiAgent`.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// The [Response] with the specified ID.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response = await client.responses.retrieve('resp_abc123');
  /// print(response.status);
  /// ```
  Future<Response> retrieve(
    String responseId, {
    List<Include>? include,
    bool beta = false,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrlWithQueryAll(
      '$_endpoint/${fileSegment(responseId)}',
      queryParameters: beta ? const {'beta': 'true'} : null,
      queryParametersAll: _buildIncludeParams(include),
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return Response.fromJson(decodeResponsesBody(response));
  }

  /// Reads a stored Responses event stream. Start the original response with
  /// streaming enabled. Use [startingAfter] to skip already processed sequence
  /// numbers, including after a disconnect. There is no automatic replay.
  ///
  /// Match the original multi-agent [beta] selection. Set [includeObfuscation]
  /// to false only if the bandwidth trade-off is appropriate for your network.
  Stream<ResponseStreamEvent> retrieveStream(
    String responseId, {
    int? startingAfter,
    bool? includeObfuscation,
    List<Include>? include,
    bool beta = false,
    Future<void>? abortTrigger,
  }) {
    final url = requestBuilder.buildUrlWithQueryAll(
      '$_endpoint/${fileSegment(responseId)}',
      queryParameters: {
        'stream': 'true',
        'starting_after': ?startingAfter?.toString(),
        'include_obfuscation': ?includeObfuscation?.toString(),
        if (beta) 'beta': 'true',
      },
      queryParametersAll: _buildIncludeParams(include),
    );
    return streamSseEventsForRequest(
      request: http.Request('GET', url),
      additionalHeaders: beta ? {'OpenAI-Beta': _multiAgentBetaFeature} : null,
      includeEventType: false,
      abortTrigger: abortTrigger,
    ).map(ResponseStreamEvent.fromJson);
  }

  /// Converts include values to repeated query parameters format.
  Map<String, List<String>>? _buildIncludeParams(List<Include>? include) {
    if (include == null || include.isEmpty) {
      return null;
    }
    return {'include[]': include.map((e) => e.toJson()).toList()};
  }

  /// Lists responses.
  ///
  /// **Note:** This endpoint requires a session key that can only be obtained
  /// from a browser context. It cannot be used with standard API keys in
  /// server-side or CLI applications. Attempting to use a standard API key
  /// will result in an [AuthenticationException].
  ///
  /// ## Parameters
  ///
  /// - [after] - A cursor for pagination (response ID to start after).
  /// - [limit] - Maximum number of responses to return (1-100, default 20).
  /// - [order] - Sort order: 'asc' or 'desc' (default 'desc').
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// A [ResponseList] containing the responses.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final responses = await client.responses.list(limit: 10);
  /// for (final response in responses.data) {
  ///   print('${response.id}: ${response.status}');
  /// }
  /// ```
  Future<ResponseList> list({
    String? after,
    int? limit,
    String? order,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final queryParameters = <String, String>{};
    if (after != null) queryParameters['after'] = after;
    if (limit != null) queryParameters['limit'] = limit.toString();
    if (order != null) queryParameters['order'] = order;

    final url = requestBuilder.buildUrl(
      _endpoint,
      queryParams: queryParameters.isNotEmpty ? queryParameters : null,
    );
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return ResponseList.fromJson(decodeResponsesBody(response));
  }

  /// Deletes a response.
  ///
  /// ## Parameters
  ///
  /// - [responseId] - The ID of the response to delete.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when deleting a
  ///   response created with `multiAgent`.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// A [DeleteResponseResult] confirming the deletion.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final result = await client.responses.delete('resp_abc123');
  /// print('Deleted: ${result.deleted}');
  /// ```
  Future<DeleteResponseResult> delete(
    String responseId, {
    bool beta = false,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(responseId)}',
      queryParams: beta ? const {'beta': 'true'} : null,
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return DeleteResponseResult.fromJson(decodeResponsesBody(response));
  }

  /// Cancels a background response.
  ///
  /// This can only be used on responses that were created with `background: true`
  /// and are still in progress.
  ///
  /// ## Parameters
  ///
  /// - [responseId] - The ID of the response to cancel.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when cancelling a
  ///   response created with `multiAgent`.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// The cancelled [Response].
  ///
  /// ## Example
  ///
  /// ```dart
  /// // Create a background response
  /// final response = await client.responses.create(
  ///   CreateResponseRequest(
  ///     model: 'gpt-4o',
  ///     input: ResponseInput.text('Write a very long essay...'),
  ///     background: true,
  ///   ),
  /// );
  ///
  /// // Cancel it
  /// final cancelled = await client.responses.cancel(response.id);
  /// print('Status: ${cancelled.status}'); // cancelled
  /// ```
  Future<Response> cancel(
    String responseId, {
    bool beta = false,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(responseId)}/cancel',
      queryParams: beta ? const {'beta': 'true'} : null,
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(<String, dynamic>{});
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return Response.fromJson(decodeResponsesBody(response));
  }
}

/// Resource for response input items operations.
///
/// Provides access to the input items of a stored response.
class ResponseInputItemsResource extends ResourceBase {
  /// Creates a [ResponseInputItemsResource].
  ResponseInputItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Lists input items for a response.
  ///
  /// ## Parameters
  ///
  /// - [responseId] - The ID of the response.
  /// - [after] - A cursor for pagination.
  /// - [before] - A cursor for pagination.
  /// - [limit] - Maximum number of items to return (1-100, default 20).
  /// - [order] - Sort order: 'asc' or 'desc' (default 'asc').
  /// - [include] - Additional item data, encoded as repeated `include[]` values.
  /// - [beta] - Opts into the multi-agent Responses beta
  ///   (`OpenAI-Beta: responses_multi_agent=v1`); required when listing input
  ///   items for a response created with `multiAgent`.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// An [InputItemList] containing the input items.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final items = await client.responses.inputItems.list('resp_abc123');
  /// for (final item in items.data) {
  ///   print(item);
  /// }
  /// ```
  Future<InputItemList> list(
    String responseId, {
    String? after,
    String? before,
    int? limit,
    String? order,
    List<Include>? include,
    bool beta = false,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final queryParameters = <String, String>{};
    if (after != null) queryParameters['after'] = after;
    if (before != null) queryParameters['before'] = before;
    if (limit != null) queryParameters['limit'] = limit.toString();
    if (order != null) queryParameters['order'] = order;
    if (beta) queryParameters['beta'] = 'true';

    final url = requestBuilder.buildUrlWithQueryAll(
      '/responses/${fileSegment(responseId)}/input_items',
      queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
      queryParametersAll: include == null || include.isEmpty
          ? null
          : {'include[]': include.map((e) => e.toJson()).toList()},
    );
    final headers = beta
        ? privateBetaHeaders(requestBuilder, _multiAgentBetaFeature)
        : requestBuilder.buildHeaders();
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return InputItemList.fromJson(decodeResponsesBody(response));
  }
}

/// A list of input items with pagination.
@immutable
class InputItemList {
  /// Provider extensions and explicit null cursor fields.
  final Map<String, dynamic> additionalProperties;

  /// The list of input items.
  final List<Item> data;

  /// The object type, always 'list'.
  final String object;

  /// Whether there are more items to fetch.
  final bool hasMore;

  /// The ID of the first item in the list.
  final String? firstId;

  /// The ID of the last item in the list.
  final String? lastId;

  /// Creates an [InputItemList].
  const InputItemList({
    this.additionalProperties = const {},
    required this.data,
    required this.object,
    required this.hasMore,
    this.firstId,
    this.lastId,
  });

  /// Creates an [InputItemList] from JSON.
  factory InputItemList.fromJson(Map<String, dynamic> json) {
    return InputItemList(
      additionalProperties: freezeJsonObject(
        Map.of(json)
          ..remove('data')
          ..remove('object')
          ..remove('has_more')
          ..removeWhere(
            (key, value) =>
                value != null && (key == 'first_id' || key == 'last_id'),
          ),
      ),
      data: responseRows(
        json['data'],
        'InputItemList.data',
        Item.fromResourceJson,
      ),
      object: responseObject(json, 'list', 'InputItemList'),
      hasMore: responseHasMore(json, 'InputItemList'),
      firstId: optionalJsonString(
        json,
        'first_id',
        'InputItemList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'InputItemList',
        nullable: true,
      ),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'data': data.map((e) => e.toJson()).toList(),
    'object': object,
    'has_more': hasMore,
    'first_id': ?firstId,
    'last_id': ?lastId,
  };

  /// Copies every field; explicit null clears an optional pagination ID.
  ///
  /// Lists retain the caller-owned collection behavior of the constructor.
  InputItemList copyWith({
    List<Item>? data,
    String? object,
    bool? hasMore,
    Object? firstId = unsetCopyWithValue,
    Object? lastId = unsetCopyWithValue,
  }) => InputItemList(
    additionalProperties: freezeJsonObject(
      Map.of(additionalProperties)..removeWhere(
        (key, _) =>
            key == 'first_id' && firstId != unsetCopyWithValue ||
            key == 'last_id' && lastId != unsetCopyWithValue,
      ),
    ),
    data: data ?? this.data,
    object: object ?? this.object,
    hasMore: hasMore ?? this.hasMore,
    firstId: firstId == unsetCopyWithValue ? this.firstId : firstId as String?,
    lastId: lastId == unsetCopyWithValue ? this.lastId : lastId as String?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InputItemList &&
          runtimeType == other.runtimeType &&
          listsEqual(data, other.data) &&
          object == other.object &&
          hasMore == other.hasMore &&
          firstId == other.firstId &&
          lastId == other.lastId;

  @override
  int get hashCode =>
      Object.hash(listHash(data), object, hasMore, firstId, lastId);

  @override
  String toString() =>
      'InputItemList(data: ${data.length} items, object: $object, hasMore: $hasMore, firstId: $firstId, lastId: $lastId)';
}
