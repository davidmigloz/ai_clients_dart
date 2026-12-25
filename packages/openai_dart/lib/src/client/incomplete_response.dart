import 'package:http/http.dart' as http;

/// Internal retry context for a buffered read interrupted after headers.
/// The original transport exception is rethrown at the public boundary.
final class IncompleteResponse implements Exception {
  /// Retains only the retry decision and the original failure.
  const IncompleteResponse(this.response, this.error, this.stack);

  /// Headers and status received before interruption.
  final http.BaseResponse response;

  /// Transport failure.
  final Object error;

  /// Original throw site.
  final StackTrace stack;

  /// Restores the original failure without widening its retry eligibility.
  Never fail() => Error.throwWithStackTrace(error, stack);
}

/// The issuer may prohibit replay, including after an incomplete read.
bool retryForbidden(http.BaseResponse response) => response.headers.entries.any(
  (e) =>
      e.key.toLowerCase() == 'x-should-retry' &&
      e.value.trim().toLowerCase() == 'false',
);
