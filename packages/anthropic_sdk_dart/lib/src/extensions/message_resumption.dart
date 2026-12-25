import 'dart:convert';

import '../models/beta/config/container.dart';
import '../models/messages/input_message.dart';
import '../models/messages/message.dart';
import '../models/messages/message_create_request.dart';
import '../models/messages/message_options.dart';
import '../models/messages/message_role.dart';
import '../models/metadata/usage.dart';
import '../models/streaming/message_stream_event.dart';
import '../resources/message_thread.dart';
import '../resources/messages_resource.dart';
import 'message_extensions.dart';
import 'stream_extensions.dart';

/// Bounded, per-turn automatic continuation in the Resumable Messages beta.
///
/// Each continuation is another billable request. Set [maxResumes] to zero
/// to request tokens without sending continuations.
final class AutoResume {
  /// Creates a policy with a nonnegative continuation limit.
  AutoResume({required this.maxResumes, this.resumeIf}) {
    if (maxResumes < 0) throw RangeError.value(maxResumes, 'maxResumes');
  }

  /// Upper bound across all stop reasons in one assistant turn.
  final int maxResumes;

  /// Optional additional check on the joined response and continuations
  /// already sent. Only called for usable tokens below the limit.
  final bool Function(Message message, int resumesTaken)? resumeIf;
}

/// Resumable beta calls on the Messages resource.
extension ResumableMessages on MessagesResource {
  /// Returns a single assistant turn, joining complete blocks in order.
  ///
  /// With [stream] or [onEvent], each HTTP response is consumed as SSE.
  /// [onEvent] sees raw events including each start, stop and replayed delta.
  /// Do not display replayed progress twice. An incomplete stream or failed
  /// request fails the call. Manual thread parameters and explicit opt-outs
  /// bypass automatic continuation.
  Future<Message> createResuming(
    MessageCreateRequest request, {
    required AutoResume policy,
    bool stream = false,
    void Function(MessageStreamEvent event)? onEvent,
    Future<void>? abortTrigger,
    List<String> betas = const [],
    String? userProfileId,
    String? workspaceId,
  }) {
    var params = snapshotRequest(enableResumption(request));
    final headers = List<String>.of(betas);
    return resumeTurn(
      policy,
      () {
        if (stream || onEvent != null) {
          return observeResponse(
            createStream(
              params,
              abortTrigger: abortTrigger,
              betas: headers,
              userProfileId: userProfileId,
              workspaceId: workspaceId,
            ),
            onEvent,
          );
        }
        return create(
          params,
          abortTrigger: abortTrigger,
          betas: headers,
          userProfileId: userProfileId,
          workspaceId: workspaceId,
        );
      },
      (reply, token) {
        if (params.thread != null || params.resumption?.enabled != true) {
          return false;
        }
        params = continuationRequest(params, reply, token);
        return true;
      },
      enabled: params.thread == null && params.resumption?.enabled == true,
    );
  }
}

/// Explicit continuation policy for a local Messages thread.
extension ResumableThread on MessageThread {
  /// Joins new output from a thread created with resumption enabled.
  /// Set [stream] or [onEvent] for raw SSE events from each request.
  Future<Message> sendResuming({
    required AutoResume policy,
    List<InputMessage> messages = const [],
    bool stream = false,
    void Function(MessageStreamEvent event)? onEvent,
    Future<void>? abortTrigger,
  }) {
    var inputs = messages;
    return resumeTurn(
      policy,
      () => stream || onEvent != null
          ? observeResponse(
              this.stream(messages: inputs, abortTrigger: abortTrigger),
              onEvent,
            )
          : send(messages: inputs, abortTrigger: abortTrigger),
      (reply, token) {
        if (nextToken != token || lastMessage?.id != reply.id) {
          throw StateError('Thread changed during automatic continuation');
        }
        inputs = const [];
        return true;
      },
      enabled: params.resumption?.enabled == true,
    );
  }
}

// Some blocks expose caller-owned maps. Never let a callback change what
// is about to be replayed, validated or executed.
Map<String, dynamic> _snapshot(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

/// Detach the observed response from executable or replayable blocks.
Message snapshotMessage(Message reply) =>
    Message.fromJson(_snapshot(reply.toJson()));

/// Capture request fields before the first asynchronous gap.
MessageCreateRequest snapshotRequest(MessageCreateRequest request) =>
    MessageCreateRequest.fromJson(_snapshot(request.toJson()));

/// Observe each raw response separately so replayed fragments still reach
/// the accumulator for their own response.
Future<Message> observeResponse(
  Stream<MessageStreamEvent> events,
  void Function(MessageStreamEvent)? onEvent,
) =>
    (onEvent == null
            ? events
            : events.map((event) {
                onEvent(
                  event is ErrorEvent
                      ? event
                      : MessageStreamEvent.fromJson(_snapshot(event.toJson())),
                );
                return event;
              }))
        .finalMessage();

/// Match the SDK default for an existing server tool turn.
MessageCreateRequest enableResumption(MessageCreateRequest request) {
  if (request.thread != null || request.resumption != null) return request;
  final type = request.messages.lastOrNull?.blocks.lastOrNull?.toJson()['type'];
  if (type is String &&
      (type.endsWith('_tool_use') || type.endsWith('_tool_result'))) {
    return request;
  }
  return request.copyWith(resumption: const Resumption.enabled());
}

/// Reuse the most recent container while preserving configured skills.
ContainerParam? resumeContainer(ContainerParam? current, Container? returned) {
  if (returned == null) return current;
  return switch (current) {
    ContainerParamConfig(:final params) => ContainerParam.config(
      params.copyWith(id: returned.id),
    ),
    _ => ContainerParam.id(returned.id),
  };
}

/// Append only finished blocks. Each continuation must end in at most one
/// assistant message for this turn.
List<InputMessage> appendReply(List<InputMessage> history, InputMessage reply) {
  var start = history.length;
  while (start > 0 && history[start - 1].role == MessageRole.assistant) {
    start--;
  }
  final blocks = [
    for (final message in history.skip(start))
      if (message.content != const TextMessageContent('')) ...message.blocks,
    ...reply.blocks,
  ];
  return [
    ...history.take(start),
    if (blocks.isNotEmpty) InputMessage.assistantBlocks(blocks),
  ];
}

/// Construct the next request without changing model, tool order or routing.
MessageCreateRequest continuationRequest(
  MessageCreateRequest request,
  Message reply,
  String token,
) => request.copyWith(
  messages: appendReply(request.messages, reply.toInputMessage()),
  resumption: Resumption.enabled(token: token),
  container: resumeContainer(request.container, reply.container),
);

/// Each send returns only this response's new output, never the joined turn.
Future<Message> resumeTurn(
  AutoResume policy,
  Future<Message> Function() send,
  bool Function(Message, String) prepare, {
  required bool enabled,
}) async {
  final usage = _TurnUsage();
  Message? prior;
  for (var taken = 0; ; taken++) {
    final reply = await send();
    if (!enabled) return reply;
    if (reply.role != MessageRole.assistant) {
      throw const FormatException('Expected an assistant message');
    }
    final total = usage.add(reply);
    final joined = prior == null
        ? reply
        : reply.copyWith(
            content: [...prior.content, ...reply.content],
            usage: total,
            container: reply.container ?? prior.container,
          );
    final token = reply.stopDetails?.resumption?.token;
    if (token == null ||
        token.isEmpty ||
        reply.stopReason?.value != reply.stopDetails?.type ||
        taken >= policy.maxResumes ||
        !(policy.resumeIf?.call(snapshotMessage(joined), taken) ?? true) ||
        !prepare(reply, token)) {
      return joined;
    }
    prior = joined;
  }
}

class _TurnUsage {
  final _byModel = <String, Map<String, dynamic>>{};
  final _iterations = <IterationUsage>[];

  Usage add(Message reply) {
    final counts = reply.usage.toJson()..remove('iterations');
    final iterations =
        reply.usage.iterations ?? [IterationUsage.fromJson(counts)];
    var model = reply.model;
    final reversed = <IterationUsage>[];
    for (final iteration in iterations.reversed) {
      if (iteration.type == 'message' || iteration.type == 'fallback_message') {
        model = iteration.model ?? model;
        reversed.add(iteration.copyWith(model: model));
      } else {
        reversed.add(iteration);
      }
    }
    _iterations.addAll(reversed.reversed);
    final total = _byModel.putIfAbsent(reply.model, () => {});
    _addCounts(total, counts);
    return Usage.fromJson(
      total,
    ).copyWith(iterations: List<IterationUsage>.unmodifiable(_iterations));
  }

  void _addCounts(Map<String, dynamic> total, Map<String, dynamic> next) {
    for (final MapEntry(:key, :value) in next.entries) {
      final current = total[key];
      if (current is Map<String, dynamic> && value is Map<String, dynamic>) {
        _addCounts(current, value);
      } else if (current is int && value is int) {
        total[key] = current + value;
      } else if (value != null) {
        total[key] = value;
      }
    }
  }
}
