import 'package:meta/meta.dart';

import '../../utils/deletion_id.dart';

/// Response returned when a skill is deleted.
@immutable
class DeletedSkill {
  /// Unique identifier for the deleted skill.
  final String id;

  /// Resource identifier from `skill_id`, with legacy `id` fallback.
  String get skillId => id;

  final DeletionIdKeys _keys;

  /// Deleted object type. Always `skill_deleted`.
  final String type;

  /// Creates a [DeletedSkill].
  const DeletedSkill({required this.id, this.type = 'skill_deleted'})
    : _keys = DeletionIdKeys.legacy;

  const DeletedSkill._(this._keys, {required this.id, required this.type});

  /// Creates a [DeletedSkill] from JSON.
  factory DeletedSkill.fromJson(Map<String, dynamic> json) {
    return DeletedSkill._(
      DeletionIdKeys.fromJson(json, 'skill_id'),
      id: deletionId(json, 'skill_id'),
      type: json['type'] as String? ?? 'skill_deleted',
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ..._keys.encode('skill_id', id),
    'type': type,
  };

  /// Creates a copy with replaced values.
  DeletedSkill copyWith({String? id, String? type}) {
    return DeletedSkill._(_keys, id: id ?? this.id, type: type ?? this.type);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletedSkill &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type;

  @override
  int get hashCode => Object.hash(id, type);

  @override
  String toString() => 'DeletedSkill(id: $id, type: $type)';
}

/// Response returned when a skill version is deleted.
@immutable
class DeletedSkillVersion {
  /// Unique identifier for the deleted skill version.
  final String id;

  /// Resource identifier from `skill_version_id`, with legacy `id` fallback.
  String get skillVersionId => id;

  final DeletionIdKeys _keys;

  /// Deleted object type. Always `skill_version_deleted`.
  final String type;

  /// Creates a [DeletedSkillVersion].
  const DeletedSkillVersion({
    required this.id,
    this.type = 'skill_version_deleted',
  }) : _keys = DeletionIdKeys.legacy;

  const DeletedSkillVersion._(
    this._keys, {
    required this.id,
    required this.type,
  });

  /// Creates a [DeletedSkillVersion] from JSON.
  factory DeletedSkillVersion.fromJson(Map<String, dynamic> json) {
    return DeletedSkillVersion._(
      DeletionIdKeys.fromJson(json, 'skill_version_id'),
      id: deletionId(json, 'skill_version_id'),
      type: json['type'] as String? ?? 'skill_version_deleted',
    );
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ..._keys.encode('skill_version_id', id),
    'type': type,
  };

  /// Creates a copy with replaced values.
  DeletedSkillVersion copyWith({String? id, String? type}) {
    return DeletedSkillVersion._(
      _keys,
      id: id ?? this.id,
      type: type ?? this.type,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletedSkillVersion &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type;

  @override
  int get hashCode => Object.hash(id, type);

  @override
  String toString() => 'DeletedSkillVersion(id: $id, type: $type)';
}
