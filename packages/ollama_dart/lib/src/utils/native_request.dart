import 'dart:convert';

/// Encodes native generation options or saved model parameters.
///
/// Go's Options.FromMap requires a string array. Keep public model JSON
/// backwards compatible and never mutate a caller-owned parameters map.
String encodeNativeRequest(Map<String, dynamic> body) {
  for (final key in const ['options', 'parameters']) {
    if (body[key] case final Map<String, dynamic> options) {
      if (options['stop'] case final String stop) {
        return jsonEncode({
          ...body,
          key: {
            ...options,
            'stop': [stop],
          },
        });
      }
    }
  }
  return jsonEncode(body);
}
