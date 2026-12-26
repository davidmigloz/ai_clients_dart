part of 'compliance_models.dart';

/// Sort keys supported by the list chats endpoint.
enum ComplianceChatOrderBy {
  /// Order by chat creation time.
  createdAt('created_at'),

  /// Order by last update time for organization-wide queries.
  updatedAt('updated_at');

  /// The query parameter value.
  final String wireValue;

  const ComplianceChatOrderBy(this.wireValue);
}

/// Remote sessions can be scanned by creation or polled by activity.
enum ComplianceSessionOrderBy {
  /// Newest first.
  createdAt('created_at'),

  /// Least recently active first. Requires an update lower bound.
  updatedAt('updated_at');

  const ComplianceSessionOrderBy(this.wireValue);

  /// Value for the order_by query parameter.
  final String wireValue;
}

/// Tags on the chat itself, excluding any inherited project tags.
extension ComplianceChatTags on ComplianceChat {
  /// The server may return an empty map even when some tags exist.
  Map<String, String>? get tags => _tags(raw);
}

Map<String, String>? _tags(Map<String, dynamic> json) => switch (json['tags']) {
  null => null,
  final Map<String, dynamic> values => Map<String, String>.unmodifiable(values),
  _ => throw const FormatException('Expected Compliance tags'),
};

/// A chat in a linked Claude Enterprise organization.
class ComplianceChat extends ComplianceRecord {
  /// The chat's tagged ID.
  String get id => _required<String>('id');

  /// The chat title.
  String get name => _required<String>('name');

  /// The organization UUID.
  String get organizationUuid => _required<String>('organization_uuid');

  /// When the chat was created.
  DateTime get createdAt => _date('created_at');

  /// When the chat was last updated.
  DateTime get updatedAt => _date('updated_at');

  /// When the chat was deleted, if applicable.
  DateTime? get deletedAt => _optionalDate('deleted_at');

  /// The project containing the chat, if any.
  String? get projectId => _optional<String>('project_id');

  /// The model used by the chat, if available.
  String? get model => _optional<String>('model');

  /// Decodes chat metadata.
  ComplianceChat.fromJson(super.json) : super._();
}

/// A page of messages plus its chat's metadata.
final class ComplianceChatMessages extends ComplianceChat {
  /// The messages in the requested order.
  late final List<ComplianceChatMessage> messages;

  /// Cursor for backward pagination.
  late final String? firstId;

  /// Cursor for forward pagination.
  late final String? lastId;

  /// Whether more messages are available.
  late final bool hasMore;

  /// Decodes a message page and its chat's metadata.
  ComplianceChatMessages.fromJson(super.json) : super.fromJson() {
    firstId = _requiredNullable<String>('first_id');
    lastId = _requiredNullable<String>('last_id');
    hasMore = _required<bool>('has_more');
    if (hasMore && lastId?.isNotEmpty != true) {
      throw const FormatException('Missing Compliance forward cursor');
    }
    messages = _records('chat_messages', ComplianceChatMessage.fromJson);
  }
}

/// A chat message with its original content blocks and attachments.
final class ComplianceChatMessage extends ComplianceRecord {
  /// The message's tagged ID.
  String get id => _required<String>('id');

  /// The message role.
  String get role => _required<String>('role');

  /// When the message was created.
  DateTime get createdAt => _date('created_at');

  /// Content blocks in their original wire format.
  List<Object?> get content => _list<Object?>('content');

  /// Uploaded files, including sensitivity labels where available.
  List<ComplianceFileMetadata>? get files => raw['files'] == null
      ? null
      : _records('files', ComplianceFileMetadata.fromJson);

  /// Decodes a chat message.
  ComplianceChatMessage.fromJson(super.json) : super._();
}

/// Metadata common to uploaded files and Claude-generated files.
final class ComplianceFileMetadata extends ComplianceRecord {
  /// The tagged file ID.
  String get id => _required<String>('id');

  /// The original filename, if available.
  String? get filename => _optional<String>('filename');

  /// The file's media type, if available.
  String? get mimeType => _optional<String>('mime_type');

  /// The file size in bytes, if available.
  int? get sizeBytes => _optional<int>('size_bytes');

  /// The file's checksum, if available.
  String? get md5 => _optional<String>('md5');

  /// When the file was created, if known.
  DateTime? get createdAt => _optionalDate('created_at');

  /// Chats referencing this file, when reported.
  List<String>? get claudeChatIds =>
      raw['claude_chat_ids'] == null ? null : _list('claude_chat_ids');

  /// Messages referencing this file, when reported.
  List<String>? get messageIds =>
      raw['message_ids'] == null ? null : _list('message_ids');

  /// Microsoft Purview information recorded at upload, if available.
  CompliancePurviewLabels? get purviewSensitivityLabels => _purview(raw);

  /// Decodes file metadata.
  ComplianceFileMetadata.fromJson(super.json) : super._();
}

/// A Claude Enterprise project and its available metadata.
final class ComplianceProject extends ComplianceRecord {
  /// The project's tagged ID.
  String get id => _required<String>('id');

  /// The display name.
  String get name => _required<String>('name');

  /// The organization UUID.
  String get organizationUuid => _required<String>('organization_uuid');

  /// True for the new projects experience. Older records may omit this flag.
  bool? get isCoordinated => _optional<bool>('is_coordinated');

  /// Tags returned by the project details endpoint.
  Map<String, String>? get tags => _tags(raw);

  /// Whether the project is private.
  bool get isPrivate => _required<bool>('is_private');

  /// When the project was created.
  DateTime get createdAt => _date('created_at');

  /// When the project was last updated.
  DateTime get updatedAt => _date('updated_at');

  /// When the project was deleted, if applicable.
  DateTime? get deletedAt => _optionalDate('deleted_at');

  /// Project instructions, when returned by the details endpoint.
  String? get instructions => _optional<String>('instructions');

  /// Decodes project metadata.
  ComplianceProject.fromJson(super.json) : super._();
}

/// A file or document attached to a project.
final class ComplianceProjectAttachment extends ComplianceRecord {
  /// The attachment discriminator.
  String get type => _required<String>('type');

  /// The attached file or document's tagged ID.
  String get id => _required<String>('id');

  /// The attachment filename, when provided.
  String? get filename => _optional<String>('filename');

  /// Decodes an attachment and preserves variant-specific fields.
  ComplianceProjectAttachment.fromJson(super.json) : super._();
}

/// A person, group, organization, or other collaborator on a project.
final class ComplianceProjectCollaborator extends ComplianceRecord {
  /// The collaborator discriminator as sent by the service.
  String get type => _required<String>('type');

  /// The collaborator's assigned role, when present.
  String? get role => _optional<String>('role');

  /// Decodes a collaborator and preserves variant-specific fields.
  ComplianceProjectCollaborator.fromJson(super.json) : super._();
}

/// A project document with its text content.
final class ComplianceProjectDocument extends ComplianceRecord {
  /// The document's tagged ID.
  String get id => _required<String>('id');

  /// The document's filename.
  String get filename => _required<String>('filename');

  /// The document's text.
  String get content => _required<String>('content');

  /// When the document was created.
  DateTime get createdAt => _date('created_at');

  /// Decodes a document and its content.
  ComplianceProjectDocument.fromJson(super.json) : super._();
}

/// Metadata for a versioned artifact generated in a chat.
final class ComplianceArtifactVersion extends ComplianceRecord {
  /// The artifact version's tagged ID.
  String get id => _required<String>('id');

  /// The version identifier.
  String get versionId => _required<String>('version_id');

  /// The artifact's title, if available.
  String? get title => _optional<String>('title');

  /// The artifact's type, if available.
  String? get artifactType => _optional<String>('artifact_type');

  /// The chat containing the artifact.
  String get chatId => _required<String>('claude_chat_id');

  /// The size of the artifact in bytes.
  int get sizeBytes => _required<int>('size_bytes');

  /// Decodes metadata for an artifact version.
  ComplianceArtifactVersion.fromJson(super.json) : super._();
}

/// Text and descriptive fields for a chat artifact version.
final class ComplianceArtifactContent extends ComplianceRecord {
  /// The version's full text.
  String get content => _required<String>('content');

  /// The artifact's title, if available.
  String? get title => _optional<String>('title');

  /// The artifact's type, if available.
  String? get artifactType => _optional<String>('artifact_type');

  /// Decodes a chat artifact version's text and descriptive fields.
  ComplianceArtifactContent.fromJson(super.json) : super._();
}

/// Metadata about a local or remote session in a Claude application.
final class ComplianceSession extends ComplianceRecord {
  /// The session ID.
  String get id => _required<String>('id');

  /// The organization UUID.
  String get organizationUuid => _required<String>('organization_uuid');

  /// The Claude application that generated the session, if known.
  String? get productSurface => _optional<String>('product_surface');

  /// When the session started.
  DateTime get createdAt => _date('created_at');

  /// When the session was last updated.
  DateTime get updatedAt => _date('updated_at');

  /// The remote session's status, when available.
  String? get status => _optional<String>('status');

  /// Whether the local session was truncated, when available.
  bool? get truncated => _optional<bool>('truncated');

  /// Owning project on remote session listings. Transcripts may return null.
  String? get claudeProjectId => _optional<String>('claude_project_id');

  /// Task whose run started this session.
  String? get scheduledTaskId => _optional<String>('scheduled_task_id');

  /// What triggered the task.
  String? get scheduledTaskTrigger =>
      _optional<String>('scheduled_task_trigger');

  /// Agent owner, if any.
  String? get agentId => _optional<String>('agent_id');

  /// Human owner, if any.
  ComplianceUserReference? get user => _reference('user');

  /// User initiating an agent session, when known.
  ComplianceUserReference? get startedByUser => _reference('started_by_user');
  ComplianceUserReference? _reference(String key) {
    final value = _optional<Map<String, dynamic>>(key);
    return value == null ? null : ComplianceUserReference.fromJson(value);
  }

  /// Slack conversation for this session, when applicable.
  ComplianceSessionSlack? get slack {
    final value = _optional<Map<String, dynamic>>('slack');
    return value == null ? null : ComplianceSessionSlack.fromJson(value);
  }

  /// Tags on this session, excluding project tags.
  Map<String, String>? get tags => _tags(raw);

  /// Decodes session metadata.
  ComplianceSession.fromJson(super.json) : super._();
}

/// A message in a Claude application session transcript.
final class ComplianceSessionMessage extends ComplianceRecord {
  /// The message identifier.
  String get id => _required<String>('id');

  /// The message role.
  String get role => _required<String>('role');

  /// When the message was created.
  DateTime get createdAt => _date('created_at');

  /// The content blocks exposed by the Compliance API.
  List<Object?> get content => _list<Object?>('content');

  /// Whether the remote message's content is unavailable, when reported.
  bool? get contentUnavailable => _optional<bool>('content_unavailable');

  /// Decodes a transcript message.
  ComplianceSessionMessage.fromJson(super.json) : super._();
}

/// A transcript page and its enclosing local or remote session.
final class ComplianceSessionMessages
    extends ComplianceCursorPage<ComplianceSessionMessage> {
  /// Metadata for the session whose transcript was fetched.
  late final ComplianceSession session;

  /// Decodes a page of transcript messages.
  ComplianceSessionMessages.fromJson(Map<String, dynamic> json)
    : super.fromJson(json, ComplianceSessionMessage.fromJson) {
    session = ComplianceSession.fromJson(
      _required<Map<String, dynamic>>('session'),
    );
  }
}

/// An Artifact published from Claude Code or a built-in Artifact type.
final class ComplianceCodeArtifact extends ComplianceRecord {
  /// The Artifact's tagged ID.
  String get id => _required<String>('id');

  /// The Artifact type as sent by the server.
  String get artifactType => _required<String>('artifact_type');

  /// The organization UUID.
  String get organizationUuid => _required<String>('organization_uuid');

  /// The published version ID, if applicable.
  String? get publishedVersionId => _optional<String>('published_version_id');

  /// The read mode as sent by the server.
  String get readMode => _required<String>('read_mode');

  /// Last update time, if recorded.
  DateTime? get updatedAt => _optionalDate('updated_at');

  /// Metadata for retained versions.
  List<ComplianceCodeArtifactVersion> get versions =>
      _records('versions', ComplianceCodeArtifactVersion.fromJson);

  /// Decodes a Code Artifact.
  ComplianceCodeArtifact.fromJson(super.json) : super._();
}

/// Metadata for a retained Code Artifact version.
final class ComplianceCodeArtifactVersion extends ComplianceRecord {
  /// The opaque version ID.
  String get id => _required<String>('id');

  /// The Artifact title at this version.
  String get name => _required<String>('name');

  /// When this version was published, if known.
  DateTime? get createdAt => _optionalDate('created_at');

  /// Decodes metadata for a Code Artifact version.
  ComplianceCodeArtifactVersion.fromJson(super.json) : super._();
}

/// Confirmation that a Compliance content deletion was accepted.
final class ComplianceDeletion extends ComplianceRecord {
  /// The deleted object's ID.
  late final String id;

  /// The deletion discriminator, when included.
  late final String? type;

  /// Decodes a JSON deletion receipt.
  ComplianceDeletion.fromJson(super.json) : super._() {
    type = raw.containsKey('type') ? _required<String>('type') : null;
    final keys = const {
      'claude_chat_id',
      'claude_file_id',
      'claude_project_id',
      'claude_project_document_id',
      'code_artifact_id',
    }.where(raw.containsKey);
    if (keys.length > 1) {
      throw const FormatException('Ambiguous Compliance receipt');
    }
    final key = keys.firstOrNull;
    if (key != null) {
      final expected = '${key.substring(0, key.length - 3)}_deleted';
      if ((type != null ||
              key == 'code_artifact_id' ||
              key == 'claude_project_document_id') &&
          type != expected) {
        throw const FormatException('Mismatched Compliance receipt type');
      }
    }
    id = _required<String>(key ?? 'id');
    if (id.trim().isEmpty || (raw.containsKey('id') && raw['id'] != id)) {
      throw const FormatException(
        'Missing or inconsistent Compliance deletion ID',
      );
    }
    resourceIdKey = key;
  }

  /// Canonical field identifying the resource, absent on historical receipts.
  late final String? resourceIdKey;
}

/// Headers supplied before a Compliance download's body begins.
@immutable
final class ComplianceDownloadHeaders {
  /// The response media type, when provided.
  final String? contentType;

  /// The raw Content-Disposition header, which may include a filename.
  final String? contentDisposition;

  /// The server's checksum, when provided.
  final String? contentMd5;

  /// The provider's request ID, when provided.
  final String? requestId;

  /// Creates headers for a Compliance download.
  const ComplianceDownloadHeaders({
    this.contentType,
    this.contentDisposition,
    this.contentMd5,
    this.requestId,
  });

  /// Reads the supported headers with case-insensitive matching.
  factory ComplianceDownloadHeaders.fromHeaders(Map<String, String> headers) {
    final normalized = {
      for (final entry in headers.entries) entry.key.toLowerCase(): entry.value,
    };
    return ComplianceDownloadHeaders(
      contentType: normalized['content-type'],
      contentDisposition: normalized['content-disposition'],
      contentMd5: normalized['content-md5'],
      requestId: normalized['request-id'],
    );
  }
}

/// Slack context for a remote session.
final class ComplianceSessionSlack extends ComplianceRecord {
  /// Reads the Slack context.
  ComplianceSessionSlack.fromJson(super.json) : super._();

  /// Channel identifier.
  String get channelId => _required('channel_id');

  /// Thread, if known.
  String? get threadId => _optional('thread_id');

  /// Slack workspace, if known.
  String? get workspaceId => _optional('workspace_id');
}

CompliancePurviewLabels? _purview(Map<String, dynamic> raw) =>
    switch (raw['purview_sensitivity_labels']) {
      null => null,
      final Map<String, dynamic> json => CompliancePurviewLabels.fromJson(json),
      _ => throw const FormatException('Invalid Purview result'),
    };

/// Sensitivity label extraction result. Only found reports a successful read.
final class CompliancePurviewLabels extends ComplianceRecord {
  /// Retains unknown outcomes so callers can treat them as unchecked.
  CompliancePurviewLabels.fromJson(super.json) : super._() {
    type = _optional<String>('type');
    labels = type == 'found' && raw.containsKey('labels')
        ? _records('labels', CompliancePurviewLabel.fromJson)
        : null;
  }

  /// Raw result such as found, not_checked, unreadable or not_applicable.
  /// Treat missing and unknown tags as unknown.
  late final String? type;

  /// Only an explicit empty list on a found result indicates no active labels.
  /// A nonempty list may be incomplete. Missing labels remain unknown.
  late final List<CompliancePurviewLabel>? labels;
}

/// One Microsoft Purview sensitivity label as reported by Claude.
final class CompliancePurviewLabel extends ComplianceRecord {
  /// Parses one reported label.
  CompliancePurviewLabel.fromJson(super.json) : super._() {
    labelId = _required('label_id');
  }

  /// Label GUID.
  late final String labelId;

  /// Directory tenant, if present.
  String? get entraTenantId => _optional('entra_tenant_id');

  /// Display name, when visible.
  String? get labelName => _optional('label_name');

  /// Whether the label indicates protection.
  bool? get hasProtection => _optional('has_protection');

  /// Recorded application time, when readable.
  DateTime? get setAt => _optionalDate('set_at');
}
