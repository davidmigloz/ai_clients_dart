import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/request_auth.dart';
import '../errors/response_error.dart';
import '../models/managed_agents/credentials/create_credential_params.dart';
import '../models/managed_agents/credentials/credential.dart';
import '../models/managed_agents/credentials/credential_list_response.dart';
import '../models/managed_agents/credentials/credential_validation.dart';
import '../models/managed_agents/credentials/update_credential_params.dart';
import '../utils/path_segment.dart';
import 'base_resource.dart';

/// Beta header for the Managed Agents API.
const _betaHeader = 'managed-agents-2026-04-01';

/// Resource for vault credentials (Beta).
///
/// Credentials store authentication details used by agents during sessions.
class VaultCredentialsResource extends ResourceBase {
  /// The vault ID this resource is scoped to.
  final String vaultId;

  /// Creates a [VaultCredentialsResource].
  VaultCredentialsResource({
    required this.vaultId,
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Creates a new credential in the vault.
  ///
  /// The optional [abortTrigger] allows canceling the request.
  Future<Credential> create(
    CreateCredentialParams request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('POST', url)..headers.addAll(headers);
    _encodeCredential(httpRequest, request.toJson());

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, Credential.fromJson);
  }

  /// Lists credentials in the vault.
  ///
  /// Parameters:
  /// - [limit]: Maximum number of credentials to return.
  /// - [page]: Pagination token from a previous response.
  /// - [includeArchived]: Whether to include archived credentials.
  /// - [abortTrigger]: Allows canceling the request.
  Future<ListCredentialsResponse> list({
    int? limit,
    String? page,
    bool? includeArchived,
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final queryParams = <String, dynamic>{
      'limit': ?limit?.toString(),
      'page': ?page,
      'include_archived': ?includeArchived?.toString(),
    };

    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials',
      queryParams: queryParams.isEmpty ? null : queryParams,
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, ListCredentialsResponse.fromJson);
  }

  /// Retrieves a specific credential.
  ///
  /// Parameters:
  /// - [credentialId]: The ID of the credential to retrieve.
  /// - [abortTrigger]: Allows canceling the request.
  Future<Credential> retrieve(
    String credentialId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials'
      '/${encodePathSegment(credentialId, 'credentialId')}',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('GET', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, Credential.fromJson);
  }

  /// Updates a credential.
  ///
  /// Parameters:
  /// - [credentialId]: The ID of the credential to update.
  /// - [request]: The update parameters.
  /// - [abortTrigger]: Allows canceling the request.
  Future<Credential> update(
    String credentialId,
    UpdateCredentialParams request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials'
      '/${encodePathSegment(credentialId, 'credentialId')}',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('POST', url)..headers.addAll(headers);
    _encodeCredential(httpRequest, request.toJson());

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, Credential.fromJson);
  }

  /// Deletes a credential.
  ///
  /// Parameters:
  /// - [credentialId]: The ID of the credential to delete.
  /// - [abortTrigger]: Allows canceling the request.
  Future<DeletedCredential> delete(
    String credentialId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials'
      '/${encodePathSegment(credentialId, 'credentialId')}',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('DELETE', url)..headers.addAll(headers);

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, DeletedCredential.fromJson);
  }

  /// Archives a credential.
  ///
  /// Parameters:
  /// - [credentialId]: The ID of the credential to archive.
  /// - [abortTrigger]: Allows canceling the request.
  Future<Credential> archive(
    String credentialId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials'
      '/${encodePathSegment(credentialId, 'credentialId')}/archive',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(<String, dynamic>{});

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, Credential.fromJson);
  }

  /// Validates a credential by probing its MCP server (Beta).
  ///
  /// Attempts an MCP-OAuth handshake (and a token refresh if applicable) and
  /// returns the typed [CredentialValidation] result. Sensitive values in any
  /// captured HTTP responses are scrubbed.
  ///
  /// Parameters:
  /// - [credentialId]: The ID of the credential to validate.
  /// - [abortTrigger]: Allows canceling the request.
  Future<CredentialValidation> validateCredential(
    String credentialId, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();
    final url = requestBuilder.buildUrl(
      '/v1/vaults/${encodePathSegment(vaultId, 'vaultId')}/credentials'
      '/${encodePathSegment(credentialId, 'credentialId')}/mcp_oauth_validate',
    );
    final headers = requiredBetaHeaders(this, _betaHeader);
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(<String, dynamic>{});

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );

    return decodeApiJsonResponse(response, CredentialValidation.fromJson);
  }
}

// Only inspect authentication fields. Metadata and display names are not
// credentials and can contain ordinary diagnostic text.
void _encodeCredential(http.Request request, Map<String, dynamic> body) {
  request.body = jsonEncode(body);
  final values = <String>{};
  void inspect(Object? object) {
    if (object is! Map) return;
    for (final key in const [
      'access_token',
      'refresh_token',
      'client_secret',
      'token',
      'secret_value',
      'mcp_server_url',
      'token_endpoint',
    ]) {
      if (object[key] case final String value when value.isNotEmpty) {
        values.add(value);
      }
    }
    inspect(object['refresh']);
    inspect(object['token_endpoint_auth']);
  }

  inspect(body['auth']);
  withRequestDiagnosticCredentials(request, values);
}
