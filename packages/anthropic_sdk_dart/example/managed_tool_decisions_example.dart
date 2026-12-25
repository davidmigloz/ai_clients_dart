import 'dart:convert';
import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Offline demonstration of Managed Agents custom tool permission handling.
/// In a live session send each event with client.sessions.events(id).send
/// and await acceptance before running an approved tool.
Future<void> main(List<String> args) async {
  const agentTool = CustomToolParams(
    name: 'lookup',
    description: 'Read the build status.',
    inputSchema: CustomToolInputSchema(),
    permissionPolicy: AlwaysAskPolicy(),
  );
  const session = CreateSessionParams(
    agent: AgentParamsId(id: 'agent_demo'),
    environmentId: 'env_demo',
    asyncTools: SessionAsyncToolsParams.enabled,
  );
  stdout
    ..writeln(jsonEncode(agentTool.toJson()))
    ..writeln(jsonEncode(session.toJson()));
  final call = AgentCustomToolUseEvent.fromJson(const {
    'type': 'agent.custom_tool_use',
    'id': 'evt_call',
    'name': 'lookup',
    'input': <String, dynamic>{},
    'evaluated_permission': 'ask',
    'processed_at': '2026-12-01T10:00:00Z',
  });
  final idle = SessionStatusIdleEvent.fromJson(const {
    'type': 'session.status_idle',
    'id': 'evt_idle',
    'processed_at': '2026-12-01T10:00:01Z',
    'stop_reason': {
      'type': 'requires_action',
      'event_ids': ['evt_call'],
    },
  });
  final reason = idle.stopReason;
  if (reason is! SessionRequiresAction || !reason.eventIds.contains(call.id)) {
    return;
  }
  if (call.name != 'lookup' || call.input.isNotEmpty) return;
  switch (call.evaluatedPermission) {
    case AgentEvaluatedPermission.allow:
      break;
    case AgentEvaluatedPermission.ask:
      // In production obtain explicit approval for this exact call.
      final approved = args.contains('--approve-demo');
      await _send(
        UserToolConfirmationEventParams(
          toolUseId: call.id,
          result: approved
              ? UserToolConfirmationResult.allow
              : UserToolConfirmationResult.deny,
        ),
      );
      if (!approved) return;
    case AgentEvaluatedPermission.deny:
    case AgentEvaluatedPermission.unknown:
    case null:
      return;
  }
  await _send(
    UserCustomToolResultEventParams(
      customToolUseId: call.id,
      content: const [
        {'type': 'text', 'text': 'Build passed.'},
      ],
    ),
  );
}

Future<void> _send(EventParams event) async {
  final params = SendSessionEventsParams(events: [event]);
  stdout.writeln(jsonEncode(params.toJson()));
}
