# Review Checklist

Use the [package skill](../SKILL.md) for candidate preparation and verification.

## Implementation Review

Read and apply the [core review checklist](../../../../../../.agents/shared/api-toolkit/references/REVIEW_CHECKLIST-core.md) — it contains the full implementation review checklist applicable to all packages.

## Offline protocol sequences

- [ ] Update affected consumer skills and references in `skills/` in the same PR as public API or documented behavior changes. Check model compatibility, retries and stream behavior.
- [ ] Rebuild the [directional inventory](live-api-schema.md) and apply
  [delivery checks](implementation-patterns.md). Verify both backends and
  negative auth cases from the [joint guide](../../../google-alignment.md).
- [ ] Test setup ACK, error and timeout. Cancel during credentials, upgrade
  and setup. Late completion must not start work. Assert safe close reason,
  code, error/done order and cleanup of subscriptions, timers and sockets.
- [ ] Exercise text and binary JSON, malformed UTF-8, unknown envelopes,
  invalid known frames, top-level usage and voice activity alone and beside
  primary events, legacy nested usage and decimal-string counts.
- [ ] Check PCM and video MIME and bytes, manual VAD start/end versus boolean
  audioStreamEnd, interruption, interim/final transcription, generationComplete,
  turnComplete and waitingForInput. Interleave tool IDs, scheduling, replies
  and cancellation. Verify omitted versus empty context tools.
- [ ] Exercise goAway, non-resumable updates after usable handles, transparent
  indexes, compression, reconnect and replay without duplicate output. State
  who owns recovery. Check transcription toggle persistence and setup (#728).
- [ ] Test Lyria configuration, prompts, playback/reset and audio separately.
  For Genie check scoped token, connect-before-control, batches, JPEG/PCM,
  signaling, frame sizes, peer cleanup and detach versus complete/cancel.
