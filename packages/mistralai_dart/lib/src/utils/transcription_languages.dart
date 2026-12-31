/// Checks the common file and realtime candidate language restrictions.
void validateTranscriptionLanguages(String? language, List<String>? languages) {
  if (languages == null) return;
  if (language != null || languages.length < 2 || languages.length > 5) {
    throw ArgumentError('Provide a single language or 2 to 5 candidates.');
  }
  final tag = RegExp(r'^[A-Za-z]{2,3}(?:[-_][A-Za-z0-9]+)*$');
  final normalized = languages
      .map((v) => v.toLowerCase().replaceAll('_', '-'))
      .toSet();
  if (normalized.length != languages.length || !languages.every(tag.hasMatch)) {
    throw ArgumentError('Provide distinct language tags.');
  }
  const excluded = {'hi', 'ur', 'pa', 'mr', 'gu'};
  if (normalized.any((code) => excluded.contains(code.split('-').first))) {
    throw ArgumentError(
      'Unsupported candidate language. Use language instead.',
    );
  }
}
