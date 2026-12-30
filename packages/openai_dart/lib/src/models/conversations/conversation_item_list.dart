import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';
import 'conversation_item.dart';

/// A paginated list of conversation items.
///
/// This class is returned when listing items in a conversation.
///
/// ## Example
///
/// ```dart
/// final items = await client.conversations.items.list(
///   conversationId,
///   limit: 10,
/// );
///
/// print('Got ${items.data.length} items');
/// print('Has more: ${items.hasMore}');
///
/// if (items.hasMore) {
///   // Fetch next page
///   final moreItems = await client.conversations.items.list(
///     conversationId,
///     after: items.lastId,
///   );
/// }
/// ```
@immutable
class ConversationItemList {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// The list of items.
  final List<ConversationItem> data;

  /// The object type, always "list".
  final String object;

  /// Whether there are more items to fetch.
  final bool hasMore;

  /// The ID of the first item in the list.
  final String? firstId;

  /// The ID of the last item in the list.
  final String? lastId;

  /// Creates a [ConversationItemList].
  const ConversationItemList({
    this.rawJson = const {},
    required this.data,
    this.object = 'list',
    required this.hasMore,
    this.firstId,
    this.lastId,
  });

  /// Creates a [ConversationItemList] from JSON.
  factory ConversationItemList.fromJson(Map<String, dynamic> json) {
    return ConversationItemList(
      rawJson: freezeJsonObject(json),
      data: responseRows(
        json['data'],
        'ConversationItemList.data',
        ConversationItem.fromJson,
      ),
      object: responseObject(json, 'list', 'ConversationItemList'),
      hasMore: responseHasMore(json, 'ConversationItemList'),
      firstId: optionalJsonString(
        json,
        'first_id',
        'ConversationItemList',
        nullable: true,
      ),
      lastId: optionalJsonString(
        json,
        'last_id',
        'ConversationItemList',
        nullable: true,
      ),
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'data': data.map((e) => e.toJson()).toList(),
    'object': object,
    'has_more': hasMore,
    'first_id': ?firstId,
    'last_id': ?lastId,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConversationItemList &&
          runtimeType == other.runtimeType &&
          listsEqual(data, other.data) &&
          object == other.object &&
          hasMore == other.hasMore &&
          firstId == other.firstId &&
          lastId == other.lastId;

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(data), object, hasMore, firstId, lastId);

  @override
  String toString() =>
      'ConversationItemList(data: ${data.length} items, hasMore: $hasMore)';
}
