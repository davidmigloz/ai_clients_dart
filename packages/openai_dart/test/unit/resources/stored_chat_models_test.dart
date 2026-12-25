import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

const Map<String, Object> _chat = {
  'id': 'chat-1',
  'object': 'chat.completion',
  'created': 1,
  'model': 'model',
  'choices': [
    {
      'index': 0,
      'message': {'role': 'assistant', 'content': 'hello'},
      'finish_reason': 'stop',
      'logprobs': null,
    },
  ],
  'request_id': 'sensitive',
  'temperature': 0.5,
  'seed': 17,
  'response_format': {'type': 'text'},
  'tool_choice': 'auto',
  'metadata': {'label': 'private'},
};
const Map<String, Object?> _empty = {
  'object': 'list',
  'data': <Object>[],
  'first_id': null,
  'last_id': null,
  'has_more': false,
};

OpenAIClient _client(Object Function(http.Request) handler) {
  final transport = MockClient((request) async {
    expect(request.headers['authorization'], 'Bearer test');
    return http.Response.bytes(utf8.encode(jsonEncode(handler(request))), 200);
  });
  final client = OpenAIClient(
    config: const OpenAIConfig(
      authProvider: ApiKeyProvider('test'),
      baseUrl: 'https://example.invalid/proxy/v1',
    ),
    httpClient: transport,
  );
  addTearDown(() {
    client.close();
    transport.close();
  });
  return client;
}

void main() {
  test('complete pages and known nested parts fail closed', () {
    expect(
      () => ModelList.fromJson(Map.of(_empty)..['object'] = 'wrong'),
      throwsFormatException,
    );
    const bad = ModelList(object: 'list', data: [], firstId: 'id');
    expect(bad.toJson, throwsStateError);
    for (final type in ['input_audio', 'image_url']) {
      expect(
        () => StoredChatMessage.fromJson({
          'id': 'm',
          'role': 'user',
          'content': null,
          'content_parts': [
            {'type': type, type: const <String, dynamic>{}},
          ],
        }),
        throwsFormatException,
      );
    }
  });
  test(
    'model pages preserve cursors, tie order, empty and historical lists',
    () async {
      const old = {'object': 'list', 'data': <Object>[]};
      const first = {
        'object': 'list',
        'first_id': 'm',
        'last_id': 'm',
        'has_more': true,
        'data': [
          {'id': 'm', 'object': 'model', 'owned_by': 'org', 'created': 1},
        ],
      };
      var calls = 0;
      final models = _client((request) {
        expect(request.method, 'GET');
        expect(request.url.path, '/proxy/v1/models');
        final query = request.url.queryParameters;
        switch (calls++) {
          case 0:
            expect(query, isEmpty);
            return old;
          case 1:
            expect(query, {'limit': '1', 'order': 'asc'});
            return first;
          default:
            expect(query, {'limit': '1', 'order': 'asc', 'after': 'm'});
            return _empty;
        }
      }).models;
      final Future<ModelList> Function({Future<void>? abortTrigger}) original =
          models.list;
      final legacy = await original();
      expect(legacy.hasMore, isNull);
      expect(legacy.toJson(), old);
      final page = await models.list(limit: 1, order: PageOrder.asc);
      expect(page.firstId, 'm');
      expect(page.lastId, 'm');
      expect(page.hasMore, isTrue);
      expect(page.toJson(), first);
      expect(page, ModelList.fromJson(page.toJson()));
      expect(page.hashCode, ModelList.fromJson(page.toJson()).hashCode);
      final empty = await models.list(
        limit: 1,
        order: PageOrder.asc,
        after: page.lastId,
      );
      expect(empty.toJson(), _empty);
      expect(empty, isNot(legacy));
      for (final n in [0, 10001]) {
        await expectLater(models.list(limit: n), throwsRangeError);
      }
      await expectLater(models.list(after: ''), throwsArgumentError);
      expect(calls, 3);
      expect(
        () => ModelList.fromJson(const {...old, 'has_more': false}),
        throwsFormatException,
      );
    },
  );

  test(
    'stored completion list, get, update and delete use distinct wire contracts',
    () async {
      const root = '/proxy/v1/chat/completions';
      const deleted = {
        'id': 'chat-1',
        'object': 'chat.completion.deleted',
        'deleted': true,
      };
      final page = <String, Object?>{
        ..._empty,
        'data': [_chat],
        'first_id': 'chat-1',
        'last_id': 'chat-1',
      };
      var calls = 0;
      final chat = _client((request) {
        calls++;
        switch ((request.method, request.url.path)) {
          case ('GET', root):
            expect(request.url.queryParameters, {
              'model': 'model',
              'metadata[label]': 'a & b',
              'limit': '3',
              'order': 'desc',
              'after': 'chat-0',
            });
            return page;
          case ('GET', '$root/chat-1'):
            return _chat;
          case ('POST', '$root/chat-1'):
            expect(jsonDecode(request.body), {
              'metadata': calls == 3 ? {'key': 'new'} : null,
            });
            return _chat;
          case ('DELETE', '$root/chat-1'):
            return deleted;
          default:
            fail('Unexpected request');
        }
      }).chat.completions;
      final result = await chat.list(
        model: 'model',
        metadata: {'label': 'a & b'},
        after: 'chat-0',
        order: PageOrder.desc,
        limit: 3,
      );
      expect(result.toJson(), page);
      final stored = await chat.retrieve('chat-1');
      expect(stored.text, 'hello');
      final choice = stored.choices.single;
      expect(choice.copyWith().toJson(), containsPair('logprobs', null));
      final cleared = choice.copyWith(logprobs: null);
      expect(cleared.toJson(), isNot(contains('logprobs')));
      expect(cleared, isNot(choice));
      final withLogs = cleared.copyWith(logprobs: const Logprobs(content: []));
      final decoded = ChatChoice.fromJson(withLogs.toJson());
      expect(decoded, withLogs);
      expect(decoded.hashCode, withLogs.hashCode);
      expect(stored.copyWith().toJson(), _chat);
      expect(stored.additionalProperties['seed'], 17);
      expect(stored.toString(), isNot(contains('sensitive')));
      expect(
        () =>
            (stored.additionalProperties['response_format']
                    as Map<String, dynamic>)
                .clear(),
        throwsUnsupportedError,
      );
      expect(
        stored,
        isNot(ChatCompletion.fromJson(Map.of(_chat)..['seed'] = 2)),
      );
      expect(stored.metadata, {'label': 'private'});
      expect(stored.toString(), isNot(contains('private')));
      expect(stored, result.data.single);
      expect(stored.hashCode, result.data.single.hashCode);
      expect(stored.copyWith().metadata, stored.metadata);
      expect(stored.copyWith(metadata: null).metadata, isNull);
      expect(stored.copyWith(metadata: null), isNot(stored));
      expect(
        (await chat.update('chat-1', metadata: {'key': 'new'})).id,
        'chat-1',
      );
      expect((await chat.update('chat-1', metadata: null)).id, 'chat-1');
      final ack = await chat.delete('chat-1');
      expect(ack.toJson(), deleted);
      expect(ack, ChatCompletionDeleted.fromJson(ack.toJson()));
      expect(
        ack.hashCode,
        ChatCompletionDeleted.fromJson(ack.toJson()).hashCode,
      );
      expect(calls, 5);
    },
  );

  test(
    'message list separates stored parts and preserves unknown data',
    () async {
      const msg = {
        'id': 'msg',
        'role': 'user',
        'content': null,
        'name': 'private',
        'content_parts': [
          {'type': 'text', 'text': 'hello'},
          {
            'type': 'input_audio',
            'input_audio': {'data': '/w==', 'format': 'wav'},
          },
          {'type': 'future', 'extra': true},
        ],
      };
      final page = <String, Object?>{
        ..._empty,
        'first_id': 'msg',
        'last_id': 'msg',
        'data': [msg],
      };
      final chat = _client((request) {
        expect(request.method, 'GET');
        expect(request.url.pathSegments.last, 'messages');
        expect(request.url.pathSegments[4], 'a/b');
        expect(request.url.queryParameters, {
          'limit': '2',
          'after': 'm',
          'order': 'asc',
        });
        return page;
      }).chat.completions;
      final messages = await chat.listMessages(
        'a/b',
        limit: 2,
        after: 'm',
        order: PageOrder.asc,
      );
      final message = messages.data.single;
      expect(message.contentParts!.last['extra'], true);
      expect(message.toString(), isNot(contains('private')));
      expect(messages.toJson(), page);
      final copy = StoredChatPage.fromJson(
        messages.toJson(),
        StoredChatMessage.fromJson,
      );
      expect(copy, messages);
      expect(copy.hashCode, messages.hashCode);
      expect(() => message.contentParts!.first.clear(), throwsUnsupportedError);
      await expectLater(chat.retrieve('..'), throwsArgumentError);
    },
  );

  test('reject malformed acknowledgements, messages and pages', () async {
    final chat = _client((_) => {'object': 'wrong'}).chat.completions;
    await expectLater(chat.list(), throwsFormatException);
    await expectLater(chat.retrieve('id'), throwsFormatException);
    await expectLater(chat.delete('id'), throwsFormatException);
    expect(
      () => StoredChatMessage.fromJson(const {
        'id': 'm',
        'role': 'user',
        'content': null,
      }),
      throwsFormatException,
    );
  });
}
