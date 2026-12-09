import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:PiliPlus/services/thread_ripper/auto_concurrency.dart';
import 'package:PiliPlus/services/thread_ripper/range_proxy.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_isolate.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ripper's proxy in its own isolate (docs/tv/PLAN.md, M18.5): the
/// same bytes as in this isolate, and automatic concurrency's signals both
/// ways.
void main() {
  late HttpServer cdn;
  late HttpClient client;
  late Uint8List source;

  setUp(() async {
    source = Uint8List.fromList(List.generate(900000, (i) => (i * 37) % 251));
    cdn = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final response = request.response;
        try {
          final (start, end) = RipperRangeProxy.parseRange(
            request.headers.value('range'),
            source.length,
          );
          response.statusCode = 206;
          response.headers.set(
            'Content-Range',
            'bytes $start-$end/${source.length}',
          );
          response.add(source.sublist(start, end + 1));
          await response.close();
        } catch (_) {
          try {
            await response.close();
          } catch (_) {}
        }
      });
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await cdn.close(force: true);
  });

  String at(String path) => 'http://127.0.0.1:${cdn.port}$path';

  Future<(int, List<int>)> fetch(String url, {String? range}) async {
    final request = await client.getUrl(Uri.parse(url));
    if (range != null) request.headers.set('range', range);
    final response = await request.close();
    final bytes = await response.fold<List<int>>([], (a, b) => a..addAll(b));
    return (response.statusCode, bytes);
  }

  Future<RipperSession> open(
    RipperIsolate service, {
    RipperAutoConcurrency? auto,
    List<String>? audio,
  }) => service.open(
    concurrency: 4,
    overseas: true,
    customHosts: const [],
    autoConcurrency: auto,
    userAgent: 'test',
    video: [at('/video')],
    audio: audio,
    asGiven: true,
  );

  test('a video and its audio play from the isolate byte for byte', () async {
    final service = await RipperIsolate.shared();
    final session = await open(service, audio: [at('/audio')]);
    expect(session.video, startsWith('http://127.0.0.1:'));
    expect(session.audio, isNot(session.video));
    final whole = await fetch(session.video);
    expect(whole.$1, 200);
    expect(whole.$2, source);
    final part = await fetch(session.audio!, range: 'bytes=3-500000');
    expect(part.$1, 206);
    expect(part.$2, source.sublist(3, 500001));
    session.close();
  });

  test('a closed session stops answering', () async {
    final service = await RipperIsolate.shared();
    final session = await open(service);
    session.close();
    // The close travels as a message; the server then goes.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await expectLater(fetch(session.video), throwsA(isA<IOException>()));
  });

  test('candidates no CDN host matches fail the open, so the player plays '
      'direct', () async {
    final service = await RipperIsolate.shared();
    await expectLater(
      service.open(
        concurrency: 4,
        overseas: true,
        customHosts: const [],
        userAgent: 'test',
        video: const ['https://example.com/v.m4s'],
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('automatic concurrency hears the proxy, and its level reaches the '
      'proxy', () async {
    final service = await RipperIsolate.shared();
    final auto = _Recording();
    final session = await open(service, auto: auto);
    // The proxy's start asks for a new session: up to 16 for 30 s.
    await _until(() => auto.calls.contains('newSession'));
    expect(auto.threads, 16);
    await _until(() async => await service.debugConcurrency(session) == 16);

    final whole = await fetch(session.video);
    expect(whole.$2, source);
    // The pieces the proxy counts as delivered (not the stream's head).
    await _until(() => auto.deliveredBytes > 0);
    expect(auto.calls, contains('activity'));

    // A level the controller picks reaches the proxy.
    auto.pushback();
    expect(auto.threads, 12);
    await _until(() async => await service.debugConcurrency(session) == 12);

    // After the close, the proxy's signals stop reaching the controller.
    session.close();
    expect(auto.onChanged, isNull);
  });

  test(
    'a stale session closed late leaves the newer session its level',
    () async {
      final service = await RipperIsolate.shared();
      final auto = _Recording();
      final stale = await open(service, auto: auto);
      final current = await open(service, auto: auto);
      // As the player's controller does when a newer open overtook this one.
      stale.close();
      expect(auto.onChanged, isNotNull);
      await _until(() async => await service.debugConcurrency(current) == 16);
      auto.pushback();
      await _until(() async => await service.debugConcurrency(current) == 12);
      current.close();
    },
  );

  test(
    'a dead isolate fails what it had, and the next open gets a new one',
    () async {
      final first = await RipperIsolate.shared();
      final session = await open(first);
      first.kill();
      await _until(() async => !identical(await RipperIsolate.shared(), first));
      final next = await RipperIsolate.shared();
      final fresh = await open(next);
      expect((await fetch(fresh.video)).$2, source);
      session.close();
      fresh.close();
    },
  );
}

class _Recording extends RipperAutoConcurrency {
  final calls = <String>[];
  int deliveredBytes = 0;

  @override
  void delivered(int bytes) {
    calls.add('delivered');
    deliveredBytes += bytes;
    super.delivered(bytes);
  }

  @override
  void activity() {
    if (calls.lastOrNull != 'activity') calls.add('activity');
    super.activity();
  }

  @override
  void newSession() {
    calls.add('newSession');
    super.newSession();
  }
}

Future<void> _until(FutureOr<bool> Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!await done()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('timed out');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
