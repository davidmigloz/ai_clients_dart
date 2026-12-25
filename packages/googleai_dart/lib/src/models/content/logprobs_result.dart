import '../copy_with_sentinel.dart';

/// Token-level log probabilities.
class LogprobsResult {
  /// Sum of log probabilities for chosen tokens.
  final double? logProbabilitySum;

  /// Top K candidates per token.
  final List<TopCandidates>? topCandidates;

  /// Actually chosen tokens.
  final List<LogprobCandidate>? chosenCandidates;

  /// Creates a [LogprobsResult].
  const LogprobsResult({
    this.logProbabilitySum,
    this.topCandidates,
    this.chosenCandidates,
  });

  /// Creates a [LogprobsResult] from JSON.
  factory LogprobsResult.fromJson(Map<String, dynamic> json) => LogprobsResult(
    logProbabilitySum: (json['logProbabilitySum'] as num?)?.toDouble(),
    topCandidates: json['topCandidates'] != null
        ? (json['topCandidates'] as List)
              .map((e) => TopCandidates.fromJson(e as Map<String, dynamic>))
              .toList()
        : null,
    chosenCandidates: json['chosenCandidates'] != null
        ? (json['chosenCandidates'] as List)
              .map((e) => LogprobCandidate.fromJson(e as Map<String, dynamic>))
              .toList()
        : null,
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'logProbabilitySum': ?logProbabilitySum,
    if (topCandidates != null)
      'topCandidates': topCandidates!.map((e) => e.toJson()).toList(),
    if (chosenCandidates != null)
      'chosenCandidates': chosenCandidates!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  LogprobsResult copyWith({
    Object? logProbabilitySum = unsetCopyWithValue,
    Object? topCandidates = unsetCopyWithValue,
    Object? chosenCandidates = unsetCopyWithValue,
  }) {
    return LogprobsResult(
      logProbabilitySum: logProbabilitySum == unsetCopyWithValue
          ? this.logProbabilitySum
          : (logProbabilitySum as num?)?.toDouble(),
      topCandidates: topCandidates == unsetCopyWithValue
          ? this.topCandidates
          : topCandidates as List<TopCandidates>?,
      chosenCandidates: chosenCandidates == unsetCopyWithValue
          ? this.chosenCandidates
          : chosenCandidates as List<LogprobCandidate>?,
    );
  }
}

/// Top candidates for a token position.
class TopCandidates {
  /// List of candidate tokens with probabilities.
  final List<LogprobCandidate>? candidates;

  /// Creates a [TopCandidates].
  const TopCandidates({this.candidates});

  /// Creates a [TopCandidates] from JSON.
  factory TopCandidates.fromJson(Map<String, dynamic> json) => TopCandidates(
    candidates: json['candidates'] != null
        ? (json['candidates'] as List)
              .map((e) => LogprobCandidate.fromJson(e as Map<String, dynamic>))
              .toList()
        : null,
  );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (candidates != null)
      'candidates': candidates!.map((e) => e.toJson()).toList(),
  };

  /// Creates a copy with replaced values.
  TopCandidates copyWith({Object? candidates = unsetCopyWithValue}) {
    return TopCandidates(
      candidates: candidates == unsetCopyWithValue
          ? this.candidates
          : candidates as List<LogprobCandidate>?,
    );
  }
}

/// A single candidate token with its log probability.
class LogprobCandidate {
  /// Vocabulary token ID.
  final int? tokenId;

  /// The candidate token string.
  final String? token;

  /// The token's log probability.
  final double? logProbability;

  /// Creates a [LogprobCandidate].
  const LogprobCandidate({this.tokenId, this.token, this.logProbability});

  /// Creates a [LogprobCandidate] from JSON.
  factory LogprobCandidate.fromJson(Map<String, dynamic> json) =>
      LogprobCandidate(
        tokenId: json['tokenId'] as int?,
        token: json['token'] as String?,
        logProbability: (json['logProbability'] as num?)?.toDouble(),
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    'tokenId': ?tokenId,
    if (token != null) 'token': token,
    if (logProbability != null) 'logProbability': logProbability,
  };

  /// Creates a copy with replaced values.
  LogprobCandidate copyWith({
    Object? tokenId = unsetCopyWithValue,
    Object? token = unsetCopyWithValue,
    Object? logProbability = unsetCopyWithValue,
  }) {
    return LogprobCandidate(
      tokenId: tokenId == unsetCopyWithValue ? this.tokenId : tokenId as int?,
      token: token == unsetCopyWithValue ? this.token : token as String?,
      logProbability: logProbability == unsetCopyWithValue
          ? this.logProbability
          : logProbability as double?,
    );
  }
}
