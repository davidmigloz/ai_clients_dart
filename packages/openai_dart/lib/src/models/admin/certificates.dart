part of 'management.dart';

/// Immutable Admin response for `DeleteCertificateResponse`.
final class AdminDeleteCertificateResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminDeleteCertificateResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminDeleteCertificateResponse.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminDeleteCertificateResponse.id',
        adminString,
      )! {
    if (object != 'certificate.deleted') {
      throw const FormatException(
        'Invalid AdminDeleteCertificateResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;
}

/// Immutable Admin response for `ListCertificatesResponse`.
final class AdminListCertificatesResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminListCertificatesResponse.fromJson(super.json)
    : data = adminRequired(
        json,
        'data',
        'AdminListCertificatesResponse.data',
        (v, c) => List<AdminOrganizationCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) =>
                AdminOrganizationCertificate.fromJson(adminObject(item, c)),
          ),
        ),
      )!,
      firstId = adminRequired(
        json,
        'first_id',
        'AdminListCertificatesResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminRequired(
        json,
        'last_id',
        'AdminListCertificatesResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminListCertificatesResponse.hasMore',
        adminBool,
      )!,
      object = adminRequired(
        json,
        'object',
        'AdminListCertificatesResponse.object',
        adminString,
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminListCertificatesResponse.object',
      );
    }
  }

  /// Wire field `data`.
  final List<AdminOrganizationCertificate> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `object`.
  final String object;
}

/// Immutable Admin response for `OrganizationCertificate`.
final class AdminOrganizationCertificate extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationCertificate.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationCertificate.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminOrganizationCertificate.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminOrganizationCertificate.name',
        adminString,
        nullable: true,
      ),
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminOrganizationCertificate.createdAt',
        adminInt,
      )!,
      certificateDetails = adminRequired(
        json,
        'certificate_details',
        'AdminOrganizationCertificate.certificateDetails',
        (v, c) => AdminOrganizationCertificateCertificateDetails.fromJson(
          adminObject(v, c),
        ),
      )!,
      active = adminRequired(
        json,
        'active',
        'AdminOrganizationCertificate.active',
        adminBool,
      )! {
    if (object != 'organization.certificate') {
      throw const FormatException(
        'Invalid AdminOrganizationCertificate.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `certificate_details`.
  final AdminOrganizationCertificateCertificateDetails certificateDetails;

  /// Wire field `active`.
  final bool active;
}

/// Immutable Admin response for `OrganizationCertificateCertificateDetails`.
final class AdminOrganizationCertificateCertificateDetails extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationCertificateCertificateDetails.fromJson(super.json)
    : validAt = adminOptional(
        json,
        'valid_at',
        'AdminOrganizationCertificateCertificateDetails.validAt',
        adminInt,
      ),
      expiresAt = adminOptional(
        json,
        'expires_at',
        'AdminOrganizationCertificateCertificateDetails.expiresAt',
        adminInt,
      );

  /// Wire field `valid_at`.
  final int? validAt;

  /// Wire field `expires_at`.
  final int? expiresAt;
}

/// Immutable Admin response for `Certificate`.
final class AdminCertificate extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminCertificate.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminCertificate.object',
        adminString,
      )!,
      id = adminRequired(json, 'id', 'AdminCertificate.id', adminString)!,
      name = adminRequired(
        json,
        'name',
        'AdminCertificate.name',
        adminString,
        nullable: true,
      ),
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminCertificate.createdAt',
        adminInt,
      )!,
      certificateDetails = adminRequired(
        json,
        'certificate_details',
        'AdminCertificate.certificateDetails',
        (v, c) =>
            AdminCertificateCertificateDetails.fromJson(adminObject(v, c)),
      )!,
      active = adminOptional(
        json,
        'active',
        'AdminCertificate.active',
        adminBool,
      );

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `certificate_details`.
  final AdminCertificateCertificateDetails certificateDetails;

  /// Wire field `active`.
  final bool? active;
}

/// Immutable Admin response for `CertificateCertificateDetails`.
final class AdminCertificateCertificateDetails extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminCertificateCertificateDetails.fromJson(super.json)
    : validAt = adminOptional(
        json,
        'valid_at',
        'AdminCertificateCertificateDetails.validAt',
        adminInt,
      ),
      expiresAt = adminOptional(
        json,
        'expires_at',
        'AdminCertificateCertificateDetails.expiresAt',
        adminInt,
      ),
      content = adminOptional(
        json,
        'content',
        'AdminCertificateCertificateDetails.content',
        adminString,
      );

  /// Wire field `valid_at`.
  final int? validAt;

  /// Wire field `expires_at`.
  final int? expiresAt;

  /// Wire field `content`.
  final String? content;
}

/// Immutable Admin response for `ListProjectCertificatesResponse`.
final class AdminListProjectCertificatesResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminListProjectCertificatesResponse.fromJson(super.json)
    : data = adminRequired(
        json,
        'data',
        'AdminListProjectCertificatesResponse.data',
        (v, c) => List<AdminOrganizationProjectCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminOrganizationProjectCertificate.fromJson(
              adminObject(item, c),
            ),
          ),
        ),
      )!,
      firstId = adminRequired(
        json,
        'first_id',
        'AdminListProjectCertificatesResponse.firstId',
        adminString,
        nullable: true,
      ),
      lastId = adminRequired(
        json,
        'last_id',
        'AdminListProjectCertificatesResponse.lastId',
        adminString,
        nullable: true,
      ),
      hasMore = adminRequired(
        json,
        'has_more',
        'AdminListProjectCertificatesResponse.hasMore',
        adminBool,
      )!,
      object = adminRequired(
        json,
        'object',
        'AdminListProjectCertificatesResponse.object',
        adminString,
      )! {
    if (object != 'list') {
      throw const FormatException(
        'Invalid AdminListProjectCertificatesResponse.object',
      );
    }
  }

  /// Wire field `data`.
  final List<AdminOrganizationProjectCertificate> data;

  /// Wire field `first_id`.
  final String? firstId;

  /// Wire field `last_id`.
  final String? lastId;

  /// Wire field `has_more`.
  final bool hasMore;

  /// Wire field `object`.
  final String object;
}

/// Immutable Admin response for `OrganizationProjectCertificate`.
final class AdminOrganizationProjectCertificate extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationProjectCertificate.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationProjectCertificate.object',
        adminString,
      )!,
      id = adminRequired(
        json,
        'id',
        'AdminOrganizationProjectCertificate.id',
        adminString,
      )!,
      name = adminRequired(
        json,
        'name',
        'AdminOrganizationProjectCertificate.name',
        adminString,
        nullable: true,
      ),
      createdAt = adminRequired(
        json,
        'created_at',
        'AdminOrganizationProjectCertificate.createdAt',
        adminInt,
      )!,
      certificateDetails = adminRequired(
        json,
        'certificate_details',
        'AdminOrganizationProjectCertificate.certificateDetails',
        (v, c) =>
            AdminOrganizationProjectCertificateCertificateDetails.fromJson(
              adminObject(v, c),
            ),
      )!,
      active = adminRequired(
        json,
        'active',
        'AdminOrganizationProjectCertificate.active',
        adminBool,
      )! {
    if (object != 'organization.project.certificate') {
      throw const FormatException(
        'Invalid AdminOrganizationProjectCertificate.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `id`.
  final String id;

  /// Wire field `name`.
  final String? name;

  /// Wire field `created_at`.
  final int createdAt;

  /// Wire field `certificate_details`.
  final AdminOrganizationProjectCertificateCertificateDetails
  certificateDetails;

  /// Wire field `active`.
  final bool active;
}

/// Immutable Admin response for `OrganizationProjectCertificateCertificateDetails`.
final class AdminOrganizationProjectCertificateCertificateDetails
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationProjectCertificateCertificateDetails.fromJson(super.json)
    : validAt = adminOptional(
        json,
        'valid_at',
        'AdminOrganizationProjectCertificateCertificateDetails.validAt',
        adminInt,
      ),
      expiresAt = adminOptional(
        json,
        'expires_at',
        'AdminOrganizationProjectCertificateCertificateDetails.expiresAt',
        adminInt,
      );

  /// Wire field `valid_at`.
  final int? validAt;

  /// Wire field `expires_at`.
  final int? expiresAt;
}

/// Validated Admin parameters for `UploadCertificateRequest`.
final class AdminUploadCertificateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminUploadCertificateRequest({
    String? name,
    required String certificate,
  }) => AdminUploadCertificateRequest.fromJson({
    'name': ?name,
    'certificate': certificate,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminUploadCertificateRequest copyWith({
    Object? name = unsetCopyWithValue,
    String? certificate,
  }) => AdminUploadCertificateRequest(
    name: adminCopy<String>(
      name,
      this.name,
      'AdminUploadCertificateRequest.name',
    ),
    certificate: certificate ?? this.certificate,
  );

  /// Validates the wire fields and snapshots nested data.
  AdminUploadCertificateRequest.fromJson(Map<String, dynamic> json)
    : name = adminOptional(
        json,
        'name',
        'AdminUploadCertificateRequest.name',
        adminString,
      ),
      certificate = adminRequired(
        json,
        'certificate',
        'AdminUploadCertificateRequest.certificate',
        adminString,
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['name', 'certificate'].contains(key))) {
      throw const FormatException(
        'Unknown AdminUploadCertificateRequest field',
      );
    }
  }

  /// Wire field `name`.
  final String? name;

  /// Wire field `certificate`.
  final String certificate;
}

/// Validated Admin parameters for `ToggleCertificatesRequest`.
final class AdminToggleCertificatesRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminToggleCertificatesRequest({
    required List<String> certificateIds,
  }) => AdminToggleCertificatesRequest.fromJson({
    'certificate_ids': certificateIds,
  });

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminToggleCertificatesRequest copyWith({List<String>? certificateIds}) =>
      AdminToggleCertificatesRequest(
        certificateIds: certificateIds ?? this.certificateIds,
      );

  /// Validates the wire fields and snapshots nested data.
  AdminToggleCertificatesRequest.fromJson(Map<String, dynamic> json)
    : certificateIds = adminRequired(
        json,
        'certificate_ids',
        'AdminToggleCertificatesRequest.certificateIds',
        (v, c) => List<String>.unmodifiable(
          adminList(v, c).map((item) => adminString(item, c)),
        ),
      )!,
      super(json) {
    if (json.keys.any((key) => !const ['certificate_ids'].contains(key))) {
      throw const FormatException(
        'Unknown AdminToggleCertificatesRequest field',
      );
    }
    if (certificateIds.isEmpty || certificateIds.length > 10) {
      throw const FormatException(
        'Invalid AdminToggleCertificatesRequest.certificateIds',
      );
    }
  }

  /// Wire field `certificate_ids`.
  final List<String> certificateIds;
}

/// Immutable Admin response for `OrganizationCertificateActivationResponse`.
final class AdminOrganizationCertificateActivationResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationCertificateActivationResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationCertificateActivationResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationCertificateActivationResponse.data',
        (v, c) => List<AdminOrganizationCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) =>
                AdminOrganizationCertificate.fromJson(adminObject(item, c)),
          ),
        ),
      )! {
    if (object != 'organization.certificate.activation') {
      throw const FormatException(
        'Invalid AdminOrganizationCertificateActivationResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminOrganizationCertificate> data;
}

/// Immutable Admin response for `OrganizationCertificateDeactivationResponse`.
final class AdminOrganizationCertificateDeactivationResponse extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationCertificateDeactivationResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationCertificateDeactivationResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationCertificateDeactivationResponse.data',
        (v, c) => List<AdminOrganizationCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) =>
                AdminOrganizationCertificate.fromJson(adminObject(item, c)),
          ),
        ),
      )! {
    if (object != 'organization.certificate.deactivation') {
      throw const FormatException(
        'Invalid AdminOrganizationCertificateDeactivationResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminOrganizationCertificate> data;
}

/// Validated Admin parameters for `ModifyCertificateRequest`.
final class AdminModifyCertificateRequest extends _Record {
  /// Creates a request. Use clear flags for explicit nulls where supported.
  factory AdminModifyCertificateRequest({String? name}) =>
      AdminModifyCertificateRequest.fromJson({'name': ?name});

  /// Returns a validated copy. Omitted values retain their wire presence.
  AdminModifyCertificateRequest copyWith({Object? name = unsetCopyWithValue}) =>
      AdminModifyCertificateRequest(
        name: adminCopy<String>(
          name,
          this.name,
          'AdminModifyCertificateRequest.name',
        ),
      );

  /// Validates the wire fields and snapshots nested data.
  AdminModifyCertificateRequest.fromJson(Map<String, dynamic> json)
    : name = adminOptional(
        json,
        'name',
        'AdminModifyCertificateRequest.name',
        adminString,
      ),
      super(json) {
    if (json.keys.any((key) => !const ['name'].contains(key))) {
      throw const FormatException(
        'Unknown AdminModifyCertificateRequest field',
      );
    }
  }

  /// Wire field `name`.
  final String? name;
}

/// Immutable Admin response for `OrganizationProjectCertificateActivationResponse`.
final class AdminOrganizationProjectCertificateActivationResponse
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationProjectCertificateActivationResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationProjectCertificateActivationResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationProjectCertificateActivationResponse.data',
        (v, c) => List<AdminOrganizationProjectCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminOrganizationProjectCertificate.fromJson(
              adminObject(item, c),
            ),
          ),
        ),
      )! {
    if (object != 'organization.project.certificate.activation') {
      throw const FormatException(
        'Invalid AdminOrganizationProjectCertificateActivationResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminOrganizationProjectCertificate> data;
}

/// Immutable Admin response for `OrganizationProjectCertificateDeactivationResponse`.
final class AdminOrganizationProjectCertificateDeactivationResponse
    extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminOrganizationProjectCertificateDeactivationResponse.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminOrganizationProjectCertificateDeactivationResponse.object',
        adminString,
      )!,
      data = adminRequired(
        json,
        'data',
        'AdminOrganizationProjectCertificateDeactivationResponse.data',
        (v, c) => List<AdminOrganizationProjectCertificate>.unmodifiable(
          adminList(v, c).map(
            (item) => AdminOrganizationProjectCertificate.fromJson(
              adminObject(item, c),
            ),
          ),
        ),
      )! {
    if (object != 'organization.project.certificate.deactivation') {
      throw const FormatException(
        'Invalid AdminOrganizationProjectCertificateDeactivationResponse.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `data`.
  final List<AdminOrganizationProjectCertificate> data;
}
