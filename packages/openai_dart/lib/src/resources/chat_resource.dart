import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';
import '../models/chat/chat.dart';
import '../models/models/models.dart';
import '../models/streaming/streaming.dart';
import 'base_resource.dart';
import 'streaming_resource.dart';

/// Resource for chat-related operations.
///
/// Access this resource through [OpenAIClient.chat].
///
/// ## Example
///
/// ```dart
/// final response = await client.chat.completions.create(
///   ChatCompletionCreateRequest(
///     model: 'gpt-4o',
///     messages: [ChatMessage.user('Hello!')],
///   ),
/// );
/// print(response.text);
/// ```
class ChatResource extends ResourceBase {
  /// Creates a [ChatResource].
  ChatResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  ChatCompletionsResource? _completions;

  /// Access to chat completions operations.
  ChatCompletionsResource get completions =>
      _completions ??= ChatCompletionsResource(
        config: config,
        httpClient: httpClient,
        interceptorChain: interceptorChain,
        requestBuilder: requestBuilder,
        ensureNotClosed: ensureNotClosed,
        streamClientFactory: streamClientFactory,
      );
}

/// Resource for chat completions operations.
///
/// Provides methods to create chat completions, including streaming.
///
/// ## Example
///
/// ```dart
/// // Non-streaming
/// final response = await client.chat.completions.create(
///   ChatCompletionCreateRequest(
///     model: 'gpt-4o',
///     messages: [ChatMessage.user('Hello!')],
///   ),
/// );
///
/// // Streaming
/// final stream = client.chat.completions.createStream(
///   ChatCompletionCreateRequest(
///     model: 'gpt-4o',
///     messages: [ChatMessage.user('Tell me a story')],
///   ),
/// );
///
/// await for (final event in stream) {
///   print(event.choices.first.delta.content);
/// }
/// ```
class ChatCompletionsResource extends ResourceBase with StreamingResource {
  /// Creates a [ChatCompletionsResource].
  ChatCompletionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
    super.streamClientFactory,
  });

  static const _endpoint = '/chat/completions';

  /// Lists stored completions. Filters are combined and metadata uses bracket keys.
  Future<StoredChatPage<ChatCompletion>> list({
    String? model,
    Map<String, String>? metadata,
    String? after,
    int? limit,
    PageOrder? order,
    Future<void>? abortTrigger,
  }) async => StoredChatPage.fromJson(
    await _stored(
      'GET',
      query: {
        'model': ?model,
        if (metadata != null)
          for (final entry in metadata.entries)
            'metadata[${entry.key}]': entry.value,
        ..._page(after, limit, order),
      },
      abortTrigger: abortTrigger,
    ),
    _readStoredCompletion,
  );

  /// Retrieves a stored completion, including any returned metadata.
  Future<ChatCompletion> retrieve(
    String completionId, {
    Future<void>? abortTrigger,
  }) async => _readStoredCompletion(
    await _stored('GET', id: completionId, abortTrigger: abortTrigger),
  );

  /// Updates the stored metadata. Passing null sends an explicit JSON null.
  Future<ChatCompletion> update(
    String completionId, {
    required Map<String, String>? metadata,
    Future<void>? abortTrigger,
  }) async => _readStoredCompletion(
    await _stored(
      'POST',
      id: completionId,
      body: {'metadata': metadata},
      abortTrigger: abortTrigger,
    ),
  );

  /// Deletes a stored completion.
  Future<ChatCompletionDeleted> delete(
    String completionId, {
    Future<void>? abortTrigger,
  }) async => ChatCompletionDeleted.fromJson(
    await _stored('DELETE', id: completionId, abortTrigger: abortTrigger),
  );

  /// Lists the original messages with their storage IDs and separate media parts.
  Future<StoredChatPage<StoredChatMessage>> listMessages(
    String completionId, {
    String? after,
    int? limit,
    PageOrder? order,
    Future<void>? abortTrigger,
  }) async => StoredChatPage.fromJson(
    await _stored(
      'GET',
      id: completionId,
      messages: true,
      query: _page(after, limit, order),
      abortTrigger: abortTrigger,
    ),
    StoredChatMessage.fromJson,
  );

  static Map<String, String> _page(
    String? after,
    int? limit,
    PageOrder? order,
  ) => {
    'after': ?after,
    if (limit != null) 'limit': '$limit',
    if (order != null) 'order': order.name,
  };

  static ChatCompletion _readStoredCompletion(Map<String, dynamic> json) {
    if (json['object'] != 'chat.completion' ||
        json['id'] is! String ||
        json['created'] is! int ||
        json['model'] is! String ||
        json['choices'] is! List) {
      throw const FormatException('Invalid stored Chat completion');
    }
    return ChatCompletion.fromJson(json);
  }

  Future<Map<String, dynamic>> _stored(
    String method, {
    String? id,
    bool messages = false,
    Map<String, String>? query,
    Map<String, Object?>? body,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    if (id != null && (id.isEmpty || id == '.' || id == '..')) {
      throw ArgumentError('Invalid completion ID');
    }
    final path = id == null
        ? _endpoint
        : '$_endpoint/${Uri.encodeComponent(id)}';
    final url = requestBuilder.buildUrl(
      messages ? '$path/messages' : path,
      queryParams: query,
    );
    final request = http.Request(method, url)
      ..headers.addAll(requestBuilder.buildHeaders());
    if (body != null) request.body = jsonEncode(body);
    final result = await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
    );
    return jsonDecode(utf8.decode(result.bodyBytes)) as Map<String, dynamic>;
  }

  /// Creates a chat completion.
  ///
  /// Given a list of messages comprising a conversation, the model will
  /// return a response.
  ///
  /// ## Parameters
  ///
  /// - [request] - The chat completion request parameters.
  /// - [extraBody] - Additional top-level JSON fields for this call. If a key
  ///   is present in both maps, the extra value replaces the serialized request
  ///   value, including nested objects as a whole. The `stream` key is reserved
  ///   and causes an [ArgumentError]. Use [createStream] for streaming.
  /// - [abortTrigger] - Optional future that cancels the request when completed.
  ///
  /// ## Returns
  ///
  /// A [ChatCompletion] containing the model's response.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response = await client.chat.completions.create(
  ///   ChatCompletionCreateRequest(
  ///     model: 'gpt-4o',
  ///     messages: [
  ///       ChatMessage.system('You are a helpful assistant.'),
  ///       ChatMessage.user('What is the capital of France?'),
  ///     ],
  ///   ),
  /// );
  ///
  /// print(response.text); // Paris
  /// ```
  Future<ChatCompletion> create(
    ChatCompletionCreateRequest request, {
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_endpoint);
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(_buildCreateBody(request, extraBody, stream: false));
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      // Detect error responses returned with HTTP 200 by some third-party
      // proxies (e.g., custom AWS Bedrock Java/Spring proxies may return
      // {message: "...", code: -1} with status 200 instead of a proper
      // HTTP error code). See: genkit-dart#214
      if (!json.containsKey('choices') &&
          (json.containsKey('message') || json.containsKey('error'))) {
        throw ParseException(
          message:
              'Server returned an error response with HTTP 200: '
              '${extractErrorMessage(json)}',
          responseBody: response.body,
        );
      }
      return ChatCompletion.fromJson(json);
    } on ParseException {
      rethrow;
    } on FormatException catch (e) {
      throw ParseException(
        message: 'Failed to parse chat completion response: $e',
        responseBody: response.body,
        cause: e,
      );
    } on TypeError catch (e) {
      throw ParseException(
        message: 'Failed to parse chat completion response: $e',
        responseBody: response.body,
        cause: e,
      );
    }
  }

  /// Creates a streaming chat completion.
  ///
  /// Returns a stream of [ChatStreamEvent] objects as the model generates
  /// the response. This is useful for long responses where you want to
  /// display output incrementally.
  ///
  /// ## Parameters
  ///
  /// - [request] - The chat completion request parameters.
  /// - [extraBody] - Additional top-level JSON fields. See [create] for the
  ///   merge rules.
  /// - [abortTrigger] - Optional future that cancels the stream when completed.
  ///
  /// ## Returns
  ///
  /// A [Stream] of [ChatStreamEvent] objects.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final stream = client.chat.completions.createStream(
  ///   ChatCompletionCreateRequest(
  ///     model: 'gpt-4o',
  ///     messages: [ChatMessage.user('Tell me a story')],
  ///   ),
  /// );
  ///
  /// await for (final event in stream) {
  ///   final content = event.choices.firstOrNull?.delta.content;
  ///   if (content != null) {
  ///     stdout.write(content);
  ///   }
  /// }
  /// ```
  Stream<ChatStreamEvent> createStream(
    ChatCompletionCreateRequest request, {
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) {
    return streamSseEvents(
      endpoint: _endpoint,
      body: _buildCreateBody(request, extraBody, stream: true),
      abortTrigger: abortTrigger,
    ).map((json) {
      final sseEvent = json['_event'] as String?;
      final error = json['error'];
      if (sseEvent == 'error' || error != null) {
        throwInlineStreamError(json, sseEvent, error);
      }
      try {
        return ChatStreamEvent.fromJson(
          sseEvent == null ? json : (Map.of(json)..remove('_event')),
        );
      } on FormatException catch (e) {
        throw ParseException(
          message: 'Failed to parse chat stream event: $e',
          responseBody: json.toString(),
          cause: e,
        );
      } on TypeError catch (e) {
        throw ParseException(
          message: 'Failed to parse chat stream event: $e',
          responseBody: json.toString(),
          cause: e,
        );
      }
    });
  }

  /// Creates a streaming chat completion with accumulated events.
  ///
  /// Similar to [createStream], but wraps events in a [ChatStreamAccumulator]
  /// that provides access to the accumulated state, making it easier to
  /// reconstruct the full response.
  ///
  /// ## Parameters
  ///
  /// - [request] - The chat completion request parameters.
  /// - [extraBody] - Additional top-level JSON fields. See [create] for the
  ///   merge rules.
  /// - [abortTrigger] - Optional future that cancels the stream when completed.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final accumulator = ChatStreamAccumulator();
  /// final stream = client.chat.completions.createStream(
  ///   ChatCompletionCreateRequest(
  ///     model: 'gpt-4o',
  ///     messages: [ChatMessage.user('Hello!')],
  ///   ),
  /// );
  ///
  /// await for (final event in stream) {
  ///   accumulator.add(event);
  ///   print('Current text: ${accumulator.content}');
  /// }
  /// ```
  Stream<ChatStreamAccumulator> createStreamWithAccumulator(
    ChatCompletionCreateRequest request, {
    Map<String, Object?>? extraBody,
    Future<void>? abortTrigger,
  }) {
    final accumulator = ChatStreamAccumulator();
    return createStream(
      request,
      extraBody: extraBody,
      abortTrigger: abortTrigger,
    ).map((event) {
      accumulator.add(event);
      return accumulator;
    });
  }

  static Map<String, dynamic> _buildCreateBody(
    ChatCompletionCreateRequest request,
    Map<String, Object?>? extraBody, {
    required bool stream,
  }) {
    if (extraBody?.containsKey('stream') ?? false) {
      throw ArgumentError(
        'The "stream" key is reserved for the SDK.',
        'extraBody',
      );
    }
    return {...request.toJson(), ...?extraBody, if (stream) 'stream': true};
  }
}
