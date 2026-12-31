import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'copy_with_sentinel.dart';
import 'equality_helpers.dart';
import 'json_helpers.dart';

/// Log probability information for a token.
///
/// Provides detailed probability information for each token in the response,
/// useful for understanding model confidence and debugging.
@immutable
class Logprobs {
  /// Creates a [Logprobs].
  const Logprobs({
    this.content,
    this.refusal,
    this.textOffset,
    this.tokenLogprobs,
    this.tokens,
    this.topLogprobs,
    this.additionalProperties = const {},
  });

  /// Offsets in the legacy Completions text.
  final List<int>? textOffset;

  /// Per-token scores. A null entry means no score was provided.
  final List<double?>? tokenLogprobs;

  /// Legacy token strings in server order.
  final List<String>? tokens;

  /// Alternative scores keyed by token for each position.
  final List<Map<String, double>?>? topLogprobs;

  /// Explicit nulls and provider extensions retained during decoding.
  final Map<String, dynamic> additionalProperties;

  /// Reads either Chat token records or legacy parallel arrays.
  factory Logprobs.fromJson(Map<String, dynamic> json, {bool? legacy}) {
    final extra = Map.of(json);
    final chat = legacy == null
        ? json.containsKey('content') || json.containsKey('refusal')
        : !legacy;
    List<T>? array<T>(String field, T Function(Object?, String) decode) {
      if (chat != (field == 'content' || field == 'refusal')) return null;
      final value = json[field];
      if (value == null) return null;
      if (value is! List) {
        throw FormatException('Logprobs.$field: expected a list');
      }
      extra.remove(field);
      return List.unmodifiable([
        for (final (i, entry) in value.indexed)
          decode(entry, 'Logprobs.$field[$i]'),
      ]);
    }

    double score(Object? value, String path) {
      if (value is! num) throw FormatException('$path: expected a score');
      return value.toDouble();
    }

    TokenLogprob token(Object? entry, String path) =>
        TokenLogprob.fromJson(requireJsonObject(entry, path));
    return Logprobs(
      content: array('content', token),
      refusal: array('refusal', token),
      textOffset: array('text_offset', requireJsonInt),
      tokens: array('tokens', requireJsonString),
      tokenLogprobs: array(
        'token_logprobs',
        (v, path) => v == null ? null : score(v, path),
      ),
      topLogprobs: array(
        'top_logprobs',
        (v, path) => v == null
            ? null
            : Map<String, double>.unmodifiable(
                requireJsonObject(
                  v,
                  path,
                ).map((k, v) => MapEntry(k, score(v, path))),
              ),
      ),
      additionalProperties: freezeJsonObject(extra),
    );
  }

  /// Chat content token scores.
  final List<TokenLogprob>? content;

  /// A list of message refusal tokens with log probability information.
  final List<TokenLogprob>? refusal;

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'tokens': ?tokens,
    'text_offset': ?textOffset,
    'token_logprobs': ?tokenLogprobs,
    'top_logprobs': ?topLogprobs,
    if (content != null) 'content': content!.map((e) => e.toJson()).toList(),
    if (refusal != null) 'refusal': refusal!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy; nullable token lists can be explicitly cleared.
  Logprobs copyWith({
    Object? content = unsetCopyWithValue,
    Object? refusal = unsetCopyWithValue,
    List<int>? Function()? textOffset,
    List<String>? Function()? tokens,
    List<double?>? Function()? tokenLogprobs,
    List<Map<String, double>?>? Function()? topLogprobs,
  }) => Logprobs(
    additionalProperties: freezeJsonObject(
      Map.of(additionalProperties)..removeWhere(
        (key, _) => switch (key) {
          'content' => content != unsetCopyWithValue,
          'refusal' => refusal != unsetCopyWithValue,
          'tokens' => tokens != null,
          'text_offset' => textOffset != null,
          'token_logprobs' => tokenLogprobs != null,
          'top_logprobs' => topLogprobs != null,
          _ => false,
        },
      ),
    ),
    textOffset: textOffset == null ? this.textOffset : textOffset(),
    tokens: tokens == null ? this.tokens : tokens(),
    tokenLogprobs: tokenLogprobs == null ? this.tokenLogprobs : tokenLogprobs(),
    topLogprobs: topLogprobs == null ? this.topLogprobs : topLogprobs(),
    content: content == unsetCopyWithValue
        ? this.content
        : content == null
        ? null
        : List<TokenLogprob>.from(content as List<dynamic>),
    refusal: refusal == unsetCopyWithValue
        ? this.refusal
        : refusal == null
        ? null
        : List<TokenLogprob>.from(refusal as List<dynamic>),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Logprobs &&
          runtimeType == other.runtimeType &&
          mapsDeepEqual(toJson(), other.toJson());

  @override
  int get hashCode => mapDeepHashCode(toJson());

  @override
  String toString() =>
      'Logprobs(content: ${_listSummary(content)}, refusal: ${_listSummary(refusal)})';
}

/// Log probability information for a single token.
@immutable
class TokenLogprob {
  /// Immutable provider extensions and explicit nulls.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [TokenLogprob].
  const TokenLogprob({
    this.additionalProperties = const {},
    required this.token,
    required this.logprob,
    this.bytes,
    this.topLogprobs,
  });

  /// Creates a [TokenLogprob] from JSON.
  factory TokenLogprob.fromJson(Map<String, dynamic> json) {
    return TokenLogprob(
      additionalProperties: freezeJsonObject(
        Map.of(json)..removeWhere(
          (k, v) =>
              v != null &&
              const {'token', 'logprob', 'bytes', 'top_logprobs'}.contains(k),
        ),
      ),
      token: requireJsonString(json['token'], 'Logprobs.token'),
      logprob: _tokenScore(json['logprob']),
      bytes: _tokenBytes(json['bytes']),
      topLogprobs: json['top_logprobs'] == null
          ? null
          : responseRows(
              json['top_logprobs'],
              'Logprobs.top_logprobs',
              TopLogprob.fromJson,
            ),
    );
  }

  /// The token string.
  final String token;

  /// The log probability of this token.
  ///
  /// -9999.0 indicates the token was sampled from a partial output
  /// for continued generation.
  final double logprob;

  /// A list of integers representing the UTF-8 bytes representation of
  /// the token.
  ///
  /// Can be null if there is no bytes representation for the token.
  final List<int>? bytes;

  /// List of the most likely tokens and their log probability.
  final List<TopLogprob>? topLogprobs;

  /// The probability of this token (converted from log probability).
  double get probability => _logprobToProbability(logprob);

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'token': token,
    'logprob': logprob,
    if (bytes != null) 'bytes': bytes,
    if (topLogprobs != null)
      'top_logprobs': topLogprobs!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy; nullable bytes and alternatives can be explicitly cleared.
  TokenLogprob copyWith({
    String? token,
    double? logprob,
    Object? bytes = unsetCopyWithValue,
    Object? topLogprobs = unsetCopyWithValue,
  }) => TokenLogprob(
    additionalProperties: freezeJsonObject(
      Map.of(additionalProperties)..removeWhere(
        (k, _) => switch (k) {
          'bytes' => bytes != unsetCopyWithValue,
          'top_logprobs' => topLogprobs != unsetCopyWithValue,
          _ => false,
        },
      ),
    ),
    token: token ?? this.token,
    logprob: logprob ?? this.logprob,
    bytes: bytes == unsetCopyWithValue
        ? this.bytes
        : bytes == null
        ? null
        : List<int>.from(bytes as List<dynamic>),
    topLogprobs: topLogprobs == unsetCopyWithValue
        ? this.topLogprobs
        : topLogprobs == null
        ? null
        : List<TopLogprob>.from(topLogprobs as List<dynamic>),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TokenLogprob &&
          runtimeType == other.runtimeType &&
          token == other.token &&
          logprob == other.logprob &&
          listsEqual(bytes, other.bytes) &&
          listsEqual(topLogprobs, other.topLogprobs);

  @override
  int get hashCode =>
      Object.hash(token, logprob, listHash(bytes), listHash(topLogprobs));

  @override
  String toString() =>
      'TokenLogprob(token: $token, logprob: $logprob, '
      'bytes: ${_listSummary(bytes)}, topLogprobs: ${_listSummary(topLogprobs)})';
}

/// Information about a top log probability token alternative.
@immutable
class TopLogprob {
  /// Immutable provider extensions and explicit nulls.
  final Map<String, dynamic> additionalProperties;

  /// Creates a [TopLogprob].
  const TopLogprob({
    this.additionalProperties = const {},
    required this.token,
    required this.logprob,
    this.bytes,
  });

  /// Creates a [TopLogprob] from JSON.
  factory TopLogprob.fromJson(Map<String, dynamic> json) {
    return TopLogprob(
      additionalProperties: freezeJsonObject(
        Map.of(json)..removeWhere(
          (k, v) =>
              v != null && const {'token', 'logprob', 'bytes'}.contains(k),
        ),
      ),
      token: requireJsonString(json['token'], 'Logprobs.token'),
      logprob: _tokenScore(json['logprob']),
      bytes: _tokenBytes(json['bytes']),
    );
  }

  /// The token string.
  final String token;

  /// The log probability of this token.
  final double logprob;

  /// The UTF-8 bytes representation of the token.
  final List<int>? bytes;

  /// The probability of this token (converted from log probability).
  double get probability => _logprobToProbability(logprob);

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    ...additionalProperties,
    'token': token,
    'logprob': logprob,
    if (bytes != null) 'bytes': bytes,
  };

  /// Creates a copy; nullable bytes can be explicitly cleared.
  TopLogprob copyWith({
    String? token,
    double? logprob,
    Object? bytes = unsetCopyWithValue,
  }) => TopLogprob(
    additionalProperties: freezeJsonObject(
      Map.of(additionalProperties)..removeWhere(
        (k, _) => switch (k) {
          'bytes' => bytes != unsetCopyWithValue,
          _ => false,
        },
      ),
    ),
    token: token ?? this.token,
    logprob: logprob ?? this.logprob,
    bytes: bytes == unsetCopyWithValue
        ? this.bytes
        : bytes == null
        ? null
        : List<int>.from(bytes as List<dynamic>),
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TopLogprob &&
          runtimeType == other.runtimeType &&
          token == other.token &&
          logprob == other.logprob &&
          listsEqual(bytes, other.bytes);

  @override
  int get hashCode => Object.hash(token, logprob, listHash(bytes));

  @override
  String toString() =>
      'TopLogprob(token: $token, logprob: $logprob, '
      'bytes: ${_listSummary(bytes)})';
}

/// Converts a log probability to a regular probability.
double _logprobToProbability(double logprob) {
  // e^logprob = probability
  // Handle special case for very low log probabilities
  if (logprob <= -9998) return 0.0;
  return math.exp(logprob);
}

String _listSummary(List<dynamic>? list) =>
    list == null ? 'null' : '${list.length} items';

double _tokenScore(Object? value) {
  if (value is! num) {
    throw const FormatException('Logprobs.logprob: expected a number');
  }
  return value.toDouble();
}

List<int>? _tokenBytes(Object? value) {
  if (value == null) return null;
  if (value is! List || value.any((e) => e is! int || e < 0 || e > 255)) {
    throw const FormatException('Logprobs.bytes: expected bytes');
  }
  return List<int>.unmodifiable(value);
}
