import '../platform/http_utils.dart';

// Largest whole-second delay representable exactly in microseconds on web.
const int _maxSeconds = 9007199254740991 ~/ Duration.microsecondsPerSecond;

final _seconds = RegExp(r'^[0-9]+$');

/// Parse standard Retry-After seconds or an HTTP date.
///
/// Keep the original deadline for exceptions. Only the automatic retry path
/// applies the configured floor and cap. Retain the legacy ISO fallback for
/// buffered diagnostics without treating it as scheduling guidance.
({DateTime? deadline, bool overflow}) parseRetryAfter(
  Map<String, String> headers, {
  required DateTime now,
  bool allowIso = false,
}) {
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() != 'retry-after') continue;
    final value = entry.value.trim();
    if (_seconds.hasMatch(value)) {
      final seconds = int.tryParse(value);
      // Avoid overflowing Duration on VM or losing integer precision on web.
      if (seconds == null || seconds > _maxSeconds) {
        return (deadline: null, overflow: true);
      }
      return (deadline: now.add(Duration(seconds: seconds)), overflow: false);
    }
    try {
      return (deadline: parseHttpDate(value), overflow: false);
    } on FormatException {
      // Signed integer strings can also parse as expanded ISO years.
      final iso = allowIso && !value.startsWith('+') && !value.startsWith('-');
      return (deadline: iso ? DateTime.tryParse(value) : null, overflow: false);
    }
  }
  return (deadline: null, overflow: false);
}
