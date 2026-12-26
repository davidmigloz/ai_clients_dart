import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../client/request_builder.dart';

import '../models/realtime/realtime.dart';
import '../utils/file_segment.dart';
import '../utils/private_agent_inspection_http.dart';
import 'base_resource.dart';

Map<String, String> _headers(
  RequestBuilder builder, {
  String accept = 'application/json',
  String? contentType = 'application/json',
}) => privateAgentInspectionExternal(null, () {
  final headers = builder.buildMultipartHeaders()
    ..removeWhere(
      (key, _) => const {'accept', 'content-type'}.contains(key.toLowerCase()),
    );
  return {...headers, 'Accept': accept, 'Content-Type': ?contentType};
}, redactDiagnostics: true);

T _decode<T>(http.Response response, T Function(String) parse) {
  try {
    return parse(utf8.decode(response.bodyBytes));
  } on Object {
    throw const FormatException('Invalid Realtime HTTP response');
  }
}

String _encode(Map<String, dynamic> json) {
  try {
    return jsonEncode(json);
  } on Object {
    throw const FormatException('Invalid Realtime HTTP request');
  }
}

/// Resource for Realtime HTTP API operations.
///
/// The Realtime HTTP API provides endpoints for creating sessions,
/// managing client secrets, and handling WebRTC calls.
///
/// Access this resource through [OpenAIClient.realtimeSessions].
///
/// ## Example
///
/// ```dart
/// // Create a realtime session and a separate ephemeral client secret
/// final secret = await client.realtimeSessions.createClientSecret(
///   RealtimeClientSecretCreateRequest(
///     session: RealtimeSessionCreateRequest(
///       model: 'gpt-realtime-2',
///       audio: RealtimeAudioConfig(
///         output: RealtimeAudioConfigOutput(voice: 'alloy'),
///       ),
///     ),
///   ),
/// );
///
/// // Use the client secret for WebSocket connection
/// final ws = await WebSocket.connect(
///   'wss://api.openai.com/v1/realtime',
///   headers: {'Authorization': 'Bearer ${secret.value}'},
/// );
/// ```
class RealtimeSessionsResource extends ResourceBase {
  /// Creates a [RealtimeSessionsResource].
  RealtimeSessionsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _clientSecretsEndpoint = '/realtime/client_secrets';

  RealtimeCallsResource? _calls;
  RealtimeTranslationsResource? _translations;

  /// Access to WebRTC call operations.
  RealtimeCallsResource get calls => _calls ??= RealtimeCallsResource(
    config: config,
    httpClient: httpClient,
    interceptorChain: interceptorChain,
    requestBuilder: requestBuilder,
    ensureNotClosed: ensureNotClosed,
  );

  /// Access to Realtime translation operations.
  ///
  /// Mirrors the Python SDK split (`client.realtime.client_secrets` /
  /// `client.realtime.calls`) — final user-facing path:
  /// `client.realtimeSessions.translations.createClientSecret(...)`.
  RealtimeTranslationsResource get translations =>
      _translations ??= RealtimeTranslationsResource(
        config: config,
        httpClient: httpClient,
        interceptorChain: interceptorChain,
        requestBuilder: requestBuilder,
        ensureNotClosed: ensureNotClosed,
      );

  /// Creates a client secret with custom configuration.
  ///
  /// This endpoint creates an ephemeral client secret with custom
  /// expiration settings and session configuration.
  ///
  /// ## Parameters
  ///
  /// - [request] - The client secret creation request.
  ///
  /// ## Returns
  ///
  /// A [RealtimeClientSecretCreateResponse] containing the client secret
  /// and associated session.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response = await client.realtimeSessions.createClientSecret(
  ///   RealtimeClientSecretCreateRequest(
  ///     expiresAfter: ExpiresAfter(anchor: 'created_at', seconds: 3600),
  ///     session: RealtimeSessionCreateRequest(
  ///       model: 'gpt-realtime-2',
  ///       audio: RealtimeAudioConfig(
  ///         output: RealtimeAudioConfigOutput(voice: 'shimmer'),
  ///       ),
  ///     ),
  ///   ),
  /// );
  ///
  /// print('Expires at: ${response.expiresAt}');
  /// ```
  Future<RealtimeClientSecretCreateResponse> createClientSecret(
    RealtimeClientSecretCreateRequest request, {
    Future<void>? abortTrigger,
  }) =>
      _postClientSecret(request.toJson, 'realtime', abortTrigger: abortTrigger);

  /// Creates an ephemeral client secret for a **transcription** session.
  ///
  /// Transcription sessions use a different shape than realtime sessions —
  /// they don't carry a `model` on the inner session payload. This helper
  /// posts to the same `/realtime/client_secrets` endpoint with the
  /// transcription discriminator (`type: 'transcription'`).
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response =
  ///     await client.realtimeSessions.createTranscriptionClientSecret(
  ///   RealtimeTranscriptionClientSecretCreateRequest(
  ///     session: RealtimeTranscriptionSessionCreateRequest(
  ///       audio: RealtimeTranscriptionSessionAudio(
  ///         input: RealtimeAudioConfigInput(
  ///           transcription: InputAudioTranscription(
  ///             model: 'gpt-realtime-whisper',
  ///           ),
  ///         ),
  ///       ),
  ///     ),
  ///   ),
  /// );
  /// ```
  Future<RealtimeClientSecretCreateResponse> createTranscriptionClientSecret(
    RealtimeTranscriptionClientSecretCreateRequest request, {
    Future<void>? abortTrigger,
  }) => _postClientSecret(
    request.toJson,
    'transcription',
    abortTrigger: abortTrigger,
  );

  Future<RealtimeClientSecretCreateResponse> _postClientSecret(
    Map<String, dynamic> Function() body,
    String family, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_clientSecretsEndpoint);
    final headers = _headers(requestBuilder);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = _encode(body());
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, (text) {
      final result = RealtimeClientSecretCreateResponse.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      );
      final session = result.session;
      if (session.type != family ||
          (session.object != 'realtime.session' &&
              !(family == 'transcription' &&
                  session.object == 'realtime.transcription_session'))) {
        throw const FormatException('Unexpected client secret session');
      }
      return result;
    });
  }
}

/// Resource for Realtime WebRTC call operations.
///
/// Provides access to WebRTC call management including creating,
/// accepting, hanging up, and transferring calls.
class RealtimeCallsResource extends ResourceBase {
  /// Creates a [RealtimeCallsResource].
  RealtimeCallsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _callsEndpoint = '/realtime/calls';

  /// Creates a WebRTC call with an SDP offer.
  ///
  /// This endpoint initiates a WebRTC call by sending an SDP offer
  /// and receiving an SDP answer that can be used to complete the
  /// WebRTC handshake.
  ///
  /// **Note:** This endpoint uses multipart/form-data and returns
  /// an SDP answer string (application/sdp).
  ///
  /// ## Parameters
  ///
  /// - [request] - The call creation request with SDP offer.
  ///
  /// ## Returns
  ///
  /// The SDP answer string. Use [createWithResponse] for the call ID.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final sdpAnswer = await client.realtimeSessions.calls.create(
  ///   RealtimeCallCreateRequest(
  ///     sdp: myPeerConnection.localDescription.sdp,
  ///     session: RealtimeSessionCreateRequest(
  ///       model: 'gpt-realtime-2',
  ///       audio: RealtimeAudioConfig(
  ///         output: RealtimeAudioConfigOutput(voice: 'alloy'),
  ///       ),
  ///     ),
  ///   ),
  /// );
  ///
  /// await myPeerConnection.setRemoteDescription(
  ///   RTCSessionDescription(sdpAnswer, 'answer'),
  /// );
  /// ```
  Future<String> create(
    RealtimeCallCreateRequest request, {
    Future<void>? abortTrigger,
  }) async =>
      (await createWithResponse(request, abortTrigger: abortTrigger)).sdp;

  /// Creates a call with typed multipart parts and retains the response headers.
  Future<RealtimeCallCreateResponse> createWithResponse(
    RealtimeCallCreateRequest request, {
    Future<void>? abortTrigger,
  }) => Future.sync(() {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_callsEndpoint);
    final offer = http.MultipartRequest('POST', url)
      ..headers.addAll(
        _headers(requestBuilder, accept: 'application/sdp', contentType: null),
      )
      ..files.add(
        http.MultipartFile.fromBytes(
          'sdp',
          utf8.encode(request.sdp),
          contentType: MediaType('application', 'sdp'),
        ),
      );
    if (request.session case final session?) {
      offer.files.add(
        http.MultipartFile.fromBytes(
          'session',
          utf8.encode(_encode(session.toSessionJson())),
          contentType: MediaType('application', 'json'),
        ),
      );
    }
    return _sendOffer(offer, abortTrigger);
  });

  /// Sends raw SDP using a client authenticated with an ephemeral session token.
  /// The server reads session configuration from that token. Configure the
  /// token on a separate client and keep standard API keys on your server.
  Future<RealtimeCallCreateResponse> createSdp(
    String sdp, {
    Future<void>? abortTrigger,
  }) => Future.sync(() {
    ensureNotClosed?.call();
    final offer = http.Request('POST', requestBuilder.buildUrl(_callsEndpoint))
      ..headers.addAll(
        _headers(
          requestBuilder,
          accept: 'application/sdp',
          contentType: 'application/sdp',
        ),
      )
      ..bodyBytes = utf8.encode(sdp);
    return _sendOffer(offer, abortTrigger);
  });

  Future<RealtimeCallCreateResponse> _sendOffer(
    http.BaseRequest offer,
    Future<void>? abortTrigger,
  ) async {
    final response = await interceptorChain.execute(
      offer,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return RealtimeCallCreateResponse(
      sdp: _decode(response, (text) => text),
      statusCode: response.statusCode,
      headers: response.headers,
    );
  }

  Future<void> _control(
    String callId,
    String action,
    Map<String, dynamic> Function()? body,
    Future<void>? abortTrigger,
  ) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '$_callsEndpoint/${fileSegment(callId)}/$action',
    );
    final request = http.Request('POST', url)
      ..headers.addAll(
        _headers(
          requestBuilder,
          accept: '*/*',
          contentType: body == null ? null : 'application/json',
        ),
      );
    if (body != null) request.body = _encode(body());
    await interceptorChain.execute(
      request,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
  }

  /// Accepts an incoming SIP call, optionally overriding the realtime
  /// session configuration.
  ///
  /// ## Parameters
  ///
  /// - [callId] - The ID of the call to accept.
  /// - [request] - Optional session configuration to apply on accept
  ///   (model, audio, instructions, tools, reasoning, tracing, …). When
  ///   omitted, the call is accepted with the server's default session.
  ///
  /// ## Example
  ///
  /// ```dart
  /// await client.realtimeSessions.calls.accept(
  ///   callId,
  ///   request: const RealtimeSessionCreateRequest(
  ///     model: 'gpt-realtime-2',
  ///     audio: RealtimeAudioConfig(
  ///       output: RealtimeAudioConfigOutput(voice: 'alloy'),
  ///     ),
  ///     instructions: 'Greet the caller in English.',
  ///   ),
  /// );
  /// ```
  Future<void> accept(
    String callId, {
    RealtimeSessionCreateRequest? request,
    Future<void>? abortTrigger,
  }) => _control(
    callId,
    'accept',
    (request ?? const RealtimeSessionCreateRequest()).toSessionJson,
    abortTrigger,
  );

  /// Hangs up an active call.
  ///
  /// ## Parameters
  ///
  /// - [callId] - The ID of the call to hang up.
  Future<void> hangup(String callId, {Future<void>? abortTrigger}) =>
      _control(callId, 'hangup', null, abortTrigger);

  /// Transfers a call to another destination.
  ///
  /// ## Parameters
  ///
  /// - [callId] - The ID of the call to transfer.
  /// - [request] - The transfer request with target URI.
  ///
  /// ## Example
  ///
  /// ```dart
  /// await client.realtimeSessions.calls.refer(
  ///   callId,
  ///   RealtimeCallReferRequest(targetUri: 'tel:+14155550123'),
  /// );
  /// ```
  Future<void> refer(
    String callId,
    RealtimeCallReferRequest request, {
    Future<void>? abortTrigger,
  }) => _control(callId, 'refer', request.toJson, abortTrigger);

  /// Rejects an incoming SIP call.
  ///
  /// ## Parameters
  ///
  /// - [callId] - The ID of the call to reject.
  /// - [request] - Optional rejection request with status code.
  ///
  /// ## Example
  ///
  /// ```dart
  /// await client.realtimeSessions.calls.reject(
  ///   callId,
  ///   request: RealtimeCallRejectRequest(statusCode: 486), // Busy Here
  /// );
  /// ```
  Future<void> reject(
    String callId, {
    RealtimeCallRejectRequest? request,
    Future<void>? abortTrigger,
  }) => _control(callId, 'reject', () => request?.toJson() ?? {}, abortTrigger);
}

/// Resource for Realtime translation operations.
///
/// Translation sessions continuously translate input audio into the configured
/// output language using `gpt-realtime-translate`.
class RealtimeTranslationsResource extends ResourceBase {
  /// Creates a [RealtimeTranslationsResource].
  RealtimeTranslationsResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  static const _translationClientSecretsEndpoint =
      '/realtime/translations/client_secrets';

  /// Creates a translation client secret with session configuration.
  ///
  /// `POST /realtime/translations/client_secrets`. Returns an ephemeral
  /// client secret that authenticates a translation WebSocket session.
  ///
  /// ## Example
  ///
  /// ```dart
  /// final response =
  ///     await client.realtimeSessions.translations.createClientSecret(
  ///   RealtimeTranslationClientSecretCreateRequest(
  ///     session: RealtimeTranslationSessionCreateRequest(
  ///       model: 'gpt-realtime-translate',
  ///       audio: RealtimeTranslationSessionAudio(
  ///         input: RealtimeTranslationSessionAudioInput(
  ///           transcription: RealtimeTranslationInputTranscription(
  ///             model: 'gpt-realtime-whisper',
  ///           ),
  ///         ),
  ///         output: RealtimeTranslationSessionAudioOutput(language: 'es'),
  ///       ),
  ///     ),
  ///   ),
  /// );
  ///
  /// print('Expires at: ${response.expiresAt}');
  /// ```
  Future<RealtimeTranslationClientSecretCreateResponse> createClientSecret(
    RealtimeTranslationClientSecretCreateRequest request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(_translationClientSecretsEndpoint);
    final headers = _headers(requestBuilder);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = _encode(request.toJson());
    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
      redactDiagnostics: true,
    );
    return _decode(response, (text) {
      final result = RealtimeTranslationClientSecretCreateResponse.fromJson(
        jsonDecode(text) as Map<String, dynamic>,
      );
      if (result.session.type != 'translation') {
        throw const FormatException('Unexpected translation session');
      }
      return result;
    });
  }
}
