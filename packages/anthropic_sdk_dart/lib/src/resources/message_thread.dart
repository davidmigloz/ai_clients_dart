import 'dart:async';

import '../errors/exceptions.dart';
import '../extensions/message_extensions.dart';
import '../models/beta/config/container.dart';
import '../models/messages/input_message.dart';
import '../models/messages/message.dart';
import '../models/messages/message_create_request.dart';
import '../models/messages/message_options.dart';
import '../models/messages/message_role.dart';
import '../models/messages/message_thread_param.dart';
import '../models/metadata/stop_reason.dart';
import '../models/streaming/message_stream_accumulator.dart';
import '../models/streaming/message_stream_event.dart';
import '../utils/message_snapshot.dart';
import 'base_resource.dart';
import 'message_request_validation.dart';
import 'messages_resource.dart';

const _threadsBeta = 'message-threads-2026-08-12';

/// Convenience methods for server-held Messages conversations.
extension MessageThreadResource on MessagesResource {
  /// Creates a local handle for a beta Messages thread.
  ///
  /// Only the first logical send or stream uses a fallback credit, even on
  /// failure. A buffered send may repeat the body after HTTP 429. Configure
  /// `RetryPolicy(maxRetries: 0)` to prevent automatic retries. Subsequent
  /// calls can cost the normal price. To retry redemption, use a new handle with a
  /// valid credit and the matching conversation.
  ///
  /// The first turn sends [request] with the full conversation. Later turns
  /// send only new messages and preserve the original request settings.
  /// Select `mcp-client-2026-11-21` at creation if a later input may contain
  /// MCP images. A continuation requiring a new beta throws [ValidationException].
  /// Use [MessageThread.fork] to send full history on a new thread instead.
  ///
  /// Set [replayOnThreadError] to replay history once when the server reports
  /// that a continuation cannot use its previous response ID. Replay can
  /// resend earlier messages to the API. By default, these errors reach the
  /// caller and no replay is attempted.
  MessageThread createThread(
    MessageCreateRequest request, {
    List<String> betas = const [],
    String? userProfileId,
    String? workspaceId,
    bool replayOnThreadError = false,
  }) {
    ensureNotClosed?.call();
    if (httpClient case final MessageThreadSupport support) {
      support.ensureMessageThreadsSupported();
    }
    if (request.thread != null || request.compaction != null) {
      throw ArgumentError(
        'createThread requires a request without thread or compaction',
      );
    }
    final configuredBetas = requestBuilder.buildHeaders()['anthropic-beta'];
    return MessageThread._(
      resource: this,
      request: request.resumption?.enabled == true
          ? snapshotRequest(request)
          : request,
      betas: {
        if (betas.isEmpty)
          ...?configuredBetas
              ?.split(',')
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty),
        ...betas,
        _threadsBeta,
      }.toList(growable: false),
      userProfileId: userProfileId,
      workspaceId: workspaceId,
      replayOnThreadError: replayOnThreadError,
    );
  }
}

/// Activate the runner's policy after the first eligible turn. A thread
/// starting with a trailing server tool may only become eligible later.
void enableRunnerResumption(MessageThread thread) {
  thread._ensureIdle();
  if (thread._request.resumption != null) return;
  thread
    .._request = snapshotRequest(
      thread._request.copyWith(resumption: const Resumption.enabled()),
    )
    .._history = thread._history.map(snapshotInput).toList();
}

/// Local state for a server-held Messages conversation (beta).
///
/// Use [MessageThreadResource.createThread] to construct this handle. Read
/// streams to completion before starting a new turn. A stream that ends early
/// invalidates [previousMessageId] and retains the received conversation so
/// the next turn can start a new thread.
final class MessageThread {
  MessageThread._({
    required this._resource,
    required MessageCreateRequest request,
    required this._betas,
    required this._userProfileId,
    required this._workspaceId,
    required this._replayOnThreadError,
    List<InputMessage> history = const [],
  }) : _request = request.copyWith(messages: const []),
       _history = List.of(history),
       _staged = List.of(request.messages),
       _container = request.container;

  final MessagesResource _resource;
  MessageCreateRequest _request;
  final List<String> _betas;
  bool _threadUsesImageBeta = false;
  final String? _userProfileId;
  final String? _workspaceId;
  final bool _replayOnThreadError;
  List<InputMessage> _history;
  final List<InputMessage> _staged;
  bool _originalInputs = true;
  int _pausedStart = 0;
  _ThreadTurn? _activeTurn;
  _ThreadTurn? _interruptedTurn;
  String? _previousMessageId;
  Message? _lastMessage;
  ContainerParam? _container;
  bool _hasCompletedTurn = false;
  String? _pendingToken;
  bool _disableOnEmpty = false;

  /// Same-model continuation token available for an empty send or stream.
  /// Never log this value. New user input starts a new turn.
  String? get nextToken => _staged.isEmpty ? _pendingToken : null;

  /// Completed response ID available for a continuation, if any.
  String? get previousMessageId => _previousMessageId;

  /// Most recent completed reply kept in the conversation.
  Message? get lastMessage {
    final last = _lastMessage;
    return last != null && _resumable ? snapshotMessage(last) : last;
  }

  bool get _resumable => _request.resumption?.enabled == true;

  Iterable<InputMessage> _detach(Iterable<InputMessage> source) =>
      _resumable ? source.map(snapshotInput) : source;

  /// Conversation history and messages staged for the next turn.
  List<InputMessage> get messages =>
      List.unmodifiable(_detach([..._history, ..._staged]));

  /// Request settings and the full local conversation.
  MessageCreateRequest get params {
    final request = _turnSettings.copyWith(
      messages: messages,
      container: _container,
    );
    return _resumable ? snapshotRequest(request) : request;
  }

  MessageCreateRequest get _turnSettings {
    if (!_hasCompletedTurn && _originalInputs) return _request;
    return _request.copyWith(
      resumption: _request.resumption?.token == null
          ? _request.resumption
          : const Resumption.enabled(),
    );
  }

  /// Adds messages to the next turn without making a request.
  void append(Iterable<InputMessage> messages) {
    _ensureIdle();
    final additions = _detach(messages).toList();
    if (additions.isNotEmpty) _originalInputs = false;
    _staged.addAll(additions);
  }

  /// Copies the conversation into a handle that starts a new server thread.
  MessageThread fork() {
    _ensureIdle();
    return MessageThread._(
        resource: _resource,
        request: _turnSettings.copyWith(
          messages: _staged,
          container: _container,
        ),
        betas: _betas,
        userProfileId: _userProfileId,
        workspaceId: _workspaceId,
        replayOnThreadError: _replayOnThreadError,
        history: _history,
      )
      .._pausedStart = _pausedStart
      .._pendingToken = nextToken
      .._disableOnEmpty = _disableOnEmpty && _staged.isEmpty;
  }

  /// Sends a turn and records the response.
  ///
  /// Call with no new messages to resume a paused response or retry the
  /// previous turn after an interrupted stream.
  Future<Message> send({
    List<InputMessage> messages = const [],
    Future<void>? abortTrigger,
  }) async {
    final turn = _beginTurn(messages);
    try {
      Message reply;
      try {
        reply = await _create(turn, _turnRequest(turn), abortTrigger);
      } on ApiException catch (error) {
        if (!_canReplay(turn, error)) rethrow;
        _previousMessageId = null;
        reply = await _create(
          turn,
          _turnRequest(turn, replay: true),
          abortTrigger,
        );
      }
      _recordReply(turn, reply);
      return reply;
    } finally {
      _finishTurn(turn);
    }
  }

  /// Streams a turn. The turn starts when the stream is listened to.
  Stream<MessageStreamEvent> stream({
    List<InputMessage> messages = const [],
    Future<void>? abortTrigger,
  }) {
    final staged = List<InputMessage>.unmodifiable(messages);
    final listenerAbort = Completer<void>();
    StreamSubscription<MessageStreamEvent>? subscription;
    var listenerCanceled = false;
    late final StreamController<MessageStreamEvent> controller;
    controller = StreamController(
      onListen: () {
        final trigger = abortTrigger == null
            ? listenerAbort.future
            : Future.any([listenerAbort.future, abortTrigger]);
        subscription = _stream(staged, trigger).listen(
          controller.add,
          onError: (Object error, StackTrace stackTrace) {
            if (!listenerCanceled) controller.addError(error, stackTrace);
          },
          onDone: () => unawaited(controller.close()),
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () async {
        listenerCanceled = true;
        if (!listenerAbort.isCompleted) listenerAbort.complete();
        try {
          await subscription?.cancel();
        } on AbortedException {
          // Canceling the listener deliberately aborts the underlying request.
        }
      },
    );
    return controller.stream;
  }

  Stream<MessageStreamEvent> _stream(
    List<InputMessage> messages,
    Future<void>? abortTrigger,
  ) async* {
    final turn = _beginTurn(messages);
    final accumulator = MessageStreamAccumulator();
    final completedBlocks = <int>{};
    var replayed = false;
    var completed = false;
    try {
      while (true) {
        try {
          final request = _turnRequest(turn, replay: replayed);
          final stream = _resource.createStream(
            request,
            betas: _turnBetas(turn, request),
            userProfileId: _userProfileId,
            workspaceId: _workspaceId,
            abortTrigger: abortTrigger,
          );
          await for (final event in stream) {
            accumulator.add(
              _resumable && event is! ErrorEvent
                  ? MessageStreamEvent.fromJson(snapshotJson(event.toJson()))
                  : event,
            );
            if (event case ContentBlockStopEvent(
              :final index,
            ) when event.incomplete != true) {
              completedBlocks.add(index);
            }
            if (event is MessageStopEvent && !completed) {
              completed = true;
              try {
                _recordReply(turn, accumulator.toFinalMessage());
              } catch (_) {
                _markInterrupted(turn);
                rethrow;
              } finally {
                _finishTurn(turn);
              }
            }
            yield event;
            if (event is ErrorEvent) break;
          }
          break;
        } on ApiException catch (error) {
          if (replayed || accumulator.id != null || !_canReplay(turn, error)) {
            rethrow;
          }
          _previousMessageId = null;
          replayed = true;
        }
      }
    } finally {
      try {
        if (!completed && accumulator.id != null) {
          _recordPartial(
            turn,
            accumulator.toMessage().copyWith(
              content: accumulator.replayablePartialContent(completedBlocks),
            ),
          );
        }
      } finally {
        _finishTurn(turn);
      }
    }
  }

  List<String> _turnBetas(_ThreadTurn turn, MessageCreateRequest request) {
    // Capture what was sent on create. Recomputing from history can mistake
    // newly staged inputs or server output for a selector on the first turn.
    final continuing = request.thread?.previousMessageId != null;
    final selected = _betas
        .expand((value) => value.split(','))
        .any((flag) => flag.trim() == mcpImageBeta);
    final inferred =
        !selected &&
        requiresMcpImageBeta(
          request.messages.map((message) => message.toJson()),
        );
    if (continuing && inferred && !_threadUsesImageBeta) {
      throw const ValidationException(
        message:
            'Select mcp-client-2026-11-21 at thread creation or start a new thread',
        fieldErrors: {
          'anthropic-beta': ['Cannot change MCP versions on a continuation'],
        },
      );
    }
    turn.usesImageBeta = continuing
        ? _threadUsesImageBeta
        : selected || inferred;
    return !selected && turn.usesImageBeta ? [..._betas, mcpImageBeta] : _betas;
  }

  Future<Message> _create(
    _ThreadTurn turn,
    MessageCreateRequest request,
    Future<void>? abort,
  ) => _resource.create(
    request,
    betas: _turnBetas(turn, request),
    userProfileId: _userProfileId,
    workspaceId: _workspaceId,
    abortTrigger: abort,
  );

  void _ensureIdle() {
    if (_activeTurn != null) {
      throw StateError('A Messages thread turn is already in progress');
    }
  }

  _ThreadTurn _beginTurn(List<InputMessage> messages) {
    _ensureIdle();
    final interrupted = _interruptedTurn;
    final turn = messages.isEmpty && _staged.isEmpty && interrupted != null
        ? _ThreadTurn(
            interrupted.history,
            interrupted.inputs,
            null,
            interrupted.token,
            interrupted.start,
            disable: interrupted.disable,
          )
        : _ThreadTurn(
            _history,
            [..._staged, ..._detach(messages)],
            _previousMessageId,
            messages.isEmpty
                ? nextToken ?? _turnSettings.resumption?.token
                : null,
            messages.isEmpty && nextToken != null
                ? _pausedStart
                : _history.length,
            disable: _disableOnEmpty && messages.isEmpty && _staged.isEmpty,
          );
    _activeTurn = turn;
    return turn;
  }

  void _finishTurn(_ThreadTurn turn) {
    if (identical(_activeTurn, turn)) _activeTurn = null;
  }

  MessageCreateRequest _turnRequest(_ThreadTurn turn, {bool replay = false}) {
    final previousId = turn.previousMessageId;
    final settings = _turnSettings.copyWith(
      resumption: switch (turn) {
        _ThreadTurn(disable: true) => const Resumption.disabled(),
        _ThreadTurn(:final token?) => Resumption.enabled(token: token),
        _ when _request.resumption?.enabled == true =>
          const Resumption.enabled(),
        _ => _request.resumption,
      },
    );
    // A timeout can consume a thread credit. Capture it only in this
    // request, before any async gap, so even a fork cannot inherit it.
    if (settings.fallbackCreditToken != null) {
      _request = _request.copyWith(fallbackCreditToken: null);
    }
    if (previousId != null && !replay) {
      return settings.copyWith(
        messages: turn.inputs,
        system: null,
        tools: null,
        thread: MessageThreadParam.continueFrom(previousId),
        container: _container,
      );
    }
    // Cache markers on earlier turns have expired. Keep the paused turn
    // unchanged because the token is bound to the request that produced it.
    final stripBefore = turn.token == null ? turn.history.length : turn.start;
    final history = [
      for (final message in turn.history.take(stripBefore))
        InputMessage.fromJson(_withoutCacheControl(message.toJson())),
      ...turn.history.skip(stripBefore),
      ...turn.inputs,
    ];
    return settings.copyWith(
      messages: turn.token == null
          ? history
          : _joinAssistant(history, omitEmpty: true),
      thread: const MessageThreadParam.create(),
      container: _container,
    );
  }

  bool _canReplay(_ThreadTurn turn, ApiException error) =>
      _replayOnThreadError &&
      turn.previousMessageId != null &&
      switch ((error.statusCode, error.errorCode)) {
        (404, 'thread_not_found') ||
        (
          400,
          'thread_already_continued' || 'thread_continue_in_flight',
        ) => true,
        _ => false,
      };

  void _recordReply(_ThreadTurn turn, Message reply) {
    _hasCompletedTurn = true;
    if (reply.stopReason == StopReason.refusal ||
        reply.stopReason == StopReason.schemaEnforcementFailed) {
      _dropRejectedTurn(turn);
      return;
    }
    final fellBack = reply.usage.iterations?.any(
      (iteration) => iteration.type == 'fallback_message',
    );
    final stored = _resumable ? snapshotMessage(reply) : reply;
    final input = _replayInput(turn, stored);
    _store(turn, input);
    _pausedStart = turn.start;
    _pendingToken = _request.resumption?.enabled == true
        ? reply.stopDetails?.resumption?.token
        : null;
    _disableOnEmpty =
        _request.resumption?.enabled == true &&
        reply.stopReason == StopReason.pauseTurn &&
        _pendingToken == null;
    _originalInputs = false;
    _staged.clear();
    _interruptedTurn = null;
    _lastMessage = stored;
    if (reply.container case final returned?) {
      _container = switch (_container) {
        ContainerParamId() when _request.resumption?.enabled == true =>
          ContainerParam.id(returned.id),
        null => ContainerParam.id(returned.id),
        ContainerParamConfig(:final params)
            when params.id == null || _request.resumption?.enabled == true =>
          ContainerParam.config(params.copyWith(id: returned.id)),
        _ => _container,
      };
    }
    _threadUsesImageBeta = turn.usesImageBeta;
    _previousMessageId = fellBack == true ? null : reply.id;
  }

  void _recordPartial(_ThreadTurn turn, Message reply) {
    if (reply.stopReason == StopReason.refusal ||
        reply.stopReason == StopReason.schemaEnforcementFailed) {
      _dropRejectedTurn(turn);
      return;
    }
    InputMessage? partial;
    if (reply.content.isNotEmpty) {
      try {
        partial = reply.toInputMessage();
      } catch (_) {
        // Keep the original stream error and discard the unreplayable reply.
      }
    }
    _store(turn, partial);
    _markInterrupted(turn);
  }

  void _store(_ThreadTurn turn, InputMessage? input) {
    final history = [...turn.history, ...turn.inputs, ?input];
    _history = turn.token == null ? history : _joinAssistant(history);
  }

  InputMessage _replayInput(_ThreadTurn turn, Message reply) {
    try {
      return reply.toInputMessage();
    } catch (_) {
      _markInterrupted(turn);
      rethrow;
    }
  }

  void _markInterrupted(_ThreadTurn turn) {
    _previousMessageId = null;
    _pendingToken = null;
    _disableOnEmpty = false;
    _interruptedTurn = turn;
    _originalInputs = false;
    _staged.clear();
  }

  void _dropRejectedTurn(_ThreadTurn turn) {
    _pendingToken = null;
    _disableOnEmpty = false;
    _history = turn.history;
    _interruptedTurn = null;
    _previousMessageId = null;
  }
}

// A token is bound to the complete blocks of one assistant turn.
List<InputMessage> _joinAssistant(
  List<InputMessage> history, {
  bool omitEmpty = false,
}) {
  var start = history.length;
  while (start > 0 && history[start - 1].role == MessageRole.assistant) {
    start--;
  }
  if (start == history.length) return history;
  final joined = InputMessage.assistantBlocks([
    for (final message in history.skip(start))
      if (message.content != const TextMessageContent('')) ...message.blocks,
  ]);
  return [
    ...history.take(start),
    if (!omitEmpty || joined.blocks.isNotEmpty) joined,
  ];
}

class _ThreadTurn {
  _ThreadTurn(
    this.history,
    this.inputs,
    this.previousMessageId,
    this.token,
    this.start, {
    required this.disable,
  });
  final String? token;
  final bool disable;
  bool usesImageBeta = false;
  final int start;

  final List<InputMessage> history;
  final List<InputMessage> inputs;
  final String? previousMessageId;
}

Map<String, dynamic> _withoutCacheControl(Map<String, dynamic> value) {
  final copy = {...value}..remove('cache_control');
  for (final key in const [
    'content',
    'source',
    'tool',
    'definition',
    'tool_references',
  ]) {
    switch (copy[key]) {
      case final Map<String, dynamic> nested:
        copy[key] = _withoutCacheControl(nested);
      case final List<Object?> items:
        copy[key] = [
          for (final item in items)
            if (item is Map<String, dynamic>)
              _withoutCacheControl(item)
            else
              item,
        ];
    }
  }
  return copy;
}
