import 'base_resource.dart';
import 'cloud_path.dart';
import 'platform_resource.dart';

/// Organization domain lists. Both apply regardless of the default mode.
enum WebFilterList {
  /// Domains allowed by the organization.
  allowed,

  /// Domains blocked by the organization.
  blocked,
}

/// Organization web search filtering on Mistral cloud.
///
/// Use the normal bearer client. A user key needs organization admin rights.
/// The server normalizes hostnames and uses the most specific matching rule.
final class WebFiltersResource extends ResourceBase with PlatformResource {
  /// Creates a web filter resource.
  WebFiltersResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _path = '/v1/web-filters';

  /// Whether unmatched hosts are blocked. Null means no configuration yet.
  Future<bool?> getConfig() => requestPlatform('GET', '$_path/config', (data) {
    if (data case {'block_by_default': final bool? value}) return value;
    throw const FormatException('Expected block_by_default.');
  }, redactErrorBody: true);

  /// Changes the default without resetting either list.
  Future<void> setConfig({required bool blockByDefault}) => requestPlatform(
    'PUT',
    '$_path/config',
    (_) {},
    body: {'block_by_default': blockByDefault},
    redactErrorBody: true,
  );

  static String _list(WebFilterList list) => '$_path/domains/${list.name}';

  static List<String> _domains(Object? data) {
    if (data case {'domains': final List<dynamic> values}) {
      return List<String>.unmodifiable(values.cast<String>());
    }
    throw const FormatException('Expected a domain list.');
  }

  /// Lists stored hostnames.
  Future<List<String>> list(WebFilterList list) =>
      requestPlatform('GET', _list(list), _domains, redactErrorBody: true);

  /// Returns the stored hostname. A missing entry raises HTTP 404.
  Future<String> get(WebFilterList list, String domain) =>
      requestPlatform('GET', '${_list(list)}/${cloudSegment(domain)}', (data) {
        if (data case {'domain': final String host}) return host;
        throw const FormatException('Expected a domain.');
      }, redactErrorBody: true);

  /// Adds 1–1000 domains and returns their stored forms. A domain on the
  /// opposite list results in HTTP 409.
  Future<List<String>> add(WebFilterList list, List<String> domains) {
    if (domains.isEmpty || domains.length > 1000) {
      return Future.error(RangeError.range(domains.length, 1, 1000));
    }
    return requestPlatform(
      'POST',
      _list(list),
      _domains,
      body: {'domains': domains},
      redactErrorBody: true,
    );
  }

  /// Removes a single entry. Already absent domains also succeed.
  Future<void> delete(WebFilterList list, String domain) => requestPlatform(
    'DELETE',
    '${_list(list)}/${cloudSegment(domain)}',
    (_) {},
    redactErrorBody: true,
  );

  /// Removes several entries with a JSON POST and no response body.
  Future<void> batchDelete(WebFilterList list, List<String> domains) =>
      requestPlatform(
        'POST',
        '${_list(list)}/batch-delete',
        (_) {},
        body: {'domains': domains},
        redactErrorBody: true,
      );
}
