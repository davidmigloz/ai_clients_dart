import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../client/data_residency.dart';
import '../errors/exceptions.dart';

/// Assertion produced by the application's identity service.
enum WorkloadTokenType {
  /// Signed JWT assertion.
  jwt('jwt'),

  /// OpenID Connect ID token.
  idToken('id_token');

  const WorkloadTokenType(this._type);
  final String _type;
}

/// Native HTTP transport for short-lived service account credentials.
///
/// Use [baseUrl] as the OpenAI API root. Supply this transport directly to
/// OpenAIClient, without a separate auth provider or stream client factory.
/// It serves HTTP and SSE only. WebSocket handshakes use a separate connector.
/// Close the OpenAI client first, then this transport. Injected clients are
/// borrowed and must be dedicated, trusted transports that respect redirects.
final class WorkloadIdentityClient extends http.BaseClient {
  /// Exchanges fresh assertions supplied by [subjectToken].
  factory WorkloadIdentityClient({
    required String identityProviderId,
    required String serviceAccountId,
    required Future<String> Function() subjectToken,
    WorkloadTokenType tokenType = WorkloadTokenType.jwt,
    String? clientId,
    OpenAIDataResidency region = OpenAIDataResidency.global,
    Duration refreshBuffer = const Duration(minutes: 20),
    http.Client? httpClient,
  }) => WorkloadIdentityClient._(
    identityProviderId,
    serviceAccountId,
    subjectToken,
    tokenType,
    clientId,
    region.baseUrl,
    refreshBuffer,
    httpClient,
  );

  /// Exchanges an X.509 identity using the same mutual TLS transport for
  /// both exchange and API calls. Supply a dedicated client configured with
  /// a client certificate and private key, with server verification enabled.
  /// The SDK never loads certificate material or changes trust settings.
  factory WorkloadIdentityClient.x509({
    required String identityProviderId,
    required String serviceAccountId,
    required http.Client mutualTlsClient,
    OpenAIDataResidency region = OpenAIDataResidency.global,
    Duration refreshBuffer = const Duration(minutes: 20),
  }) => WorkloadIdentityClient._(
    identityProviderId,
    serviceAccountId,
    null,
    null,
    null,
    switch (region) {
      OpenAIDataResidency.global => 'https://mtls.api.openai.com/v1',
      OpenAIDataResidency.us => 'https://mtls-us.api.openai.com/v1',
      OpenAIDataResidency.eu => 'https://mtls-eu.api.openai.com/v1',
      _ => throw UnsupportedError('Unsupported mutual TLS region'),
    },
    refreshBuffer,
    mutualTlsClient,
  );

  WorkloadIdentityClient._(
    this._provider,
    this._account,
    this._subject,
    this._type,
    this._clientId,
    this.baseUrl,
    this._buffer,
    http.Client? inner,
  ) : _owned = inner == null {
    if (!const bool.fromEnvironment('dart.library.io')) {
      throw UnsupportedError('Workload identity requires native HTTP');
    }
    if (_provider.trim().isEmpty ||
        _account.trim().isEmpty ||
        _clientId?.trim().isEmpty == true ||
        _buffer.isNegative) {
      throw const FormatException('Invalid workload identity configuration');
    }
    _inner = inner ?? http.Client();
  }

  /// API root bound to this workload.
  final String baseUrl;
  final String _provider;
  final String _account;
  final String? _clientId;
  final Future<String> Function()? _subject;
  final WorkloadTokenType? _type;
  final Duration _buffer;
  final bool _owned;
  late final http.Client _inner;
  final _clock = Stopwatch()..start();
  bool _closed = false;
  String? _cached;
  Duration _refreshAt = Duration.zero;
  Future<String>? _pending;
  Completer<void>? _stop;

  void _ensureOpen() {
    if (_closed) throw StateError('Workload transport is closed');
  }

  Future<String> _credentials() {
    if (_clock.elapsed < _refreshAt && _cached != null) {
      return Future.value(_cached);
    }
    return _pending ??= Future.microtask(_refresh).whenComplete(() {
      _pending = null;
    });
  }

  Future<String> _refresh() async {
    _ensureOpen();
    final stop = Completer<void>();
    _stop = stop;
    try {
      return await Future.any<String>([
        _exchange(stop),
        stop.future.then<String>((_) => throw const FormatException()),
      ]).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          if (!stop.isCompleted) stop.complete();
          throw TimeoutException('Workload exchange timed out');
        },
      );
    } catch (_) {
      throw const ConnectionException(
        message: 'Workload identity exchange failed',
        redactDiagnostics: true,
      );
    } finally {
      _stop = null;
    }
  }

  Future<String> _exchange(Completer<void> stop) async {
    final assertion = await _subject?.call();
    final type = _type;
    final mtls = type == null;
    if (!mtls && (assertion == null || assertion.trim().isEmpty)) {
      throw const FormatException();
    }
    if (stop.isCompleted) throw const FormatException();
    final issuer = mtls ? 'mtls.auth.openai.com' : 'auth.openai.com';
    final request =
        http.AbortableRequest(
            'POST',
            Uri.https(issuer, '/oauth/token'),
            abortTrigger: stop.future,
          )
          ..followRedirects = false
          ..headers['Content-Type'] = 'application/json'
          ..bodyBytes = utf8.encode(
            jsonEncode({
              'grant_type': 'urn:ietf:params:oauth:grant-type:token-exchange',
              'subject_token_type': mtls
                  ? 'urn:openai:params:oauth:token-type:x509'
                  : 'urn:ietf:params:oauth:token-type:${type._type}',
              'identity_provider_id': _provider,
              'service_account_id': _account,
              'client_id': ?_clientId,
              'subject_token': ?assertion,
            }),
          );
    final started = _clock.elapsed;
    final response = await _inner.send(request);
    if (stop.isCompleted || response.statusCode != 200) {
      await response.stream.listen(null, onError: (Object _) {}).cancel();
      throw const FormatException();
    }
    final bytes = <int>[];
    final reader = StreamIterator(response.stream);
    unawaited(
      stop.future.then((_) {
        reader.cancel().ignore();
      }),
    );
    while (await reader.moveNext()) {
      final block = reader.current;
      if (stop.isCompleted || bytes.length + block.length > 65536) {
        reader.cancel().ignore();
        throw const FormatException();
      }
      bytes.addAll(block);
    }
    final data = jsonDecode(utf8.decode(bytes));
    if (data is! Map<String, dynamic>) throw const FormatException();
    final token = data['access_token'];
    final ttl = data.containsKey('expires_in')
        ? data['expires_in']
        : mtls
        ? null
        : 3600;
    final kind = data['token_type'];
    if (token is! String ||
        !RegExp(r'^[A-Za-z0-9._~+/-]+=*$').hasMatch(token) ||
        ttl is! num ||
        !ttl.isFinite ||
        ttl <= 0 ||
        ttl > 9007199254 ||
        (mtls &&
            (ttl > 3600 ||
                data['issued_token_type'] !=
                    'urn:ietf:params:oauth:token-type:access_token')) ||
        ((mtls || data.containsKey('token_type')) &&
            (kind is! String || kind.toLowerCase() != 'bearer'))) {
      throw const FormatException();
    }
    final lifetime = Duration(microseconds: (ttl * 1000000).floor());
    if (stop.isCompleted || _closed || started + lifetime <= _clock.elapsed) {
      throw const FormatException();
    }
    _refreshAt =
        started +
        lifetime -
        Duration(
          microseconds: min(
            lifetime.inMicroseconds ~/ 2,
            _buffer.inMicroseconds,
          ),
        );
    _cached = token;
    return token;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    _ensureOpen();
    final uri = request.url;
    if (!uri.toString().startsWith('$baseUrl/') ||
        uri.hasFragment ||
        request.headers.containsKey('authorization') ||
        request.headers.containsKey('host')) {
      throw const FormatException(
        'Workload credentials require the configured API origin and exclusive authorization',
      );
    }
    final abort = request is http.Abortable ? request.abortTrigger : null;
    if (abort != null) {
      var stopped = false;
      abort
          .then(
            (_) {
              stopped = true;
            },
            onError: (Object _) {
              stopped = true;
            },
          )
          .ignore();
      await Future<void>.value();
      if (stopped) throw http.RequestAbortedException(uri);
      _ensureOpen();
    }
    final token = await Future.any<String>([
      if (abort != null)
        abort.then<String>((_) => throw http.RequestAbortedException(uri)),
      _credentials(),
    ]);
    _ensureOpen();
    final response = await _inner.send(
      _AuthenticatedRequest(request, token, abort),
    );
    // A one-shot upload may already have been consumed. Renew for the next
    // request without automatically replaying the rejected operation.
    if (response.statusCode == 401 && token == _cached) _cached = null;
    return http.StreamedResponse(
      response.stream,
      response.statusCode,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
      request: request,
      contentLength: response.contentLength,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
    );
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _cached = null;
    if (_stop case final stop? when !stop.isCompleted) stop.complete();
    if (_owned) _inner.close();
  }
}

/// Keep credentials off the original request, including after finalization
/// computes multipart boundaries and abortable wrappers mirror their headers.
final class _AuthenticatedRequest extends http.BaseRequest
    implements http.Abortable {
  _AuthenticatedRequest(this._source, this._token, this.abortTrigger)
    : super(_source.method, _source.url) {
    followRedirects = false;
    persistentConnection = _source.persistentConnection;
    _syncHeaders();
  }
  final http.BaseRequest _source;
  final String _token;
  @override
  final Future<void>? abortTrigger;

  void _syncHeaders() {
    if (_source.headers.containsKey('host') ||
        _source.headers.containsKey('authorization')) {
      throw const FormatException('Conflicting workload headers');
    }
    headers
      ..clear()
      ..addAll(_source.headers)
      ..['Authorization'] = 'Bearer $_token';
    contentLength = _source.contentLength;
  }

  @override
  http.ByteStream finalize() {
    final body = _source.finalize();
    _syncHeaders();
    super.finalize();
    return body;
  }
}
