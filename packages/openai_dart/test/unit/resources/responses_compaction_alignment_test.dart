import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test(
    'compaction transmits typed settings and retains response metadata',
    () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          expect(req.url.path, '/v1/responses/compact');
          expect(jsonDecode(req.body), {
            'model': 'gpt-6.3-astra',
            'input': 'Fixture',
            'safety_identifier': 'compaction-fixture',
            'reasoning': {'effort': 'low'},
            'tools': [
              {'type': 'web_search'},
            ],
          });
          return http.Response(
            jsonEncode({
              'id': 'cmp-fixture',
              'object': 'response.compaction',
              'created_at': 1,
              'output': <Object?>[],
              'usage': {
                'input_tokens': 2,
                'input_tokens_details': {'cached_tokens': 0},
                'output_tokens': 1,
                'output_tokens_details': {'reasoning_tokens': 0},
                'total_tokens': 3,
              },
              'safety_identifier': 'compaction-fixture',
              'service_tier': 'future-tier',
            }),
            200,
          );
        }),
      );
      addTearDown(client.close);
      const request = CompactResponseRequest(
        model: 'gpt-6.3-astra',
        input: ResponseInput.text('Fixture'),
        safetyIdentifier: 'compaction-fixture',
        reasoning: ReasoningConfig(effort: ReasoningEffort.low),
        tools: [WebSearchTool()],
      );
      expect(CompactResponseRequest.fromJson(request.toJson()), request);
      expect(
        CompactResponseRequest.fromJson(request.toJson()).hashCode,
        request.hashCode,
      );
      final compact = await client.responses.compact(request);
      expect(compact.safetyIdentifier, 'compaction-fixture');
      expect(compact.serviceTier, 'future-tier');
      expect(compact.toString(), isNot(contains('compaction-fixture')));
      final legacy = ResponseCompaction.fromJson(
        {...compact.toJson(), 'safety_identifier': null}
          ..remove('service_tier'),
      );
      expect(legacy.safetyIdentifier, isNull);
      expect(legacy.serviceTier, isNull);
      expect(legacy.toJson(), containsPair('safety_identifier', null));
    },
  );

  test(
    'preview search content types stay read-only on public requests',
    () async {
      final client = OpenAIClient.withApiKey(
        'fixture',
        httpClient: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['tools'], [
            {'type': 'web_search_preview'},
          ]);
          expect(body['access_programs'], <String, Object?>{});
          return http.Response(
            jsonEncode({'object': 'response.input_tokens', 'input_tokens': 2}),
            200,
          );
        }),
      );
      addTearDown(client.close);
      final preview = WebSearchTool.fromJson(const {
        'type': 'web_search_preview',
        'search_content_types': ['text'],
      });
      expect(preview.toJson(), containsPair('search_content_types', ['text']));
      final request = CreateResponseRequest(
        model: 'gpt-6.3-astra',
        input: const ResponseInput.text('Fixture'),
        tools: [preview],
      );
      expect(request.toJson()['tools'], [
        {'type': 'web_search_preview'},
      ]);
      expect(ResponsesCreateEvent(request: request).toJson()['tools'], [
        {'type': 'web_search_preview'},
      ]);
      expect(
        (await client.responses.inputTokens.count(
          input: request.input,
          tools: [preview],
          accessPrograms: const AccessProgramsParam(),
        )).inputTokens,
        2,
      );
    },
  );

  test('response metadata preserves null and supports typed edits', () {
    final response = Response.fromJson(const {
      'id': 'resp-fixture',
      'object': 'response',
      'created_at': 1,
      'status': 'completed',
      'output': <Object?>[],
      'safety_identifier': null,
    });
    expect(response.safetyIdentifier, isNull);
    expect(response.toJson(), containsPair('safety_identifier', null));
    final updated = response.copyWith(safetyIdentifier: 'safety-fixture');
    expect(updated.safetyIdentifier, 'safety-fixture');
    expect(
      updated.toJson(),
      containsPair('safety_identifier', 'safety-fixture'),
    );
    expect(updated.toString(), isNot(contains('safety-fixture')));
  });

  test(
    'search output decodes text results, image dimensions and explicit null',
    () {
      final text =
          WebSearchResult.fromJson(const {
                'type': 'text_result',
                'url': 'https://fixture.invalid/result',
                'snippet': 'Fixture excerpt',
              })
              as WebSearchTextResult;
      expect(text.url, 'https://fixture.invalid/result');
      expect(text.snippet, 'Fixture excerpt');
      final image =
          WebSearchResult.fromJson(const {
                'type': 'image_result',
                'image_url': 'https://fixture.invalid/image',
                'thumbnail_url': null,
                'source_website_url': 'https://fixture.invalid',
                'caption': null,
                'image_width': 600,
                'thumbnail_height': 80,
              })
              as WebSearchImageResult;
      expect(image.imageWidth, 600);
      expect(image.thumbnailHeight, 80);
      expect(
        image.copyWith(imageWidth: null).toJson(),
        isNot(contains('image_width')),
      );

      const row = {
        'id': 'ws-fixture',
        'type': 'web_search_call',
        'status': 'completed',
        'results': null,
      };
      final envelope =
          ResponsesServerEvent.fromJson(const {
                'type': 'response.output_item.done',
                'sequence_number': 1,
                'output_index': 0,
                'item': row,
              })
              as ResponsesStreamEvent;
      final output =
          (envelope.event as OutputItemDoneEvent).item
              as WebSearchCallOutputItem;
      expect(output.results, isNull);
      expect(output.toJson(), row);
      expect(output.toWebSearchCallItem().toJson(), row);
      expect(ConversationItem.fromJson(row).toJson(), row);
      expect(
        const WebSearchImageResult(
          imageUrl: 'fixture',
          sourceWebsiteUrl: 'fixture',
        ).toJson(),
        containsPair('caption', null),
      );
      expect(
        WebSearchImageSettings.fromJson(const {
          'caption': null,
          'max_results': null,
        }).toJson(),
        {'caption': null, 'max_results': null},
      );
    },
  );

  test('request storage routing preserves key presence without logging it', () {
    final request = CreateResponseRequest.fromJson(const {
      'model': 'gpt-6.3-astra',
      'input': 'Fixture',
      'storage_routing': {'routing_key': null},
    });
    expect(request.storageRouting?.sendNullRoutingKey, isTrue);
    expect(request.toJson()['storage_routing'], {'routing_key': null});
    expect(
      request.copyWith(storageRouting: null).toJson(),
      isNot(contains('storage_routing')),
    );
    final routed = request.copyWith(
      storageRouting: const ResponsesStorageRouting(
        routingKey: 'fixture-routing-key',
      ),
    );
    expect(routed.toJson()['storage_routing'], {
      'routing_key': 'fixture-routing-key',
    });
    expect(routed.toString(), isNot(contains('fixture-routing-key')));
    expect(
      routed.storageRouting.toString(),
      isNot(contains('fixture-routing-key')),
    );
  });

  test('Conversations create sends the optional safety identifier', () async {
    final client = OpenAIClient.withApiKey(
      'fixture',
      httpClient: MockClient((req) async {
        expect(req.url.path, '/v1/conversations');
        expect(jsonDecode(req.body), {
          'safety_identifier': 'conversation-fixture',
        });
        return http.Response(
          jsonEncode({
            'object': 'conversation',
            'id': 'conv-fixture',
            'created_at': 1,
            'metadata': <String, String>{},
          }),
          200,
        );
      }),
    );
    addTearDown(client.close);
    const request = ConversationCreateRequest(
      safetyIdentifier: 'conversation-fixture',
    );
    expect((await client.conversations.create(request)).id, 'conv-fixture');
    expect(request.toString(), isNot(contains('conversation-fixture')));
  });
}
