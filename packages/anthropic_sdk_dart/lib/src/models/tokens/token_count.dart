import 'package:meta/meta.dart';

import '../../utils/message_output_config.dart';
import '../beta/config/output_config.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import '../messages/compaction_config.dart';
import '../messages/context_management.dart';
import '../messages/input_message.dart';
import '../messages/message_create_request.dart';
import '../messages/message_options.dart';
import '../messages/thinking_config.dart';
import '../metadata/cache_control.dart';
import '../metadata/speed.dart';
import '../tools/built_in_tools.dart' show McpConnectorServer;
import '../tools/tool_choice.dart';
import '../tools/tool_definition.dart';

/// Request for counting tokens.
@immutable
class TokenCountRequest {
  /// The model to use for token counting.
  final String model;

  /// Input messages.
  final List<InputMessage> messages;

  /// System prompt.
  final SystemPrompt? system;

  /// Thinking configuration.
  final ThinkingConfig? thinking;

  /// Tool choice configuration.
  ///
  /// Controls how the model chooses tools. Use [ToolChoice.auto],
  /// [ToolChoice.any], [ToolChoice.tool], or [ToolChoice.none].
  final ToolChoice? toolChoice;

  /// Tools available to the model.
  ///
  /// Can include custom tools ([ToolDefinition.custom]) and built-in tools
  /// ([ToolDefinition.builtIn]).
  final List<ToolDefinition>? tools;

  /// Output behavior configuration (effort, structured output).
  final OutputConfig? outputConfig;

  /// Inference speed mode.
  final Speed? speed;

  /// Top-level cache control.
  ///
  /// Automatically applies a cache control marker to the last cacheable block
  /// in the request.
  final CacheControlEphemeral? cacheControl;

  /// Compaction parameters also accepted by the beta token counting API.
  ///
  /// The API counts the supplied conversation without running compaction.
  final CompactionConfig? compaction;

  /// Beta context editing or threshold compaction configuration.
  ///
  /// Use this field separately from [compaction].
  final ContextManagementConfig? contextManagement;

  /// Remote MCP servers the Messages API can connect to.
  ///
  /// Supply the connector beta header and reference servers in [tools] when
  /// using the current connector contract.
  final List<McpConnectorServer>? mcpServers;

  /// Enable beta continuation or supply a token for the previous turn.
  final Resumption? resumption;

  /// Linked billing beta. Select a user profile for customer billing.
  final BillingPolicy? billingPolicy;

  /// Creates a [TokenCountRequest].
  const TokenCountRequest({
    required this.model,
    this.resumption,
    this.billingPolicy,
    required this.messages,
    this.system,
    this.thinking,
    this.toolChoice,
    this.tools,
    this.outputConfig,
    this.speed,
    this.cacheControl,
    this.compaction,
    this.contextManagement,
    this.mcpServers,
  });

  /// Creates a [TokenCountRequest] from a [MessageCreateRequest].
  ///
  /// Copies the fields relevant to token counting: model, messages,
  /// system, thinking, toolChoice, tools, outputConfig, speed, and
  /// cacheControl, compaction, contextManagement, mcpServers, billingPolicy and resumption.
  factory TokenCountRequest.fromMessageCreateRequest(
    MessageCreateRequest request,
  ) {
    return TokenCountRequest(
      model: request.model,
      resumption: request.resumption,
      billingPolicy: request.billingPolicy,
      messages: request.messages,
      system: request.system,
      thinking: request.thinking,
      toolChoice: request.toolChoice,
      tools: request.tools,
      outputConfig: request.outputConfig,
      speed: request.speed,
      cacheControl: request.cacheControl,
      compaction: request.compaction,
      contextManagement: request.contextManagement,
      mcpServers: request.mcpServers,
    );
  }

  /// Creates a [TokenCountRequest] from JSON.
  factory TokenCountRequest.fromJson(Map<String, dynamic> json) {
    return TokenCountRequest(
      resumption: json['resumption'] == null
          ? null
          : Resumption.fromJson(json['resumption'] as Map<String, dynamic>),
      billingPolicy: json['billing_policy'] == null
          ? null
          : BillingPolicy.fromJson(
              json['billing_policy'] as Map<String, dynamic>,
            ),
      model: json['model'] as String,
      messages: (json['messages'] as List)
          .map((e) => InputMessage.fromJson(e as Map<String, dynamic>))
          .toList(),
      system: json['system'] != null
          ? SystemPrompt.fromJson(json['system'])
          : null,
      thinking: json['thinking'] != null
          ? ThinkingConfig.fromJson(json['thinking'] as Map<String, dynamic>)
          : null,
      toolChoice: json['tool_choice'] != null
          ? ToolChoice.fromJson(json['tool_choice'] as Map<String, dynamic>)
          : null,
      tools: (json['tools'] as List?)
          ?.map((e) => ToolDefinition.fromJson(e as Map<String, dynamic>))
          .toList(),
      outputConfig: parseMessageOutputConfig(json),
      speed: json['speed'] != null
          ? Speed.fromJson(json['speed'] as String)
          : null,
      cacheControl: json['cache_control'] != null
          ? CacheControlEphemeral.fromJson(
              json['cache_control'] as Map<String, dynamic>,
            )
          : null,
      mcpServers: (json['mcp_servers'] as List<Object?>?)
          ?.map(
            (value) =>
                McpConnectorServer.fromJson(value! as Map<String, dynamic>),
          )
          .toList(),
      contextManagement: json['context_management'] != null
          ? ContextManagementConfig.fromJson(
              json['context_management'] as Map<String, dynamic>,
            )
          : null,
      compaction: json['compaction'] != null
          ? CompactionConfig.fromJson(
              json['compaction'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'model': model,
    'resumption': ?resumption?.toJson(),
    'billing_policy': ?billingPolicy?.toJson(),
    'messages': messages.map((e) => e.toJson()).toList(),
    if (system != null) 'system': system!.toJson(),
    if (thinking != null) 'thinking': thinking!.toJson(),
    if (toolChoice != null) 'tool_choice': toolChoice!.toJson(),
    if (tools != null) 'tools': tools!.map((e) => e.toJson()).toList(),
    if (outputConfig != null) 'output_config': outputConfig!.toJson(),
    if (speed != null) 'speed': speed!.toJson(),
    if (cacheControl != null) 'cache_control': cacheControl!.toJson(),
    if (compaction != null) 'compaction': compaction!.toJson(),
    'context_management': ?contextManagement?.toJson(),
    'mcp_servers': ?mcpServers?.map((server) => server.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  TokenCountRequest copyWith({
    String? model,
    Object? resumption = unsetCopyWithValue,
    Object? billingPolicy = unsetCopyWithValue,
    List<InputMessage>? messages,
    Object? system = unsetCopyWithValue,
    Object? thinking = unsetCopyWithValue,
    Object? toolChoice = unsetCopyWithValue,
    Object? tools = unsetCopyWithValue,
    Object? outputConfig = unsetCopyWithValue,
    Object? speed = unsetCopyWithValue,
    Object? cacheControl = unsetCopyWithValue,
    Object? compaction = unsetCopyWithValue,
    Object? contextManagement = unsetCopyWithValue,
    Object? mcpServers = unsetCopyWithValue,
  }) {
    return TokenCountRequest(
      model: model ?? this.model,
      resumption: identical(resumption, unsetCopyWithValue)
          ? this.resumption
          : resumption as Resumption?,
      billingPolicy: identical(billingPolicy, unsetCopyWithValue)
          ? this.billingPolicy
          : billingPolicy as BillingPolicy?,
      messages: messages ?? this.messages,
      system: system == unsetCopyWithValue
          ? this.system
          : system as SystemPrompt?,
      thinking: thinking == unsetCopyWithValue
          ? this.thinking
          : thinking as ThinkingConfig?,
      toolChoice: toolChoice == unsetCopyWithValue
          ? this.toolChoice
          : toolChoice as ToolChoice?,
      tools: tools == unsetCopyWithValue
          ? this.tools
          : (tools as List<Object?>?)?.cast<ToolDefinition>().toList(),
      outputConfig: outputConfig == unsetCopyWithValue
          ? this.outputConfig
          : outputConfig as OutputConfig?,
      speed: speed == unsetCopyWithValue ? this.speed : speed as Speed?,
      cacheControl: cacheControl == unsetCopyWithValue
          ? this.cacheControl
          : cacheControl as CacheControlEphemeral?,
      compaction: compaction == unsetCopyWithValue
          ? this.compaction
          : compaction as CompactionConfig?,
      mcpServers: mcpServers == unsetCopyWithValue
          ? this.mcpServers
          : (mcpServers as List<Object?>?)?.cast<McpConnectorServer>().toList(),
      contextManagement: contextManagement == unsetCopyWithValue
          ? this.contextManagement
          : contextManagement as ContextManagementConfig?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TokenCountRequest &&
          runtimeType == other.runtimeType &&
          model == other.model &&
          resumption == other.resumption &&
          billingPolicy == other.billingPolicy &&
          listsEqual(messages, other.messages) &&
          system == other.system &&
          thinking == other.thinking &&
          toolChoice == other.toolChoice &&
          listsEqual(tools, other.tools) &&
          outputConfig == other.outputConfig &&
          speed == other.speed &&
          cacheControl == other.cacheControl &&
          compaction == other.compaction &&
          listsEqual(mcpServers, other.mcpServers) &&
          contextManagement == other.contextManagement;

  @override
  int get hashCode => Object.hash(
    model,
    resumption,
    billingPolicy,
    listHash(messages),
    system,
    thinking,
    toolChoice,
    listHash(tools),
    outputConfig,
    speed,
    cacheControl,
    compaction,
    contextManagement,
    listHash(mcpServers),
  );

  @override
  String toString() =>
      'TokenCountRequest(model: $model, messages: $messages, system: $system, '
      'resumption: $resumption, '
      'billingPolicy: $billingPolicy, '
      'thinking: $thinking, toolChoice: $toolChoice, tools: $tools, '
      'outputConfig: $outputConfig, speed: $speed, '
      'cacheControl: $cacheControl, compaction: $compaction, '
      'mcpServers: $mcpServers, contextManagement: $contextManagement)';
}

/// Response for token counting.
@immutable
class TokenCountResponse {
  /// Number of input tokens.
  final int inputTokens;

  /// Input-token accounting when context management is reported.
  final TokenCountContextManagement? contextManagement;

  /// Whether the response carries the context-management field, even if null.
  final bool hasContextManagement;

  /// Creates a [TokenCountResponse].
  const TokenCountResponse({
    required this.inputTokens,
    this.contextManagement,
    bool hasContextManagement = false,
  }) : hasContextManagement = hasContextManagement || contextManagement != null;

  /// Creates a [TokenCountResponse] from JSON.
  factory TokenCountResponse.fromJson(Map<String, dynamic> json) {
    return TokenCountResponse(
      inputTokens: json['input_tokens'] as int,
      hasContextManagement: json.containsKey('context_management'),
      contextManagement: json['context_management'] != null
          ? TokenCountContextManagement.fromJson(
              json['context_management'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'input_tokens': inputTokens,
    if (hasContextManagement) 'context_management': contextManagement?.toJson(),
  };

  /// Creates a copy with replaced values.
  TokenCountResponse copyWith({
    int? inputTokens,
    Object? contextManagement = unsetCopyWithValue,
  }) => TokenCountResponse(
    inputTokens: inputTokens ?? this.inputTokens,
    hasContextManagement: hasContextManagement,
    contextManagement: contextManagement == unsetCopyWithValue
        ? this.contextManagement
        : contextManagement as TokenCountContextManagement?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TokenCountResponse &&
          runtimeType == other.runtimeType &&
          inputTokens == other.inputTokens &&
          hasContextManagement == other.hasContextManagement &&
          contextManagement == other.contextManagement;

  @override
  int get hashCode =>
      Object.hash(inputTokens, contextManagement, hasContextManagement);

  @override
  String toString() =>
      'TokenCountResponse(inputTokens: $inputTokens, '
      'contextManagement: $contextManagement)';
}
