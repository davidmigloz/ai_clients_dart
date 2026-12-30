import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// A server-side conversation that stores messages for the Responses API.
///
/// Conversations provide persistent storage for conversation items without
/// the 30-day TTL that applies to stored responses. This is ideal for
/// long-running conversations that need to be continued over time.
///
/// ## Example
///
/// ```dart
/// final conversation = await client.conversations.create(
///   ConversationCreateRequest(
///     metadata: {'user_id': 'user_123'},
///   ),
/// );
///
/// // Use with Responses API
/// final response = await client.responses.create(
///   CreateResponseRequest(
///     model: 'gpt-4o',
///     input: 'Hello!',
///   ),
/// );
/// ```
@immutable
class Conversation {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The unique identifier for the conversation.
  final String id;

  /// The object type, always "conversation".
  final String object;

  /// The Unix timestamp (in seconds) for when the conversation was created.
  final int createdAt;

  /// Optional metadata associated with the conversation.
  ///
  /// Up to 16 key-value pairs can be stored, with keys up to 64 characters
  /// and values up to 512 characters.
  final Map<String, String>? metadata;

  /// Creates a [Conversation].
  const Conversation({
    this.rawJson = const {},
    required this.id,
    this.object = 'conversation',
    required this.createdAt,
    this.metadata,
  });

  /// Creates a [Conversation] from JSON.
  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'Conversation.id'),
      object: responseObject(json, 'conversation', 'Conversation'),
      createdAt: requireJsonInt(json['created_at'], 'Conversation.created_at'),
      metadata: responseMetadata(json['metadata']),
    );
  }

  /// Converts this conversation to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'created_at': createdAt,
    if (metadata != null) 'metadata': metadata,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Conversation &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          object == other.object &&
          createdAt == other.createdAt &&
          mapsEqual(metadata, other.metadata);

  @override
  int get hashCode => Object.hash(id, object, createdAt, mapHash(metadata));

  @override
  String toString() =>
      'Conversation(id: $id, createdAt: $createdAt, metadata: $metadata)';
}
