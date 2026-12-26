import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:openai_dart/openai_dart_realtime.dart' as rt;
import 'package:test/test.dart';

class _Auth implements AuthProvider {
  _Auth({this.fail = false});
  final bool fail;
  @override
  Map<String, String> getHeaders() {
    if (fail) throw StateError('MARKER');
    return {
      'Authorization': 'Bearer ek_MARKER',
      'CONTENT-TYPE': 'text/plain; charset=iso-8859-1',
      'AccEPT': 'text/html',
    };
  }
}

void main() {
  late OpenAIClient client;
  late List<http.Request> sent;
  late List<String> logs;
  late http.Response response;
  const offer = rt.RealtimeCallCreateRequest(
    sdp: 'a=ice-pwd:MARKER\r\n',
    session: rt.RealtimeSessionCreateRequest(instructions: '你好MARKER'),
  );
  const translation = rt.RealtimeTranslationClientSecretCreateRequest(
    session: rt.RealtimeTranslationSessionCreateRequest(
      model: 'gpt-realtime-translate',
    ),
  );
  setUp(() {
    sent = [];
    logs = [];
    final previous = hierarchicalLoggingEnabled;
    hierarchicalLoggingEnabled = true;
    addTearDown(() => hierarchicalLoggingEnabled = previous);
    final old = Logger.root.level;
    Logger.root.level = Level.ALL;
    addTearDown(() => Logger.root.level = old);
    final subscription = Logger.root.onRecord.listen(
      (e) => logs.add('${e.message} ${e.error}'),
    );
    addTearDown(subscription.cancel);
    client = OpenAIClient(
      config: OpenAIConfig(
        authProvider: _Auth(),
        logLevel: Level.FINEST,
        baseUrl: 'https://example.invalid/proxy/v1',
        defaultHeaders: const {
          'accept': 'text/plain',
          'content-type': 'text/plain',
        },
      ),
      httpClient: MockClient((request) async {
        sent.add(request);
        return response;
      }),
    );
    response = http.Response(
      'answer-MARKER',
      201,
      headers: {'LOCATION': '/v1/realtime/calls/rtc%2F123?key=MARKER'},
    );
    addTearDown(client.close);
  });
  tearDown(() {
    expect(logs.join(), isNot(contains('MARKER')));
  });
  test('typed multipart and UTF-8 session, private response and headers', () async {
    final calls = client.realtimeSessions.calls;
    final result = await calls.createWithResponse(offer);
    expect(result.sdp, 'answer-MARKER');
    expect(result.statusCode, 201);
    expect(result.callId, 'rtc/123');
    expect(result.location, contains('rtc%2F123'));
    expect(result.headers.clear, throwsUnsupportedError);
    expect(result.toString(), isNot(contains('MARKER')));
    final request = sent.single;
    expect(request.headers['accept'], 'application/sdp');
    expect(
      request.headers['content-type'],
      startsWith('multipart/form-data; boundary='),
    );
    final body = utf8.decode(request.bodyBytes);
    expect(
      body,
      contains(
        'content-type: application/sdp\r\ncontent-disposition: form-data; name="sdp"\r\n\r\n${offer.sdp}',
      ),
    );
    expect(
      body,
      contains(
        'content-type: application/json\r\ncontent-disposition: form-data; name="session"\r\n\r\n{"instructions":"你好MARKER","type":"realtime"}',
      ),
    );
    expect(
      await calls.create(const rt.RealtimeCallCreateRequest(sdp: 'a')),
      result.sdp,
    );
    expect(sent.last.body, isNot(contains('name="session"')));
  });
  test('raw SDP uses caller token and no multipart wrapping', () async {
    response = http.Response('answer', 201);
    final result = await client.realtimeSessions.calls.createSdp(offer.sdp);
    expect(result.callId, isNull);
    expect(sent.single.body, offer.sdp);
    expect(sent.single.headers['authorization'], 'Bearer ek_MARKER');
    expect(sent.single.headers['accept'], 'application/sdp');
    expect(sent.single.headers['content-type'], 'application/sdp');
  });
  test('controls preserve opaque IDs, body shape and Accept', () async {
    const id = 'a/b?key=MARKER#%2F 空';
    final calls = client.realtimeSessions.calls;
    response = http.Response('', 204);
    await calls.accept(id);
    await calls.hangup(id);
    const transfer = rt.RealtimeCallReferRequest(
      targetUri: 'sip:MARKER@example.invalid',
    );
    expect(transfer.toString(), isNot(contains('MARKER')));
    await calls.refer(id, transfer);
    await calls.reject(
      id,
      request: const rt.RealtimeCallRejectRequest(statusCode: 486),
    );
    await calls.reject(id);
    expect(sent.map((r) => r.body), [
      '{"type":"realtime"}',
      '',
      '{"target_uri":"sip:MARKER@example.invalid"}',
      '{"status_code":486}',
      '{}',
    ]);
    expect(sent[1].headers['content-type'], isNull);
    for (final r in sent) {
      expect(r.headers['accept'], '*/*');
      expect(r.url.pathSegments.sublist(0, 5), [
        'proxy',
        'v1',
        'realtime',
        'calls',
        id,
      ]);
      expect(r.url.hasQuery, isFalse);
    }
    for (final invalid in ['.', '..', '']) {
      await expectLater(calls.hangup(invalid), throwsFormatException);
    }
    expect(sent, hasLength(5));
  });
  test('defaults, session families and secrets stay private', () async {
    final sessions = client.realtimeSessions;
    for (final type in ['realtime', 'transcription', 'translation']) {
      response = http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'value': 'ek_MARKER',
            'expires_at': 100,
            'session': {
              'type': type,
              'id': '你好',
              'object': 'realtime.session',
              if (type == 'translation') ...{
                'model': 'gpt-realtime-translate',
                'expires_at': 100,
                'audio': {
                  'output': {'language': 'es'},
                },
              },
            },
          }),
        ),
        200,
      );
      if (type == 'realtime') {
        final result = await sessions.createClientSecret(
          const rt.RealtimeClientSecretCreateRequest(),
        );
        expect(result.session.id, '你好');
        expect(result.value, 'ek_MARKER');
        expect(result.toString(), isNot(contains('MARKER')));
        expect(sent.single.body, '{}');
        await sessions.createClientSecret(
          rt.RealtimeClientSecretCreateRequest(session: offer.session),
        );
        expect(sent.last.body, contains('你好MARKER'));
      } else if (type == 'transcription') {
        await sessions.createTranscriptionClientSecret(
          const rt.RealtimeTranscriptionClientSecretCreateRequest(
            session: rt.RealtimeTranscriptionSessionCreateRequest(),
          ),
        );
        expect(sent.last.body, '{"session":{"type":"transcription"}}');
      } else {
        await sessions.translations.createClientSecret(translation);
        expect(sent.last.url.path, endsWith('/translations/client_secrets'));
      }
      expect(sent.last.headers['accept'], 'application/json');
    }
  });
  test('GA and historical tool choices and private server options', () {
    final choice = rt.RealtimeToolChoice.fromJson({
      'type': 'function',
      'function': {'name': 'f'},
    });
    expect(choice.toJson(), {'type': 'function', 'name': 'f'});
    final options = {
      'authorization': 'MARKER',
      'allowed_tools': {
        'tool_names': ['f'],
      },
    };
    final session = rt.RealtimeSessionCreateRequest(
      tools: [
        rt.RealtimeTool.mcp(
          serverLabel: 'example',
          serverUrl: 'https://example.invalid',
          options: options,
        ),
      ],
      toolChoice: const rt.RealtimeToolChoice.mcp('example', name: 'f'),
    );
    final json = session.toSessionJson();
    options.clear();
    expect(json['tools'], [containsPair('authorization', 'MARKER')]);
    expect(json['tool_choice'], {
      'type': 'mcp',
      'server_label': 'example',
      'name': 'f',
    });
    expect(
      rt.RealtimeSessionCreateRequest.fromJson(json).toSessionJson(),
      json,
    );
    expect(session.toString(), isNot(contains('MARKER')));
    expect(session.tools!.single.toString(), isNot(contains('MARKER')));
    expect(session.tools!.single.copyWith(), session.tools!.single);
  });
  test('invalid expiry and mismatched types fail before dispatch', () async {
    expect(const rt.ExpiresAfter().toJson(), {'seconds': 600});
    for (final seconds in [10, 7200]) {
      expect(rt.ExpiresAfter(seconds: seconds).toJson(), {'seconds': seconds});
    }
    for (final expiry in const [
      rt.ExpiresAfter(seconds: 9),
      rt.ExpiresAfter(seconds: 7201),
      rt.ExpiresAfter(anchor: 'other'),
    ]) {
      await expectLater(
        client.realtimeSessions.createClientSecret(
          rt.RealtimeClientSecretCreateRequest(expiresAfter: expiry),
        ),
        throwsFormatException,
      );
    }
    const wrong = rt.RealtimeSessionCreateRequest(type: 'transcription');
    await expectLater(
      client.realtimeSessions.calls.accept('id', request: wrong),
      throwsFormatException,
    );
    await expectLater(
      client.realtimeSessions.calls.create(
        const rt.RealtimeCallCreateRequest(sdp: 'x', session: wrong),
      ),
      throwsFormatException,
    );
    expect(sent, isEmpty);
  });
  test('provider, API and response parsing failures redact contents', () async {
    final fails = throwsA(
      predicate<Object>((e) => !e.toString().contains('MARKER')),
    );
    final bad = OpenAIClient(
      config: OpenAIConfig(authProvider: _Auth(fail: true)),
      httpClient: MockClient((_) async => response),
    );
    addTearDown(bad.close);
    await expectLater(bad.realtimeSessions.calls.create(offer), fails);
    response = http.Response('{"error":{"message":"MARKER"}}', 400);
    await expectLater(client.realtimeSessions.calls.create(offer), fails);
    response = http.Response('bad-MARKER', 200);
    await expectLater(
      client.realtimeSessions.translations.createClientSecret(translation),
      fails,
    );
    response = http.Response.bytes([255, ...utf8.encode('MARKER')], 201);
    await expectLater(client.realtimeSessions.calls.createSdp('MARKER'), fails);
  });

  test('unreadable Location retains the answer and original header', () async {
    const location = '/v1/realtime/calls/rtc%FF';
    response = http.Response('answer', 201, headers: {'location': location});
    final result = await client.realtimeSessions.calls.createWithResponse(
      offer,
    );
    expect(result.callId, isNull);
    expect(result.location, location);
    expect(result.sdp, 'answer');
  });
  test(
    'MCP requests reject missing, ambiguous or malformed destinations and options',
    () async {
      const url = 'https://example.invalid';
      expect(
        () => rt.RealtimeTool.mcp(serverLabel: 'x'),
        throwsFormatException,
      );
      expect(
        () => rt.RealtimeTool.mcp(serverLabel: 'x', tunnelId: 'notvalid'),
        throwsFormatException,
      );
      expect(
        () => rt.RealtimeTool.mcp(
          serverLabel: 'x',
          serverUrl: url,
          connectorId: 'connector_gmail',
        ),
        throwsFormatException,
      );
      for (final options in <Map<String, dynamic>>[
        {'server_url': 'https://other.invalid', 'authorization': 'MARKER'},
        {
          'headers': {'x': 1},
        },
        {
          'require_approval': {'sometimes': true},
        },
        {
          'allowed_tools': {'read_only': 1},
        },
        {'allowed_callers': <String>[]},
      ]) {
        expect(
          () => rt.RealtimeTool.mcp(
            serverLabel: 'x',
            serverUrl: url,
            options: options,
          ),
          throwsFormatException,
        );
      }
      final partial = rt.RealtimeTool.fromJson(const {
        'type': 'mcp',
        'server_label': 'x',
      });
      expect(partial.toJson(), {'type': 'mcp', 'server_label': 'x'});
      for (final tool in [
        partial,
        const rt.RealtimeTool(type: 'mcp', name: 'x'),
      ]) {
        final request = rt.RealtimeCallCreateRequest(
          sdp: 'x',
          session: rt.RealtimeSessionCreateRequest(tools: [tool]),
        );
        await expectLater(
          client.realtimeSessions.calls.create(request),
          throwsFormatException,
        );
      }
      expect(sent, isEmpty);
      final server = rt.RealtimeTool.mcp(
        serverLabel: 'x',
        tunnelId: 'tunnel_0123456789abcdef0123456789abcdef',
        options: const {
          'headers': {'x': 'MARKER'},
          'require_approval': {
            'always': {'read_only': true},
          },
          'allowed_callers': ['direct'],
        },
      );
      await client.realtimeSessions.calls.accept(
        'id',
        request: rt.RealtimeSessionCreateRequest(tools: [server]),
      );
      expect(
        sent.single.body,
        contains('tunnel_0123456789abcdef0123456789abcdef'),
      );
    },
  );

  test(
    'reject malformed or mismatched secret sessions at the HTTP boundary',
    () async {
      for (final changes in [
        {'type': 'transcription'},
        {'type': 'bogus'},
        {'object': 'bogus'},
        {
          'include': [5],
        },
        {
          'output_modalities': [false],
        },
      ]) {
        response = http.Response(
          jsonEncode({
            'value': 'ek_MARKER',
            'expires_at': 100,
            'session': {
              'type': 'realtime',
              'id': 'id',
              'object': 'realtime.session',
              ...changes,
            },
          }),
          200,
        );
        await expectLater(
          client.realtimeSessions.createClientSecret(
            const rt.RealtimeClientSecretCreateRequest(),
          ),
          throwsFormatException,
        );
      }
      response = http.Response(
        jsonEncode({
          'value': 'ek_MARKER',
          'expires_at': 100,
          'session': {
            'type': 'bogus',
            'id': 'id',
            'model': 'gpt-realtime-translate',
            'expires_at': 100,
            'audio': {
              'output': {'language': 'es'},
            },
          },
        }),
        200,
      );
      await expectLater(
        client.realtimeSessions.translations.createClientSecret(translation),
        throwsFormatException,
      );
    },
  );
}
