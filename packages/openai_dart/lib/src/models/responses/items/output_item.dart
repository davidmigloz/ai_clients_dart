import 'dart:convert';

import 'package:meta/meta.dart';

import '../../common/copy_with_sentinel.dart';
import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../../images/image_common.dart';
import '../../images/image_json_helpers.dart';
import '../../images/image_tool_error.dart';
import '../../images/svg_options.dart';
import '../config/function_call_output_status.dart';
import '../config/item_status.dart';
import '../config/message_phase.dart';
import '../config/message_role.dart';
import '../config/program_output_status.dart';
import '../config/tool_search_execution_type.dart';
import '../config/web_search_call_status.dart';
import '../content/output_content.dart';
import '../multi_agent/agent_tag.dart';
import '../multi_agent/multi_agent_action.dart';
import '../responses_wire_data.dart';
import '../tools/computer_action.dart';
import '../tools/response_tool.dart';
import '../tools/shell_tool_environment.dart';
import '../tools/tool_call_caller.dart';
import '../websocket/websocket_json_helpers.dart';
import 'item.dart';
import 'reasoning_timing_item.dart';
import 'shell_call_helpers.dart';
import 'tool_search_item_helpers.dart';
import 'video_tool_item.dart';
import 'web_search_action.dart';
import 'web_search_result.dart';

/// Output item from a response.
///
/// This is a sealed class hierarchy for different output item types.
///
/// ## Supported Types
///
/// - [ApplyPatchOutputItem] - Patch call or result
/// - [ConfigurationUpdateOutputItem] - Stored configuration
/// - [FunctionResultOutputItem] - Function result
/// - [MessageOutputItem] - Text messages from the assistant
/// - [FunctionCallOutputItemResponse] - Custom function calls
/// - [ReasoningItem] - Reasoning content from reasoning models
/// - [CompactionOutputItem] - Compacted conversation history
/// - [WebSearchCallOutputItem] - Web search tool calls
/// - [FileSearchCallOutputItem] - File search tool calls
/// - [CodeInterpreterCallOutputItem] - Code interpreter tool calls
/// - [ImageGenerationCallOutputItem] - Image generation tool calls
/// - [LocalShellCallOutputItem] - Local shell tool calls
/// - [LocalShellCallOutputResultItem] - Local shell tool call results
/// - [ShellCallOutputItem] - Shell tool calls
/// - [ShellCallOutputResultItem] - Shell tool call results
/// - [McpCallOutputItem] - MCP (Model Context Protocol) tool calls
/// - [McpListToolsOutputItem] - MCP tool discovery
/// - [McpApprovalRequestOutputItem] - MCP approval requests
/// - [McpApprovalResponseOutputItem] - MCP approval responses
/// - [ToolSearchCallOutputItem] - Tool search calls
/// - [ToolSearchOutputItem] - Tool search results
/// - [ComputerCallOutputItem] - Computer use tool calls
/// - [CustomToolCallItem] - Custom tool calls
/// - [CustomToolCallOutputItem] - Custom tool call outputs
/// - [AdditionalToolsOutputItem] - Additional tool definitions made available
///   mid-conversation
/// - [ProgramOutputItemResponse] - Programmatic tool calling source code
/// - [ProgramOutputResultItem] - Result of a programmatic tool calling
///   execution
/// - [AgentMessageOutputItem] - A message routed between agents (beta
///   multi-agent)
/// - [MultiAgentCallOutputItemResponse] - A multi-agent action call (beta
///   multi-agent)
/// - [MultiAgentCallOutputResultItem] - Output of a multi-agent action call
///   (beta multi-agent)
sealed class OutputItem extends ResponsesWireData with ResponsesWireValue {
  /// Creates an [OutputItem].
  const OutputItem({super.wire});

  /// Creates an [OutputItem] from JSON.
  factory OutputItem.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'OutputItem');
    try {
      return switch (type) {
        'apply_patch_call' ||
        'apply_patch_call_output' => ApplyPatchOutputItem.fromJson(json),
        'message' => MessageOutputItem.fromJson(json),
        'configuration_update' => ConfigurationUpdateOutputItem.fromJson(json),
        'function_call_output' => FunctionResultOutputItem.fromJson(json),
        'function_call' => FunctionCallOutputItemResponse.fromJson(json),
        'reasoning' => ReasoningItem.fromJson(json),
        'reasoning_deadline' ||
        'current_time_reminder' ||
        'clock_call' ||
        'clock_call_output' => ReasoningTimingOutputItem.fromJson(json),

        'compaction' => CompactionOutputItem.fromJson(json),
        'web_search_call' => WebSearchCallOutputItem.fromJson(json),
        'file_search_call' => FileSearchCallOutputItem.fromJson(json),
        'code_interpreter_call' => CodeInterpreterCallOutputItem.fromJson(json),
        'image_generation_call' => ImageGenerationCallOutputItem.fromJson(json),
        'video_metadata_call' ||
        'video_metadata_call_output' ||
        'video_read_call' ||
        'video_read_call_output' => VideoToolOutputItem.fromJson(json),
        'local_shell_call' => LocalShellCallOutputItem.fromJson(json),
        'local_shell_call_output' => LocalShellCallOutputResultItem.fromJson(
          json,
        ),
        'shell_call' => ShellCallOutputItem.fromJson(json),
        'shell_call_output' => ShellCallOutputResultItem.fromJson(json),
        'mcp_call' => McpCallOutputItem.fromJson(json),
        'mcp_list_tools' => McpListToolsOutputItem.fromJson(json),
        'mcp_approval_request' => McpApprovalRequestOutputItem.fromJson(json),
        'mcp_approval_response' => McpApprovalResponseOutputItem.fromJson(json),
        'tool_search_call' => ToolSearchCallOutputItem.fromJson(json),
        'tool_search_output' => ToolSearchOutputItem.fromJson(json),
        'computer_call' => ComputerCallOutputItem.fromJson(json),
        'computer_call_output' => ComputerResultOutputItem.fromJson(json),
        'custom_tool_call' => CustomToolCallItem.fromJson(json),
        'custom_tool_call_output' => CustomToolCallOutputItem.fromJson(json),
        'additional_tools' => AdditionalToolsOutputItem.fromJson(json),
        'program' => ProgramOutputItemResponse.fromJson(json),
        'program_output' => ProgramOutputResultItem.fromJson(json),
        'agent_message' => AgentMessageOutputItem.fromJson(json),
        'multi_agent_call' => MultiAgentCallOutputItemResponse.fromJson(json),
        'multi_agent_call_output' => MultiAgentCallOutputResultItem.fromJson(
          json,
        ),
        _ => UnknownOutputItem.fromJson(json),
      };
    } on UnsupportedResponsesDiscriminator {
      return UnknownOutputItem.fromJson(json);
    }
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// A returned screenshot result, distinct from a request to operate a computer.
@immutable
final class ComputerResultOutputItem extends OutputItem {
  /// Wraps a returned result.
  const ComputerResultOutputItem(this.result, {super.wire});

  /// Stored screenshot and acknowledged safety checks.
  final ComputerCallOutputResourceItem result;

  /// Parses the stored result using the same codec as input-item history.
  factory ComputerResultOutputItem.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'ComputerResultOutputItem');
    return ComputerResultOutputItem(
      ComputerCallOutputResourceItem.fromJson(raw),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  /// Projects the screenshot into a new request without server attribution.
  ComputerCallOutputInputItem toInputItem() => result.toInputItem();

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, result.toJson);

  @override
  String toString() => 'ComputerResultOutputItem([redacted])';
}

/// A video tool call or result emitted in a Responses output.
@immutable
final class VideoToolOutputItem extends OutputItem {
  /// Wraps the typed video call or result.
  const VideoToolOutputItem(this.item, {super.wire});

  /// The underlying item and its result or arguments.
  final VideoToolItem item;

  /// Parses a returned video protocol item.
  factory VideoToolOutputItem.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'VideoToolOutputItem');
    return VideoToolOutputItem(
      VideoToolItem.fromJson(raw, returned: true),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  /// Carries the exact output item into a follow-up when replay is needed.
  VideoToolInputItem toInputItem() {
    item.toInputJson();
    return VideoToolInputItem(item);
  }

  @override
  Map<String, dynamic> toJson() => item.toJson();

  @override
  String toString() => 'VideoToolOutputItem(type: ${item.type})';
}

/// A hosted timing record returned by persistent reasoning.
@immutable
final class ReasoningTimingOutputItem extends OutputItem {
  /// Wraps a decoded reasoning timing record.
  const ReasoningTimingOutputItem(this.item, {super.wire});

  /// The returned clock or deadline record.
  final ReasoningTimingItem item;

  /// Reads a clock or persistent reasoning timing record.
  factory ReasoningTimingOutputItem.fromJson(Map<String, dynamic> json) {
    final raw = snapshotResponsesJson(json, 'ReasoningTimingOutputItem');
    return ReasoningTimingOutputItem(
      ReasoningTimingItem.fromJson(raw),
      wire: ResponsesWireSnapshot(raw),
    );
  }

  /// Carries the exact output record into stateless replay input.
  ReasoningTimingInputItem toInputItem() => ReasoningTimingInputItem(item);

  @override
  Map<String, dynamic> toJson() => item.toJson();

  @override
  String toString() => 'ReasoningTimingOutputItem(type: ${item.type})';
}

/// A message output item.
@immutable
class MessageOutputItem extends OutputItem {
  /// Message identifier, if supplied by the provider.
  final String? id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The role of the message.
  final MessageRole role;

  /// The content of the message.
  final List<OutputContent> content;

  /// Item status.
  final ItemStatus? status;

  /// The phase of the message.
  final MessagePhase? phase;

  /// Creates a [MessageOutputItem].
  const MessageOutputItem({
    super.wire,
    this.id,
    this.agent,
    required this.role,
    required this.content,
    this.status,
    this.phase,
  });

  /// Creates a [MessageOutputItem] from JSON.
  factory MessageOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'MessageOutputItem');
    return MessageOutputItem(
      id: optionalJsonString(json, 'id', 'MessageOutputItem', nullable: true),
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      role: MessageRole.fromJson(json['role'] as String),
      content: List.unmodifiable(
        (json['content'] as List).map(
          (e) => OutputContent.fromJson(e as Map<String, dynamic>),
        ),
      ),
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      phase: json['phase'] != null
          ? MessagePhase.fromJson(json['phase'] as String)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'message');

  Map<String, dynamic> _typedJson() => {
    'id': ?id,
    if (agent != null) 'agent': agent!.toJson(),
    'role': role.toJson(),
    'content': content.map((e) => e.toJson()).toList(),
    if (status != null) 'status': status!.toJson(),
    if (phase != null) 'phase': phase!.toJson(),
  };

  /// Copies the message while retaining untouched response fields.
  MessageOutputItem copyWith({
    Object? id = unsetCopyWithValue,
    MessageRole? role,
    List<OutputContent>? content,
    Object? agent = unsetCopyWithValue,
    Object? status = unsetCopyWithValue,
    Object? phase = unsetCopyWithValue,
  }) => MessageOutputItem(
    id: identical(id, unsetCopyWithValue) ? this.id : id as String?,
    role: role ?? this.role,
    content: content == null ? this.content : List.unmodifiable(content),
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    status: identical(status, unsetCopyWithValue)
        ? this.status
        : status as ItemStatus?,
    phase: identical(phase, unsetCopyWithValue)
        ? this.phase
        : phase as MessagePhase?,
    wire: editResponsesWire(this, {
      if (!identical(id, unsetCopyWithValue)) 'id',
      if (role != null) 'role',
      if (content != null) 'content',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(status, unsetCopyWithValue)) 'status',
      if (!identical(phase, unsetCopyWithValue)) 'phase',
    }),
  );

  @override
  String toString() =>
      'MessageOutputItem(id: $id, agent: $agent, role: $role, content: $content, status: $status, phase: $phase)';
}

/// A function call output item in the response.
@immutable
class FunctionCallOutputItemResponse extends OutputItem {
  /// The fixed discriminator for this call item.
  String get type => 'function_call';

  /// Unique identifier, if assigned by the service.
  final String? id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The call ID for this function call.
  final String callId;

  /// The function name.
  final String name;

  /// The function arguments as JSON string.
  final String arguments;

  /// The arguments parsed as a JSON map.
  ///
  /// Throws [FormatException] if [arguments] is not valid JSON or does not
  /// decode to a JSON object.
  Map<String, dynamic> get argumentsMap {
    final decoded = jsonDecode(arguments);
    if (decoded is! Map) {
      throw const FormatException(
        'Function call arguments must be a JSON object',
      );
    }
    return decoded.cast<String, dynamic>();
  }

  /// Item status.
  final ItemStatus? status;

  /// The namespace this function call belongs to.
  final String? namespace;

  /// The identifier of the actor that created the item.
  final String? createdBy;

  /// The execution context that produced this tool call.
  final ToolCallCaller? caller;

  /// Whether this call may finish after the model continues working.
  ///
  /// Omitted for calls whose execution mode was not supplied.
  final bool? async;

  /// Creates a [FunctionCallOutputItemResponse].
  const FunctionCallOutputItemResponse({
    super.wire,
    this.id,
    this.agent,
    required this.callId,
    required this.name,
    required this.arguments,
    this.status,
    this.namespace,
    this.createdBy,
    this.caller,
    this.async,
  });

  /// Creates a [FunctionCallOutputItemResponse] from JSON.
  factory FunctionCallOutputItemResponse.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(
      source,
      'FunctionCallOutputItemResponse',
    );
    requireJsonType(json, 'function_call', 'FunctionCallOutputItemResponse');
    return FunctionCallOutputItemResponse(
      async: optionalJsonBool(json, 'async', 'FunctionCallOutputItemResponse'),
      id: optionalJsonString(json, 'id', 'FunctionCallOutputItemResponse'),
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: requireJsonString(
        json['call_id'],
        'FunctionCallOutputItemResponse.call_id',
      ),
      name: requireJsonString(
        json['name'],
        'FunctionCallOutputItemResponse.name',
      ),
      arguments: requireJsonString(
        json['arguments'],
        'FunctionCallOutputItemResponse.arguments',
      ),
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      namespace: json['namespace'] as String?,
      createdBy: json['created_by'] as String?,
      caller: json['caller'] != null
          ? ToolCallCaller.fromJson(json['caller'] as Map<String, dynamic>)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'function_call',
    if (id != null) 'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'name': name,
    'arguments': arguments,
    if (status != null) 'status': status!.toJson(),
    if (namespace != null) 'namespace': namespace,
    if (createdBy != null) 'created_by': createdBy,
    if (caller != null) 'caller': caller!.toJson(),
    if (async != null) 'async': async,
  };

  /// Converts to a [FunctionCallItem] for use as input.
  FunctionCallItem toFunctionCallItem() => FunctionCallItem(
    id: id,
    agent: agent,
    callId: callId,
    name: name,
    arguments: arguments,
    status: status,
    namespace: namespace,
    caller: caller,
    async: async,
  );

  /// Creates a copy with updated fields.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them.
  FunctionCallOutputItemResponse copyWith({
    Object? id = unsetCopyWithValue,
    Object? agent = unsetCopyWithValue,
    String? callId,
    String? name,
    String? arguments,
    Object? status = unsetCopyWithValue,
    Object? namespace = unsetCopyWithValue,
    Object? createdBy = unsetCopyWithValue,
    Object? caller = unsetCopyWithValue,
    Object? async = unsetCopyWithValue,
  }) => FunctionCallOutputItemResponse(
    id: identical(id, unsetCopyWithValue) ? this.id : id as String?,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    callId: callId ?? this.callId,
    name: name ?? this.name,
    arguments: arguments ?? this.arguments,
    status: status == unsetCopyWithValue ? this.status : status as ItemStatus?,
    namespace: namespace == unsetCopyWithValue
        ? this.namespace
        : namespace as String?,
    createdBy: createdBy == unsetCopyWithValue
        ? this.createdBy
        : createdBy as String?,
    caller: caller == unsetCopyWithValue
        ? this.caller
        : caller as ToolCallCaller?,
    async: async == unsetCopyWithValue ? this.async : async as bool?,
    wire: editResponsesWire(this, {
      if (!identical(id, unsetCopyWithValue)) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (callId != null) 'call_id',
      if (name != null) 'name',
      if (arguments != null) 'arguments',
      if (!identical(status, unsetCopyWithValue)) 'status',
      if (!identical(namespace, unsetCopyWithValue)) 'namespace',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
      if (!identical(caller, unsetCopyWithValue)) 'caller',
      if (!identical(async, unsetCopyWithValue)) 'async',
    }),
  );

  @override
  String toString() =>
      'FunctionCallOutputItemResponse(id: $id, agent: $agent, callId: $callId, name: $name, arguments: <redacted>, status: $status, namespace: $namespace, createdBy: $createdBy, caller: $caller, async: $async)';
}

/// A reasoning item returned by a reasoning model.
///
/// Use [toInput] to replay a completed returned item in typed Responses history.
/// Preserve the completed item's encrypted content rather than an unfinished
/// `response.output_item.added` snapshot.
@immutable
class ReasoningItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'reasoning';

  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The reasoning content that was generated.
  ///
  /// Contains a list of content parts that make up the reasoning.
  final List<Map<String, dynamic>>? content;

  /// The reasoning summary content.
  final List<ReasoningSummaryPart> summary;

  /// Opaque reasoning content returned for later replay, when available.
  final String? encryptedContent;

  /// Whether the optional encrypted-content key was supplied, including null.
  final bool hasEncryptedContent;

  /// The returned item status, when supplied.
  final ItemStatus? status;

  /// Creates a [ReasoningItem], retaining existing const construction.
  ///
  /// Caller-owned collections must not be mutated after construction. Parsed
  /// items and [copyWith] take immutable snapshots of their collections.
  const ReasoningItem({
    super.wire,
    required this.id,
    this.agent,
    this.content,
    required this.summary,
    this.encryptedContent,
    bool hasEncryptedContent = false,
    this.status,
  }) : hasEncryptedContent = hasEncryptedContent || encryptedContent != null;

  /// Creates a [ReasoningItem] from JSON.
  factory ReasoningItem.fromJson(Map<String, dynamic> json) {
    const context = 'ReasoningItem';
    requireJsonType(json, 'reasoning', context);
    final snapshot = snapshotResponsesJson(json, context);
    final rawSummary = snapshot['summary'];
    if (rawSummary is! List) {
      throw const FormatException('$context.summary: expected an array');
    }
    return ReasoningItem(
      id: requireJsonString(snapshot['id'], '$context.id'),
      agent: toolSearchJsonAgent(snapshot, context, nullable: true),
      content: _reasoningOutputContent(snapshot['content']),
      summary: List<ReasoningSummaryPart>.unmodifiable([
        for (var index = 0; index < rawSummary.length; index++)
          ReasoningSummaryPart.fromJson(
            requireJsonObject(rawSummary[index], '$context.summary[$index]'),
          ),
      ]),
      encryptedContent: optionalJsonString(
        snapshot,
        'encrypted_content',
        context,
        nullable: true,
      ),
      hasEncryptedContent: snapshot.containsKey('encrypted_content'),
      status: toolSearchOptionalStatus(snapshot, context),
      wire: ResponsesWireSnapshot(snapshot),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    if (content != null) 'content': content,
    'summary': summary.map((e) => e.toJson()).toList(),
    if (encryptedContent != null || hasEncryptedContent)
      'encrypted_content': encryptedContent,
    if (status != null) 'status': status!.toJson(),
  };

  /// Converts this returned item into independent, typed replay input.
  ReasoningInputItem toInput() {
    if (summary.any((part) => part is! ReasoningSummaryContent)) {
      throw const FormatException(
        'Unsupported reasoning summary part. Replay with ResponseInput.fromOutputItems.',
      );
    }
    return ReasoningInputItem.fromJson(_typedJson());
  }

  /// Copies every field, snapshotting collections; explicit null clears optional
  /// values. Clearing encrypted content retains an explicit null key; also set
  /// [hasEncryptedContent] to false to restore omission. The required summary
  /// cannot be cleared to null.
  ReasoningItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    Object? content = unsetCopyWithValue,
    List<ReasoningSummaryPart>? summary,
    Object? encryptedContent = unsetCopyWithValue,
    bool? hasEncryptedContent,
    Object? status = unsetCopyWithValue,
  }) => ReasoningItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    content: _reasoningOutputContent(
      identical(content, unsetCopyWithValue) ? this.content : content,
    ),
    summary: List<ReasoningSummaryPart>.unmodifiable(summary ?? this.summary),
    encryptedContent: identical(encryptedContent, unsetCopyWithValue)
        ? this.encryptedContent
        : encryptedContent as String?,
    hasEncryptedContent:
        hasEncryptedContent ??
        (!identical(encryptedContent, unsetCopyWithValue) ||
            this.hasEncryptedContent),
    status: identical(status, unsetCopyWithValue)
        ? this.status
        : status as ItemStatus?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(content, unsetCopyWithValue)) 'content',
      if (summary != null) 'summary',
      if (!identical(encryptedContent, unsetCopyWithValue) ||
          hasEncryptedContent != null)
        'encrypted_content',
      if (!identical(status, unsetCopyWithValue)) 'status',
    }),
  );

  @override
  String toString() =>
      'ReasoningItem(id: [${id.length} chars], agent: ${agent == null ? null : 'present'}, '
      'content: ${content == null ? null : '${content!.length} parts'}, '
      'summary: ${summary.length} parts, '
      'encryptedContent: ${encryptedContent == null ? null : '[${encryptedContent!.length} chars]'}, '
      'hasEncryptedContent: $hasEncryptedContent, '
      'status: $status)';
}

List<Map<String, dynamic>>? _reasoningOutputContent(Object? value) {
  if (value == null) return null;
  const context = 'ReasoningItem.content';
  if (value is! List) {
    throw const FormatException('$context: expected an array');
  }
  final snapshot = snapshotResponsesJson({'content': value}, context);
  final content = snapshot['content'] as List;
  return List<Map<String, dynamic>>.unmodifiable([
    for (var index = 0; index < content.length; index++)
      freezeJsonObject(requireJsonObject(content[index], '$context[$index]')),
  ]);
}

/// A part of the reasoning summary returned by the service.
sealed class ReasoningSummaryPart extends ResponsesWireData
    with ResponsesWireValue {
  const ReasoningSummaryPart({super.wire});

  /// Parses a known summary part or preserves an unfamiliar part as JSON.
  factory ReasoningSummaryPart.fromJson(Map<String, dynamic> json) =>
      switch (requireResponsesType(json, 'ReasoningSummaryPart')) {
        'summary_text' => ReasoningSummaryContent.fromJson(json),
        _ => UnknownReasoningSummaryPart.fromJson(json),
      };

  /// The content discriminator.
  String get type;
}

/// Content within a reasoning summary.
@immutable
class ReasoningSummaryContent extends ReasoningSummaryPart {
  /// The fixed content discriminator.
  @override
  String get type => 'summary_text';

  /// The summary text.
  final String text;

  /// Creates a [ReasoningSummaryContent].
  const ReasoningSummaryContent({super.wire, required this.text});

  /// Creates a [ReasoningSummaryContent] from JSON.
  factory ReasoningSummaryContent.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ReasoningSummaryContent');
    requireJsonType(json, 'summary_text', 'ReasoningSummaryContent');
    return ReasoningSummaryContent(
      text: requireJsonString(json['text'], 'ReasoningSummaryContent.text'),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {'type': type, 'text': text};

  /// Copies the summary without exposing its contents in diagnostics.
  ReasoningSummaryContent copyWith({String? text}) => ReasoningSummaryContent(
    text: text ?? this.text,
    wire: editResponsesWire(this, {if (text != null) 'text'}),
  );

  @override
  String toString() => 'ReasoningSummaryContent(text: [${text.length} chars])';
}

/// A compaction item emitted by `responses.compact`.
@immutable
class CompactionOutputItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// Encrypted compaction payload.
  final String encryptedContent;

  /// The identifier of the actor that created the item.
  final String? createdBy;

  /// Creates a [CompactionOutputItem].
  const CompactionOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.encryptedContent,
    this.createdBy,
  });

  /// Creates a [CompactionOutputItem] from JSON.
  factory CompactionOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CompactionOutputItem');
    return CompactionOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      encryptedContent: json['encrypted_content'] as String,
      createdBy: json['created_by'] as String?,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'compaction');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'encrypted_content': encryptedContent,
    if (createdBy != null) 'created_by': createdBy,
  };

  @override
  String toString() =>
      'CompactionOutputItem(id: $id, agent: $agent, encryptedContent: ${encryptedContent.length} chars, createdBy: $createdBy)';
}

// ============================================================
// Built-in Tool Output Items
// ============================================================

/// A web search call output item.
///
/// Returned when the model uses the [WebSearchTool].
@immutable
class WebSearchCallOutputItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'web_search_call';

  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// Web search status, including searching and failed states.
  ///
  /// May be null for legacy or partial responses.
  final WebSearchCallStatus? status;

  /// The action performed by the web search tool, when supplied.
  final WebSearchAction? action;

  /// Results included with `web_search_call.results`.
  ///
  /// Constructor lists are caller-owned for const compatibility and must not be
  /// mutated after construction. JSON parsing returns an unmodifiable list.
  final List<WebSearchResult>? results;

  /// Whether a null results value was explicitly supplied.
  final bool sendNullResults;

  /// Creates a [WebSearchCallOutputItem].
  const WebSearchCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    this.status,
    this.action,
    this.results,
    this.sendNullResults = false,
  });

  /// Creates a [WebSearchCallOutputItem] from JSON.
  factory WebSearchCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'WebSearchCallOutputItem');
    const context = 'WebSearchCallOutputItem';
    requireJsonType(json, 'web_search_call', context);
    final agent = json['agent'] == null
        ? null
        : requireJsonObject(json['agent'], '$context.agent');
    final rawResults = json['results'];
    if (rawResults != null && rawResults is! List) {
      throw const FormatException('$context.results: expected an array');
    }
    return WebSearchCallOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      agent: agent == null
          ? null
          : AgentTag(
              agentName: requireJsonString(
                agent['agent_name'],
                '$context.agent.agent_name',
              ),
            ),
      status: json['status'] != null
          ? WebSearchCallStatus.fromJson(
              requireJsonString(json['status'], '$context.status'),
            )
          : null,
      sendNullResults: rawResults == null && json.containsKey('results'),
      results: rawResults is List
          ? List.unmodifiable([
              for (var i = 0; i < rawResults.length; i++)
                WebSearchResult.fromJson(
                  requireJsonObject(rawResults[i], '$context.results[$i]'),
                  context: '$context.results[$i]',
                ),
            ])
          : null,
      action: json.containsKey('action')
          ? WebSearchAction.fromJson(
              requireJsonObject(json['action'], '$context.action'),
              context: '$context.action',
            )
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    if (status != null) 'status': status!.toJson(),
    if (action != null) 'action': action!.toJson(),
    if (results != null || sendNullResults)
      'results': results?.map((e) => e.toJson()).toList(),
  };

  /// Converts to request input while preserving every web-search call field.
  WebSearchCallItem toWebSearchCallItem() => WebSearchCallItem(
    id: id,
    agent: agent,
    status: status,
    action: action,
    results: results,
    sendNullResults: sendNullResults,
  );

  /// Copies every field; explicit null clears an optional value.
  WebSearchCallOutputItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    Object? status = unsetCopyWithValue,
    Object? action = unsetCopyWithValue,
    Object? results = unsetCopyWithValue,
  }) => WebSearchCallOutputItem(
    id: id ?? this.id,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    status: status == unsetCopyWithValue
        ? this.status
        : status as WebSearchCallStatus?,
    action: action == unsetCopyWithValue
        ? this.action
        : action as WebSearchAction?,
    sendNullResults: identical(results, unsetCopyWithValue) && sendNullResults,
    results: results == unsetCopyWithValue
        ? this.results
        : results as List<WebSearchResult>?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(status, unsetCopyWithValue)) 'status',
      if (!identical(action, unsetCopyWithValue)) 'action',
      if (!identical(results, unsetCopyWithValue)) 'results',
    }),
  );

  @override
  String toString() =>
      'WebSearchCallOutputItem(type: $type, id: $id, agent: $agent, status: $status, action: $action, results: ${results == null ? 'null' : '${results!.length} items'})';
}

/// A file search call output item.
///
/// Returned when the model uses the [FileSearchTool].
@immutable
class FileSearchCallOutputItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The search queries performed.
  final List<String>? queries;

  /// The search results.
  final List<Map<String, dynamic>>? results;

  /// Item status.
  final ItemStatus? status;

  /// Creates a [FileSearchCallOutputItem].
  const FileSearchCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    this.queries,
    this.results,
    this.status,
  });

  /// Creates a [FileSearchCallOutputItem] from JSON.
  factory FileSearchCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'FileSearchCallOutputItem');
    return FileSearchCallOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      queries: snapshotNullableResponsesList(
        (json['queries'] as List?)?.cast<String>(),
      ),
      results: snapshotNullableResponsesList(
        (json['results'] as List?)?.map((e) => e as Map<String, dynamic>),
      ),
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'file_search_call');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    if (queries != null) 'queries': queries,
    if (results != null) 'results': results,
    if (status != null) 'status': status!.toJson(),
  };

  @override
  String toString() =>
      'FileSearchCallOutputItem(id: $id, agent: $agent, queries: $queries, results: $results, status: $status)';
}

/// Output from a code interpreter execution.
///
/// See [CodeInterpreterLogsOutput] and [CodeInterpreterImageOutput].
sealed class CodeInterpreterOutput extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates a [CodeInterpreterOutput].
  const CodeInterpreterOutput({super.wire});

  /// Creates a [CodeInterpreterOutput] from JSON.
  factory CodeInterpreterOutput.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'CodeInterpreterOutput');
    return switch (type) {
      'logs' => CodeInterpreterLogsOutput.fromJson(json),
      'image' => CodeInterpreterImageOutput.fromJson(json),
      _ => UnknownCodeInterpreterOutput.fromJson(json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// Log output from code interpreter execution.
@immutable
class CodeInterpreterLogsOutput extends CodeInterpreterOutput {
  /// The log text output.
  final String logs;

  /// Creates a [CodeInterpreterLogsOutput].
  const CodeInterpreterLogsOutput({super.wire, required this.logs});

  /// Creates a [CodeInterpreterLogsOutput] from JSON.
  factory CodeInterpreterLogsOutput.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CodeInterpreterLogsOutput');
    return CodeInterpreterLogsOutput(
      logs: json['logs'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'logs');

  Map<String, dynamic> _typedJson() => {'logs': logs};

  @override
  String toString() => 'CodeInterpreterLogsOutput(logs: $logs)';
}

/// Image output from code interpreter execution.
@immutable
class CodeInterpreterImageOutput extends CodeInterpreterOutput {
  /// The URL of the generated image.
  final String url;

  /// Creates a [CodeInterpreterImageOutput].
  const CodeInterpreterImageOutput({super.wire, required this.url});

  /// Creates a [CodeInterpreterImageOutput] from JSON.
  factory CodeInterpreterImageOutput.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CodeInterpreterImageOutput');
    return CodeInterpreterImageOutput(
      url: json['url'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'image');

  Map<String, dynamic> _typedJson() => {'url': url};

  @override
  String toString() => 'CodeInterpreterImageOutput(url: $url)';
}

/// A code interpreter call output item.
///
/// Returned when the model uses the [CodeInterpreterTool].
@immutable
class CodeInterpreterCallOutputItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The ID of the container used to run the code.
  final String? containerId;

  /// The code that was executed.
  final String? code;

  /// The programming language (typically "python").
  final String? language;

  /// The execution outputs.
  final List<CodeInterpreterOutput>? outputs;

  /// Item status.
  final ItemStatus? status;

  /// Creates a [CodeInterpreterCallOutputItem].
  const CodeInterpreterCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    this.containerId,
    this.code,
    this.language,
    this.outputs,
    this.status,
  });

  /// Creates a [CodeInterpreterCallOutputItem] from JSON.
  factory CodeInterpreterCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CodeInterpreterCallOutputItem');
    return CodeInterpreterCallOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      containerId: json['container_id'] as String?,
      code: json['code'] as String?,
      language: json['language'] as String?,
      outputs: snapshotNullableResponsesList(
        (json['outputs'] as List?)?.map(
          (e) => CodeInterpreterOutput.fromJson(e as Map<String, dynamic>),
        ),
      ),
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'code_interpreter_call');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    if (containerId != null) 'container_id': containerId,
    if (code != null) 'code': code,
    if (language != null) 'language': language,
    if (outputs != null) 'outputs': outputs!.map((e) => e.toJson()).toList(),
    if (status != null) 'status': status!.toJson(),
  };

  @override
  String toString() =>
      'CodeInterpreterCallOutputItem(id: $id, agent: $agent, containerId: $containerId, code: $code, language: $language, outputs: $outputs, status: $status)';
}

/// A GA/beta image-generation call with exact status and optional failure details.
@immutable
class ImageGenerationCallOutputItem extends OutputItem {
  /// Creates the canonical required status/result fields, retaining const use.
  const ImageGenerationCallOutputItem({
    super.wire,
    required this.id,
    required this.status,
    required this.result,
    this.agent,
    this.prompt,
    this.revisedPrompt,
    this.error,
    this.size,
    this.quality,
    this.action,
    this.background,
    this.outputFormat,
    this.svgUsage,
  });

  /// Unique call identifier.
  final String id;

  /// Exact call status; failed and generating are distinct from generic item states.
  final ImageGenerationCallStatus status;

  /// Generated base64 data, or null when not available.
  final String? result;

  /// The beta multi-agent producer, when present.
  final AgentTag? agent;

  /// Legacy original prompt retained for compatible payloads.
  final String? prompt;

  /// Prompt after model rewriting, when supplied.
  final String? revisedPrompt;

  /// Optional nonnull failure details, including public moderation metadata.
  final ImageGenerationCallError? error;

  /// Generated dimensions, including custom size strings.
  final ImageSize? size;

  /// Generated image quality, when available.
  final ImageQuality? quality;

  /// The action used for image generation, when available.
  final String? action;

  /// The generated background setting.
  final ImageBackground? background;

  /// The generated image output format.
  final ImageOutputFormat? outputFormat;

  /// SVG author token usage, when provided.
  final SvgUsage? svgUsage;

  /// Parses the shared GA/beta contract, including required nullable result.
  factory ImageGenerationCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ImageGenerationCallOutputItem');
    requireJsonType(
      json,
      'image_generation_call',
      'ImageGenerationCallOutputItem',
    );
    if (!json.containsKey('result')) {
      throw const FormatException(
        'ImageGenerationCallOutputItem.result: missing required field',
      );
    }
    return ImageGenerationCallOutputItem(
      id: requireJsonString(json['id'], 'ImageGenerationCallOutputItem.id'),
      status: ImageGenerationCallStatus.fromJson(json['status']),
      result: optionalJsonString(
        json,
        'result',
        'ImageGenerationCallOutputItem',
        nullable: true,
      ),
      agent: json['agent'] == null
          ? null
          : AgentTag.fromJson(
              requireJsonObject(
                json['agent'],
                'ImageGenerationCallOutputItem.agent',
              ),
            ),
      prompt: optionalJsonString(
        json,
        'prompt',
        'ImageGenerationCallOutputItem',
        nullable: true,
      ),
      revisedPrompt: optionalJsonString(
        json,
        'revised_prompt',
        'ImageGenerationCallOutputItem',
        nullable: true,
      ),
      error: json.containsKey('error')
          ? ImageGenerationCallError.fromJson(
              requireJsonObject(
                json['error'],
                'ImageGenerationCallOutputItem.error',
              ),
            )
          : null,
      size: json['size'] == null
          ? null
          : ImageSize.fromJson(
              requireJsonString(
                json['size'],
                'ImageGenerationCallOutputItem.size',
              ),
            ),
      quality: json['quality'] == null
          ? null
          : ImageQuality.fromJson(
              requireJsonString(
                json['quality'],
                'ImageGenerationCallOutputItem.quality',
              ),
            ),
      action: optionalJsonString(
        json,
        'action',
        'ImageGenerationCallOutputItem',
        nullable: true,
      ),
      background: json['background'] == null
          ? null
          : ImageBackground.fromJson(
              requireJsonString(
                json['background'],
                'ImageGenerationCallOutputItem.background',
              ),
            ),
      outputFormat: json['output_format'] == null
          ? null
          : ImageOutputFormat.fromJson(
              requireJsonString(
                json['output_format'],
                'ImageGenerationCallOutputItem.outputFormat',
              ),
            ),
      svgUsage: json['svg_usage'] == null
          ? null
          : SvgUsage.fromJson(
              requireJsonObject(
                json['svg_usage'],
                'ImageGenerationCallOutputItem.svg_usage',
              ),
            ),
      wire: ResponsesWireSnapshot(json),
    );
  }
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'image_generation_call',
    'id': id,
    'status': status.toJson(),
    'result': result,
    if (agent != null) 'agent': agent!.toJson(),
    if (prompt != null) 'prompt': prompt,
    if (revisedPrompt != null) 'revised_prompt': revisedPrompt,
    if (error != null) 'error': error!.toJson(),
    if (size != null) 'size': size!.toJson(),
    if (quality != null) 'quality': quality!.toJson(),
    if (action != null) 'action': action,
    if (background != null) 'background': background!.toJson(),
    if (outputFormat != null) 'output_format': outputFormat!.toJson(),
    if (svgUsage != null) 'svg_usage': svgUsage!.toJson(),
  };

  /// Copies all fields, clearing nullable values explicitly.
  ImageGenerationCallOutputItem copyWith({
    String? id,
    ImageGenerationCallStatus? status,
    Object? result = unsetCopyWithValue,
    Object? agent = unsetCopyWithValue,
    Object? prompt = unsetCopyWithValue,
    Object? revisedPrompt = unsetCopyWithValue,
    Object? error = unsetCopyWithValue,
    Object? size = unsetCopyWithValue,
    Object? quality = unsetCopyWithValue,
    Object? action = unsetCopyWithValue,
    Object? background = unsetCopyWithValue,
    Object? outputFormat = unsetCopyWithValue,
    Object? svgUsage = unsetCopyWithValue,
  }) => ImageGenerationCallOutputItem(
    id: id ?? this.id,
    status: status ?? this.status,
    result: copyImageValue<String>(
      result,
      this.result,
      'ImageGenerationCallOutputItem.result',
    ),
    agent: copyImageValue<AgentTag>(
      agent,
      this.agent,
      'ImageGenerationCallOutputItem.agent',
    ),
    prompt: copyImageValue<String>(
      prompt,
      this.prompt,
      'ImageGenerationCallOutputItem.prompt',
    ),
    revisedPrompt: copyImageValue<String>(
      revisedPrompt,
      this.revisedPrompt,
      'ImageGenerationCallOutputItem.revisedPrompt',
    ),
    error: copyImageValue<ImageGenerationCallError>(
      error,
      this.error,
      'ImageGenerationCallOutputItem.error',
    ),
    size: copyImageValue<ImageSize>(
      size,
      this.size,
      'ImageGenerationCallOutputItem.size',
    ),
    quality: copyImageValue<ImageQuality>(
      quality,
      this.quality,
      'ImageGenerationCallOutputItem.quality',
    ),
    action: copyImageValue<String>(
      action,
      this.action,
      'ImageGenerationCallOutputItem.action',
    ),
    background: copyImageValue<ImageBackground>(
      background,
      this.background,
      'ImageGenerationCallOutputItem.background',
    ),
    outputFormat: copyImageValue<ImageOutputFormat>(
      outputFormat,
      this.outputFormat,
      'ImageGenerationCallOutputItem.outputFormat',
    ),
    svgUsage: copyImageValue<SvgUsage>(
      svgUsage,
      this.svgUsage,
      'ImageGenerationCallOutputItem.svgUsage',
    ),
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (status != null) 'status',
      if (!identical(result, unsetCopyWithValue)) 'result',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(prompt, unsetCopyWithValue)) 'prompt',
      if (!identical(revisedPrompt, unsetCopyWithValue)) 'revised_prompt',
      if (!identical(error, unsetCopyWithValue)) 'error',
      if (!identical(size, unsetCopyWithValue)) 'size',
      if (!identical(quality, unsetCopyWithValue)) 'quality',
      if (!identical(action, unsetCopyWithValue)) 'action',
      if (!identical(background, unsetCopyWithValue)) 'background',
      if (!identical(outputFormat, unsetCopyWithValue)) 'output_format',
      if (!identical(svgUsage, unsetCopyWithValue)) 'svg_usage',
    }),
  );
  @override
  String toString() =>
      'ImageGenerationCallOutputItem(id: $id, agent: $agent, prompt: ${imageIdentifierSummary(prompt)}, revisedPrompt: ${imageIdentifierSummary(revisedPrompt)}, result: ${imageIdentifierSummary(result)}, status: $status, error: $error, size: $size, quality: $quality, action: $action, background: $background, outputFormat: $outputFormat)';
}

/// A local shell call output item.
@immutable
class LocalShellCallOutputItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The local shell call ID.
  final String callId;

  /// Typed action payload to execute locally.
  final LocalShellExecAction action;

  /// Item status.
  final ItemStatus status;

  /// Creates a [LocalShellCallOutputItem].
  const LocalShellCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.action,
    required this.status,
  });

  /// Creates a [LocalShellCallOutputItem] from JSON.
  factory LocalShellCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'LocalShellCallOutputItem');
    return LocalShellCallOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String,
      status: ItemStatus.fromJson(json['status'] as String),
      action: LocalShellExecAction.fromJson(
        json['action'] as Map<String, dynamic>,
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'local_shell_call');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'action': action.toJson(),
    'status': status.toJson(),
  };

  @override
  String toString() =>
      'LocalShellCallOutputItem(id: $id, agent: $agent, callId: $callId, status: $status)';
}

/// Typed action for a local shell call.
///
/// Matches the OpenAPI `LocalShellExecAction` schema and the Python SDK's
/// `LocalShellCallAction`.
@immutable
class LocalShellExecAction extends ResponsesWireData with ResponsesWireValue {
  /// Commands to execute.
  final List<String> command;

  /// Environment variables for the command.
  final Map<String, String> env;

  /// Optional timeout in milliseconds.
  final int? timeoutMs;

  /// Optional working directory.
  final String? workingDirectory;

  /// Optional user to execute as.
  final String? user;

  /// Creates a [LocalShellExecAction].
  const LocalShellExecAction({
    super.wire,
    required this.command,
    this.env = const {},
    this.timeoutMs,
    this.workingDirectory,
    this.user,
  });

  /// Creates a [LocalShellExecAction] from JSON.
  factory LocalShellExecAction.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'LocalShellExecAction');
    if (requireResponsesType(json, 'LocalShellExecAction') != 'exec') {
      throw const UnsupportedResponsesDiscriminator('LocalShellExecAction');
    }
    return LocalShellExecAction(
      command: (json['command'] as List<dynamic>).cast<String>(),
      env: (json['env'] as Map<String, dynamic>).cast<String, String>(),
      timeoutMs: json['timeout_ms'] as int?,
      workingDirectory: json['working_directory'] as String?,
      user: json['user'] as String?,
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'exec');

  Map<String, dynamic> _typedJson() => {
    'command': command,
    'env': env,
    if (timeoutMs != null) 'timeout_ms': timeoutMs,
    if (workingDirectory != null) 'working_directory': workingDirectory,
    if (user != null) 'user': user,
  };

  @override
  String toString() =>
      'LocalShellExecAction(command: $command, env: $env, timeoutMs: $timeoutMs, workingDirectory: $workingDirectory, user: $user)';
}

/// A returned shell call with the exact resource contract.
@immutable
class ShellCallOutputItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'shell_call';

  /// Unique identifier.
  final String id;

  /// The beta agent that produced this item; provider null normalizes to omission.
  final AgentTag? agent;

  /// The shell call identifier.
  final String callId;

  /// Commands and execution limits returned by the service.
  final ShellCallAction action;

  /// The status of this shell item.
  final ItemStatus status;

  /// Returned environment. This required JSON key may be null.
  final ShellEnvironment? environment;

  /// Optional nullable execution context.
  final ToolCallCaller? caller;

  /// Optional creator identifier. Explicit JSON null is invalid.
  final String? createdBy;

  /// Creates a [ShellCallOutputItem].
  const ShellCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.action,
    required this.status,
    required this.environment,
    this.caller,
    this.createdBy,
  });

  /// Creates a [ShellCallOutputItem] from JSON.
  factory ShellCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ShellCallOutputItem');
    const context = 'ShellCallOutputItem';
    requireJsonType(json, 'shell_call', context);
    if (!json.containsKey('environment')) {
      throw const FormatException('$context.environment: required key missing');
    }
    return ShellCallOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      agent: shellJsonAgent(json, context),
      callId: requireJsonString(json['call_id'], '$context.call_id'),
      action: ShellCallAction.fromJson(
        requireJsonObject(json['action'], '$context.action'),
        context: '$context.action',
      ),
      status: ItemStatus.fromJson(
        requireJsonString(json['status'], '$context.status'),
      ),
      environment: json['environment'] == null
          ? null
          : ShellEnvironment.fromJson(
              requireJsonObject(json['environment'], '$context.environment'),
              context: '$context.environment',
            ),
      createdBy: optionalJsonString(json, 'created_by', context),
      caller: shellJsonCaller(json, context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'action': action.toJson(),
    'status': status.toJson(),
    'environment': environment?.toJson(),
    if (caller != null) 'caller': caller!.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  /// Creates a copy; explicit null clears nullable metadata.
  ShellCallOutputItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    String? callId,
    ShellCallAction? action,
    ItemStatus? status,
    Object? environment = unsetCopyWithValue,
    Object? caller = unsetCopyWithValue,
    Object? createdBy = unsetCopyWithValue,
  }) => ShellCallOutputItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    callId: callId ?? this.callId,
    action: action ?? this.action,
    status: status ?? this.status,
    environment: identical(environment, unsetCopyWithValue)
        ? this.environment
        : environment as ShellEnvironment?,
    caller: identical(caller, unsetCopyWithValue)
        ? this.caller
        : caller as ToolCallCaller?,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (callId != null) 'call_id',
      if (action != null) 'action',
      if (status != null) 'status',
      if (!identical(environment, unsetCopyWithValue)) 'environment',
      if (!identical(caller, unsetCopyWithValue)) 'caller',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
    }),
  );

  /// Converts to writable input, omitting returned-only creator metadata.
  ShellCallInputItem toShellCallInputItem() => ShellCallInputItem(
    id: id,
    agent: agent,
    callId: callId,
    action: action.toInput(),
    status: status,
    environment: environment?.toInput(),
    caller: caller,
  );

  @override
  String toString() =>
      'ShellCallOutputItem(id: $id, agent: ${agent == null ? 'null' : '[${agent!.agentName.length} chars]'}, callId: $callId, action: $action, status: $status, environment: $environment, caller: ${caller == null ? 'null' : caller.runtimeType}, createdBy: ${createdBy == null ? 'null' : '[${createdBy!.length} chars]'})';
}

/// Commands and limits on a returned shell call.
///
/// Constructor lists are caller-owned for const compatibility. Parsed commands
/// are unmodifiable. Both nullable limits are required JSON keys.
@immutable
class ShellCallAction extends ResponsesWireData with ResponsesWireValue {
  /// Ordered commands to execute.
  final List<String> commands;

  /// Required nullable wall-clock timeout in milliseconds.
  final int? timeoutMs;

  /// Required nullable maximum output length.
  final int? maxOutputLength;

  /// Creates a [ShellCallAction]. Pass null explicitly for unset limits.
  const ShellCallAction({
    super.wire,
    required this.commands,
    required this.timeoutMs,
    required this.maxOutputLength,
  });

  /// Creates a [ShellCallAction] from JSON.
  factory ShellCallAction.fromJson(
    Map<String, dynamic> source, {
    String context = 'ShellCallAction',
  }) {
    final json = snapshotResponsesJson(source, 'ShellCallAction');
    return ShellCallAction(
      commands: shellJsonList(
        json['commands'],
        '$context.commands',
        requireJsonString,
      ),
      timeoutMs: shellRequiredNullableInt(json, 'timeout_ms', context),
      maxOutputLength: shellRequiredNullableInt(
        json,
        'max_output_length',
        context,
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON, retaining both required nullable keys.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'commands': commands,
    'timeout_ms': timeoutMs,
    'max_output_length': maxOutputLength,
  };

  /// Converts to the writable optional-limit action shape.
  ShellCallActionInput toInput() => ShellCallActionInput(
    commands: commands,
    timeoutMs: timeoutMs,
    maxOutputLength: maxOutputLength,
  );

  /// Creates a copy; explicit null clears either nullable limit.
  ShellCallAction copyWith({
    List<String>? commands,
    Object? timeoutMs = unsetCopyWithValue,
    Object? maxOutputLength = unsetCopyWithValue,
  }) => ShellCallAction(
    commands: commands ?? this.commands,
    timeoutMs: identical(timeoutMs, unsetCopyWithValue)
        ? this.timeoutMs
        : timeoutMs as int?,
    maxOutputLength: identical(maxOutputLength, unsetCopyWithValue)
        ? this.maxOutputLength
        : maxOutputLength as int?,
    wire: editResponsesWire(this, {
      if (commands != null) 'commands',
      if (!identical(timeoutMs, unsetCopyWithValue)) 'timeout_ms',
      if (!identical(maxOutputLength, unsetCopyWithValue)) 'max_output_length',
    }),
  );
  @override
  String toString() =>
      'ShellCallAction(commands: ${commands.length} commands, timeoutMs: $timeoutMs, maxOutputLength: $maxOutputLength)';
}

/// Returned shell environment: [LocalShellEnvironment],
/// [ContainerReferenceEnvironment], or [UnknownShellEnvironment].
sealed class ShellEnvironment extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates a [ShellEnvironment].
  const ShellEnvironment({super.wire});

  /// A local returned environment, which has no skills.
  const factory ShellEnvironment.local() = LocalShellEnvironment;

  /// An existing container.
  const factory ShellEnvironment.containerReference({
    required String containerId,
  }) = ContainerReferenceEnvironment;

  /// Creates a [ShellEnvironment] from JSON.
  factory ShellEnvironment.fromJson(
    Map<String, dynamic> json, {
    String context = 'ShellEnvironment',
  }) {
    final type = requireJsonString(json['type'], '$context.type');
    return switch (type) {
      'local' => LocalShellEnvironment.fromJson(json, context: context),
      'container_reference' => ContainerReferenceEnvironment.fromJson(
        json,
        context: context,
      ),
      'container_auto' => throw FormatException(
        '$context.type: container_auto is not a returned shell environment',
      ),
      _ => UnknownShellEnvironment(type: type, rawJson: json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();

  /// Converts to the writable local/reference request environment shape.
  ShellToolEnvironment toInput();
}

/// A returned local environment; local skills belong only to request shapes.
@immutable
class LocalShellEnvironment extends ShellEnvironment {
  /// The fixed discriminator.
  String get type => 'local';

  /// Creates a [LocalShellEnvironment].
  const LocalShellEnvironment({super.wire});

  /// Creates a [LocalShellEnvironment] from JSON.
  factory LocalShellEnvironment.fromJson(
    Map<String, dynamic> source, {
    String context = 'LocalShellEnvironment',
  }) {
    final json = snapshotResponsesJson(source, 'LocalShellEnvironment');
    requireJsonType(json, 'local', context);
    return LocalShellEnvironment(wire: ResponsesWireSnapshot(json));
  }
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {'type': type};
  @override
  LocalShellToolEnvironment toInput() => LocalShellToolEnvironment();

  /// Creates a copy.
  LocalShellEnvironment copyWith() =>
      LocalShellEnvironment(wire: editResponsesWire(this, const {}));
  @override
  String toString() => 'LocalShellEnvironment()';
}

/// A returned reference to an existing container.
@immutable
class ContainerReferenceEnvironment extends ShellEnvironment {
  /// The fixed discriminator.
  String get type => 'container_reference';

  /// The container identifier.
  final String containerId;

  /// Creates a [ContainerReferenceEnvironment].
  const ContainerReferenceEnvironment({super.wire, required this.containerId});

  /// Creates a [ContainerReferenceEnvironment] from JSON.
  factory ContainerReferenceEnvironment.fromJson(
    Map<String, dynamic> source, {
    String context = 'ContainerReferenceEnvironment',
  }) {
    final json = snapshotResponsesJson(source, 'ContainerReferenceEnvironment');
    requireJsonType(json, 'container_reference', context);
    return ContainerReferenceEnvironment(
      containerId: requireJsonString(
        json['container_id'],
        '$context.container_id',
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'container_id': containerId,
  };
  @override
  ContainerReferenceShellToolEnvironment toInput() =>
      ContainerReferenceShellToolEnvironment(containerId: containerId);

  /// Creates a copy with a replacement container ID.
  ContainerReferenceEnvironment copyWith({String? containerId}) =>
      ContainerReferenceEnvironment(
        containerId: containerId ?? this.containerId,
        wire: editResponsesWire(this, {
          if (containerId != null) 'container_id',
        }),
      );
  @override
  String toString() =>
      'ContainerReferenceEnvironment(containerId: $containerId)';
}

/// A future returned shell environment with immutable JSON metadata.
@immutable
class UnknownShellEnvironment extends ShellEnvironment {
  /// The future discriminator.
  final String type;

  /// A recursively unmodifiable snapshot including the current discriminator.
  @override
  final Map<String, dynamic> rawJson;

  /// Creates an [UnknownShellEnvironment].
  UnknownShellEnvironment({
    required this.type,
    required Map<String, dynamic> rawJson,
  }) : rawJson = snapshotResponsesJson({
         ...rawJson,
         'type': type,
       }, 'UnknownShellEnvironment') {
    if (type == 'container_auto') {
      throw ArgumentError.value(
        type,
        'type',
        'container_auto is not a returned shell environment',
      );
    }
  }
  @override
  Map<String, dynamic> toJson() => {...rawJson, 'type': type};
  @override
  ShellToolEnvironment toInput() => ShellToolEnvironment.fromJson(toJson());

  /// Creates a copy with replaced metadata or discriminator.
  UnknownShellEnvironment copyWith({
    String? type,
    Map<String, dynamic>? rawJson,
  }) => UnknownShellEnvironment(
    type: type ?? this.type,
    rawJson: rawJson ?? this.rawJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownShellEnvironment &&
          type == other.type &&
          mapsDeepEqual(rawJson, other.rawJson);
  @override
  int get hashCode => Object.hash(type, mapDeepHashCode(rawJson));
  @override
  String toString() =>
      'UnknownShellEnvironment(type: $type, rawJson: ${rawJson.length} keys)';
}

/// A single returned shell output chunk.
@immutable
class ShellCallOutputContent extends ResponsesWireData with ResponsesWireValue {
  /// Captured standard output.
  final String stdout;

  /// Captured standard error.
  final String stderr;

  /// Exit or timeout outcome.
  final ShellCallOutcome outcome;

  /// Optional creator identifier; explicit JSON null is invalid.
  final String? createdBy;

  /// Creates a [ShellCallOutputContent].
  const ShellCallOutputContent({
    super.wire,
    required this.stdout,
    required this.stderr,
    required this.outcome,
    this.createdBy,
  });

  /// Creates a [ShellCallOutputContent] from JSON.
  factory ShellCallOutputContent.fromJson(
    Map<String, dynamic> source, {
    String context = 'ShellCallOutputContent',
  }) {
    final json = snapshotResponsesJson(source, 'ShellCallOutputContent');
    return ShellCallOutputContent(
      stdout: requireJsonString(json['stdout'], '$context.stdout'),
      stderr: requireJsonString(json['stderr'], '$context.stderr'),
      outcome: ShellCallOutcome.fromJson(
        requireJsonObject(json['outcome'], '$context.outcome'),
        context: '$context.outcome',
      ),
      createdBy: optionalJsonString(json, 'created_by', context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'stdout': stdout,
    'stderr': stderr,
    'outcome': outcome.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  /// Converts to writable content, omitting returned-only creator metadata.
  ShellCallOutputContentInput toInput() => ShellCallOutputContentInput(
    stdout: stdout,
    stderr: stderr,
    outcome: outcome,
  );

  /// Creates a copy; explicit null clears the creator identifier.
  ShellCallOutputContent copyWith({
    String? stdout,
    String? stderr,
    ShellCallOutcome? outcome,
    Object? createdBy = unsetCopyWithValue,
  }) => ShellCallOutputContent(
    stdout: stdout ?? this.stdout,
    stderr: stderr ?? this.stderr,
    outcome: outcome ?? this.outcome,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    wire: editResponsesWire(this, {
      if (stdout != null) 'stdout',
      if (stderr != null) 'stderr',
      if (outcome != null) 'outcome',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
    }),
  );
  @override
  String toString() =>
      'ShellCallOutputContent(stdout: ${stdout.length} chars, stderr: ${stderr.length} chars, outcome: $outcome, createdBy: ${createdBy == null ? 'null' : '[${createdBy!.length} chars]'})';
}

/// Shell outcome: [ShellCallExitOutcome], [ShellCallTimeoutOutcome],
/// or [UnknownShellCallOutcome].
sealed class ShellCallOutcome extends ResponsesWireData
    with ResponsesWireValue {
  /// Creates a [ShellCallOutcome].
  const ShellCallOutcome({super.wire});

  /// A normal exit with the process code.
  const factory ShellCallOutcome.exit({required int exitCode}) =
      ShellCallExitOutcome;

  /// A timeout.
  const factory ShellCallOutcome.timeout() = ShellCallTimeoutOutcome;

  /// Creates a [ShellCallOutcome] from JSON.
  factory ShellCallOutcome.fromJson(
    Map<String, dynamic> json, {
    String context = 'ShellCallOutcome',
  }) {
    final type = requireJsonString(json['type'], '$context.type');
    return switch (type) {
      'exit' => ShellCallExitOutcome.fromJson(json, context: context),
      'timeout' => ShellCallTimeoutOutcome.fromJson(json, context: context),
      _ => UnknownShellCallOutcome(type: type, rawJson: json),
    };
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson();
}

/// A completed command with its required exit code.
@immutable
class ShellCallExitOutcome extends ShellCallOutcome {
  /// The fixed discriminator.
  String get type => 'exit';

  /// Process exit code.
  final int exitCode;

  /// Creates a [ShellCallExitOutcome].
  const ShellCallExitOutcome({super.wire, required this.exitCode});

  /// Creates a [ShellCallExitOutcome] from JSON.
  factory ShellCallExitOutcome.fromJson(
    Map<String, dynamic> source, {
    String context = 'ShellCallExitOutcome',
  }) {
    final json = snapshotResponsesJson(source, 'ShellCallExitOutcome');
    requireJsonType(json, 'exit', context);
    return ShellCallExitOutcome(
      exitCode: requireJsonInt(json['exit_code'], '$context.exit_code'),
      wire: ResponsesWireSnapshot(json),
    );
  }
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {'type': type, 'exit_code': exitCode};

  /// Creates a copy with a replacement exit code.
  ShellCallExitOutcome copyWith({int? exitCode}) => ShellCallExitOutcome(
    exitCode: exitCode ?? this.exitCode,
    wire: editResponsesWire(this, {if (exitCode != null) 'exit_code'}),
  );
  @override
  String toString() => 'ShellCallExitOutcome(exitCode: $exitCode)';
}

/// A command exceeding its configured time limit.
@immutable
class ShellCallTimeoutOutcome extends ShellCallOutcome {
  /// The fixed discriminator.
  String get type => 'timeout';

  /// Creates a [ShellCallTimeoutOutcome].
  const ShellCallTimeoutOutcome({super.wire});

  /// Creates a [ShellCallTimeoutOutcome] from JSON.
  factory ShellCallTimeoutOutcome.fromJson(
    Map<String, dynamic> source, {
    String context = 'ShellCallTimeoutOutcome',
  }) {
    final json = snapshotResponsesJson(source, 'ShellCallTimeoutOutcome');
    requireJsonType(json, 'timeout', context);
    return ShellCallTimeoutOutcome(wire: ResponsesWireSnapshot(json));
  }
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {'type': type};

  /// Creates a copy.
  ShellCallTimeoutOutcome copyWith() =>
      ShellCallTimeoutOutcome(wire: editResponsesWire(this, const {}));
  @override
  String toString() => 'ShellCallTimeoutOutcome()';
}

/// A future shell outcome with recursively immutable raw metadata.
@immutable
class UnknownShellCallOutcome extends ShellCallOutcome {
  /// The future discriminator.
  final String type;

  /// A recursively unmodifiable JSON snapshot including the discriminator.
  @override
  final Map<String, dynamic> rawJson;

  /// Creates an [UnknownShellCallOutcome].
  UnknownShellCallOutcome({
    required this.type,
    required Map<String, dynamic> rawJson,
  }) : rawJson = snapshotResponsesJson({
         ...rawJson,
         'type': type,
       }, 'UnknownShellCallOutcome');
  @override
  Map<String, dynamic> toJson() => {...rawJson, 'type': type};

  /// Creates a copy with replaced discriminator or metadata.
  UnknownShellCallOutcome copyWith({
    String? type,
    Map<String, dynamic>? rawJson,
  }) => UnknownShellCallOutcome(
    type: type ?? this.type,
    rawJson: rawJson ?? this.rawJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownShellCallOutcome &&
          type == other.type &&
          mapsDeepEqual(rawJson, other.rawJson);
  @override
  int get hashCode => Object.hash(type, mapDeepHashCode(rawJson));
  @override
  String toString() =>
      'UnknownShellCallOutcome(type: $type, rawJson: ${rawJson.length} keys)';
}

/// A returned shell result with the exact resource contract.
@immutable
class ShellCallOutputResultItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'shell_call_output';

  /// Unique identifier.
  final String id;

  /// The beta agent that produced this item; provider null normalizes to omission.
  final AgentTag? agent;

  /// The shell call identifier.
  final String callId;

  /// The status of this shell item.
  final ItemStatus status;

  /// Returned output chunks. Constructor lists are caller-owned for const compatibility; parsed lists are unmodifiable.
  final List<ShellCallOutputContent> output;

  /// Output limit. This required JSON key may be null.
  final int? maxOutputLength;

  /// Optional nullable execution context.
  final ToolCallCaller? caller;

  /// Optional creator identifier. Explicit JSON null is invalid.
  final String? createdBy;

  /// Creates a [ShellCallOutputResultItem].
  const ShellCallOutputResultItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.status,
    required this.output,
    required this.maxOutputLength,
    this.caller,
    this.createdBy,
  });

  /// Creates a [ShellCallOutputResultItem] from JSON.
  factory ShellCallOutputResultItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ShellCallOutputResultItem');
    const context = 'ShellCallOutputResultItem';
    requireJsonType(json, 'shell_call_output', context);
    return ShellCallOutputResultItem(
      id: requireJsonString(json['id'], '$context.id'),
      agent: shellJsonAgent(json, context),
      callId: requireJsonString(json['call_id'], '$context.call_id'),
      status: ItemStatus.fromJson(
        requireJsonString(json['status'], '$context.status'),
      ),
      output: shellJsonList(
        json['output'],
        '$context.output',
        (value, path) => ShellCallOutputContent.fromJson(
          requireJsonObject(value, path),
          context: path,
        ),
      ),
      maxOutputLength: shellRequiredNullableInt(
        json,
        'max_output_length',
        context,
      ),
      createdBy: optionalJsonString(json, 'created_by', context),
      caller: shellJsonCaller(json, context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'status': status.toJson(),
    'output': output.map((chunk) => chunk.toJson()).toList(),
    'max_output_length': maxOutputLength,
    if (caller != null) 'caller': caller!.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  /// Creates a copy; explicit null clears nullable metadata.
  ShellCallOutputResultItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    String? callId,
    ItemStatus? status,
    List<ShellCallOutputContent>? output,
    Object? maxOutputLength = unsetCopyWithValue,
    Object? caller = unsetCopyWithValue,
    Object? createdBy = unsetCopyWithValue,
  }) => ShellCallOutputResultItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    callId: callId ?? this.callId,
    status: status ?? this.status,
    output: output ?? this.output,
    maxOutputLength: identical(maxOutputLength, unsetCopyWithValue)
        ? this.maxOutputLength
        : maxOutputLength as int?,
    caller: identical(caller, unsetCopyWithValue)
        ? this.caller
        : caller as ToolCallCaller?,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (callId != null) 'call_id',
      if (status != null) 'status',
      if (output != null) 'output',
      if (!identical(maxOutputLength, unsetCopyWithValue)) 'max_output_length',
      if (!identical(caller, unsetCopyWithValue)) 'caller',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
    }),
  );

  /// Converts to writable input, omitting returned-only creator metadata.
  ShellCallOutputInputItem toShellCallOutputInputItem() =>
      ShellCallOutputInputItem(
        id: id,
        agent: agent,
        callId: callId,
        status: status,
        output: List<ShellCallOutputContentInput>.unmodifiable(
          output.map((chunk) => chunk.toInput()),
        ),
        maxOutputLength: maxOutputLength,
        caller: caller,
      );

  @override
  String toString() =>
      'ShellCallOutputResultItem(id: $id, agent: ${agent == null ? 'null' : '[${agent!.agentName.length} chars]'}, callId: $callId, status: $status, output: ${output.length} chunks, maxOutputLength: $maxOutputLength, caller: ${caller == null ? 'null' : caller.runtimeType}, createdBy: ${createdBy == null ? 'null' : '[${createdBy!.length} chars]'})';
}

/// A local shell call output result item.
@immutable
class LocalShellCallOutputResultItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The local shell call ID.
  final String? callId;

  /// The serialized local shell output payload.
  final String output;

  /// The status of the local shell call output.
  final ItemStatus? status;

  /// Creates a [LocalShellCallOutputResultItem].
  const LocalShellCallOutputResultItem({
    super.wire,
    required this.id,
    this.agent,
    required this.output,
    this.callId,
    this.status,
  });

  /// Creates a [LocalShellCallOutputResultItem] from JSON.
  factory LocalShellCallOutputResultItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(
      source,
      'LocalShellCallOutputResultItem',
    );
    return LocalShellCallOutputResultItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String?,
      output: json['output'] as String,
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'local_shell_call_output');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    if (callId != null) 'call_id': callId,
    'output': output,
    if (status != null) 'status': status!.toJson(),
  };

  @override
  String toString() =>
      'LocalShellCallOutputResultItem(id: $id, agent: $agent, callId: $callId, status: $status)';
}

/// A status reported by an MCP call.
enum McpCallStatus {
  /// Fallback for an unrecognized returned status; the raw string is not kept.
  unknown('unknown'),

  /// The call is in progress.
  inProgress('in_progress'),

  /// The server is executing the call.
  calling('calling'),

  /// The call completed.
  completed('completed'),

  /// The call did not complete.
  incomplete('incomplete'),

  /// The call failed.
  failed('failed');

  /// Serialized value, including the local fallback sentinel.
  final String value;
  const McpCallStatus(this.value);

  /// Parses a native value, returning [unknown] for future status strings.
  static McpCallStatus fromJson(String value) =>
      McpCallStatus.values.firstWhere(
        (status) => status.value == value,
        orElse: () => McpCallStatus.unknown,
      );

  /// Returns the native value.
  String toJson() => value;
}

/// An error returned by an MCP call.
///
/// Known variants are [McpProtocolError], [McpToolExecutionError] and
/// [McpHttpError]. Future error types use [UnknownMcpCallError], preserving their
/// raw JSON. Malformed known variants still fail validation.
sealed class McpCallError extends ResponsesWireData with ResponsesWireValue {
  /// Creates an error.
  const McpCallError({super.wire});

  /// Parses a native MCP error.
  factory McpCallError.fromJson(Map<String, dynamic> json) {
    final type = requireJsonString(json['type'], 'McpCallError.type');
    return switch (type) {
      'mcp_protocol_error' => McpProtocolError.fromJson(json),
      'mcp_tool_execution_error' => McpToolExecutionError.fromJson(json),
      'http_error' => McpHttpError.fromJson(json),
      _ => UnknownMcpCallError.fromJson(json),
    };
  }

  /// Serializes the error.
  @override
  Map<String, dynamic> toJson();
}

/// A future MCP error with an immutable, lossless JSON snapshot.
@immutable
final class UnknownMcpCallError extends McpCallError {
  /// Creates a future error, validating its discriminator and JSON payload.
  factory UnknownMcpCallError({required Map<String, dynamic> rawJson}) =>
      UnknownMcpCallError.fromJson(rawJson);

  const UnknownMcpCallError._(this.rawJson);

  /// Parses a future error without accepting malformed known variants.
  factory UnknownMcpCallError.fromJson(Map<String, dynamic> json) {
    const context = 'UnknownMcpCallError';
    final type = requireJsonString(json['type'], '$context.type');
    if (type.isEmpty ||
        type == 'mcp_protocol_error' ||
        type == 'mcp_tool_execution_error' ||
        type == 'http_error') {
      throw const FormatException(
        '$context.type: expected an unrecognized nonempty type',
      );
    }
    return UnknownMcpCallError._(snapshotResponsesJson(json, context));
  }

  /// The original future discriminator, preserved verbatim.
  String get type => rawJson['type'] as String;

  /// Recursively immutable JSON, including the discriminator and future fields.
  @override
  final Map<String, dynamic> rawJson;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  /// Copies raw metadata, with the typed [type] taking precedence over its key.
  /// Omitted [type] retains this error's discriminator.
  UnknownMcpCallError copyWith({String? type, Map<String, dynamic>? rawJson}) =>
      UnknownMcpCallError(
        rawJson: {...(rawJson ?? this.rawJson), 'type': type ?? this.type},
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnknownMcpCallError && mapsDeepEqual(rawJson, other.rawJson);

  @override
  int get hashCode => mapDeepHashCode(rawJson);

  @override
  String toString() =>
      'UnknownMcpCallError(type: [REDACTED], rawJson: ${rawJson.length} entries)';
}

Object? _requiredMcpValue(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) throw FormatException('Missing MCP field: $key');
  return toolSearchReturnedArguments({'arguments': json[key]}, 'MCP.$key');
}

Object? _optionalMcpValue(Object? value) =>
    toolSearchReturnedArguments({'arguments': value}, 'MCP');

/// An MCP protocol error.
@immutable
class McpProtocolError extends McpCallError {
  /// The native `code` field.
  final int code;

  /// The native `message` field.
  final String message;

  /// Creates a [McpProtocolError].
  const McpProtocolError({
    super.wire,
    required this.code,
    required this.message,
  });

  /// Parses native JSON.
  factory McpProtocolError.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpProtocolError');
    const context = 'McpProtocolError';
    requireJsonType(json, 'mcp_protocol_error', context);

    return McpProtocolError(
      code: requireJsonInt(json['code'], '$context.code'),
      message: requireJsonString(json['message'], '$context.message'),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_protocol_error',
    'code': code,
    'message': message,
  };

  /// Copies this value with updated fields.
  McpProtocolError copyWith({int? code, String? message}) => McpProtocolError(
    code: code ?? this.code,
    message: message ?? this.message,
    wire: editResponsesWire(this, {
      if (code != null) 'code',
      if (message != null) 'message',
    }),
  );
  @override
  String toString() => 'McpProtocolError(code: $code)';
}

/// An HTTP error from an MCP server.
@immutable
class McpHttpError extends McpCallError {
  /// The native `code` field.
  final int code;

  /// The native `message` field.
  final String message;

  /// Creates a [McpHttpError].
  const McpHttpError({super.wire, required this.code, required this.message});

  /// Parses native JSON.
  factory McpHttpError.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpHttpError');
    const context = 'McpHttpError';
    requireJsonType(json, 'http_error', context);

    return McpHttpError(
      code: requireJsonInt(json['code'], '$context.code'),
      message: requireJsonString(json['message'], '$context.message'),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'http_error',
    'code': code,
    'message': message,
  };

  /// Copies this value with updated fields.
  McpHttpError copyWith({int? code, String? message}) => McpHttpError(
    code: code ?? this.code,
    message: message ?? this.message,
    wire: editResponsesWire(this, {
      if (code != null) 'code',
      if (message != null) 'message',
    }),
  );
  @override
  String toString() => 'McpHttpError(code: $code)';
}

/// An MCP tool execution error.
@immutable
class McpToolExecutionError extends McpCallError {
  /// The native `content` field.
  final Object? content;

  /// Creates a [McpToolExecutionError].
  /// Caller-owned collections must not be mutated after construction.
  /// Parsed JSON is an unmodifiable snapshot.
  const McpToolExecutionError({super.wire, required this.content});

  /// Parses native JSON.
  factory McpToolExecutionError.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpToolExecutionError');
    const context = 'McpToolExecutionError';
    requireJsonType(json, 'mcp_tool_execution_error', context);

    return McpToolExecutionError(
      content: _requiredMcpValue(json, 'content'),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_tool_execution_error',
    'content': content,
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpToolExecutionError copyWith({Object? content = unsetCopyWithValue}) =>
      McpToolExecutionError(
        content: content == unsetCopyWithValue ? this.content : content,
        wire: editResponsesWire(this, {
          if (!identical(content, unsetCopyWithValue)) 'content',
        }),
      );
  @override
  String toString() => 'McpToolExecutionError(hasContent: ${content != null})';
}

/// An MCP call returned by the Responses API.
@immutable
class McpCallOutputItem extends OutputItem {
  /// The native `id` field.
  final String id;

  /// The native `arguments` field.
  final String arguments;

  /// The native `name` field.
  final String name;

  /// The native `server_label` field.
  final String serverLabel;

  /// The native `agent` field.
  final AgentTag? agent;

  /// The native `approval_request_id` field.
  final String? approvalRequestId;

  /// The native `error` field.
  final McpCallError? error;

  /// The native `output` field.
  final String? output;

  /// The native `status` field.
  final McpCallStatus? status;

  /// Creates a [McpCallOutputItem].
  const McpCallOutputItem({
    super.wire,
    required this.id,
    required this.arguments,
    required this.name,
    required this.serverLabel,
    this.agent,
    this.approvalRequestId,
    this.error,
    this.output,
    this.status,
  });

  /// Parses native JSON.
  factory McpCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpCallOutputItem');
    const context = 'McpCallOutputItem';
    requireJsonType(json, 'mcp_call', context);

    return McpCallOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      arguments: requireJsonString(json['arguments'], '$context.arguments'),
      name: requireJsonString(json['name'], '$context.name'),
      serverLabel: requireJsonString(
        json['server_label'],
        '$context.server_label',
      ),
      agent: toolSearchJsonAgent(json, context, nullable: true),
      approvalRequestId: optionalJsonString(
        json,
        'approval_request_id',
        context,
        nullable: true,
      ),
      error: json['error'] == null
          ? null
          : McpCallError.fromJson(
              requireJsonObject(json['error'], '$context.error'),
            ),
      output: optionalJsonString(json, 'output', context, nullable: true),
      status: json['status'] == null
          ? null
          : McpCallStatus.fromJson(
              requireJsonString(json['status'], '$context.status'),
            ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_call',
    'id': id,
    'arguments': arguments,
    'name': name,
    'server_label': serverLabel,
    if (agent != null) 'agent': agent!.toJson(),
    if (approvalRequestId != null) 'approval_request_id': approvalRequestId,
    if (error != null) 'error': error!.toJson(),
    if (output != null) 'output': output,
    if (status != null) 'status': status!.toJson(),
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpCallOutputItem copyWith({
    String? id,
    String? arguments,
    String? name,
    String? serverLabel,
    Object? agent = unsetCopyWithValue,
    Object? approvalRequestId = unsetCopyWithValue,
    Object? error = unsetCopyWithValue,
    Object? output = unsetCopyWithValue,
    Object? status = unsetCopyWithValue,
  }) => McpCallOutputItem(
    id: id ?? this.id,
    arguments: arguments ?? this.arguments,
    name: name ?? this.name,
    serverLabel: serverLabel ?? this.serverLabel,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    approvalRequestId: approvalRequestId == unsetCopyWithValue
        ? this.approvalRequestId
        : approvalRequestId as String?,
    error: error == unsetCopyWithValue ? this.error : error as McpCallError?,
    output: output == unsetCopyWithValue ? this.output : output as String?,
    status: status == unsetCopyWithValue
        ? this.status
        : status as McpCallStatus?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (arguments != null) 'arguments',
      if (name != null) 'name',
      if (serverLabel != null) 'server_label',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(approvalRequestId, unsetCopyWithValue))
        'approval_request_id',
      if (!identical(error, unsetCopyWithValue)) 'error',
      if (!identical(output, unsetCopyWithValue)) 'output',
      if (!identical(status, unsetCopyWithValue)) 'status',
    }),
  );
  @override
  String toString() =>
      'McpCallOutputItem(status: $status, hasError: ${error != null})';
}

/// A discovered MCP tool and its input schema.
@immutable
class McpToolDescriptor extends ResponsesWireData with ResponsesWireValue {
  /// The native `name` field.
  final String name;

  /// The native `input_schema` field.
  final Object? inputSchema;

  /// The native `annotations` field.
  final Object? annotations;

  /// The native `description` field.
  final String? description;

  /// Creates a [McpToolDescriptor].
  /// Caller-owned collections must not be mutated after construction.
  /// Parsed JSON is an unmodifiable snapshot.
  const McpToolDescriptor({
    super.wire,
    required this.name,
    required this.inputSchema,
    this.annotations,
    this.description,
  });

  /// Parses native JSON.
  factory McpToolDescriptor.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpToolDescriptor');
    const context = 'McpToolDescriptor';

    return McpToolDescriptor(
      name: requireJsonString(json['name'], '$context.name'),
      inputSchema: _requiredMcpValue(json, 'input_schema'),
      annotations: _optionalMcpValue(json['annotations']),
      description: optionalJsonString(
        json,
        'description',
        context,
        nullable: true,
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'name': name,
    'input_schema': inputSchema,
    if (annotations != null) 'annotations': annotations,
    if (description != null) 'description': description,
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpToolDescriptor copyWith({
    String? name,
    Object? inputSchema = unsetCopyWithValue,
    Object? annotations = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
  }) => McpToolDescriptor(
    name: name ?? this.name,
    inputSchema: inputSchema == unsetCopyWithValue
        ? this.inputSchema
        : inputSchema,
    annotations: annotations == unsetCopyWithValue
        ? this.annotations
        : annotations,
    description: description == unsetCopyWithValue
        ? this.description
        : description as String?,
    wire: editResponsesWire(this, {
      if (name != null) 'name',
      if (!identical(inputSchema, unsetCopyWithValue)) 'input_schema',
      if (!identical(annotations, unsetCopyWithValue)) 'annotations',
      if (!identical(description, unsetCopyWithValue)) 'description',
    }),
  );
  @override
  String toString() =>
      'McpToolDescriptor(hasDescription: ${description != null})';
}

/// A discovered list of MCP tools.
@immutable
class McpListToolsOutputItem extends OutputItem {
  /// The native `id` field.
  final String id;

  /// The native `server_label` field.
  final String serverLabel;

  /// The native `tools` field.
  final List<McpToolDescriptor> tools;

  /// The native `agent` field.
  final AgentTag? agent;

  /// The native `error` field.
  final String? error;

  /// Creates a [McpListToolsOutputItem].
  /// Caller-owned collections must not be mutated after construction.
  /// Parsed JSON is an unmodifiable snapshot.
  const McpListToolsOutputItem({
    super.wire,
    required this.id,
    required this.serverLabel,
    required this.tools,
    this.agent,
    this.error,
  });

  /// Parses native JSON.
  factory McpListToolsOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpListToolsOutputItem');
    const context = 'McpListToolsOutputItem';
    requireJsonType(json, 'mcp_list_tools', context);
    final rawTools = json['tools'];
    if (rawTools is! List) {
      throw const FormatException('$context.tools: expected an array');
    }
    return McpListToolsOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      serverLabel: requireJsonString(
        json['server_label'],
        '$context.server_label',
      ),
      tools: List<McpToolDescriptor>.unmodifiable(
        rawTools.map(
          (e) => McpToolDescriptor.fromJson(
            requireJsonObject(e, '$context.tools'),
          ),
        ),
      ),
      agent: toolSearchJsonAgent(json, context, nullable: true),
      error: optionalJsonString(json, 'error', context, nullable: true),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_list_tools',
    'id': id,
    'server_label': serverLabel,
    'tools': tools.map((e) => e.toJson()).toList(),
    if (agent != null) 'agent': agent!.toJson(),
    if (error != null) 'error': error,
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpListToolsOutputItem copyWith({
    String? id,
    String? serverLabel,
    List<McpToolDescriptor>? tools,
    Object? agent = unsetCopyWithValue,
    Object? error = unsetCopyWithValue,
  }) => McpListToolsOutputItem(
    id: id ?? this.id,
    serverLabel: serverLabel ?? this.serverLabel,
    tools: tools ?? this.tools,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    error: error == unsetCopyWithValue ? this.error : error as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (serverLabel != null) 'server_label',
      if (tools != null) 'tools',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(error, unsetCopyWithValue)) 'error',
    }),
  );
  @override
  String toString() =>
      'McpListToolsOutputItem(toolCount: ${tools.length}, hasError: ${error != null})';
}

/// A provider request for approval of an MCP tool call.
@immutable
class McpApprovalRequestOutputItem extends OutputItem {
  /// The native `id` field.
  final String id;

  /// The native `arguments` field.
  final String arguments;

  /// The native `name` field.
  final String name;

  /// The native `server_label` field.
  final String serverLabel;

  /// The native `agent` field.
  final AgentTag? agent;

  /// Creates a [McpApprovalRequestOutputItem].
  const McpApprovalRequestOutputItem({
    super.wire,
    required this.id,
    required this.arguments,
    required this.name,
    required this.serverLabel,
    this.agent,
  });

  /// Parses native JSON.
  factory McpApprovalRequestOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpApprovalRequestOutputItem');
    const context = 'McpApprovalRequestOutputItem';
    requireJsonType(json, 'mcp_approval_request', context);

    return McpApprovalRequestOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      arguments: requireJsonString(json['arguments'], '$context.arguments'),
      name: requireJsonString(json['name'], '$context.name'),
      serverLabel: requireJsonString(
        json['server_label'],
        '$context.server_label',
      ),
      agent: toolSearchJsonAgent(json, context, nullable: true),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_approval_request',
    'id': id,
    'arguments': arguments,
    'name': name,
    'server_label': serverLabel,
    if (agent != null) 'agent': agent!.toJson(),
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpApprovalRequestOutputItem copyWith({
    String? id,
    String? arguments,
    String? name,
    String? serverLabel,
    Object? agent = unsetCopyWithValue,
  }) => McpApprovalRequestOutputItem(
    id: id ?? this.id,
    arguments: arguments ?? this.arguments,
    name: name ?? this.name,
    serverLabel: serverLabel ?? this.serverLabel,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (arguments != null) 'arguments',
      if (name != null) 'name',
      if (serverLabel != null) 'server_label',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
    }),
  );
  @override
  String toString() => 'McpApprovalRequestOutputItem(pending: true)';
}

/// A provider echo of an MCP approval decision.
@immutable
class McpApprovalResponseOutputItem extends OutputItem {
  /// The native `id` field.
  final String id;

  /// The native `approval_request_id` field.
  final String approvalRequestId;

  /// The native `approve` field.
  final bool approve;

  /// The native `agent` field.
  final AgentTag? agent;

  /// The native `reason` field.
  final String? reason;

  /// Creates a [McpApprovalResponseOutputItem].
  const McpApprovalResponseOutputItem({
    super.wire,
    required this.id,
    required this.approvalRequestId,
    required this.approve,
    this.agent,
    this.reason,
  });

  /// Parses native JSON.
  factory McpApprovalResponseOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'McpApprovalResponseOutputItem');
    const context = 'McpApprovalResponseOutputItem';
    requireJsonType(json, 'mcp_approval_response', context);
    final approve = json['approve'];
    if (approve is! bool) {
      throw const FormatException('$context.approve: expected a boolean');
    }
    return McpApprovalResponseOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      approvalRequestId: requireJsonString(
        json['approval_request_id'],
        '$context.approval_request_id',
      ),
      approve: approve,
      agent: toolSearchJsonAgent(json, context, nullable: true),
      reason: optionalJsonString(json, 'reason', context, nullable: true),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Serializes native JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'mcp_approval_response',
    'id': id,
    'approval_request_id': approvalRequestId,
    'approve': approve,
    if (agent != null) 'agent': agent!.toJson(),
    if (reason != null) 'reason': reason,
  };

  /// Copies this value; nullable fields can be explicitly cleared.
  McpApprovalResponseOutputItem copyWith({
    String? id,
    String? approvalRequestId,
    bool? approve,
    Object? agent = unsetCopyWithValue,
    Object? reason = unsetCopyWithValue,
  }) => McpApprovalResponseOutputItem(
    id: id ?? this.id,
    approvalRequestId: approvalRequestId ?? this.approvalRequestId,
    approve: approve ?? this.approve,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    reason: reason == unsetCopyWithValue ? this.reason : reason as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (approvalRequestId != null) 'approval_request_id',
      if (approve != null) 'approve',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(reason, unsetCopyWithValue)) 'reason',
    }),
  );
  @override
  String toString() => 'McpApprovalResponseOutputItem(approved: $approve)';
}

/// A tool search call output item.
@immutable
class ToolSearchCallOutputItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'tool_search_call';

  /// Unique identifier.
  final String id;

  /// The producing agent on the beta multi-agent protocol.
  final AgentTag? agent;

  /// The search call identifier; returned items always serialize its key.
  final String? callId;

  /// The server or client execution type.
  final ToolSearchExecutionType execution;

  /// Search arguments. Returned arguments can be any JSON value.
  final Object? arguments;

  /// The item status.
  final ItemStatus status;

  /// The actor that created this item, when provided.
  final String? createdBy;

  /// Creates a [ToolSearchCallOutputItem].
  ///
  /// Const construction retains caller-owned collections. Do not mutate them
  /// while this value is used as a map key or set member. Parsed collections
  /// are recursively unmodifiable snapshots.
  const ToolSearchCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.execution,
    required this.arguments,
    required this.status,
    this.createdBy,
  });

  /// Creates a [ToolSearchCallOutputItem] from contextual tool-search JSON.
  factory ToolSearchCallOutputItem.fromJson(Map<String, dynamic> source) {
    const context = 'ToolSearchCallOutputItem';
    requireJsonType(source, 'tool_search_call', context);
    final arguments = toolSearchReturnedArguments(source, context);
    final json = snapshotResponsesJson(source, 'ToolSearchCallOutputItem');
    return ToolSearchCallOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      agent: toolSearchJsonAgent(json, context),
      callId: toolSearchRequiredCallId(json, context),
      execution: ToolSearchExecutionType.fromJson(
        requireJsonString(json['execution'], '$context.execution'),
      ),
      arguments: arguments,
      status: ItemStatus.fromJson(
        requireJsonString(json['status'], '$context.status'),
      ),
      createdBy: optionalJsonString(json, 'created_by', context),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'execution': execution.toJson(),
    'arguments': arguments,
    'status': status.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  /// Creates a copy with nullable fields explicitly clearable.
  ToolSearchCallOutputItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    Object? callId = unsetCopyWithValue,
    ToolSearchExecutionType? execution,
    Object? arguments = unsetCopyWithValue,
    ItemStatus? status,
    Object? createdBy = unsetCopyWithValue,
  }) => ToolSearchCallOutputItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    callId: identical(callId, unsetCopyWithValue)
        ? this.callId
        : callId as String?,
    execution: execution ?? this.execution,
    arguments: identical(arguments, unsetCopyWithValue)
        ? this.arguments
        : arguments,
    status: status ?? this.status,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(callId, unsetCopyWithValue)) 'call_id',
      if (execution != null) 'execution',
      if (!identical(arguments, unsetCopyWithValue)) 'arguments',
      if (status != null) 'status',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
    }),
  );

  @override
  String toString() =>
      'ToolSearchCallOutputItem(id: $id, agent: ${toolSearchActorSummary(agent?.agentName)}, callId: $callId, execution: $execution, arguments: ${toolSearchArgumentsSummary(arguments)}, status: $status, createdBy: ${toolSearchActorSummary(createdBy)})';
}

/// A tool search output item containing discovered tools.
@immutable
class ToolSearchOutputItem extends OutputItem {
  /// The fixed item discriminator.
  String get type => 'tool_search_output';

  /// Unique identifier.
  final String id;

  /// The producing agent on the beta multi-agent protocol.
  final AgentTag? agent;

  /// The search call identifier; returned items always serialize its key.
  final String? callId;

  /// The server or client execution type.
  final ToolSearchExecutionType execution;

  /// The complete discovered tool definitions, including empty results.
  final List<ResponseTool> tools;

  /// The item status.
  final FunctionCallOutputStatus status;

  /// The actor that created this item, when provided.
  final String? createdBy;

  /// Creates a [ToolSearchOutputItem].
  ///
  /// Const construction retains caller-owned collections. Do not mutate them
  /// while this value is used as a map key or set member. Parsed collections
  /// are recursively unmodifiable snapshots.
  const ToolSearchOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.execution,
    required this.tools,
    required this.status,
    this.createdBy,
  });

  /// Creates a [ToolSearchOutputItem] from contextual tool-search JSON.
  factory ToolSearchOutputItem.fromJson(Map<String, dynamic> source) {
    const context = 'ToolSearchOutputItem';
    requireJsonType(source, 'tool_search_output', context);
    final id = requireJsonString(source['id'], '$context.id');
    final agent = toolSearchJsonAgent(source, context);
    final callId = toolSearchRequiredCallId(source, context);
    final execution = ToolSearchExecutionType.fromJson(
      requireJsonString(source['execution'], '$context.execution'),
    );
    final status = FunctionCallOutputStatus.fromJson(
      requireJsonString(source['status'], '$context.status'),
    );
    final createdBy = optionalJsonString(source, 'created_by', context);
    final tools = toolSearchJsonTools(source['tools'], '$context.tools');
    final json = snapshotResponsesJson(source, context);
    return ToolSearchOutputItem(
      id: id,
      agent: agent,
      callId: callId,
      execution: execution,
      status: status,
      createdBy: createdBy,
      tools: tools,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': type,
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'execution': execution.toJson(),
    'tools': tools.map((tool) => tool.toToolSearchOutputJson()).toList(),
    'status': status.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  /// Creates a copy with nullable fields explicitly clearable.
  ToolSearchOutputItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    Object? callId = unsetCopyWithValue,
    ToolSearchExecutionType? execution,
    List<ResponseTool>? tools,
    FunctionCallOutputStatus? status,
    Object? createdBy = unsetCopyWithValue,
  }) => ToolSearchOutputItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    callId: identical(callId, unsetCopyWithValue)
        ? this.callId
        : callId as String?,
    execution: execution ?? this.execution,
    tools: tools ?? this.tools,
    status: status ?? this.status,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (!identical(callId, unsetCopyWithValue)) 'call_id',
      if (execution != null) 'execution',
      if (tools != null) 'tools',
      if (status != null) 'status',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
    }),
  );

  @override
  String toString() =>
      'ToolSearchOutputItem(id: $id, agent: ${toolSearchActorSummary(agent?.agentName)}, callId: $callId, execution: $execution, tools: ${tools.length} items, status: $status, createdBy: ${toolSearchActorSummary(createdBy)})';
}

/// A computer use tool call output item.
@immutable
class ComputerCallOutputItem extends OutputItem {
  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The call ID for this computer call.
  final String callId;

  /// The action to perform (legacy singular format).
  final ComputerAction? action;

  /// The actions to perform (batched format).
  final List<ComputerAction>? actions;

  /// Pending safety checks.
  final List<Map<String, dynamic>>? pendingSafetyChecks;

  /// Item status.
  final ItemStatus? status;

  /// The identifier of the actor that created the item.
  final String? createdBy;

  /// Creates a [ComputerCallOutputItem].
  const ComputerCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    this.action,
    this.actions,
    this.pendingSafetyChecks,
    this.status,
    this.createdBy,
  });

  /// Creates a [ComputerCallOutputItem] from JSON.
  factory ComputerCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ComputerCallOutputItem');
    final id = json['id'] as String;
    final callId = json['call_id'] as String;
    final status = json['status'] as String?;
    final createdBy = json['created_by'] as String?;
    final agent = json['agent'] != null
        ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
        : null;
    final safetyChecks = snapshotNullableResponsesList(
      (json['pending_safety_checks'] as List?)?.map(
        (e) => e as Map<String, dynamic>,
      ),
    );
    final rawActions = json['actions'];
    if (rawActions != null && rawActions is! List) {
      throw const FormatException(
        'ComputerCallOutputItem.actions: expected a list',
      );
    }
    final actions = decodeResponsesChildren(
      [if (json['action'] != null) json['action'], ...?rawActions as List?],
      (value) => ComputerAction.fromJson(
        requireJsonObject(value, 'ComputerCallOutputItem action'),
      ),
    );
    final hasAction = json['action'] != null;
    return ComputerCallOutputItem(
      id: id,
      agent: agent,
      callId: callId,
      action: hasAction ? actions.first : null,
      actions: rawActions == null
          ? null
          : List.unmodifiable(hasAction ? actions.skip(1) : actions),
      pendingSafetyChecks: safetyChecks,
      status: status == null ? null : ItemStatus.fromJson(status),
      createdBy: createdBy,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'computer_call');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    if (action != null) 'action': action!.toJson(),
    if (actions != null) 'actions': actions!.map((e) => e.toJson()).toList(),
    if (pendingSafetyChecks != null)
      'pending_safety_checks': pendingSafetyChecks,
    if (status != null) 'status': status!.toJson(),
    if (createdBy != null) 'created_by': createdBy,
  };

  @override
  String toString() =>
      'ComputerCallOutputItem(id: $id, agent: $agent, callId: $callId, action: $action, actions: $actions, status: $status, createdBy: $createdBy)';
}

/// A custom tool call item.
@immutable
class CustomToolCallItem extends OutputItem {
  /// The fixed discriminator for this call item.
  String get type => 'custom_tool_call';

  /// Unique identifier, if assigned by the service.
  final String? id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The call ID for this custom tool call.
  final String callId;

  /// The name of the custom tool being called.
  final String name;

  /// The input for the custom tool call generated by the model.
  final String input;

  /// The input parsed as a JSON map.
  ///
  /// Throws [FormatException] if [input] is not valid JSON or does not
  /// decode to a JSON object.
  Map<String, dynamic> get inputMap {
    final decoded = jsonDecode(input);
    if (decoded is! Map) {
      throw const FormatException(
        'CustomToolCallItem.input must be a JSON object',
      );
    }
    return decoded.cast<String, dynamic>();
  }

  /// The namespace of the custom tool being called.
  final String? namespace;

  /// Item status.
  final ItemStatus? status;

  /// The identifier of the actor that created the item.
  final String? createdBy;

  /// The execution context that produced this tool call.
  final ToolCallCaller? caller;

  /// Whether this call may finish after the model continues working.
  ///
  /// Omitted for calls whose execution mode was not supplied.
  final bool? async;

  /// Creates a [CustomToolCallItem].
  const CustomToolCallItem({
    super.wire,
    this.id,
    this.agent,
    required this.callId,
    required this.name,
    required this.input,
    this.namespace,
    this.status,
    this.createdBy,
    this.caller,
    this.async,
  });

  /// Creates a [CustomToolCallItem] from JSON.
  factory CustomToolCallItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CustomToolCallItem');
    requireJsonType(json, 'custom_tool_call', 'CustomToolCallItem');
    return CustomToolCallItem(
      async: optionalJsonBool(json, 'async', 'CustomToolCallItem'),
      id: optionalJsonString(json, 'id', 'CustomToolCallItem'),
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: requireJsonString(json['call_id'], 'CustomToolCallItem.call_id'),
      name: requireJsonString(json['name'], 'CustomToolCallItem.name'),
      input: requireJsonString(json['input'], 'CustomToolCallItem.input'),
      namespace: json['namespace'] as String?,
      status: json['status'] != null
          ? ItemStatus.fromJson(json['status'] as String)
          : null,
      createdBy: json['created_by'] as String?,
      caller: json['caller'] != null
          ? ToolCallCaller.fromJson(json['caller'] as Map<String, dynamic>)
          : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'type': 'custom_tool_call',
    if (id != null) 'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'name': name,
    'input': input,
    if (namespace != null) 'namespace': namespace,
    if (status != null) 'status': status!.toJson(),
    if (createdBy != null) 'created_by': createdBy,
    if (caller != null) 'caller': caller!.toJson(),
    if (async != null) 'async': async,
  };

  /// Converts this call to its supported input/replay shape.
  ///
  /// Output-only [status] and [createdBy] are not part of that input schema.
  CustomToolCallInputItem toCustomToolCallInputItem() =>
      CustomToolCallInputItem(
        id: id,
        agent: agent,
        callId: callId,
        name: name,
        input: input,
        namespace: namespace,
        caller: caller,
        async: async,
      );

  /// Creates a copy with updated fields.
  ///
  /// Nullable fields can be explicitly set to `null` to clear them.
  CustomToolCallItem copyWith({
    Object? id = unsetCopyWithValue,
    Object? agent = unsetCopyWithValue,
    String? callId,
    String? name,
    String? input,
    Object? namespace = unsetCopyWithValue,
    Object? status = unsetCopyWithValue,
    Object? createdBy = unsetCopyWithValue,
    Object? caller = unsetCopyWithValue,
    Object? async = unsetCopyWithValue,
  }) => CustomToolCallItem(
    id: identical(id, unsetCopyWithValue) ? this.id : id as String?,
    agent: agent == unsetCopyWithValue ? this.agent : agent as AgentTag?,
    callId: callId ?? this.callId,
    name: name ?? this.name,
    input: input ?? this.input,
    namespace: namespace == unsetCopyWithValue
        ? this.namespace
        : namespace as String?,
    status: status == unsetCopyWithValue ? this.status : status as ItemStatus?,
    createdBy: createdBy == unsetCopyWithValue
        ? this.createdBy
        : createdBy as String?,
    caller: caller == unsetCopyWithValue
        ? this.caller
        : caller as ToolCallCaller?,
    async: async == unsetCopyWithValue ? this.async : async as bool?,
    wire: editResponsesWire(this, {
      if (!identical(id, unsetCopyWithValue)) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (callId != null) 'call_id',
      if (name != null) 'name',
      if (input != null) 'input',
      if (!identical(namespace, unsetCopyWithValue)) 'namespace',
      if (!identical(status, unsetCopyWithValue)) 'status',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
      if (!identical(caller, unsetCopyWithValue)) 'caller',
      if (!identical(async, unsetCopyWithValue)) 'async',
    }),
  );

  @override
  String toString() =>
      'CustomToolCallItem(id: $id, agent: $agent, callId: $callId, name: $name, input: <redacted>, namespace: $namespace, status: $status, createdBy: $createdBy, caller: $caller, async: $async)';
}

/// A custom tool call output item.
@immutable
class CustomToolCallOutputItem extends OutputItem {
  /// Fixed content or item discriminator.
  String get type => 'custom_tool_call_output';

  /// Unique identifier.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The call ID for this custom tool call output.
  final String callId;

  /// The output from the custom tool call.
  final FunctionCallOutput output;

  /// The status of the item.
  final FunctionCallOutputStatus? status;

  /// The identifier of the actor that created the item.
  final String? createdBy;

  /// The execution context that produced the tool call this output responds
  /// to.
  final ToolCallCaller? caller;

  /// Creates a [CustomToolCallOutputItem].
  const CustomToolCallOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.output,
    this.status,
    this.createdBy,
    this.caller,
  });

  /// Creates a [CustomToolCallOutputItem] from JSON.
  factory CustomToolCallOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'CustomToolCallOutputItem');
    final output = json['output'];
    if (output is! String && output is! List) {
      throw const FormatException(
        'CustomToolCallOutputItem.output: expected a string or array',
      );
    }
    const context = 'CustomToolCallOutputItem';
    requireJsonType(json, 'custom_tool_call_output', context);
    final agent = json['agent'];
    return CustomToolCallOutputItem(
      id: requireJsonString(json['id'], '$context.id'),
      agent: agent is Map<String, dynamic> && agent['agent_name'] is String
          ? AgentTag.fromJson(agent)
          : null,
      callId: requireJsonString(json['call_id'], '$context.call_id'),
      status: json['status'] is String
          ? FunctionCallOutputStatus.fromJson(json['status'] as String)
          : null,
      createdBy: json['created_by'] is String
          ? json['created_by'] as String
          : null,
      caller: _decodeCaller(json['caller'], output),
      output: FunctionCallOutput.fromJson(output),
      wire: ResponsesWireSnapshot(json),
    );
  }

  static ToolCallCaller? _decodeCaller(Object? caller, Object output) {
    if (caller == null) return null;
    try {
      return ToolCallCaller.fromJson(
        requireJsonObject(caller, 'CustomToolCallOutputItem.caller'),
      );
    } on UnsupportedResponsesDiscriminator {
      // Validate the required sibling before allowing an opaque item.
      FunctionCallOutput.fromJson(output);
      rethrow;
    }
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'custom_tool_call_output');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'output': output.toJson(),
    if (status != null) 'status': status!.toJson(),
    if (createdBy != null) 'created_by': createdBy,
    if (caller != null) 'caller': caller!.toJson(),
  };

  @override
  String toString() =>
      'CustomToolCallOutputItem(id: $id, agent: $agent, callId: $callId, output: [REDACTED], status: $status, createdBy: $createdBy, caller: $caller)';

  /// Replaces selected fields and preserves unedited response metadata.
  CustomToolCallOutputItem copyWith({
    String? id,
    Object? agent = unsetCopyWithValue,
    String? callId,
    FunctionCallOutput? output,
    Object? status = unsetCopyWithValue,
    Object? createdBy = unsetCopyWithValue,
    Object? caller = unsetCopyWithValue,
  }) => CustomToolCallOutputItem(
    id: id ?? this.id,
    agent: identical(agent, unsetCopyWithValue)
        ? this.agent
        : agent as AgentTag?,
    callId: callId ?? this.callId,
    output: output ?? this.output,
    status: identical(status, unsetCopyWithValue)
        ? this.status
        : status as FunctionCallOutputStatus?,
    createdBy: identical(createdBy, unsetCopyWithValue)
        ? this.createdBy
        : createdBy as String?,
    caller: identical(caller, unsetCopyWithValue)
        ? this.caller
        : caller as ToolCallCaller?,
    wire: editResponsesWire(this, {
      if (id != null) 'id',
      if (!identical(agent, unsetCopyWithValue)) 'agent',
      if (callId != null) 'call_id',
      if (output != null) 'output',
      if (!identical(status, unsetCopyWithValue)) 'status',
      if (!identical(createdBy, unsetCopyWithValue)) 'created_by',
      if (!identical(caller, unsetCopyWithValue)) 'caller',
    }),
  );
}

/// An additional tools output item.
///
/// Surfaces the additional tool definitions that were made available at this
/// point in the conversation.
@immutable
class AdditionalToolsOutputItem extends OutputItem {
  /// The unique ID of the additional tools item.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The role that provided the additional tools.
  final MessageRole role;

  /// The additional tool definitions made available at this item.
  final List<ResponseTool> tools;

  /// Creates an [AdditionalToolsOutputItem].
  const AdditionalToolsOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.role,
    required this.tools,
  });

  /// Creates an [AdditionalToolsOutputItem] from JSON.
  factory AdditionalToolsOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'AdditionalToolsOutputItem');
    return AdditionalToolsOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      role: MessageRole.fromJson(json['role'] as String),
      tools: decodeResponsesChildren(
        json['tools'] as List,
        (e) => ResponseTool.fromJson(
          requireJsonObject(e, 'AdditionalToolsOutputItem tool'),
        ),
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'additional_tools');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'role': role.toJson(),
    'tools': tools.map((e) => e.toToolSearchOutputJson()).toList(),
  };

  @override
  String toString() =>
      'AdditionalToolsOutputItem(id: $id, agent: $agent, role: $role, tools: $tools)';
}

/// Programmatic tool calling source code, as an output item.
///
/// Mirrors the `Program` schema.
@immutable
class ProgramOutputItemResponse extends OutputItem {
  /// The unique ID of the program item.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The stable call ID of the program item.
  final String callId;

  /// The JavaScript source executed by programmatic tool calling.
  final String code;

  /// Opaque program replay fingerprint that must be round-tripped.
  final String fingerprint;

  /// Creates a [ProgramOutputItemResponse].
  const ProgramOutputItemResponse({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.code,
    required this.fingerprint,
  });

  /// Creates a [ProgramOutputItemResponse] from JSON.
  factory ProgramOutputItemResponse.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ProgramOutputItemResponse');
    return ProgramOutputItemResponse(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String,
      code: json['code'] as String,
      fingerprint: json['fingerprint'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'program');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'code': code,
    'fingerprint': fingerprint,
  };

  @override
  String toString() =>
      'ProgramOutputItemResponse(id: $id, agent: $agent, callId: $callId, code: $code, fingerprint: $fingerprint)';
}

/// The result of a programmatic tool calling execution, as an output item.
///
/// Mirrors the `ProgramOutput` schema.
@immutable
class ProgramOutputResultItem extends OutputItem {
  /// The unique ID of the program output item.
  final String id;

  /// The agent that produced this item.
  ///
  /// Only populated on the beta multi-agent protocol
  /// (`OpenAI-Beta: responses_multi_agent=v1`).
  final AgentTag? agent;

  /// The call ID of the program item.
  final String callId;

  /// The result produced by the program item.
  final String result;

  /// The terminal status of the program output item.
  final ProgramOutputStatus status;

  /// Creates a [ProgramOutputResultItem].
  const ProgramOutputResultItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.result,
    required this.status,
  });

  /// Creates a [ProgramOutputResultItem] from JSON.
  factory ProgramOutputResultItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ProgramOutputResultItem');
    return ProgramOutputResultItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String,
      result: json['result'] as String,
      status: ProgramOutputStatus.fromJson(json['status'] as String),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'program_output');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'result': result,
    'status': status.toJson(),
  };

  @override
  String toString() =>
      'ProgramOutputResultItem(id: $id, agent: $agent, callId: $callId, result: $result, status: $status)';
}

/// A message routed between agents, as an output item.
///
/// This belongs to the beta multi-agent protocol
/// (`OpenAI-Beta: responses_multi_agent=v1`). Mirrors the `BetaAgentMessage`
/// schema.
@immutable
class AgentMessageOutputItem extends OutputItem {
  /// The unique ID of the agent message.
  final String id;

  /// The agent that produced this item.
  final AgentTag? agent;

  /// The sending agent identity.
  final String author;

  /// The destination agent identity.
  final String recipient;

  /// Encrypted content sent between agents.
  final List<OutputContent> content;

  /// Creates an [AgentMessageOutputItem].
  const AgentMessageOutputItem({
    super.wire,
    required this.id,
    this.agent,
    required this.author,
    required this.recipient,
    required this.content,
  });

  /// Creates an [AgentMessageOutputItem] from JSON.
  factory AgentMessageOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'AgentMessageOutputItem');
    return AgentMessageOutputItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      author: json['author'] as String,
      recipient: json['recipient'] as String,
      content: List.unmodifiable(
        (json['content'] as List).map(
          (e) => OutputContent.fromJson(e as Map<String, dynamic>),
        ),
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'agent_message');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'author': author,
    'recipient': recipient,
    'content': content.map((e) => e.toJson()).toList(),
  };

  @override
  String toString() =>
      'AgentMessageOutputItem(id: $id, agent: $agent, author: $author, recipient: $recipient, content: $content)';
}

/// A multi-agent action call, as an output item.
///
/// This belongs to the beta multi-agent protocol
/// (`OpenAI-Beta: responses_multi_agent=v1`). Mirrors the `BetaMultiAgentCall`
/// schema.
@immutable
class MultiAgentCallOutputItemResponse extends OutputItem {
  /// The unique ID of the multi-agent call item.
  final String id;

  /// The agent that produced this item.
  final AgentTag? agent;

  /// The unique ID linking this call to its output.
  final String callId;

  /// The multi-agent action to execute.
  final MultiAgentAction action;

  /// The JSON string of arguments generated for the action.
  final String arguments;

  /// Creates a [MultiAgentCallOutputItemResponse].
  const MultiAgentCallOutputItemResponse({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.action,
    required this.arguments,
  });

  /// Creates a [MultiAgentCallOutputItemResponse] from JSON.
  factory MultiAgentCallOutputItemResponse.fromJson(
    Map<String, dynamic> source,
  ) {
    final json = snapshotResponsesJson(
      source,
      'MultiAgentCallOutputItemResponse',
    );
    return MultiAgentCallOutputItemResponse(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String,
      action: MultiAgentAction.fromJson(json['action'] as String),
      arguments: json['arguments'] as String,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'multi_agent_call');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'action': action.toJson(),
    'arguments': arguments,
  };

  @override
  String toString() =>
      'MultiAgentCallOutputItemResponse(id: $id, agent: $agent, callId: $callId, action: $action, arguments: $arguments)';
}

/// The output of a multi-agent action call, as an output item.
///
/// This belongs to the beta multi-agent protocol
/// (`OpenAI-Beta: responses_multi_agent=v1`). Mirrors the
/// `BetaMultiAgentCallOutput` schema.
@immutable
class MultiAgentCallOutputResultItem extends OutputItem {
  /// The unique ID of the multi-agent call output item.
  final String id;

  /// The agent that produced this item.
  final AgentTag? agent;

  /// The unique ID of the multi-agent call.
  final String callId;

  /// The multi-agent action that produced this result.
  final MultiAgentAction action;

  /// Text output returned by the multi-agent action.
  final List<OutputTextContent> output;

  /// Creates a [MultiAgentCallOutputResultItem].
  const MultiAgentCallOutputResultItem({
    super.wire,
    required this.id,
    this.agent,
    required this.callId,
    required this.action,
    required this.output,
  });

  /// Creates a [MultiAgentCallOutputResultItem] from JSON.
  factory MultiAgentCallOutputResultItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(
      source,
      'MultiAgentCallOutputResultItem',
    );
    return MultiAgentCallOutputResultItem(
      id: json['id'] as String,
      agent: json['agent'] != null
          ? AgentTag.fromJson(json['agent'] as Map<String, dynamic>)
          : null,
      callId: json['call_id'] as String,
      action: MultiAgentAction.fromJson(json['action'] as String),
      output: List.unmodifiable(
        (json['output'] as List).map(
          (e) => OutputTextContent.fromJson(e as Map<String, dynamic>),
        ),
      ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, _typedJson, type: 'multi_agent_call_output');

  Map<String, dynamic> _typedJson() => {
    'id': id,
    if (agent != null) 'agent': agent!.toJson(),
    'call_id': callId,
    'action': action.toJson(),
    'output': output.map((e) => e.toJson()).toList(),
  };

  @override
  String toString() =>
      'MultiAgentCallOutputResultItem(id: $id, agent: $agent, callId: $callId, action: $action, output: $output)';
}

/// An opaque output item with a discriminator the SDK cannot interpret.
final class UnknownOutputItem extends OutputItem {
  /// Creates an opaque value from an original wire object.
  factory UnknownOutputItem.fromJson(Map<String, dynamic> json) {
    requireResponsesType(json, 'UnknownOutputItem');
    return UnknownOutputItem._(
      wire: ResponsesWireSnapshot(
        snapshotResponsesJson(json, 'UnknownOutputItem'),
      ),
    );
  }

  UnknownOutputItem._({super.wire});

  /// The original type discriminator.
  String get type => rawJson['type'] as String;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'UnknownOutputItem(${rawJson.length} keys)';
}

/// An opaque code interpreter output with a discriminator the SDK cannot interpret.
final class UnknownCodeInterpreterOutput extends CodeInterpreterOutput {
  /// Creates an opaque value from an original wire object.
  factory UnknownCodeInterpreterOutput.fromJson(Map<String, dynamic> json) {
    requireResponsesType(json, 'UnknownCodeInterpreterOutput');
    return UnknownCodeInterpreterOutput._(
      wire: ResponsesWireSnapshot(
        snapshotResponsesJson(json, 'UnknownCodeInterpreterOutput'),
      ),
    );
  }

  UnknownCodeInterpreterOutput._({super.wire});

  /// The original type discriminator.
  String get type => rawJson['type'] as String;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'UnknownCodeInterpreterOutput(${rawJson.length} keys)';
}

/// An opaque reasoning summary part with a discriminator the SDK cannot interpret.
final class UnknownReasoningSummaryPart extends ReasoningSummaryPart {
  /// Creates an opaque value from an original wire object.
  factory UnknownReasoningSummaryPart.fromJson(Map<String, dynamic> json) {
    requireResponsesType(json, 'UnknownReasoningSummaryPart');
    return UnknownReasoningSummaryPart._(
      wire: ResponsesWireSnapshot(
        snapshotResponsesJson(json, 'UnknownReasoningSummaryPart'),
      ),
    );
  }

  UnknownReasoningSummaryPart._({super.wire});

  /// The original type discriminator.
  @override
  String get type => rawJson['type'] as String;

  @override
  Map<String, dynamic> toJson() => {...rawJson};

  @override
  String toString() => 'UnknownReasoningSummaryPart(${rawJson.length} keys)';
}

/// A configuration change returned in response output or a streaming event.
@immutable
final class ConfigurationUpdateOutputItem extends OutputItem {
  const ConfigurationUpdateOutputItem._(this.update, {required super.wire});

  /// Stored configuration with the server-assigned ID.
  final ConfigurationUpdateItemResponse update;

  /// Parses the update while retaining unrecognized wire fields.
  factory ConfigurationUpdateOutputItem.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'ConfigurationUpdateOutputItem');
    return ConfigurationUpdateOutputItem._(
      ConfigurationUpdateItemResponse.fromJson(json),
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, update.toJson, type: 'configuration_update');
}

/// A function result in response output, separate from a model function call.
@immutable
final class FunctionResultOutputItem extends OutputItem {
  /// Fixed content or item discriminator.
  String get type => 'function_call_output';

  const FunctionResultOutputItem._(
    this.result,
    this.id,
    this.status,
    this.createdBy, {
    required super.wire,
  });

  /// Typed result, including text or multimodal output.
  final FunctionCallOutputItem result;

  /// Server-assigned item identifier.
  final String id;

  /// Server-reported completion status.
  final FunctionCallOutputStatus status;

  /// Actor that created this result.
  final String? createdBy;

  /// Parses the result while retaining unrecognized wire fields.
  factory FunctionResultOutputItem.fromJson(Map<String, dynamic> source) {
    const context = 'FunctionResultOutputItem';
    final json = snapshotResponsesJson(source, context);
    requireJsonType(json, 'function_call_output', context);
    final id = requireJsonString(json['id'], '$context.id');
    final status = FunctionCallOutputStatus.fromJson(
      requireJsonString(json['status'], '$context.status'),
    );
    if (json['output'] is! List && json['output'] is! String) {
      throw const FormatException('Expected function output');
    }
    return FunctionResultOutputItem._(
      FunctionCallOutputItem.fromJson(json),
      id,
      status,
      json['created_by'] is String ? json['created_by'] as String : null,
      wire: ResponsesWireSnapshot(json),
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      responsesWireJson(this, result.toJson, type: 'function_call_output');
}

/// A patch call or result returned by Responses.
@immutable
final class ApplyPatchOutputItem extends OutputItem {
  const ApplyPatchOutputItem._(this.item, {required super.wire});

  /// The validated call or result.
  final ApplyPatchItem item;

  /// Decodes the original item and preserves its complete wire object.
  factory ApplyPatchOutputItem.fromJson(Map<String, dynamic> json) {
    final item = ApplyPatchItem.fromJson(json, returned: true);
    return ApplyPatchOutputItem._(
      item,
      wire: ResponsesWireSnapshot(item.toJson()),
    );
  }

  @override
  Map<String, dynamic> toJson() => item.toJson();
}
