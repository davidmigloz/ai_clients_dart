import '../../utils/bedrock_record.dart';
import '../managed_agents/memory_stores/memory_version.dart';

/// An AWS caller or a Managed Agents memory operation. Future actors round-trip.
final class BedrockActor extends BedrockRecord {
  /// Reads a caller. A session can write a memory but cannot redact it.
  BedrockActor.fromJson(Map<String, dynamic> json)
    : this._(json, allowSession: false);

  /// Reads a version author, which may also be a session tool.
  BedrockActor.memoryAuthor(Map<String, dynamic> json)
    : this._(json, allowSession: true);

  BedrockActor._(super.json, {required bool allowSession})
    : type = bedrockField<String>(json, 'type'),
      issuer = json['type'] == 'person_actor'
          ? bedrockField<String>(json, 'issuer')
          : null,
      subject = json['type'] == 'person_actor'
          ? bedrockField<String>(json, 'subject')
          : null,
      arn = switch (json['type']) {
        'role_actor' ||
        'iam_user_actor' ||
        'root_user_actor' => bedrockField<String>(json, 'arn'),
        _ => null,
      },
      roleId = json['type'] == 'role_actor'
          ? bedrockField<String>(json, 'role_id')
          : null,
      iamUserId = json['type'] == 'iam_user_actor'
          ? bedrockField<String>(json, 'iam_user_id')
          : null,
      sessionId = json['type'] == 'session_actor'
          ? bedrockField<String>(json, 'session_id')
          : null,
      sessionThreadId = json['type'] == 'session_actor'
          ? bedrockField<String>(json, 'session_thread_id')
          : null,
      toolUseId = json['type'] == 'session_actor'
          ? bedrockField<String>(json, 'tool_use_id')
          : null {
    if (type.trim().isEmpty || (!allowSession && type == 'session_actor')) {
      throw const FormatException('Invalid Bedrock caller type');
    }
  }

  /// Wire discriminator.
  final String type;

  /// Identity provider.
  final String? issuer;

  /// Federated subject.
  final String? subject;

  /// AWS resource name.
  final String? arn;

  /// Role identifier.
  final String? roleId;

  /// IAM user identifier.
  final String? iamUserId;

  /// Originating session.
  final String? sessionId;

  /// Originating thread.
  final String? sessionThreadId;

  /// Tool invocation that changed a memory.
  final String? toolUseId;
}

/// An opaque cursor page. Use the same filters when following the cursor.
final class BedrockPage<T> extends BedrockRecord {
  /// Parses the response using the appropriate item decoder.
  BedrockPage.fromJson(
    super.json,
    T Function(Map<String, dynamic>) decode, {
    bool requireCursor = false,
  }) : data = List.unmodifiable(
         bedrockField<List<dynamic>>(
           json,
           'data',
         ).map((e) => decode(e as Map<String, dynamic>)),
       ),
       nextPage = requireCursor
           ? bedrockField<String?>(json, 'next_page')
           : json['next_page'] as String?,
       prevPage = json['prev_page'] as String?;

  /// Entries in response order.
  final List<T> data;

  /// Opaque continuation token.
  final String? nextPage;

  /// Reverse cursor when supported.
  final String? prevPage;
}

/// The storage backend selected at creation.
enum BedrockMemoryBackend {
  /// Bedrock-managed storage.
  managed,
}

/// Bedrock Memory Store returned by Amazon Bedrock.
final class BedrockMemoryStore extends BedrockRecord {
  /// Reads a memory_store response, including nullable fields.
  BedrockMemoryStore.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      name = bedrockField<String>(json, 'name'),
      description = bedrockField<String>(json, 'description'),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      metadata = Map<String, String>.unmodifiable(
        bedrockField<Map<String, dynamic>>(json, 'metadata'),
      ),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      resourceArn = bedrockField<String?>(json, 'resource_arn'),
      backendType = bedrockField<String>(
        bedrockField<Map<String, dynamic>>(json, 'backend'),
        'type',
      ),
      createdBy = switch (bedrockField<Map<String, dynamic>?>(
        json,
        'created_by',
      )) {
        final Map<String, dynamic> value => BedrockActor.fromJson(value),
        null => null,
      },
      super(type: 'memory_store');

  /// The unique ID of the memory store (`memstore_...`).
  final String id;

  /// Human-readable name for the store.
  final String name;

  /// Free-text description of what the store contains.
  final String description;

  /// When the memory store was created.
  final DateTime createdAt;

  /// When the memory store was last changed.
  final DateTime updatedAt;

  /// Key-value pairs for your own use.
  final Map<String, String> metadata;

  /// When the memory store was archived.
  final DateTime? archivedAt;

  /// ARN of the memory store itself, not of an IAM role.
  final String? resourceArn;

  /// Where the store's memories are kept.
  final String backendType;

  /// The caller that created the memory store.
  final BedrockActor? createdBy;
}

/// Bedrock Memory Store List Item returned by Amazon Bedrock.
final class BedrockMemoryStoreListItem extends BedrockRecord {
  /// Reads a memory_store response, including nullable fields.
  BedrockMemoryStoreListItem.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      name = bedrockField<String>(json, 'name'),
      createdByMe = bedrockField<bool>(json, 'created_by_me'),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      updatedAt = DateTime.parse(bedrockField<String>(json, 'updated_at')),
      archivedAt = switch (bedrockField<String?>(json, 'archived_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      resourceArn = bedrockField<String?>(json, 'resource_arn'),
      super(type: 'memory_store');

  /// The unique ID of the memory store (`memstore_...`).
  final String id;

  /// Human-readable name for the store.
  final String name;

  /// True when the caller that made this list request created the memory store.
  final bool createdByMe;

  /// When the memory store was created.
  final DateTime createdAt;

  /// When the memory store was last changed.
  final DateTime updatedAt;

  /// When the memory store was archived.
  final DateTime? archivedAt;

  /// ARN of the memory store itself, not of an IAM role.
  final String? resourceArn;
}

/// Bedrock Memory Version returned by Amazon Bedrock.
final class BedrockMemoryVersion extends BedrockRecord {
  /// Reads a memory_version response, including nullable fields.
  BedrockMemoryVersion.fromJson(super.json)
    : id = bedrockField<String>(json, 'id'),
      memoryStoreId = bedrockField<String>(json, 'memory_store_id'),
      memoryId = bedrockField<String>(json, 'memory_id'),
      path = bedrockField<String?>(json, 'path'),
      rawOperation = bedrockField<String>(json, 'operation'),
      content = bedrockField<String?>(json, 'content'),
      contentSizeBytes = bedrockField<int?>(json, 'content_size_bytes'),
      contentSha256 = bedrockField<String?>(json, 'content_sha256'),
      createdBy = BedrockActor.memoryAuthor(
        bedrockField<Map<String, dynamic>>(json, 'created_by'),
      ),
      createdAt = DateTime.parse(bedrockField<String>(json, 'created_at')),
      redactedAt = switch (bedrockField<String?>(json, 'redacted_at')) {
        final String value => DateTime.parse(value),
        null => null,
      },
      redactedBy = switch (bedrockField<Map<String, dynamic>?>(
        json,
        'redacted_by',
      )) {
        final Map<String, dynamic> value => BedrockActor.fromJson(value),
        null => null,
      },
      super(type: 'memory_version');

  /// Unique identifier for this version (a `memver_...` value).
  final String id;

  /// ID of the memory store this version belongs to (a `memstore_...` value).
  final String memoryStoreId;

  /// The ID of the memory that this version belongs to (`mem_...`).
  final String memoryId;

  /// The memory's path at the time of this write.
  final String? path;

  /// The original operation name, including future values.
  final String rawOperation;

  /// The memory's UTF-8 text content as of this version.
  final String? content;

  /// Size of `content` in bytes as of this version.
  final int? contentSizeBytes;

  /// Lowercase hex SHA-256 digest of `content` as of this version (64 characters).
  final String? contentSha256;

  /// Who made this change to the memory.
  final BedrockActor createdBy;

  /// When this version was written.
  final DateTime createdAt;

  /// When the version was redacted, or `null` if it hasn't been.
  final DateTime? redactedAt;

  /// The caller that redacted this version, or `null` if it has not been redacted.
  final BedrockActor? redactedBy;

  /// Typed operation, preserving new spellings in [rawOperation].
  MemoryVersionOperation get operation =>
      MemoryVersionOperation.fromJson(rawOperation);
}
