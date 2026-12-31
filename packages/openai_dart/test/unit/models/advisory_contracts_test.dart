import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_realtime.dart'
    show RealtimeTranscriptionSessionCreateResponse;
import 'package:test/test.dart';

void main() {
  test('vector store request identity includes chunk overlap', () {
    for (final build in <Object Function(ChunkingStrategy)>[
      (strategy) => CreateVectorStoreRequest(
        fileIds: const ['file'],
        chunkingStrategy: strategy,
      ),
      (strategy) => CreateVectorStoreFileRequest(
        fileId: 'file',
        chunkingStrategy: strategy,
      ),
    ]) {
      Object request(int overlap) => build(
        StaticChunkingStrategy(
          maxChunkSizeTokens: 800,
          chunkOverlapTokens: overlap,
        ),
      );
      expect(request(50), isNot(request(100)));
      expect({request(50), request(50), request(100)}, hasLength(2));
    }
  });

  test(
    'fixed removal tags and retained conversation references have value semantics',
    () {
      const wire = {
        'id': 'i',
        'type': 'reasoning',
        'action': 'removed',
        'reason': 'future',
      };
      final removal = ReasoningInputTransformation.fromJson(wire);
      expect(removal.toJson(), wire);
      expect(removal, ReasoningInputTransformation.fromJson(wire));
      expect(
        removal.hashCode,
        ReasoningInputTransformation.fromJson(wire).hashCode,
      );
      const ref = {'id': 'c', 'source': 'provider'};
      final value = ResponseConversation.fromJson(ref);
      expect(value.toJson(), ref);
      expect(value, value.copyWith());
      expect(value.hashCode, value.copyWith().hashCode);
      expect(value.copyWith(id: 'x'), isNot(value));
    },
  );

  test('transcription session expiry may be missing', () {
    const base = <String, dynamic>{
      'id': 's',
      'object': 'realtime.transcription_session',
      'type': 'transcription',
    };
    final session = RealtimeTranscriptionSessionCreateResponse.fromJson(base);
    expect(session.toJson(), base);
    expect(session.expiresAt, isNull);
    expect(session.copyWith(expiresAt: 12).copyWith(expiresAt: null), session);
    expect(session.copyWith(), session);
    expect(session.copyWith().hashCode, session.hashCode);
    expect(session.copyWith(expiresAt: 12).toJson(), {
      ...base,
      'expires_at': 12,
    });
    expect(
      RealtimeTranscriptionSessionCreateResponse.fromJson(const {
        ...base,
        'expires_at': null,
      }).toJson(),
      base,
    );
    expect(
      () => RealtimeTranscriptionSessionCreateResponse.fromJson(const {
        ...base,
        'expires_at': 'tomorrow',
      }),
      throwsFormatException,
    );
  });
  test('opaque values and signed URLs stay out of diagnostics', () {
    const secret = 'SECRET';
    const url = 'https://a/?api_key=SECRET';
    final objects = <Object>[
      const EncryptedContent(secret),
      const EncryptedOutputContent(secret),
      const GeneratedImage(url: url),
      const InputImageContent.url(url),
      const ReasoningTextContent(secret),
      const ConversationReasoningTextContent(text: secret),
      const ResponseInput.text(secret),
      const CompactResponseRequest(
        model: 'm',
        input: ResponseInput.text(secret),
        instructions: secret,
        promptCacheKey: secret,
      ),
      const JsonSchemaFormat(
        name: 'x',
        schema: {'secret': secret},
        description: secret,
      ),
    ];
    for (final value in objects) {
      expect(
        value.toString(),
        isNot(contains(secret)),
        reason: value.runtimeType.toString(),
      );
    }
    expect(const GeneratedImage(url: url).toJson()['url'], url);
    expect(const EncryptedContent(secret).toJson().values, contains(secret));
  });
  test(
    'invalid requests remain comparable while serialization rejects them',
    () {
      for (final build in <Object Function()>[
        () => SpeechRequest(
          model: 'm',
          input: 'x' * 4097,
          voice: SpeechVoice.alloy,
        ),
        () => CreateVectorStoreRequest(fileIds: List.filled(501, 'x')),
        () => CreateVectorStoreFileRequest(fileId: String.fromCharCodes([])),
        () => ModifyVectorStoreRequest(
          name: String.fromCharCode(120),
          clearName: true,
        ),
      ]) {
        final first = build();
        final second = build();
        expect(first, second);
        expect({first}.contains(second), isTrue);
        expect(
          () => (first as dynamic).toJson(),
          throwsA(anyOf(isA<FormatException>(), isA<ArgumentError>())),
        );
      }
    },
  );
  test('response-only file purposes are not upload instructions', () {
    for (final purpose in [
      FilePurpose.batchOutput,
      FilePurpose.assistantsOutput,
      FilePurpose.fineTuneResults,
      FilePurpose.unknown,
    ]) {
      final request = CreateUploadRequest(
        filename: 'x',
        bytes: 1,
        purpose: purpose,
        mimeType: 'text/plain',
      );
      expect(request.toJson, throwsArgumentError);
    }
  });
  test(
    'typed tool search and shell replay do not invent status or execution',
    () {
      for (final item in <Map<String, dynamic>>[
        {'type': 'tool_search_call', 'arguments': <String, dynamic>{}},
        {'type': 'tool_search_output', 'tools': <Object>[]},
        {
          'type': 'shell_call',
          'call_id': 'c',
          'action': {
            'commands': ['x'],
          },
        },
        {'type': 'shell_call_output', 'call_id': 'c', 'output': <Object>[]},
      ]) {
        final history = {...item, 'status': 'future'};
        expect(Item.fromJson(history).toInputJson(), isNot(contains('status')));
        expect(
          Item.fromJson({
            ...item,
            'status': 'completed',
          }).toInputJson()['status'],
          'completed',
        );
        if ((item['type'] as String).startsWith('tool_search')) {
          final parsed = Item.fromJson({...item, 'execution': 'future'});
          expect(parsed.toInputJson, throwsFormatException);
        }
      }
    },
  );
}
