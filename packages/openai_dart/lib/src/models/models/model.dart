import 'package:meta/meta.dart';

import '../common/equality_helpers.dart';
import '../common/json_helpers.dart';

/// Information about an OpenAI model.
///
/// Models represent the available language models and their capabilities.
///
/// ## Example
///
/// ```dart
/// final models = await client.models.list();
///
/// for (final model in models.data) {
///   print('${model.id}: owned by ${model.ownedBy}');
/// }
/// ```
@immutable
class Model {
  /// Creates a [Model].
  const Model({
    required this.id,
    required this.object,
    this.created,
    this.ownedBy,
    this.shutdownDate,
  }) : additionalProperties = const {};

  const Model._({
    required this.id,
    required this.object,
    this.created,
    this.ownedBy,
    this.shutdownDate,
    required this.additionalProperties,
  });

  /// Creates a [Model] from JSON, defaulting an omitted `object` to `model`.
  ///
  /// If a provider uses a different type for optional metadata, the typed
  /// field is null and [additionalProperties] retains the original value.
  factory Model.fromJson(Map<String, dynamic> json) {
    final extra = Map.of(json)
      ..remove('id')
      ..remove('object');

    T? takeMetadata<T extends Object>(String key) {
      final value = extra[key];
      if (value is! T) return null;
      extra.remove(key);
      return value;
    }

    final created = takeMetadata<int>('created');
    final ownedBy = takeMetadata<String>('owned_by');
    final shutdownDate = takeMetadata<String>('shutdown_date');
    return Model._(
      id: requireJsonString(json['id'], 'Model.id'),
      object: responseObject(json, 'model', 'Model'),
      created: created,
      ownedBy: ownedBy,
      shutdownDate: shutdownDate,
      additionalProperties: freezeFiniteJsonObject(
        extra,
        'Model.additionalProperties',
      ),
    );
  }

  /// Copies decoded values and extensions. A callback returning null sets
  /// an explicit wire null, while an omitted callback retains the source.
  Model copyWith({
    String? id,
    int? Function()? created,
    String? Function()? ownedBy,
    String? Function()? shutdownDate,
  }) => Model.fromJson({
    ...toJson(),
    'id': ?id,
    if (created != null) 'created': created(),
    if (ownedBy != null) 'owned_by': ownedBy(),
    if (shutdownDate != null) 'shutdown_date': shutdownDate(),
  });

  /// The model identifier.
  ///
  /// This is the value used when specifying a model in API requests.
  /// Examples: `gpt-4o`, `gpt-4-turbo`, `text-embedding-3-small`.
  final String id;

  /// The object type (always "model").
  final String object;

  /// The Unix timestamp when the model was created.
  ///
  /// May be null with some OpenAI-compatible providers (e.g., Cohere
  /// doesn't return `created`).
  final int? created;

  /// The organization that owns the model.
  ///
  /// For OpenAI models, this is typically "openai" or "system".
  /// For fine-tuned models, this is the organization ID.
  ///
  /// May be null with some OpenAI-compatible providers.
  final String? ownedBy;

  /// The announced shutdown date as `YYYY-MM-DD`, if available.
  final String? shutdownDate;

  /// Immutable provider metadata, including nulls and values of `created`,
  /// `owned_by` and `shutdown_date` that don't match their declared types.
  final Map<String, dynamic> additionalProperties;

  /// The creation time, or null if [created] is absent or out of range.
  DateTime? get createdAt => dateTimeFromUnixSeconds(created);

  /// Whether this is a GPT-4 model.
  bool get isGpt4 => id.startsWith('gpt-4');

  /// Whether this is a GPT-3.5 model.
  bool get isGpt35 => id.startsWith('gpt-3.5');

  /// Whether this is an embedding model.
  bool get isEmbedding => id.contains('embedding');

  /// Whether this is a DALL-E model.
  bool get isDallE => id.startsWith('dall-e');

  /// Whether this is a Whisper model.
  bool get isWhisper => id.startsWith('whisper');

  /// Whether this is a TTS model.
  bool get isTts => id.startsWith('tts');

  /// Whether this is a fine-tuned model.
  bool get isFineTuned => id.startsWith('ft:');

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'id': id,
    'object': object,
    if (created != null) 'created': created,
    if (ownedBy != null) 'owned_by': ownedBy,
    if (shutdownDate != null) 'shutdown_date': shutdownDate,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Model && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Model(id: $id, ownedBy: $ownedBy)';
}

/// Sort direction for model and stored Chat pages.
enum PageOrder {
  /// Oldest first.
  asc,

  /// Newest first.
  desc,
}

/// A page of models. Older providers may omit all pagination fields.
@immutable
class ModelList {
  /// Original page with provider extensions.
  final Map<String, dynamic> rawJson;

  /// Copies a page without changing the cursor contract.
  ModelList copyWith({
    List<Model>? data,
    String? Function()? firstId,
    String? Function()? lastId,
    bool? Function()? hasMore,
  }) {
    final more = hasMore == null ? this.hasMore : hasMore();
    if (more == null && (firstId != null || lastId != null)) {
      throw ArgumentError('Cursor edits require hasMore');
    }
    final fields = toJson()
      ..remove('has_more')
      ..remove('first_id')
      ..remove('last_id');
    return ModelList.fromJson({
      ...fields,
      if (data != null) 'data': data.map((m) => m.toJson()).toList(),
      if (more != null) ...{
        'has_more': more,
        'first_id': firstId == null ? this.firstId : firstId(),
        'last_id': lastId == null ? this.lastId : lastId(),
      },
    });
  }

  /// Creates a [ModelList].
  const ModelList({
    this.rawJson = const {},
    required this.object,
    required this.data,
    this.firstId,
    this.lastId,
    this.hasMore,
  });

  /// Creates a [ModelList] from JSON, defaulting an omitted `object` to `list`.
  factory ModelList.fromJson(Map<String, dynamic> json) {
    final object = responseObject(json, 'list', 'ModelList');
    final data = json['data'];
    if (data is! List) {
      throw const FormatException('ModelList.data: expected a list');
    }
    if (json.containsKey('has_more') ||
        json.containsKey('first_id') ||
        json.containsKey('last_id')) {
      if (object != 'list' ||
          json['has_more'] is! bool ||
          !json.containsKey('first_id') ||
          !json.containsKey('last_id')) {
        throw const FormatException('Incomplete model page cursors');
      }
    }
    return ModelList(
      rawJson: freezeJsonObject(json),
      firstId: optionalJsonString(
        json,
        'first_id',
        'ModelList',
        nullable: true,
      ),
      lastId: optionalJsonString(json, 'last_id', 'ModelList', nullable: true),
      hasMore: json.containsKey('has_more')
          ? responseHasMore(json, 'ModelList')
          : null,
      object: object,
      data: List.unmodifiable([
        for (final (index, entry) in data.indexed)
          Model.fromJson(requireJsonObject(entry, 'ModelList.data[$index]')),
      ]),
    );
  }

  /// The object type (always "list").
  final String object;

  /// The list of models.
  final List<Model> data;

  /// First identifier on this page, or null for an empty or legacy list.
  final String? firstId;

  /// Cursor for the next page when [hasMore] is true.
  final String? lastId;

  /// Whether another page is available. Null on legacy unpaginated lists.
  final bool? hasMore;

  /// Whether the list is empty.
  bool get isEmpty => data.isEmpty;

  /// Whether the list is not empty.
  bool get isNotEmpty => data.isNotEmpty;

  /// The number of models.
  int get length => data.length;

  /// Gets models owned by a specific organization.
  List<Model> ownedBy(String owner) =>
      data.where((m) => m.ownedBy == owner).toList();

  /// Gets all GPT-4 models.
  List<Model> get gpt4Models => data.where((m) => m.isGpt4).toList();

  /// Gets all embedding models.
  List<Model> get embeddingModels => data.where((m) => m.isEmbedding).toList();

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    if ((hasMore == null && (firstId != null || lastId != null)) ||
        (hasMore != null && object != 'list')) {
      throw StateError('Invalid model page');
    }
    return {
      ...rawJson,
      'object': object,
      if (hasMore != null) ...{
        'first_id': firstId,
        'last_id': lastId,
        'has_more': hasMore,
      },
      'data': data.map((m) => m.toJson()).toList(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModelList &&
          runtimeType == other.runtimeType &&
          object == other.object &&
          firstId == other.firstId &&
          lastId == other.lastId &&
          hasMore == other.hasMore &&
          listsEqual(data, other.data);

  @override
  int get hashCode =>
      Object.hash(object, firstId, lastId, hasMore, Object.hashAll(data));

  @override
  String toString() => 'ModelList(${data.length} models)';
}

/// The response from deleting a model.
@immutable
class DeleteModelResponse {
  /// Immutable original fields when decoded, including provider extensions.
  final Map<String, dynamic> rawJson;

  /// Creates a [DeleteModelResponse].
  const DeleteModelResponse({
    this.rawJson = const {},
    required this.id,
    required this.object,
    required this.deleted,
  });

  /// Creates a [DeleteModelResponse] from JSON.
  factory DeleteModelResponse.fromJson(Map<String, dynamic> json) {
    return DeleteModelResponse(
      rawJson: freezeJsonObject(json),
      id: requireJsonString(json['id'], 'DeleteModelResponse.id'),
      object: requireJsonString(json['object'], 'DeleteModelResponse.object'),
      deleted: requireJsonBool(json['deleted'], 'DeleteModelResponse.deleted'),
    );
  }

  /// The ID of the deleted model.
  final String id;

  /// The object type (always "model").
  final String object;

  /// Whether the model was successfully deleted.
  final bool deleted;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...rawJson,
    'id': id,
    'object': object,
    'deleted': deleted,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeleteModelResponse &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          deleted == other.deleted;

  @override
  int get hashCode => Object.hash(id, deleted);

  @override
  String toString() => 'DeleteModelResponse(id: $id, deleted: $deleted)';
}
