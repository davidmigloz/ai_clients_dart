import 'dart:convert';

/// Tokenization results for the supplied Vertex contents.
class ComputeTokensResponse {
  /// Creates a tokenization response.
  const ComputeTokensResponse({this.tokensInfo});

  /// Token groups corresponding to the request contents.
  final List<TokensInfo>? tokensInfo;

  /// Reads a Vertex tokenization response.
  factory ComputeTokensResponse.fromJson(Map<String, dynamic> json) =>
      ComputeTokensResponse(
        tokensInfo: (json['tokensInfo'] as List?)
            ?.map((item) => TokensInfo.fromJson(item as Map<String, dynamic>))
            .toList(),
      );

  /// Returns the JSON representation.
  Map<String, dynamic> toJson() => {
    'tokensInfo': ?tokensInfo?.map((e) => e.toJson()).toList(),
  };
}

/// Byte sequences and vocabulary IDs for one input.
class TokensInfo {
  /// Creates a token group.
  const TokensInfo({this.role, this.tokenIds, this.tokens});

  /// Corresponding content role.
  final String? role;

  /// Decimal int64 IDs in wire order.
  final List<String>? tokenIds;

  /// Raw token bytes. Individual tokens may split a UTF-8 character.
  final List<List<int>>? tokens;

  /// Parses base64 bytes and string or numeric token IDs.
  factory TokensInfo.fromJson(Map<String, dynamic> json) => TokensInfo(
    role: json['role'] as String?,
    tokenIds: (json['tokenIds'] as List?)?.map((id) {
      if (id is int || id is String && RegExp(r'^-?[0-9]+$').hasMatch(id)) {
        return id.toString();
      }
      throw const FormatException('Expected a decimal token ID');
    }).toList(),
    tokens: (json['tokens'] as List?)
        ?.map((v) => base64Decode(v as String))
        .toList(),
  );

  /// Serializes token bytes without a text conversion.
  Map<String, dynamic> toJson() => {
    'role': ?role,
    'tokenIds': ?tokenIds,
    'tokens': ?tokens?.map(base64Encode).toList(),
  };
}
