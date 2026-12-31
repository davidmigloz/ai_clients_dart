import 'package:open_responses/open_responses.dart';
import 'package:test/test.dart';

void main() {
  test(
    'provider diagnostics exclude signed URLs, encrypted content and schema payloads',
    () {
      const secret = 'SECRET';
      const url = 'https://a/?api_key=SECRET';
      for (final value in <Object>[
        const InputImageContent.url(url),
        const InputVideoContent(videoUrl: url),
        const InputFileContent(fileUrl: url, fileData: secret),
        const UrlCitation(startIndex: 0, endIndex: 1, url: url, title: 'link'),
        const ReasoningInputItem(
          summary: [ReasoningSummaryContent(text: secret)],
          encryptedContent: secret,
        ),
        const ReasoningItem(
          id: 'i',
          content: [
            {'type': 'input_image', 'image_url': url},
          ],
          summary: [ReasoningSummaryContent(text: secret)],
          encryptedContent: secret,
        ),
        const FunctionTool(
          name: 'f',
          description: secret,
          parameters: {'key': secret},
        ),
        const JsonSchemaFormat(
          name: 'x',
          description: secret,
          schema: {'key': secret},
        ),
      ]) {
        expect(
          value.toString(),
          isNot(contains(secret)),
          reason: value.runtimeType.toString(),
        );
      }
    },
  );

  test('stream text logprobs omit empty lists and preserve nested values', () {
    const alternatives = [
      {
        'token': 'a',
        'logprob': -2.0,
        'bytes': [97],
      },
    ];
    const tokens = [
      {
        'token': 'b',
        'logprob': -1.0,
        'bytes': [98],
        'top_logprobs': alternatives,
      },
    ];
    for (final suffix in ['delta', 'done']) {
      final base = <String, dynamic>{
        'type': 'response.output_text.$suffix',
        'sequence_number': 1,
        'item_id': 'i',
        'output_index': 2,
        'content_index': 3,
        (suffix == 'delta' ? 'delta' : 'text'): 'b',
      };
      for (final values in [null, const <Map<String, Object>>[], tokens]) {
        final parsed = StreamingEvent.fromJson({...base, 'logprobs': ?values});
        expect(parsed.toJson(), {
          ...base,
          if (values == tokens) 'logprobs': tokens,
        });
      }
    }
  });

  test('open message statuses survive edits, equality and request replay', () {
    for (final role in ['user', 'developer', 'system', 'assistant']) {
      Map<String, dynamic> raw(String status) => {
        'type': 'message',
        'role': role,
        'status': status,
        'content': 'hi',
      };
      final item = Item.fromJson(raw('paused')) as MessageItem;
      expect(item.status, ItemStatus.unknown);
      expect(item.toJson()['status'], 'paused');
      expect(item, isNot(Item.fromJson(raw('other'))));
      expect(item, Item.fromJson(raw('paused')));
      expect(item.hashCode, Item.fromJson(raw('paused')).hashCode);
      expect(Item.fromJson(item.toJson()).toJson(), item.toJson());
      final edited = switch (item) {
        UserMessageItem() => item.copyWith(id: 'i'),
        DeveloperMessageItem() => item.copyWith(id: 'i'),
        SystemMessageItem() => item.copyWith(id: 'i'),
        AssistantMessageItem() => item.copyWith(id: 'i'),
      };
      expect(edited.toJson()['status'], 'paused');
      final request = CreateResponseRequest(
        model: 'm',
        input: ResponseInput.items([edited]),
      );
      expect(request.toJson()['input'], [edited.toJson()]);
      if (item is UserMessageItem) {
        expect(item.copyWith(status: null).toJson(), isNot(contains('status')));
        expect(
          item.copyWith(status: ItemStatus.completed).toJson()['status'],
          'completed',
        );
      }
    }
  });
  test('open response status round-trips through stream events', () {
    final json = {'id': 'r', 'status': 'paused'};
    final response = ResponseResource.fromJson(json);
    expect(response.status, ResponseStatus.unknown);
    expect(response.copyWith(model: 'm').toJson()['status'], 'paused');
    expect(
      response.copyWith(status: ResponseStatus.completed).toJson()['status'],
      'completed',
    );
    expect(
      response,
      isNot(ResponseResource.fromJson({...json, 'status': 'future'})),
    );
    expect(response, ResponseResource.fromJson(response.toJson()));
    expect(response.hashCode, response.copyWith().hashCode);
    final event = StreamingEvent.fromJson({
      'type': 'response.created',
      'sequence_number': 1,
      'response': json,
    });
    expect((event.toJson()['response'] as Map)['status'], 'paused');
  });
  test('only unambiguous sparse item references default the discriminator', () {
    for (final json in [
      {'id': 'i'},
      {'type': null, 'id': 'i'},
    ]) {
      expect(Item.fromJson(json).toJson(), {
        'type': 'item_reference',
        'id': 'i',
      });
    }
    for (final json in [
      {'id': 'i', 'content': 'x'},
      {'type': null},
      {'id': 12},
    ]) {
      expect(() => Item.fromJson(json), throwsFormatException);
    }
  });
  test('closed optional phase and function statuses omit the fallback', () {
    for (final json in <Map<String, dynamic>>[
      {
        'type': 'message',
        'role': 'assistant',
        'phase': 'future',
        'content': 'ok',
      },
      {
        'type': 'function_call',
        'call_id': 'c',
        'name': 'f',
        'arguments': '{}',
        'status': 'future',
      },
      {
        'type': 'function_call_output',
        'call_id': 'c',
        'output': 'ok',
        'status': 'future',
      },
    ]) {
      expect(
        Item.fromJson(json).toJson(),
        isNot(contains(json.containsKey('phase') ? 'phase' : 'status')),
      );
    }
  });
  test('allowed tools enforce bounds only on requests', () {
    for (final n in [0, 1, 128, 129]) {
      final choice = ToolChoice.allowedTools(
        tools: List.generate(
          n,
          (i) =>
              SpecificToolChoice.fromJson({'type': 'function', 'name': 'f$i'}),
        ),
      );
      final request = CreateResponseRequest(
        model: 'm',
        input: ResponseInput.text('x'),
        toolChoice: choice,
      );
      expect(choice.toJson, returnsNormally);
      if (n == 0 || n > 128) {
        expect(request.toJson, throwsFormatException);
      } else {
        expect(request.toJson()['tool_choice'], choice.toJson());
      }
    }
  });
  test('reject closed configuration fallbacks before submission', () {
    final r = CreateResponseRequest(model: 'm', input: ResponseInput.text('x'));
    for (final request in [
      r.copyWith(include: [Include.unknown]),
      r.copyWith(truncation: Truncation.unknown),
      r.copyWith(
        reasoning: const ReasoningConfig(effort: ReasoningEffort.unknown),
      ),
      r.copyWith(
        reasoning: const ReasoningConfig(summary: ReasoningSummary.unknown),
      ),
      r.copyWith(text: const TextConfig(verbosity: Verbosity.unknown)),
    ]) {
      expect(request.toJson, throwsFormatException);
    }
  });
  test('unknown image detail is never submitted as a sentinel', () {
    final img = InputContent.fromJson({
      'type': 'input_image',
      'image_url': 'x',
      'detail': 'future',
    });
    expect(img.toJson(), isNot(contains('detail')));
  });
  test('nested schemas compare by JSON content', () {
    Map<String, dynamic> schema() => {
      'type': 'object',
      'properties': {
        'x': {
          'enum': [1, 2],
        },
      },
    };
    for (final build in <Object Function()>[
      () => FunctionTool(name: 'f', parameters: schema()),
      () => JsonSchemaFormat(name: 'f', schema: schema()),
    ]) {
      expect(build(), build());
      expect(build().hashCode, build().hashCode);
    }
  });
}
