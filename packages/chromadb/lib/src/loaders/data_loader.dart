/// Interface for loading data from URIs.
///
/// Implement this interface to load data (e.g., images, documents) from
/// URIs for embedding or when a collection requests `Include.data`.
/// Validate server-provided URIs against the sources your app trusts
/// before opening files or making network requests.
///
/// This example loads only images already present in a trusted cache.
///
/// ```dart
/// class ImageLoader implements DataLoader<Loadable> {
///   final Map<String, String> base64ByUri;
///
///   ImageLoader(this.base64ByUri);
///
///   @override
///   Future<Loadable> call(List<String> uris) async {
///     return [
///       for (final uri in uris)
///         base64ByUri[uri] ?? (throw StateError('Unknown image URI')),
///     ];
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
