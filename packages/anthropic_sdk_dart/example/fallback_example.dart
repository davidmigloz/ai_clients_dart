// ignore_for_file: avoid_print
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';

/// Server-side fallback example (Beta).
///
/// On Claude Fable 5.1 a safety classifier may decline a request with
/// `stop_reason: "refusal"`. Opt into the `fallbacks` chain to automatically
/// re-run a refused request on another model (billed at the fallback model's
/// rates). Requires the `server-side-fallback-2026-07-01` beta header; add
/// `fallback-credit-2026-07-01` to reuse the cache-miss credit on manual retries.
///
/// Set ANTHROPIC_API_KEY with access to Claude Fable 5.1 and Claude Opus 5.
/// Enable the fallback and fallback-credit betas for the account.
void main() async {
  final client = AnthropicClient.fromEnvironment();

  try {
    // Example 1: server-side fallback chain
    print('=== Server-side fallback ===');
    final response = await client.messages.create(
      MessageCreateRequest(
        model: 'claude-fable-5-1',
        maxTokens: 1024,
        messages: [InputMessage.user('Summarize the plot of Hamlet.')],
        // If claude-fable-5-1 declines, re-run this turn on claude-opus-5.
        // Per-attempt overrides (max_tokens, thinking, output_config, speed)
        // replace the top-level field for that hop only. Pass
        // `FallbacksParam.defaultMode()` instead to use Anthropic's recommended
        // fallback models for each refusal category.
        fallbacks: const FallbacksParam.list([
          // Use the fallback model's default effort. Omit clearEffort
          // to inherit the primary request's effort where supported.
          FallbackConfigV2(
            model: 'claude-opus-5',
            outputConfig: OutputConfig(clearEffort: true),
          ),
        ]),
      ),
      betas: const ['server-side-fallback-2026-07-01'],
    );

    // A fallback hop is marked in `content` by a FallbackBlock; the model that
    // actually served the response appears as a `fallback_message` usage
    // iteration.
    for (final block in response.content) {
      if (block is FallbackBlock) {
        // `trigger` explains why `from` handed over — e.g. a policy refusal in
        // a named category (or `null` when uncategorized).
        print(
          'Fallback hop: ${block.from.model} -> ${block.to.model} '
          '(trigger: ${block.trigger.category?.value ?? 'uncategorized'})',
        );
      }
      if (block is TextBlock) {
        print('Response: ${block.text}');
      }
    }
    if (response.usage.iterations != null) {
      for (final iter in response.usage.iterations!) {
        if (iter.type == 'fallback_message') {
          print('Served by fallback model: ${iter.model}');
        }
      }
    }

    // For manual redemption, start from a request without a fallback chain.
    // This optional example makes an additional billable call and can make
    // one more on an eligible refusal. Leave it disabled by default.
    if (const bool.fromEnvironment('MANUAL_CREDIT')) {
      await manualCredit(client);
    }
  } finally {
    client.close();
  }
}

/// Run with -DMANUAL_CREDIT=true on an account with fallback credit access.
/// This simple text request has no tools and needs no partial tool history.
Future<void> manualCredit(AnthropicClient client) async {
  const betas = ['fallback-credit-2026-07-01'];
  final request = MessageCreateRequest(
    model: 'claude-fable-5-1',
    maxTokens: 1024,
    messages: [InputMessage.user('Summarize the plot of Hamlet.')],
  );
  final first = await client.messages.create(request, betas: betas);
  if (first.stopReason != StopReason.refusal) return;
  final token = first.stopDetails?.fallbackCreditToken;
  if (token == null || token.isEmpty) return;

  // Use an eligible model and the same conversation within five minutes.
  // Strict mode rejects an invalid redemption. With bestEffort a retry
  // can be served at the normal price. Never log the token.
  final retry = request.copyWith(
    model: 'claude-opus-5',
    fallbackCreditToken: FallbackCreditTokenParam.config(
      token: token,
      mode: FallbackCreditMode.strict,
    ),
  );
  final reply = await client.messages
      .createStream(retry, betas: betas)
      .finalMessage();
  switch (reply.usage.fallbackCredit?.status) {
    case FallbackCreditRedeemed():
      print('Credit redeemed');
    case FallbackCreditNotApplied(:final reason):
      print('Credit unavailable: ${reason.value}');
    case UnknownFallbackCreditStatus() || null:
      print('Credit outcome unknown');
  }
}
