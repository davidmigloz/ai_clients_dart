@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

http.Response _json(Object body, [int code = 200]) => http.Response(
  jsonEncode(body),
  code,
  headers: {'content-type': 'application/json'},
);

const Map<String, Object> _models = {'object': 'list', 'data': <Object>[]};
const Map<String, Object> _token = {
  'access_token': 'synthetic',
  'expires_in': 3600,
  'token_type': 'Bearer',
  'issued_token_type': 'urn:ietf:params:oauth:token-type:access_token',
};

final class _StalledIssuer extends http.BaseClient {
  final ready = Completer<void>();
  final cancelled = Completer<void>();
  late final body = StreamController<List<int>>(
    onListen: ready.complete,
    onCancel: cancelled.complete,
  );
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(body.stream, 200);
}

void main() {
  test(
    'Pre-cancelled exchanges never request an assertion or call the issuer',
    () async {
      var calls = 0;
      final transport = WorkloadIdentityClient(
        identityProviderId: 'p',
        serviceAccountId: 's',
        subjectToken: () async {
          calls++;
          return 'jwt';
        },
        httpClient: MockClient((_) async {
          calls++;
          return _json(_token);
        }),
      );
      addTearDown(transport.close);
      await expectLater(
        transport.send(
          http.AbortableRequest(
            'GET',
            Uri.parse('${transport.baseUrl}/models'),
            abortTrigger: Future<void>.value(),
          ),
        ),
        throwsA(isA<http.RequestAbortedException>()),
      );
      expect(calls, 0);
    },
  );

  test(
    'Close detaches a stalled issuer body even on a borrowed transport',
    () async {
      final issuer = _StalledIssuer();
      addTearDown(issuer.body.close);
      final transport = WorkloadIdentityClient(
        identityProviderId: 'p',
        serviceAccountId: 's',
        subjectToken: () async => 'jwt',
        httpClient: issuer,
      );
      final result = transport.get(Uri.parse('${transport.baseUrl}/models'));
      await issuer.ready.future;
      transport.close();
      await expectLater(result, throwsA(isA<ConnectionException>()));
      await issuer.cancelled.future.timeout(const Duration(seconds: 2));
    },
  );

  test(
    'Concurrent REST calls share an exchange without sharing API headers with the issuer',
    () async {
      var exchanges = 0;
      var requests = 0;
      final transport = WorkloadIdentityClient(
        identityProviderId: 'p',
        serviceAccountId: 's',
        subjectToken: () async => 'assertion',
        tokenType: WorkloadTokenType.idToken,
        clientId: 'client',
        httpClient: MockClient((request) async {
          expect(request.followRedirects, isFalse);
          if (request.url.host == 'auth.openai.com') {
            exchanges++;
            expect(request.method, 'POST');
            expect(request.url.path, '/oauth/token');
            expect(request.headers.containsKey('authorization'), isFalse);
            expect(request.headers.containsKey('openai-project'), isFalse);
            expect(jsonDecode(request.body), {
              'identity_provider_id': 'p',
              'service_account_id': 's',
              'subject_token': 'assertion',
              'subject_token_type': 'urn:ietf:params:oauth:token-type:id_token',
              'grant_type': 'urn:ietf:params:oauth:grant-type:token-exchange',
              'client_id': 'client',
            });
            return _json(_token);
          }
          requests++;
          expect(request.url.host, 'api.openai.com');
          expect(request.headers['authorization'], 'Bearer synthetic');
          expect(request.headers['openai-project'], 'proj');
          return _json(_models);
        }),
      );
      final client = OpenAIClient(
        config: OpenAIConfig(baseUrl: transport.baseUrl, project: 'proj'),
        httpClient: transport,
      );
      addTearDown(transport.close);
      addTearDown(client.close);
      await Future.wait([client.models.list(), client.models.list()]);
      await client.models.list();
      expect(exchanges, 1);
      expect(requests, 3);
    },
  );
  test(
    'X.509 requests use the same dedicated transport and only the selected mTLS origin',
    () async {
      final paths = <Uri>[];
      final inner = MockClient((request) async {
        paths.add(request.url);
        if (paths.length == 1) {
          expect(jsonDecode(request.body), {
            'identity_provider_id': 'p',
            'service_account_id': 's',
            'subject_token_type': 'urn:openai:params:oauth:token-type:x509',
            'grant_type': 'urn:ietf:params:oauth:grant-type:token-exchange',
          });
          return _json(_token);
        }
        expect(request.headers['authorization'], 'Bearer synthetic');
        return _json(_models);
      });
      final transport = WorkloadIdentityClient.x509(
        identityProviderId: 'p',
        serviceAccountId: 's',
        mutualTlsClient: inner,
        region: OpenAIDataResidency.eu,
      );
      final client = OpenAIClient(
        config: OpenAIConfig(baseUrl: transport.baseUrl),
        httpClient: transport,
      );
      addTearDown(transport.close);
      addTearDown(client.close);
      await client.models.list();
      await expectLater(
        transport.get(Uri.parse('https://api.openai.com/v1/models')),
        throwsFormatException,
      );
      expect(paths.map((x) => x.toString()), [
        'https://mtls.auth.openai.com/oauth/token',
        'https://mtls-eu.api.openai.com/v1/models',
      ]);
    },
  );
  test(
    'Do not replay 401 multipart bodies, refresh for the next independent operation',
    () async {
      var exchanges = 0;
      var uploads = 0;
      final transport = WorkloadIdentityClient(
        identityProviderId: 'p',
        serviceAccountId: 's',
        subjectToken: () async => 'jwt',
        httpClient: MockClient((request) async {
          if (request.url.host == 'auth.openai.com') {
            exchanges++;
            return _json({'access_token': 'token-$exchanges'});
          }
          if (request.url.path.endsWith('/files')) {
            uploads++;
            expect(request.headers['authorization'], 'Bearer token-1');
            expect(
              request.headers['content-type'],
              startsWith('multipart/form-data; boundary='),
            );
            expect(request.body, contains('expires_after[seconds]'));
            return _json({
              'error': {'message': 'unauthorized'},
            }, 401);
          }
          expect(request.headers['authorization'], 'Bearer token-2');
          return _json(_models);
        }),
      );
      final client = OpenAIClient(
        config: OpenAIConfig(baseUrl: transport.baseUrl),
        httpClient: transport,
      );
      addTearDown(transport.close);
      addTearDown(client.close);
      await expectLater(
        client.files.upload(
          bytes: [1],
          filename: 'a',
          purpose: FilePurpose.userData,
          expiresAfter: FileExpirationAfter(seconds: 3600),
        ),
        throwsA(isA<ApiException>()),
      );
      await client.models.list();
      expect(uploads, 1);
      expect(exchanges, 2);
    },
  );
  test(
    'Invalid issuer responses never reach the resource or expose response fields',
    () async {
      for (final body in [
        {'access_token': 'private token'},
        {'access_token': 'private', 'expires_in': 0},
        {'access_token': 'private', 'token_type': 'other'},
      ]) {
        final transport = WorkloadIdentityClient(
          identityProviderId: 'p',
          serviceAccountId: 's',
          subjectToken: () async => 'jwt',
          httpClient: MockClient((req) async {
            expect(req.url.host, 'auth.openai.com');
            return _json(body);
          }),
        );
        addTearDown(transport.close);
        await expectLater(
          transport.get(Uri.parse('${transport.baseUrl}/models')),
          throwsA(
            isA<ConnectionException>().having(
              (e) => e.toString(),
              'diagnostics',
              isNot(contains('private')),
            ),
          ),
        );
      }
    },
  );
  test('A delayed assertion cannot issue a request after close', () async {
    final assertion = Completer<String>();
    var count = 0;
    final transport = WorkloadIdentityClient(
      identityProviderId: 'p',
      serviceAccountId: 's',
      subjectToken: () => assertion.future,
      httpClient: MockClient((r) async {
        count++;
        return _json(_token);
      }),
    );
    final pending = transport.get(Uri.parse('${transport.baseUrl}/models'));
    await Future<void>.delayed(Duration.zero);
    transport.close();
    assertion.complete('jwt');
    await expectLater(pending, throwsA(isA<ConnectionException>()));
    expect(count, 0);
  });
}
