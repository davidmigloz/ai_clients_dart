import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// Updates the roles and description of a service account.
@immutable
class UpdateServiceAccountRequest {
  /// Sets [description] when non-null. Set [clearDescription] to clear it.
  const UpdateServiceAccountRequest({
    this.description,
    this.roleIds,
    this.clearDescription = false,
  });

  /// Full replacement set of one to twenty role IDs. Omit to keep existing roles.
  final List<String>? roleIds;

  /// New description to set.
  final String? description;

  /// Sends an explicit null description to remove the existing description.
  final bool clearDescription;

  /// Reads an update and distinguishes omitted descriptions from explicit null.
  factory UpdateServiceAccountRequest.fromJson(Map<String, dynamic> json) =>
      UpdateServiceAccountRequest(
        roleIds: (json['role_ids'] as List?)?.cast<String>(),
        description: json['description'] as String?,
        clearDescription:
            json.containsKey('description') && json['description'] == null,
      );

  /// Converts the update to JSON.
  Map<String, dynamic> toJson() {
    if (clearDescription && description != null) {
      throw ArgumentError('Choose a description or clearDescription.');
    }
    if (roleIds != null && (roleIds!.isEmpty || roleIds!.length > 20)) {
      throw ArgumentError('Supply one to twenty roles.');
    }
    return {
      'role_ids': ?roleIds,
      if (clearDescription || description != null) 'description': description,
    };
  }

  /// Creates a copy with optional explicit null for [description].
  UpdateServiceAccountRequest copyWith({
    Object? roleIds = unsetCopyWithValue,
    Object? description = unsetCopyWithValue,
    bool? clearDescription,
  }) => UpdateServiceAccountRequest(
    roleIds: roleIds == unsetCopyWithValue
        ? this.roleIds
        : (roleIds as List?)?.cast<String>(),
    description: description == unsetCopyWithValue
        ? (clearDescription == true ? null : this.description)
        : description as String?,
    clearDescription:
        clearDescription ??
        (description == unsetCopyWithValue
            ? this.clearDescription
            : description == null),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateServiceAccountRequest &&
          listsEqual(roleIds, other.roleIds) &&
          description == other.description &&
          clearDescription == other.clearDescription;

  @override
  int get hashCode =>
      Object.hash(description, clearDescription, listHash(roleIds));

  @override
  String toString() =>
      'UpdateServiceAccountRequest(description: $description, '
      'clearDescription: $clearDescription, '
      'roleIds: ${roleIds?.length})';
}
