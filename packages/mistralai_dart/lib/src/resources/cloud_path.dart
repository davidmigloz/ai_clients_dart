/// Encodes one non-empty cloud resource identifier.
String cloudSegment(String value) {
  if (value.trim().isEmpty || value == '.' || value == '..') {
    throw ArgumentError('Expected a non-empty path segment.');
  }
  return Uri.encodeComponent(value);
}
