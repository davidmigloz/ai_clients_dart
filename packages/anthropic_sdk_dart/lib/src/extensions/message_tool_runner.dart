import 'dart:async';

import '../errors/exceptions.dart';
import '../models/beta/config/container.dart';
import '../models/common/equality_helpers.dart';
import '../models/content/content_block.dart';
import '../models/content/input_content_block.dart';
import '../models/messages/compaction_config.dart';
import '../models/messages/fallback_config.dart';
import '../models/messages/input_message.dart';
import '../models/messages/message.dart';
import '../models/messages/message_create_request.dart';
import '../models/messages/message_options.dart';
import '../models/messages/message_role.dart';
import '../models/metadata/stop_reason.dart';
import '../models/streaming/message_stream_event.dart';
import '../models/tools/built_in_tools.dart';
import '../models/tools/tool.dart';
import '../models/tools/tool_change_reference.dart';
import '../models/tools/tool_choice.dart';
import '../models/tools/tool_definition.dart';
import '../models/tools/toolset_action.dart';
import '../resources/message_thread.dart';
import '../resources/messages_resource.dart';
import '../utils/message_snapshot.dart';
import '../utils/request_id.dart';
import 'message_extensions.dart';
import 'message_resumption.dart';

/// A callable custom Messages tool and its typed input decoder.
///
/// Set [Tool.strict] on [definition] to request schema-constrained tool calls.
/// The decoder is the local validation boundary. It receives the tool use's
/// JSON object and should reject inputs the callback cannot safely handle.
final class RunnableMessageTool<T> {
  /// Binds a tool declaration and decoder to an application callback.
  RunnableMessageTool({
    required Tool definition,
    required T Function(Map<String, dynamic> input) decode,
    required FutureOr<MessageToolResult> Function(T input, MessageToolCall call)
    run,
  }) : definition = _snapshotTool(definition),
       _invoke = ((call, admitHandler) async {
         final input = decode(call.toolUse.input);
         // A synchronous decoder can signal cancellation before returning.
         await Future<void>.value();
         admitHandler();
         return run(input, call);
       });

  /// Definition sent to Claude.
  final Tool definition;

  final Future<MessageToolResult> Function(
    MessageToolCall call,
    void Function() admitHandler,
  )
  _invoke;
}

/// A browser or computer toolset backed by a caller-provided executor.
final class RunnableMessageToolset {
  /// Binds a pinned [BrowserToolset] or [ComputerToolset] to an executor.
  ///
  /// Supply `confirm` when enabling browser JavaScript or upload, or when
  /// leaving computer typing or key actions enabled. A browser file upload
  /// also needs `filePolicy` to approve its paths and document IDs. The
  /// executor validates action bounds and supplies the applicable result
  /// content, including browser state or screenshots.
  RunnableMessageToolset({
    required BuiltInTool definition,
    required this._run,
    this._confirm,
    this._filePolicy,
  }) : definition = _copyToolset(definition),
       family = definition is BrowserToolset ? 'browser' : 'computer' {
    final requiredMembers = family == 'browser'
        ? _browserConfirmationMembers
        : _computerConfirmationMembers;
    if (_confirm == null && requiredMembers.any(_enabled)) {
      throw ArgumentError('Enabled $family actions require confirm');
    }
  }

  /// Toolset declaration sent to Claude.
  final BuiltInTool definition;

  /// The wire family, `browser` or `computer`.
  final String family;

  final FutureOr<MessageToolResult> Function(ToolsetAction, MessageToolCall)
  _run;
  final FutureOr<bool> Function(ToolsetAction, MessageToolCall)? _confirm;
  final FutureOr<bool> Function(BrowserFileUploadAction, MessageToolCall)?
  _filePolicy;

  bool _enabled(String name) {
    final configs = definition.toJson()['configs'] as Map<String, dynamic>?;
    return switch (configs?[name]) {
      {'enabled': final bool enabled} => enabled,
      _ => family != 'browser' || !_browserOptionalMembers.contains(name),
    };
  }

  Future<MessageToolResult> _invoke(
    MessageToolCall call,
    void Function() admitHandler,
  ) async {
    final action = call.toolUse.toolsetAction;
    if (action == null ||
        action is UnknownToolsetAction ||
        !_enabled(call.toolUse.name)) {
      return MessageToolResult.text(
        'The requested toolset action is unavailable.',
        isError: true,
      );
    }
    if (!_hasValidConfirmationInput(action)) {
      return MessageToolResult.text(
        'The toolset action has invalid input.',
        isError: true,
      );
    }
    admitHandler();
    if (action is BrowserFileUploadAction) {
      final filePolicy = _filePolicy;
      final allowed = filePolicy != null && await filePolicy(action, call);
      await Future<void>.value();
      admitHandler();
      if (!allowed) {
        return MessageToolResult.text(
          'The browser file upload was refused by its file policy.',
          isError: true,
        );
      }
    }
    if (_confirm case final confirm?) {
      final allowed = await confirm(action, call);
      await Future<void>.value();
      admitHandler();
      if (!allowed) {
        return MessageToolResult.text(
          'The toolset action was declined.',
          isError: true,
        );
      }
    }
    return _run(action, call);
  }
}

const _browserConfirmationMembers = {'javascript_exec', 'file_upload'};
const _computerConfirmationMembers = {'type', 'key', 'hold_key'};
const Set<String> _browserOptionalMembers = {
  ..._browserConfirmationMembers,
  'read_console',
  'read_network',
};

// Keep registration immutable even when model decoders return mutable copies.
Tool _snapshotTool(Tool definition) {
  final schema = definition.inputSchema;
  return definition.copyWith(
    inputSchema: schema.copyWith(
      properties: schema.properties == null
          ? null
          : deepUnmodifiableMap(schema.properties!),
      required: schema.required == null
          ? null
          : List<String>.unmodifiable(schema.required!),
      extra: schema.extra == null ? null : deepUnmodifiableMap(schema.extra!),
    ),
    allowedCallers: definition.allowedCallers == null
        ? null
        : List<String>.unmodifiable(definition.allowedCallers!),
    inputExamples: definition.inputExamples == null
        ? null
        : List<Map<String, dynamic>>.unmodifiable(
            definition.inputExamples!.map(deepUnmodifiableMap),
          ),
  );
}

BuiltInTool _copyToolset(BuiltInTool definition) {
  final type = switch (definition) {
    BrowserToolset() => 'browser_toolset_20260801',
    ComputerToolset() => 'computer_toolset_20260801',
    _ => null,
  };
  final wire = definition.toJson();
  if (type == null || wire['type'] != type) {
    throw ArgumentError('Expected a supported browser or computer toolset');
  }
  return BuiltInTool.fromJson(deepUnmodifiableMap(wire));
}

String? _wireToolsetFamily(Object? type) => switch (type) {
  final String value when value.startsWith('browser_toolset_') => 'browser',
  final String value when value.startsWith('computer_toolset_') => 'computer',
  _ => null,
};

bool _hasValidConfirmationInput(ToolsetAction action) => switch (action) {
  BrowserFileUploadAction(:final target, :final paths, :final documentIds) =>
    target.type == 'ref' &&
        target.ref.isNotEmpty &&
        (paths?.isNotEmpty == true || documentIds?.isNotEmpty == true) &&
        (paths?.every((path) => path.isNotEmpty) ?? true) &&
        (documentIds?.every((id) => id.isNotEmpty) ?? true),
  BrowserJavascriptExecAction() ||
  ComputerTypeAction() ||
  ComputerKeyAction() => action.input['text'] is String,
  ComputerHoldKeyAction(input: {'text': String(), 'duration': int()}) => true,
  ComputerHoldKeyAction() => false,
  _ => true,
};

/// A completed assistant tool request supplied to an application callback.
final class MessageToolCall {
  const MessageToolCall._(this.toolUse, this.abortTrigger);

  /// Tool name, call ID, decoded JSON input and caller metadata.
  final ToolUseBlock toolUse;

  /// The runner's abort signal. Asynchronous callbacks can use it to stop
  /// their own work and release any resources.
  final Future<void>? abortTrigger;
}

/// Application output for an individual tool use.
final class MessageToolResult {
  /// Creates a result from typed tool result blocks.
  MessageToolResult(List<ToolResultContent> content, {this.isError = false})
    : content = List.unmodifiable(content);

  /// Creates a text result. Set [isError] for a model-safe failure message.
  factory MessageToolResult.text(String text, {bool isError = false}) =>
      MessageToolResult([ToolResultContent.text(text)], isError: isError);

  /// Result content to include in the next turn.
  final List<ToolResultContent> content;

  /// Whether the result reports a tool failure.
  final bool isError;
}

/// The last reply and state of a completed or budget-limited tool run.
final class MessageToolRunResult {
  MessageToolRunResult._(
    this.message,
    List<InputMessage> history,
    this.iterations,
    this.iterationLimitReached,
    this.thread,
    this.compactionMessage,
  ) : history = List.unmodifiable(history);

  /// Final reply, joined when automatic continuation is enabled. Inspect it for refusals or pending tool calls.
  final Message message;

  /// Full replay history preceding [message].
  final List<InputMessage> history;

  /// Number of assistant iterations completed, excluding automatic resumes.
  final int iterations;

  /// Whether another iteration was needed but the budget was exhausted.
  final bool iterationLimitReached;

  /// The continuation handle when the run opted into beta Messages threads.
  final MessageThread? thread;

  /// Raw response from the optional on-demand compaction request.
  final Message? compactionMessage;
}

/// Executes application callbacks for completed Messages tool turns.
extension MessageToolRunner on MessagesResource {
  /// Runs a Messages loop with registered custom [tools] and [toolsets].
  ///
  /// Use Messages directly for asynchronous tools. The runner rejects the
  /// built-in wait declaration before invoking any callback or making a request.
  ///
  /// Tool definitions are added to the supplied request. Other definitions,
  /// routing options and beta headers are preserved. Tool callbacks run in
  /// response order after a complete `tool_use` turn. An unregistered custom
  /// call returns an error block. A call to an unregistered toolset hands
  /// the whole turn back for manual handling. For registered toolsets, an
  /// error skips later actions of that family in the same turn.
  ///
  /// [autoResume] enables bounded continuations per assistant iteration.
  /// Its extra requests are billed separately. [onEvent] sees raw events
  /// for each request and [onTurn] sees the joined result. Token and timeout
  /// limits stop the run by default. Manual pause_turn continuations count
  /// against [maxIterations]. A credit retry skips implicit resumption.
  /// If [useThread] is set, later turns can enable it only when the thread
  /// started with the resumption beta. Thread beta headers must stay fixed.
  ///
  /// [maxIterations] caps assistant iterations. A tool call in the last
  /// allowed response is returned pending so a side effect cannot run without
  /// a follow-up request. [onTurn] observes each completed response.
  ///
  /// Set [stream] or supply [onEvent] to receive responses over SSE. Set
  /// [useThread] to opt into beta server-held history. Raw thread and on-demand
  /// compaction parameters belong to individual requests. Threshold compaction
  /// configured through `context_management` is passed through.
  /// Expired thread continuation errors are returned to the caller. Choose
  /// stateless mode for providers and context edits that require full history.
  ///
  /// [compactBeforeNextTurn] can schedule one signed summary before another
  /// assistant request. It requires the `compact-2026-09-04` beta and stateless
  /// history. If you use a task budget, omit its remaining value. The summary
  /// request is separate from [maxIterations]. An unusable summary leaves the
  /// original replay history available.
  ///
  /// Tool exceptions become generic error results, with the original error
  /// available to [onToolError]. The [abortTrigger] applies to all requests and
  /// prevents new callbacks. An active callback must cooperate to cancel its
  /// own work.
  Future<MessageToolRunResult> runTools(
    MessageCreateRequest request, {
    required List<RunnableMessageTool<Object?>> tools,
    List<RunnableMessageToolset> toolsets = const [],
    int? maxIterations,
    AutoResume? autoResume,
    bool stream = false,
    bool useThread = false,
    Future<void>? abortTrigger,
    List<String> betas = const [],
    String? userProfileId,
    String? workspaceId,
    void Function(Message message)? onTurn,
    CompactionConfig? Function(Message message)? compactBeforeNextTurn,
    void Function(MessageStreamEvent event)? onEvent,
    void Function(MessageToolCall call, Object error, StackTrace stackTrace)?
    onToolError,
  }) async {
    if (maxIterations != null && maxIterations < 1) {
      throw ArgumentError.value(
        maxIterations,
        'maxIterations',
        'Must be positive',
      );
    }
    if (request.tools?.whereType<BuiltInToolDefinition>().any(
          (definition) => definition.tool is WaitTool,
        ) ??
        false) {
      throw ArgumentError('Use Messages directly for async tools');
    }
    if (request.thread != null || request.compaction != null) {
      throw ArgumentError('runTools manages thread and compaction parameters');
    }
    if (useThread && compactBeforeNextTurn != null) {
      throw ArgumentError('On-demand compaction requires stateless tool runs');
    }
    final registered = <String, RunnableMessageTool<Object?>>{};
    for (final tool in tools) {
      if (tool.definition.type case final String type when type != 'custom') {
        throw ArgumentError('A runnable custom tool must have type custom');
      }
      if (registered.containsKey(tool.definition.name)) {
        throw ArgumentError('A tool name can only have one callback');
      }
      registered[tool.definition.name] = tool;
    }
    final registeredToolsets = <String, RunnableMessageToolset>{};
    for (final toolset in toolsets) {
      if (registeredToolsets.containsKey(toolset.family)) {
        throw ArgumentError('A toolset family can only have one callback');
      }
      registeredToolsets[toolset.family] = toolset;
    }
    final original = (autoResume == null ? request : enableResumption(request))
        .copyWith(
          tools: _toolsetDefinitions(
            _toolDefinitions(request.tools, registered),
            registeredToolsets,
          ),
        );
    final configured =
        autoResume != null || original.resumption?.enabled == true
        ? snapshotRequest(original)
        : original;
    final activeBetas = autoResume != null && useThread
        ? <String>{
            ..._effectiveBetas(betas).where((beta) => beta.isNotEmpty),
            // Redemption must keep the original betas.
            if (configured.fallbackCreditToken == null) 'resumption-2026-10-08',
          }.toList()
        : List<String>.of(betas);
    // Never change a thread's fixed beta set to enable resumption after
    // redemption. Stateless requests can opt in on a later eligible turn.
    final canEnableResumption =
        autoResume != null &&
        (!useThread ||
            activeBetas.contains('resumption-2026-10-08') ||
            configured.serverTimeoutMinutes != null);
    final thread = useThread
        ? createThread(
            configured,
            betas: activeBetas,
            userProfileId: userProfileId,
            workspaceId: workspaceId,
          )
        : null;
    final abort = _ToolRunAbort(abortTrigger);
    // Let an already-completed signal take effect before the first request.
    await Future<void>.value();
    final history = List<InputMessage>.of(configured.messages);
    var settings = configured;
    var nextInputs = <InputMessage>[];

    final streaming = stream || onEvent != null;
    CompactionConfig? pendingCompaction;
    Message? compactionMessage;

    Future<Message> sendStateless(MessageCreateRequest params) => streaming
        ? observeResponse(
            createStream(
              params,
              abortTrigger: abortTrigger,
              betas: activeBetas,
              userProfileId: userProfileId,
              workspaceId: workspaceId,
            ),
            onEvent,
          )
        : create(
            params,
            abortTrigger: abortTrigger,
            betas: activeBetas,
            userProfileId: userProfileId,
            workspaceId: workspaceId,
          );

    for (var iteration = 1; ; iteration++) {
      abort.check();
      final current = settings.copyWith(messages: history);
      final params = canEnableResumption ? enableResumption(current) : current;
      if (thread != null &&
          autoResume != null &&
          current.resumption == null &&
          params.resumption?.enabled == true) {
        enableRunnerResumption(thread);
      }
      final message = autoResume == null
          ? thread == null
                ? await sendStateless(params)
                : streaming
                ? await observeResponse(
                    thread.stream(
                      messages: nextInputs,
                      abortTrigger: abortTrigger,
                    ),
                    onEvent,
                  )
                : await thread.send(
                    messages: nextInputs,
                    abortTrigger: abortTrigger,
                  )
          : thread == null
          ? await createResuming(
              params,
              policy: autoResume,
              stream: streaming,
              onEvent: onEvent,
              abortTrigger: abortTrigger,
              betas: activeBetas,
              userProfileId: userProfileId,
              workspaceId: workspaceId,
            )
          : await thread.sendResuming(
              policy: autoResume,
              messages: nextInputs,
              stream: streaming,
              onEvent: onEvent,
              abortTrigger: abortTrigger,
            );

      abort.check();
      if (message.role != MessageRole.assistant) {
        throw const FormatException('Expected an assistant tool run response.');
      }
      if (onTurn != null) {
        onTurn(snapshotMessage(message));
        if (abortTrigger != null) await Future<void>.value();
        abort.check();
      }
      final enabled = params.resumption?.enabled == true;
      final carrying = settings.resumption?.token != null;
      final calls = <ToolUseBlock>[];
      if (message.stopReason == StopReason.toolUse) {
        if (carrying) {
          final trailing = history.reversed
              .takeWhile((input) => input.role == MessageRole.assistant)
              .toList()
              .reversed;
          for (final input in trailing) {
            for (final block in input.blocks) {
              if (block is ToolUseInputBlock) {
                calls.add(ToolUseBlock.fromJson(block.toJson()));
              }
              if (block is FallbackInputBlock) calls.clear();
            }
          }
        }
        for (final block in message.content) {
          if (block is ToolUseBlock) calls.add(block);
          if (block is FallbackBlock &&
              (enabled || message.incompleteContent != null)) {
            calls.clear();
          }
        }
      }
      final paused = message.stopReason == StopReason.pauseTurn;
      final resume =
          (paused && (!enabled || autoResume == null)) ||
          message.stopReason == StopReason.compaction;
      final canContinue =
          resume ||
          (calls.isNotEmpty &&
              calls.every(
                (call) =>
                    call.toolsetName == null ||
                    registeredToolsets.containsKey(call.toolsetName),
              ));
      if (!canContinue || iteration == maxIterations) {
        return MessageToolRunResult._(
          message,
          history,
          iteration,
          canContinue && iteration == maxIterations,
          thread,
          compactionMessage,
        );
      }

      // Validate the assistant replay and call IDs before executing any tool.
      final reply = message.toInputMessage();
      final ids = <String>{};
      for (final call in calls) {
        if (call.id.isEmpty || _invalidToolUseIdCharacter.hasMatch(call.id)) {
          throw const FormatException(
            'A tool turn included an invalid tool use ID.',
          );
        }
        if (!ids.add(call.id)) {
          throw const FormatException('A tool turn repeated a tool use ID.');
        }
      }
      final available = calls.isEmpty
          ? const <String>{}
          : _availableTools(registered, [
              ...history,
              reply,
            ], toolsets: registeredToolsets);
      if (pendingCompaction == null &&
          compactionMessage == null &&
          compactBeforeNextTurn != null) {
        ensureNotClosed?.call();
        pendingCompaction = compactBeforeNextTurn(snapshotMessage(message));
        if (abortTrigger != null) await Future<void>.value();
        abort.check();
        ensureNotClosed?.call();
        if (pendingCompaction != null) {
          _validateOnDemandCompaction(settings, _effectiveBetas(activeBetas));
        }
      }

      nextInputs = [];
      if (calls.isNotEmpty) {
        final results = <ToolResultInputBlock>[];
        final failedFamilies = <String>{};
        for (final toolUse in calls) {
          final family = toolUse.toolsetName;
          if (family == null && registeredToolsets.containsKey(toolUse.name)) {
            failedFamilies.add(toolUse.name);
            results.add(
              ToolResultInputBlock.text(
                toolUseId: toolUse.id,
                text:
                    'The ${toolUse.name} toolset requires a named member action.',
                isError: true,
              ),
            );
            continue;
          }
          if (family != null && failedFamilies.contains(family)) {
            results.add(
              ToolResultInputBlock.text(
                toolUseId: toolUse.id,
                toolsetName: family,
                text: family == 'computer'
                    ? 'Not executed: an earlier computer action in this turn failed.'
                    : 'Not executed: an earlier action in this turn failed.',
                isError: true,
              ),
            );
            continue;
          }
          final invoke = !available.contains(family ?? toolUse.name)
              ? null
              : family == null
              ? registered[toolUse.name]?._invoke
              : registeredToolsets[family]?._invoke;
          final result = await _runTool(
            invoke,
            toolUse,
            abort,
            ensureNotClosed,
            onToolError,
          );
          results.add(result);
          if (family != null && result.isError == true) {
            failedFamilies.add(family);
          }
        }
        nextInputs.add(InputMessage.userBlocks(results));
      }
      final token = paused && enabled
          ? message.stopDetails?.resumption?.token
          : null;
      if (carrying || token != null) {
        final joined = appendReply(history, reply);
        history
          ..clear()
          ..addAll(joined);
      } else {
        history.add(reply);
      }
      history.addAll(nextInputs);
      settings = settings.copyWith(
        resumption: !enabled
            ? configured.resumption?.enabled == true
                  ? const Resumption.enabled()
                  : configured.resumption
            : paused && token == null
            ? const Resumption.disabled()
            : Resumption.enabled(token: token),
        fallbackCreditToken: null,
        container: enabled
            ? resumeContainer(settings.container, message.container)
            : _reuseContainer(settings.container, message.container),
      );
      // A paused assistant reply must finish before it can be summarized.
      if (pendingCompaction case final config? when !resume) {
        abort.check();
        final summary = await sendStateless(
          _compactionRequest(settings, history, config),
        );
        abort.check();
        pendingCompaction = null;
        compactionMessage = summary;
        if (_replaySignedSummary(summary, history, _effectiveBetas(activeBetas))
            case final replay?) {
          history
            ..clear()
            ..add(replay);
        }
      }
    }
  }

  Iterable<String> _effectiveBetas(List<String> betas) =>
      (betas.isEmpty
              ? requestBuilder.buildHeaders()['anthropic-beta']?.split(',') ??
                    const <String>[]
              : betas.expand((value) => value.split(',')))
          .map((value) => value.trim());
}

void _validateOnDemandCompaction(
  MessageCreateRequest request,
  Iterable<String>? betas,
) {
  if (betas?.contains('compact-2026-09-04') != true) {
    throw ArgumentError('On-demand compaction requires compact-2026-09-04');
  }
  final fallbacks = request.fallbacks;
  if (request.outputConfig?.taskBudget?.remaining != null ||
      fallbacks is FallbacksList &&
          fallbacks.fallbacks.any(
            (fallback) => fallback.outputConfig?.taskBudget?.remaining != null,
          )) {
    throw ArgumentError(
      'On-demand compaction requires task budgets without remaining',
    );
  }
  final edits = request.contextManagement?.edits;
  if (edits?.any((edit) {
        final type = edit.toJson()['type'] as String?;
        return type?.startsWith('compact_') == true;
      }) ??
      false) {
    throw ArgumentError(
      'On-demand compaction cannot be used with a threshold compaction edit',
    );
  }
}

MessageCreateRequest _compactionRequest(
  MessageCreateRequest request,
  List<InputMessage> history,
  CompactionConfig config,
) => request.copyWith(
  messages: history,
  compaction: config,
  contextManagement: null,
  stopSequences: null,
  toolChoice: switch (request.toolChoice) {
    ToolChoiceAny() || ToolChoiceTool() => null,
    final choice => choice,
  },
  outputConfig: request.outputConfig?.copyWith(format: null),
  fallbacks: switch (request.fallbacks) {
    FallbacksList(:final fallbacks) => FallbacksParam.list([
      for (final fallback in fallbacks)
        // Preserve whole resets. Strip format keys from objects only.
        if (fallback.outputConfig == null)
          fallback
        else
          fallback.copyWith(
            outputConfig: fallback.outputConfig!.copyWith(format: null),
          ),
    ]),
    final fallback => fallback,
  },
);

InputMessage? _replaySignedSummary(
  Message message,
  List<InputMessage> history,
  Iterable<String> betas,
) {
  if (message.role != MessageRole.assistant ||
      message.stopReason != StopReason.compaction) {
    return null;
  }
  if (message.content case [
    CompactionBlock(
      content: final String content,
      signature: final String signature,
      :final toolChanges,
    ),
  ] when content.trim().isNotEmpty && signature.trim().isNotEmpty) {
    if (toolChanges != null && !betas.contains('inline-tools-2026-09-15')) {
      return null;
    }
    // Preserve ordered changes for every tool, including server and MCP
    // tools with no local callback. Keep full replay if equivalence is unknown.
    if (listOfMapsDeepEqual(
      _toolChangesIn(history).toList(),
      toolChanges ?? const [],
    )) {
      return message.toInputMessage();
    }
  }
  return null;
}

Iterable<Map<String, dynamic>> _toolChangesIn(
  List<InputMessage> history,
) sync* {
  for (final message in history) {
    if (message.content case BlocksMessageContent(:final blocks)) {
      for (final block in blocks) {
        switch ((message.role, block)) {
          case (
            MessageRole.system,
            final change &&
                (ToolAdditionInputBlock() || ToolRemovalInputBlock()),
          ):
            yield change.toJson();
          case (
            MessageRole.assistant,
            CompactionInputBlock(content: String(), :final toolChanges),
          ):
            yield* toolChanges ?? const [];
          case (
            MessageRole.system,
            UnknownInputContentBlock(
              raw: final json && {'type': 'tool_addition' || 'tool_removal'},
            ),
          ):
            yield json;
          case (
            MessageRole.assistant,
            UnknownInputContentBlock(
              raw: {
                'type': 'compaction',
                'content': String(),
                'tool_changes': final List<Object?> changes,
              },
            ),
          ):
            yield* changes.cast<Map<String, dynamic>>();
          default:
            break;
        }
      }
    }
  }
}

final _invalidToolUseIdCharacter = RegExp(r'[^a-zA-Z0-9_-]');

List<ToolDefinition>? _toolDefinitions(
  List<ToolDefinition>? existing,
  Map<String, RunnableMessageTool<Object?>> registered,
) {
  if (registered.isEmpty) return existing;
  final added = Map.of(registered);
  final definitions = <ToolDefinition>[];
  for (final definition in existing ?? const <ToolDefinition>[]) {
    final json = definition.toJson();
    final tool = registered[json['name']];
    if (tool == null) {
      definitions.add(definition);
      continue;
    }
    if (!_sameCustomDefinition(json, tool.definition) ||
        added.remove(tool.definition.name) == null) {
      throw ArgumentError('The request has conflicting definitions for a tool');
    }
    definitions.add(ToolDefinition.custom(_snapshotTool(Tool.fromJson(json))));
  }
  return [
    ...definitions,
    for (final tool in added.values) ToolDefinition.custom(tool.definition),
  ];
}

List<ToolDefinition>? _toolsetDefinitions(
  List<ToolDefinition>? existing,
  Map<String, RunnableMessageToolset> registered,
) {
  if (registered.isEmpty) return existing;
  final added = Map.of(registered);
  final definitions = <ToolDefinition>[];
  for (final definition in existing ?? const <ToolDefinition>[]) {
    final json = definition.toJson();
    if (registered.containsKey(json['name'])) {
      throw ArgumentError(
        'A tool name conflicts with a registered toolset family',
      );
    }
    final family = _wireToolsetFamily(json['type']);
    final runnable = registered[family];
    if (runnable == null) {
      definitions.add(definition);
      continue;
    }
    if (added.remove(family) == null ||
        !mapsDeepEqual(
          _toolsetWire(json),
          _toolsetWire(runnable.definition.toJson()),
        )) {
      throw ArgumentError(
        'The request has conflicting definitions for a toolset',
      );
    }
    definitions.add(ToolDefinition.builtIn(runnable.definition));
  }
  return [
    ...definitions,
    for (final toolset in added.values)
      ToolDefinition.builtIn(toolset.definition),
  ];
}

Map<String, dynamic> _toolsetWire(Map<String, dynamic> json) => {...json}
  ..removeWhere(
    (key, value) =>
        key == 'configs' && (value == null || value is Map && value.isEmpty),
  );

bool _sameCustomDefinition(Map<String, dynamic> json, Tool tool) =>
    (json['type'] == null || json['type'] == 'custom') &&
    mapsDeepEqual({...json}..remove('type'), tool.toJson()..remove('type'));

Set<String> _availableTools(
  Map<String, RunnableMessageTool<Object?>> registered,
  List<InputMessage> history, {
  required Map<String, RunnableMessageToolset> toolsets,
}) {
  final known = {...registered.keys, ...toolsets.keys};
  final available = {...known};
  final incompatible = <String>{};

  void applyDefinition(String name, {required bool matches}) {
    if (matches) {
      incompatible.remove(name);
      available.add(name);
    } else {
      // A replacement declaration cannot use the old local executor.
      incompatible.add(name);
      available.remove(name);
    }
  }

  void apply(InputContentBlock block) {
    switch (block) {
      case ToolRemovalInputBlock(tool: ToolChangeToolReference(:final name)):
        available.remove(name);
      case ToolAdditionInputBlock(tool: ToolChangeToolReference(:final name))
          when known.contains(name) && !incompatible.contains(name):
        available.add(name);
      case ToolAdditionInputBlock(:final tool):
        // Handles the preserved wire shape on older input models and the
        // typed by-value definition on current models.
        if (tool.toJson() case {
          'type': 'tool_definition',
          'definition': final Map<String, dynamic> definition,
        }) {
          final family = _wireToolsetFamily(definition['type']);
          final toolset = toolsets[family];
          if (family != null && toolset != null) {
            applyDefinition(
              family,
              matches: mapsDeepEqual(
                _toolsetWire(definition),
                _toolsetWire(toolset.definition.toJson()),
              ),
            );
            return;
          }
          final name = definition['name'] as String?;
          final runnable = registered[name];
          if (name != null && toolsets.containsKey(name)) {
            applyDefinition(name, matches: false);
          } else if (name != null && runnable != null) {
            applyDefinition(
              name,
              matches: _sameCustomDefinition(definition, runnable.definition),
            );
          }
        }
      default:
        break;
    }
  }

  for (final change in _toolChangesIn(history)) {
    apply(InputContentBlock.fromJson(change));
  }
  return available;
}

ContainerParam? _reuseContainer(ContainerParam? config, Container? returned) {
  if (returned == null) return config;
  return switch (config) {
    null => ContainerParam.id(returned.id),
    ContainerParamConfig(:final params) when params.id == null =>
      ContainerParam.config(params.copyWith(id: returned.id)),
    _ => config,
  };
}

typedef _ToolCallback =
    FutureOr<MessageToolResult> Function(
      MessageToolCall call,
      void Function() admitHandler,
    );

Future<ToolResultInputBlock> _runTool(
  _ToolCallback? invoke,
  ToolUseBlock use,
  _ToolRunAbort abort,
  void Function()? ensureNotClosed,
  void Function(MessageToolCall, Object, StackTrace)? onError,
) async {
  abort.check();
  ensureNotClosed?.call();
  if (invoke == null) {
    return ToolResultInputBlock.text(
      toolUseId: use.id,
      toolsetName: use.toolsetName,
      text: 'The requested tool has no available callback.',
      isError: true,
    );
  }
  final call = MessageToolCall._(
    use.copyWith(input: deepUnmodifiableMap(use.input)),
    abort.trigger,
  );
  final MessageToolResult result;
  try {
    result = await abort.run(
      () => invoke(call, () {
        abort.check();
        ensureNotClosed?.call();
      }),
    );
  } catch (error, stackTrace) {
    abort.check();
    ensureNotClosed?.call();
    onError?.call(call, error, stackTrace);
    return ToolResultInputBlock.text(
      toolUseId: use.id,
      toolsetName: use.toolsetName,
      text: 'The tool failed to complete.',
      isError: true,
    );
  }
  final content = use.toolsetName != null && result.isError
      ? result.content
            .whereType<ToolResultTextContent>()
            .where((block) => block.text.trim().isNotEmpty)
            .toList()
      : result.content;
  return ToolResultInputBlock(
    toolUseId: use.id,
    toolsetName: use.toolsetName,
    content: use.toolsetName != null && result.isError && content.isEmpty
        ? [ToolResultContent.text('The tool failed to complete.')]
        : content,
    isError: result.isError ? true : null,
  );
}

class _ToolRunAbort {
  _ToolRunAbort(this.trigger) {
    final signal = trigger;
    if (signal != null) {
      unawaited(
        signal.then<void>(
          (_) => _abort(),
          onError: (Object error, StackTrace _) => _abort(error),
        ),
      );
    }
  }

  final Future<void>? trigger;
  AbortedException? _failure;
  Completer<MessageToolResult>? _running;

  void _abort([Object? reason]) {
    final failure = AbortedException(
      message: 'Messages tool run aborted by user',
      correlationId: generateRequestId(),
      timestamp: DateTime.now(),
      stage: AbortionStage.beforeRequest,
      reason: reason,
    );
    _failure = failure;
    final running = _running;
    if (running != null && !running.isCompleted) {
      running.completeError(failure);
    }
  }

  void check() {
    if (_failure case final failure?) throw failure;
  }

  Future<MessageToolResult> run(
    FutureOr<MessageToolResult> Function() invoke,
  ) async {
    check();
    if (trigger == null) return invoke();
    final running = Completer<MessageToolResult>();
    _running = running;
    unawaited(
      Future.sync(invoke).then<void>(
        (result) {
          if (!running.isCompleted) running.complete(result);
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!running.isCompleted) running.completeError(error, stackTrace);
        },
      ),
    );
    try {
      final result = await running.future;
      check();
      return result;
    } finally {
      _running = null;
    }
  }
}
