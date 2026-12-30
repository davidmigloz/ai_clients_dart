import 'package:meta/meta.dart';

import '../../common/json_helpers.dart';
import '../responses_wire_data.dart';
import '../websocket/websocket_json_helpers.dart';

/// Log probability information for a token.
@immutable
class LogProb extends ResponsesWireData with ResponsesWireValue {
  /// The token string.
  final String token;

  /// The log probability of the token.
  final double logprob;

  /// Optional byte offsets for the token.
  final List<int>? bytes;

  /// Alternative tokens with their log probabilities.
  final List<TopLogProb>? topLogprobs;

  /// Creates a [LogProb].
  const LogProb({
    super.wire,
    required this.token,
    required this.logprob,
    this.bytes,
    this.topLogprobs,
  });

  /// Creates a [LogProb] from JSON.
  factory LogProb.fromJson(
    Map<String, dynamic> source, {
    bool streaming = false,
  }) {
    final json = snapshotResponsesJson(source, 'LogProb');
    return LogProb(
      token: requireJsonString(json['token'], 'LogProb.token'),
      logprob: _score(json['logprob']),
      bytes: _bytes(json['bytes']),
      topLogprobs: json['top_logprobs'] == null
          ? null
          : responseRows(
              json['top_logprobs'],
              'LogProb.top_logprobs',
              (row) => TopLogProb.fromJson(row, streaming: streaming),
            ),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'token': token,
    'logprob': logprob,
    if (bytes != null) 'bytes': bytes,
    if (topLogprobs != null)
      'top_logprobs': topLogprobs!.map((e) => e.toJson()).toList(),
  };

  @override
  String toString() => 'LogProb(logprob: $logprob)';
}

/// Alternative token with its log probability.
@immutable
class TopLogProb extends ResponsesWireData with ResponsesWireValue {
  /// The token string.
  final String? token;

  /// The log probability of the token.
  final double? logprob;

  /// Optional byte offsets for the token.
  final List<int>? bytes;

  /// Creates a [TopLogProb].
  const TopLogProb({
    super.wire,
    required this.token,
    required this.logprob,
    this.bytes,
  });

  /// Creates a [TopLogProb] from JSON.
  factory TopLogProb.fromJson(
    Map<String, dynamic> source, {
    bool streaming = false,
  }) {
    final json = snapshotResponsesJson(source, 'TopLogProb');
    return TopLogProb(
      token: streaming
          ? optionalJsonString(json, 'token', 'TopLogProb')
          : requireJsonString(json['token'], 'TopLogProb.token'),
      logprob: streaming && !json.containsKey('logprob')
          ? null
          : _score(json['logprob']),
      bytes: _bytes(json['bytes']),
      wire: ResponsesWireSnapshot(json),
    );
  }

  /// Converts to JSON.
  @override
  Map<String, dynamic> toJson() => responsesWireJson(this, _typedJson);

  Map<String, dynamic> _typedJson() => {
    'token': ?token,
    'logprob': ?logprob,
    if (bytes != null) 'bytes': bytes,
  };

  @override
  String toString() => 'TopLogProb(logprob: $logprob)';
}

double _score(Object? value) {
  if (value is! num) {
    throw const FormatException('TopLogProb.logprob expected a number');
  }
  return value.toDouble();
}

List<int>? _bytes(Object? value) {
  if (value == null) return null;
  if (value is! List) {
    throw const FormatException('LogProb.bytes: expected a list');
  }
  return List.unmodifiable([
    for (final (i, byte) in value.indexed)
      requireJsonInt(byte, 'LogProb.bytes[$i]'),
  ]);
}
