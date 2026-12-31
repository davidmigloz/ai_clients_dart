/// Sentinel value used to distinguish between "not set" and "set to null".
///
/// In copyWith methods, we need to differentiate between:
/// - Caller wants to keep the existing value (parameter not passed)
/// - Caller explicitly wants to set the value to null
///
/// This sentinel value allows us to make this distinction.
///
/// ## Example
///
/// ```dart
/// class MyClass {
///   final String? name;
///
///   MyClass copyWith({Object? name = unsetCopyWithValue}) {
///     return MyClass(
///       name: name == unsetCopyWithValue
///           ? this.name
///           : name as String?,
///     );
///   }
/// }
///
/// // Keep existing value
/// obj.copyWith();
///
/// // Set to null explicitly
/// obj.copyWith(name: null);
///
/// // Set to new value
/// obj.copyWith(name: 'new name');
/// ```
const Object unsetCopyWithValue = _UnsetCopyWithSentinel();

/// Private sentinel class.
class _UnsetCopyWithSentinel {
  const _UnsetCopyWithSentinel();
}

/// Takes a detached, checked snapshot even for an untyped collection literal.
List<T>? copyListValue<T>(Object? value) {
  if (value == null) return null;
  if (value is! Iterable || value.any((Object? item) => item is! T)) {
    throw ArgumentError('Expected an iterable of $T values');
  }
  return List<T>.unmodifiable(value.cast<T>());
}

/// Copies a string-keyed map, checking every entry before it can escape.
Map<String, T>? copyMapValue<T>(Object? value) {
  if (value == null) return null;
  if (value is! Map ||
      value.entries.any((e) => e.key is! String || e.value is! T)) {
    throw ArgumentError('Expected a string-keyed map of $T values');
  }
  return Map<String, T>.unmodifiable(value.cast<String, T>());
}
