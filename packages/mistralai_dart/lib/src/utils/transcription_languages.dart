/// Checks the common file and realtime candidate language restrictions.
void validateTranscriptionLanguages(String? language, List<String>? languages) {
  if (languages == null) return;
  if (language != null || languages.length < 2 || languages.length > 5) {
    throw ArgumentError('Provide a single language or 2 to 5 candidates.');
  }
  const excluded = {'hi', 'ur', 'pa', 'mr', 'gu'};
  if (languages.any(
    (code) => excluded.contains(code.toLowerCase().split('-').first),
  )) {
    throw ArgumentError(
      'Unsupported candidate language. Use language instead.',
    );
  }
}
