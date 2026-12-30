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

/// Connector version for tool results with base64 images.
const mcpImageBeta = 'mcp-client-2026-11-21';

/// Match the serialized input, including forward-compatible raw blocks.
bool requiresMcpImageBeta(Object? messages) {
  if (messages is! Iterable<Object?>) return false;
  for (final message in messages) {
    if (message case {'content': final List<Object?> blocks}) {
      for (final block in blocks) {
        if (block case {
          'type': 'mcp_tool_result',
          'content': final List<Object?> items,
        }) {
          if (items.any((item) => item is Map && item['type'] == 'image')) {
            return true;
          }
        }
      }
    }
  }
  return false;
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
    if (requiresMcpImageBeta(params['messages'])) required.add(mcpImageBeta);
    // A credit redeems a previous refusal with a full request. The
    // resumption beta uses its own token for cross-model continuation.
    if (!batch && params.containsKey('fallback_credit_token')) {
      final conflict = switch (params) {
        _ when countTokens => 'token counting',
        {'resumption': {'type': 'enabled'}} => 'enabled resumption',
        {'thread': {'type': 'continue'}} => 'thread continuation',
        {'fallbacks': _} => 'server-side fallback',
        _ => null,
      };
      if (conflict != null) {
        throw ValidationException(
          message: 'Cannot combine fallback_credit_token with $conflict',
          fieldErrors: {
            'fallback_credit_token': ['Incompatible with $conflict'],
          },
        );
      }
    }
    // Batch errors are per item. Continuations inherit thread tools.
    if (!batch && params['messages'] is List<Object?>) {
      _validateRunningResults(params);
    }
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
  final flags = {
    for (final value
        in headers['anthropic-beta']?.split(',') ?? const <String>[])
      if (value.trim().isNotEmpty) value.trim(),
    ...required,
  };
  if (flags.contains(mcpImageBeta) &&
      flags.any(
        (flag) => flag.startsWith('mcp-client-') && flag != mcpImageBeta,
      )) {
    throw const ValidationException(
      message: 'Use only mcp-client-2026-11-21 for MCP images',
      fieldErrors: {
        'anthropic-beta': ['Conflicting MCP connector versions'],
      },
    );
  }
  if (required.isNotEmpty) headers['anthropic-beta'] = flags.join(',');
}

/// Opaque tokens that services may echo in response diagnostics.
Set<String> messageDiagnosticTokens(Map<String, dynamic> body) {
  final tokens = <String>{};
  void inspectTool(Object? item) {
    if (item case {'authorization_token': final String token}) {
      tokens.add(token);
    }
    if (item case {'server_definition': {'url': final String url}}) {
      tokens.add(url);
    }
  }

  void inspectChange(Object? change) {
    if (change case {
      'tool': {
        'type': 'tool_definition',
        'definition': final Object definition,
      },
    }) {
      inspectTool(definition);
    }
  }

  void inspect(Map<String, dynamic> params) {
    if (params['mcp_servers'] case final List<Object?> servers) {
      for (final server in servers) {
        inspectTool(server);
        if (server case {'url': final String url}) tokens.add(url);
      }
    }
    if (params['tools'] case final List<Object?> tools) {
      tools.forEach(inspectTool);
    }
    // Inspect only tool-change envelopes, never arbitrary tool input or metadata.
    if (params['messages'] case final List<Object?> messages) {
      for (final message in messages) {
        if (message case {'content': final List<Object?> blocks}) {
          for (final block in blocks) {
            inspectChange(block);
            if (block case {'tool_changes': final List<Object?> changes}) {
              changes.forEach(inspectChange);
            }
          }
        }
      }
    }
    if (params['resumption'] case {'token': final String token}) {
      tokens.add(token);
    }
    switch (params['fallback_credit_token']) {
      case final String token || {'token': final String token}:
        tokens.add(token);
    }
  }

  inspect(body);
  if (body['requests'] case final List<Object?> requests) {
    for (final item in requests) {
      if (item case {'params': final Map<String, dynamic> params}) {
        inspect(params);
      }
    }
  }
  return tokens..remove('');
}

void _validateRunningResults(Map<String, dynamic> params) {
  if (params['thread'] case {'type': 'continue'}) return;
  final tools = params['tools'];
  final builtIns = <String>{
    if (tools is List<Object?>)
      for (final tool in tools)
        if (tool case {
          'name': final String name,
          'type': final String type,
        } when type != 'custom')
          name,
  };
  final hasWait =
      tools is List<Object?> &&
      tools.any(
        (tool) =>
            tool is Map &&
            tool['type'] == 'wait_20261101' &&
            tool['name'] == 'wait',
      );
  void reject(String field, String reason) => throw ValidationException(
    message: reason,
    fieldErrors: {
      field: [reason],
    },
  );
  // Capture the active declaration at the time of each call. Removing a
  // custom tool later doesn't invalidate late results for earlier calls.
  var waitAvailable = hasWait;
  var waitReplaced = false;
  var running = false;
  final synchronous = <String>{};
  void change(Object? block) {
    switch (block) {
      case {
        'type': 'tool_addition',
        'tool': {
          'type': 'tool_definition',
          'definition': final Map<String, dynamic> tool,
        },
      }:
        if (tool['name'] case final String name) {
          if (name == 'wait') waitReplaced = true;
          if (tool['type'] == null || tool['type'] == 'custom') {
            builtIns.remove(name);
          } else {
            builtIns.add(name);
          }
        }
      case {
        'type': final String action,
        'tool': {'type': 'tool_reference', 'name': 'wait'},
      }:
        if (action == 'tool_removal') waitAvailable = false;
        if (action == 'tool_addition') waitAvailable = hasWait;
    }
  }

  for (final message in params['messages'] as List<Object?>) {
    if (message case {'content': final List<Object?> blocks}) {
      for (final block in blocks) {
        change(block);
        if (block case {
          'type': 'compaction',
          'tool_changes': final List<Object?> changes,
        }) {
          changes.forEach(change);
        }
        switch (block) {
          case {
            'type': 'tool_use',
            'id': final String id,
            'name': final String name,
          }:
            final caller = block['caller'];
            if (block['toolset_name'] != null ||
                (caller is Map && caller['type'] != 'direct') ||
                builtIns.contains(name)) {
              synchronous.add(id);
            }
          case {
            'type': 'tool_result',
            'status': 'running',
            'tool_use_id': final String id,
          }:
            running = true;
            if (synchronous.contains(id)) {
              reject('messages', 'Only direct custom calls can be running');
            }
            if (params['compaction'] != null) {
              reject(
                'compaction',
                'Remove on-demand compaction for running results',
              );
            }
        }
      }
    }
  }
  if (running && (!waitAvailable || waitReplaced)) {
    reject(
      'tools',
      'Keep the built-in wait tool available for running results',
    );
  }
}
