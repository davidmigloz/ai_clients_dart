/// Validate the final tool list, including any replayed snapshots.
/// Historical configurations can still be read without forwarding keys.
void validateVoiceTools(Map<String, dynamic> body) {
  final config = body['configuration'];
  final tools = config is Map ? config['tools'] : body['tools'];
  if (tools is List) {
    for (final tool in tools) {
      if (tool is! Map || tool['type'] != 'connector') continue;
      if (tool.containsKey('authorization')) {
        throw ArgumentError('Authenticate via the Connectors API.');
      }
      final timeout = tool['timeout_ms'];
      if (timeout != null &&
          (timeout is! int || timeout < 5000 || timeout > 60000)) {
        throw ArgumentError('Connector timeout must be 5000–60000 ms.');
      }
    }
  }
}
