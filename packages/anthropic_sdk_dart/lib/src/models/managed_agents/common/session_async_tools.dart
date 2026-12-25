import 'package:meta/meta.dart';

import '../../common/equality_helpers.dart';

/// Managed Agents setting for newly created sessions and deployment runs.
/// Leave it absent to use the service default or preserve a deployment value.
enum SessionAsyncToolsParams {
  /// Let the agent keep working during slow tool calls.
  enabled,

  /// Use synchronous calls.
  disabled;

  /// Parse a request configuration.
  factory SessionAsyncToolsParams.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'enabled' => enabled,
        'disabled' => disabled,
        _ => throw const FormatException(
          'Expected an enabled or disabled async_tools setting',
        ),
      };

  /// Serialize a tagged request object.
  Map<String, dynamic> toJson() => {'type': name};
}

/// Managed Agents session or deployment setting, including future variants.
@immutable
final class SessionAsyncTools {
  /// Read a server setting without losing additional fields.
  SessionAsyncTools.fromJson(Map<String, dynamic> json)
    : _raw = deepUnmodifiableMap(json) {
    if (json['type'] is! String || (json['type'] as String).trim().isEmpty) {
      throw const FormatException('Expected an async_tools type');
    }
  }

  final Map<String, dynamic> _raw;

  /// Original setting name.
  String get type => _raw['type'] as String;

  /// Null for unknown settings.
  bool? get enabled => switch (type) {
    'enabled' => true,
    'disabled' => false,
    _ => null,
  };

  /// Preserve the original server object.
  Map<String, dynamic> toJson() => Map.of(_raw);
  @override
  bool operator ==(Object other) =>
      other is SessionAsyncTools && mapsDeepEqual(_raw, other._raw);
  @override
  int get hashCode => mapDeepHashCode(_raw);
}
