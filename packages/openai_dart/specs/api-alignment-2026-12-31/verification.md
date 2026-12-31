# OpenAI enum and skip verification, December 31, 2026 UTC

[Issue #916](https://github.com/davidmigloz/ai_clients_dart/issues/916) starts from
d94d5cbef733fe537b7acc8dfb93984b31b09e59. The [December 30 source pins](../api-alignment-2026-12-30/911/README.md)
and canonical file are unchanged. This check uses OpenAPI 832ebbf92bf305bd6f508eb6d6a0ef6cb7165233,
Python 81c165b9793f72bc6d5f1d55ba318b2adde8a27f and Node bad04b40315e0c387335a8749224e4f3243eeaa7.
It does not refresh the published contract or re-enable retired services.

## Named strings

The [public projection tests](../../test/unit/models/enum_carriers_test.dart)
exercise all 221 choices across the 53 formerly unmatched names. Look up
each schema by its literal name. Each case reads the canonical choices and
compares them with a decoded field, emitted value or mock query parameter.
The [manifest](../../.agents/skills/openapi-openai/config/manifest.json)
records 50 fixture associations under `contract_suites.enums`. These include
shared codecs, raw fields, record types and query parameters. They do not
establish endpoint reachability or reject future strings in open carriers.

- ImageModeration maps to ImageModerationLevel and BetaModerationMode to
  ModerationMode. BetaMessageStatus has an explicit ItemStatus binding
  because several shell aliases share the same declaration. The previous
  Threads MessageStatus example had matching values but the wrong owner.
- Apply patch status pairs, deadline reasons, errors and PCM types share
  projections. ChatCompletionRole is contextual. No operation directly
  references the named choice. Attachment and task records are reached
  through ThreadItem. Project key status filters, usage source and health
  rule filters are exercised through the public admin client.
- AssistantSupportedModels and FileSearchRanker cover historical serialization
  only. The retired ranker spelling differs from the Responses spelling.
  These tests make no inference about hosted availability.

## Manual exceptions

All 39 manifest skips remain visible. Six have the earlier directional
checks. The [contract tests](../../test/unit/models/response_contracts_test.dart)
exercise 26 more by name. The manifest lists the exact case associations.
The seven historical records stay separate. ChatModel, OAuthErrorCode and
CreateVideoBody are absent. CreateVideoCharacterBody and the three video
multipart schemas for creation, editing and extension describe unsupported
authoring on the retired service. Their signatures are pinned to catch
drift. They have no positive runtime coverage. Keep the existing JSON
codecs for compatible servers and historical records.

- Dispatch checks cover Item (30 arms, 29 tags), ItemResource (36, 35),
  OutputItem (35, 35), ItemField (27, 27), ConversationItem (27, 27) and
  ChatCompletionRequestMessage (6, 6). Message variants can share a tag.
  ItemField is used by CompactResource.output on POST /responses/compact.
  The ResponseCompaction fixture asserts decoded content and tool roles. Literal labels and representative public fixtures
  do not prove every branch, discriminator constraint or nested value.
- Chat and Responses requests compose fields from other schemas. Named tool
  choices share a serializer. Token counts and multipart audio are transport
  operations. The two fixtures inspect mock HTTP bodies. See also
  [multipart arrays](../../test/unit/resources/audio_multipart_fields_test.dart)
  and [audio boundaries](../../test/unit/models/file_audio_boundaries_test.dart).
  AuditLogEventType checks all 149 choices through the query filter and
  rejects an unknown request value. RunObject exercises sparse historical
  output. VideoReferenceInputParam is nested under video.id.

## Corrections and migration

[Issue #917](https://github.com/davidmigloz/ai_clients_dart/issues/917)
covers stored AdditionalTools, function schema keys, hybrid weights and
reasoning settings. Incompatible legacy values stay in the response wire
snapshot. Unknown strings and explicit nulls survive request projection.
Incompatible hybrid settings in returned tools remain available for
inspection and cannot be sent by typed replay. Compare Python responses/response_item.py,
responses/file_search_tool_param.py and shared_params/reasoning.py with
Node responses/responses.ts and shared.ts at the pins above. Stored items
allow all MessageRole values, while AdditionalToolsItemParam accepts only
developer input. Use toInputJson for typed replay. The mock input-items
page and per-role fixtures check that boundary. Conversation history retains
required nullable function keys. Both numeric hybrid search weights survive
decoding, equality and request serialization. Legacy generate_summary remains
independent of summary. See the [migration guide](../../MIGRATION.md).

## Residual diagnostics

The full command still exits 1 with 1,674 errors, 395 warnings, 542 hints
and 138 sibling warnings. Relative to the [previous ledger](../api-alignment-2026-12-30/911/README.md),
the generate_summary hint reflects a typed string choice. Two hybrid
weight hints suggest double. Dart num preserves integer and fractional
values, both valid under JSON Schema number. The schema map
hint moved to the correct flat JsonSchemaFormat codec. The one extra warning
comes from shared text and JSON-object alternatives. The verifier infers
that Chat ResponseFormat should also contain the flat Responses JSON schema.
Chat nests its schema under json_schema. TextFormat owns the flat variant.
The two contracts should remain separate. Changed scope selects no schemas.

The inventory has 1,660 bound, 653 nested-only and the same 369 separately
audited unmapped names. The schema and reference audits report 857 and 103
warnings respectively. All nine managed inputs were checked in both scopes.
Run the [previous full verification commands](../api-alignment-2026-12-30/911/README.md#remaining-diagnostics)
and both Dart fixtures after any codec or manifest edit. Fixture presence
is a static check. Only the unit suite exercises the linked code.
