part of 'compliance_resource.dart';

/// Review API access for eligible organizations.
extension ComplianceReviewAccess on ComplianceResource {
  /// Case and notice management and scoped access to flagged items.
  ComplianceReviewResource get review => ComplianceReviewResource._(this);
}

/// Read and respond to flagged cases. Reading item content requires separate
/// authorization from managing cases and notices.
final class ComplianceReviewResource {
  const ComplianceReviewResource._(this._parent);
  final ComplianceResource _parent;

  /// Lists cases with `read:compliance_review_cases`. To sync, sort by update
  /// time ascending, overlap the previous upper bound and deduplicate by ID.
  /// Supply the same filters and order until the cursor is null.
  Future<ComplianceCursorPage<ComplianceReviewCase>> listCases({
    ComplianceReviewCaseFilter? status,
    ComplianceTimeRange? createdAt,
    ComplianceTimeRange? updatedAt,
    String? userProfileId,
    int? limit,
    String? page,
    ComplianceReviewOrderBy? orderBy,
    ComplianceOrder? order,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _send(
    'cases',
    (json) =>
        ComplianceCursorPage.fromJson(json, ComplianceReviewCase.fromJson),
    query: {
      'status': ?status?.name,
      ..._bounds('created_at', createdAt),
      ..._bounds('updated_at', updatedAt),
      'user_profile_id': ?userProfileId,
      'limit': ?limit?.toString(),
      'page': ?page,
      if (orderBy != null)
        'order_by': orderBy == ComplianceReviewOrderBy.updatedAt
            ? 'updated_at'
            : 'created_at',
      'order': ?order?.name,
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Returns a case without message content using `read:compliance_review_cases`.
  Future<ComplianceReviewCase> retrieveCase(
    String caseId, {
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _send(
    'cases/${ComplianceResource._segment(caseId)}',
    ComplianceReviewCase.fromJson,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Permanently closes a case. Requires `write:compliance_review_cases`.
  /// Only the first response counts. Repeating the same values is safe in
  /// any list order. A conflicting response fails with `case_closed`.
  Future<ComplianceReviewCase> respond(
    String caseId, {
    required ComplianceReviewDetermination determination,
    List<ComplianceReviewViolatedPolicyCategory> policyCategories = const [],
    List<ComplianceReviewVerdict>? verdicts,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) {
    final violation = determination == ComplianceReviewDetermination.violation;
    if (violation != policyCategories.isNotEmpty ||
        policyCategories.length > 4 ||
        policyCategories.toSet().length != policyCategories.length) {
      throw ArgumentError(
        'Send one to four distinct categories for a violation and none otherwise',
      );
    }
    if (verdicts != null &&
        verdicts.map((v) => v.itemId).toSet().length != verdicts.length) {
      throw ArgumentError('Each item may have only one verdict');
    }
    return _send(
      'cases/${ComplianceResource._segment(caseId)}/respond',
      ComplianceReviewCase.fromJson,
      body: {
        'determination': determination.value,
        if (violation)
          'policy_categories': policyCategories.map((v) => v.value).toList(),
        'verdicts': ?verdicts?.map((v) => v.toJson()).toList(),
      },
      betas: betas,
      abortTrigger: abortTrigger,
    );
  }

  /// Reads notices with `read:compliance_review_cases`. A notice is visible
  /// only if the caller can read every referenced case.
  Future<ComplianceCursorPage<ComplianceReviewNotice>> listNotices({
    String? caseId,
    ComplianceTimeRange? createdAt,
    int? limit,
    String? page,
    ComplianceOrder? order,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _send(
    'notices',
    (json) =>
        ComplianceCursorPage.fromJson(json, ComplianceReviewNotice.fromJson),
    query: {
      'case_id': ?caseId,
      ..._bounds('created_at', createdAt),
      'limit': ?limit?.toString(),
      'page': ?page,
      'order': ?order?.name,
    },
    betas: betas,
    abortTrigger: abortTrigger,
  );

  /// Reads sensitive stored content with e.g. `read:compliance_review_items`.
  /// Pass the transcript's profile ID when present. Omit for unscoped items.
  Future<ComplianceReviewItem> retrieveItem(
    String itemId, {
    String? userProfileId,
    List<String> betas = const [],
    Future<void>? abortTrigger,
  }) => _send(
    'items/${ComplianceResource._segment(itemId)}',
    ComplianceReviewItem.fromJson,
    profileHeader: userProfileId,
    betas: betas,
    abortTrigger: abortTrigger,
  );

  static Map<String, String> _bounds(
    String field,
    ComplianceTimeRange? range,
  ) => {
    if (range != null)
      for (final entry in range.toQueryParameters(field).entries)
        '$field[${entry.key.split('.').last}]': entry.value,
  };

  Future<T> _send<T>(
    String path,
    T Function(Map<String, dynamic>) decode, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    String? profileHeader,
    required List<String> betas,
    Future<void>? abortTrigger,
  }) async {
    _parent.ensureNotClosed?.call();
    final request = _parent._request(
      body == null ? 'GET' : 'POST',
      'review/$path',
      query: query,
      allowQuery: query != null,
    );
    final headers = request.headers;
    // A configured profile header must never silently widen a case search.
    if (path == 'cases' &&
        headers.containsKey('anthropic-user-profile-id') &&
        !request.url.queryParameters.containsKey('user_profile_id')) {
      throw ArgumentError(
        'Pass userProfileId explicitly when a profile header is configured',
      );
    }
    headers.remove('anthropic-user-profile-id');
    if (profileHeader != null) {
      headers['anthropic-user-profile-id'] = profileHeader;
    }
    if (betas.isNotEmpty) headers['anthropic-beta'] = betas.join(',');
    if (body != null) {
      headers['content-type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    return ComplianceResource._decodeObject(
      await _parent.interceptorChain.execute(
        request,
        abortTrigger: abortTrigger,
        redirectErrorMessage: 'Unexpected redirect from the Compliance API',
      ),
      decode,
    );
  }
}
