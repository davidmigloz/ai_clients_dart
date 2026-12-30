// ignore_for_file: avoid_print

import 'dart:io';

import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Streams Claude on Bedrock Runtime or Mantle.
///
/// Run with "runtime" or "mantle" followed by a model or inference profile
/// ID. Set AWS_REGION and either AWS_BEARER_TOKEN_BEDROCK or the standard
/// AWS IAM environment credentials. For older models set
/// BEDROCK_ANTHROPIC_VERSION to the version the model accepts.
/// Set COUNT_TOKENS=true only where supported and optionally supply
/// ANTHROPIC_USER_PROFILE_ID for an attributed invocation.
Future<void> main(List<String> arguments) async {
  if (arguments.length != 2 ||
      (arguments.first != 'runtime' && arguments.first != 'mantle')) {
    throw ArgumentError('Usage: bedrock_example.dart runtime|mantle model-id');
  }
  final config = AnthropicConfig(
    apiVersion:
        Platform.environment['BEDROCK_ANTHROPIC_VERSION'] ??
        AnthropicConfig.defaultApiVersion,
  );
  final AnthropicClient client = switch (arguments.first) {
    'runtime' => AnthropicBedrockClient(config: config),
    _ => AnthropicBedrockMantleClient(config: config),
  };
  try {
    final request = MessageCreateRequest(
      model: arguments.last,
      maxTokens: 128,
      messages: [InputMessage.user('Explain token counting in one sentence.')],
    );
    if (Platform.environment['COUNT_TOKENS'] == 'true') {
      final count = await client.messages.countTokens(
        TokenCountRequest.fromMessageCreateRequest(request),
      );
      stdout.writeln('Input tokens: ${count.inputTokens}');
    }
    await for (final event in client.messages.createStream(
      request,
      userProfileId: Platform.environment['ANTHROPIC_USER_PROFILE_ID'],
    )) {
      if (event is ErrorEvent) throw MessageStreamFailure(event);
      if (event case ContentBlockDeltaEvent(delta: TextDelta(:final text))) {
        stdout.write(text);
      }
    }
    stdout.writeln();
  } finally {
    client.close();
  }
}
