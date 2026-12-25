import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';

/// Account reported by the configured Ollama server.
///
/// Contains personal information. Avoid logging its serialized representation.
@immutable
class UserResponse {
  /// Account identifier.
  final String id;

  /// Account email.
  final String email;

  /// Ollama username.
  final String name;

  /// Public profile bio.
  final String? bio;

  /// Profile image URL.
  final String? avatarUrl;

  /// Given name.
  final String? firstName;

  /// Family name.
  final String? lastName;

  /// Plan reported by this server, when available.
  final String? plan;

  /// Creates an account response.
  const UserResponse({
    required this.id,
    required this.email,
    required this.name,
    this.bio,
    this.avatarUrl,
    this.firstName,
    this.lastName,
    this.plan,
  });

  /// Decodes the native user response.
  factory UserResponse.fromJson(Map<String, dynamic> json) => UserResponse(
    id: json['id'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    bio: json['bio'] as String?,
    avatarUrl: json['avatarurl'] as String?,
    firstName: json['firstname'] as String?,
    lastName: json['lastname'] as String?,
    plan: json['plan'] as String?,
  );

  /// Serializes the account using native field names.
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'name': name,
    if (bio != null) 'bio': bio,
    if (avatarUrl != null) 'avatarurl': avatarUrl,
    if (firstName != null) 'firstname': firstName,
    if (lastName != null) 'lastname': lastName,
    if (plan != null) 'plan': plan,
  };

  /// Replaces supplied fields, including nullable values.
  UserResponse copyWith({
    String? id,
    String? email,
    String? name,
    Object? bio = unsetCopyWithValue,
    Object? avatarUrl = unsetCopyWithValue,
    Object? firstName = unsetCopyWithValue,
    Object? lastName = unsetCopyWithValue,
    Object? plan = unsetCopyWithValue,
  }) => UserResponse(
    id: id ?? this.id,
    email: email ?? this.email,
    name: name ?? this.name,
    bio: identical(bio, unsetCopyWithValue) ? this.bio : bio as String?,
    avatarUrl: identical(avatarUrl, unsetCopyWithValue)
        ? this.avatarUrl
        : avatarUrl as String?,
    firstName: identical(firstName, unsetCopyWithValue)
        ? this.firstName
        : firstName as String?,
    lastName: identical(lastName, unsetCopyWithValue)
        ? this.lastName
        : lastName as String?,
    plan: identical(plan, unsetCopyWithValue) ? this.plan : plan as String?,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserResponse &&
          id == other.id &&
          email == other.email &&
          name == other.name &&
          bio == other.bio &&
          avatarUrl == other.avatarUrl &&
          firstName == other.firstName &&
          lastName == other.lastName &&
          plan == other.plan;

  @override
  int get hashCode =>
      Object.hash(id, email, name, bio, avatarUrl, firstName, lastName, plan);

  @override
  String toString() => 'UserResponse([REDACTED])';
}
