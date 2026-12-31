// ignore_for_file: experimental_member_use

@TestOn('vm')
@Timeout(Duration(seconds: 20))
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http2/client.dart';
import 'package:openai_dart/openai_dart.dart';
import 'package:test/test.dart';

import '../fixtures/http2/loopback_peer.dart';

void main() {
  late LoopbackPeer peer;
  final clients = <http.Client>[];
  setUp(() async {
    peer = await LoopbackPeer.start();
  });
  tearDown(() async {
    // Destroy local sockets before graceful candidate close to bound failed cases.
    await peer.close();
    for (final client in clients) {
      client.close();
    }
    clients.clear();
  });
  Http2Client candidate({int maxStreams = 100}) {
    final client = peer.http2(maxStreams: maxStreams);
    clients.add(client);
    return client;
  }

  test(
    'public JSON negotiates h2 and OpenAI close preserves borrowed client',
    () async {
      final transport = candidate();
      final api = peer.openai(transport);
      final result = await api.responses.create(fixtureRequest());
      expect(result.id, 'resp_fixture');
      api.close();
      expect(
        (await transport.get(Uri.parse('${peer.baseUrl}/probe'))).statusCode,
        200,
      );
      final stats = await peer.command('stats');
      expect(stats['connections'], 1);
      expect(stats['h2Sessions'], 1);
      expect(
        requestRecords(stats).every((r) => r['protocol'] == '2.0'),
        isTrue,
      );
    },
  );

  for (final mode in ['json-hold', 'body-hold']) {
    test(
      'public JSON aborts locally and cancels any active body $mode',
      () async {
        final transport = candidate();
        final probed = _HeadersProbe(transport);
        final api = peer.openai(probed, mode: mode);
        final abort = Completer<void>();
        final check = expectLater(
          api.responses.create(fixtureRequest(), abortTrigger: abort.future),
          throwsA(isA<AbortedException>()),
        );
        await _records(peer, (records) => records.isNotEmpty);
        if (mode == 'body-hold') {
          await probed.headers.future.timeout(const Duration(seconds: 2));
        } else {
          expect(probed.headers.isCompleted, isFalse);
        }
        abort.complete();
        await check.timeout(const Duration(seconds: 2));
        if (mode == 'body-hold') {
          await _records(peer, (records) => records.single['reset'] == true);
        } else {
          // Before headers the candidate still ignores native abort.
          await Future<void>.delayed(const Duration(milliseconds: 100));
          expect(
            requestRecords(await peer.command('stats')).single['reset'],
            isFalse,
          );
        }
        await peer.command('release');

        api.close();
      },
    );
  }

  // Track native cancellation separately from the SDK's local abort handling.
  // Revisit #408 if the adapter starts honoring AbortableRequest.
  for (final phase in ['pre-dispatch', 'before headers', 'after headers']) {
    test('raw h2 ignores an abort trigger $phase', () async {
      final transport = candidate();
      final trigger = Completer<void>();
      final request =
          http.AbortableRequest(
              'GET',
              Uri.parse('${peer.baseUrl}/probe'),
              abortTrigger: trigger.future,
            )
            ..headers['x-fixture-mode'] = phase == 'after headers'
                ? 'body-hold'
                : 'json-hold';
      if (phase == 'pre-dispatch') {
        trigger.complete();
        await trigger.future;
      }
      final headers = _HeadersProbe(transport);
      final received = headers.send(request).then(http.Response.fromStream);
      await _records(peer, (records) => records.isNotEmpty);
      if (phase == 'after headers') await headers.headers.future;
      expect(headers.headers.isCompleted, phase == 'after headers');
      if (!trigger.isCompleted) trigger.complete();
      await trigger.future;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final record = requestRecords(await peer.command('stats')).single;
      expect(record['reset'], isFalse);
      expect(record['endCalled'], isFalse);
      await peer.command('release');
      final response = await received.timeout(const Duration(seconds: 2));
      expect(response.statusCode, 200);
      expect(response.body, contains('resp_fixture'));
    });
  }

  test('a server reset leaves the h2 connection available for reuse', () async {
    final transport = candidate();
    final url = Uri.parse('${peer.baseUrl}/probe');
    await expectLater(
      transport.get(url, headers: {'x-fixture-mode': 'reset-stream'}),
      throwsA(isA<http.ClientException>()),
    );
    expect((await transport.get(url)).statusCode, 200);
    final stats = await _records(
      peer,
      (records) => records.first['reset'] == true,
    );
    expect(stats['requests'], 2);
    expect(stats['h2Sessions'], 1);
    expect(stats['connections'], 1);
  });

  test('already completed abort prevents candidate dispatch', () async {
    final api = peer.openai(candidate());
    await expectLater(
      api.responses.create(
        fixtureRequest(),
        abortTrigger: Future<void>.value(),
      ),
      throwsA(isA<AbortedException>()),
    );
    expect((await peer.command('stats'))['requests'], 0);
    api.close();
  });

  for (final mode in ['json-hold', 'body-hold']) {
    test('HTTP1 baseline aborts pending public JSON $mode', () async {
      final transport = peer.http1();
      clients.add(transport);
      final probe = _HeadersProbe(transport);
      final api = peer.openai(probe, mode: mode);
      final abort = Completer<void>();
      final check = expectLater(
        api.responses.create(fixtureRequest(), abortTrigger: abort.future),
        throwsA(isA<AbortedException>()),
      );
      await _records(peer, (records) => records.isNotEmpty);
      if (mode == 'body-hold') {
        await probe.headers.future;
      }
      abort.complete();
      await check.timeout(const Duration(seconds: 2));
      api.close();
    });
  }
  test(
    'Responses SSE abort after the first event resets the active h2 stream',
    () async {
      final shared = candidate();
      final dedicated = candidate();
      final api = peer.openai(
        shared,
        mode: 'sse-hold',
        streamFactory: () => dedicated,
      );
      final abort = Completer<void>();
      final first = Completer<void>();
      final done = Completer<void>();
      final events = <ResponseStreamEvent>[];
      final errors = <Object>[];
      final subscription = api.responses
          .createStream(fixtureRequest(), abortTrigger: abort.future)
          .listen(
            (event) {
              events.add(event);
              if (!first.isCompleted) first.complete();
            },
            onDone: done.complete,
            onError: errors.add,
          );
      await first.future;
      abort.complete();
      await done.future.timeout(const Duration(seconds: 2));
      expect(errors, [isA<AbortedException>()]);
      await dedicated.closed.timeout(const Duration(seconds: 2));
      // Closing locally can finish before the peer observes the reset.
      // Keep the response open until the cancellation reaches the peer.
      final stats = await _records(
        peer,
        (records) => records.single['reset'] == true,
      );
      expect(requestRecords(stats).single['endCalled'], isFalse);
      expect(requestRecords(stats).single['rstCode'], 0x8); // HTTP/2 CANCEL
      expect(events, hasLength(1));
      await subscription.cancel();
      await dedicated.closed.timeout(const Duration(seconds: 2));
      expect(
        (await shared.get(Uri.parse('${peer.baseUrl}/probe'))).statusCode,
        200,
      );
      api.close();
    },
  );

  test(
    'public SSE subscription cancel resets only its stream; shared request survives',
    () async {
      final transport = candidate();
      final api = peer.openai(transport, mode: 'sse-hold');
      final first = Completer<void>();
      final subscription = api.responses.createStream(fixtureRequest()).listen((
        _,
      ) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;
      var canceled = false;
      final cancel = subscription.cancel().then((_) {
        canceled = true;
      });
      await cancel.timeout(const Duration(seconds: 2));
      expect(canceled, isTrue);
      await _records(peer, (records) => records.first['reset'] == true);
      final normal = peer.openai(transport);
      expect(
        (await normal.responses.create(fixtureRequest())).id,
        'resp_fixture',
      );
      expect((await peer.command('stats'))['connections'], 1);
      await peer.command('release');
      await cancel.timeout(const Duration(seconds: 2));
      api.close();
      normal.close();
    },
  );

  test(
    'raw subscription cancel promptly resets only one shared h2 stream',
    () async {
      final transport = candidate();
      final response = await transport.send(
        http.Request('GET', Uri.parse('${peer.baseUrl}/probe'))
          ..headers['x-fixture-mode'] = 'sse-hold',
      );
      final first = Completer<void>();
      final subscription = response.stream.listen((_) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;
      await subscription.cancel();
      final api = peer.openai(transport);
      expect((await api.responses.create(fixtureRequest())).id, 'resp_fixture');
      final stats = await _records(
        peer,
        (records) => records.first['reset'] == true,
      );
      expect(stats['connections'], 1);
      api.close();
    },
  );

  test(
    'graceful close waits for active public SSE, rejects new requests',
    () async {
      final transport = candidate();
      final api = peer.openai(transport, mode: 'sse-hold');
      final first = Completer<void>();
      final stream = api.responses.createStream(fixtureRequest()).listen((_) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;
      var closed = false;
      transport.close();
      unawaited(
        transport.closed.then((_) {
          closed = true;
        }),
      );
      await expectLater(
        transport.get(Uri.parse('${peer.baseUrl}/probe')),
        throwsA(isA<http.ClientException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(closed, isFalse);
      await peer.command('release');
      await transport.closed.timeout(const Duration(seconds: 2));
      await stream.cancel();
      api.close();
    },
  );

  test(
    'server GOAWAY preserves accepted SSE and next public JSON reconnects',
    () async {
      final transport = candidate();
      final api = peer.openai(transport, mode: 'sse-hold');
      final first = Completer<void>();
      final done = Completer<void>();
      final subscription = api.responses
          .createStream(fixtureRequest())
          .listen(
            (_) {
              if (!first.isCompleted) first.complete();
            },
            onDone: done.complete,
            onError: done.completeError,
          );
      await first.future;
      await peer.command('goaway');
      await peer.command('release');
      await done.future;
      final normal = peer.openai(transport);
      expect(
        (await normal.responses.create(fixtureRequest())).id,
        'resp_fixture',
      );
      expect(
        (await peer.command('stats'))['h2Sessions'],
        greaterThanOrEqualTo(2),
      );
      await subscription.cancel();
      api.close();
      normal.close();
    },
  );

  test(
    'configured stream cap opens another connection rather than queueing',
    () async {
      final transport = candidate(maxStreams: 2);
      final api = peer.openai(transport, mode: 'body-hold');
      final futures = [
        for (var i = 0; i < 5; i++) api.responses.create(fixtureRequest()),
      ];
      final stats = await _records(peer, (records) => records.length == 5);
      expect(stats['h2Sessions'], 3);
      await peer.command('release');
      await Future.wait(futures);
      api.close();
    },
  );

  test(
    'server advertised two-stream limit causes three connections for five public reads',
    () async {
      await peer.close();
      peer = await LoopbackPeer.start(streamLimit: 2);
      final transport = candidate();
      final api = peer.openai(transport, mode: 'body-hold');
      final reads = [
        for (var i = 0; i < 5; i++) api.responses.create(fixtureRequest()),
      ];
      final stats = await _records(peer, (records) => records.length == 5);
      expect(stats['h2Sessions'], 3);
      await peer.command('release');
      await Future.wait(reads);
      api.close();
    },
  );

  test(
    'Responses SSE abort before headers closes locally when transport ignores abort',
    () async {
      final transport = candidate();
      final dedicated = candidate();
      final api = peer.openai(
        transport,
        mode: 'sse-before',
        streamFactory: () => dedicated,
      );
      final abort = Completer<void>();
      final done = Completer<void>();
      var events = 0;
      final errors = <Object>[];
      final subscription = api.responses
          .createStream(fixtureRequest(), abortTrigger: abort.future)
          .listen(
            (_) {
              events++;
            },
            onDone: done.complete,
            onError: errors.add,
          );
      await _records(peer, (records) => records.isNotEmpty);
      abort.complete();
      await done.future.timeout(const Duration(seconds: 2));
      expect(events, 0);
      expect(errors, [isA<AbortedException>()]);
      // Without response headers the SDK has no body subscription to cancel.
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final stats = await peer.command('stats');
      final record = requestRecords(stats).single;
      expect(record['reset'], isFalse);
      expect(record['endCalled'], isFalse);
      expect(stats['openSockets'], 1);
      await peer.command('release');
      expect(events, 0);
      await subscription.cancel();
      await dedicated.closed.timeout(const Duration(seconds: 2));
      api.close();
    },
  );

  test(
    'public multipart upload and adapter streamed body are fully buffered',
    () async {
      final transport = candidate();
      final api = peer.openai(transport);
      final file = await api.files.upload(
        bytes: Uint8List(1024 * 1024),
        filename: 'fixture.bin',
        purpose: FilePurpose.assistants,
      );
      expect(file.bytes, greaterThan(1024 * 1024));
      final request = http.StreamedRequest(
        'POST',
        Uri.parse('${peer.baseUrl}/files'),
      );
      final sent = transport.send(request);
      request.sink.add(Uint8List(65536));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(
        (await peer.command('stats'))['requests'],
        1,
      ); // No partial second upload.
      request.sink.add(Uint8List(65536));
      await request.sink.close();
      final response = await sent;
      await response.stream.drain<void>();
      expect(
        requestRecords(await peer.command('stats')).last['bodyBytes'],
        131072,
      );
      api.close();
    },
  );

  test(
    'paused candidate response stalls the peer until the consumer resumes',
    () async {
      const streamWindow = 4 * 1024 * 1024;
      const peerChunk = 64 * 1024;
      const payloadSize = 8 * 1024 * 1024;
      final transport = candidate();
      final request = http.Request('GET', Uri.parse('${peer.baseUrl}/download'))
        ..headers['x-fixture-mode'] = 'download-large';
      final response = await transport.send(request);
      final done = Completer<void>();
      var bytes = 0;
      final subscription = response.stream.listen(
        (chunk) {
          bytes += chunk.length;
        },
        onDone: done.complete,
        onError: done.completeError,
      )..pause();
      try {
        // The peer sends headers first and waits for the consumer to pause.
        await peer.command('release');
        await _records(
          peer,
          (records) => (records.single['sentBytes'] as int) >= streamWindow,
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final record = requestRecords(await peer.command('stats')).single;
        // The peer may enqueue one chunk beyond its available window.
        expect(
          record['sentBytes'],
          lessThanOrEqualTo(streamWindow + peerChunk),
        );
        expect(record['finished'], isFalse);
        expect(bytes, 0);
        subscription.resume();
        // Allow a contended CI runner to drain 8 MiB after the pause.
        await done.future.timeout(const Duration(seconds: 20));
        expect(bytes, payloadSize);
      } finally {
        await subscription.cancel();
      }
    },
  );

  for (final kind in ['plain', 'http1']) {
    test(
      'public client rejects $kind endpoint rather than falling back',
      () async {
        final url = kind == 'plain'
            ? 'http://127.0.0.1:${peer.ready['plainPort']}/v1'
            : 'https://127.0.0.1:${peer.ready['http1Port']}/v1';
        final api = peer.openai(candidate(), url: url);
        await expectLater(
          api.responses.create(fixtureRequest()),
          throwsA(isA<http.ClientException>()),
        );
        api.close();
      },
    );
  }

  test('redirect and gzip behavior differs from IO baseline', () async {
    final h2 = candidate();
    final h1 = peer.http1();
    clients.add(h1);
    for (final mode in ['redirect', 'gzip']) {
      final requestUrl = Uri.parse('${peer.baseUrl}/probe');
      final direct = await h2.get(
        requestUrl,
        headers: {'x-fixture-mode': mode},
      );
      final baseline = await h1.get(
        requestUrl,
        headers: {'x-fixture-mode': mode},
      );
      if (mode == 'redirect') {
        expect(direct.statusCode, 302);
        expect(baseline.statusCode, 200);
      } else {
        expect(direct.bodyBytes.take(2), [31, 139]);
        expect(baseline.body, contains('resp_fixture'));
      }
    }
  });

  test(
    'sequential and concurrent public SSE calls reuse one h2 connection',
    () async {
      final transport = candidate();
      final api = peer.openai(transport, mode: 'sse');
      for (var i = 0; i < 2; i++) {
        expect(
          await api.responses.createStream(fixtureRequest()).toList(),
          hasLength(10),
        );
      }
      final responses = await Future.wait([
        for (var i = 0; i < 8; i++)
          api.responses.createStream(fixtureRequest()).toList(),
      ]);
      expect(responses, everyElement(hasLength(10)));
      final stats = await peer.command('stats');
      expect(stats['requests'], 10);
      expect(stats['connections'], 1);
      expect(stats['h2Sessions'], 1);
      expect(stats['sessionEvents'], isEmpty);
      api.close();
    },
  );

  test(
    'reusable HTTP1 baseline completes consecutive public SSE requests',
    () async {
      final transport = peer.http1();
      clients.add(transport);
      final api = peer.openai(transport, mode: 'sse');
      for (var i = 0; i < 2; i++) {
        expect(
          await api.responses.createStream(fixtureRequest()).toList(),
          hasLength(10),
        );
      }
      expect((await peer.command('stats'))['connections'], 1);
      api.close();
    },
  );

  test(
    'Node reference client completes eight SSE requests on one h2 connection',
    () async {
      final stats = await peer.command('reference-sse');
      expect(stats['reference'], {'successful': 8, 'events': 80});
      expect(stats['h2Sessions'], 1);
    },
  );

  test(
    'IO explicit proxy hook is absent from the candidate direct dial',
    () async {
      var proxyCalls = 0;
      final io = HttpClient(context: peer.context)
        ..findProxy = (_) {
          proxyCalls++;
          return 'PROXY 127.0.0.1:1';
        };
      final baseline = IOClient(io);
      clients.add(baseline);
      await expectLater(
        baseline.get(Uri.parse('${peer.baseUrl}/probe')),
        throwsA(isA<http.ClientException>()),
      );
      expect(proxyCalls, 1);
      expect(
        (await candidate().get(Uri.parse('${peer.baseUrl}/probe'))).statusCode,
        200,
      );
      expect(proxyCalls, 1);
    },
  );
}

Future<Map<String, dynamic>> _records(
  LoopbackPeer peer,
  bool Function(List<Map<String, dynamic>>) predicate,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (DateTime.now().isBefore(deadline)) {
    final snapshot = await peer.command('stats');
    if (predicate(requestRecords(snapshot))) return snapshot;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('Bounded peer observation timed out');
}

class _HeadersProbe extends http.BaseClient {
  _HeadersProbe(this.inner);
  final http.Client inner;
  final headers = Completer<void>();
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await inner.send(request);
    if (!headers.isCompleted) headers.complete();
    return response;
  }

  @override
  void close() => inner.close();
}
