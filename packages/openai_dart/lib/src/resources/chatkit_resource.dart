import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chatkit/chatkit.dart';
import '../utils/file_segment.dart';
import '../utils/private_beta_headers.dart';
import 'base_resource.dart';

T _decode<T>(http.Response response, T Function(Map<String, dynamic>) decode) {
  try {
    return decode(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  } on Object {
    throw const FormatException('Invalid ChatKit response');
  }
}

/// Resource for ChatKit operations.
///
/// ChatKit provides a UI toolkit for building chat interfaces powered
/// by OpenAI's workflows.
///
/// Access this resource through [OpenAIClient.chatkit].
///
/// ## Example
///
/// ```dart
/// // Create a session
/// final session = await client.chatkit.sessions.create(
///   CreateChatSessionRequest(
///     workflow: WorkflowParam(id: 'workflow-abc'),
///     user: 'user-123',
///   ),
/// );
///
/// // Use the client secret for client-side authentication
/// // Send the session secret only to the intended user.
///
/// // List threads for this user
/// final threads = await client.chatkit.threads.list(user: session.user);
///
/// // Get thread items
/// if(threads.data.isNotEmpty){
///   final items = await client.chatkit.threads.items.list(threads.data.first.id);
/// }
/// ```
class ChatkitResource extends ResourceBase {
  /// Creates a [ChatkitResource].
  ChatkitResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  ChatkitSessionsResource? _sessions;

  /// ChatKit sessions sub-resource.
  ChatkitSessionsResource get sessions => _sessions ??= ChatkitSessionsResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  ChatkitThreadsResource? _threads;

  /// ChatKit threads sub-resource.
  ChatkitThreadsResource get threads => _threads ??= ChatkitThreadsResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );
}

/// Resource for ChatKit session operations.
///
/// Sessions provide ephemeral access tokens for ChatKit workflows.
class ChatkitSessionsResource extends ResourceBase {
  /// Creates a [ChatkitSessionsResource].
  ChatkitSessionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _endpoint = '/chatkit/sessions';
  static const _betaFeature = 'chatkit_beta=v1';

  /// Creates a new ChatKit session.
  ///
  /// ## Parameters
  ///
  /// - [request] - The session creation request.
  ///
  /// ## Returns
  ///
  /// A [ChatSession] with the client secret for authentication.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final session = await client.chatkit.sessions.create(
  ///   CreateChatSessionRequest(
  ///     workflow: WorkflowParam(id: 'workflow-abc'),
  ///     user: 'user-123',
  ///     expiresAfter: 600, // 10 minutes
  ///     rateLimits: RateLimitsParam(maxRequestsPer1Minute: 20),
  ///   ),
  /// );
  ///
  /// print('Session ID: ${session.id}');
  /// print('Expires: ${session.expiresAtDateTime}');
  /// ```
  Future<ChatSession> create(
    CreateChatSessionRequest request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_endpoint);
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..bodyBytes = utf8.encode(jsonEncode(request.toJson()));
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, ChatSession.fromJson);
  }

  /// Cancels an active ChatKit session.
  ///
  /// ## Parameters
  ///
  /// - [sessionId] - The ID of the session to cancel.
  ///
  /// ## Returns
  ///
  /// The cancelled [ChatSession].
  ///
  /// ## Example
  ///
  /// ```dart
  /// final session = await client.chatkit.sessions.cancel('sess-abc123');
  /// print('Status: ${session.status}'); // cancelled
  /// ```
  Future<ChatSession> cancel(
    String sessionId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_endpoint/${fileSegment(sessionId)}/cancel',
    );
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('POST', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, ChatSession.fromJson);
  }
}

/// Resource for ChatKit thread operations.
///
/// Threads represent conversation histories within ChatKit.
class ChatkitThreadsResource extends ResourceBase {
  /// Creates a [ChatkitThreadsResource].
  ChatkitThreadsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _endpoint = '/chatkit/threads';
  static const _betaFeature = 'chatkit_beta=v1';

  ChatkitThreadItemsResource? _items;

  /// Thread items sub-resource.
  ChatkitThreadItemsResource get items => _items ??= ChatkitThreadItemsResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  /// Lists ChatKit threads.
  ///
  /// ## Parameters
  ///
  /// - [limit] - Maximum number of threads to return.
  /// - [order] - Sort order (asc or desc).
  /// - [after] - Cursor for pagination (get threads after this ID).
  /// - [before] - Cursor for pagination (get threads before this ID).
  /// - [user] - Only return threads belonging to this user.
  ///
  /// ## Returns
  ///
  /// A [ChatkitThreadList] containing the threads.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final threads = await client.chatkit.threads.list(limit: 10);
  ///
  /// for (final thread in threads.data) {
  ///   print('${thread.title ?? 'Untitled'}: ${thread.status.type}');
  /// }
  /// ```
  Future<ChatkitThreadList> list({
    int? limit,
    String? order,
    String? after,
    String? before,
    String? user,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (limit != null && (limit < 0 || limit > 100)) {
      throw RangeError.range(limit, 0, 100, 'limit');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw ArgumentError('Invalid order');
    }
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;
    if (user != null) {
      if (user.isEmpty || user.runes.length > 512) {
        throw const FormatException('Invalid ChatKit user filter');
      }
      queryParams['user'] = user;
    }

    final url = requestBuilder.buildUrl(
      _endpoint,
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, ChatkitThreadList.fromJson);
  }

  /// Retrieves a ChatKit thread.
  ///
  /// ## Parameters
  ///
  /// - [threadId] - The ID of the thread to retrieve.
  ///
  /// ## Returns
  ///
  /// A [ChatkitThread] with the thread details.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final thread = await client.chatkit.threads.retrieve('thread-abc123');
  /// print('Title: ${thread.title}');
  /// print('User: ${thread.user}');
  /// ```
  Future<ChatkitThread> retrieve(
    String threadId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('$_endpoint/${fileSegment(threadId)}');
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, ChatkitThread.fromJson);
  }

  /// Deletes a ChatKit thread.
  ///
  /// ## Parameters
  ///
  /// - [threadId] - The ID of the thread to delete.
  ///
  /// ## Returns
  ///
  /// A [DeleteChatkitThreadResponse] confirming the deletion.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final result = await client.chatkit.threads.delete('thread-abc123');
  /// print('Deleted: ${result.deleted}');
  /// ```
  Future<DeleteChatkitThreadResponse> delete(
    String threadId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl('$_endpoint/${fileSegment(threadId)}');
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, DeleteChatkitThreadResponse.fromJson);
  }
}

/// Resource for ChatKit thread item operations.
///
/// Thread items represent messages and other content within a thread.
class ChatkitThreadItemsResource extends ResourceBase {
  /// Creates a [ChatkitThreadItemsResource].
  ChatkitThreadItemsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _betaFeature = 'chatkit_beta=v1';

  /// Lists items in a ChatKit thread.
  ///
  /// ## Parameters
  ///
  /// - [threadId] - The ID of the thread.
  /// - [limit] - Maximum number of items to return.
  /// - [order] - Sort order (asc or desc).
  /// - [after] - Cursor for pagination (get items after this ID).
  /// - [before] - Cursor for pagination (get items before this ID).
  ///
  /// ## Returns
  ///
  /// A [ThreadItemList] containing the thread items.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final items = await client.chatkit.threads.items.list(
  ///   'thread-abc123',
  ///   limit: 50,
  /// );
  ///
  /// for (final item in items.data) {
  ///   print('${item.type}: ${item.id}');
  /// }
  /// ```
  Future<ThreadItemList> list(
    String threadId, {
    int? limit,
    String? order,
    String? after,
    String? before,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, String>{};
    if (limit != null && (limit < 0 || limit > 100)) {
      throw RangeError.range(limit, 0, 100, 'limit');
    }
    if (order != null && order != 'asc' && order != 'desc') {
      throw ArgumentError('Invalid order');
    }
    if (limit != null) queryParams['limit'] = limit.toString();
    if (order != null) queryParams['order'] = order;
    if (after != null) queryParams['after'] = after;
    if (before != null) queryParams['before'] = before;

    final url = requestBuilder.buildUrl(
      '/chatkit/threads/${fileSegment(threadId)}/items',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    final headers = privateBetaHeaders(requestBuilder, _betaFeature);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, ThreadItemList.fromJson);
  }
}
