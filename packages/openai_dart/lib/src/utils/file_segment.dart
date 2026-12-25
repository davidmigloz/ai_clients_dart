/// Encodes an opaque file or upload ID as a single URL segment.
String fileSegment(String id) {
  if (id.isEmpty ||
      id == '.' ||
      id == '..' ||
      Uri.decodeComponent(Uri.encodeComponent(id)) != id) {
    throw const FormatException('Invalid file identifier');
  }
  return Uri.encodeComponent(id);
}
