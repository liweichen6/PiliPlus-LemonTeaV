// The TV's ExoPlayer adapter over a fake bridge (docs/tv/PLAN.md, M17.11):
// core player rules, `edl://` split, states and streams, live rooms,
// playback state (`M19.8`), dispose, and dev build notes (`M20.10`, `M20.11`).
//
// `tv_exo_hooks_test.dart` has the hooks (each inert off TV, and their shape
// in upstream's files), the TV defaults and descriptions, the quality list,
// the refusal reasons and fail-closed creation; `tv_exo_recovery_test.dart`,
// `tv_exo_view_test.dart` and `tv_exo_media_test.dart` hold the rest.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:PiliPlus/tv/tv_exo_notes.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_session.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:audio_service/audio_service.dart';
// audio_service's own platform side, for a handler with no system behind it.
// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/audio_service_platform_interface.dart'
    show AudioServicePlatform;
// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/no_op_audio_service.dart';
import 'package:cached_network_image_ce/cached_network_image.dart'
    show BaseCacheManager;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';

import 'tv_exo_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpExoTestEnvironment('tv_exo_player_test_');

  group('the player rule', () {
    test('ExoPlayer is the only player that reads as ExoPlayer, and hands '
        'upstream its own video controller', () async {
      ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      expect(TvExoPlayer.isExo(player), isTrue);
      expect(TvExoPlayer.notExo(player), isFalse);
      expect(TvExoPlayer.isExo(null), isFalse);
      expect(TvExoPlayer.notExo(null), isTrue);
      expect(TvExoPlayer.videoControllerOf(player), player.videoController);
      expect(TvExoPlayer.videoControllerOf(NotExo()), isNull);
      await player.dispose();
    });

    test('the player asks whether it is live at each open, so one player '
        'serves a video and then a live room', () async {
      final bridge = ExoBridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(exoVideoUrl));
      expect(bridge.lastOpen['live'], isFalse);
      expect(player.isLive, isFalse);
      live = true;
      await player.open(const Media('https://live/room.m3u8?k=1'));
      expect(bridge.lastOpen['live'], isTrue);
      expect(bridge.lastOpen['hls'], isTrue);
      expect(player.isLive, isTrue);
      await player.dispose();
    });
  });

  group('the edl:// split', () {
    test('a DASH video\'s edl string is its video and audio URLs', () {
      expect(TvExoPlayer.splitEdl(exoEdl(exoVideoUrl, exoAudioUrl)), (
        exoVideoUrl,
        exoAudioUrl,
      ));
    });

    test('lengths are in bytes, so a local file with a non-ASCII path '
        'splits right', () {
      const video = '/storage/emulated/0/下载/视频.m4s';
      const audio = '/storage/emulated/0/下载/音频.m4s';
      final uri =
          'edl://!no_chapters;%${utf8Length(video)}%$video;'
          '!new_stream;!no_chapters;%${utf8Length(audio)}%$audio';
      expect(TvExoPlayer.splitEdl(uri), (video, audio));
    });

    test('a URL with ; and % in its query survives', () {
      const video = 'https://cdn/v.m4s?a=1;b=%25;c=2';
      const audio = 'https://cdn/a.m4s?x=%3B';
      expect(TvExoPlayer.splitEdl(exoEdl(video, audio)), (video, audio));
    });

    test('anything else is one URL with no audio', () {
      expect(TvExoPlayer.splitEdl(exoVideoUrl), (exoVideoUrl, null));
      expect(TvExoPlayer.splitEdl('https://live/room.flv'), (
        'https://live/room.flv',
        null,
      ));
      expect(TvExoPlayer.splitEdl('edl://!no_chapters;'), (
        'edl://!no_chapters;',
        null,
      ));
    });

    test('a malformed edl:// is one URL, not a throw (M19.16)', () {
      for (final uri in [
        'edl://%12',
        'edl://%x1%https://cdn/v',
        'edl://%-1%https://cdn/v',
        'edl://%99%https://cdn/v',
        'edl://!no_chapters;%5',
      ]) {
        expect(TvExoPlayer.splitEdl(uri), (uri, null), reason: uri);
      }
    });

    test('an old multi-part video (durl) plays its first part, never a '
        'second part as audio', () {
      const parts = ['https://cdn/1.flv?e=1', 'https://cdn/2.flv?e=1'];
      final uri = StringBuffer('edl://!no_chapters;');
      for (final p in parts) {
        uri.write('%${p.length}%$p,length=360.5;');
      }
      expect(TvExoPlayer.splitEdl(uri.toString()), (parts.first, null));
    });

    test(
      'the open sends the two URLs, and HLS only for an .m3u8 path',
      () async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(Media(exoEdl(exoVideoUrl, exoAudioUrl)));
        expect(bridge.lastOpen['video'], exoVideoUrl);
        expect(bridge.lastOpen['audio'], exoAudioUrl);
        expect(bridge.lastOpen['hls'], isFalse);
        await player.dispose();
      },
    );
  });

  group('states and streams', () {
    test('an open sends 音量均衡 first, then the open with the buffer, '
        'headers, start and gen', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      player.setMediaHeader(
        userAgent: 'UA',
        referer: 'https://www.bilibili.com',
        headers: {'Cookie': 'x'},
      );
      bridge.calls.clear();
      await player.open(
        Media(exoEdl(exoVideoUrl, exoAudioUrl), start: const Duration(seconds: 42)),
        play: false,
      );
      expect(bridge.methods, ['setNormalization', 'open']);
      expect(bridge.argsOf('setNormalization'), {'mode': 'off'});
      final open = bridge.lastOpen;
      expect(open['startMs'], 42000);
      expect(open['play'], isFalse);
      expect(open['live'], isFalse);
      expect(open['gen'], isA<int>());
      expect(open['headers'], {
        'Cookie': 'x',
        'User-Agent': 'UA',
        'Referer': 'https://www.bilibili.com',
      });
      // 缓冲大小 100 MB and 缓冲时长 180 s, the TV's defaults.
      expect(open['bufferBytes'], 100 * 1024 * 1024);
      expect(open['bufferMs'], 180000);
      expect(open['maxPixels'], 0);
      expect(open['tryAnyway'], isFalse);
      expect(player.state.position, const Duration(seconds: 42));
      await player.dispose();
    });

    test('an open reads as buffering at once, and playing once asked to '
        'play, as mpv\'s properties do', () async {
      ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      expect(player.state.buffering, isTrue);
      expect(player.state.playing, isTrue);
      expect(player.getProperty('demuxer-cache-idle'), 'no');
      await player.open(const Media('https://cdn/other.m4s'), play: false);
      expect(player.state.playing, isFalse);
      await player.dispose();
    });

    test(
      'the bridge\'s states become playing, buffering and completed',
      () async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final playing = <bool>[];
        final completed = <bool>[];
        final subs = [
          player.stream.playing.listen(playing.add),
          player.stream.completed.listen(completed.add),
        ];
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        expect(player.state.playing, isTrue);
        expect(player.state.buffering, isFalse);
        await bridge.state(exoBuffering, loading: true);
        expect(player.state.buffering, isTrue);
        expect(player.getProperty('demuxer-cache-idle'), 'no');
        await bridge.state(exoReady);
        expect(player.getProperty('demuxer-cache-idle'), 'yes');
        await bridge.state(exoEnded);
        expect(player.state.completed, isTrue);
        expect(player.state.playing, isFalse);
        await bridge.state(exoIdle, play: false);
        expect(player.state.playing, isFalse);
        expect(player.state.buffering, isFalse);
        await pumpEventQueue();
        expect(playing, [true, false]);
        expect(completed, [true, false]);
        for (final s in subs) {
          await s.cancel();
        }
        await player.dispose();
      },
    );

    test('pause and play report at once and then tell the bridge', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      bridge.calls.clear();
      await player.playOrPause();
      expect(player.state.playing, isFalse);
      await player.playOrPause();
      expect(player.state.playing, isTrue);
      expect(bridge.methods, ['pause', 'play']);
      await player.dispose();
    });

    test(
      'an event from an earlier open or an earlier player is dropped',
      () async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(const Media(exoVideoUrl));
        final first = bridge.lastOpen['gen'] as int;
        await player.open(const Media('https://cdn/next.m4s'));
        await bridge.send('position', {
          'pos': 99000,
          'buf': 99000,
          'dur': 100000,
        }, gen: first);
        await bridge.send('error', {'kind': 'decoder'}, gen: first);
        expect(player.state.position, Duration.zero);
        expect(player.failed.value, isNull);
        await player.dispose();
      },
    );

    test('positions give the position, buffer and length; a live room has '
        'no length', () async {
      final bridge = ExoBridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(exoVideoUrl));
      await bridge.send('position', {'pos': 1500, 'buf': 9000, 'dur': 300000});
      expect(player.state.position, const Duration(milliseconds: 1500));
      expect(player.state.buffer, const Duration(seconds: 9));
      expect(player.state.duration, const Duration(minutes: 5));
      // Media3 reports no length until it knows one; the last one stays.
      await bridge.send('position', {'pos': 1600, 'buf': 9000, 'dur': 0});
      expect(player.state.duration, const Duration(minutes: 5));

      live = true;
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.send('position', {'pos': 8000, 'buf': 12000, 'dur': 30000});
      expect(player.state.duration, Duration.zero);
      expect(player.state.position, const Duration(seconds: 8));
      await player.dispose();
    });

    test('formats fill the size, tracks, HDR and 播放信息\'s facts', () async {
      final bridge = ExoBridge();
      var cid = 1;
      final player = await TvExoPlayer.create(
        isLive: () => false,
        content: () => cid,
      );
      await player.open(const Media(exoVideoUrl));
      await bridge.send('videoSize', {'w': 3840, 'h': 2160});
      await bridge.send('videoFormat', {
        'mime': 'video/hevc',
        'codecs': 'hvc1.2.4.L153.90',
        'decoder': 'c2.mtk.hevc.decoder',
        'width': 3840,
        'height': 2160,
        'frameRate': 59.94,
        'hdr': 'hdr10',
      });
      await bridge.send('audioFormat', {
        'mime': 'audio/mp4a-latm',
        'codecs': 'mp4a.40.2',
        'decoder': 'c2.android.aac.decoder',
        'sampleRate': 48000,
        'channels': 2,
      });
      await bridge.send('firstFrame', {'ms': 640});
      await bridge.send('dropped', {'count': 3});
      await bridge.send('frameRate', {'fps': 59.9});

      expect(player.state.width, 3840);
      expect(player.state.height, 2160);
      expect(player.videoSize.value, const Size(3840, 2160));
      expect(player.state.videoParams.primaries, 'bt.2020');
      expect(player.state.videoParams.gamma, 'pq');
      expect(player.state.track.video.codec, 'hvc1.2.4.L153.90');
      expect(player.state.track.video.decoder, 'c2.mtk.hevc.decoder');
      expect(player.state.track.audio.channelscount, 2);
      expect(player.state.audioParams.sampleRate, 48000);
      expect(player.getProperty('hwdec-current'), 'c2.mtk.hevc.decoder');

      final facts = player.facts;
      expect(facts.hdr, 'hdr10');
      expect(facts.frameRate, 59.94);
      expect(facts.measuredFps, 59.9);
      expect(facts.firstFrameMs, 640);
      expect(facts.dropped, 3);
      expect(facts.host, 'upos-sz-mirrorcos.bilivideo.com');
      expect(facts.audioPassthrough, isFalse);
      await expectLater(
        player.videoController.waitUntilFirstFrameRendered,
        completes,
      );

      // A later first frame (after a seek) doesn't replace the open's.
      await bridge.send('firstFrame', {'ms': 90});
      expect(facts.firstFrameMs, 640);
      // A new media clears them.
      cid = 2;
      await player.open(const Media('https://cdn/next.m4s'));
      expect(facts.videoDecoder, isNull);
      expect(facts.firstFrameMs, isNull);
      expect(player.videoSize.value, isNull);
      await player.dispose();
    });

    test('an encoded track with no decoder passes through', () {
      final facts = TvExoFacts()
        ..setAudio({'mime': 'audio/eac3-joc', 'channels': 6});
      expect(facts.audioPassthrough, isTrue);
      facts.setAudio({'mime': 'audio/flac', 'channels': 2});
      expect(facts.audioPassthrough, isFalse);
      facts.dispose();
    });

    test('the decoder is the one the bridge names, kept over a reused codec '
        'and gone with a released one (V22, R39, M19.14)', () {
      final facts = TvExoFacts()
        ..setAudio({'mime': 'audio/eac3', 'decoder': 'c2.dolby.eac3.decoder'});
      expect(facts.audioPassthrough, isFalse);
      // The codec released for passthrough: no name, not the last one.
      facts.setAudio({'mime': 'audio/eac3'});
      expect(facts.audioPassthrough, isTrue);
      facts
        ..setVideo({'mime': 'video/hevc', 'decoder': 'c2.mtk.hevc.decoder'})
        ..setVideo({'mime': 'video/hevc'});
      expect(facts.videoDecoder, isNull);
      facts.dispose();

      // The bridge keeps a name across opens and clears it on its release:
      // Media3 sends no decoder-initialized event for a reused codec.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      final open = kotlin.substring(
        kotlin.indexOf('        begin()\n'),
        kotlin.indexOf('// 听视频\'s switch lasts until the page\'s next open'),
      );
      expect(open, isNot(contains('Decoder = null')));
      for (final kind in ['Video', 'Audio']) {
        final lower = kind.toLowerCase();
        final released = kotlin.substring(
          kotlin.indexOf('override fun on${kind}DecoderReleased('),
        );
        expect(
          released.substring(0, released.indexOf('}')),
          allOf(
            contains(
              '${lower}Decoder = TvExoRules.afterRelease(${lower}Decoder, '
              'decoderName)',
            ),
            contains('send${kind}Format()'),
          ),
        );
      }
      // A released player's decoders go with it: their released events
      // don't reach the listener it takes off first, so the next player
      // would show the last one's names (V22, 2026-12-04).
      final release = kotlin.substring(
        kotlin.indexOf('fun release() {'),
        kotlin.indexOf('class RangeZeroDataSource('),
      );
      expect(
        release,
        allOf(contains('videoDecoder = null'), contains('audioDecoder = null')),
      );
    });

    test('a live room\'s pause and play reach 直播加速 (M27.6)', () {
      // What it does with them is TvLiveAccelTest's.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      final open = kotlin.substring(
        kotlin.indexOf('fun open(o: Open, begin: () -> Unit) {'),
        kotlin.indexOf('fun play() {'),
      );
      // An open may change nothing for the listener below, and its session
      // is new.
      expect(
        open.substring(open.indexOf('p.playWhenReady = o.play')),
        contains('if (live) TvRipperBridge.livePlaying(o.play)'),
      );
      final change = kotlin.substring(
        kotlin.indexOf('override fun onPlayWhenReadyChanged('),
        kotlin.indexOf('override fun onIsPlayingChanged('),
      );
      expect(
        change,
        allOf(
          contains('if (live) TvRipperBridge.livePlaying(playWhenReady)'),
          contains('sendState()'),
        ),
      );
    });

    test('the measured frame rate is counted at one speed and divided by it '
        '(V20, M19.14)', () {
      // At 2× the decoder puts out twice the frames each second. The rule is
      // TvExoRulesTest's; this keeps the bridge using it.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      final measure = kotlin.substring(
        kotlin.indexOf('private fun measureFrameRate() {'),
        kotlin.indexOf('private fun sendState() {'),
      );
      expect(measure, contains('speed != rateSpeed'));
      expect(
        measure,
        contains(
          'TvExoRules.contentFps(frames - rateFrames, now - rateAt, speed)',
        ),
      );
    });

    test('Dolby Vision and HLG read as mpv would name them', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.send('videoSize', {'w': 3840, 'h': 2160});
      await bridge.send('videoFormat', {'hdr': 'dolbyVision', 'profile': 8});
      expect(player.state.videoParams.gamma, 'dolbyvision');
      expect(player.facts.dolbyVisionProfile, 8);
      await bridge.send('videoFormat', {'hdr': 'hlg'});
      expect(player.state.videoParams.gamma, 'hlg');
      await bridge.send('videoFormat', {'hdr': 'sdr'});
      expect(player.state.videoParams.primaries, isNull);
      expect(player.state.videoParams.gamma, isNull);
      await player.dispose();
    });

    test(
      'volume is mpv\'s cubic curve as a linear gain, capped at 100 %',
      () async {
        expect(TvExoPlayer.linearVolume(100), 1.0);
        expect(TvExoPlayer.linearVolume(50), closeTo(0.125, 1e-9));
        expect(TvExoPlayer.linearVolume(0), 0.0);
        expect(TvExoPlayer.linearVolume(300), 1.0);

        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.setVolume(50);
        expect(bridge.argsOf('setVolume'), {'volume': 0.125});
        expect(player.getProperty('volume'), '50.000000');
        await player.setRate(1.5);
        expect(bridge.argsOf('setRate'), {'rate': 1.5});
        await player.dispose();
      },
    );

    // M20.17: 杜比全景声 goes to the output undecoded, and nothing decodes it.
    test('a refused 倍速 is taken back with a reason, on the page too', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final toasts = <String>[];
      TvExoPlayer.rateToast = toasts.add;
      final page = _SpeedController(player);
      addTearDown(() {
        TvExoPlayer.rateToast = (_) {};
        TvExoPlayer.ratePage = () => null;
      });
      await player.open(const Media('https://example.com/video.m4s'));
      Future<void> refuse(double asked) =>
          bridge.send('rateRefused', {'asked': asked, 'rate': 1.0});

      // No page: a player on its own.
      TvExoPlayer.ratePage = () => null;
      await player.setRate(1.5);
      await refuse(1.5);
      expect(player.state.rate, 1.0);
      expect(toasts.single, contains('不能变速'));

      // The page shows 1x again, and 长按倍速 ends with it.
      TvExoPlayer.ratePage = () => page;
      page.longPressStatus.value = true;
      await page.setPlaybackSpeed(3);
      await refuse(3);
      await pumpEventQueue();
      expect(player.state.rate, 1.0);
      expect(page.playbackSpeed, 1.0);
      expect(page.lastPlaybackSpeed, 1.0);
      expect(page.longPressStatus.value, isFalse);
      expect(bridge.argsOf('setRate'), {'rate': 1.0});
      expect(toasts, hasLength(2));

      // The answer to a pick that another one replaced.
      await player.setRate(1.25);
      await refuse(2);
      expect(player.state.rate, 1.25);
      expect(toasts, hasLength(2));
      await player.dispose();
    });

    test('听视频 turns the video track off and on; mpv\'s other properties '
        'and commands do nothing', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      bridge.calls.clear();
      player
        ..setProperty('file-local-options/vid', 'no')
        ..setProperty('file-local-options/vid', 'auto')
        ..setProperty('af', 'lavfi=[loudnorm]')
        ..setOption('cache', 'yes');
      await player.command(['change-list', 'glsl-shaders', 'clr', '']);
      await pumpEventQueue();
      expect(bridge.methods, ['setVideoEnabled', 'setVideoEnabled']);
      expect([for (final c in bridge.calls) c.arguments], [false, true]);
      expect(await player.screenshot(), isNull);
      await player.dispose();
    });

    test('seeking: none in a live room, and a Hi-Res FLAC retry opens short '
        'of the end', () async {
      expect(
        TvExoPlayer.guardSeek(
          const Duration(seconds: 299),
          length: const Duration(seconds: 300),
          audioMime: 'audio/flac',
        ),
        const Duration(seconds: 297),
      );
      expect(
        TvExoPlayer.guardSeek(
          const Duration(seconds: 299),
          length: const Duration(seconds: 300),
          audioMime: 'audio/mp4a-latm',
        ),
        const Duration(seconds: 299),
      );
      expect(
        TvExoPlayer.guardSeek(
          const Duration(seconds: 2),
          length: const Duration(seconds: 1),
          audioMime: 'audio/flac',
        ),
        Duration.zero,
      );
      expect(
        TvExoPlayer.guardSeek(
          const Duration(seconds: -1),
          length: Duration.zero,
          audioMime: null,
        ),
        Duration.zero,
      );

      final bridge = ExoBridge();
      var live = true;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media('https://live/room.m3u8'));
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 10));
      expect(bridge.methods, isEmpty);
      live = false;
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoEnded);
      expect(player.state.completed, isTrue);
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 10));
      expect(bridge.argsOf('seek'), {'ms': 10000});
      expect(player.state.completed, isFalse);
      await player.dispose();
    });

    test('a seek into a Hi-Res video\'s last 3 s ends it, so a 片尾 set to '
        '总是跳过 skips once (M19.16, lead 2)', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.send('audioFormat', {'mime': 'audio/flac', 'channels': 2});
      await bridge.send('position', {
        'pos': 100000,
        'buf': 120000,
        'dur': 300000,
      });
      await bridge.state(exoReady);
      final completed = <bool>[];
      final sub = player.stream.completed.listen(completed.add);
      // Kept, since the events take their gen from the last open.
      var mark = bridge.calls.length;
      List<String> since() => bridge.methods.sublist(mark);

      await player.seek(const Duration(seconds: 298));
      await pumpEventQueue();
      // Media3 would fail a seek there, and landing 3 s short sat inside
      // the segment, which skipped again each second.
      expect(since(), ['pause']);
      expect(player.state.completed, isTrue);
      expect(player.state.playing, isFalse);
      expect(player.state.position, const Duration(seconds: 300));
      expect(completed, [true]);

      // Media3, paused where it was, reports on; the video stays ended.
      await bridge.state(exoReady, play: false);
      await bridge.send('position', {
        'pos': 100500,
        'buf': 120000,
        'dur': 300000,
      });
      expect(player.state.completed, isTrue);
      expect(player.state.position, const Duration(seconds: 300));

      // A seek back plays on from there, as after any end.
      await player.seek(const Duration(seconds: 10));
      expect(bridge.argsOf('seek'), {'ms': 10000});
      expect(player.state.completed, isFalse);
      await bridge.send('position', {
        'pos': 10000,
        'buf': 20000,
        'dur': 300000,
      });
      expect(player.state.position, const Duration(seconds: 10));

      // Play after a tail end restarts the video.
      await player.seek(const Duration(seconds: 299));
      expect(player.state.completed, isTrue);
      mark = bridge.calls.length;
      await player.play();
      expect(since(), ['seek', 'play']);
      expect(bridge.argsOf('seek'), {'ms': 0});
      expect(player.state.completed, isFalse);

      // A new open isn't ended by the last one's tail.
      await player.seek(const Duration(seconds: 299));
      await player.open(const Media(exoVideoUrl));
      await bridge.send('position', {'pos': 0, 'buf': 5000, 'dur': 300000});
      expect(player.state.position, Duration.zero);

      // Other audio seeks there as asked.
      await bridge.send('audioFormat', {'mime': 'audio/mp4a-latm'});
      await player.seek(const Duration(seconds: 298));
      expect(bridge.argsOf('seek'), {'ms': 298000});
      await sub.cancel();
      await player.dispose();
    });
  });

  group('live rooms', () {
    test('ExoPlayer\'s open no longer carries liveAccel or liveHosts '
        '(moved to RipperPlayer.openLive in M18.6)', () async {
      final bridge = ExoBridge();
      var live = true;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media('http://127.0.0.1:1/tok/live/index.m3u8'));
      expect(bridge.lastOpen.containsKey('liveAccel'), isFalse);
      expect(bridge.lastOpen.containsKey('liveHosts'), isFalse);
      expect(bridge.lastOpen['live'], isTrue);

      live = false;
      await player.open(const Media('https://cdn/v.m4s'));
      expect(bridge.lastOpen.containsKey('liveAccel'), isFalse);
      expect(bridge.lastOpen.containsKey('liveHosts'), isFalse);
      await player.dispose();
    });

    testWidgets('a live room reconnects 5 times, every 4 s, from the live '
        'edge, without upstream\'s endless retry, then fails', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      final errors = exoErrors(player);
      await player.open(const Media('https://live/room.m3u8?k=1'));
      await bridge.state(exoReady);
      await bridge.send('position', {'pos': 50000, 'buf': 52000, 'dur': 0});
      for (var i = 0; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 404);
        expect(player.state.buffering, isTrue);
        await tester.pump(const Duration(seconds: 4));
        expect(bridge.opens, hasLength(i + 2));
        expect(bridge.lastOpen['startMs'], 0);
        expect(bridge.lastOpen['live'], isTrue);
      }
      await bridge.error('http', recoverable: true, status: 404);
      expect(player.failed.value, '直播连接失败（HTTP 404），已重试 5 次');
      await tester.pump();
      expect(errors.where(exoUpstreamRetries), isEmpty);
      expect(errors.where((e) => e.startsWith('Failed to open')), isEmpty);
      await player.dispose();
    });

    testWidgets('a live room that falls out of its window rejoins at once, '
        'and the budget still holds', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(exoReady);
      for (var i = 0; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.error('behindLiveWindow', recoverable: true);
        // Not the 4 s of other live failures.
        await tester.pump(const Duration(milliseconds: 1));
        expect(bridge.opens, hasLength(i + 2));
        expect(bridge.lastOpen['startMs'], 0);
      }
      await bridge.error('behindLiveWindow', recoverable: true);
      expect(
        player.failed.value,
        '直播连接失败（behindLiveWindow），已重试 ${TvExoPlayer.liveAttempts} 次',
      );
      await player.dispose();
    });

    testWidgets('a live stream that ends reconnects after 1 s, and not '
        'completed', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(exoReady);
      await bridge.state(exoEnded);
      expect(player.state.completed, isFalse);
      expect(player.state.buffering, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(bridge.opens, hasLength(2));
      // Each end that never plays again spends one try.
      for (var i = 1; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.state(exoEnded);
        await tester.pump(const Duration(seconds: 1));
      }
      await bridge.state(exoEnded);
      expect(player.failed.value, '直播已断开，重连失败');
      await player.dispose();
    });

    testWidgets('a live end reported twice still gets five reconnects '
        '(V5, M19.13)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(exoReady);
      // The bridge reports the end from both the state change and the
      // isPlaying change.
      for (var i = 0; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.state(exoEnded);
        await bridge.state(exoEnded);
        expect(player.failed.value, isNull, reason: 'end ${i + 1}');
        await tester.pump(const Duration(seconds: 1));
        expect(bridge.opens, hasLength(i + 2));
      }
      await bridge.state(exoEnded);
      expect(player.failed.value, '直播已断开，重连失败');
      await player.dispose();
    });

    test('a live room\'s buffer is 直播缓冲大小, or twice 缓冲大小 when it\'s 0, '
        'and 直播缓冲时长 with 0 for no limit', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.flv'));
      expect(bridge.lastOpen['bufferBytes'], 64 * 1024 * 1024);
      expect(bridge.lastOpen['bufferMs'], 0);
      expect(bridge.argsOf('setNormalization'), {'mode': 'off'});
      await GStorage.setting.putAll({
        SettingBoxKey.liveBufferSize: 0.0,
        SettingBoxKey.liveBufferSec: 20.0,
      });
      await player.open(const Media('https://live/room2.flv'));
      expect(bridge.lastOpen['bufferBytes'], 200 * 1024 * 1024);
      expect(bridge.lastOpen['bufferMs'], 20000);
      expect(bridge.lastOpen['hls'], isFalse);
      await player.dispose();
    });
  });

  group('playback state (M19.8)', () {
    testWidgets('Play after the end restarts the video, and a seek after '
        'the end stays paused (F12)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.state(exoEnded);
      expect(player.state.completed, isTrue);
      expect(player.state.playing, isFalse);
      // As mpv's keep-open: paused at the end.
      expect(bridge.methods.last, 'pause');

      var mark = bridge.calls.length;
      await player.seek(const Duration(seconds: 30));
      expect(player.state.completed, isFalse);
      expect(player.state.playing, isFalse);
      expect(bridge.methods.sublist(mark), ['seek']);
      await bridge.state(exoReady, play: false);
      expect(player.state.playing, isFalse);

      // The end again, then Play (upstream's toggle).
      await bridge.state(exoEnded, play: false);
      expect(player.state.completed, isTrue);
      mark = bridge.calls.length;
      await player.playOrPause();
      expect(bridge.methods.sublist(mark), ['seek', 'play']);
      expect(bridge.argsOf('seek'), {'ms': 0});
      expect(player.state.completed, isFalse);
      expect(player.state.playing, isTrue);
      await player.dispose();
    });

    testWidgets('a live room that ends isn\'t paused or sought (F12)', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(exoReady);
      final mark = bridge.calls.length;
      await bridge.state(exoEnded);
      expect(bridge.methods.sublist(mark), isNot(contains('pause')));
      await tester.pump(const Duration(seconds: 2));
      // It reconnects, as before.
      expect(bridge.methods.sublist(mark), contains('open'));
      await player.dispose();
    });

    // Real async, as the other tests of media_kit's streams: they close on
    // dispose, which a widget test's fake clock never lets finish.
    test('an open from upstream\'s setDataSource while buffering says so '
        'again; upstream\'s retry doesn\'t (V17)', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final seen = <bool>[];
      final sub = player.stream.buffering.listen(seen.add);
      await player.open(const Media(exoVideoUrl), play: false);
      await bridge.state(exoReady);
      await bridge.state(exoBuffering);
      await pumpEventQueue();
      expect(seen, [true, false, true]);

      // A quality change during the stall.
      seen.clear();
      await player.open(const Media('https://cdn/720p.m4s'), play: false);
      await pumpEventQueue();
      expect(seen, [false, true]);
      expect(player.state.buffering, isTrue);

      // Upstream's refreshPlayer (play: true) keeps its own flag.
      seen.clear();
      await player.open(const Media('https://cdn/720p.m4s'));
      await pumpEventQueue();
      expect(seen, isEmpty);
      await sub.cancel();
      await player.dispose();
    });

    testWidgets('the bridge\'s tracks are listed, so 听视频 off re-enables the '
        'picture instead of reloading (V26)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      // media_kit's default: only `auto` and `no`, which upstream reloads on.
      expect(player.state.tracks.video, hasLength(2));
      await bridge.send('tracks', {
        'videoTracks': 1,
        'videoSelected': true,
        'audioTracks': 1,
        'audioSelected': 1,
      });
      expect(player.state.tracks.video.map((t) => t.id), ['auto', 'no', '1']);
      expect(player.state.tracks.audio.map((t) => t.id), ['auto', 'no', '1']);
      // 听视频 on, then off: the picture comes back on the same open.
      player.setProperty('file-local-options/vid', 'no');
      await bridge.send('tracks', {
        'videoTracks': 1,
        'videoSelected': false,
        'audioTracks': 1,
        'audioSelected': 1,
      });
      expect(player.state.tracks.video, hasLength(3));
      player.setProperty('file-local-options/vid', 'auto');
      await tester.pump();
      expect(
        [
          for (final c in bridge.calls)
            if (c.method == 'setVideoEnabled') c.arguments,
        ],
        [false, true],
      );
      expect(bridge.opens, hasLength(1));

      // An audio-only open (听视频 from the start) lists none, so turning it
      // off reloads, which fetches the picture.
      await player.open(const Media('https://cdn/audio.m4a'));
      expect(player.state.tracks.video, hasLength(2));
      await bridge.send('tracks', {
        'videoTracks': 0,
        'videoSelected': false,
        'audioTracks': 1,
        'audioSelected': 1,
      });
      expect(player.state.tracks.video, hasLength(2));
      await player.dispose();
    });

    testWidgets('a pause during the open\'s round trip opens paused; a newer '
        'open or a dispose sends none (V6)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var gate = Completer<void>();
      bridge.hold = (call) async {
        if (call.method == 'setNormalization') await gate.future;
      };
      final opening = player.open(const Media(exoVideoUrl));
      await tester.pump();
      await player.pause();
      gate.complete();
      await opening;
      expect(bridge.lastOpen['play'], isFalse);

      // A newer open while the first waits: only the newer one is sent.
      gate = Completer<void>();
      final first = player.open(const Media('https://cdn/a.m4s'));
      await tester.pump();
      bridge.hold = null;
      await player.open(const Media('https://cdn/b.m4s'));
      gate.complete();
      await first;
      final videos = [for (final o in bridge.opens) o['video']];
      expect(videos, [exoVideoUrl, 'https://cdn/b.m4s']);
      expect(bridge.lastOpen['gen'], isNot(bridge.opens.first['gen']));

      // A dispose while an open waits: no open to the released bridge, and
      // no failure on the closed streams.
      gate = Completer<void>();
      bridge
        ..hold = (call) async {
          if (call.method == 'setNormalization') await gate.future;
        }
        ..failOpen = true;
      final last = player.open(const Media('https://cdn/c.m4s'));
      await tester.pump();
      await player.dispose();
      gate.complete();
      await last;
      expect(bridge.opens, hasLength(2));
    });

    testWidgets('Select after an open the bridge refused reopens, and shows '
        'its own reason, not an earlier media\'s (N10)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          fetched++;
        },
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(exoVideoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, '视频链接打开失败（HTTP 403），已停止播放');

      bridge.failOpen = true;
      await player.open(const Media('https://cdn/next.m4s'));
      expect(player.failed.value, 'ExoPlayer 启动失败（no surface），已停止播放');
      bridge.failOpen = false;
      // Upstream's autoplay, or Select.
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], 'https://cdn/next.m4s');
      await player.dispose();
    });

    testWidgets('a permanent IO error ends at once, with no retry (N6)', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      // The bridge sends these as `io`, not recoverable.
      await bridge.error('io', code: 'ERROR_CODE_IO_FILE_NOT_FOUND');
      expect(
        player.failed.value,
        '视频链接打开失败（ERROR_CODE_IO_FILE_NOT_FOUND），已停止播放',
      );
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(1));
      await player.dispose();
    });

    testWidgets('a video\'s retry after a live room flipped the flag reopens '
        'it as a video (V31)', (tester) async {
      final bridge = ExoBridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.error('network', recoverable: true);
      // A live room opens over the video page meanwhile.
      live = true;
      await tester.pump(const Duration(seconds: 10));
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['live'], isFalse);
      expect(player.isLive, isFalse);
      // The next open from a page reads it.
      await player.open(const Media('https://live/room.m3u8'));
      expect(bridge.lastOpen['live'], isTrue);
      await player.dispose();
    });

    test(
      'a subtitle download gives up on a body that never ends (N20)',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((request) {
          final path = request.uri.path;
          if (path == '/whole.vtt') {
            request.response.write('WEBVTT\n');
            unawaited(request.response.close());
            return;
          }
          if (path == '/missing.vtt') {
            request.response
              ..statusCode = HttpStatus.notFound
              ..write('not here');
            unawaited(request.response.close());
            return;
          }
          // Headers and the start of a body, then nothing more.
          request.response
            ..contentLength = 1 << 20
            ..write('WEBVTT\n');
          unawaited(request.response.flush());
        });
        final saved = TvExoPlayer.subtitleTimeout;
        TvExoPlayer.subtitleTimeout = const Duration(milliseconds: 300);
        addTearDown(() => TvExoPlayer.subtitleTimeout = saved);
        final base = 'http://${server.address.host}:${server.port}';
        // A real client: the test binding's answers every request with 400.
        await HttpOverrides.runWithHttpOverrides(() async {
          final watch = Stopwatch()..start();
          expect(await TvExoPlayer.loadSubtitle('$base/stalls.vtt'), isNull);
          expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
          expect(await TvExoPlayer.loadSubtitle('$base/missing.vtt'), isNull);
          expect(
            await TvExoPlayer.loadSubtitle('$base/whole.vtt'),
            'WEBVTT\n',
          );
        }, _RealHttp());
      },
    );

    test('the bridge keeps no decoder on a detached surface unless Dart '
        'asks (a phone, M20.5), and gives each player its own audio '
        'processors (V27, V25)', () {
      // Media3's renderer and player need Android; the device check is the
      // record. This keeps the two overrides from going missing.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      final renderer = kotlin.substring(
        kotlin.indexOf('private inner class PlaneVideoRenderer('),
      );
      expect(
        renderer.substring(0, renderer.indexOf('override fun supportsFormat')),
        contains(
          'override fun shouldUseDetachedSurface(codecInfo: MediaCodecInfo): '
          'Boolean =\n            (keepDecoder && '
          'super.shouldUseDetachedSurface(codecInfo))',
        ),
      );
      expect(kotlin, contains('private var keepDecoder = false'));
      expect(
        kotlin,
        contains(
          'fun create(keepDecoder: Boolean) {\n'
          '        this.keepDecoder = keepDecoder\n'
          '        release()',
        ),
      );
      expect(
        File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoPlayer.kt',
        ).readAsStringSync(),
        contains(
          'engine.create(keepDecoder = call.argument<Boolean>("keepDecoder") '
          '?: false)',
        ),
      );
      final create = kotlin.substring(
        kotlin.indexOf('fun create(keepDecoder: Boolean) {'),
        kotlin.indexOf('val load = TvExoLoadControl()'),
      );
      expect(
        create,
        contains(
          'val l = TvExoLoudnessProcessor().also { it.current = '
          'loudness.current }',
        ),
      );
      expect(
        create,
        contains(
          'val d = TvExoDynamicNormalizer().also { it.current = '
          'dynamic.current }',
        ),
      );
      expect(create, contains('TvExoSpeedChain(l, d)'));
    });
  });

  group('dispose', () {
    test('a disposed player answers nothing and sends nothing', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      final gen = bridge.lastOpen['gen'] as int;
      await player.dispose();
      expect(bridge.methods.last, 'dispose');
      bridge.calls.clear();
      await bridge.send('position', {
        'pos': 9000,
        'buf': 9000,
        'dur': 300000,
      }, gen: gen);
      expect(player.state.position, Duration.zero);
      expect(bridge.methods, isEmpty);
      expect(
        () => player.open(const Media(exoVideoUrl)),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('a dev build\'s notes (M20.10, M20.11)', () {
    late List<String> lines;

    setUp(() {
      lines = [];
      final print = debugPrint;
      final log = TvExoPlayer.log;
      debugPrint = (message, {wrapWidth}) => lines.add('$message');
      // As in a release-mode build, where the player's own log is off.
      TvExoPlayer.log = false;
      TvPlatform.setDevBuildForTesting(true);
      addTearDown(() {
        debugPrint = print;
        TvExoPlayer.log = log;
        TvPlatform.setDevBuildForTesting(false);
      });
    });

    /// A video paused at 131,450 ms.
    Future<TvExoPlayer> paused(ExoBridge bridge) async {
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(
        Media(
          exoEdl(exoVideoUrl, exoAudioUrl),
          extras: const {TvExoNormalization.loudnessKey: '-17.5'},
        ),
      );
      await bridge.state(exoReady, play: false);
      await bridge.send('position', {
        'pos': 131450,
        'buf': 140000,
        'dur': 300000,
      });
      return player;
    }

    test('an open says 音量均衡\'s setting, the measured loudness and the '
        'gain sent', () async {
      await GStorage.setting.put(
        SettingBoxKey.audioNormalization,
        TvExoNormalization.standard,
      );
      final bridge = ExoBridge();
      final player = await paused(bridge);
      final gen = bridge.lastOpen['gen'];
      expect(lines, [
        '[TvExoPlayer] m2011 open gen=$gen live=false '
            'setting=标准 (-14 LUFS) measured=-17.5 sent=loudness gainDb=3.5 '
            'ceilingDb=-1.0',
      ]);
      lines.clear();
      await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
      await player.applyNormalization();
      expect(lines, [
        '[TvExoPlayer] m2011 change live=false setting=关闭 measured=-17.5 '
            'sent=off gainDb=none ceilingDb=none',
      ]);
      await player.dispose();
    });

    test('a seek says who asked for it, and from where', () async {
      final bridge = ExoBridge();
      final player = await paused(bridge);
      lines.clear();
      Future<void> doubleTap() => player.seek(const Duration(seconds: 60));
      await doubleTap();
      expect(
        lines.single,
        startsWith(
          '[TvExoPlayer] m2010 seek asked to=60000 at=131450 playing=false '
          'buffering=false by=',
        ),
      );
      expect(lines.single, isNot(contains('TvExoPlayer.seek')));
      expect(lines.single, isNot(contains('TvExoNotes')));
      expect(bridge.argsOf('seek'), {'ms': 60000});
      await player.dispose();
    });

    test('the callers are read from a release-mode trace', () {
      final trace = StackTrace.fromString(
        '#0      TvExoPlayer.seek.<anonymous closure> '
        '(package:PiliPlus/tv/tv_exo_player.dart:1231:33)\n'
        '#1      TvExoNotes.note (package:PiliPlus/tv/tv_exo_notes.dart:29:9)\n'
        '#2      TvExoPlayer.seek '
        '(package:PiliPlus/tv/tv_exo_player.dart:1228:16)\n'
        '#3      PlPlayerController.seekTo '
        '(package:PiliPlus/plugin/pl_player/controller.dart:1255:11)\n'
        '<asynchronous suspension>\n'
        '#4      _rootRunUnary (dart:async/zone.dart:1538:47)\n'
        '#5      GestureRecognizer.invokeCallback '
        '(package:flutter/src/gestures/recognizer.dart:345:24)\n'
        '#6      _View.build.<anonymous closure> '
        '(package:PiliPlus/a.dart:7:3)\n',
      );
      expect(
        TvExoNotes.callers(trace, callee: 'TvExoPlayer.seek'),
        'PlPlayerController.seekTo < _View.build()',
      );
      expect(
        TvExoNotes.callers(trace, callee: 'TvExoPlayer.seek', take: 1),
        'PlPlayerController.seekTo',
      );
      // Symbols split off: addresses only.
      expect(
        TvExoNotes.callers(
          StackTrace.fromString('    #00 abs 0000 virt 0001 _kDartIsolate+0x1'),
          callee: 'TvExoPlayer.seek',
        ),
        'unknown',
      );
    });

    test('the system\'s media controls say what they ask and what they were '
        'told, and still reach upstream\'s handler', () async {
      final asked = <String>[];
      // fastForward and rewind go by the config, which only `init` sets, and
      // it runs once. The intervals are the app's (`initAudioService`).
      AudioServicePlatform.instance = NoOpAudioService();
      final session = await AudioService.init(
        builder: TvExoSessionHandler.new,
        config: const AudioServiceConfig(
          fastForwardInterval: Duration(seconds: 10),
          rewindInterval: Duration(seconds: 10),
        ),
        cacheManager: _NoArtwork(),
      );
      session
        ..onPlay = (() async => asked.add('play'))
        ..onPause = (() async => asked.add('pause'))
        ..onSeek = ((to) async => asked.add('seek ${to.inMilliseconds}'))
        ..mediaItem.add(
          const MediaItem(
            id: '1',
            title: '视频',
            duration: Duration(seconds: 300),
          ),
        )
        ..playbackState.add(
          session.playbackState.value.copyWith(
            updatePosition: const Duration(milliseconds: 131450),
          ),
        );
      // No ExoPlayer, as under mpv: nothing is said.
      await session.play();
      expect(asked, ['play']);
      expect(lines, isEmpty);

      final player = await paused(ExoBridge());
      lines.clear();
      asked.clear();
      await session.play();
      await session.pause();
      await session.seek(const Duration(seconds: 60));
      const where =
          'told=paused@131450 '
          'player: at=131450 playing=false buffering=false';
      expect(asked, ['play', 'pause', 'seek 60000']);
      // A page took them, as 听音频's does.
      expect(lines, [
        '[TvExoPlayer] m2010 session play for=page $where',
        '[TvExoPlayer] m2010 session pause for=page $where',
        '[TvExoPlayer] m2010 session seek to=60000 for=page $where',
      ]);

      // Each jumps its own way, 10 s from what the system was told.
      lines.clear();
      asked.clear();
      await session.fastForward();
      expect(asked, ['seek 141450']);
      expect(lines, [
        '[TvExoPlayer] m2010 session fastForward for=page $where',
        '[TvExoPlayer] m2010 session seek to=141450 for=page $where',
      ]);
      lines.clear();
      asked.clear();
      await session.rewind();
      expect(asked, ['seek 121450']);
      expect(lines, [
        '[TvExoPlayer] m2010 session rewind for=page $where',
        '[TvExoPlayer] m2010 session seek to=121450 for=page $where',
      ]);

      // No page: they are the video's.
      lines.clear();
      asked.clear();
      session
        ..onPlay = null
        ..onPause = null
        ..onSeek = null;
      await session.play();
      await session.pause();
      await session.seek(const Duration(seconds: 60));
      expect(asked, isEmpty);
      expect(lines, [
        '[TvExoPlayer] m2010 session play for=video $where',
        '[TvExoPlayer] m2010 session pause for=video $where',
        '[TvExoPlayer] m2010 session seek to=60000 for=video $where',
      ]);
      await player.dispose();
    });

    test('the release app says none of it', () async {
      TvPlatform.setDevBuildForTesting(false);
      final seeks = <Duration>[];
      final session = TvExoSessionHandler()
        ..onPlay = (() async {})
        ..onSeek = ((to) async => seeks.add(to));
      final player = await paused(ExoBridge());
      await player.seek(const Duration(seconds: 60));
      // Nor does it make the text and drop it: these throw when read.
      final at = player.state.position;
      player.state.position = _Unread();
      final to = _Unread();
      await session.play();
      await session.seek(to);
      player.state.position = at;
      expect(seeks.single, same(to));
      expect(lines, isEmpty);
      TvExoNotes.note(TvExoNotes.seeks, () => fail('made the text'));
      await player.dispose();
      // Kotlin's half has the same switch, and its text goes through it.
      final engine = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      expect(
        engine,
        contains('TvExoNotes(TvBridge.isDevPackage(context.packageName))'),
      );
      // Upstream's own handler, made as this one.
      expect(
        File('lib/services/audio_handler.dart').readAsStringSync(),
        contains('builder: TvExoSessionHandler.new,'),
      );
    });
  });
}

int utf8Length(String s) => const Utf8Encoder().convert(s).length;

/// Artwork for the system's media controls, which these tests have none of.
class _NoArtwork extends Fake implements BaseCacheManager {}

/// A time that throws when anything reads it.
class _Unread extends Fake implements Duration {}

/// Any player that isn't ExoPlayer.
class _RealHttp extends HttpOverrides {}

/// Counts the paints of the box it wraps.
/// The page's half of 倍速, as upstream has it.
class _SpeedController extends Fake implements PlPlayerController {
  _SpeedController(this.videoPlayerController);

  @override
  final TvExoPlayer videoPlayerController;

  @override
  double playbackSpeed = 1;

  @override
  double lastPlaybackSpeed = 1;

  @override
  final RxBool longPressStatus = false.obs;

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    lastPlaybackSpeed = playbackSpeed;
    if (speed == videoPlayerController.state.rate) return;
    await videoPlayerController.setRate(speed);
    playbackSpeed = speed;
  }
}

/// What upstream's player view reads of its controller for a live room, whose
