import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// Billing Budget Window.
@immutable
class BillingBudgetWindow {
  /// Creates a [BillingBudgetWindow].
  const BillingBudgetWindow({
    required this.amount,
    required this.countsFor,
    required this.name,
    required this.resetsAt,
    required this.usagePercentage,
    required this.used,
    this.included,
  });

  /// What the budget pays at most in the window, in the budget currency.
  final double? amount;

  /// Whose usage the window counts: `customer` (the organization), `seat` (one
  /// seat, on a plan with seats: the seat the user asking holds, or the seat
  /// listed) or `user` (the user asking, alone).
  final String countsFor;

  /// The window: `month` for the budget's billing period (a member's seat month
  /// included, there), `seat_month` for a seat's own month in the list of the
  /// organization's seats, or a window inside the month, such as `week` or
  /// `5h`. A name this list doesn't show today may come later.
  final String name;

  /// When the window resets. Null for a user's window that starts with their
  /// next request.
  final String? resetsAt;

  /// Percentage of the window's amount used (0-100).
  final double usagePercentage;

  /// What the budget has paid in the window, in the budget currency.
  final double? used;

  /// Whether this window is included in the budget.
  final bool? included;

  /// Decodes a complete API payload.
  factory BillingBudgetWindow.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('amount')) {
      throw const FormatException('BillingBudgetWindow: missing amount');
    }
    if (json['counts_for'] == null) {
      throw const FormatException('BillingBudgetWindow: missing counts_for');
    }
    if (json['name'] == null) {
      throw const FormatException('BillingBudgetWindow: missing name');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('BillingBudgetWindow: missing resets_at');
    }
    if (json['usage_percentage'] == null) {
      throw const FormatException(
        'BillingBudgetWindow: missing usage_percentage',
      );
    }
    if (!json.containsKey('used')) {
      throw const FormatException('BillingBudgetWindow: missing used');
    }
    return BillingBudgetWindow(
      amount: json['amount'] == null
          ? null
          : (json['amount'] as num).toDouble(),
      countsFor: json['counts_for'] as String,
      name: json['name'] as String,
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      usagePercentage: (json['usage_percentage'] as num).toDouble(),
      used: json['used'] == null ? null : (json['used'] as num).toDouble(),
      included: json['included'] == null ? null : json['included'] as bool,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'counts_for': countsFor,
      'name': name,
      'resets_at': resetsAt,
      'usage_percentage': usagePercentage,
      'used': used,
      'included': ?included,
    };
  }

  /// Creates a copy with the supplied values.
  BillingBudgetWindow copyWith({
    Object? amount = unsetCopyWithValue,
    String? countsFor,
    String? name,
    Object? resetsAt = unsetCopyWithValue,
    double? usagePercentage,
    Object? used = unsetCopyWithValue,
    Object? included = unsetCopyWithValue,
  }) => BillingBudgetWindow(
    amount: amount == unsetCopyWithValue
        ? this.amount
        : (amount as num?)?.toDouble(),
    countsFor: countsFor ?? this.countsFor,
    name: name ?? this.name,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    usagePercentage: usagePercentage ?? this.usagePercentage,
    used: used == unsetCopyWithValue ? this.used : (used as num?)?.toDouble(),
    included: included == unsetCopyWithValue
        ? this.included
        : included as bool?,
  );

  @override
  bool operator ==(Object other) =>
      other is BillingBudgetWindow &&
      amount == other.amount &&
      countsFor == other.countsFor &&
      name == other.name &&
      resetsAt == other.resetsAt &&
      usagePercentage == other.usagePercentage &&
      used == other.used &&
      included == other.included;

  @override
  int get hashCode => Object.hashAll([
    amount,
    countsFor,
    name,
    resetsAt,
    usagePercentage,
    used,
    included,
  ]);

  @override
  String toString() =>
      'BillingBudgetWindow('
      'amount: $amount, '
      'countsFor: $countsFor, '
      'nameLength: ${name.length}, '
      'resetsAt: $resetsAt, '
      'usagePercentage: $usagePercentage, '
      'used: $used)';
}

/// My Spending Limits.
@immutable
class MySpendingLimits {
  /// Creates a [MySpendingLimits].
  const MySpendingLimits({
    required this.apiKeys,
    required this.blocked,
    required this.user,
  });

  /// The limits of the caller's API keys, or of the key the request is made
  /// with: only the keys that have one.
  final List<MyApiKeySpendingLimits> apiKeys;

  /// Whether requests made now would be refused on each product, and why: by
  /// any spending limit, the organization's and workspaces' included, or by any
  /// other rule, such as a used-up budget.
  final SpendingBlocksByProduct blocked;

  /// The user's limits: the caller's, or the API key's owner's. `null` for a
  /// service account's key.
  final MyUserSpendingLimits? user;

  /// Decodes a complete API payload.
  factory MySpendingLimits.fromJson(Map<String, dynamic> json) {
    if (json['api_keys'] == null) {
      throw const FormatException('MySpendingLimits: missing api_keys');
    }
    if (json['blocked'] == null) {
      throw const FormatException('MySpendingLimits: missing blocked');
    }
    if (!json.containsKey('user')) {
      throw const FormatException('MySpendingLimits: missing user');
    }
    return MySpendingLimits(
      apiKeys: (json['api_keys'] as List)
          .map(
            (item) =>
                MyApiKeySpendingLimits.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      blocked: SpendingBlocksByProduct.fromJson(
        json['blocked'] as Map<String, dynamic>,
      ),
      user: json['user'] == null
          ? null
          : MyUserSpendingLimits.fromJson(json['user'] as Map<String, dynamic>),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api_keys': apiKeys.map((item) => item.toJson()).toList(),
      'blocked': blocked.toJson(),
      'user': user?.toJson(),
    };
  }

  /// Creates a copy with the supplied values.
  MySpendingLimits copyWith({
    List<MyApiKeySpendingLimits>? apiKeys,
    SpendingBlocksByProduct? blocked,
    Object? user = unsetCopyWithValue,
  }) => MySpendingLimits(
    apiKeys: apiKeys ?? this.apiKeys,
    blocked: blocked ?? this.blocked,
    user: user == unsetCopyWithValue
        ? this.user
        : user as MyUserSpendingLimits?,
  );

  @override
  bool operator ==(Object other) =>
      other is MySpendingLimits &&
      valuesDeepEqual(apiKeys, other.apiKeys) &&
      blocked == other.blocked &&
      user == other.user;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(apiKeys), blocked, user]);

  @override
  String toString() =>
      'MySpendingLimits('
      'apiKeys: ${apiKeys.length}, '
      'blocked: $blocked, '
      'hasUser: ${user != null})';
}

/// My Api Key Spending Limits.
@immutable
class MyApiKeySpendingLimits {
  /// Creates a [MyApiKeySpendingLimits].
  const MyApiKeySpendingLimits({required this.apiKeyId, required this.limits});

  /// The API key.
  final String apiKeyId;

  /// The limits that hold the key.
  final List<MySpendingLimit> limits;

  /// Decodes a complete API payload.
  factory MyApiKeySpendingLimits.fromJson(Map<String, dynamic> json) {
    if (json['api_key_id'] == null) {
      throw const FormatException('MyApiKeySpendingLimits: missing api_key_id');
    }
    if (json['limits'] == null) {
      throw const FormatException('MyApiKeySpendingLimits: missing limits');
    }
    return MyApiKeySpendingLimits(
      apiKeyId: json['api_key_id'] as String,
      limits: (json['limits'] as List)
          .map((item) => MySpendingLimit.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api_key_id': apiKeyId,
      'limits': limits.map((item) => item.toJson()).toList(),
    };
  }

  /// Creates a copy with the supplied values.
  MyApiKeySpendingLimits copyWith({
    String? apiKeyId,
    List<MySpendingLimit>? limits,
  }) => MyApiKeySpendingLimits(
    apiKeyId: apiKeyId ?? this.apiKeyId,
    limits: limits ?? this.limits,
  );

  @override
  bool operator ==(Object other) =>
      other is MyApiKeySpendingLimits &&
      apiKeyId == other.apiKeyId &&
      valuesDeepEqual(limits, other.limits);

  @override
  int get hashCode => Object.hashAll([apiKeyId, valueDeepHashCode(limits)]);

  @override
  String toString() =>
      'MyApiKeySpendingLimits('
      'apiKeyId: $apiKeyId, '
      'limits: ${limits.length})';
}

/// My Spending Limit.
@immutable
class MySpendingLimit {
  /// Creates a [MySpendingLimit].
  const MySpendingLimit({
    required this.amount,
    required this.anchor,
    required this.currency,
    required this.id,
    required this.locked,
    required this.period,
    required this.periodCount,
    required this.product,
    required this.products,
    required this.reached,
    required this.resetsAt,
    required this.source,
    required this.used,
    required this.userGroupId,
  });

  /// The limit, a whole amount in `currency`.
  final int amount;

  /// Where windows start. Values include `calendar`, `start`, `first_use`.
  final String anchor;

  /// The limit's currency. Values include `EUR`, `USD`.
  final String currency;

  /// The limit's ID.
  final String id;

  /// Whether Mistral set the limit: the organization's admins can't change or
  /// delete it.
  final bool locked;

  /// The unit of the limit's window. `none` is a fixed amount, never reset.
  /// Values include `minute`, `hour`, `day`, `week`, `month`, `year`, `none`.
  final String period;

  /// How many periods a window lasts.
  final int periodCount;

  /// The usage the limit counts: `all`, `api`, `vibe_and_studio` (all of Vibe),
  /// or one of Vibe's parts, such as `vibe_code`. Values include `all`, `api`,
  /// `vibe_and_studio`, `vibe_code`, `vibe_work`, `ai_studio`, `agents`,
  /// `workflows`, `document_library`.
  final String product;

  /// The products `used` counts: fewer than `product` covers when a more
  /// specific limit holds the rest, such as the caller's own monthly limit on
  /// `api` beside a group's limit on `all`.
  final List<String> products;

  /// Whether `used` has reached `amount`.
  final bool reached;

  /// When the current window ends. `null` for a fixed amount, which never
  /// resets, and for a window from first use that hasn't started.
  final String? resetsAt;

  /// Where it comes from: `override` for the user's or key's own limit, `group`
  /// for a user group's allowance for each member, `default` for the default
  /// every user, or every API key, gets. Values include `override`, `group`,
  /// `default`.
  final String source;

  /// Spent in the current window, in `currency`.
  final double used;

  /// For a group's allowance for each member: the user group.
  final String? userGroupId;

  /// Decodes a complete API payload.
  factory MySpendingLimit.fromJson(Map<String, dynamic> json) {
    if (json['amount'] == null) {
      throw const FormatException('MySpendingLimit: missing amount');
    }
    if (json['anchor'] == null) {
      throw const FormatException('MySpendingLimit: missing anchor');
    }
    if (json['currency'] == null) {
      throw const FormatException('MySpendingLimit: missing currency');
    }
    if (json['id'] == null) {
      throw const FormatException('MySpendingLimit: missing id');
    }
    if (json['locked'] == null) {
      throw const FormatException('MySpendingLimit: missing locked');
    }
    if (json['period'] == null) {
      throw const FormatException('MySpendingLimit: missing period');
    }
    if (json['period_count'] == null) {
      throw const FormatException('MySpendingLimit: missing period_count');
    }
    if (json['product'] == null) {
      throw const FormatException('MySpendingLimit: missing product');
    }
    if (json['products'] == null) {
      throw const FormatException('MySpendingLimit: missing products');
    }
    if (json['reached'] == null) {
      throw const FormatException('MySpendingLimit: missing reached');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('MySpendingLimit: missing resets_at');
    }
    if (json['source'] == null) {
      throw const FormatException('MySpendingLimit: missing source');
    }
    if (json['used'] == null) {
      throw const FormatException('MySpendingLimit: missing used');
    }
    if (!json.containsKey('user_group_id')) {
      throw const FormatException('MySpendingLimit: missing user_group_id');
    }
    return MySpendingLimit(
      amount: json['amount'] as int,
      anchor: json['anchor'] as String,
      currency: json['currency'] as String,
      id: json['id'] as String,
      locked: json['locked'] as bool,
      period: json['period'] as String,
      periodCount: json['period_count'] as int,
      product: json['product'] as String,
      products: (json['products'] as List).cast<String>(),
      reached: json['reached'] as bool,
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      source: json['source'] as String,
      used: (json['used'] as num).toDouble(),
      userGroupId: json['user_group_id'] == null
          ? null
          : json['user_group_id'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'anchor': anchor,
      'currency': currency,
      'id': id,
      'locked': locked,
      'period': period,
      'period_count': periodCount,
      'product': product,
      'products': products,
      'reached': reached,
      'resets_at': resetsAt,
      'source': source,
      'used': used,
      'user_group_id': userGroupId,
    };
  }

  /// Creates a copy with the supplied values.
  MySpendingLimit copyWith({
    int? amount,
    String? anchor,
    String? currency,
    String? id,
    bool? locked,
    String? period,
    int? periodCount,
    String? product,
    List<String>? products,
    bool? reached,
    Object? resetsAt = unsetCopyWithValue,
    String? source,
    double? used,
    Object? userGroupId = unsetCopyWithValue,
  }) => MySpendingLimit(
    amount: amount ?? this.amount,
    anchor: anchor ?? this.anchor,
    currency: currency ?? this.currency,
    id: id ?? this.id,
    locked: locked ?? this.locked,
    period: period ?? this.period,
    periodCount: periodCount ?? this.periodCount,
    product: product ?? this.product,
    products: products ?? this.products,
    reached: reached ?? this.reached,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    source: source ?? this.source,
    used: used ?? this.used,
    userGroupId: userGroupId == unsetCopyWithValue
        ? this.userGroupId
        : userGroupId as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is MySpendingLimit &&
      amount == other.amount &&
      anchor == other.anchor &&
      currency == other.currency &&
      id == other.id &&
      locked == other.locked &&
      period == other.period &&
      periodCount == other.periodCount &&
      product == other.product &&
      valuesDeepEqual(products, other.products) &&
      reached == other.reached &&
      resetsAt == other.resetsAt &&
      source == other.source &&
      used == other.used &&
      userGroupId == other.userGroupId;

  @override
  int get hashCode => Object.hashAll([
    amount,
    anchor,
    currency,
    id,
    locked,
    period,
    periodCount,
    product,
    valueDeepHashCode(products),
    reached,
    resetsAt,
    source,
    used,
    userGroupId,
  ]);

  @override
  String toString() =>
      'MySpendingLimit('
      'amount: $amount, '
      'anchor: $anchor, '
      'currency: $currency, '
      'id: $id, '
      'locked: $locked, '
      'period: $period, '
      'periodCount: $periodCount, '
      'product: $product, '
      'products: ${products.length}, '
      'reached: $reached, '
      'resetsAt: $resetsAt, '
      'source: $source, '
      'used: $used, '
      'hasUserGroupId: ${userGroupId != null})';
}

/// My User Spending Limits.
@immutable
class MyUserSpendingLimits {
  /// Creates a [MyUserSpendingLimits].
  const MyUserSpendingLimits({required this.exempt, required this.limits});

  /// Whether an exemption, the user's own or a group's, frees them from the
  /// default every user gets, with no limit of their own instead.
  final bool exempt;

  /// The limits that hold the user.
  final List<MySpendingLimit> limits;

  /// Decodes a complete API payload.
  factory MyUserSpendingLimits.fromJson(Map<String, dynamic> json) {
    if (json['exempt'] == null) {
      throw const FormatException('MyUserSpendingLimits: missing exempt');
    }
    if (json['limits'] == null) {
      throw const FormatException('MyUserSpendingLimits: missing limits');
    }
    return MyUserSpendingLimits(
      exempt: json['exempt'] as bool,
      limits: (json['limits'] as List)
          .map((item) => MySpendingLimit.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'exempt': exempt,
      'limits': limits.map((item) => item.toJson()).toList(),
    };
  }

  /// Creates a copy with the supplied values.
  MyUserSpendingLimits copyWith({
    bool? exempt,
    List<MySpendingLimit>? limits,
  }) => MyUserSpendingLimits(
    exempt: exempt ?? this.exempt,
    limits: limits ?? this.limits,
  );

  @override
  bool operator ==(Object other) =>
      other is MyUserSpendingLimits &&
      exempt == other.exempt &&
      valuesDeepEqual(limits, other.limits);

  @override
  int get hashCode => Object.hashAll([exempt, valueDeepHashCode(limits)]);

  @override
  String toString() =>
      'MyUserSpendingLimits('
      'exempt: $exempt, '
      'limits: ${limits.length})';
}

/// Spending Block.
@immutable
class SpendingBlock {
  /// Creates a [SpendingBlock].
  const SpendingBlock({
    required this.limit,
    required this.message,
    required this.reason,
  });

  /// The spending limit behind a `spend_limit_*` reason. `null` for the other
  /// reasons.
  final SpendingBlockLimit? limit;

  /// The message a refused request carries.
  final String message;

  /// Why requests are refused, for example `spend_limit_user`,
  /// `spend_limit_api_key`, `spend_limit_workspace`, `spend_limit_org` or
  /// `api_budget_exhausted`. More reasons may be added.
  final String reason;

  /// Decodes a complete API payload.
  factory SpendingBlock.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('limit')) {
      throw const FormatException('SpendingBlock: missing limit');
    }
    if (json['message'] == null) {
      throw const FormatException('SpendingBlock: missing message');
    }
    if (json['reason'] == null) {
      throw const FormatException('SpendingBlock: missing reason');
    }
    return SpendingBlock(
      limit: json['limit'] == null
          ? null
          : SpendingBlockLimit.fromJson(json['limit'] as Map<String, dynamic>),
      message: json['message'] as String,
      reason: json['reason'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'limit': limit?.toJson(), 'message': message, 'reason': reason};
  }

  /// Creates a copy with the supplied values.
  SpendingBlock copyWith({
    Object? limit = unsetCopyWithValue,
    String? message,
    String? reason,
  }) => SpendingBlock(
    limit: limit == unsetCopyWithValue
        ? this.limit
        : limit as SpendingBlockLimit?,
    message: message ?? this.message,
    reason: reason ?? this.reason,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingBlock &&
      limit == other.limit &&
      message == other.message &&
      reason == other.reason;

  @override
  int get hashCode => Object.hashAll([limit, message, reason]);

  @override
  String toString() =>
      'SpendingBlock('
      'hasLimit: ${limit != null}, '
      'messageLength: ${message.length}, '
      'reasonLength: ${reason.length})';
}

/// Spending Block Limit.
@immutable
class SpendingBlockLimit {
  /// Creates a [SpendingBlockLimit].
  const SpendingBlockLimit({
    required this.amount,
    required this.currency,
    required this.locked,
    required this.period,
    required this.product,
    required this.resetsAt,
  });

  /// The limit, in `currency`.
  final double amount;

  /// The limit's currency.
  final String currency;

  /// Whether Mistral set the limit: the organization's admins can't raise it.
  final bool locked;

  /// The unit of the limit's window.
  final String period;

  /// The usage the limit counts.
  final String product;

  /// When the limit's window ends. `null` for a limit that never resets.
  final String? resetsAt;

  /// Decodes a complete API payload.
  factory SpendingBlockLimit.fromJson(Map<String, dynamic> json) {
    if (json['amount'] == null) {
      throw const FormatException('SpendingBlockLimit: missing amount');
    }
    if (json['currency'] == null) {
      throw const FormatException('SpendingBlockLimit: missing currency');
    }
    if (json['locked'] == null) {
      throw const FormatException('SpendingBlockLimit: missing locked');
    }
    if (json['period'] == null) {
      throw const FormatException('SpendingBlockLimit: missing period');
    }
    if (json['product'] == null) {
      throw const FormatException('SpendingBlockLimit: missing product');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('SpendingBlockLimit: missing resets_at');
    }
    return SpendingBlockLimit(
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      locked: json['locked'] as bool,
      period: json['period'] as String,
      product: json['product'] as String,
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'currency': currency,
      'locked': locked,
      'period': period,
      'product': product,
      'resets_at': resetsAt,
    };
  }

  /// Creates a copy with the supplied values.
  SpendingBlockLimit copyWith({
    double? amount,
    String? currency,
    bool? locked,
    String? period,
    String? product,
    Object? resetsAt = unsetCopyWithValue,
  }) => SpendingBlockLimit(
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    locked: locked ?? this.locked,
    period: period ?? this.period,
    product: product ?? this.product,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingBlockLimit &&
      amount == other.amount &&
      currency == other.currency &&
      locked == other.locked &&
      period == other.period &&
      product == other.product &&
      resetsAt == other.resetsAt;

  @override
  int get hashCode =>
      Object.hashAll([amount, currency, locked, period, product, resetsAt]);

  @override
  String toString() =>
      'SpendingBlockLimit('
      'amount: $amount, '
      'currency: $currency, '
      'locked: $locked, '
      'period: $period, '
      'product: $product, '
      'resetsAt: $resetsAt)';
}

/// Spending Blocks By Product.
@immutable
class SpendingBlocksByProduct {
  /// Creates a [SpendingBlocksByProduct].
  const SpendingBlocksByProduct({required this.api, required this.vibe});

  /// Why API requests are refused now. `null` when they aren't.
  final SpendingBlock? api;

  /// Why requests from Vibe, made with a Vibe API key, are refused now: a limit
  /// on all of Vibe or on Vibe Code holds them. `null` when they aren't.
  final SpendingBlock? vibe;

  /// Decodes a complete API payload.
  factory SpendingBlocksByProduct.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('api')) {
      throw const FormatException('SpendingBlocksByProduct: missing api');
    }
    if (!json.containsKey('vibe')) {
      throw const FormatException('SpendingBlocksByProduct: missing vibe');
    }
    return SpendingBlocksByProduct(
      api: json['api'] == null
          ? null
          : SpendingBlock.fromJson(json['api'] as Map<String, dynamic>),
      vibe: json['vibe'] == null
          ? null
          : SpendingBlock.fromJson(json['vibe'] as Map<String, dynamic>),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'api': api?.toJson(), 'vibe': vibe?.toJson()};
  }

  /// Creates a copy with the supplied values.
  SpendingBlocksByProduct copyWith({
    Object? api = unsetCopyWithValue,
    Object? vibe = unsetCopyWithValue,
  }) => SpendingBlocksByProduct(
    api: api == unsetCopyWithValue ? this.api : api as SpendingBlock?,
    vibe: vibe == unsetCopyWithValue ? this.vibe : vibe as SpendingBlock?,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingBlocksByProduct &&
      api == other.api &&
      vibe == other.vibe;

  @override
  int get hashCode => Object.hashAll([api, vibe]);

  @override
  String toString() =>
      'SpendingBlocksByProduct('
      'hasApi: ${api != null}, '
      'hasVibe: ${vibe != null})';
}
