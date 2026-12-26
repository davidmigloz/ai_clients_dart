import '../../utils/bedrock_record.dart';
import '../managed_agents/common/budget.dart';
import '../managed_agents/errors/session_error_details.dart';
import '../managed_agents/events/send_event_params.dart';
import '../managed_agents/events/session_event.dart';
import 'bedrock_memory.dart';
import 'bedrock_session.dart';

/// Content accepted by a Bedrock session. Remote URL and file sources are unavailable.
final class BedrockContent extends BedrockRecord {
  /// Plain text.
  BedrockContent.text(String text) : super({'type': 'text', 'text': text});

  /// Inline image.
  BedrockContent.image({required String mediaType, required String base64})
    : super({
        'type': 'image',
        'source': {'type': 'base64', 'media_type': mediaType, 'data': base64},
      });

  /// Inline PDF document.
  BedrockContent.document({
    String mediaType = 'application/pdf',
    required String base64,
    String? title,
    String? context,
  }) : super({
         'type': 'document',
         'source': {'type': 'base64', 'media_type': mediaType, 'data': base64},
         'title': ?title,
         'context': ?context,
       }) {
    if (mediaType != 'application/pdf') {
      throw ArgumentError('Expected a PDF document');
    }
  }

  /// Plain text document.
  BedrockContent.plainText(String text, {String? title, String? context})
    : super({
        'type': 'document',
        'source': {'type': 'text', 'media_type': 'text/plain', 'data': text},
        'title': ?title,
        'context': ?context,
      });
}

/// Decisions in response to an MCP URL elicitation.
enum BedrockMcpDecision {
  /// Repeat the original tool call. This may duplicate side effects.
  accept,

  /// The user declined the action.
  decline,

  /// The user dismissed the request.
  cancel,
}

/// One input event. Only messages can be sent during session creation.
final class BedrockEventParams extends BedrockRecord {
  /// A user message with text or inline attachments.
  BedrockEventParams.message(List<BedrockContent> content)
    : super({
        'type': 'user.message',
        'content': content.map((e) => e.toJson()).toList(),
      });

  /// Answer as the session creator, after handling the AWS consent flow.
  /// Only the first answer applies. Check primary session history by
  /// elicitation ID, even after a successful send.
  BedrockEventParams.elicitation(String eventId, BedrockMcpDecision decision)
    : super({
        'type': 'user.mcp_elicitation_response',
        'mcp_elicitation_id': eventId,
        'response': {'type': decision.name},
      });

  /// An interrupt, tool confirmation, custom result or system message.
  BedrockEventParams.control(EventParams event)
    : super(switch (event) {
        UserInterruptEventParams() ||
        UserToolConfirmationEventParams() ||
        UserCustomToolResultEventParams() ||
        SystemMessageEventParams() => event.toJson(),
        _ => throw ArgumentError('Use a supported Bedrock control event'),
      });
}

/// Bedrock-specific sandbox startup failures.
enum BedrockMountFailure {
  /// AWS denied access to the source.
  accessDenied('s3_access_denied_error'),

  /// Missing object or folder.
  notFound('s3_not_found_error'),

  /// Folder mount failed.
  mount('s3_mount_error'),

  /// Object copy failed.
  copy('s3_copy_error'),

  /// Overlapping mount paths.
  conflict('mount_path_conflict_error'),

  /// Invalid initial working directory.
  workingDirectory('working_directory_error');

  const BedrockMountFailure(this.value);

  /// Wire spelling.
  final String value;
}

/// A Bedrock event preserving AWS-only fields and future variants.
///
/// [event] decodes the shared event types. Bedrock-specific variants expose
/// their data directly and retain the complete original object in [toJson].
final class BedrockSessionEvent extends BedrockRecord {
  /// Reads a stored event, input acknowledgment or stream preview.
  BedrockSessionEvent.fromJson(Map<String, dynamic> json)
    : type = bedrockField<String>(json, 'type'),
      event = _shared(json),
      super(json) {
    if (type.trim().isEmpty) throw const FormatException('Missing event type');
    final stored =
        event is! UnknownSessionEvent &&
        type != 'event_start' &&
        type != 'event_delta';
    id = stored ? bedrockField<String>(json, 'id') : null;
    processedAt = !stored || json['processed_at'] == null
        ? null
        : DateTime.parse(bedrockField<String>(json, 'processed_at'));
    sessionThreadId = stored ? json['session_thread_id'] as String? : null;
    final hasCaller =
        type == 'session.updated' ||
        type == 'system.message' ||
        type.startsWith('user.') && type != 'user.tool_result';
    sentBy = stored && hasCaller
        ? switch (bedrockField<Map<String, dynamic>?>(json, 'sent_by')) {
            final Map<String, dynamic> sender => BedrockActor.fromJson(sender),
            null => null,
          }
        : null;
    switch (type) {
      case 'agent.mcp_elicitation':
        bedrockField<String>(json, 'mcp_tool_use_id');
        bedrockField<String>(json, 'mcp_server_name');
        bedrockField<String?>(json, 'session_thread_id');
        bedrockField<String>(json, 'processed_at');
        final request = bedrockField<Map<String, dynamic>>(json, 'request');
        if (_tag(request) == 'url') {
          bedrockField<String>(request, 'message');
          bedrockField<String?>(request, 'url');
        }
      case 'user.mcp_elicitation_response':
        bedrockField<String>(json, 'mcp_elicitation_id');
        bedrockField<String?>(json, 'session_thread_id');
        bedrockField<String?>(json, 'processed_at');
        _tag(bedrockField<Map<String, dynamic>>(json, 'response'));
      case 'session.updated':
        bedrockField<String>(json, 'processed_at');
        if (json.containsKey('title')) bedrockField<String>(json, 'title');
        if (json.containsKey('metadata')) {
          bedrockField<Map<String, dynamic>>(json, 'metadata');
        }
        if (json.containsKey('budget')) {
          bedrockField<Map<String, dynamic>?>(json, 'budget');
        }
      case 'agent.tool_result':
      case 'agent.mcp_tool_result':
        bedrockField<String>(
          json,
          type == 'agent.tool_result' ? 'tool_use_id' : 'mcp_tool_use_id',
        );
        bedrockField<List<dynamic>>(json, 'content');
        bedrockField<bool>(json, 'is_error');
        bedrockField<String?>(json, 'processed_at');
    }
    if (type == 'session.updated' && json.containsKey('agent')) {
      updatedAgent = BedrockSessionAgent.fromJson(
        bedrockField<Map<String, dynamic>>(json, 'agent'),
      );
    } else {
      updatedAgent = null;
    }
  }

  static String _tag(Map<String, dynamic> json) {
    final type = bedrockField<String>(json, 'type');
    if (type.trim().isEmpty) {
      throw const FormatException('Missing elicitation type');
    }
    return type;
  }

  static SessionEvent? _shared(Map<String, dynamic> json) =>
      switch (json['type']) {
        'session.updated' ||
        'agent.mcp_elicitation' ||
        'user.mcp_elicitation_response' => null,
        'agent.tool_result' ||
        'agent.mcp_tool_result' when json['processed_at'] == null => null,
        _ => SessionEvent.fromJson(json),
      };

  /// Event discriminator.
  final String type;

  /// Event identifier, absent on previews.
  late final String? id;

  /// May be absent for queued input and unprocessed tool results.
  late final DateTime? processedAt;

  /// Originating child thread when relayed to the primary session.
  late final String? sessionThreadId;

  /// Caller who submitted the event.
  late final BedrockActor? sentBy;

  /// Shared event payload, including unknown events.
  final SessionEvent? event;

  /// Agent snapshot on a session update.
  late final BedrockSessionAgent? updatedAgent;

  Map<String, dynamic> get _fields =>
      event is UnknownSessionEvent ? const {} : toJson();

  /// New title on a session update.
  String? get title => _fields['title'] as String?;

  /// Metadata on a session update.
  Map<String, dynamic>? get metadata =>
      _fields['metadata'] as Map<String, dynamic>?;

  /// Whether this event modifies the spend limit.
  bool get hasBudget => _fields.containsKey('budget');

  /// Updated budget, null when removed.
  Budget? get budget => switch (_fields['budget']) {
    final Map<String, dynamic> value => Budget.fromJson(value),
    _ => null,
  };

  /// Tool call referenced by a built-in result.
  String? get toolUseId => _fields['tool_use_id'] as String?;

  /// MCP call being serviced.
  String? get mcpToolUseId => _fields['mcp_tool_use_id'] as String?;

  /// Eliciting gateway.
  String? get mcpServerName => _fields['mcp_server_name'] as String?;

  /// Elicitation event answered by the caller.
  String? get mcpElicitationId => _fields['mcp_elicitation_id'] as String?;

  /// Response discriminator, including future values.
  String? get elicitationResponse =>
      (_fields['response'] as Map<String, dynamic>?)?['type'] as String?;

  /// Prompt supplied by the gateway.
  String? get elicitationMessage => switch (_fields['request']) {
    {'type': 'url', 'message': final String value} => value,
    _ => null,
  };

  /// Only the session creator may receive the URL. Never open it automatically.
  String? get elicitationUrl => switch (_fields['request']) {
    {'type': 'url', 'url': final String value} => value,
    _ => null,
  };

  /// Result blocks, including results with a null processing timestamp.
  List<Map<String, dynamic>>? get content =>
      (_fields['content'] as List?)?.cast<Map<String, dynamic>>();

  /// True for a failed result.
  bool? get isError => _fields['is_error'] as bool?;

  /// Shared error message and retry status. After exhausted Bedrock mount failures, accepted inputs remain queued.
  SessionErrorDetails? get error => switch (event) {
    final SessionErrorEvent e => e.errorDetails,
    _ => null,
  };

  /// Failed mount location, when supplied.
  String? get errorPath =>
      (_fields['error'] as Map<String, dynamic>?)?['path'] as String?;

  /// Typed AWS initialization issue. Other errors remain available through [error].
  BedrockMountFailure? get mountFailure {
    final code = error?.type;
    for (final kind in BedrockMountFailure.values) {
      if (kind.value == code) return kind;
    }
    return null;
  }
}
