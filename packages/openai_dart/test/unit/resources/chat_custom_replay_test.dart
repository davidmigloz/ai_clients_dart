import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

void main() {
  test('Chat accepts a custom call and resubmits its raw input', () async {
    const call = {
      'type': 'custom',
      'id': 'c',
      'custom': {'name': 'f', 'input': 'raw\ntext'},
    };
    var count = 0;
    final transport = MockClient((request) async {
      expect(request.url.path, '/v1/chat/completions');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      count++;
      if (count == 1) {
        expect(body['tools'], [
          {
            'type': 'custom',
            'custom': {'name': 'f'},
          },
        ]);
      } else {
        final messages = body['messages'] as List;
        expect((messages.first as Map)['tool_calls'], [call]);
        expect(messages.last, {
          'role': 'tool',
          'tool_call_id': 'c',
          'content': 'ok',
        });
      }
      return http.Response(
        jsonEncode({
          'id': 'r',
          'created': 1,
          'model': 'm',
          'object': 'chat.completion',
          'choices': [
            {
              'index': 0,
              'message': {
                'role': 'assistant',
                if (count == 1) 'tool_calls': [call] else 'content': 'ok',
              },
              'finish_reason': count == 1 ? 'tool_calls' : 'stop',
            },
          ],
        }),
        200,
      );
    });
    final client = OpenAIClient(
      config: const OpenAIConfig(
        authProvider: ApiKeyProvider('sk-fixture'),
        baseUrl: 'https://example.invalid/v1',
      ),
      httpClient: transport,
    );
    addTearDown(() {
      client.close();
      transport.close();
    });
    final first = await client.chat.completions.create(
      ChatCompletionCreateRequest(
        model: 'm',
        messages: [ChatMessage.user('test')],
        tools: const [
          Tool.custom(definition: ChatCustomToolDefinition(name: 'f')),
        ],
      ),
    );
    expect(first.allToolCalls.single.custom?.input, 'raw\ntext');
    final second = await client.chat.completions.create(
      ChatCompletionCreateRequest(
        model: 'm',
        messages: [
          first.choices.first.message,
          ChatMessage.tool(toolCallId: 'c', content: 'ok'),
        ],
      ),
    );
    expect(second.text, 'ok');
    expect(count, 2);
  });

  test(
    'incompatible custom tags and output-only file purposes fail before sending',
    () async {
      const tool = Tool(
        type: 'custom',
        function: FunctionDefinition(name: 'bad'),
      );
      const call = ToolCall(
        id: 'c',
        type: 'custom',
        function: FunctionCall(name: 'bad', arguments: '{}'),
      );
      expect(tool.toJson, throwsFormatException);
      expect(call.toJson, throwsFormatException);
      var sent = false;
      final transport = MockClient((request) async {
        sent = true;
        return http.Response('{}', 400);
      });
      final client = OpenAIClient(
        config: const OpenAIConfig(
          authProvider: ApiKeyProvider('sk-fixture'),
          baseUrl: 'https://example.invalid/v1',
        ),
        httpClient: transport,
      );
      addTearDown(() {
        client.close();
        transport.close();
      });
      await expectLater(
        client.files.upload(
          bytes: [1],
          filename: 'test',
          purpose: FilePurpose.batchOutput,
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.uploads.create(
          const CreateUploadRequest(
            filename: 'x',
            bytes: 1,
            purpose: FilePurpose.assistantsOutput,
            mimeType: 'text/plain',
          ),
        ),
        throwsArgumentError,
      );
      expect(sent, isFalse);
    },
  );
}
