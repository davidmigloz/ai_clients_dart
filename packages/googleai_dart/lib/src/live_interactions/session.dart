import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:meta/meta.dart';
import 'package:web_socket/web_socket.dart';

import '../errors/exceptions.dart';
import '../genie/genie_transport.dart';
import '../models/interactions/content/content.dart';
import '../models/interactions/tools/tools.dart';
import 'options.dart';

/// Delivery of a discrete Live 1 input.
enum LiveInputMode {
  /// Wait for the current response.
  queue,

  /// Process the input immediately.
  immediate,

  /// Append context without requesting a response.
  silent,
}

/// Server event names, including the SDK standby signals.
enum LiveInteractionEventType {
  /// The `interaction.created` event.
  interactionCreated('interaction.created'),

  /// The `interaction.connected` event.
  interactionConnected('interaction.connected'),

  /// The `interaction.status_update` event.
  interactionStatusUpdate('interaction.status_update'),

  /// The `interaction.requires_reconnection` event.
  interactionRequiresReconnection('interaction.requires_reconnection'),

  /// The `interaction.completed` event.
  interactionCompleted('interaction.completed'),

  /// The `interaction.cancelled` event.
  interactionCancelled('interaction.cancelled'),

  /// The `output.audio.start` event.
  outputAudioStart('output.audio.start'),

  /// The `output.audio.append` event.
  outputAudioAppend('output.audio.append'),

  /// The `output.audio.stop` event.
  outputAudioStop('output.audio.stop'),

  /// The `output.transcript.start` event.
  outputTranscriptStart('output.transcript.start'),

  /// The `output.transcript.delta` event.
  outputTranscriptDelta('output.transcript.delta'),

  /// The `output.transcript.stop` event.
  outputTranscriptStop('output.transcript.stop'),

  /// The `output.interrupted` event.
  outputInterrupted('output.interrupted'),

  /// The `function_call` event.
  functionCall('function_call'),

  /// The `step.start` event.
  stepStart('step.start'),

  /// The `step.delta` event.
  stepDelta('step.delta'),

  /// The `step.stop` event.
  stepStop('step.stop'),

  /// The `usage_update` event.
  usageUpdate('usage_update'),

  /// The `media.standby` event.
  mediaStandby('media.standby'),

  /// The `media.active` event.
  mediaActive('media.active'),

  /// The `error` event.
  error('error'),

  /// A future event. Read the original name from the event payload.
  unknown('');

  /// Wire discriminator.
  final String wireName;
  const LiveInteractionEventType(this.wireName);
}

/// Live event with a lossless payload, including empty step envelopes.
class LiveInteractionEvent {
  /// Classified event.
  final LiveInteractionEventType type;

  /// Complete payload with diagnostic credentials redacted.
  final Map<String, dynamic> json;

  LiveInteractionEvent._(this.type, this.json);

  /// Decodes a single event without discarding unknown fields.
  factory LiveInteractionEvent.fromJson(Map<String, dynamic> json) {
    final name = json['event_type'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('Missing live event type.');
    }
    final id = json['interaction_id'];
    if (name == 'interaction.created' && (id is! String || id.trim().isEmpty)) {
      throw const FormatException('Missing interaction ID.');
    }
    return LiveInteractionEvent._(
      name == 'interaction.canceled'
          ? LiveInteractionEventType.interactionCancelled
          : LiveInteractionEventType.values.firstWhere(
              (e) => e.wireName == name,
              orElse: () => LiveInteractionEventType.unknown,
            ),
      json,
    );
  }

  /// Original event name.
  String get eventType => json['event_type'] as String;

  /// PCM data for output.audio.append, still base64 encoded.
  String? get data => json['data'] as String?;

  /// Audio stream identifier.
  String? get streamId => json['stream_id'] as String?;

  /// Transcript text fragment.
  String? get text => json['text'] as String?;

  /// Transcript correlation identifier.
  String? get transcriptId => json['transcript_id'] as String?;

  /// Speaker of the transcript.
  String? get source => json['source'] as String?;

  /// Interim or final.
  String? get transcriptionType => json['transcription_type'] as String?;

  /// Function call identifier.
  String? get callId => json['call_id'] as String?;

  /// Requested function.
  String? get name => json['name'] as String?;

  /// Function arguments.
  Map<String, dynamic>? get arguments =>
      json['arguments'] as Map<String, dynamic>?;

  /// Per-turn or cumulative counters, depending on billing mode.
  Map<String, dynamic>? get usage => json['usage'] as Map<String, dynamic>?;

  /// True for a turn-level idle transition.
  bool get isIdle =>
      type == LiveInteractionEventType.interactionStatusUpdate &&
      json['status'] == 'idle';
}

/// One WebSocket or WebRTC session. Consume [receive] immediately.
/// Reconnect explicitly using [id] after a reconnection notice and clean close.
class LiveInteractionSession {
  final GenieTransport _transport;
  final LiveInteractionOptions _options;
  final String _credential;
  final Duration _timeout;
  String? _id;
  bool _ended = false;
  bool _reconnect = false;
  bool _completed = false;
  bool _cancelling = false;
  final _queue = Queue<(LiveInteractionEvent, int)>();
  int _bytes = 0;
  late final StreamSubscription<WebSocketEvent> _subscription;
  StreamController<LiveInteractionEvent>? _receiver;
  Completer<void>? _completion;
  GenieConnectionException? _failure;
  Future<void>? _closing;
  bool _scheduled = false;

  /// Server ID, assigned on interaction.created for direct creation.
  String? get id => _id;

  bool get _duplex => _options.model == LiveInteractionModel.duplex;
  bool get _rtc => _transport is GenieRtcTransport;

  LiveInteractionSession._(
    this._transport,
    this._credential,
    this._options,
    this._timeout,
    this._id,
  );

  /// Attaches the event listener before sending the first frame.
  @internal
  factory LiveInteractionSession.attach(
    GenieTransport transport,
    String credential,
    LiveInteractionOptions options,
    Duration timeout, {
    String? id,
    Map<String, dynamic>? create,
  }) {
    final session = LiveInteractionSession._(
      transport,
      credential,
      options,
      timeout,
      id,
    );
    session._subscription = transport.events.listen(
      session._read,
      onError: (Object _) => session._fail('Live transport failed.'),
      onDone: () {
        if (session._rtc && session._reconnect) {
          session._end();
        } else {
          session._fail('Live transport closed unexpectedly.');
        }
      },
    );
    if (!session._rtc) {
      session._send(
        create == null ? 'interaction.connect' : 'interaction.create',
        {'id': ?id, ...?create},
      );
    }
    return session;
  }

  /// Sends a discrete Live 1 turn.
  void input(List<InteractionContent> content, {LiveInputMode? mode}) {
    if (_duplex) throw UnsupportedError('Duplex requires streaming audio.');
    final items = content.map((c) => c.toJson()).toList();
    if (items.isEmpty ||
        items.any(
          (item) =>
              item.containsKey('uri') ||
              (item['type'] == 'text'
                  ? item['text'] == null
                  : item['data'] == null),
        )) {
      throw ArgumentError('Live input requires text or inline media.');
    }
    _send('input', {'content': items, 'mode': ?mode?.name});
  }

  /// Streams 16 kHz mono PCM16. Duplex requires continuous audio during pauses.
  void appendAudio(List<int> pcm) {
    if (_rtc) throw UnsupportedError('WebRTC uses RTP audio.');
    if (pcm.isEmpty || pcm.length.isOdd) {
      throw ArgumentError('Expected PCM16 samples.');
    }
    _send('input.audio.append', {'data': base64Encode(pcm)});
  }

  /// Starts or ends speech when using manual VAD.
  void activity({required bool speaking}) {
    if (_rtc || _duplex || _options.audioConfig?.manual != true) {
      throw UnsupportedError('Activity markers require manual WebSocket VAD.');
    }
    _send(speaking ? 'input.audio.activity_start' : 'input.audio.activity_end');
  }

  /// Pauses the Live 1 microphone without triggering a manual turn.
  void stopAudio() {
    if (_rtc || _duplex) {
      throw UnsupportedError('Audio pause requires Live 1 WebSocket.');
    }
    _send('input.audio.stop');
  }

  /// Sends a JPEG frame. Limit the source to one frame per second.
  void appendVideo(List<int> jpeg, {String? streamId}) =>
      _send('input.video.append', {
        'data': base64Encode(jpeg),
        'mime_type': 'image/jpeg',
        'stream_id': ?streamId,
      });

  /// Responds to an asynchronous function call.
  void functionResult({
    required String callId,
    required String name,
    required Object result,
    bool isError = false,
  }) => _send('function_result', {
    'call_id': callId,
    'name': name,
    'result': result,
    'is_error': isError,
  });

  /// Replaces the supplied settings on an API-key session.
  void update({String? systemInstruction, List<InteractionTool>? tools}) {
    if (_credential.startsWith('auth_tokens/')) {
      throw UnsupportedError('Scoped sessions cannot update settings.');
    }
    if (systemInstruction == null && tools == null) {
      throw ArgumentError('Supply settings to update.');
    }
    final thinking = _options.generationConfig?.thinkingLevel?.name;
    if (!_duplex &&
        tools != null &&
        thinking != null &&
        thinking != 'minimal' &&
        !(_options.tools?.any((t) => t is FunctionTool) ?? false)) {
      throw UnsupportedError(
        'Tool updates with thinking require a custom function at creation.',
      );
    }
    if (_duplex &&
        (systemInstruction != null || tools!.any((t) => t is! FunctionTool))) {
      throw UnsupportedError('Duplex supports only custom function updates.');
    }
    _send('interaction.update', {
      'system_instruction': ?systemInstruction,
      'tools': ?tools?.map((t) => t.toJson()).toList(),
    });
  }

  void _send(String type, [Map<String, dynamic> fields = const {}]) {
    if (_ended || _cancelling || _completion != null) {
      throw StateError('The live session is ending.');
    }
    _write({'event_type': type, ...fields});
  }

  void _write(Map<String, dynamic> json) {
    final frame = jsonEncode(json);
    final limit = _transport.maxMessageSize;
    if (limit != null && utf8.encode(frame).length > limit) {
      throw ArgumentError('Message exceeds the WebRTC channel limit.');
    }
    try {
      _transport.sendText(frame);
    } catch (_) {
      _fail('Unable to write to the live transport.');
      throw _failure!;
    }
  }

  /// Buffers startup and paused events for one active consumer at a time.
  Stream<LiveInteractionEvent> receive() {
    late final StreamController<LiveInteractionEvent> receiver;
    receiver = StreamController(
      sync: true,
      onListen: () {
        if (_receiver != null) {
          scheduleMicrotask(() {
            receiver.addError(
              StateError('Only one live receiver may be active.'),
            );
            unawaited(receiver.close());
          });
          return;
        }
        _receiver = receiver;
        _drain();
      },
      onResume: _drain,
      onCancel: () {
        if (identical(_receiver, receiver)) _receiver = null;
      },
    );
    return receiver.stream;
  }

  void _drain() {
    if (_receiver == null || _scheduled) return;
    _scheduled = true;
    scheduleMicrotask(() {
      _scheduled = false;
      final receiver = _receiver;
      if (receiver == null || receiver.isClosed || receiver.isPaused) return;
      while (_queue.isNotEmpty &&
          !receiver.isPaused &&
          identical(receiver, _receiver)) {
        final (event, size) = _queue.removeFirst();
        _bytes -= size;
        receiver.add(event);
      }
      if (_ended && _queue.isEmpty && identical(receiver, _receiver)) {
        if (_failure != null) receiver.addError(_failure!);
        unawaited(receiver.close());
      }
    });
  }

  void _read(WebSocketEvent frame) {
    if (_ended) return;
    try {
      if (frame case CloseReceived(:final code)) {
        if (_reconnect && code == 1000) {
          _end();
        } else {
          _fail('Live transport closed before completion.', code);
        }
        return;
      }
      final text = frame is TextDataReceived
          ? frame.text
          : utf8.decode((frame as BinaryDataReceived).data);
      final raw = jsonDecode(text);
      final batch = switch (raw) {
        {'events': final List<dynamic> events} => events,
        _ => [raw],
      };
      for (final item in batch) {
        final json = item as Map<String, dynamic>;
        for (final key in ['error', 'status']) {
          if (json[key] != null) json[key] = _redact(json[key]);
        }
        final event = LiveInteractionEvent.fromJson(json);
        final length = utf8.encode(jsonEncode(json)).length;
        if (_queue.length >= 512 || _bytes + length > 16 * 1024 * 1024) {
          _fail('Live event backlog exceeded its limit.');
          return;
        }
        _bytes += length;
        _queue.add((event, length));
        switch (event.type) {
          case LiveInteractionEventType.interactionCreated:
            _id = json['interaction_id'] as String;
          case LiveInteractionEventType.interactionRequiresReconnection:
            _reconnect = true;
          case LiveInteractionEventType.interactionCompleted:
          case LiveInteractionEventType.interactionCancelled:
            _completed =
                event.type == LiveInteractionEventType.interactionCompleted;
            if (json['status'] case {
              'code': final int code,
            } when _completed && code != 0) {
              _completed = false;
              _fail('Live completion failed with RPC status $code.');
              return;
            }
            _end();
            return;
          case _:
            break;
        }
      }
      _drain();
    } catch (_) {
      _fail('Invalid live event frame.');
    }
  }

  Object? _redact(Object? value) => switch (value) {
    final String text =>
      text
          .replaceAll(_credential, '[redacted]')
          .replaceAll(
            RegExp(
              RegExp.escape(Uri.encodeComponent(_credential)),
              caseSensitive: false,
            ),
            '[redacted]',
          )
          .replaceAll(Uri.encodeQueryComponent(_credential), '[redacted]'),
    final Map<String, dynamic> map => map.map(
      (k, v) => MapEntry(_redact(k)! as String, _redact(v)),
    ),
    final List<dynamic> list => list.map(_redact).toList(),
    _ => value,
  };

  /// Requests clean completion and waits for the server acknowledgement.
  Future<void> complete({Duration? timeout}) async {
    if (_completed) return;
    if (_failure != null) throw _failure!;
    if (_ended) throw StateError('Live session has ended.');
    final wait = timeout ?? _timeout;
    if (wait <= Duration.zero) throw ArgumentError('Timeout must be positive.');
    if (_completion == null) {
      _send('interaction.complete');
      _completion = Completer<void>();
    }
    await _completion!.future.timeout(wait);
  }

  /// Requests cancellation. The terminal acknowledgement remains readable.
  Future<void> cancel({Duration? timeout}) async {
    if (_ended) return;
    final wait = timeout ?? _timeout;
    if (wait <= Duration.zero) throw ArgumentError('Timeout must be positive.');
    if (!_cancelling) {
      _cancelling = true;
      _write({'event_type': 'interaction.cancel'});
    }
    try {
      await _terminal.future.timeout(wait);
      if (_failure != null) throw _failure!;
    } finally {
      _end();
    }
  }

  final _terminal = Completer<void>();

  /// Disconnects locally and releases the peer. Drops buffered events.
  Future<void> detach() async {
    _queue.clear();
    _bytes = 0;
    if (!_ended) {
      try {
        _write({'event_type': 'interaction.disconnect'});
      } finally {
        _end();
      }
    }
    await _closing;
  }

  void _fail(String message, [int? code]) {
    if (_ended) return;
    _failure = GenieConnectionException(message: message, closeCode: code);
    _end();
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    _terminal.complete();
    if (_completed) {
      _completion?.complete();
    } else {
      _completion?.completeError(
        _failure ??
            const GenieConnectionException(
              message: 'No completion acknowledgement.',
            ),
      );
    }
    _drain();
    _closing = _close();
  }

  Future<void> _close() async {
    try {
      await _transport.close();
    } catch (_) {
      // The transport can already have closed remotely.
    } finally {
      await _subscription.cancel();
    }
  }
}
