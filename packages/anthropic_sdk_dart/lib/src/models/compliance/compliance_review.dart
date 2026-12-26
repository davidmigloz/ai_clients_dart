part of 'compliance_models.dart';

/// Open-ended tags such as close reasons, enforcement actions and notice kinds.
final class ComplianceReviewTag extends ComplianceRecord {
  /// Original wire value, including unfamiliar values.
  late final String type;

  /// Decodes the tag and retains extra fields.
  ComplianceReviewTag.fromJson(super.json) : super._() {
    type = _required<String>('type');
  }
}

/// Reference to a flagged message, without its content.
final class ComplianceReviewTranscript extends ComplianceRecord {
  /// Identifier used to retrieve the item.
  late final String itemId;

  /// Profile header needed to read the item, when set.
  late final String? userProfileId;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewTranscript.fromJson(super.json) : super._() {
    itemId = _required<String>('item_id');
    userProfileId = _requiredNullable<String>('user_profile_id');
  }
}

/// Case status and optional closure information.
final class ComplianceReviewStatus extends ComplianceRecord {
  /// Why a closed case stopped taking responses.
  late final ComplianceReviewTag? reason;

  /// Open, closed or a future status.
  late final String type;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewStatus.fromJson(super.json) : super._() {
    type = _required<String>('type');
    reason = type == 'closed'
        ? ComplianceReviewTag.fromJson(
            _required<Map<String, dynamic>>('reason'),
          )
        : null;
  }
}

/// Case sent for review.
final class ComplianceReviewCase extends ComplianceRecord {
  /// Case discriminator.
  late final String type;

  /// Identifier.
  late final String id;

  /// Owning organization UUID.
  late final String organizationId;

  /// Creation time.
  late final DateTime createdAt;

  /// Last change, including new notices.
  late final DateTime updatedAt;

  /// Workspace attribution.
  late final String? workspaceId;

  /// Whether a response is still expected.
  late final ComplianceReviewStatus status;

  /// Categories assigned by Anthropic, including future values.
  late final List<String> policyCategories;

  /// Action already taken on this traffic.
  late final ComplianceReviewTag? enforcementAction;

  /// References to flagged messages.
  late final List<ComplianceReviewTranscript> transcripts;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewCase.fromJson(super.json) : super._() {
    type = _required<String>('type');
    if (type != 'compliance_review_case') {
      throw const FormatException('Expected a review case');
    }
    id = _required<String>('id');
    organizationId = _required<String>('organization_id');
    createdAt = _date('created_at');
    updatedAt = _date('updated_at');
    workspaceId = _requiredNullable<String>('workspace_id');
    status = ComplianceReviewStatus.fromJson(
      _required<Map<String, dynamic>>('status'),
    );
    policyCategories = _list<String>('policy_categories');
    enforcementAction = switch (_requiredNullable<Map<String, dynamic>>(
      'enforcement_action',
    )) {
      null => null,
      final data => ComplianceReviewTag.fromJson(data),
    };
    transcripts = _records('transcripts', ComplianceReviewTranscript.fromJson);
    if (policyCategories.isEmpty || transcripts.isEmpty) {
      throw const FormatException(
        'Expected categories and transcripts for the review case',
      );
    }
  }
}

/// Notice from Anthropic about cases or the whole organization.
final class ComplianceReviewNotice extends ComplianceRecord {
  /// Notice discriminator.
  late final String type;

  /// Identifier.
  late final String id;

  /// Owning organization UUID.
  late final String organizationId;

  /// Creation time.
  late final DateTime createdAt;

  /// Related cases, possibly empty.
  late final List<String> caseIds;

  /// Notice category.
  late final ComplianceReviewTag kind;

  /// Instructions from Anthropic.
  late final String message;

  /// Deadline, if supplied.
  late final DateTime? respondBy;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewNotice.fromJson(super.json) : super._() {
    type = _required<String>('type');
    if (type != 'compliance_review_notice') {
      throw const FormatException('Expected a review notice');
    }
    id = _required<String>('id');
    organizationId = _required<String>('organization_id');
    createdAt = _date('created_at');
    caseIds = _list<String>('case_ids');
    kind = ComplianceReviewTag.fromJson(
      _required<Map<String, dynamic>>('kind'),
    );
    message = _required<String>('message');
    respondBy = switch (_requiredNullable<String>('respond_by')) {
      null => null,
      final date => DateTime.parse(date),
    };
  }
}

/// Sender attributed to an item.
final class ComplianceReviewActor extends ComplianceRecord {
  /// User ID for a user actor.
  late final String? userId;

  /// Address, if recorded for this user.
  late final String? emailAddress;

  /// Key identifier for an API actor.
  late final String? apiKeyId;

  /// Service account ID for a service account actor.
  late final String? serviceAccountId;

  /// Original variant, including unknown types.
  late final String type;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewActor.fromJson(super.json) : super._() {
    type = _required<String>('type');

    userId = type == 'user_actor' ? _required<String>('user_id') : null;
    emailAddress = type == 'user_actor'
        ? _requiredNullable<String>('email_address')
        : null;
    apiKeyId = type == 'api_actor' ? _required<String>('api_key_id') : null;
    serviceAccountId = type == 'service_account_actor'
        ? _required<String>('service_account_id')
        : null;
  }
}

/// Stored call with thinking blocks and unpublished fields omitted.
final class ComplianceReviewContent extends ComplianceRecord {
  /// Original request object for a create_message call, possibly redacted.
  late final Map<String, dynamic>? request;

  /// Model response, if captured.
  late final Message? response;

  /// Original variant, including unknown types.
  late final String type;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewContent.fromJson(super.json) : super._() {
    type = _required<String>('type');

    request = type == 'create_message'
        ? _required<Map<String, dynamic>>('request')
        : null;
    final data = type == 'create_message'
        ? _requiredNullable<Map<String, dynamic>>('response')
        : null;
    if (data != null &&
        (data['type'] != 'message' || data['role'] != 'assistant')) {
      throw const FormatException('Invalid recorded Message');
    }
    response = data == null ? null : Message.fromJson(data);
  }
}

/// Record of the message or a future kind of item.
final class ComplianceReviewDetails extends ComplianceRecord {
  /// Requested model, if recorded.
  late final String? model;

  /// Stored content when available.
  late final ComplianceReviewContent? content;

  /// Reason content was unavailable, if any.
  late final ComplianceReviewTag? contentUnavailableReason;

  /// Original variant, including unknown types.
  late final String type;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewDetails.fromJson(super.json) : super._() {
    type = _required<String>('type');

    model = type == 'message' ? _requiredNullable<String>('model') : null;
    final stored = type == 'message'
        ? _requiredNullable<Map<String, dynamic>>('content')
        : null;
    final reason = type == 'message'
        ? _requiredNullable<Map<String, dynamic>>('content_unavailable_reason')
        : null;
    if (type == 'message' && (stored == null) == (reason == null)) {
      throw const FormatException(
        'Expected either message content or an unavailable reason',
      );
    }
    content = stored == null ? null : ComplianceReviewContent.fromJson(stored);
    contentUnavailableReason = reason == null
        ? null
        : ComplianceReviewTag.fromJson(reason);
  }
}

/// Stored review item containing potentially sensitive data.
final class ComplianceReviewItem extends ComplianceRecord {
  /// Item discriminator.
  late final String type;

  /// Identifier.
  late final String id;

  /// Owning organization UUID.
  late final String organizationId;

  /// Creation time.
  late final DateTime createdAt;

  /// Latest availability time. Access may end sooner.
  late final DateTime contentExpiresAt;

  /// Workspace attribution.
  late final String? workspaceId;

  /// Profile attribution.
  late final String? userProfileId;

  /// Recorded sender, if any.
  late final ComplianceReviewActor? actor;

  /// Why this item is readable.
  late final ComplianceReviewTag readReason;

  /// Content or reason for its absence.
  late final ComplianceReviewDetails details;

  /// Decodes the API response, preserving additional fields.
  ComplianceReviewItem.fromJson(super.json) : super._() {
    type = _required<String>('type');
    if (type != 'compliance_review_item') {
      throw const FormatException('Expected a review item');
    }
    id = _required<String>('id');
    organizationId = _required<String>('organization_id');
    createdAt = _date('created_at');
    contentExpiresAt = _date('content_expires_at');
    workspaceId = _requiredNullable<String>('workspace_id');
    userProfileId = _requiredNullable<String>('user_profile_id');
    actor = switch (_requiredNullable<Map<String, dynamic>>('actor')) {
      null => null,
      final data => ComplianceReviewActor.fromJson(data),
    };
    readReason = ComplianceReviewTag.fromJson(
      _required<Map<String, dynamic>>('read_reason'),
    );
    details = ComplianceReviewDetails.fromJson(
      _required<Map<String, dynamic>>('details'),
    );
  }
}

/// Conclusion on a case or an individual message.
enum ComplianceReviewDetermination {
  /// `violation`.
  violation('violation'),

  /// `no_violation`.
  noViolation('no_violation');

  /// API value.
  final String value;
  const ComplianceReviewDetermination(this.value);
}

/// Policy categories permitted in a response.
enum ComplianceReviewViolatedPolicyCategory {
  /// `cyber`.
  cyber('cyber'),

  /// `bio`.
  bio('bio'),

  /// `chem`.
  chem('chem'),

  /// `radnuc`.
  radnuc('radnuc'),

  /// `cgw`.
  cgw('cgw'),

  /// `mgw`.
  mgw('mgw'),

  /// `io`.
  io('io'),

  /// `fraud`.
  fraud('fraud'),

  /// `violent_extremism`.
  violentExtremism('violent_extremism'),

  /// `surveillance`.
  surveillance('surveillance'),

  /// `human_exploitation`.
  humanExploitation('human_exploitation'),

  /// `self_harm`.
  selfHarm('self_harm'),

  /// `adult_content`.
  adultContent('adult_content'),

  /// `reasoning_extraction`.
  reasoningExtraction('reasoning_extraction'),

  /// `frontier_llm`.
  frontierLlm('frontier_llm'),

  /// `compromised_key`.
  compromisedKey('compromised_key'),

  /// `other`.
  other('other');

  /// API value.
  final String value;
  const ComplianceReviewViolatedPolicyCategory(this.value);
}

/// Optional per-message determination, independent of the overall conclusion.
@immutable
final class ComplianceReviewVerdict {
  /// One of the case's transcript item IDs.
  final String itemId;

  /// The reviewer's finding.
  final ComplianceReviewDetermination determination;

  /// Optional with a violation. Omit otherwise.
  final ComplianceReviewViolatedPolicyCategory? policyCategory;

  /// Creates a verdict on one transcript.
  ComplianceReviewVerdict({
    required this.itemId,
    required this.determination,
    this.policyCategory,
  }) {
    if (itemId.trim().isEmpty) throw ArgumentError('Provide an item ID');
    if (determination == ComplianceReviewDetermination.noViolation &&
        policyCategory != null) {
      throw ArgumentError('Only violations can specify a category');
    }
  }

  /// Serializes the determination and optional category.
  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'determination': determination.value,
    'policy_category': ?policyCategory?.value,
  };
}

/// Filter cases by their current state.
enum ComplianceReviewCaseFilter {
  /// Awaiting a response.
  open,

  /// No longer taking responses.
  closed,
}

/// Sort by when a case was first sent or last changed.
enum ComplianceReviewOrderBy {
  /// Time the case was sent.
  createdAt,

  /// Last modification time.
  updatedAt,
}
