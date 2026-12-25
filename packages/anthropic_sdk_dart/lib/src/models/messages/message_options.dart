import 'package:meta/meta.dart';

/// Beta continuation setting. Same-model tokens expire after 24 hours.
/// A token issued for a different model expires after five minutes.
@immutable
final class Resumption {
  /// Start a resumable request or continue the previous turn with its token.
  const Resumption.enabled({this.token}) : enabled = true;

  /// Opt out of continuation.
  const Resumption.disabled() : enabled = false, token = null;

  /// Decode the closed request union.
  factory Resumption.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'enabled' => Resumption.enabled(token: json['token'] as String?),
        'disabled' when !json.containsKey('token') =>
          const Resumption.disabled(),
        _ => throw const FormatException('Invalid resumption setting'),
      };

  /// Whether to request continuation tokens.
  final bool enabled;

  /// Sensitive continuation token. Omit on the initial request.
  final String? token;

  /// Serialize for the Messages API.
  Map<String, dynamic> toJson() => {
    'type': enabled ? 'enabled' : 'disabled',
    'token': ?token,
  };
  @override
  bool operator ==(Object other) =>
      other is Resumption && enabled == other.enabled && token == other.token;
  @override
  int get hashCode => Object.hash(enabled, token);
}

/// Destination for Messages charges in the linked billing beta.
enum BillTo {
  /// Charge the caller's organization.
  self('self'),

  /// Charge the customer linked to the selected user profile.
  userProfile('user_profile');

  const BillTo(this.value);

  /// Wire spelling.
  final String value;
}

/// Who pays for a Messages request. Requires linked billing access.
@immutable
final class BillingPolicy {
  /// The server defaults to [BillTo.self] when omitted.
  const BillingPolicy({this.billTo});

  /// Parse a writable policy without defaulting an unknown payer to self.
  factory BillingPolicy.fromJson(Map<String, dynamic> json) {
    if (json['type'] != 'billing_policy') {
      throw const FormatException('Expected billing_policy');
    }
    return BillingPolicy(
      billTo: switch (json['bill_to']) {
        null when !json.containsKey('bill_to') => null,
        'self' => BillTo.self,
        'user_profile' => BillTo.userProfile,
        _ => throw const FormatException('Invalid bill_to'),
      },
    );
  }

  /// Paying organization.
  final BillTo? billTo;

  /// Serialize for the Messages API.
  Map<String, dynamic> toJson() => {
    'type': 'billing_policy',
    'bill_to': ?billTo?.value,
  };
  @override
  bool operator ==(Object other) =>
      other is BillingPolicy && billTo == other.billTo;
  @override
  int get hashCode => billTo.hashCode;
}
