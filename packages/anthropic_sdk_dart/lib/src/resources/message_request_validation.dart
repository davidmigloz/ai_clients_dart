import '../client/config.dart';
import '../errors/exceptions.dart';

/// Validates fields rejected by the 2026-10-21 Messages contract.
///
/// Validate the serialized shape at the request boundary so older requests can
/// still be constructed, parsed, and sent with the legacy API version.
void validateMessageRequestVersion(
  String? apiVersion,
  Map<String, dynamic> body,
) {
  if (apiVersion?.trim() != AnthropicConfig.defaultApiVersion) return;
  _validateBody(body, '');
}

/// Applies the same version rules to every request in a message batch.
void validateBatchRequestVersion(
  String? apiVersion,
  Map<String, dynamic> body,
) {
  if (apiVersion?.trim() != AnthropicConfig.defaultApiVersion) return;
  if (body['requests'] case final List<Object?> requests) {
    for (final (index, item) in requests.indexed) {
      if (item case {'params': final Map<String, dynamic> params}) {
        _validateBody(params, 'requests[$index].params.');
      }
    }
  }
}

void _validateBody(Map<String, dynamic> body, String prefix) {
  for (final field in const ['temperature', 'top_p', 'top_k']) {
    if (body.containsKey(field)) {
      _reject('$prefix$field', 'Remove the sampling parameter');
    }
  }

  if (body['messages'] case final List<Object?> messages) {
    for (final (index, message) in messages.indexed) {
      if (message case {
        'role': final String role,
        'content': final List<Object?> blocks,
      }) {
        final field = '${prefix}messages[$index].content';
        for (final (blockIndex, block) in blocks.indexed) {
          if (block case {'type': 'document'} when role == 'assistant') {
            _reject(
              '$field[$blockIndex]',
              'Send direct document blocks in user messages',
            );
          }
          if (role == 'user') {
            _validateUserCitations(block, '$field[$blockIndex]');
          }
        }
      }
    }
  }
}

void _validateUserCitations(Object? block, String field) {
  switch (block) {
    case {'type': 'text', 'citations': final List<Object?> citations}
        when citations.isNotEmpty:
      _reject('$field.citations', 'Remove citations from user text blocks');
    case {
      'type': 'search_result' || 'tool_result' || 'mcp_tool_result',
      'content': final List<Object?> children,
    }:
      _validateUserCitationChildren(children, '$field.content');
    case {
      'type': 'document',
      'source': {'type': 'content', 'content': final List<Object?> children},
    }:
      _validateUserCitationChildren(children, '$field.source.content');
    case {
      'type': 'web_fetch_tool_result',
      'content': {
        'type': 'web_fetch_result',
        'content': final Object? document,
      },
    }:
      _validateUserCitations(document, '$field.content.content');
  }
}

void _validateUserCitationChildren(List<Object?> children, String field) {
  for (final (index, child) in children.indexed) {
    _validateUserCitations(child, '$field[$index]');
  }
}

Never _reject(String field, String advice) {
  throw ValidationException(
    fieldErrors: {
      field: [advice],
    },
    message:
        '$field is unsupported with API version '
        '${AnthropicConfig.defaultApiVersion}. $advice or explicitly '
        'configure apiVersion: AnthropicConfig.legacyApiVersion.',
  );
}

/// Add selectors only for explicitly requested beta fields, preserving
/// effective caller headers. Batch items share the same header.
void applyMessageOptions(
  Map<String, String> headers,
  Map<String, dynamic> body, {
  bool countTokens = false,
}) {
  final required = <String>{};
  void inspect(Map<String, dynamic> params, {bool batch = false}) {
    if (params['server_timeout_minutes'] case final int minutes
        when minutes < 15 || minutes > 60) {
      throw const ValidationException(
        fieldErrors: {
          'server_timeout_minutes': ['Expected 15 to 60'],
        },
        message: 'server_timeout_minutes must be between 15 and 60',
      );
    }
    if (params.containsKey('resumption') ||
        params.containsKey('server_timeout_minutes')) {
      required.add('resumption-2026-10-08');
    }
    if (params['thinking'] case {'display': 'titles'}) {
      required.add('thinking-display-titles-2026-12-01');
    }
    if (params.containsKey('billing_policy')) {
      required.add('user-profiles-billing-2026-10-01');
      // Batches report unsupported customer billing on individual items.
      if (params['billing_policy'] case {
        'bill_to': 'user_profile',
      } when !batch && !countTokens) {
        if (!headers.entries.any(
          (e) =>
              e.key.toLowerCase() == 'anthropic-user-profile-id' &&
              e.value.trim().isNotEmpty,
        )) {
          throw const ValidationException(
            fieldErrors: {
              'userProfileId': ['Required for linked billing'],
            },
            message: 'Customer billing requires a user profile ID',
          );
        }
      }
    }
  }

  if (body['requests'] case final List<Object?> requests) {
    for (final item in requests) {
      if (item case {'params': final Map<String, dynamic> params}) {
        inspect(params, batch: true);
      }
    }
  } else {
    inspect(body);
  }
  if (required.isNotEmpty) {
    headers['anthropic-beta'] = {
      for (final flag
          in headers['anthropic-beta']?.split(',') ?? const <String>[])
        if (flag.trim().isNotEmpty) flag.trim(),
      ...required,
    }.join(',');
  }
}

/// Opaque tokens that services may echo in response diagnostics.
Set<String> messageDiagnosticTokens(Map<String, dynamic> body) => {
  if (body['resumption'] case {
    'token': final String token,
  } when token.isNotEmpty)
    token,
  if (body['requests'] case final List<Object?> requests)
    for (final item in requests)
      if (item case {
        'params': {'resumption': {'token': final String token}},
      } when token.isNotEmpty)
        token,
};
