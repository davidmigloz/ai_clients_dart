# Live API Schema Reference

- Maintained interpretation: `packages/googleai_dart/specs/live-api-schema.source.json`
- Canonical checked-in schema: `packages/googleai_dart/specs/live-api-schema.json`
- Candidate fetch output: `/tmp/websocket-googleai-dart/latest-live.json`

Message families:
- Client messages live in `lib/src/models/live/messages/client/client_message.dart`
- Server messages live in `lib/src/models/live/messages/server/server_message.dart`
- Config types live in `lib/src/models/live/config/`
- Live enums live in `lib/src/models/live/enums/`

## Reconstruct the contract before editing

Start with the [previous Live record](../../../../specs/api-alignment-2026-11-28/live.md).
Independently archive Developer and Cloud Bidi references, release notes,
token and session guides, Python and TypeScript event declarations, converters
and connection code. Pin URLs, bytes, tags and SHAs. Compare in both directions
against maintained source, canonical JSON, public dispatch and offline captured
frames. Record upstream-only, legacy-only, unsupported and gated rows.

Key by direction, wrapper, nested path, backend and version. Include types,
items, requiredness, oneof versus coexisting metadata, enum aliases, nested
constraints, endpoints and handshake. Compare raw structures even on an
empty toolkit diff. Check actual dispatch and nested fields separately from
type selection. Track Lyria BidiGenerateMusic and Genie WS/WebRTC independently
of BidiGenerateContent. Avoid fabricated REST rows.

The comparator can miss type, endpoint and wrapper changes. Skipped message
wrappers may resolve to no checked fields. Review the 24 historical manual
property groups and revisit customizedAvatar, voiceConsentSignature and
voiceActivityDetectionSignal when public contracts or access change.
See [#725](https://github.com/davidmigloz/ai_clients_dart/issues/725).
