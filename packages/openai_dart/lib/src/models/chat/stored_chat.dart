import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'chat_completion.dart';

/// A cursor page of stored completions or their original messages.
@immutable
final class StoredChatPage<T> {
  const StoredChatPage._(
    this.data,
    this.firstId,
    this.lastId,
    this.hasMore,
    this.rawJson,
  );

  /// Original page with provider extensions.
  final Map<String, dynamic> rawJson;

  /// Decodes a complete page including nullable cursors on empty pages.
  factory StoredChatPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) decode,
  ) {
    if (json['object'] != 'list' ||
        !json.containsKey('first_id') ||
        !json.containsKey('last_id') ||
        json['has_more'] is! bool ||
        json['data'] is! List) {
      throw const FormatException('Invalid stored Chat page');
    }
    return StoredChatPage._(
      List<T>.unmodifiable(
        (json['data'] as List<dynamic>).map(
          (item) => decode(requireJsonObject(item, 'data item')),
        ),
      ),
      optionalJsonString(json, 'first_id', 'page', nullable: true),
      optionalJsonString(json, 'last_id', 'page', nullable: true),
      responseHasMore(json, 'StoredChatPage'),
      freezeJsonObject(json),
    );
  }

  /// Items in server order.
  final List<T> data;

  /// First item on this page, null for an empty page.
  final String? firstId;

  /// Pass this value as the next cursor when [hasMore] is true.
  final String? lastId;

  /// Whether the server has more items.
  final bool hasMore;

  /// Encodes the page including null cursors.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'object': 'list',
    'data': [
      for (final item in data)
        switch (item) {
          ChatCompletion() => item.toJson(),
          StoredChatMessage() => item.toJson(),
          _ => throw StateError('Unsupported stored Chat item'),
        },
    ],
    'first_id': firstId,
    'last_id': lastId,
    'has_more': hasMore,
  };

  @override
  bool operator ==(Object other) =>
      other is StoredChatPage<T> &&
      runtimeType == other.runtimeType &&
      listsEqual(data, other.data) &&
      firstId == other.firstId &&
      lastId == other.lastId &&
      hasMore == other.hasMore;

  @override
  int get hashCode => Object.hash(listHash(data), firstId, lastId, hasMore);
}

/// Original stored message. Media parts have a separate, nullable wire field.
@immutable
final class StoredChatMessage {
  const StoredChatMessage._(this._json);

  /// Retains unknown roles, content types and additional fields for inspection.
  factory StoredChatMessage.fromJson(Map<String, dynamic> json) {
    requireJsonString(json['id'], 'message.id');
    requireJsonString(json['role'], 'message.role');
    if (!json.containsKey('content') || !json.containsKey('content_parts')) {
      throw const FormatException('Missing stored message content fields');
    }
    optionalJsonString(json, 'content', 'message', nullable: true);
    optionalJsonString(json, 'name', 'message', nullable: true);
    final parts = json['content_parts'];
    if (parts != null) {
      if (parts is! List<dynamic>) {
        throw const FormatException('Invalid content_parts');
      }
      for (final part in parts) {
        final value = requireJsonObject(part, 'content part');
        requireJsonString(value['type'], 'content part type');
        optionalJsonString(value, 'text', 'content part', nullable: true);
        if (value['image_url'] case final image?) {
          final url = requireJsonObject(image, 'image_url');
          requireJsonString(url['url'], 'image_url.url');
          optionalJsonString(url, 'detail', 'image_url', nullable: true);
        }
        if (value['input_audio'] case final audio?) {
          final input = requireJsonObject(audio, 'input_audio');
          requireJsonString(input['data'], 'input_audio.data');
          requireJsonString(input['format'], 'input_audio.format');
        }
        if (value['file'] case final file?) {
          final input = requireJsonObject(file, 'file');
          for (final key in ['file_id', 'file_data', 'filename']) {
            optionalJsonString(input, key, 'file', nullable: true);
          }
        }
      }
    }
    return StoredChatMessage._(
      freezeFiniteJsonObject(json, 'StoredChatMessage'),
    );
  }

  final Map<String, dynamic> _json;

  /// Message identifier for pagination.
  String get id => _json['id'] as String;

  /// Role as sent by the server.
  String get role => _json['role'] as String;

  /// Optional participant name.
  String? get name => _json['name'] as String?;

  /// Text, when the message uses plain content.
  String? get content => _json['content'] as String?;

  /// Structured content, including file and audio fields and future types.
  List<Map<String, dynamic>>? get contentParts =>
      (_json['content_parts'] as List<dynamic>?)?.cast<Map<String, dynamic>>();

  /// Original immutable wire data. Treat as sensitive.
  Map<String, dynamic> toJson() => _json;

  @override
  bool operator ==(Object other) =>
      other is StoredChatMessage && mapsDeepEqual(_json, other._json);

  @override
  int get hashCode => mapDeepHashCode(_json);
}

/// Server acknowledgement of stored completion deletion.
@immutable
final class ChatCompletionDeleted {
  const ChatCompletionDeleted._(this.id, this.deleted);

  /// Checks the deletion discriminator before reading the result.
  factory ChatCompletionDeleted.fromJson(Map<String, dynamic> json) {
    if (json['object'] != 'chat.completion.deleted' ||
        json['deleted'] is! bool) {
      throw const FormatException('Invalid Chat deletion response');
    }
    return ChatCompletionDeleted._(
      requireJsonString(json['id'], 'id'),
      json['deleted'] as bool,
    );
  }

  /// Stored completion identifier.
  final String id;

  /// Whether the completion was deleted.
  final bool deleted;

  /// Encodes the acknowledgement.
  Map<String, dynamic> toJson() => {
    'object': 'chat.completion.deleted',
    'id': id,
    'deleted': deleted,
  };

  @override
  bool operator ==(Object other) =>
      other is ChatCompletionDeleted &&
      id == other.id &&
      deleted == other.deleted;

  @override
  int get hashCode => Object.hash(id, deleted);
}
