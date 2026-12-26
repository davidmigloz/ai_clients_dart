import '../../utils/admin_record.dart';
import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';

/// Authentication method returned on reads. The service never returns secrets.
final class ClaudeTagCredentialAuth extends AdminRecord {
  /// Reads configuration metadata for a known or future authentication method.
  ClaudeTagCredentialAuth.fromJson(Map<String, dynamic> json)
    : type = adminTag(json),
      super(json) {
    if (json.containsKey('key') ||
        json.containsKey('password') ||
        json.containsKey('username') ||
        json.containsKey('private_key')) {
      throw const FormatException('Unexpected credential material');
    }
    final jwt = type == 'oauth2_jwt_bearer';
    final scoped = jwt || type == 'gcp_service_account_key';
    headerNames = type == 'bearer'
        ? List.unmodifiable(
            readField<List<dynamic>>(json, 'headers').map((item) {
              final header = item as Map<String, dynamic>;
              if (header.containsKey('value')) {
                throw const FormatException(
                  'Unexpected credential header value',
                );
              }
              return readField<String>(header, 'name');
            }),
          )
        : null;
    subject = scoped ? readField<String?>(json, 'subject') : null;
    scope = jwt
        ? readField<String?>(json, 'scope')
        : scoped
        ? readField<String>(json, 'scope')
        : null;
    issuer = jwt ? readField<String>(json, 'issuer') : null;
    audience = jwt ? readField<String>(json, 'audience') : null;
    tokenEndpoint = jwt ? readField<String>(json, 'token_endpoint') : null;
    jwtLifetimeSeconds = jwt
        ? readField<int>(json, 'jwt_lifetime_seconds')
        : null;
  }

  /// Raw authentication type, including read-only methods.
  final String type;

  /// Names of bearer headers.
  late final List<String>? headerNames;

  /// OAuth subject.
  late final String? subject;

  /// OAuth scope.
  late final String? scope;

  /// JWT issuer.
  late final String? issuer;

  /// JWT audience.
  late final String? audience;

  /// Token exchange endpoint.
  late final String? tokenEndpoint;

  /// JWT lifetime.
  late final int? jwtLifetimeSeconds;
}

/// Credentials accepted on writes. Never log the result of [toJson].
final class ClaudeTagCredentialParams {
  ClaudeTagCredentialParams._(
    Map<String, dynamic> data, {
    this.updateOnly = false,
  }) : _data = deepUnmodifiableMap(data);

  /// Supplies complete header values including any authorization scheme.
  factory ClaudeTagCredentialParams.bearer(
    List<({String name, String value})> headers,
  ) {
    if (headers.isEmpty || headers.length > 16) {
      throw ArgumentError('Expected 1 to 16 headers');
    }
    return ClaudeTagCredentialParams._({
      'type': 'bearer',
      'headers': [
        for (final h in headers) {'name': h.name, 'value': h.value},
      ],
    });
  }

  /// Supplies HTTP Basic credentials.
  ClaudeTagCredentialParams.basic({
    required String username,
    required String password,
  }) : this._({'type': 'basic', 'username': username, 'password': password});

  /// Google Cloud service account key JSON and scopes.
  ClaudeTagCredentialParams.gcp({
    required String key,
    required String scope,
    String? subject,
  }) : this._({
         'type': 'gcp_service_account_key',
         'key': key,
         'scope': scope,
         'subject': ?subject,
       });

  /// Partially changes a Google Cloud credential. Null clears the subject.
  ClaudeTagCredentialParams.updateGcp({
    String? key,
    String? scope,
    Object? subject = unsetCopyWithValue,
  }) : this._({
         'type': 'gcp_service_account_key',
         'key': ?key,
         'scope': ?scope,
         if (subject != unsetCopyWithValue) 'subject': subject as String?,
       }, updateOnly: true);

  /// OAuth JWT bearer grant.
  ClaudeTagCredentialParams.jwt({
    required String privateKey,
    required String tokenEndpoint,
    required String issuer,
    required String audience,
    String? scope,
    String? subject,
    int? jwtLifetimeSeconds,
  }) : this._({
         'type': 'oauth2_jwt_bearer',
         'private_key': privateKey,
         'token_endpoint': tokenEndpoint,
         'issuer': issuer,
         'audience': audience,
         'scope': ?scope,
         'subject': ?subject,
         'jwt_lifetime_seconds': ?jwtLifetimeSeconds,
       });

  /// Partial JWT update. Null clears scope or subject and resets the lifetime.
  ClaudeTagCredentialParams.updateJwt({
    String? privateKey,
    String? tokenEndpoint,
    String? issuer,
    String? audience,
    Object? scope = unsetCopyWithValue,
    Object? subject = unsetCopyWithValue,
    Object? jwtLifetimeSeconds = unsetCopyWithValue,
  }) : this._({
         'type': 'oauth2_jwt_bearer',
         'private_key': ?privateKey,
         'token_endpoint': ?tokenEndpoint,
         'issuer': ?issuer,
         'audience': ?audience,
         if (scope != unsetCopyWithValue) 'scope': scope as String?,
         if (subject != unsetCopyWithValue) 'subject': subject as String?,
         if (jwtLifetimeSeconds != unsetCopyWithValue)
           'jwt_lifetime_seconds': jwtLifetimeSeconds as int?,
       }, updateOnly: true);
  final Map<String, dynamic> _data;

  /// True for partial settings that cannot create a credential.
  final bool updateOnly;

  /// Contains secret material intended only for the API.
  Map<String, dynamic> toJson() => Map.of(_data);
  @override
  String toString() => 'ClaudeTagCredentialParams([redacted])';
}

/// Action to take on a matching domain.
enum ClaudeTagDomainAction {
  /// Permit the matched requests.
  allow,

  /// Block the matched requests.
  block,
}

/// HTTP methods that can appear in domain rules.
enum ClaudeTagDomainMethod {
  /// GET.
  get,

  /// HEAD.
  head,

  /// POST.
  post,

  /// PUT.
  put,

  /// PATCH.
  patch,

  /// DELETE.
  delete,

  /// OPTIONS.
  options,
}

/// Match criteria for domain creation and partial updates.
final class ClaudeTagDomainMatchParams {
  /// Supply hosts on creation. Omission retains defaults or prior rules.
  /// Null methods or paths match all. Only blocks can cover all ports.
  ClaudeTagDomainMatchParams({
    List<String>? hosts,
    Object? ports = unsetCopyWithValue,
    Object? methods = unsetCopyWithValue,
    Object? pathPatterns = unsetCopyWithValue,
  }) : _data = deepUnmodifiableMap({
         'hosts': ?hosts,
         if (ports != unsetCopyWithValue) 'ports': copyWithList<int>(ports),
         if (methods != unsetCopyWithValue)
           'methods': copyWithList<ClaudeTagDomainMethod>(
             methods,
           )?.map((e) => e.name.toUpperCase()).toList(),
         if (pathPatterns != unsetCopyWithValue)
           'path_patterns': copyWithList<String>(pathPatterns),
       });
  final Map<String, dynamic> _data;

  /// Validates cross-field constraints and encodes a rule.
  Map<String, dynamic> toJson({
    ClaudeTagDomainAction? action,
    bool creating = false,
  }) {
    final hosts = _data['hosts'] as List?;
    if (creating && hosts == null || hosts != null && hosts.isEmpty) {
      throw ArgumentError('Hosts are required');
    }
    if (hosts != null &&
        hosts.contains('*') &&
        (action == ClaudeTagDomainAction.block || hosts.length > 1)) {
      throw ArgumentError('Wildcard must be the sole host of an allow rule');
    }
    if (action == ClaudeTagDomainAction.allow &&
        _data.containsKey('ports') &&
        _data['ports'] == null) {
      throw ArgumentError('Allow rules need explicit ports or the default');
    }
    if (!creating &&
        action != null &&
        !const ['ports', 'methods', 'path_patterns'].every(_data.containsKey)) {
      throw ArgumentError('Changing action requires ports, methods and paths');
    }
    return Map.of(_data);
  }
}

/// The Plugins a Bundle holds, which load in the sessions that can use the Bundle.
final class ClaudeTagBundlePlugins extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagBundlePlugins.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_plugins') {
    bundleId = readField<String>(json, 'bundle_id');
    pluginIds = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'plugin_ids'),
    );
  }

  /// Wire discriminator.
  String get type => 'bundle_plugins';

  /// The Bundle's identifier.
  late final String bundleId;

  /// The Plugins' identifiers, in the order the Bundle holds them.
  late final List<String> pluginIds;
}

/// The GitHub repositories a Bundle grants Claude write access or read-only access to.
final class ClaudeTagBundleRepositories extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagBundleRepositories.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_repositories') {
    bundleId = readField<String>(json, 'bundle_id');
    repositories = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'repositories'),
    );
    readOnlyRepositories = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'read_only_repositories'),
    );
  }

  /// Wire discriminator.
  String get type => 'bundle_repositories';

  /// The Bundle's identifier, starting with `capp_`.
  late final String bundleId;

  /// The repositories with write access.
  late final List<String> repositories;

  /// The repositories with read-only access, spelled and sorted like `repositories`.
  late final List<String> readOnlyRepositories;
}

/// A secret a Bundle holds for an outside service.
final class ClaudeTagBundleCredential extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagBundleCredential.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_credential') {
    id = readField<String>(json, 'id');
    bundleId = readField<String>(json, 'bundle_id');
    displayName = readField<String>(json, 'display_name');
    allowedHosts = List<String>.unmodifiable(
      readField<List<dynamic>>(json, 'allowed_hosts'),
    );
    pathPrefixes = readField<Object?>(json, 'path_prefixes') != null
        ? List<String>.unmodifiable(
            readField<List<dynamic>>(json, 'path_prefixes'),
          )
        : null;
    auth = ClaudeTagCredentialAuth.fromJson(
      readField<Map<String, dynamic>>(json, 'auth'),
    );
    readOnly = readField<bool>(json, 'read_only');
    lastUsedAt = readField<Object?>(json, 'last_used_at') != null
        ? DateTime.parse(readField<String>(json, 'last_used_at'))
        : null;
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// Wire discriminator.
  String get type => 'bundle_credential';

  /// The credential's identifier.
  late final String id;

  /// The Bundle's identifier.
  late final String bundleId;

  /// The credential's name.
  late final String displayName;

  /// The hosts the credential is sent to.
  late final List<String> allowedHosts;

  /// The starts of the paths the credential is sent to.
  late final List<String>? pathPrefixes;

  /// How the credential authenticates.
  late final ClaudeTagCredentialAuth auth;

  /// True when this API cannot update or delete the credential.
  late final bool readOnly;

  /// Time the credential was last sent.
  late final DateTime? lastUsedAt;

  /// Time the credential was created.
  late final DateTime createdAt;

  /// Time of the last change to the credential.
  late final DateTime updatedAt;
}

/// A request matches a bundle domain when it meets all of these conditions.
final class ClaudeTagBundleDomainMatch extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagBundleDomainMatch.fromJson(Map<String, dynamic> json) : super(json) {
    hosts = List<String>.unmodifiable(readField<List<dynamic>>(json, 'hosts'));
    ports = readField<Object?>(json, 'ports') != null
        ? List<int>.unmodifiable(readField<List<dynamic>>(json, 'ports'))
        : null;
    methods = readField<Object?>(json, 'methods') != null
        ? List<String>.unmodifiable(readField<List<dynamic>>(json, 'methods'))
        : null;
    pathPatterns = readField<Object?>(json, 'path_patterns') != null
        ? List<String>.unmodifiable(
            readField<List<dynamic>>(json, 'path_patterns'),
          )
        : null;
    condition = readField<String?>(json, 'condition');
  }

  /// The hosts.
  late final List<String> hosts;

  /// The ports.
  late final List<int>? ports;

  /// The HTTP methods.
  late final List<String>? methods;

  /// RE2 regular expressions for the paths.
  late final List<String>? pathPatterns;

  /// A CEL expression that the requests also fit.
  late final String? condition;
}

/// A network rule of a Bundle.
final class ClaudeTagBundleDomain extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagBundleDomain.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_domain') {
    id = readField<String>(json, 'id');
    bundleId = readField<String>(json, 'bundle_id');
    match = ClaudeTagBundleDomainMatch.fromJson(
      readField<Map<String, dynamic>>(json, 'match'),
    );
    action = adminTag(readField<Map<String, dynamic>>(json, 'action'));
    readOnly = readField<bool>(json, 'read_only');
    createdAt = DateTime.parse(readField<String>(json, 'created_at'));
    updatedAt = DateTime.parse(readField<String>(json, 'updated_at'));
  }

  /// Wire discriminator.
  String get type => 'bundle_domain';

  /// The Bundle Domain's identifier.
  late final String id;

  /// The Bundle's identifier.
  late final String bundleId;

  /// The requests it covers.
  late final ClaudeTagBundleDomainMatch match;

  /// What happens to those requests.
  late final String action;

  /// True when this API cannot update or delete the Bundle Domain.
  late final bool readOnly;

  /// Time the Bundle Domain was created.
  late final DateTime createdAt;

  /// Time of the last change to the Bundle Domain.
  late final DateTime updatedAt;
}

/// Confirms that a Bundle Domain was deleted.
final class ClaudeTagDeletedBundleDomain extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagDeletedBundleDomain.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_domain_deleted') {
    bundleDomainId = readField<String>(json, 'bundle_domain_id');
  }

  /// Wire discriminator.
  String get type => 'bundle_domain_deleted';

  /// The identifier the Bundle Domain had.
  late final String bundleDomainId;
}

/// Confirms that a credential was deleted.
final class ClaudeTagDeletedBundleCredential extends AdminRecord {
  /// Decodes a server response and retains future fields.
  ClaudeTagDeletedBundleCredential.fromJson(Map<String, dynamic> json)
    : super(json, type: 'bundle_credential_deleted') {
    bundleCredentialId = readField<String>(json, 'bundle_credential_id');
  }

  /// Wire discriminator.
  String get type => 'bundle_credential_deleted';

  /// The identifier the credential had.
  late final String bundleCredentialId;
}
