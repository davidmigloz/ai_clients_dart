import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ollama_dart/ollama_dart.dart';
import 'package:test/test.dart';

void main() {
  test('native roles match Go case folding without changing fallbacks', () {
    for (final (raw, role) in [
      ('System', MessageRole.system),
      ('USER', MessageRole.user),
      ('ASSISTANT', MessageRole.assistant),
      ('TOOl', MessageRole.tool),
      ('DeVeLoPeR', MessageRole.developer),
    ]) {
      final json = {'role': raw, 'content': 'text'};
      final message = ChatMessage.fromJson(json);
      final reply = ChatResponseMessage.fromJson(json);
      expect(message.role, role);
      expect(reply.role, role);
      expect(message.toJson()['role'], raw.toLowerCase());
      expect(reply.toJson(), message.toJson());
      expect(message.copyWith(), message);
      expect(message, ChatMessage.fromJson(message.toJson()));
      expect(reply, ChatResponseMessage.fromJson(reply.toJson()));
      expect(message.copyWith().hashCode, message.hashCode);
      expect(reply.copyWith().hashCode, reply.hashCode);
    }
    for (final raw in [null, 'new-role', ' assistant ']) {
      expect(ChatMessage.fromJson({'role': raw}).role, MessageRole.user);
      expect(ChatResponseMessage.fromJson({'role': raw}).role, isNull);
    }
  });

  test(
    'show, manifest inspection and model creation retain history roles',
    () async {
      const history = [
        {'role': 'System', 'content': 'setup'},
        {'role': 'Developer', 'content': 'policy'},
        {'role': 'Assistant', 'content': 'reply'},
      ];
      final paths = <String>[];
      final client = OllamaClient(
        httpClient: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          paths.add(req.url.path);
          expect(req.method, 'POST');
          if (req.url.path == '/api/show') {
            return http.Response(
              jsonEncode(
                body['all_manifests'] == true
                    ? {
                        'manifests': [
                          {'runner': 'mlx', 'messages': history},
                        ],
                      }
                    : {'messages': history},
              ),
              200,
            );
          }
          expect(body['messages'], [
            {'role': 'system', 'content': 'setup'},
            {'role': 'developer', 'content': 'policy'},
            {'role': 'assistant', 'content': 'reply'},
          ]);
          return http.Response('{"status":"success"}', 200);
        }),
      );
      addTearDown(client.close);
      const show = ShowRequest(model: 'base');
      final normal = await client.models.show(request: show);
      final all = await client.models.showManifests(request: show);
      final messages = normal.messages!;
      expect(messages.first.role, MessageRole.system);
      expect(messages.last.role, MessageRole.assistant);
      expect(all.manifests.single.details.messages, messages);
      final create = CreateRequest.fromJson(const {
        'model': 'copy',
        'from': 'base',
        'messages': history,
      });
      expect(create.messages, messages);
      expect((await client.models.create(request: create)).status, 'success');
      expect(paths, ['/api/show', '/api/show', '/api/create']);
    },
  );

  for (final stream in [false, true]) {
    test(
      'replay mixed-case assistant and tool result after stream=$stream',
      () async {
        const assistant = {
          'role': 'Assistant',
          'content': 'calling',
          'thinking': 'plan',
          'images': ['AQI='],
          'tool_calls': [
            {
              'id': 'c1',
              'function': {
                'name': 'f',
                'index': 0,
                'arguments': {
                  'nested': {'z': 1, 'a': false},
                },
              },
            },
          ],
        };
        const result = {
          'role': 'TOOl',
          'content': 'ok',
          'tool_call_id': 'c1',
          'tool_name': 'f',
        };
        var calls = 0;
        final client = OllamaClient(
          httpClient: MockClient((req) async {
            expect(req.url.path, '/api/chat');
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            if (++calls == 1) {
              expect(body['stream'], stream);
              expect(body['messages'], [
                {'role': 'developer', 'content': 'policy'},
                {'role': 'user', 'content': 'ask'},
              ]);
              return http.Response(
                jsonEncode({
                  'model': 'm',
                  'created_at': '2026-01-01T00:00:00Z',
                  'message': assistant,
                  'done': true,
                  'done_reason': 'stop',
                }),
                200,
              );
            }
            expect(body['messages'], [
              {'role': 'developer', 'content': 'policy'},
              {'role': 'user', 'content': 'ask'},
              {...assistant, 'role': 'assistant'},
              {...result, 'role': 'tool'},
            ]);
            expect(req.body, contains('"nested":{"z":1,"a":false}'));
            return http.Response(
              '{"done":true,"message":{"role":"assistant","content":"ok"}}',
              200,
            );
          }),
        );
        addTearDown(client.close);
        const request = ChatRequest(
          model: 'm',
          messages: [ChatMessage.developer('policy'), ChatMessage.user('ask')],
        );
        final reply = stream
            ? (await client.chat.createStream(request: request).single).message!
            : (await client.chat.create(request: request)).message!;
        expect(reply.role, MessageRole.assistant);
        final replay = ChatRequest.fromJson({
          'model': 'm',
          'messages': [
            ...request.messages.map((m) => m.toJson()),
            reply.toJson(),
            result,
          ],
        });
        expect(
          (await client.chat.create(request: replay)).message?.content,
          'ok',
        );
        expect(calls, 2);
      },
    );
  }
}
