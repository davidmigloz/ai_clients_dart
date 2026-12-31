import 'dart:async';
import 'dart:convert';

/// Parses Server-Sent Events (SSE) streams.
///
/// Cancellation and pause signals are forwarded to the byte stream, including
/// while no events arrive.
class SseParser {
  /// Parses a byte stream into SSE events.
  ///
  /// Returns a stream of parsed JSON objects from SSE data lines.
  /// [strictJson] reports malformed nonempty data frames and ignores
  /// plain-text pings. Error events preserve raw text including blank lines.
  /// For compatible servers, an unnamed
  /// `[DONE]` record ends the stream at the record boundary or EOF.
  Stream<Map<String, dynamic>> parse(
    Stream<List<int>> bytes, {
    bool strictJson = false,
  }) {
    StreamSubscription<String>? subscription;
    late StreamController<Map<String, dynamic>> controller;
    controller = StreamController<Map<String, dynamic>>(
      onListen: () {
        final sink = _SseSink(controller.sink, strictJson: strictJson);
        subscription = bytes
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(sink.add, onError: sink.addError, onDone: sink.close);
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () => subscription?.cancel().ignore(),
    );
    return controller.stream;
  }
}

class _SseSink implements EventSink<String> {
  final EventSink<Map<String, dynamic>> _output;
  final bool _strictJson;
  final _data = StringBuffer();
  bool _hasData = false;
  String? _event;
  bool _closed = false;

  _SseSink(this._output, {required this._strictJson});

  @override
  void add(String line) {
    if (_closed) return;
    if (line.isEmpty) {
      _flush();
      return;
    }
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    if (field != 'data' && field != 'event') return;
    final value = colon < 0
        ? ''
        : line.substring(
            line.startsWith(' ', colon + 1) ? colon + 2 : colon + 1,
          );
    if (field == 'event') {
      _event = value.isEmpty ? null : value;
    } else {
      if (_hasData) _data.write('\n');
      _data.write(value);
      _hasData = true;
    }
  }

  void _flush() {
    final event = _event;
    _event = null;
    if (!_hasData && (!_strictJson || event != 'error')) return;
    _hasData = false;
    var data = _data.toString();
    _data.clear();
    // Some compatible servers append the marker directly after a JSON
    // object. Only accept that form if the preceding object decodes.
    const suffix = '\n[DONE]';
    final marker = event == null && data.endsWith(suffix);
    if (event == null && data == '[DONE]') {
      _finish();
      return;
    }
    if (marker) data = data.substring(0, data.length - suffix.length);
    if (data.isEmpty && event != 'error' && !marker) return;
    try {
      final json = jsonDecode(data);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object in the SSE frame');
      }
      if (event != null) json['_event'] = event;
      _output.add(json);
      if (marker) _finish();
    } on FormatException catch (error, stackTrace) {
      if (event == 'error') {
        _output.add({'_event': 'error', '_rawData': data, 'type': 'error'});
      } else if (_strictJson && event != 'ping') {
        _output.addError(error, stackTrace);
      }
    }
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {
    if (_closed) return;
    _closed = true;
    _output
      ..addError(error, stackTrace)
      ..close();
  }

  @override
  void close() {
    if (_closed) return;
    _flush();
    _finish();
  }

  void _finish() {
    if (_closed) return;
    _closed = true;
    _output.close();
  }
}

/// Extension to handle SSE event types.
extension SseEventExtension on Map<String, dynamic> {
  /// Gets the SSE event type if available.
  String? get sseEventType => this['_event'] as String?;

  /// Creates a copy without the internal event type field.
  Map<String, dynamic> withoutEventType() {
    return Map<String, dynamic>.from(this)..remove('_event');
  }
}
