// The thread ripper's one object for the player (docs/tv/PLAN.md, M18.5,
// S14): what it sends the Kotlin ripper, and the Dart proxy it keeps off
// Android.
import 'dart:io';

import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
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
      SettingBoxKey.threadRipperConcurrency: 16,
      SettingBoxKey.threadRipperAutoConcurrency: true,
      SettingBoxKey.threadRipperOverseas: false,
      SettingBoxKey.threadRipperCustomHosts: <String>[],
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
      expect(calls.map((c) => c.method), [
        'open',
        'close',
        'open',
        'close',
        'open',
        'close',
      ]);
      // Only the last, the player's own close, drops its automatic mode.
      expect(calls.map((c) => args(c)['dispose']), [
        null,
        null,
        null,
        null,
        null,
        true,
      ]);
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
  });

  test('off Android the Dart proxy serves the tracks', () async {
    RipperPlayer.kotlinForTesting = false;
    final ripper = RipperPlayer();
    addTearDown(ripper.close);
    final tracks = await ripper.open(
      enabled: true,
      video: 'https://a.bilivideo.com/v.m4s',
      audio: 'https://a.bilivideo.com/a.m4s',
      videoCandidates: ['https://a.bilivideo.com/v.m4s'],
      audioCandidates: ['https://a.bilivideo.com/a.m4s'],
    );
    expect(tracks?.video, startsWith('http://127.0.0.1:'));
    expect(tracks?.audio, startsWith('http://127.0.0.1:'));
    expect(tracks?.video, isNot(tracks?.audio));
    expect(calls, isEmpty);
  });
}
