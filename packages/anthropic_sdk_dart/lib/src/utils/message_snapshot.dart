import 'dart:convert';

import '../models/messages/input_message.dart';
import '../models/messages/message.dart';
import '../models/messages/message_create_request.dart';

/// Some blocks expose caller-owned maps. Never let a callback change what
/// is about to be replayed, validated or executed.
Map<String, dynamic> snapshotJson(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

/// Detach the observed response from executable or replayable blocks.
Message snapshotMessage(Message reply) =>
    Message.fromJson(snapshotJson(reply.toJson()));

/// Capture request fields before the first asynchronous gap.
MessageCreateRequest snapshotRequest(MessageCreateRequest request) =>
    MessageCreateRequest.fromJson(snapshotJson(request.toJson()));

/// Copy caller-owned blocks when staging a resumable thread.
InputMessage snapshotInput(InputMessage input) =>
    InputMessage.fromJson(snapshotJson(input.toJson()));
