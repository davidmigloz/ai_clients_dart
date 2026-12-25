/// Normalizes OLLAMA_HOST without changing explicit client base URLs.
String environmentHost(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) return 'http://localhost:11434';
  final explicit = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(raw);
  final input = explicit ? raw.substring(raw.indexOf('://') + 3) : raw;
  final authority = input.split(RegExp('[/?#]')).first;
  final suffix = input.substring(authority.length);
  final cloud = authority.split(':').first.toLowerCase() == 'ollama.com';
  final scheme = explicit
      ? raw.split(':').first.toLowerCase()
      : cloud
      ? 'https'
      : 'http';
  if (!{'http', 'https'}.contains(scheme) ||
      authority.isEmpty ||
      authority.contains('@')) {
    throw const FormatException(
      'Expected an HTTP(S) OLLAMA_HOST without credentials',
    );
  }
  var host = authority;
  String? port;
  if (authority.startsWith('[')) {
    final end = authority.indexOf(']');
    if (end < 0 || (end + 1 < authority.length && authority[end + 1] != ':')) {
      throw const FormatException('Invalid IPv6 OLLAMA_HOST');
    }
    host = authority.substring(1, end);
    if (end + 1 < authority.length) port = authority.substring(end + 2);
  } else if (':'.allMatches(authority).length == 1) {
    host = authority.split(':').first;
    port = authority.split(':').last;
  }
  if (host.isEmpty || host == '0.0.0.0') host = '127.0.0.1';
  if (host.contains(':') && Uri.parseIPv6Address(host).every((b) => b == 0)) {
    host = '::1';
  }
  final number = int.tryParse(port ?? '');
  final endpoint = Uri(
    scheme: scheme,
    host: host,
    port: number != null && number >= 0 && number <= 65535
        ? number
        : explicit || cloud
        ? null
        : 11434,
  );
  return '$endpoint$suffix';
}
