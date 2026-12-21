// The thread ripper's one object for the player (docs/tv/PLAN.md, M18.5,
// M18.7, S14): what it sends the Kotlin ripper on Android, and direct links
// off Android (no Dart proxy since M18.7).
import 'dart:io';

import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_settings.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.example.piliplus/ripper');
  late Directory tempDir;
  late List<MethodCall> calls;
  Object? Function(MethodCall call)? answer;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('thread_ripper_player_');
    Hive.init(tempDir.path);
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    calls = [];
    answer = null;
    await GStorage.setting.putAll({
      SettingBoxKey.threadRipperEnabled: true,
      SettingBoxKey.threadRipperConcurrency: 16,
      SettingBoxKey.threadRipperAutoConcurrency: true,
      SettingBoxKey.threadRipperOverseas: false,
      SettingBoxKey.threadRipperCustomHosts: <String>[],
      RipperSettings.liveAccelKey: true,
    });
    RipperPlayer.kotlinForTesting = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return answer?.call(call);
        });
    addTearDown(() {
      RipperPlayer.kotlinForTesting = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
  });

  Map<Object?, Object?> args(MethodCall call) =>
      call.arguments as Map<Object?, Object?>;

  Map<String, String?> served(MethodCall call) => {
    'video': 'http://127.0.0.1:1/t/0',
    if (args(call)['audio'] != null) 'audio': 'http://127.0.0.1:1/t/1',
  };

  group('in Kotlin', () {
    test('an open sends the tracks and settings, and plays the loopback '
        'addresses', () async {
      answer = (call) => call.method == 'open' ? served(call) : null;
      final ripper = RipperPlayer();
      final tracks = await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        audio: 'https://a.bilivideo.com/a.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
        audioCandidates: ['https://a.bilivideo.com/a.m4s'],
      );
      expect(tracks, (
        video: 'http://127.0.0.1:1/t/0',
        audio: 'http://127.0.0.1:1/t/1',
      ));
      final open = calls.single;
      expect(open.method, 'open');
      expect(args(open), {
        'id': isA<int>(),
        'video': ['https://a.bilivideo.com/v.m4s'],
        'audio': ['https://a.bilivideo.com/a.m4s'],
        'concurrency': 16,
        'auto': true,
        'overseas': false,
        'customHosts': <String>[],
        'userAgent': isA<String>(),
      });
    });

    test('no audio track, or an open that is off, plays as it is', () async {
      answer = served;
      final ripper = RipperPlayer();
      final silent = await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        audio: '',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
        audioCandidates: ['https://a.bilivideo.com/a.m4s'],
      );
      expect(silent, (video: 'http://127.0.0.1:1/t/0', audio: ''));
      expect(args(calls.single)['audio'], isNull);
      calls.clear();
      final off = await ripper.open(
        enabled: false,
        video: 'https://a.bilivideo.com/v.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      );
      expect(off, (video: 'https://a.bilivideo.com/v.m4s', audio: null));
      // Only the earlier session's close.
      expect(calls.map((c) => c.method), ['close']);
    });

    test('a session that fails to open plays the direct links', () async {
      answer = (call) => call.method == 'open'
          ? throw PlatformException(code: 'ripper')
          : null;
      final ripper = RipperPlayer();
      final tracks = await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        audio: 'https://a.bilivideo.com/a.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
        audioCandidates: ['https://a.bilivideo.com/a.m4s'],
      );
      expect(tracks, (
        video: 'https://a.bilivideo.com/v.m4s',
        audio: 'https://a.bilivideo.com/a.m4s',
      ));
      expect(calls.map((c) => c.method), ['open', 'close']);
    });

    test('an open overtaken by another or by a close is dropped', () async {
      answer = served;
      final ripper = RipperPlayer();
      final first = ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      );
      final second = ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/w.m4s',
        videoCandidates: ['https://a.bilivideo.com/w.m4s'],
      );
      expect(await first, isNull);
      expect((await second)?.video, 'http://127.0.0.1:1/t/0');
      final third = ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/x.m4s',
        videoCandidates: ['https://a.bilivideo.com/x.m4s'],
      );
      ripper.close();
      expect(await third, isNull);
      await pumpEventQueue();
      // Each open's session takes the one before it over in Kotlin, which
      // ends it once the player asks the new one.
      expect(calls.map((c) => c.method), ['open', 'open', 'open', 'close']);
      // The player's own close drops its automatic mode.
      expect(calls.map((c) => args(c)['dispose']), [null, null, null, true]);
    });

    test('a player that opened in Kotlin is dropped there when it closes, '
        'even between sessions', () async {
      answer = served;
      final ripper = RipperPlayer();
      await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      );
      await ripper.open(
        enabled: false,
        video: 'https://a.bilivideo.com/w.m4s',
        videoCandidates: ['https://a.bilivideo.com/w.m4s'],
      );
      ripper
        ..close()
        ..close();
      await pumpEventQueue();
      // One close for the session, then one that drops the player.
      expect(calls.map((c) => (c.method, args(c)['dispose'])), [
        ('open', null),
        ('close', null),
        ('close', true),
      ]);
      // A player that never opened there sends nothing.
      calls.clear();
      RipperPlayer().close();
      await pumpEventQueue();
      expect(calls, isEmpty);
    });

    test('buffer reports go ten a second at most, and not while '
        'restarting', () async {
      answer = served;
      final ripper = RipperPlayer();
      await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      );
      calls.clear();
      var asked = 0;
      bool full() {
        asked++;
        return true;
      }

      ripper
        ..restart()
        ..position(20, true, cacheFull: full)
        ..position(4, true, cacheFull: full);
      await pumpEventQueue();
      expect(calls.single.method, 'buffer');
      expect(args(calls.single), {
        'id': isA<int>(),
        'ahead': 20.0,
        'playing': false,
      });
      expect(asked, 0);
      await Future<void>.delayed(const Duration(milliseconds: 110));
      ripper
        ..buffering(false, stall: false)
        ..position(4, true, cacheFull: full);
      await pumpEventQueue();
      expect(args(calls.last), {
        'id': isA<int>(),
        'ahead': 4.0,
        'playing': true,
        'cacheFull': true,
      });
      expect(asked, 1);
    });

    test('a stall is reported unless the player restarted', () async {
      answer = served;
      final ripper = RipperPlayer();
      await ripper.open(
        enabled: true,
        video: 'https://a.bilivideo.com/v.m4s',
        videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      );
      calls.clear();
      ripper
        ..restart()
        ..buffering(true, stall: true)
        ..buffering(false, stall: false)
        ..buffering(true, stall: false)
        ..buffering(true, stall: true);
      await pumpEventQueue();
      expect(calls.map((c) => c.method), ['stall']);
    });

    test('nothing is sent without a session', () async {
      RipperPlayer()
        ..position(4, true)
        ..buffering(true, stall: true)
        ..close();
      await pumpEventQueue();
      expect(calls, isEmpty);
    });

    test('live HLS opens through openLive and disables VOD buffer/stall '
        'signals', () async {
      answer = (call) => call.method == 'openLive'
          ? {'video': 'http://127.0.0.1:2/tok/live/index.m3u8'}
          : null;
      await GStorage.setting.put(SettingBoxKey.threadRipperCustomHosts, [
        'd1--cn-gotcha204.bilivideo.com',
      ]);
      final ripper = RipperPlayer();
      final tracks = await ripper.open(
        enabled: true,
        live: true,
        video: 'https://cn-hk-eq-01-01.bilivideo.com/live-bvc/1/index.m3u8?s=1',
      );
      expect(tracks, (
        video: 'http://127.0.0.1:2/tok/live/index.m3u8',
        audio: null,
      ));
      expect(calls.single.method, 'openLive');
      expect(args(calls.single), {
        'id': isA<int>(),
        'url': 'https://cn-hk-eq-01-01.bilivideo.com/live-bvc/1/index.m3u8?s=1',
        'customHosts': ['d1--cn-gotcha204.bilivideo.com'],
        'userAgent': isA<String>(),
        'referer': 'https://www.bilibili.com',
      });

      calls.clear();
      ripper
        ..position(4, true, cacheFull: () => true)
        ..buffering(true, stall: true);
      await pumpEventQueue();
      expect(calls, isEmpty);

      // Consecutive openLive replaces without sending close first.
      await ripper.open(
        enabled: true,
        live: true,
        video: 'https://cn-hk-eq-01-01.bilivideo.com/live-bvc/1/index.m3u8?s=2',
      );
      expect(calls.map((c) => c.method), ['openLive']);

      ripper.close();
      await pumpEventQueue();
      expect(calls.last.method, 'close');
      expect(args(calls.last)['dispose'], isTrue);
    });

    test('live bypasses openLive for off setting, override, http, or non-HLS',
        () async {
      answer = (call) => call.method == 'openLive'
          ? {'video': 'http://127.0.0.1:2/tok/live/index.m3u8'}
          : null;
      final ripper = RipperPlayer();
      const hls = 'https://live.bilivideo.com/live-bvc/1/index.m3u8';
      const flv = 'https://live.bilivideo.com/live-bvc/1/stream.flv';
      const httpHls = 'http://live.bilivideo.com/live-bvc/1/index.m3u8';

      expect((await ripper.open(enabled: false, live: true, video: hls))?.video, hls);
      expect((await ripper.open(enabled: true, live: true, video: flv))?.video, flv);
      expect((await ripper.open(enabled: true, live: true, video: httpHls))?.video, httpHls);
      expect(
        (await ripper.open(enabled: true, live: true, liveAccel: false, video: hls))?.video,
        hls,
      );
      await GStorage.setting.put(RipperSettings.liveAccelKey, false);
      expect((await ripper.open(enabled: true, live: true, video: hls))?.video, hls);
      expect(calls, isEmpty);

      // Explicit override enables even when the setting is off.
      final forced = await ripper.open(
        enabled: true,
        live: true,
        liveAccel: true,
        video: hls,
      );
      expect(forced?.video, 'http://127.0.0.1:2/tok/live/index.m3u8');
      expect(calls.map((c) => c.method), ['openLive']);
    });

    test('live handles stale generation, null/empty result, and errors', () async {
      const hls = 'https://live.bilivideo.com/live-bvc/1/index.m3u8';
      final ripper = RipperPlayer();

      answer = (_) => null;
      final nullRes = await ripper.open(enabled: true, live: true, video: hls);
      expect(nullRes, (video: hls, audio: null));
      expect(calls.map((c) => c.method), ['openLive', 'close']);

      calls.clear();
      answer = (_) => {'video': ''};
      final emptyRes = await ripper.open(enabled: true, live: true, video: hls);
      expect(emptyRes, (video: hls, audio: null));
      expect(calls.map((c) => c.method), ['openLive', 'close']);

      calls.clear();
      answer = (_) => throw PlatformException(code: 'ripper');
      final errRes = await ripper.open(enabled: true, live: true, video: hls);
      expect(errRes, (video: hls, audio: null));
      expect(calls.map((c) => c.method), ['openLive', 'close']);

      calls.clear();
      answer = (_) => {'video': 'http://127.0.0.1:2/tok/live/index.m3u8'};
      final first = ripper.open(enabled: true, live: true, video: hls);
      final second = ripper.open(enabled: true, live: true, video: '$hls?n=2');
      expect(await first, isNull);
      expect((await second)?.video, 'http://127.0.0.1:2/tok/live/index.m3u8');
    });

    test('liveAccelActive and RipperSettings expose 直播加速 for both players',
        () async {
      expect(RipperPlayer.liveAccelActive, isTrue);
      await GStorage.setting.put(RipperSettings.liveAccelKey, false);
      expect(RipperPlayer.liveAccelActive, isFalse);
      await GStorage.setting.put(RipperSettings.liveAccelKey, true);
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
      expect(RipperPlayer.liveAccelActive, isFalse);
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, true);
      RipperPlayer.kotlinForTesting = false;
      expect(RipperPlayer.liveAccelActive, isFalse);

      final titles = RipperSettings.entries.map((e) => e.title).toList();
      expect(
        titles.indexOf(RipperSettings.liveAccelTitle),
        titles.indexOf('线程撕裂者：自定义节点') + 1,
      );
    });
  });

  test('off Android open plays direct links without calling Kotlin', () async {
    RipperPlayer.kotlinForTesting = false;
    final ripper = RipperPlayer();
    addTearDown(ripper.close);
    final vod = await ripper.open(
      enabled: true,
      video: 'https://a.bilivideo.com/v.m4s',
      audio: 'https://a.bilivideo.com/a.m4s',
      videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      audioCandidates: ['https://a.bilivideo.com/a.m4s'],
    );
    expect(vod, (
      video: 'https://a.bilivideo.com/v.m4s',
      audio: 'https://a.bilivideo.com/a.m4s',
    ));
    final live = await ripper.open(
      enabled: true,
      live: true,
      video: 'https://live.bilivideo.com/live-bvc/1/index.m3u8',
    );
    expect(live, (
      video: 'https://live.bilivideo.com/live-bvc/1/index.m3u8',
      audio: null,
    ));
    expect(calls, isEmpty);
  });

  group('RipperSettings.normalizeHost', () {
    test('accepts valid Bilibili hosts with whitespace, case, or https prefix',
        () {
      expect(
        RipperSettings.normalizeHost('  UPOS-SZ-MIRRORALI.BILIVIDEO.COM  '),
        'upos-sz-mirrorali.bilivideo.com',
      );
      expect(
        RipperSettings.normalizeHost('https://cn-hk-eq-01-01.bilivideo.com/x'),
        'cn-hk-eq-01-01.bilivideo.com',
      );
      expect(
        RipperSettings.normalizeHost('upos-hz-mirrorakam.akamaized.net'),
        'upos-hz-mirrorakam.akamaized.net',
      );
      expect(
        RipperSettings.normalizeHost('cache.bilivideo.cn'),
        'cache.bilivideo.cn',
      );
      expect(
        RipperSettings.normalizeHost('edge.bilivideo.net'),
        'edge.bilivideo.net',
      );
    });

    test('rejects invalid or non-whitelisted hosts', () {
      expect(RipperSettings.normalizeHost('bilivideo.com.evil.com'), isNull);
      expect(RipperSettings.normalizeHost('127.0.0.1'), isNull);
      expect(RipperSettings.normalizeHost(''), isNull);
      expect(RipperSettings.normalizeHost('   '), isNull);
      expect(
        RipperSettings.normalizeHost('${'a' * 240}.bilivideo.com'),
        isNull,
      );
      expect(RipperSettings.normalizeHost('example.com'), isNull);
    });
  });
}
