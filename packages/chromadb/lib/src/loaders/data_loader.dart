/// Interface for loading data from URIs.
///
/// Implement this interface to load data (e.g., images, documents) from
/// URIs for embedding or when a collection requests `Include.data`.
/// Validate server-provided URIs against the sources your app trusts
/// before opening files or making network requests.
///
/// Example:
/// ```dart
/// class ImageLoader implements DataLoader<List<String>> {
///   final http.Client client;
///
///   ImageLoader(this.client);
///
///   @override
///   Future<List<String>> call(List<String> uris) async {
///     final results = <String>[];
///     for (final uri in uris) {
///       final response = await client.get(Uri.parse(uri));
///       results.add(base64Encode(response.bodyBytes));
///     }
///     return results;
///   }
/// }
/// ```
abstract interface class DataLoader<T> {
  /// Loads data from the given URIs.
  ///
  /// [uris] - List of URIs to load data from.
  ///
  /// Return one value per URI in input order when using [Loadable].
  Future<T> call(List<String> uris);
}

/// Type alias for loadable data (list of base64-encoded strings).
typedef Loadable = List<String>;
