part of 'genie_resource.dart';

/// Live Interactions on Developer v1beta. Get this from client.interactions.live.
///
/// Create and mint tokens on a trusted server. Use scoped tokens on clients.
/// Transport failures use [GenieConnectionException], shared with Genie.
class LiveInteractionsResource {
  final GenieResource _transport;

  /// Uses the same signaling and credentials as the Genie subresource.
  LiveInteractionsResource(this._transport);

  void _check([String? id]) {
    _transport.ensureNotClosed?.call();
    final config = _transport.config;
    if (config.apiMode != ApiMode.googleAI ||
        (config.interactionsApiVersion ?? config.apiVersion) !=
            ApiVersion.v1beta) {
      throw UnsupportedError('Live Interactions requires Developer v1beta.');
    }
    if (id != null &&
        (id.trim().isEmpty || id == '.' || id == '..' || id.contains('/'))) {
      throw ArgumentError('Expected a nonempty interaction ID.');
    }
  }

  /// Creates an interaction and returns the ID required for connection.
  Future<String> create(
    LiveInteractionOptions options, {
    Future<void>? abortTrigger,
  }) async {
    _check();
    final json = await _request('', options.toJson(), abortTrigger);
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Missing live interaction ID.');
    }
    return id;
  }

  /// Issues a reusable scoped token on a trusted server.
  Future<GenieAuthToken> createAuthToken(
    String id, {
    DateTime? expireTime,
    Future<void>? abortTrigger,
  }) async {
    _check(id);
    return GenieAuthToken.fromJson(
      await _request('/${Uri.encodeComponent(id)}/auth_tokens', {
        'expire_time': ?expireTime?.toUtc().toIso8601String(),
      }, abortTrigger),
    );
  }

  /// Revokes a full scoped token or its 64-character hexadecimal suffix.
  Future<void> revokeAuthToken(
    String id,
    String token, {
    Future<void>? abortTrigger,
  }) async {
    _check(id);
    final suffix = token.replaceFirst(RegExp('^auth_tokens/'), '');
    if (suffix.length != 64 || !RegExp(r'^[a-fA-F0-9]+$').hasMatch(suffix)) {
      throw ArgumentError('Expected a scoped token or 64 hexadecimal digits.');
    }
    await _request(
      '/${Uri.encodeComponent(id)}/auth_tokens/$suffix',
      null,
      abortTrigger,
    );
  }

  // The token occurs in the DELETE path. Keep these single-attempt calls
  // out of request logging, redirects and error-body decoding.
  Future<Map<String, dynamic>> _request(
    String path,
    Map<String, dynamic>? payload,
    Future<void>? abort,
  ) async {
    if (GenieResource._isWeb) {
      throw UnsupportedError(
        'Use a trusted server to manage live interactions.',
      );
    }
    final config = _transport.config;
    final deadline = ContinuationAbort(
      'Live interaction',
      config.timeout,
      abort,
    );
    try {
      final credentials = await deadline.race(
        Future<AuthCredentials?>.sync(
          () => config.authProvider?.getCredentials(),
        ),
      );
      if (credentials is! ApiKeyCredentials ||
          credentials.apiKey.trim().isEmpty ||
          GenieResource._isScopedToken(credentials.apiKey)) {
        throw const GenieConnectionException(
          message: 'A server API key is required.',
        );
      }
      _check();
      final url = _transport.requestBuilder.buildUrl(
        '/{version}/interactions$path',
        apiVersion: ApiVersion.v1beta,
      );
      final query = Map.of(url.queryParametersAll)
        ..removeWhere(
          (k, _) => GenieResource._credentialFields.contains(k.toLowerCase()),
        );
      final request =
          http.AbortableRequest(
              payload == null ? 'DELETE' : 'POST',
              Uri(
                scheme: url.scheme,
                host: url.host,
                port: url.hasPort ? url.port : null,
                path: url.path,
                queryParameters: query.isEmpty ? null : query,
              ),
              abortTrigger: deadline.future,
            )
            ..followRedirects = false
            ..headers.addAll({
              for (final header in config.defaultHeaders.entries)
                if (!GenieResource._credentialFields.contains(
                      header.key.toLowerCase(),
                    ) &&
                    !const {
                      'content-type',
                      'accept',
                      'api-revision',
                    }.contains(header.key.toLowerCase()))
                  header.key: header.value,
              'x-goog-api-key': credentials.apiKey,
              'accept': 'application/json',
              if (payload != null) 'content-type': 'application/json',
            });
      if (payload != null) request.body = jsonEncode(payload);
      deadline.check();
      final response = await deadline.race(_readResponse(request, deadline));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GenieConnectionException(
          message: 'Live request failed with HTTP ${response.statusCode}.',
          httpStatus: response.statusCode,
        );
      }
      if (payload == null) return {};
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on GenieConnectionException {
      rethrow;
    } catch (_) {
      deadline.check();
      throw const GenieConnectionException(
        message: 'Live request failed or returned an invalid response.',
      );
    } finally {
      deadline.close();
    }
  }

  Future<http.Response> _readResponse(
    http.BaseRequest request,
    ContinuationAbort deadline,
  ) async {
    final response = await _transport.httpClient.send(request);
    try {
      deadline.check();
    } catch (_) {
      response.stream.listen(null).cancel().ignore();
      rethrow;
    }
    final stream = StreamIterator(response.stream);
    deadline.future.then((_) => stream.cancel()).ignore();
    try {
      deadline.check();
      final bytes = <int>[];
      while (await stream.moveNext()) {
        deadline.check();
        bytes.addAll(stream.current);
      }
      deadline.check();
      return http.Response.bytes(bytes, response.statusCode);
    } finally {
      await stream.cancel();
    }
  }

  /// Creates directly on a server WebSocket. Await interaction.created for the ID.
  Future<LiveInteractionSession> start(
    LiveInteractionOptions options, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    _check();
    if (options.seed != null) {
      throw ArgumentError('Use REST creation for silent history.');
    }
    final create = options.toJson();
    final session = await _transport._openSocket(
      options.model.id,
      (transport, credential) => LiveInteractionSession.attach(
        transport,
        credential,
        options,
        timeout,
        create: create,
      ),
      live: true,
      create: true,
      timeout: timeout,
    );
    return session;
  }

  /// Attaches to a previously created interaction over WebSocket.
  ///
  /// Pass the original settings for local validation. Only the ID is sent.
  Future<LiveInteractionSession> connect(
    String id, {
    required LiveInteractionOptions options,
    String? authToken,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    _check(id);
    options.toJson();
    final session = await _transport._openSocket(
      id,
      (transport, credential) => LiveInteractionSession.attach(
        transport,
        credential,
        options,
        timeout,
        id: id,
      ),
      authToken: authToken,
      live: true,
      timeout: timeout,
    );
    return session;
  }

  /// Negotiates RTP audio and an ordered events channel. Attach local tracks
  /// to [peer] before calling. Set [hasLocalAudio] and [hasLocalVideo] for sending tracks.
  Future<LiveInteractionSession> connectWebRtc(
    String id, {
    required LiveInteractionOptions options,
    String? authToken,
    GenieWebRtcPeer? peer,
    bool hasLocalAudio = false,
    bool hasLocalVideo = false,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    _check(id);
    options.toJson();
    if (options.audioConfig?.manual == true ||
        ((hasLocalAudio || hasLocalVideo) && peer == null)) {
      throw ArgumentError(
        'WebRTC requires automatic VAD and a peer for local audio.',
      );
    }
    final session = await _transport._openRtc(
      id,
      (transport, credential) => LiveInteractionSession.attach(
        transport,
        credential,
        options,
        timeout,
        id: id,
      ),
      authToken: authToken,
      live: true,
      timeout: timeout,
      peer: peer,
      hasLocalAudio: hasLocalAudio,
      hasLocalVideo: hasLocalVideo,
    );
    return session;
  }
}
