import 'dart:async' hide TimeoutException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors/exceptions.dart';

/// Runs one attempt. A custom client can ignore the native abort signal, so
/// also stop reading locally and discard any response that arrives late.
Future<http.Response> sendBuffered(
  http.Client client,
  http.BaseRequest request, {
  required Duration? timeout,
  Future<void>? abortTrigger,
  required String correlationId,
  void Function()? checkActive,
  bool redactCause = false,
}) {
  final result = Completer<http.Response>();
  final abort = Completer<void>();
  StreamSubscription<List<int>>? reader;
  final watch = Stopwatch()..start();
  void fail(Object error, [StackTrace? stack]) {
    if (result.isCompleted) return;
    if (error is http.RequestAbortedException) {
      result.completeError(
        AbortedException(
          message: 'Request aborted by user',
          correlationId: correlationId,
          timestamp: DateTime.now(),
          stage: reader == null
              ? AbortionStage.beforeRequest
              : AbortionStage.duringResponse,
          reason: redactCause ? null : error,
        ),
        stack,
      );
    } else {
      result.completeError(error, stack);
    }
    abort.complete();
    reader?.cancel().ignore();
  }

  final timer = timeout == null
      ? null
      : Timer(timeout, () {
          fail(
            TimeoutException(
              message: 'HTTP request timed out',
              timeout: timeout,
              elapsed: watch.elapsed,
            ),
          );
        });
  void Function()? onAbort = () {
    if (result.isCompleted) return;
    try {
      checkActive?.call();
    } catch (error, stack) {
      fail(error, stack);
      return;
    }
    fail(http.RequestAbortedException());
  };
  unawaited(
    abortTrigger?.then(
      (_) => onAbort?.call(),
      onError: (Object _, StackTrace _) {},
    ),
  );

  Future<void> run() async {
    // Let an already completed caller signal prevent dispatch.
    if (abortTrigger != null) await Future<void>.value();
    if (result.isCompleted) return;
    final response = await client.send(_abortable(request, abort.future));
    if (result.isCompleted) {
      response.stream.listen(null).cancel().ignore();
      return;
    }
    try {
      checkActive?.call();
    } catch (_) {
      response.stream.listen(null).cancel().ignore();
      rethrow;
    }
    final bytes = BytesBuilder();
    reader = response.stream.listen(
      bytes.add,
      onError: fail,
      onDone: () {
        if (result.isCompleted) return;
        try {
          checkActive?.call();
          result.complete(
            http.Response.bytes(
              bytes.takeBytes(),
              response.statusCode,
              request: response.request,
              headers: response.headers,
              isRedirect: response.isRedirect,
              persistentConnection: response.persistentConnection,
              reasonPhrase: response.reasonPhrase,
            ),
          );
        } catch (error, stack) {
          fail(error, stack);
        }
      },
    );
  }

  unawaited(run().catchError(fail));
  return result.future.whenComplete(() {
    // A caller may reuse the same signal across many requests.
    onAbort = null;
    timer?.cancel();
  });
}

// Each retry needs a fresh request and a separate native abort signal.
http.BaseRequest _abortable(http.BaseRequest request, Future<void> abort) {
  if (request is http.Request) {
    return http.AbortableRequest(
        request.method,
        request.url,
        abortTrigger: abort,
      )
      ..headers.addAll(request.headers)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection
      ..bodyBytes = request.bodyBytes;
  }
  return _AbortableRequestWrapper(request, abort);
}

/// Wrapper to make a BaseRequest abortable by implementing Abortable mixin.
///
/// This allows the http client (IOClient/BrowserClient) to properly cancel
/// the HTTP connection when the abort trigger completes, preventing resource
/// leaks and background network activity.
class _AbortableRequestWrapper extends http.BaseRequest
    implements http.Abortable {
  final http.BaseRequest _inner;

  @override
  final Future<void>? abortTrigger;

  _AbortableRequestWrapper(this._inner, this.abortTrigger)
    : super(_inner.method, _inner.url) {
    headers.addAll(_inner.headers);
    followRedirects = _inner.followRedirects;
    maxRedirects = _inner.maxRedirects;
    persistentConnection = _inner.persistentConnection;
    contentLength = _inner.contentLength;
  }

  @override
  http.ByteStream finalize() {
    // Multipart requests set their boundary while finalizing.
    final stream = _inner.finalize();
    headers
      ..clear()
      ..addAll(_inner.headers);
    contentLength = _inner.contentLength;
    super.finalize();
    return stream;
  }
}
