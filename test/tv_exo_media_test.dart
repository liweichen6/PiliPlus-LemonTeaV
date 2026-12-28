// ExoPlayer subtitles, danmaku ticks (`M19.10`), buffer mapping,
// normalization mapping, and audio support tests (docs/tv/PLAN.md, M27.15).
import 'dart:io';

import 'package:PiliPlus/models/common/audio_normalization.dart';
import 'package:PiliPlus/models/video/play/url.dart'
    show Volume;
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_subtitles.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

import 'tv_exo_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpExoTestEnvironment('tv_exo_media_test_');

  group('subtitles', () {
    test('a cue id that begins with a block\'s word is a cue\'s (M19.16)', () {
      final cues = TvExoCues.parse(
        'WEBVTT\n'
        '\n'
        'NOTE\tthe comment\n'
        '\n'
        'NOTE1\n'
        '00:00:01.000 --> 00:00:02.000\n'
        '第一条\n'
        '\n'
        'STYLE-2\n'
        '00:00:03.000 --> 00:00:04.000\n'
        '第二条\n',
      );
      expect([for (final c in cues.cues) c.text], ['第一条', '第二条']);
    });

    test('WebVTT cues, with ids, settings, notes, tags and entities', () {
      final cues = TvExoCues.parse(
        '﻿WEBVTT - 中文\n'
        'Kind: captions\n'
        '\n'
        'NOTE a comment\n'
        'that runs on\n'
        '\n'
        'STYLE\n'
        '::cue { color: yellow }\n'
        '\n'
        '1\n'
        '00:00:01.000 --> 00:00:03.500 line:90% align:center\n'
        '<v 主播>你好</v> &amp; <b>欢迎</b>\n'
        '\n'
        '00:02.000 --> 00:04.000\n'
        '第二行\n'
        '有两行\n'
        '\n'
        '00:00:05,250 --> 00:00:06,000\n'
        'SRT 风格 &lt;逗号&gt;\n'
        '00:00:07.000 --> 00:00:08.000\n'
        '没有空行也是新的一条\n'
        '\n'
        '00:00:09.000 --> 00:00:09.000\n'
        '零长度，丢弃\n'
        '\n'
        '00:00:10.000 --> 00:00:11.000\n'
        '<c.x></c>\n',
      );
      expect(cues.cues, hasLength(4));
      String at(int ms) => cues.textAt(Duration(milliseconds: ms));
      expect(at(500), '');
      expect(at(1000), '你好 & 欢迎');
      expect(at(2500), '你好 & 欢迎\n第二行\n有两行');
      expect(at(3500), '第二行\n有两行');
      expect(at(4000), '');
      expect(at(5300), 'SRT 风格 <逗号>');
      expect(at(7500), '没有空行也是新的一条');
      expect(at(9000), '');
      expect(at(10500), '');
    });

    test('a long cue still shows beside many short ones after it', () {
      final buffer = StringBuffer(
        'WEBVTT\n\n00:00:00.000 --> 00:10:00.000\n长\n\n',
      );
      for (var i = 1; i < 200; i++) {
        buffer
          ..write('00:00:${(i ~/ 4).toString().padLeft(2, '0')}.')
          ..write('${(i % 4) * 250}'.padLeft(3, '0'))
          ..write(' --> 00:00:59.999\n短 $i\n\n');
      }
      final cues = TvExoCues.parse(buffer.toString());
      expect(cues.textAt(const Duration(minutes: 5)), '长');
      expect(
        cues.textAt(const Duration(milliseconds: 500)).split('\n'),
        ['长', '短 1', '短 2'],
      );
    });

    test(
      'a subtitle track\'s text follows the position, and 关闭 clears it',
      () async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(const Media(exoVideoUrl));
        final shown = <String>[];
        final sub = player.stream.subtitle.listen((s) => shown.add(s.first));
        await player.setSubtitleTrack(
          const SubtitleTrack(
            'memory://WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n第一句\n\n'
                '00:00:03.000 --> 00:00:04.000\n第二句\n',
            '中文',
            'zh-Hans',
            uri: true,
          ),
        );
        expect(player.state.track.subtitle.language, 'zh-Hans');
        for (final ms in [500, 1200, 1800, 2500, 3100]) {
          await bridge.send('position', {'pos': ms, 'buf': ms, 'dur': 300000});
        }
        expect(player.state.subtitle.first, '第二句');
        await player.setSubtitleTrack(SubtitleTrack.no());
        expect(player.state.subtitle.first, '');
        await pumpEventQueue();
        expect(shown, ['第一句', '', '第二句', '']);
        await sub.cancel();
        await player.dispose();
      },
    );

    test('a new media drops the old cues', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await player.setSubtitleTrack(
        const SubtitleTrack(
          'memory://WEBVTT\n\n00:00:00.000 --> 00:01:00.000\n旧的\n',
          null,
          null,
          uri: true,
        ),
      );
      expect(player.state.subtitle.first, '旧的');
      await player.open(const Media('https://cdn/next.m4s'));
      await bridge.send('position', {'pos': 1000, 'buf': 1000, 'dur': 300000});
      expect(player.state.subtitle.first, '');
      await player.dispose();
    });

    test('subtitle sources: memory, a file, and none', () async {
      expect(await TvExoPlayer.loadSubtitle('no'), isNull);
      expect(await TvExoPlayer.loadSubtitle('auto'), isNull);
      expect(await TvExoPlayer.loadSubtitle('memory://WEBVTT'), 'WEBVTT');
      final file = File('${exoTempDir.path}/字幕.vtt')
        ..writeAsStringSync('WEBVTT\n');
      expect(await TvExoPlayer.loadSubtitle(file.path), 'WEBVTT\n');
      expect(await TvExoPlayer.loadSubtitle(file.uri.toString()), 'WEBVTT\n');
      expect(
        await TvExoPlayer.loadSubtitle('${exoTempDir.path}/none.vtt'),
        isNull,
      );
    });
  });

  group('danmaku between position ticks (M19.10)', () {
    /// Upstream's danmaku feeder (`videoPositionListen` in
    /// `lib/pages/danmaku/view.dart`) as far as buckets go, with M19.10's
    /// hook where the hooks test finds it: the buckets it adds, in order.
    List<int> feed(
      TvExoPlayer? player,
      Iterable<Duration> positions, {
      bool hook = true,
    }) {
      var latestAddedPosition = -1;
      final added = <int>[];
      void videoPositionListen(Duration position) {
        if (hook) {
          TvExoPlayer.danmakuSkipped(
            player,
            latestAddedPosition,
            position,
          ).forEach(videoPositionListen);
        }
        int currentPosition = position.inMilliseconds;
        currentPosition -= currentPosition % 100;
        if (currentPosition == latestAddedPosition) return;
        latestAddedPosition = currentPosition;
        added.add(currentPosition);
      }

      positions.forEach(videoPositionListen);
      return added;
    }

    /// The positions the player's stream gives for the bridge's ticks over
    /// [seconds] of playback at [speed]: a tick every [tickMs], each run late
    /// by a little, as a busy main thread does, from an unround start.
    Future<(TvExoPlayer, List<Duration>)> ticks({
      required double speed,
      required int tickMs,
      int seconds = 30,
    }) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      const start = 61234;
      await player.open(
        const Media(exoVideoUrl, start: Duration(milliseconds: start)),
      );
      await bridge.state(exoReady);
      final positions = <Duration>[];
      final sub = player.stream.position.listen(positions.add);
      const late = [0, 7, 31, 3, 12, 60, 0, 18, 45, 2];
      var wall = 0;
      for (var i = 0; wall <= seconds * 1000; i++) {
        final pos = start + (wall * speed).round();
        await bridge.send('position', {'pos': pos, 'buf': pos, 'dur': 600000});
        wall += tickMs + late[i % late.length];
      }
      await pumpEventQueue();
      await sub.cancel();
      return (player, positions);
    }

    /// Every 100 ms bucket from the first added to the last, once each.
    void expectEveryBucket(List<int> added, {required String reason}) {
      expect(added, isNotEmpty, reason: reason);
      expect(added, [
        for (var b = added.first; b <= added.last; b += 100) b,
      ], reason: reason);
    }

    test('the bridge\'s ticks feed every 100 ms bucket at 1×, 2× and 3×, '
        'at 100 ms and at the old 250 ms', () async {
      for (final speed in const [1.0, 2.0, 3.0]) {
        for (final tickMs in const [100, 250]) {
          final (player, positions) = await ticks(
            speed: speed,
            tickMs: tickMs,
          );
          final reason = '$speed× on $tickMs ms ticks';
          final added = feed(player, positions);
          expectEveryBucket(added, reason: reason);
          // Upstream's feeder alone misses some of them.
          expect(
            feed(player, positions, hook: false).length,
            lessThan(added.length),
            reason: reason,
          );
        }
      }
    });

    test(
      'upstream\'s feeder alone skips most buckets on 250 ms ticks',
      () async {
        final (player, positions) = await ticks(speed: 1, tickMs: 250);
        final added = feed(player, positions, hook: false);
        final span = (added.last - added.first) ~/ 100 + 1;
        // About 60 % skipped, as the review found (`F2`).
        expect(added.length / span, lessThan(.5));
      },
    );

    test('nothing to fill off this player, before a first bucket, for a jump '
        'back, or for a jump of more than a second', () async {
      ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      Duration ms(int v) => Duration(milliseconds: v);
      List<int> skipped(Player? p, int last, int to) => [
        for (final d in TvExoPlayer.danmakuSkipped(p, last, ms(to)))
          d.inMilliseconds,
      ];
      expect(skipped(player, 1200, 1850), [1300, 1400, 1500, 1600, 1700]);
      expect(skipped(player, 1200, 1450), [1300]);
      expect(skipped(player, 1200, 1399), isEmpty);
      expect(skipped(player, 1200, 1300), isEmpty);
      expect(skipped(player, 1200, 1250), isEmpty);
      expect(skipped(null, 1200, 1850), isEmpty);
      expect(skipped(player, -1, 1850), isEmpty);
      expect(skipped(player, 5000, 1850), isEmpty);
      expect(
        skipped(
          player,
          1200,
          1200 + TvExoPlayer.danmakuFillLimit.inMilliseconds,
        ),
        hasLength(9),
      );
      expect(
        skipped(
          player,
          1200,
          1300 + TvExoPlayer.danmakuFillLimit.inMilliseconds,
        ),
        isEmpty,
      );
    });
  });

  group('the buffer mapping', () {
    test('MB to bytes and seconds to ms, with 0 or less for no cap and no '
        'clamp', () {
      expect(
        TvExoBuffer.resolve(
          live: false,
          bufferSizeMb: 100,
          bufferSec: 180,
          liveBufferSizeMb: 64,
          liveBufferSec: 0,
        ),
        (bytes: 100 * 1024 * 1024, ms: 180000),
      );
      expect(
        TvExoBuffer.resolve(
          live: false,
          bufferSizeMb: 0.5,
          bufferSec: 2.5,
          liveBufferSizeMb: 0,
          liveBufferSec: 0,
        ),
        (bytes: 524288, ms: 2500),
      );
      expect(
        TvExoBuffer.resolve(
          live: false,
          bufferSizeMb: 0,
          bufferSec: -1,
          liveBufferSizeMb: 0,
          liveBufferSec: 0,
        ),
        (bytes: 0, ms: 0),
      );
      expect(
        TvExoBuffer.resolve(
          live: false,
          bufferSizeMb: 4096,
          bufferSec: 3600,
          liveBufferSizeMb: 0,
          liveBufferSec: 0,
        ),
        (bytes: 4096 * 1024 * 1024, ms: 3600000),
      );
      expect(
        TvExoBuffer.resolve(
          live: true,
          bufferSizeMb: 100,
          bufferSec: 180,
          liveBufferSizeMb: 64,
          liveBufferSec: 30,
        ),
        (bytes: 64 * 1024 * 1024, ms: 30000),
      );
      expect(
        TvExoBuffer.resolve(
          live: true,
          bufferSizeMb: 4,
          bufferSec: 16,
          liveBufferSizeMb: 0,
          liveBufferSec: 0,
        ),
        (bytes: 8 * 1024 * 1024, ms: 0),
      );
    });

    test('a value typed as Infinity or NaN is no cap, not a throw '
        '(M19.7)', () {
      for (final v in [double.infinity, double.nan]) {
        expect(
          TvExoBuffer.resolve(
            live: false,
            bufferSizeMb: v,
            bufferSec: v,
            liveBufferSizeMb: 0,
            liveBufferSec: 0,
          ),
          (bytes: 0, ms: 0),
        );
      }
      // Small is kept: Media3 starts playback at the time cap (F10).
      expect(
        TvExoBuffer.resolve(
          live: true,
          bufferSizeMb: 4,
          bufferSec: 16,
          liveBufferSizeMb: 0,
          liveBufferSec: 0.1,
        ),
        (bytes: 8 * 1024 * 1024, ms: 100),
      );
    });
  });

  group('the normalization mapping', () {
    // Upstream's mpv filter for a video measured at -20 LUFS.
    const filter =
        'lavfi=[loudnorm=I=-16:LRA=11:TP=-1.5:measured_I=-20:measured_LRA=7:'
        'measured_TP=-3:measured_thresh=-30:offset=0.5:linear=true]';

    test('what each setting sends the bridge', () {
      Map<String, Object> send(String config, {String fallback = '0'}) =>
          TvExoNormalization.resolve(
            config: config,
            fallback: fallback,
            filter: filter,
          ).toArgs();

      expect(send('0'), {'mode': 'off'});
      expect(send(TvExoNormalization.standard), {
        'mode': 'loudness',
        'gainDb': 6.0,
        'ceilingDb': -1.0,
      });
      expect(send(TvExoNormalization.highDynamic), {
        'mode': 'loudness',
        'gainDb': -4.0,
        'ceilingDb': -1.0,
      });
      // 预设 loudnorm, stored before M17.9: toward its -16 LUFS.
      expect(send('2'), {'mode': 'loudness', 'gainDb': 4.0, 'ceilingDb': -1.5});
      expect(send('1'), {
        'mode': 'dynamic',
        'frameMs': 250,
        'window': 5,
        'targetRms': 0.9,
        'peak': 0.5,
        'maxGain': 10.0,
      });
      expect(AudioNormalization.dynaudnorm.param, contains('g=5:f=250'));
      expect(send('volume=2'), {'mode': 'off'});
    });

    test('预设 loudnorm with no measurement takes upstream\'s fallback', () {
      TvExoNormalization resolve(String fallback) => TvExoNormalization.resolve(
        config: '2',
        fallback: fallback,
        filter: 'lavfi=[loudnorm=I=-16:LRA=11:TP=-1.5]',
      );
      expect(resolve('0'), const TvExoNormalization.off());
      expect(resolve('1').mode, 'dynamic');
    });

    test('a live room is never balanced; a video needs no filter for '
        '动态压缩, and its measured loudness alone for 标准', () {
      expect(
        TvExoNormalization.resolve(
          config: '1',
          fallback: '0',
          filter: filter,
          live: true,
        ),
        const TvExoNormalization.off(),
      );
      expect(
        TvExoNormalization.resolve(
          config: '1',
          fallback: '0',
          filter: null,
          live: false,
        ).mode,
        'dynamic',
      );
      expect(
        TvExoNormalization.resolve(
          config: TvExoNormalization.standard,
          fallback: '0',
          filter: null,
          measured: -18,
          live: false,
        ),
        const TvExoNormalization.loudness(4, -1),
      );
      // Without `live`, no filter means off (the setting's own preview).
      expect(
        TvExoNormalization.resolve(config: '1', fallback: '0', filter: null),
        const TvExoNormalization.off(),
      );
    });

    test('the open sends the measured loudness from the media\'s extras, '
        'and the HUD\'s change goes out without reopening', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await GStorage.setting.put(
        SettingBoxKey.audioNormalization,
        TvExoNormalization.standard,
      );
      await player.open(
        Media(
          exoEdl(exoVideoUrl, exoAudioUrl),
          extras: const {TvExoNormalization.loudnessKey: '-17.5'},
        ),
      );
      expect(bridge.argsOf('setNormalization'), {
        'mode': 'loudness',
        'gainDb': 3.5,
        'ceilingDb': -1.0,
      });
      await GStorage.setting.put(SettingBoxKey.audioNormalization, '1');
      bridge.calls.clear();
      final sent = await player.applyNormalization();
      expect(sent?.mode, 'dynamic');
      expect(bridge.methods, ['setNormalization']);
      await player.dispose();
      expect(await player.applyNormalization(), isNull);
    });

    test('自定义: NaN and Infinity are left out, and each option is kept '
        'in ffmpeg\'s range (M19.7, F9, N18)', () {
      TvExoNormalization custom(String config, [double? measured]) =>
          TvExoNormalization.custom(config, '', measured);
      // The dialog's own example has no r: the bridge takes the gain from
      // the frame's peak (targetRms 0).
      expect(custom('dynaudnorm=f=250:g=5:p=0.5').normalizer, (
        frameMs: 250,
        window: 5,
        targetRms: 0.0,
        peak: 0.5,
        maxGain: 10.0,
      ));
      // `f=NaN` threw in `round`; NaN and Infinity are ffmpeg's defaults.
      expect(
        custom('dynaudnorm=f=NaN:g=Infinity:p=nan:r=-Infinity').normalizer,
        (
          frameMs: 500,
          window: 31,
          targetRms: 0.0,
          peak: 0.95,
          maxGain: 10.0,
        ),
      );
      // m below 0.01 threw on the playback thread; f past 44,739 ms
      // overflowed a frame's length.
      expect(custom('dynaudnorm=f=100000:g=1:r=5:p=0:m=0.001').normalizer, (
        frameMs: 8000,
        window: 3,
        targetRms: 1.0,
        peak: 0.1,
        maxGain: 1.0,
      ));
      expect(
        custom('loudnorm=I=NaN:TP=5', -20),
        const TvExoNormalization.loudness(-24 - -20, 0),
      );
      expect(
        custom('loudnorm=I=-100:TP=-20', -20),
        const TvExoNormalization.loudness(-70 - -20, -9),
      );
    });

    test('自定义 is checked when typed (M19.7, N18)', () {
      for (final ok in [
        TvExoNormalization.standard,
        TvExoNormalization.highDynamic,
        AudioNormalization.dynaudnorm.param,
        AudioNormalization.loudnorm.param,
        'dynaudnorm=f=250:g=5:p=0.5',
        'loudnorm=I=-18:LRA=7:TP=-0.5',
        'loudnorm',
        'dynaudnorm',
        'dynaudnorm=f=250:b=true',
      ]) {
        expect(TvExoNormalization.customError(ok), isNull, reason: ok);
      }
      final errors = {
        '3': '只支持 loudnorm 和 dynaudnorm',
        'acompressor=threshold=0.1': '只支持 loudnorm 和 dynaudnorm',
        'dynaudnorm=f=NaN': 'dynaudnorm 的「f=NaN」不是数字',
        'dynaudnorm=p=abc': 'dynaudnorm 的「p=abc」不是数字',
        'dynaudnorm=f=50000': 'dynaudnorm 的 f 应在 10 到 8000 之间',
        'dynaudnorm=m=0.001': 'dynaudnorm 的 m 应在 1 到 100 之间',
        'dynaudnorm=p=0': 'dynaudnorm 的 p 应在 0.1 到 1 之间',
        'loudnorm=I=0': 'loudnorm 的 I 应在 -70 到 -5 之间',
        'loudnorm=TP=Infinity': 'loudnorm 的「TP=Infinity」不是数字',
        // Upstream's parse reads every loudnorm option as a number (N26).
        'loudnorm=I=-18:linear=true': 'loudnorm 的「linear=true」应写成 名称=数值',
      };
      for (final MapEntry(key: typed, value: error) in errors.entries) {
        expect(TvExoNormalization.customError(typed), error, reason: typed);
      }
      // What passes, upstream's parse for mpv (the 听音频 page) takes too.
      final volume = Volume.fromJson({
        'measured_i': -20,
        'measured_lra': 4.5,
        'measured_tp': -2.1,
        'measured_threshold': -29.7,
        'target_offset': 0.9,
        'target_i': -14,
        'target_tp': -1,
      });
      expect(
        () => AudioNormalization.parse(volume, 'loudnorm=I=-18:linear=true'),
        throwsFormatException,
      );
      expect(
        AudioNormalization.parse(volume, 'loudnorm=I=-18:LRA=7:TP=-0.5'),
        startsWith('loudnorm='),
      );
    });

    test('why 音量均衡 does nothing, for the HUD\'s toast (M19.7, N16)', () {
      const off = TvExoNormalization.off();
      String? why(String config, {double? measured, bool live = false}) =>
          TvExoNormalization.whyOff(
            config,
            off,
            measured: measured,
            live: live,
          );
      expect(why('0'), isNull);
      expect(
        TvExoNormalization.whyOff(
          TvExoNormalization.standard,
          const TvExoNormalization.loudness(2, -1),
        ),
        isNull,
      );
      expect(why(TvExoNormalization.standard), '本视频无响度数据，不调整');
      // Bilibili's 0.001 for a video it never measured.
      expect(why(TvExoNormalization.standard, measured: 0.001), '本视频无响度数据，不调整');
      expect(
        why(TvExoNormalization.highDynamic, measured: -31.2),
        '本视频响度低于 -28 LUFS，不调整',
      );
      expect(why('acompressor'), 'ExoPlayer 仅支持 loudnorm 和 dynaudnorm，不调整');
      expect(why('1', live: true), '直播不做均衡');
    });

    test('the loudness extra is only added on TV', () {
      TvPlatform.setTvModeForTesting(false);
      expect(TvExoNormalization.loudnessExtras(null), isEmpty);
    });
  });

  group('audio support', () {
    test('asks the bridge once per codec and caches the answer', () async {
      final asked = <List>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(exoChannel, (call) async {
            if (call.method != 'audioSupport') return null;
            final codecs = call.arguments as List;
            asked.add(codecs);
            return [
              for (final c in codecs) c == 'ec-3' ? 'passthrough' : 'decode',
            ];
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(exoChannel, null),
      );
      expect(
        await TvExoPlayer.audioSupport(['ec-3', 'mp4a.40.2', null]),
        ['passthrough', 'decode', null],
      );
      expect(await TvExoPlayer.audioSupport(['mp4a.40.2', 'ec-3']), [
        'decode',
        'passthrough',
      ]);
      expect(asked, [
        ['ec-3', 'mp4a.40.2'],
      ]);
    });
  });

}
