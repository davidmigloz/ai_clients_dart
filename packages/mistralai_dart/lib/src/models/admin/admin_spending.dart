import 'package:meta/meta.dart';

import '../billing/spending_limits.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// Admin Api Key Usage.
@immutable
class AdminApiKeyUsage {
  /// Creates a [AdminApiKeyUsage].
  const AdminApiKeyUsage({
    required this.apiKeyId,
    required this.heldBy,
    required this.products,
    required this.resetsAt,
    required this.used,
  });

  /// The API key.
  final String apiKeyId;

  /// For the default: the limit that holds this user or key instead of it, when
  /// one does.
  final AdminHeldBy? heldBy;

  /// The products `used` counts.
  final List<String> products;

  /// When this window ends, for windows from first use.
  final String? resetsAt;

  /// Spent in the current window, in the limit's currency.
  final double used;

  /// Decodes a complete API payload.
  factory AdminApiKeyUsage.fromJson(Map<String, dynamic> json) {
    if (json['api_key_id'] == null) {
      throw const FormatException('AdminApiKeyUsage: missing api_key_id');
    }
    if (!json.containsKey('held_by')) {
      throw const FormatException('AdminApiKeyUsage: missing held_by');
    }
    if (json['products'] == null) {
      throw const FormatException('AdminApiKeyUsage: missing products');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('AdminApiKeyUsage: missing resets_at');
    }
    if (json['used'] == null) {
      throw const FormatException('AdminApiKeyUsage: missing used');
    }
    return AdminApiKeyUsage(
      apiKeyId: json['api_key_id'] as String,
      heldBy: json['held_by'] == null
          ? null
          : AdminHeldBy.fromJson(json['held_by'] as Map<String, dynamic>),
      products: (json['products'] as List).cast<String>(),
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      used: (json['used'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api_key_id': apiKeyId,
      'held_by': heldBy?.toJson(),
      'products': products,
      'resets_at': resetsAt,
      'used': used,
    };
  }

  /// Creates a copy with the supplied values.
  AdminApiKeyUsage copyWith({
    String? apiKeyId,
    Object? heldBy = unsetCopyWithValue,
    List<String>? products,
    Object? resetsAt = unsetCopyWithValue,
    double? used,
  }) => AdminApiKeyUsage(
    apiKeyId: apiKeyId ?? this.apiKeyId,
    heldBy: heldBy == unsetCopyWithValue ? this.heldBy : heldBy as AdminHeldBy?,
    products: products ?? this.products,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    used: used ?? this.used,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminApiKeyUsage &&
      apiKeyId == other.apiKeyId &&
      heldBy == other.heldBy &&
      valuesDeepEqual(products, other.products) &&
      resetsAt == other.resetsAt &&
      used == other.used;

  @override
  int get hashCode => Object.hashAll([
    apiKeyId,
    heldBy,
    valueDeepHashCode(products),
    resetsAt,
    used,
  ]);

  @override
  String toString() =>
      'AdminApiKeyUsage('
      'apiKeyId: $apiKeyId, '
      'hasHeldBy: ${heldBy != null}, '
      'products: ${products.length}, '
      'resetsAt: $resetsAt, '
      'used: $used)';
}

/// Admin Api Keys Usage.
@immutable
class AdminApiKeysUsage {
  /// Creates a [AdminApiKeysUsage].
  const AdminApiKeysUsage({
    required this.apiKeys,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  /// This page, largest spend first.
  final List<AdminApiKeyUsage> apiKeys;

  /// The page returned.
  final int page;

  /// The most API keys on a page.
  final int pageSize;

  /// How many API keys spent in the window.
  final int total;

  /// Decodes a complete API payload.
  factory AdminApiKeysUsage.fromJson(Map<String, dynamic> json) {
    if (json['api_keys'] == null) {
      throw const FormatException('AdminApiKeysUsage: missing api_keys');
    }
    if (json['page'] == null) {
      throw const FormatException('AdminApiKeysUsage: missing page');
    }
    if (json['page_size'] == null) {
      throw const FormatException('AdminApiKeysUsage: missing page_size');
    }
    if (json['total'] == null) {
      throw const FormatException('AdminApiKeysUsage: missing total');
    }
    return AdminApiKeysUsage(
      apiKeys: (json['api_keys'] as List)
          .map(
            (item) => AdminApiKeyUsage.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      total: json['total'] as int,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api_keys': apiKeys.map((item) => item.toJson()).toList(),
      'page': page,
      'page_size': pageSize,
      'total': total,
    };
  }

  /// Creates a copy with the supplied values.
  AdminApiKeysUsage copyWith({
    List<AdminApiKeyUsage>? apiKeys,
    int? page,
    int? pageSize,
    int? total,
  }) => AdminApiKeysUsage(
    apiKeys: apiKeys ?? this.apiKeys,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    total: total ?? this.total,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminApiKeysUsage &&
      valuesDeepEqual(apiKeys, other.apiKeys) &&
      page == other.page &&
      pageSize == other.pageSize &&
      total == other.total;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(apiKeys), page, pageSize, total]);

  @override
  String toString() =>
      'AdminApiKeysUsage('
      'apiKeys: ${apiKeys.length}, '
      'page: $page, '
      'pageSize: $pageSize, '
      'total: $total)';
}

/// Create Admin Exemption Request.
@immutable
class CreateAdminExemptionRequest {
  /// Creates a [CreateAdminExemptionRequest].
  const CreateAdminExemptionRequest({required this.target});

  /// Who is exempt: a user, from the default every user gets and their groups'
  /// limits for each member; an API key, from the default every API key gets;
  /// or each member of a user group, from the default every user gets.
  final SpendingExemptionTarget target;

  /// Decodes a complete API payload.
  factory CreateAdminExemptionRequest.fromJson(Map<String, dynamic> json) {
    if (json['target'] == null) {
      throw const FormatException(
        'CreateAdminExemptionRequest: missing target',
      );
    }
    return CreateAdminExemptionRequest(
      target: SpendingExemptionTarget.fromJson(
        json['target'] as Map<String, dynamic>,
      ),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'target': target.toJson()};
  }

  /// Creates a copy with the supplied values.
  CreateAdminExemptionRequest copyWith({SpendingExemptionTarget? target}) =>
      CreateAdminExemptionRequest(target: target ?? this.target);

  @override
  bool operator ==(Object other) =>
      other is CreateAdminExemptionRequest && target == other.target;

  @override
  int get hashCode => Object.hashAll([target]);

  @override
  String toString() =>
      'CreateAdminExemptionRequest('
      'target: $target)';
}

/// Admin Spending Exemption.
@immutable
class AdminSpendingExemption {
  /// Creates a [AdminSpendingExemption].
  const AdminSpendingExemption({
    required this.id,
    required this.locked,
    required this.setByActorMetadata,
    required this.setByActorType,
    required this.startsAt,
    required this.target,
    required this.updatedAt,
  });

  /// The exemption's ID.
  final String id;

  /// Whether Mistral set the exemption: it can't be deleted through this API.
  final bool locked;

  /// Who saved the exemption: their IDs.
  final Map<String, String> setByActorMetadata;

  /// Who saved the exemption. Values include `HUMAN`, `API_KEY`,
  /// `ADMIN_API_KEY`, `SERVICE_ACCOUNT`, `OTHER`.
  final String setByActorType;

  /// When the exemption was saved.
  final String startsAt;

  /// Who is exempt.
  final SpendingExemptionTarget target;

  /// When the exemption was last saved.
  final String updatedAt;

  /// Decodes a complete API payload.
  factory AdminSpendingExemption.fromJson(Map<String, dynamic> json) {
    if (json['id'] == null) {
      throw const FormatException('AdminSpendingExemption: missing id');
    }
    if (json['locked'] == null) {
      throw const FormatException('AdminSpendingExemption: missing locked');
    }
    if (json['set_by_actor_metadata'] == null) {
      throw const FormatException(
        'AdminSpendingExemption: missing set_by_actor_metadata',
      );
    }
    if (json['set_by_actor_type'] == null) {
      throw const FormatException(
        'AdminSpendingExemption: missing set_by_actor_type',
      );
    }
    if (json['starts_at'] == null) {
      throw const FormatException('AdminSpendingExemption: missing starts_at');
    }
    if (json['target'] == null) {
      throw const FormatException('AdminSpendingExemption: missing target');
    }
    if (json['updated_at'] == null) {
      throw const FormatException('AdminSpendingExemption: missing updated_at');
    }
    return AdminSpendingExemption(
      id: json['id'] as String,
      locked: json['locked'] as bool,
      setByActorMetadata: (json['set_by_actor_metadata'] as Map)
          .cast<String, String>(),
      setByActorType: json['set_by_actor_type'] as String,
      startsAt: json['starts_at'] as String,
      target: SpendingExemptionTarget.fromJson(
        json['target'] as Map<String, dynamic>,
      ),
      updatedAt: json['updated_at'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'locked': locked,
      'set_by_actor_metadata': setByActorMetadata,
      'set_by_actor_type': setByActorType,
      'starts_at': startsAt,
      'target': target.toJson(),
      'updated_at': updatedAt,
    };
  }

  /// Creates a copy with the supplied values.
  AdminSpendingExemption copyWith({
    String? id,
    bool? locked,
    Map<String, String>? setByActorMetadata,
    String? setByActorType,
    String? startsAt,
    SpendingExemptionTarget? target,
    String? updatedAt,
  }) => AdminSpendingExemption(
    id: id ?? this.id,
    locked: locked ?? this.locked,
    setByActorMetadata: setByActorMetadata ?? this.setByActorMetadata,
    setByActorType: setByActorType ?? this.setByActorType,
    startsAt: startsAt ?? this.startsAt,
    target: target ?? this.target,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminSpendingExemption &&
      id == other.id &&
      locked == other.locked &&
      valuesDeepEqual(setByActorMetadata, other.setByActorMetadata) &&
      setByActorType == other.setByActorType &&
      startsAt == other.startsAt &&
      target == other.target &&
      updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    locked,
    valueDeepHashCode(setByActorMetadata),
    setByActorType,
    startsAt,
    target,
    updatedAt,
  ]);

  @override
  String toString() =>
      'AdminSpendingExemption('
      'id: $id, '
      'locked: $locked, '
      'setByActorMetadata: ${setByActorMetadata.length}, '
      'setByActorType: $setByActorType, '
      'startsAt: $startsAt, '
      'target: $target, '
      'updatedAt: $updatedAt)';
}

/// Admin Spending Exemptions.
@immutable
class AdminSpendingExemptions {
  /// Creates a [AdminSpendingExemptions].
  const AdminSpendingExemptions({
    required this.exemptions,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  /// The exemptions on this page.
  final List<AdminSpendingExemption> exemptions;

  /// The page returned.
  final int page;

  /// The most exemptions on a page.
  final int pageSize;

  /// How many exemptions the organization has.
  final int total;

  /// Decodes a complete API payload.
  factory AdminSpendingExemptions.fromJson(Map<String, dynamic> json) {
    if (json['exemptions'] == null) {
      throw const FormatException(
        'AdminSpendingExemptions: missing exemptions',
      );
    }
    if (json['page'] == null) {
      throw const FormatException('AdminSpendingExemptions: missing page');
    }
    if (json['page_size'] == null) {
      throw const FormatException('AdminSpendingExemptions: missing page_size');
    }
    if (json['total'] == null) {
      throw const FormatException('AdminSpendingExemptions: missing total');
    }
    return AdminSpendingExemptions(
      exemptions: (json['exemptions'] as List)
          .map(
            (item) =>
                AdminSpendingExemption.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      total: json['total'] as int,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'exemptions': exemptions.map((item) => item.toJson()).toList(),
      'page': page,
      'page_size': pageSize,
      'total': total,
    };
  }

  /// Creates a copy with the supplied values.
  AdminSpendingExemptions copyWith({
    List<AdminSpendingExemption>? exemptions,
    int? page,
    int? pageSize,
    int? total,
  }) => AdminSpendingExemptions(
    exemptions: exemptions ?? this.exemptions,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    total: total ?? this.total,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminSpendingExemptions &&
      valuesDeepEqual(exemptions, other.exemptions) &&
      page == other.page &&
      pageSize == other.pageSize &&
      total == other.total;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(exemptions), page, pageSize, total]);

  @override
  String toString() =>
      'AdminSpendingExemptions('
      'exemptions: ${exemptions.length}, '
      'page: $page, '
      'pageSize: $pageSize, '
      'total: $total)';
}

/// Admin Held By.
@immutable
class AdminHeldBy {
  /// Creates a [AdminHeldBy].
  const AdminHeldBy({
    required this.amount,
    required this.limitId,
    required this.locked,
    required this.scope,
    required this.used,
  });

  /// `null` for an exemption.
  final int? amount;

  /// The limit that holds the user or key instead.
  final String limitId;

  /// Whether Mistral set the limit: it can't be changed or deleted through this
  /// API.
  final bool locked;

  /// `user`, `api_key` or `user_group`. Values include `org`, `workspace`,
  /// `user_group`, `user`, `api_key`.
  final String scope;

  /// What it counts for the user or key in its window, in its currency.
  final double? used;

  /// Decodes a complete API payload.
  factory AdminHeldBy.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('amount')) {
      throw const FormatException('AdminHeldBy: missing amount');
    }
    if (json['limit_id'] == null) {
      throw const FormatException('AdminHeldBy: missing limit_id');
    }
    if (json['locked'] == null) {
      throw const FormatException('AdminHeldBy: missing locked');
    }
    if (json['scope'] == null) {
      throw const FormatException('AdminHeldBy: missing scope');
    }
    if (!json.containsKey('used')) {
      throw const FormatException('AdminHeldBy: missing used');
    }
    return AdminHeldBy(
      amount: json['amount'] == null ? null : json['amount'] as int,
      limitId: json['limit_id'] as String,
      locked: json['locked'] as bool,
      scope: json['scope'] as String,
      used: json['used'] == null ? null : (json['used'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'limit_id': limitId,
      'locked': locked,
      'scope': scope,
      'used': used,
    };
  }

  /// Creates a copy with the supplied values.
  AdminHeldBy copyWith({
    Object? amount = unsetCopyWithValue,
    String? limitId,
    bool? locked,
    String? scope,
    Object? used = unsetCopyWithValue,
  }) => AdminHeldBy(
    amount: amount == unsetCopyWithValue ? this.amount : amount as int?,
    limitId: limitId ?? this.limitId,
    locked: locked ?? this.locked,
    scope: scope ?? this.scope,
    used: used == unsetCopyWithValue ? this.used : (used as num?)?.toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is AdminHeldBy &&
      amount == other.amount &&
      limitId == other.limitId &&
      locked == other.locked &&
      scope == other.scope &&
      used == other.used;

  @override
  int get hashCode => Object.hashAll([amount, limitId, locked, scope, used]);

  @override
  String toString() =>
      'AdminHeldBy('
      'amount: $amount, '
      'limitId: $limitId, '
      'locked: $locked, '
      'scope: $scope, '
      'used: $used)';
}

/// Create Admin Limit Request.
@immutable
class CreateAdminLimitRequest {
  /// Creates a [CreateAdminLimitRequest].
  const CreateAdminLimitRequest({
    required this.amount,
    this.anchor,
    this.anchorAt,
    this.emailAdmins,
    this.emailUser,
    required this.period,
    this.periodCount,
    this.product,
    required this.target,
  });

  /// The limit, a whole amount in the organization's currency. To exempt a
  /// user, an API key or a group's members from the defaults, use
  /// `/v1/admin/spending-limits/exemptions`.
  final int amount;

  /// Where windows start: `calendar` (on the minute, on the hour, at midnight,
  /// on Monday, on the 1st, on January 1, in UTC), `start` (from `anchor_at`),
  /// or `first_use` (each subject's first spend after its last window ended).
  /// Left out: `calendar`. Values include `calendar`, `start`, `first_use`.
  final String? anchor;

  /// With anchor `start` only, and required with it: when the first window
  /// starts.
  final String? anchorAt;

  /// Whether the organization's admins (a workspace's admins, for a workspace
  /// limit) get an email at 90% and 100% of the limit. Left out: false for a
  /// user's limit and a group's allowance for each member, true for the others.
  final bool? emailAdmins;

  /// Whether the user gets an email at 90% and 100% of the limit. A user's
  /// limit and a group's allowance for each member only. Left out: true for
  /// those.
  final bool? emailUser;

  /// The unit of the limit's window. `none` is a fixed amount, counted from
  /// when it's saved and never reset. Values include `minute`, `hour`, `day`,
  /// `week`, `month`, `year`, `none`.
  final String period;

  /// How many periods a window lasts, for example 6 with `hour` for six hours.
  /// Left out: 1. A fixed amount takes none.
  final int? periodCount;

  /// The usage the limit counts: `api`, `vibe_and_studio`, one of its parts
  /// (`vibe_code`, `vibe_work`, `ai_studio`, `agents`, `workflows`,
  /// `document_library`), or `all` of it. A limit on `vibe_and_studio` counts
  /// its parts. The default every API key gets is on `api` only. Values include
  /// `all`, `api`, `vibe_and_studio`, `vibe_code`, `vibe_work`, `ai_studio`,
  /// `agents`, `workflows`, `document_library`.
  final String? product;

  /// What the limit applies to.
  final SpendingLimitTarget target;

  /// Decodes a complete API payload.
  factory CreateAdminLimitRequest.fromJson(Map<String, dynamic> json) {
    if (json['amount'] == null) {
      throw const FormatException('CreateAdminLimitRequest: missing amount');
    }
    if (json['period'] == null) {
      throw const FormatException('CreateAdminLimitRequest: missing period');
    }
    if (json['target'] == null) {
      throw const FormatException('CreateAdminLimitRequest: missing target');
    }
    final result = CreateAdminLimitRequest(
      amount: json['amount'] as int,
      anchor: json['anchor'] == null ? null : json['anchor'] as String,
      anchorAt: json['anchor_at'] == null ? null : json['anchor_at'] as String,
      emailAdmins: json['email_admins'] == null
          ? null
          : json['email_admins'] as bool,
      emailUser: json['email_user'] == null ? null : json['email_user'] as bool,
      period: json['period'] as String,
      periodCount: json['period_count'] == null
          ? null
          : json['period_count'] as int,
      product: json['product'] == null ? null : json['product'] as String,
      target: SpendingLimitTarget.fromJson(
        json['target'] as Map<String, dynamic>,
      ),
    ).._validate();
    return result;
  }
  void _validate() {
    if (anchor != null &&
        !const {'calendar', 'start', 'first_use'}.contains(anchor)) {
      throw ArgumentError('Invalid anchor.');
    }
    if (!const {
      'day',
      'month',
      'hour',
      'week',
      'minute',
      'year',
      'none',
    }.contains(period)) {
      throw ArgumentError('Invalid period.');
    }
    if (product != null &&
        !const {
          'vibe_code',
          'workflows',
          'api',
          'all',
          'ai_studio',
          'document_library',
          'vibe_and_studio',
          'agents',
          'vibe_work',
        }.contains(product)) {
      throw ArgumentError('Invalid product.');
    }
    if (period == 'none' && (periodCount != null || anchor != null)) {
      throw ArgumentError('A fixed limit has no period count or anchor.');
    }
    if (target.type == 'every_api_key' && product != null && product != 'api') {
      throw ArgumentError('The default API key limit only counts API usage.');
    }
    if ((anchor == 'start') != (anchorAt != null)) {
      throw ArgumentError('anchorAt is required exactly for a start anchor.');
    }
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    _validate();
    return {
      'amount': amount,
      'anchor': ?anchor,
      'anchor_at': ?anchorAt,
      'email_admins': ?emailAdmins,
      'email_user': ?emailUser,
      'period': period,
      'period_count': ?periodCount,
      'product': ?product,
      'target': target.toJson(),
    };
  }

  /// Creates a copy with the supplied values.
  CreateAdminLimitRequest copyWith({
    int? amount,
    Object? anchor = unsetCopyWithValue,
    Object? anchorAt = unsetCopyWithValue,
    Object? emailAdmins = unsetCopyWithValue,
    Object? emailUser = unsetCopyWithValue,
    String? period,
    Object? periodCount = unsetCopyWithValue,
    Object? product = unsetCopyWithValue,
    SpendingLimitTarget? target,
  }) => CreateAdminLimitRequest(
    amount: amount ?? this.amount,
    anchor: anchor == unsetCopyWithValue ? this.anchor : anchor as String?,
    anchorAt: anchorAt == unsetCopyWithValue
        ? this.anchorAt
        : anchorAt as String?,
    emailAdmins: emailAdmins == unsetCopyWithValue
        ? this.emailAdmins
        : emailAdmins as bool?,
    emailUser: emailUser == unsetCopyWithValue
        ? this.emailUser
        : emailUser as bool?,
    period: period ?? this.period,
    periodCount: periodCount == unsetCopyWithValue
        ? this.periodCount
        : periodCount as int?,
    product: product == unsetCopyWithValue ? this.product : product as String?,
    target: target ?? this.target,
  );

  @override
  bool operator ==(Object other) =>
      other is CreateAdminLimitRequest &&
      amount == other.amount &&
      anchor == other.anchor &&
      anchorAt == other.anchorAt &&
      emailAdmins == other.emailAdmins &&
      emailUser == other.emailUser &&
      period == other.period &&
      periodCount == other.periodCount &&
      product == other.product &&
      target == other.target;

  @override
  int get hashCode => Object.hashAll([
    amount,
    anchor,
    anchorAt,
    emailAdmins,
    emailUser,
    period,
    periodCount,
    product,
    target,
  ]);

  @override
  String toString() =>
      'CreateAdminLimitRequest('
      'amount: $amount, '
      'anchor: $anchor, '
      'anchorAt: $anchorAt, '
      'emailAdmins: $emailAdmins, '
      'emailUser: $emailUser, '
      'period: $period, '
      'periodCount: $periodCount, '
      'product: $product, '
      'target: $target)';
}

/// Admin Spending Limit.
@immutable
class AdminSpendingLimit {
  /// Creates a [AdminSpendingLimit].
  const AdminSpendingLimit({
    required this.amount,
    required this.anchor,
    required this.anchorAt,
    required this.currency,
    required this.emailAdmins,
    required this.emailUser,
    required this.groupKind,
    required this.id,
    required this.locked,
    required this.period,
    required this.periodCount,
    required this.product,
    required this.resetsAt,
    required this.scope,
    required this.setByActorMetadata,
    required this.setByActorType,
    required this.startsAt,
    required this.subjectId,
    required this.target,
    required this.updatedAt,
    required this.used,
  });

  /// The limit, in `currency`. `null` for an exemption.
  final int? amount;

  /// Where windows start. Values include `calendar`, `start`, `first_use`.
  final String anchor;

  /// With anchor `start`: when windows start.
  final String? anchorAt;

  /// The limit's currency. Values include `EUR`, `USD`.
  final String currency;

  /// Whether the admins get the limit's emails.
  final bool emailAdmins;

  /// Whether the user gets the limit's emails.
  final bool emailUser;

  /// Deprecated: read `target`. User group limits only. Values include `pool`,
  /// `per_member`.
  final String? groupKind;

  /// The limit's ID.
  final String id;

  /// Whether Mistral set the limit: it can't be changed or deleted through this
  /// API.
  final bool locked;

  /// The unit of the limit's window. Values include `minute`, `hour`, `day`,
  /// `week`, `month`, `year`, `none`.
  final String period;

  /// How many periods a window lasts.
  final int periodCount;

  /// The usage the limit counts. Values include `all`, `api`,
  /// `vibe_and_studio`, `vibe_code`, `vibe_work`, `ai_studio`, `agents`,
  /// `workflows`, `document_library`.
  final String product;

  /// When the current window ends. `null` for a fixed amount, which never
  /// resets, and for windows from first use that aren't one subject's.
  /// Deprecated: read it from `/v1/admin/spending-limits/{limit_id}/spend`.
  /// `null` while the spend can't be read.
  final String? resetsAt;

  /// Deprecated: read `target`. What the limit applies to: the organization, a
  /// workspace, a user group, a user or an API key. Values include `org`,
  /// `workspace`, `user_group`, `user`, `api_key`.
  final String scope;

  /// Who last saved the limit: their IDs.
  final Map<String, String> setByActorMetadata;

  /// Who last saved the limit. Values include `HUMAN`, `API_KEY`,
  /// `ADMIN_API_KEY`, `SERVICE_ACCOUNT`, `OTHER`.
  final String setByActorType;

  /// When the limit was saved: spend from before may not count toward it.
  final String startsAt;

  /// Deprecated: read `target`. The workspace, user group, user or API key the
  /// limit applies to. Left out for the organization, and for the default every
  /// user (scope `user`), or every API key (scope `api_key`), without a limit
  /// of their own gets.
  final String? subjectId;

  /// What the limit applies to.
  final SpendingLimitTarget target;

  /// When the limit was last saved.
  final String updatedAt;

  /// Spent in the current window, in `currency`. `null` when each user or key
  /// is counted on their own (the defaults, a group's allowance for each
  /// member) and for an exemption. Deprecated: read it from
  /// `/v1/admin/spending-limits/{limit_id}/spend`. `null` while the spend can't
  /// be read.
  final double? used;

  /// Decodes a complete API payload.
  factory AdminSpendingLimit.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('amount')) {
      throw const FormatException('AdminSpendingLimit: missing amount');
    }
    if (json['anchor'] == null) {
      throw const FormatException('AdminSpendingLimit: missing anchor');
    }
    if (!json.containsKey('anchor_at')) {
      throw const FormatException('AdminSpendingLimit: missing anchor_at');
    }
    if (json['currency'] == null) {
      throw const FormatException('AdminSpendingLimit: missing currency');
    }
    if (json['email_admins'] == null) {
      throw const FormatException('AdminSpendingLimit: missing email_admins');
    }
    if (json['email_user'] == null) {
      throw const FormatException('AdminSpendingLimit: missing email_user');
    }
    if (!json.containsKey('group_kind')) {
      throw const FormatException('AdminSpendingLimit: missing group_kind');
    }
    if (json['id'] == null) {
      throw const FormatException('AdminSpendingLimit: missing id');
    }
    if (json['locked'] == null) {
      throw const FormatException('AdminSpendingLimit: missing locked');
    }
    if (json['period'] == null) {
      throw const FormatException('AdminSpendingLimit: missing period');
    }
    if (json['period_count'] == null) {
      throw const FormatException('AdminSpendingLimit: missing period_count');
    }
    if (json['product'] == null) {
      throw const FormatException('AdminSpendingLimit: missing product');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('AdminSpendingLimit: missing resets_at');
    }
    if (json['scope'] == null) {
      throw const FormatException('AdminSpendingLimit: missing scope');
    }
    if (json['set_by_actor_metadata'] == null) {
      throw const FormatException(
        'AdminSpendingLimit: missing set_by_actor_metadata',
      );
    }
    if (json['set_by_actor_type'] == null) {
      throw const FormatException(
        'AdminSpendingLimit: missing set_by_actor_type',
      );
    }
    if (json['starts_at'] == null) {
      throw const FormatException('AdminSpendingLimit: missing starts_at');
    }
    if (!json.containsKey('subject_id')) {
      throw const FormatException('AdminSpendingLimit: missing subject_id');
    }
    if (json['target'] == null) {
      throw const FormatException('AdminSpendingLimit: missing target');
    }
    if (json['updated_at'] == null) {
      throw const FormatException('AdminSpendingLimit: missing updated_at');
    }
    if (!json.containsKey('used')) {
      throw const FormatException('AdminSpendingLimit: missing used');
    }
    return AdminSpendingLimit(
      amount: json['amount'] == null ? null : json['amount'] as int,
      anchor: json['anchor'] as String,
      anchorAt: json['anchor_at'] == null ? null : json['anchor_at'] as String,
      currency: json['currency'] as String,
      emailAdmins: json['email_admins'] as bool,
      emailUser: json['email_user'] as bool,
      groupKind: json['group_kind'] == null
          ? null
          : json['group_kind'] as String,
      id: json['id'] as String,
      locked: json['locked'] as bool,
      period: json['period'] as String,
      periodCount: json['period_count'] as int,
      product: json['product'] as String,
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      scope: json['scope'] as String,
      setByActorMetadata: (json['set_by_actor_metadata'] as Map)
          .cast<String, String>(),
      setByActorType: json['set_by_actor_type'] as String,
      startsAt: json['starts_at'] as String,
      subjectId: json['subject_id'] == null
          ? null
          : json['subject_id'] as String,
      target: SpendingLimitTarget.fromJson(
        json['target'] as Map<String, dynamic>,
      ),
      updatedAt: json['updated_at'] as String,
      used: json['used'] == null ? null : (json['used'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'anchor': anchor,
      'anchor_at': anchorAt,
      'currency': currency,
      'email_admins': emailAdmins,
      'email_user': emailUser,
      'group_kind': groupKind,
      'id': id,
      'locked': locked,
      'period': period,
      'period_count': periodCount,
      'product': product,
      'resets_at': resetsAt,
      'scope': scope,
      'set_by_actor_metadata': setByActorMetadata,
      'set_by_actor_type': setByActorType,
      'starts_at': startsAt,
      'subject_id': subjectId,
      'target': target.toJson(),
      'updated_at': updatedAt,
      'used': used,
    };
  }

  /// Creates a copy with the supplied values.
  AdminSpendingLimit copyWith({
    Object? amount = unsetCopyWithValue,
    String? anchor,
    Object? anchorAt = unsetCopyWithValue,
    String? currency,
    bool? emailAdmins,
    bool? emailUser,
    Object? groupKind = unsetCopyWithValue,
    String? id,
    bool? locked,
    String? period,
    int? periodCount,
    String? product,
    Object? resetsAt = unsetCopyWithValue,
    String? scope,
    Map<String, String>? setByActorMetadata,
    String? setByActorType,
    String? startsAt,
    Object? subjectId = unsetCopyWithValue,
    SpendingLimitTarget? target,
    String? updatedAt,
    Object? used = unsetCopyWithValue,
  }) => AdminSpendingLimit(
    amount: amount == unsetCopyWithValue ? this.amount : amount as int?,
    anchor: anchor ?? this.anchor,
    anchorAt: anchorAt == unsetCopyWithValue
        ? this.anchorAt
        : anchorAt as String?,
    currency: currency ?? this.currency,
    emailAdmins: emailAdmins ?? this.emailAdmins,
    emailUser: emailUser ?? this.emailUser,
    groupKind: groupKind == unsetCopyWithValue
        ? this.groupKind
        : groupKind as String?,
    id: id ?? this.id,
    locked: locked ?? this.locked,
    period: period ?? this.period,
    periodCount: periodCount ?? this.periodCount,
    product: product ?? this.product,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    scope: scope ?? this.scope,
    setByActorMetadata: setByActorMetadata ?? this.setByActorMetadata,
    setByActorType: setByActorType ?? this.setByActorType,
    startsAt: startsAt ?? this.startsAt,
    subjectId: subjectId == unsetCopyWithValue
        ? this.subjectId
        : subjectId as String?,
    target: target ?? this.target,
    updatedAt: updatedAt ?? this.updatedAt,
    used: used == unsetCopyWithValue ? this.used : (used as num?)?.toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is AdminSpendingLimit &&
      amount == other.amount &&
      anchor == other.anchor &&
      anchorAt == other.anchorAt &&
      currency == other.currency &&
      emailAdmins == other.emailAdmins &&
      emailUser == other.emailUser &&
      groupKind == other.groupKind &&
      id == other.id &&
      locked == other.locked &&
      period == other.period &&
      periodCount == other.periodCount &&
      product == other.product &&
      resetsAt == other.resetsAt &&
      scope == other.scope &&
      valuesDeepEqual(setByActorMetadata, other.setByActorMetadata) &&
      setByActorType == other.setByActorType &&
      startsAt == other.startsAt &&
      subjectId == other.subjectId &&
      target == other.target &&
      updatedAt == other.updatedAt &&
      used == other.used;

  @override
  int get hashCode => Object.hashAll([
    amount,
    anchor,
    anchorAt,
    currency,
    emailAdmins,
    emailUser,
    groupKind,
    id,
    locked,
    period,
    periodCount,
    product,
    resetsAt,
    scope,
    valueDeepHashCode(setByActorMetadata),
    setByActorType,
    startsAt,
    subjectId,
    target,
    updatedAt,
    used,
  ]);

  @override
  String toString() =>
      'AdminSpendingLimit('
      'amount: $amount, '
      'anchor: $anchor, '
      'anchorAt: $anchorAt, '
      'currency: $currency, '
      'emailAdmins: $emailAdmins, '
      'emailUser: $emailUser, '
      'groupKind: $groupKind, '
      'id: $id, '
      'locked: $locked, '
      'period: $period, '
      'periodCount: $periodCount, '
      'product: $product, '
      'resetsAt: $resetsAt, '
      'scope: $scope, '
      'setByActorMetadata: ${setByActorMetadata.length}, '
      'setByActorType: $setByActorType, '
      'startsAt: $startsAt, '
      'hasSubjectId: ${subjectId != null}, '
      'target: $target, '
      'updatedAt: $updatedAt, '
      'used: $used)';
}

/// Admin Limit Spend.
@immutable
class AdminLimitSpend {
  /// Creates a [AdminLimitSpend].
  const AdminLimitSpend({
    required this.currency,
    required this.limitId,
    required this.resetsAt,
    required this.used,
  });

  /// The limit's currency. Values include `EUR`, `USD`.
  final String currency;

  /// The limit.
  final String limitId;

  /// When the current window ends. `null` for a fixed amount, which never
  /// resets, and for windows from first use that aren't one subject's.
  final String? resetsAt;

  /// Spent in the current window, in `currency`. `null` when each user or key
  /// is counted on their own (the defaults, a group's allowance for each
  /// member) and for an exemption.
  final double? used;

  /// Decodes a complete API payload.
  factory AdminLimitSpend.fromJson(Map<String, dynamic> json) {
    if (json['currency'] == null) {
      throw const FormatException('AdminLimitSpend: missing currency');
    }
    if (json['limit_id'] == null) {
      throw const FormatException('AdminLimitSpend: missing limit_id');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('AdminLimitSpend: missing resets_at');
    }
    if (!json.containsKey('used')) {
      throw const FormatException('AdminLimitSpend: missing used');
    }
    return AdminLimitSpend(
      currency: json['currency'] as String,
      limitId: json['limit_id'] as String,
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      used: json['used'] == null ? null : (json['used'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      'limit_id': limitId,
      'resets_at': resetsAt,
      'used': used,
    };
  }

  /// Creates a copy with the supplied values.
  AdminLimitSpend copyWith({
    String? currency,
    String? limitId,
    Object? resetsAt = unsetCopyWithValue,
    Object? used = unsetCopyWithValue,
  }) => AdminLimitSpend(
    currency: currency ?? this.currency,
    limitId: limitId ?? this.limitId,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    used: used == unsetCopyWithValue ? this.used : (used as num?)?.toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is AdminLimitSpend &&
      currency == other.currency &&
      limitId == other.limitId &&
      resetsAt == other.resetsAt &&
      used == other.used;

  @override
  int get hashCode => Object.hashAll([currency, limitId, resetsAt, used]);

  @override
  String toString() =>
      'AdminLimitSpend('
      'currency: $currency, '
      'limitId: $limitId, '
      'resetsAt: $resetsAt, '
      'used: $used)';
}

/// Update Admin Limit Request.
@immutable
class UpdateAdminLimitRequest {
  /// Creates a [UpdateAdminLimitRequest].
  const UpdateAdminLimitRequest({
    this.amount,
    this.emailAdmins,
    this.emailUser,
  });

  /// The new limit, a whole amount in the limit's currency. Left out:
  /// unchanged. An exemption has no amount to change: delete it, then create a
  /// limit.
  final int? amount;

  /// Left out: unchanged.
  final bool? emailAdmins;

  /// Left out: unchanged.
  final bool? emailUser;

  /// Decodes a complete API payload.
  factory UpdateAdminLimitRequest.fromJson(Map<String, dynamic> json) {
    return UpdateAdminLimitRequest(
      amount: json['amount'] == null ? null : json['amount'] as int,
      emailAdmins: json['email_admins'] == null
          ? null
          : json['email_admins'] as bool,
      emailUser: json['email_user'] == null ? null : json['email_user'] as bool,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'amount': ?amount,
      'email_admins': ?emailAdmins,
      'email_user': ?emailUser,
    };
  }

  /// Creates a copy with the supplied values.
  UpdateAdminLimitRequest copyWith({
    Object? amount = unsetCopyWithValue,
    Object? emailAdmins = unsetCopyWithValue,
    Object? emailUser = unsetCopyWithValue,
  }) => UpdateAdminLimitRequest(
    amount: amount == unsetCopyWithValue ? this.amount : amount as int?,
    emailAdmins: emailAdmins == unsetCopyWithValue
        ? this.emailAdmins
        : emailAdmins as bool?,
    emailUser: emailUser == unsetCopyWithValue
        ? this.emailUser
        : emailUser as bool?,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateAdminLimitRequest &&
      amount == other.amount &&
      emailAdmins == other.emailAdmins &&
      emailUser == other.emailUser;

  @override
  int get hashCode => Object.hashAll([amount, emailAdmins, emailUser]);

  @override
  String toString() =>
      'UpdateAdminLimitRequest('
      'amount: $amount, '
      'emailAdmins: $emailAdmins, '
      'emailUser: $emailUser)';
}

/// Admin Spending Limits.
@immutable
class AdminSpendingLimits {
  /// Creates a [AdminSpendingLimits].
  const AdminSpendingLimits({
    required this.limits,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  /// The limits on this page.
  final List<AdminSpendingLimit> limits;

  /// The page returned.
  final int page;

  /// The most limits on a page.
  final int pageSize;

  /// How many limits match the request.
  final int total;

  /// Decodes a complete API payload.
  factory AdminSpendingLimits.fromJson(Map<String, dynamic> json) {
    if (json['limits'] == null) {
      throw const FormatException('AdminSpendingLimits: missing limits');
    }
    if (json['page'] == null) {
      throw const FormatException('AdminSpendingLimits: missing page');
    }
    if (json['page_size'] == null) {
      throw const FormatException('AdminSpendingLimits: missing page_size');
    }
    if (json['total'] == null) {
      throw const FormatException('AdminSpendingLimits: missing total');
    }
    return AdminSpendingLimits(
      limits: (json['limits'] as List)
          .map(
            (item) => AdminSpendingLimit.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      total: json['total'] as int,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'limits': limits.map((item) => item.toJson()).toList(),
      'page': page,
      'page_size': pageSize,
      'total': total,
    };
  }

  /// Creates a copy with the supplied values.
  AdminSpendingLimits copyWith({
    List<AdminSpendingLimit>? limits,
    int? page,
    int? pageSize,
    int? total,
  }) => AdminSpendingLimits(
    limits: limits ?? this.limits,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    total: total ?? this.total,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminSpendingLimits &&
      valuesDeepEqual(limits, other.limits) &&
      page == other.page &&
      pageSize == other.pageSize &&
      total == other.total;

  @override
  int get hashCode =>
      Object.hashAll([valueDeepHashCode(limits), page, pageSize, total]);

  @override
  String toString() =>
      'AdminSpendingLimits('
      'limits: ${limits.length}, '
      'page: $page, '
      'pageSize: $pageSize, '
      'total: $total)';
}

/// Admin Seat Budgets.
@immutable
class AdminSeatBudgets {
  /// Creates a [AdminSeatBudgets].
  const AdminSeatBudgets({
    required this.apiAmount,
    required this.currency,
    required this.page,
    required this.pageSize,
    required this.removedSeatsUsed,
    required this.resetsAt,
    required this.seats,
    required this.total,
    required this.unassignedSeats,
    required this.vibeAmount,
  });

  /// What the API budget pays at most for each seat in its month, the same for
  /// every seat, in the budget currency. Null when the plan gives no month per
  /// seat on the API budget, or doesn't enforce it yet.
  final double? apiAmount;

  /// ISO 4217 currency code of the amounts.
  final String currency;

  /// The page returned.
  final int page;

  /// The most seats on a page.
  final int pageSize;

  /// What seats removed since used of their months this period, in no row: the
  /// rows and this add up to the organization's seat use (a seat two users hold
  /// counts in each of their rows). Before Dashboard sends the organization's
  /// seats, also what seats no one holds used, as those aren't rows then. Null
  /// when no month per seat applies.
  final SeatsUse? removedSeatsUsed;

  /// When every seat's month resets: the end of the organization's billing
  /// period.
  final String resetsAt;

  /// This page of the organization's seats, $0 used included: held ones with
  /// their holder (a seat two users hold has a row for each), empty ones with a
  /// null `user_id` and what they used before their holder left; largest use
  /// first, in the budget currency on both budgets.
  final List<SeatBudget> seats;

  /// How many seats there are to list, the `user_id` filter applied.
  final int total;

  /// How many of the organization's seats are empty: the rows with a null
  /// `user_id`, all pages and no filter. Before Dashboard sends the
  /// organization's seats, the seats less the held ones, with no row of their
  /// own. Null when no month per seat applies.
  final int? unassignedSeats;

  /// What the Vibe budget pays at most for each seat in its month, as
  /// `api_amount` for the API budget.
  final double? vibeAmount;

  /// Decodes a complete API payload.
  factory AdminSeatBudgets.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('api_amount')) {
      throw const FormatException('AdminSeatBudgets: missing api_amount');
    }
    if (json['currency'] == null) {
      throw const FormatException('AdminSeatBudgets: missing currency');
    }
    if (json['page'] == null) {
      throw const FormatException('AdminSeatBudgets: missing page');
    }
    if (json['page_size'] == null) {
      throw const FormatException('AdminSeatBudgets: missing page_size');
    }
    if (!json.containsKey('removed_seats_used')) {
      throw const FormatException(
        'AdminSeatBudgets: missing removed_seats_used',
      );
    }
    if (json['resets_at'] == null) {
      throw const FormatException('AdminSeatBudgets: missing resets_at');
    }
    if (json['seats'] == null) {
      throw const FormatException('AdminSeatBudgets: missing seats');
    }
    if (json['total'] == null) {
      throw const FormatException('AdminSeatBudgets: missing total');
    }
    if (!json.containsKey('unassigned_seats')) {
      throw const FormatException('AdminSeatBudgets: missing unassigned_seats');
    }
    if (!json.containsKey('vibe_amount')) {
      throw const FormatException('AdminSeatBudgets: missing vibe_amount');
    }
    return AdminSeatBudgets(
      apiAmount: json['api_amount'] == null
          ? null
          : (json['api_amount'] as num).toDouble(),
      currency: json['currency'] as String,
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      removedSeatsUsed: json['removed_seats_used'] == null
          ? null
          : SeatsUse.fromJson(
              json['removed_seats_used'] as Map<String, dynamic>,
            ),
      resetsAt: json['resets_at'] as String,
      seats: (json['seats'] as List)
          .map((item) => SeatBudget.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      unassignedSeats: json['unassigned_seats'] == null
          ? null
          : json['unassigned_seats'] as int,
      vibeAmount: json['vibe_amount'] == null
          ? null
          : (json['vibe_amount'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api_amount': apiAmount,
      'currency': currency,
      'page': page,
      'page_size': pageSize,
      'removed_seats_used': removedSeatsUsed?.toJson(),
      'resets_at': resetsAt,
      'seats': seats.map((item) => item.toJson()).toList(),
      'total': total,
      'unassigned_seats': unassignedSeats,
      'vibe_amount': vibeAmount,
    };
  }

  /// Creates a copy with the supplied values.
  AdminSeatBudgets copyWith({
    Object? apiAmount = unsetCopyWithValue,
    String? currency,
    int? page,
    int? pageSize,
    Object? removedSeatsUsed = unsetCopyWithValue,
    String? resetsAt,
    List<SeatBudget>? seats,
    int? total,
    Object? unassignedSeats = unsetCopyWithValue,
    Object? vibeAmount = unsetCopyWithValue,
  }) => AdminSeatBudgets(
    apiAmount: apiAmount == unsetCopyWithValue
        ? this.apiAmount
        : (apiAmount as num?)?.toDouble(),
    currency: currency ?? this.currency,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    removedSeatsUsed: removedSeatsUsed == unsetCopyWithValue
        ? this.removedSeatsUsed
        : removedSeatsUsed as SeatsUse?,
    resetsAt: resetsAt ?? this.resetsAt,
    seats: seats ?? this.seats,
    total: total ?? this.total,
    unassignedSeats: unassignedSeats == unsetCopyWithValue
        ? this.unassignedSeats
        : unassignedSeats as int?,
    vibeAmount: vibeAmount == unsetCopyWithValue
        ? this.vibeAmount
        : (vibeAmount as num?)?.toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is AdminSeatBudgets &&
      apiAmount == other.apiAmount &&
      currency == other.currency &&
      page == other.page &&
      pageSize == other.pageSize &&
      removedSeatsUsed == other.removedSeatsUsed &&
      resetsAt == other.resetsAt &&
      valuesDeepEqual(seats, other.seats) &&
      total == other.total &&
      unassignedSeats == other.unassignedSeats &&
      vibeAmount == other.vibeAmount;

  @override
  int get hashCode => Object.hashAll([
    apiAmount,
    currency,
    page,
    pageSize,
    removedSeatsUsed,
    resetsAt,
    valueDeepHashCode(seats),
    total,
    unassignedSeats,
    vibeAmount,
  ]);

  @override
  String toString() =>
      'AdminSeatBudgets('
      'apiAmount: $apiAmount, '
      'currency: $currency, '
      'page: $page, '
      'pageSize: $pageSize, '
      'hasRemovedSeatsUsed: ${removedSeatsUsed != null}, '
      'resetsAt: $resetsAt, '
      'seats: ${seats.length}, '
      'total: $total, '
      'unassignedSeats: $unassignedSeats, '
      'vibeAmount: $vibeAmount)';
}

/// Admin User Usage.
@immutable
class AdminUserUsage {
  /// Creates a [AdminUserUsage].
  const AdminUserUsage({
    required this.heldBy,
    required this.products,
    required this.resetsAt,
    required this.used,
    required this.userId,
  });

  /// For the default: the limit that holds this user or key instead of it, when
  /// one does.
  final AdminHeldBy? heldBy;

  /// The products `used` counts.
  final List<String> products;

  /// When this window ends, for windows from first use.
  final String? resetsAt;

  /// Spent in the current window, in the limit's currency.
  final double used;

  /// The user.
  final String userId;

  /// Decodes a complete API payload.
  factory AdminUserUsage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('held_by')) {
      throw const FormatException('AdminUserUsage: missing held_by');
    }
    if (json['products'] == null) {
      throw const FormatException('AdminUserUsage: missing products');
    }
    if (!json.containsKey('resets_at')) {
      throw const FormatException('AdminUserUsage: missing resets_at');
    }
    if (json['used'] == null) {
      throw const FormatException('AdminUserUsage: missing used');
    }
    if (json['user_id'] == null) {
      throw const FormatException('AdminUserUsage: missing user_id');
    }
    return AdminUserUsage(
      heldBy: json['held_by'] == null
          ? null
          : AdminHeldBy.fromJson(json['held_by'] as Map<String, dynamic>),
      products: (json['products'] as List).cast<String>(),
      resetsAt: json['resets_at'] == null ? null : json['resets_at'] as String,
      used: (json['used'] as num).toDouble(),
      userId: json['user_id'] as String,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'held_by': heldBy?.toJson(),
      'products': products,
      'resets_at': resetsAt,
      'used': used,
      'user_id': userId,
    };
  }

  /// Creates a copy with the supplied values.
  AdminUserUsage copyWith({
    Object? heldBy = unsetCopyWithValue,
    List<String>? products,
    Object? resetsAt = unsetCopyWithValue,
    double? used,
    String? userId,
  }) => AdminUserUsage(
    heldBy: heldBy == unsetCopyWithValue ? this.heldBy : heldBy as AdminHeldBy?,
    products: products ?? this.products,
    resetsAt: resetsAt == unsetCopyWithValue
        ? this.resetsAt
        : resetsAt as String?,
    used: used ?? this.used,
    userId: userId ?? this.userId,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminUserUsage &&
      heldBy == other.heldBy &&
      valuesDeepEqual(products, other.products) &&
      resetsAt == other.resetsAt &&
      used == other.used &&
      userId == other.userId;

  @override
  int get hashCode => Object.hashAll([
    heldBy,
    valueDeepHashCode(products),
    resetsAt,
    used,
    userId,
  ]);

  @override
  String toString() =>
      'AdminUserUsage('
      'hasHeldBy: ${heldBy != null}, '
      'products: ${products.length}, '
      'resetsAt: $resetsAt, '
      'used: $used, '
      'userId: $userId)';
}

/// Admin Users Usage.
@immutable
class AdminUsersUsage {
  /// Creates a [AdminUsersUsage].
  const AdminUsersUsage({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.users,
  });

  /// The page returned.
  final int page;

  /// The most users on a page.
  final int pageSize;

  /// How many users spent in the window.
  final int total;

  /// This page, largest spend first.
  final List<AdminUserUsage> users;

  /// Decodes a complete API payload.
  factory AdminUsersUsage.fromJson(Map<String, dynamic> json) {
    if (json['page'] == null) {
      throw const FormatException('AdminUsersUsage: missing page');
    }
    if (json['page_size'] == null) {
      throw const FormatException('AdminUsersUsage: missing page_size');
    }
    if (json['total'] == null) {
      throw const FormatException('AdminUsersUsage: missing total');
    }
    if (json['users'] == null) {
      throw const FormatException('AdminUsersUsage: missing users');
    }
    return AdminUsersUsage(
      page: json['page'] as int,
      pageSize: json['page_size'] as int,
      total: json['total'] as int,
      users: (json['users'] as List)
          .map((item) => AdminUserUsage.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'page': page,
      'page_size': pageSize,
      'total': total,
      'users': users.map((item) => item.toJson()).toList(),
    };
  }

  /// Creates a copy with the supplied values.
  AdminUsersUsage copyWith({
    int? page,
    int? pageSize,
    int? total,
    List<AdminUserUsage>? users,
  }) => AdminUsersUsage(
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    total: total ?? this.total,
    users: users ?? this.users,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminUsersUsage &&
      page == other.page &&
      pageSize == other.pageSize &&
      total == other.total &&
      valuesDeepEqual(users, other.users);

  @override
  int get hashCode =>
      Object.hashAll([page, pageSize, total, valueDeepHashCode(users)]);

  @override
  String toString() =>
      'AdminUsersUsage('
      'page: $page, '
      'pageSize: $pageSize, '
      'total: $total, '
      'users: ${users.length})';
}

/// Applied Spending Limits.
@immutable
class AppliedSpendingLimits {
  /// Creates a [AppliedSpendingLimits].
  const AppliedSpendingLimits({required this.limits});

  /// The limits that hold the user, with the user's own usage: their own limits
  /// (or exemption), else their groups' allowances for each member, else the
  /// default every user gets, window by window.
  final List<AdminSpendingLimit> limits;

  /// Decodes a complete API payload.
  factory AppliedSpendingLimits.fromJson(Map<String, dynamic> json) {
    if (json['limits'] == null) {
      throw const FormatException('AppliedSpendingLimits: missing limits');
    }
    return AppliedSpendingLimits(
      limits: (json['limits'] as List)
          .map(
            (item) => AdminSpendingLimit.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'limits': limits.map((item) => item.toJson()).toList()};
  }

  /// Creates a copy with the supplied values.
  AppliedSpendingLimits copyWith({List<AdminSpendingLimit>? limits}) =>
      AppliedSpendingLimits(limits: limits ?? this.limits);

  @override
  bool operator ==(Object other) =>
      other is AppliedSpendingLimits && valuesDeepEqual(limits, other.limits);

  @override
  int get hashCode => Object.hashAll([valueDeepHashCode(limits)]);

  @override
  String toString() =>
      'AppliedSpendingLimits('
      'limits: ${limits.length})';
}

/// Spending Exemption Target.
@immutable
class SpendingExemptionTarget {
  /// Creates a [SpendingExemptionTarget].
  const SpendingExemptionTarget({required this.id, required this.type});

  /// The user, API key or user group.
  final String id;

  /// Who is exempt: a `user`, an `api_key`, or each member of a `user_group`.
  /// Values include `user`, `api_key`, `user_group`.
  final String type;

  /// Decodes a complete API payload.
  factory SpendingExemptionTarget.fromJson(Map<String, dynamic> json) {
    if (json['id'] == null) {
      throw const FormatException('SpendingExemptionTarget: missing id');
    }
    if (json['type'] == null) {
      throw const FormatException('SpendingExemptionTarget: missing type');
    }
    final result = SpendingExemptionTarget(
      id: json['id'] as String,
      type: json['type'] as String,
    ).._validate();
    return result;
  }
  void _validate() {
    if (!const {'api_key', 'user', 'user_group'}.contains(type)) {
      throw ArgumentError('Invalid type.');
    }
    if (id.isEmpty) throw ArgumentError('An exemption needs a target ID.');
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    _validate();
    return {'id': id, 'type': type};
  }

  /// Creates a copy with the supplied values.
  SpendingExemptionTarget copyWith({String? id, String? type}) =>
      SpendingExemptionTarget(id: id ?? this.id, type: type ?? this.type);

  @override
  bool operator ==(Object other) =>
      other is SpendingExemptionTarget && id == other.id && type == other.type;

  @override
  int get hashCode => Object.hashAll([id, type]);

  @override
  String toString() =>
      'SpendingExemptionTarget('
      'id: $id, '
      'type: $type)';
}

/// Spending Limit Target.
@immutable
class SpendingLimitTarget {
  /// Creates a [SpendingLimitTarget].
  const SpendingLimitTarget({this.groupKind, this.id, required this.type});

  /// `user_group` only, and required for it: `pool` when the members share the
  /// limit, `per_member` when each member gets it. Values include `pool`,
  /// `per_member`.
  final String? groupKind;

  /// The workspace, user group, user or API key. Required for those types, left
  /// out for the others.
  final String? id;

  /// What the limit applies to: `organization`, a `workspace`, a `user_group`,
  /// a `user` or an `api_key`, or the default `every_user` or `every_api_key`
  /// gets (each user or key without a limit of their own; the default every API
  /// key gets is on `api` usage only). Values include `organization`,
  /// `workspace`, `user_group`, `user`, `api_key`, `every_user`,
  /// `every_api_key`.
  final String type;

  /// Decodes a complete API payload.
  factory SpendingLimitTarget.fromJson(Map<String, dynamic> json) {
    if (json['type'] == null) {
      throw const FormatException('SpendingLimitTarget: missing type');
    }
    final result = SpendingLimitTarget(
      groupKind: json['group_kind'] == null
          ? null
          : json['group_kind'] as String,
      id: json['id'] == null ? null : json['id'] as String,
      type: json['type'] as String,
    ).._validate();
    return result;
  }
  void _validate() {
    if (groupKind != null &&
        !const {'pool', 'per_member'}.contains(groupKind)) {
      throw ArgumentError('Invalid group_kind.');
    }
    if (!const {
      'organization',
      'every_user',
      'user_group',
      'user',
      'every_api_key',
      'workspace',
      'api_key',
    }.contains(type)) {
      throw ArgumentError('Invalid type.');
    }
    if (const {'user', 'workspace', 'api_key', 'user_group'}.contains(type) !=
            (id != null) ||
        id == '' ||
        (type == 'user_group') != (groupKind != null)) {
      throw ArgumentError(
        'Target ID or group kind does not match the limit type.',
      );
    }
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    _validate();
    return {'group_kind': ?groupKind, 'id': ?id, 'type': type};
  }

  /// Creates a copy with the supplied values.
  SpendingLimitTarget copyWith({
    Object? groupKind = unsetCopyWithValue,
    Object? id = unsetCopyWithValue,
    String? type,
  }) => SpendingLimitTarget(
    groupKind: groupKind == unsetCopyWithValue
        ? this.groupKind
        : groupKind as String?,
    id: id == unsetCopyWithValue ? this.id : id as String?,
    type: type ?? this.type,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingLimitTarget &&
      groupKind == other.groupKind &&
      id == other.id &&
      type == other.type;

  @override
  int get hashCode => Object.hashAll([groupKind, id, type]);

  @override
  String toString() =>
      'SpendingLimitTarget('
      'groupKind: $groupKind, '
      'hasId: ${id != null}, '
      'type: $type)';
}

/// Seat Budget.
@immutable
class SeatBudget {
  /// Creates a [SeatBudget].
  const SeatBudget({
    required this.api,
    required this.seatUuid,
    required this.userId,
    required this.vibe,
  });

  /// The seat's month on the budget, the organization's billing period: `name`
  /// is `seat_month`, `counts_for` is `seat`. It counts the usage of whoever
  /// holds the seat. Null when the plan gives no month per seat on this budget.
  final BillingBudgetWindow? api;

  /// The seat.
  final String seatUuid;

  /// The user who holds the seat now. Null for an empty seat.
  final String? userId;

  /// The seat's month on the budget, the organization's billing period: `name`
  /// is `seat_month`, `counts_for` is `seat`. It counts the usage of whoever
  /// holds the seat. Null when the plan gives no month per seat on this budget.
  final BillingBudgetWindow? vibe;

  /// Decodes a complete API payload.
  factory SeatBudget.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('api')) {
      throw const FormatException('SeatBudget: missing api');
    }
    if (json['seat_uuid'] == null) {
      throw const FormatException('SeatBudget: missing seat_uuid');
    }
    if (!json.containsKey('user_id')) {
      throw const FormatException('SeatBudget: missing user_id');
    }
    if (!json.containsKey('vibe')) {
      throw const FormatException('SeatBudget: missing vibe');
    }
    return SeatBudget(
      api: json['api'] == null
          ? null
          : BillingBudgetWindow.fromJson(json['api'] as Map<String, dynamic>),
      seatUuid: json['seat_uuid'] as String,
      userId: json['user_id'] == null ? null : json['user_id'] as String,
      vibe: json['vibe'] == null
          ? null
          : BillingBudgetWindow.fromJson(json['vibe'] as Map<String, dynamic>),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'api': api?.toJson(),
      'seat_uuid': seatUuid,
      'user_id': userId,
      'vibe': vibe?.toJson(),
    };
  }

  /// Creates a copy with the supplied values.
  SeatBudget copyWith({
    Object? api = unsetCopyWithValue,
    String? seatUuid,
    Object? userId = unsetCopyWithValue,
    Object? vibe = unsetCopyWithValue,
  }) => SeatBudget(
    api: api == unsetCopyWithValue ? this.api : api as BillingBudgetWindow?,
    seatUuid: seatUuid ?? this.seatUuid,
    userId: userId == unsetCopyWithValue ? this.userId : userId as String?,
    vibe: vibe == unsetCopyWithValue ? this.vibe : vibe as BillingBudgetWindow?,
  );

  @override
  bool operator ==(Object other) =>
      other is SeatBudget &&
      api == other.api &&
      seatUuid == other.seatUuid &&
      userId == other.userId &&
      vibe == other.vibe;

  @override
  int get hashCode => Object.hashAll([api, seatUuid, userId, vibe]);

  @override
  String toString() =>
      'SeatBudget('
      'hasApi: ${api != null}, '
      'seatUuid: $seatUuid, '
      'hasUserId: ${userId != null}, '
      'hasVibe: ${vibe != null})';
}

/// Seats Use.
@immutable
class SeatsUse {
  /// Creates a [SeatsUse].
  const SeatsUse({required this.api, required this.vibe});

  /// On the API budget, in the budget currency. Null when the plan gives no
  /// month per seat on it.
  final double? api;

  /// On the Vibe budget, as `api`.
  final double? vibe;

  /// Decodes a complete API payload.
  factory SeatsUse.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('api')) {
      throw const FormatException('SeatsUse: missing api');
    }
    if (!json.containsKey('vibe')) {
      throw const FormatException('SeatsUse: missing vibe');
    }
    return SeatsUse(
      api: json['api'] == null ? null : (json['api'] as num).toDouble(),
      vibe: json['vibe'] == null ? null : (json['vibe'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'api': api, 'vibe': vibe};
  }

  /// Creates a copy with the supplied values.
  SeatsUse copyWith({
    Object? api = unsetCopyWithValue,
    Object? vibe = unsetCopyWithValue,
  }) => SeatsUse(
    api: api == unsetCopyWithValue ? this.api : (api as num?)?.toDouble(),
    vibe: vibe == unsetCopyWithValue ? this.vibe : (vibe as num?)?.toDouble(),
  );

  @override
  bool operator ==(Object other) =>
      other is SeatsUse && api == other.api && vibe == other.vibe;

  @override
  int get hashCode => Object.hashAll([api, vibe]);

  @override
  String toString() =>
      'SeatsUse('
      'api: $api, '
      'vibe: $vibe)';
}

/// Spending Cap Limits.
@immutable
class SpendingCapLimits {
  /// Creates a [SpendingCapLimits].
  const SpendingCapLimits({
    required this.completion,
    required this.currency,
    required this.lastPaymentFailure,
    required this.lastPaymentFailureProtection,
  });

  /// Completion.
  final SpendingCapUsage completion;

  /// The currency of every amount.
  final String currency;

  /// Whether the latest payment attempt failed.
  final bool lastPaymentFailure;

  /// Whether API access stays on when a payment fails.
  final bool lastPaymentFailureProtection;

  /// Decodes a complete API payload.
  factory SpendingCapLimits.fromJson(Map<String, dynamic> json) {
    if (json['completion'] == null) {
      throw const FormatException('SpendingCapLimits: missing completion');
    }
    if (json['currency'] == null) {
      throw const FormatException('SpendingCapLimits: missing currency');
    }
    if (json['last_payment_failure'] == null) {
      throw const FormatException(
        'SpendingCapLimits: missing last_payment_failure',
      );
    }
    if (json['last_payment_failure_protection'] == null) {
      throw const FormatException(
        'SpendingCapLimits: missing last_payment_failure_protection',
      );
    }
    return SpendingCapLimits(
      completion: SpendingCapUsage.fromJson(
        json['completion'] as Map<String, dynamic>,
      ),
      currency: json['currency'] as String,
      lastPaymentFailure: json['last_payment_failure'] as bool,
      lastPaymentFailureProtection:
          json['last_payment_failure_protection'] as bool,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'completion': completion.toJson(),
      'currency': currency,
      'last_payment_failure': lastPaymentFailure,
      'last_payment_failure_protection': lastPaymentFailureProtection,
    };
  }

  /// Creates a copy with the supplied values.
  SpendingCapLimits copyWith({
    SpendingCapUsage? completion,
    String? currency,
    bool? lastPaymentFailure,
    bool? lastPaymentFailureProtection,
  }) => SpendingCapLimits(
    completion: completion ?? this.completion,
    currency: currency ?? this.currency,
    lastPaymentFailure: lastPaymentFailure ?? this.lastPaymentFailure,
    lastPaymentFailureProtection:
        lastPaymentFailureProtection ?? this.lastPaymentFailureProtection,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingCapLimits &&
      completion == other.completion &&
      currency == other.currency &&
      lastPaymentFailure == other.lastPaymentFailure &&
      lastPaymentFailureProtection == other.lastPaymentFailureProtection;

  @override
  int get hashCode => Object.hashAll([
    completion,
    currency,
    lastPaymentFailure,
    lastPaymentFailureProtection,
  ]);

  @override
  String toString() =>
      'SpendingCapLimits('
      'completion: $completion, '
      'currency: $currency, '
      'lastPaymentFailure: $lastPaymentFailure, '
      'lastPaymentFailureProtection: $lastPaymentFailureProtection)';
}

/// Spending Cap.
@immutable
class SpendingCap {
  /// Creates a [SpendingCap].
  const SpendingCap({required this.limits});

  /// Limits.
  final SpendingCapLimits limits;

  /// Decodes a complete API payload.
  factory SpendingCap.fromJson(Map<String, dynamic> json) {
    if (json['limits'] == null) {
      throw const FormatException('SpendingCap: missing limits');
    }
    return SpendingCap(
      limits: SpendingCapLimits.fromJson(
        json['limits'] as Map<String, dynamic>,
      ),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'limits': limits.toJson()};
  }

  /// Creates a copy with the supplied values.
  SpendingCap copyWith({SpendingCapLimits? limits}) =>
      SpendingCap(limits: limits ?? this.limits);

  @override
  bool operator ==(Object other) =>
      other is SpendingCap && limits == other.limits;

  @override
  int get hashCode => Object.hashAll([limits]);

  @override
  String toString() =>
      'SpendingCap('
      'limits: $limits)';
}

/// Spending Cap Usage.
@immutable
class SpendingCapUsage {
  /// Creates a [SpendingCapUsage].
  const SpendingCapUsage({
    required this.monthlyLimitReached,
    required this.noMonthlyLimit,
    required this.totalUsage,
    required this.usage,
    required this.usageLimit,
    required this.vibeUsage,
  });

  /// Whether this month's billed usage has reached the cap.
  final bool monthlyLimitReached;

  /// Whether no spending cap is set.
  final bool noMonthlyLimit;

  /// Usage billed this month beyond the included usage.
  final double totalUsage;

  /// Usage billed this month beyond the included usage.
  final double usage;

  /// The spending cap, or null when none is set.
  final double? usageLimit;

  /// Always 0: Vibe usage is included in `usage`.
  final double vibeUsage;

  /// Decodes a complete API payload.
  factory SpendingCapUsage.fromJson(Map<String, dynamic> json) {
    if (json['monthly_limit_reached'] == null) {
      throw const FormatException(
        'SpendingCapUsage: missing monthly_limit_reached',
      );
    }
    if (json['no_monthly_limit'] == null) {
      throw const FormatException('SpendingCapUsage: missing no_monthly_limit');
    }
    if (json['total_usage'] == null) {
      throw const FormatException('SpendingCapUsage: missing total_usage');
    }
    if (json['usage'] == null) {
      throw const FormatException('SpendingCapUsage: missing usage');
    }
    if (!json.containsKey('usage_limit')) {
      throw const FormatException('SpendingCapUsage: missing usage_limit');
    }
    if (json['vibe_usage'] == null) {
      throw const FormatException('SpendingCapUsage: missing vibe_usage');
    }
    return SpendingCapUsage(
      monthlyLimitReached: json['monthly_limit_reached'] as bool,
      noMonthlyLimit: json['no_monthly_limit'] as bool,
      totalUsage: (json['total_usage'] as num).toDouble(),
      usage: (json['usage'] as num).toDouble(),
      usageLimit: json['usage_limit'] == null
          ? null
          : (json['usage_limit'] as num).toDouble(),
      vibeUsage: (json['vibe_usage'] as num).toDouble(),
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {
      'monthly_limit_reached': monthlyLimitReached,
      'no_monthly_limit': noMonthlyLimit,
      'total_usage': totalUsage,
      'usage': usage,
      'usage_limit': usageLimit,
      'vibe_usage': vibeUsage,
    };
  }

  /// Creates a copy with the supplied values.
  SpendingCapUsage copyWith({
    bool? monthlyLimitReached,
    bool? noMonthlyLimit,
    double? totalUsage,
    double? usage,
    Object? usageLimit = unsetCopyWithValue,
    double? vibeUsage,
  }) => SpendingCapUsage(
    monthlyLimitReached: monthlyLimitReached ?? this.monthlyLimitReached,
    noMonthlyLimit: noMonthlyLimit ?? this.noMonthlyLimit,
    totalUsage: totalUsage ?? this.totalUsage,
    usage: usage ?? this.usage,
    usageLimit: usageLimit == unsetCopyWithValue
        ? this.usageLimit
        : (usageLimit as num?)?.toDouble(),
    vibeUsage: vibeUsage ?? this.vibeUsage,
  );

  @override
  bool operator ==(Object other) =>
      other is SpendingCapUsage &&
      monthlyLimitReached == other.monthlyLimitReached &&
      noMonthlyLimit == other.noMonthlyLimit &&
      totalUsage == other.totalUsage &&
      usage == other.usage &&
      usageLimit == other.usageLimit &&
      vibeUsage == other.vibeUsage;

  @override
  int get hashCode => Object.hashAll([
    monthlyLimitReached,
    noMonthlyLimit,
    totalUsage,
    usage,
    usageLimit,
    vibeUsage,
  ]);

  @override
  String toString() =>
      'SpendingCapUsage('
      'monthlyLimitReached: $monthlyLimitReached, '
      'noMonthlyLimit: $noMonthlyLimit, '
      'totalUsage: $totalUsage, '
      'usage: $usage, '
      'usageLimit: $usageLimit, '
      'vibeUsage: $vibeUsage)';
}

/// Update Spending Cap Request.
@immutable
class UpdateSpendingCapRequest {
  /// Creates a [UpdateSpendingCapRequest].
  const UpdateSpendingCapRequest({required this.amount, this.noMonthlyLimit});

  /// The monthly cap on what the organization is billed beyond its included
  /// usage.
  final int amount;

  /// Whether to remove the cap. `amount` is then ignored.
  final bool? noMonthlyLimit;

  /// Decodes a complete API payload.
  factory UpdateSpendingCapRequest.fromJson(Map<String, dynamic> json) {
    if (json['amount'] == null) {
      throw const FormatException('UpdateSpendingCapRequest: missing amount');
    }
    return UpdateSpendingCapRequest(
      amount: json['amount'] as int,
      noMonthlyLimit: json['no_monthly_limit'] == null
          ? null
          : json['no_monthly_limit'] as bool,
    );
  }

  /// Encodes this value for the wire.
  Map<String, dynamic> toJson() {
    return {'amount': amount, 'no_monthly_limit': ?noMonthlyLimit};
  }

  /// Creates a copy with the supplied values.
  UpdateSpendingCapRequest copyWith({
    int? amount,
    Object? noMonthlyLimit = unsetCopyWithValue,
  }) => UpdateSpendingCapRequest(
    amount: amount ?? this.amount,
    noMonthlyLimit: noMonthlyLimit == unsetCopyWithValue
        ? this.noMonthlyLimit
        : noMonthlyLimit as bool?,
  );

  @override
  bool operator ==(Object other) =>
      other is UpdateSpendingCapRequest &&
      amount == other.amount &&
      noMonthlyLimit == other.noMonthlyLimit;

  @override
  int get hashCode => Object.hashAll([amount, noMonthlyLimit]);

  @override
  String toString() =>
      'UpdateSpendingCapRequest('
      'amount: $amount, '
      'noMonthlyLimit: $noMonthlyLimit)';
}
