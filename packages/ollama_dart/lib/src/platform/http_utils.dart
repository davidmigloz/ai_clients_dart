import 'package:http_parser/http_parser.dart' as http;

export 'http_utils_stub.dart' if (dart.library.io) 'http_utils_io.dart';

/// Parse HTTP dates consistently on native and browser targets.
///
/// Keep accepting single-digit days from older proxies.
DateTime parseHttpDate(String value) => http.parseHttpDate(
  value.replaceFirstMapped(
    RegExp(r'^([A-Za-z]{3}, )([0-9]) '),
    (match) => '${match[1]}0${match[2]} ',
  ),
);
