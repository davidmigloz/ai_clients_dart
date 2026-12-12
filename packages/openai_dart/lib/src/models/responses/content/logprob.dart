import 'package:meta/meta.dart';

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
  factory LogProb.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'LogProb');
    return LogProb(
      token: json['token'] as String,
      logprob: (json['logprob'] as num).toDouble(),
      bytes: (json['bytes'] as List?)?.cast<int>(),
      topLogprobs: snapshotNullableResponsesList(
        (json['top_logprobs'] as List?)?.map(
          (e) => TopLogProb.fromJson(e as Map<String, dynamic>),
        ),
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
  String toString() =>
      'LogProb(token: $token, logprob: $logprob, bytes: $bytes, topLogprobs: $topLogprobs)';
}

/// Alternative token with its log probability.
@immutable
class TopLogProb extends ResponsesWireData with ResponsesWireValue {
  /// The token string.
  final String token;

  /// The log probability of the token.
  final double logprob;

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
  factory TopLogProb.fromJson(Map<String, dynamic> source) {
    final json = snapshotResponsesJson(source, 'TopLogProb');
    return TopLogProb(
      token: json['token'] as String,
      logprob: (json['logprob'] as num).toDouble(),
      bytes: (json['bytes'] as List?)?.cast<int>(),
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
  };

  @override
  String toString() =>
      'TopLogProb(token: $token, logprob: $logprob, bytes: $bytes)';
}
