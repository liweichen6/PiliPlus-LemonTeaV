// The TV's ExoPlayer adapter over a fake bridge (docs/tv/PLAN.md, M17.11):
// what it sends the Kotlin side, how it turns the bridge's events into
// media_kit's state and streams, the `edl://` split, live reconnects, the
// bounded retry and its wording, subtitle cues, the player rule, and the
// buffer and normalization mappings.
//
// `tv_exo_hooks_test.dart` has the hooks (each inert off TV, and their shape
// in upstream's files), the TV defaults and descriptions, the quality list,
// the refusal reasons and fail-closed creation; this file doesn't repeat
// them.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:PiliPlus/common/widgets/gesture/mouse_interactive_viewer.dart';
import 'package:PiliPlus/models/common/audio_normalization.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart'
    show PlayUrlModel, VideoItem, Volume;
import 'package:PiliPlus/pages/danmaku/danmaku_model.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/services/audio_session.dart';
import 'package:PiliPlus/services/service_locator.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_hosts.dart';
import 'package:PiliPlus/tv/tv_exo_notes.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/tv/tv_exo_session.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart';
import 'package:PiliPlus/tv/tv_exo_subtitles.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_zoom.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:audio_service/audio_service.dart';
// audio_service's own platform side, for a handler with no system behind it.
// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/audio_service_platform_interface.dart'
    show AudioServicePlatform;
// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/no_op_audio_service.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:cached_network_image_ce/cached_network_image.dart'
    show BaseCacheManager;
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, MaterialApp;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

const MethodChannel _channel = TvExoPlayer.channel;

// Media3's playback states, as the bridge sends them.
const int _idle = 1;
const int _buffering = 2;
const int _ready = 3;
const int _ended = 4;

/// The Kotlin side: answers every call, records what it was sent, and sends
/// events back as the bridge does, tagged with the latest open's `gen`.
class _Bridge {
  _Bridge({this.failOpen = false}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          if (call.method == 'open') _gen = (call.arguments as Map)['gen'];
          await hold?.call(call);
          if (call.method == 'open' && failOpen) {
            throw PlatformException(code: 'exo', message: 'no surface');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null),
    );
  }

  bool failOpen;
  final List<MethodCall> calls = [];

  /// The latest open's, also once [calls] is cleared.
  Object? _gen;

  /// Awaited before each call is answered: a slow round trip.
  Future<void> Function(MethodCall call)? hold;

  List<String> get methods => [for (final c in calls) c.method];

  List<Map> get opens => [
    for (final c in calls)
      if (c.method == 'open') c.arguments as Map,
  ];

  Map get lastOpen => opens.last;

  Map? argsOf(String method) =>
      calls.lastWhere((c) => c.method == method).arguments as Map?;

  /// An event from Kotlin for the latest open, or for [gen].
  Future<void> send(String method, Map<String, Object?> args, {int? gen}) =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            _channel.name,
            _channel.codec.encodeMethodCall(
              MethodCall(method, {...args, 'gen': gen ?? _gen}),
            ),
            (_) {},
          );

  Future<void> state(int state, {bool play = true, bool loading = false}) =>
      send('state', {
        'state': state,
        'playWhenReady': play,
        'loading': loading,
      });

  /// At [seconds] of a video of ten minutes.
  Future<void> position(int seconds) => send('position', {
    'pos': seconds * 1000,
    'buf': (seconds + 10) * 1000,
    'dur': 600000,
  });

  /// The media's tracks: one sound and [video] pictures, [selected] unless
  /// 听视频 has them off.
  Future<void> tracks({int video = 1, bool selected = true}) => send('tracks', {
    'videoTracks': video,
    'videoSelected': video > 0 && selected,
    'audioTracks': 1,
    'audioSelected': 1,
  });

  Future<void> error(
    String kind, {
    bool recoverable = false,
    int? status,
    String? code,
    Map<String, Object?> extra = const {},
  }) => send('error', {
    'kind': kind,
    'recoverable': recoverable,
    'status': ?status,
    'code': ?code,
    ...extra,
  });
}

const String _videoUrl = 'https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=1';
const String _audioUrl = 'https://upos-sz-mirrorcos.bilivideo.com/a.m4s?e=1';

/// The `edl://` string upstream's `setDataSource` builds for a DASH video.
String _edl(String video, String audio) =>
    'edl://!no_chapters;%${video.length}%$video;'
    '!new_stream;!no_chapters;%${audio.length}%$audio';

/// The player's error stream, collected.
List<String> _errors(TvExoPlayer player) {
  final List<String> errors = [];
  final sub = player.stream.error.listen(errors.add);
  addTearDown(sub.cancel);
  return errors;
}

/// Upstream's error handler (`PlPlayerController`): a video's
/// "Failed to open https://…" or loopback text is retried; "Cannot open" is
/// ignored.
bool _upstreamRetries(String event) =>
    event.startsWith('Failed to open https://') ||
    event.startsWith('Failed to open http://127.0.0.1:');

bool _upstreamIgnores(String event) => event.startsWith('Cannot open');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_exo_player_test_');
    Hive.init(tempDir.path);
    try {
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    } catch (_) {}
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  setUp(() async {
    TvExoPlayer.maxPixels = 0;
    TvExoPlayer.tryAnywayNext = false;
    await GStorage.setting.putAll({
      SettingBoxKey.bufferSize: 100.0,
      SettingBoxKey.bufferSec: 180.0,
      SettingBoxKey.liveBufferSize: 64.0,
      SettingBoxKey.liveBufferSec: 0.0,
      SettingBoxKey.audioNormalization: '0',
      SettingBoxKey.fallbackNormalization: '0',
    });
  });

  tearDown(() => TvPlatform.setTvModeForTesting(false));

  group('the player rule', () {
    test('ExoPlayer is the only player that reads as ExoPlayer, and hands '
        'upstream its own video controller', () async {
      _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      expect(TvExoPlayer.isExo(player), isTrue);
      expect(TvExoPlayer.notExo(player), isFalse);
      expect(TvExoPlayer.isExo(null), isFalse);
      expect(TvExoPlayer.notExo(null), isTrue);
      expect(TvExoPlayer.videoControllerOf(player), player.videoController);
      expect(TvExoPlayer.videoControllerOf(_NotExo()), isNull);
      await player.dispose();
    });

    test('the player asks whether it is live at each open, so one player '
        'serves a video and then a live room', () async {
      final bridge = _Bridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(_videoUrl));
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
      expect(TvExoPlayer.splitEdl(_edl(_videoUrl, _audioUrl)), (
        _videoUrl,
        _audioUrl,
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
      expect(TvExoPlayer.splitEdl(_edl(video, audio)), (video, audio));
    });

    test('anything else is one URL with no audio', () {
      expect(TvExoPlayer.splitEdl(_videoUrl), (_videoUrl, null));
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
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(Media(_edl(_videoUrl, _audioUrl)));
        expect(bridge.lastOpen['video'], _videoUrl);
        expect(bridge.lastOpen['audio'], _audioUrl);
        expect(bridge.lastOpen['hls'], isFalse);
        await player.dispose();
      },
    );
  });

  group('states and streams', () {
    test('an open sends 音量均衡 first, then the open with the buffer, '
        'headers, start and gen', () async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      player.setMediaHeader(
        userAgent: 'UA',
        referer: 'https://www.bilibili.com',
        headers: {'Cookie': 'x'},
      );
      bridge.calls.clear();
      await player.open(
        Media(_edl(_videoUrl, _audioUrl), start: const Duration(seconds: 42)),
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
      _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final playing = <bool>[];
        final completed = <bool>[];
        final subs = [
          player.stream.playing.listen(playing.add),
          player.stream.completed.listen(completed.add),
        ];
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        expect(player.state.playing, isTrue);
        expect(player.state.buffering, isFalse);
        await bridge.state(_buffering, loading: true);
        expect(player.state.buffering, isTrue);
        expect(player.getProperty('demuxer-cache-idle'), 'no');
        await bridge.state(_ready);
        expect(player.getProperty('demuxer-cache-idle'), 'yes');
        await bridge.state(_ended);
        expect(player.state.completed, isTrue);
        expect(player.state.playing, isFalse);
        await bridge.state(_idle, play: false);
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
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
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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

        final bridge = _Bridge();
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
      final bridge = _Bridge();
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
      final bridge = _Bridge();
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

      final bridge = _Bridge();
      var live = true;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media('https://live/room.m3u8'));
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 10));
      expect(bridge.methods, isEmpty);
      live = false;
      await player.open(const Media(_videoUrl));
      await bridge.state(_ended);
      expect(player.state.completed, isTrue);
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 10));
      expect(bridge.argsOf('seek'), {'ms': 10000});
      expect(player.state.completed, isFalse);
      await player.dispose();
    });

    test('a seek into a Hi-Res video\'s last 3 s ends it, so a 片尾 set to '
        '总是跳过 skips once (M19.16, lead 2)', () async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.send('audioFormat', {'mime': 'audio/flac', 'channels': 2});
      await bridge.send('position', {
        'pos': 100000,
        'buf': 120000,
        'dur': 300000,
      });
      await bridge.state(_ready);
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
      await bridge.state(_ready, play: false);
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
      await player.open(const Media(_videoUrl));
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

  group('retries and the failure screen', () {
    testWidgets('a video\'s network error retries 3 times, at 4, 6 and 10 s, '
        'from where it stopped, then shows the failure screen', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final errors = _errors(player);
      await player.open(Media(_edl(_videoUrl, _audioUrl)));
      await bridge.state(_ready);
      await bridge.send('position', {
        'pos': 61000,
        'buf': 70000,
        'dur': 300000,
      });

      for (final (i, wait) in const [4, 6, 10].indexed) {
        await bridge.error('network', recoverable: true, code: 'IO_NETWORK');
        // While a retry waits the player reads as buffering, so upstream's
        // spinner shows.
        expect(player.state.buffering, isTrue, reason: 'retry ${i + 1}');
        expect(player.state.playing, isTrue);
        expect(player.failed.value, isNull);
        final opens = bridge.opens.length;
        await tester.pump(
          Duration(seconds: wait) - const Duration(milliseconds: 1),
        );
        expect(bridge.opens.length, opens, reason: 'too early ${i + 1}');
        await tester.pump(const Duration(milliseconds: 1));
        expect(bridge.opens.length, opens + 1, reason: 'retry ${i + 1}');
        expect(bridge.lastOpen['startMs'], 61000);
        expect(bridge.lastOpen['video'], _videoUrl);
      }
      await bridge.error('network', recoverable: true, code: 'IO_NETWORK');
      expect(player.failed.value, '视频链接打开失败（IO_NETWORK），已重试 3 次');
      expect(player.state.buffering, isFalse);
      expect(player.state.playing, isFalse);
      expect(bridge.methods.last, 'stop');
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens.length, 4);

      // Each retry hands upstream the text it retries on; the end, text it
      // ignores, so only this player's screen shows.
      await tester.pump();
      expect(errors.where(_upstreamRetries), hasLength(3));
      expect(errors.last, startsWith('Cannot open (ExoPlayer): 视频链接打开失败'));
      expect(_upstreamIgnores(errors.last), isTrue);
      await player.dispose();
    });

    testWidgets('a stream that plays again earns a fresh budget', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      for (var round = 0; round < 3; round++) {
        for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
          await bridge.error('http', recoverable: true, status: 503);
          await tester.pump(const Duration(seconds: 10));
        }
        await bridge.state(_ready);
      }
      expect(player.failed.value, isNull);
      expect(bridge.opens.length, 1 + 3 * TvExoPlayer.videoAttempts);
      await player.dispose();
    });

    testWidgets('upstream\'s retry, the same media opened during a retry, '
        'counts against the budget; a new media starts afresh', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      const media = Media(_videoUrl);
      await player.open(media);
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        // Upstream's refreshPlayer, 3 s in, before this player's own retry.
        await tester.pump(const Duration(seconds: 3));
        await player.open(media);
      }
      await bridge.error('network', recoverable: true);
      expect(player.failed.value, contains('已重试 3 次'));
      await tester.pump(const Duration(seconds: 30));

      await player.open(const Media('https://cdn/next.m4s'));
      expect(player.failed.value, isNull);
      await bridge.error('network', recoverable: true);
      expect(player.failed.value, isNull);
      await tester.pump(const Duration(seconds: 4));
      await player.dispose();
    });

    testWidgets('a seek while a retry waits moves where the retry opens', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.send('position', {'pos': 5000, 'buf': 5000, 'dur': 300000});
      await bridge.error('network', recoverable: true);
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 120));
      expect(bridge.methods, isEmpty);
      expect(player.state.position, const Duration(seconds: 120));
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.lastOpen['startMs'], 120000);
      await player.dispose();
    });

    testWidgets('pause while a retry waits keeps it waiting, paused', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.error('network', recoverable: true);
      bridge.calls.clear();
      await player.pause();
      expect(bridge.methods, isEmpty);
      expect(player.state.playing, isFalse);
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.lastOpen['play'], isFalse);
      await player.dispose();
    });

    testWidgets('Select on the failure screen reopens on ExoPlayer where it '
        'stopped, with a fresh budget', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.send('position', {
        'pos': 30000,
        'buf': 30000,
        'dur': 300000,
      });
      await bridge.error('decoder', code: 'DECODING_FAILED');
      expect(player.failed.value, '解码器出错（DECODING_FAILED），已停止播放');
      expect(player.state.playing, isFalse);
      final failedGen = bridge.lastOpen['gen'];

      // Upstream's play and pause toggle.
      await player.playOrPause();
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['gen'], isNot(failedGen));
      expect(bridge.lastOpen['startMs'], 30000);
      expect(bridge.lastOpen['play'], isTrue);
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        await tester.pump(const Duration(seconds: 10));
      }
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('a refusal or a decoder error ends at once, with no retry', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.error(
        'unsupported',
        extra: {'codecs': 'av01.0.16M.08', 'width': 8192, 'height': 4320},
      );
      expect(
        player.failed.value,
        '此设备的解码器不支持该视频流（av01.0.16M.08 8192×4320），已停止播放',
      );
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(1));
      // Late events from the failed open are dropped.
      await bridge.send('state', {
        'state': _ready,
        'playWhenReady': true,
      }, gen: bridge.lastOpen['gen']);
      expect(player.state.playing, isFalse);
      await player.dispose();
    });

    testWidgets('a 仍要尝试 open fails at once on a network error, and says '
        'it was a 仍要尝试', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      TvExoPlayer.tryAnywayNext = true;
      await player.open(const Media(_videoUrl));
      expect(bridge.lastOpen['tryAnyway'], isTrue);
      expect(TvExoPlayer.tryAnywayNext, isFalse);
      await bridge.error('network', recoverable: true, status: 404);
      expect(player.failed.value, '仍要尝试失败：视频链接打开失败（HTTP 404），已停止播放');
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(1));
      // The retry from the failure screen isn't a 仍要尝试.
      await player.play();
      expect(bridge.lastOpen['tryAnyway'], isFalse);
      await player.dispose();
    });

    testWidgets('a 仍要尝试 flag set for the page\'s open waits for it, '
        'past a retry this player runs itself (V16, M19.14)', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await bridge.error('network', recoverable: true, status: 404);
      // 仍要尝试 while the retry waits: the retry isn't the try.
      TvExoPlayer.tryAnywayNext = true;
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['tryAnyway'], isFalse);
      expect(TvExoPlayer.tryAnywayNext, isTrue);
      await player.open(const Media('https://cdn/try.m4s'));
      expect(bridge.lastOpen['tryAnyway'], isTrue);
      expect(TvExoPlayer.tryAnywayNext, isFalse);
      await player.dispose();
    });

    test('an open the bridge rejects ends on the failure screen, with '
        'nothing else opened', () async {
      final bridge = _Bridge(failOpen: true);
      final player = await TvExoPlayer.create(isLive: () => false);
      final errors = _errors(player);
      await player.open(const Media(_videoUrl));
      expect(player.failed.value, 'ExoPlayer 启动失败（no surface），已停止播放');
      expect(player.state.buffering, isFalse);
      expect(bridge.methods.last, 'stop');
      await pumpEventQueue();
      expect(errors.single, startsWith('Cannot open'));
      await player.dispose();
    });
  });

  group('a fresh play link (M17.11 review)', () {
    /// Hooks as a video page's HUD gives them; [fetch] stands in for
    /// 重载视频's re-query, which opens the new link.
    TvExoHudHooks hooks(Future<void> Function()? fetch) {
      final h = TvExoHudHooks(lowerQuality: () => null, refetch: () => fetch);
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      return h;
    }

    const fresh = Media('https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=2');

    testWidgets('after a video\'s retries, one fresh link instead of the '
        'failure screen', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 502);
        await tester.pump(const Duration(seconds: 10));
      }
      // Through the ripper an expired link is the proxy's 502.
      await bridge.error('http', recoverable: true, status: 502);
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(player.state.buffering, isTrue);

      // The fresh link fails too: no second fetch before it has played.
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 502);
        await tester.pump(const Duration(seconds: 10));
      }
      await bridge.error('http', recoverable: true, status: 502);
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, contains('已重试 3 次'));
      await player.dispose();
    });

    testWidgets('a direct 403 fetches a fresh link at once', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['video'], fresh.uri);
      // It played: the next expiry may fetch again.
      await bridge.state(_ready);
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 2);
      await player.dispose();
    });

    testWidgets('on a phone, with no HUD, a direct 403 fetches a fresh link '
        'through the page (M20.4, S21)', (tester) async {
      final saved = TvExoPlayer.pageHooks;
      TvExoChoice.androidForTesting = true;
      addTearDown(() {
        TvExoChoice.androidForTesting = null;
        TvExoPlayer.pageHooks = saved;
      });
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      TvExoPlayer.pageHooks = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          fetched++;
          await player.open(fresh);
        },
      );
      expect(TvExoPlayer.hooks, same(TvExoPlayer.pageHooks));
      await player.open(const Media(_videoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    test('only a phone falls back to the page; the TV\'s come from its HUD, '
        'and with no page there is nothing to offer', () {
      addTearDown(() {
        TvExoChoice.androidForTesting = null;
        TvPlatform.setTvModeForTesting(false);
      });
      expect(TvExoPlayer.hooks, isNull);
      TvExoChoice.androidForTesting = true;
      expect(TvExoPlayer.hooks, isNotNull);
      TvPlatform.setTvModeForTesting(true);
      expect(TvExoPlayer.hooks, isNull);

      // No player and no page yet.
      final page = TvExoRecovery.page();
      expect(page.refetch(), isNull);
      expect(page.linkDeadline(), isNull);
      expect(page.lowerQuality(), isNull);
    });

    testWidgets('a fresh link refused by a host not seen refusing before '
        'fetches another, up to ${TvExoPlayer.refusedRefetches}', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(Media('$_videoUrl&fresh=$fetched'));
      });
      Future<void> refuse(String host) async {
        await bridge.error(
          'http',
          recoverable: true,
          status: 403,
          extra: {'host': host},
        );
        await tester.pump();
      }

      await player.open(const Media(_videoUrl));
      await refuse('upos-hz-mirrorakam.akamaized.net');
      expect(fetched, 1);
      expect(TvExoHosts.refused, {'upos-hz-mirrorakam.akamaized.net'});

      // The fresh link names another host that refuses: one more.
      await refuse('upos-sz-mirroraliov.bilivideo.com');
      expect(fetched, 2);

      // A host already known gets no further fetch: the retries run.
      await refuse('upos-sz-mirroraliov.bilivideo.com');
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      expect(bridge.opens, hasLength(3));
      await tester.pump(const Duration(seconds: 10));
      expect(bridge.opens, hasLength(4));

      // New hosts again: the third fetch is the last.
      await refuse('upos-sz-mirrorhwov.bilivideo.com');
      expect(fetched, 3);
      await refuse('cn-hk-eq-bcache-01.bilivideo.com');
      expect(fetched, 3);
      await player.dispose();
    });

    testWidgets('the ripper\'s loopback proxy is never marked as refusing', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      hooks(() async {});
      await player.open(const Media('http://127.0.0.1:8080/3'));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': '127.0.0.1'},
      );
      await tester.pump();
      expect(TvExoHosts.refused, isEmpty);
      await player.dispose();
    });

    testWidgets('a fetch that opens nothing ends on the failure screen', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      hooks(() async => throw Exception('no network'));
      await player.open(const Media(_videoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      // No retry ran before the fresh link (`N6`, M19.8).
      expect(player.failed.value, '视频链接打开失败（HTTP 403），已停止播放');
      expect(player.state.buffering, isFalse);
      await player.dispose();
    });

    testWidgets('Select after a network failure fetches a fresh link; after '
        'a decoder failure it reopens', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh, play: false);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await bridge.error('decoder', code: 'DECODING_FAILED');
      await player.play();
      expect(fetched, 0);
      expect(bridge.lastOpen['video'], _videoUrl);

      // A fetch already spent on this open, then the failure screen.
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      for (var i = 0; i <= TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        await tester.pump(const Duration(seconds: 10));
      }
      expect(player.failed.value, isNotNull);
      await player.play();
      await tester.pump();
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('no fetch in a live room, for a 仍要尝试, or without a page '
        'that can fetch', (tester) async {
      final bridge = _Bridge();
      var live = true;
      final player = await TvExoPlayer.create(isLive: () => live);
      var fetched = 0;
      hooks(() async => fetched++);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump(const Duration(seconds: 4));
      expect(fetched, 0);

      live = false;
      TvExoPlayer.tryAnywayNext = true;
      await player.open(const Media(_videoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 0);
      expect(player.failed.value, startsWith('仍要尝试失败'));

      hooks(null);
      await player.open(const Media('https://cdn/next.m4s'));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump(const Duration(seconds: 4));
      expect(fetched, 0);
      expect(bridge.opens.last['video'], 'https://cdn/next.m4s');
      await player.dispose();
    });

    testWidgets('Select on a live room\'s failure screen fetches a fresh '
        'link, and one that brings none ends there again (M19.2, lead 14)', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      var fetched = 0;
      var opens = true;
      hooks(() async {
        fetched++;
        if (opens) await player.open(const Media('https://live/room.m3u8?k=2'));
      });
      await player.open(const Media('https://live/room.m3u8?k=1'));
      for (var i = 0; i <= TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump(const Duration(seconds: 4));
      }
      // Its own reconnects reused the link.
      expect(fetched, 0);
      expect(player.failed.value, isNotNull);
      await player.play();
      expect(fetched, 1);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], 'https://live/room.m3u8?k=2');
      expect(bridge.lastOpen['play'], isTrue);

      // The room went off air: upstream's query opens nothing.
      opens = false;
      for (var i = 0; i <= TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump(const Duration(seconds: 4));
      }
      await player.play();
      expect(fetched, 2);
      expect(player.failed.value, isNotNull);
      await player.dispose();
    });

    group('M19.9', () {
      /// Upstream's re-query as the hooks see it: `playerInit` reads the
      /// play intent ([TvExoPlayer.refetchAutoplay], else upstream's
      /// `_autoPlay`, true once a video has played) and opens [media] with it.
      Future<void> reopen(TvExoPlayer player, Media media) => player.open(
        media,
        play: TvExoPlayer.refetchAutoplay(player) ?? true,
      );

      /// The link after [fresh]: each fetch brings another.
      const fresher = Media('https://upos-sz-mirrorcos.bilivideo.com/v2.m4s');

      testWidgets('a paused video\'s fresh link opens paused, and a playing '
          'one\'s plays (F4)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final seen = <bool?>[];
        hooks(() async {
          seen.add(TvExoPlayer.refetchAutoplay(player));
          await reopen(player, seen.length == 1 ? fresh : fresher);
        });
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready, play: false);
        expect(TvExoPlayer.refetchAutoplay(player), isNull);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(seen, [false]);
        expect(bridge.lastOpen['video'], fresh.uri);
        expect(bridge.lastOpen['play'], isFalse);
        expect(player.state.playing, isFalse);
        expect(TvExoPlayer.refetchAutoplay(player), isNull);

        await bridge.state(_ready);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(seen, [false, true]);
        expect(bridge.lastOpen['play'], isTrue);
        await player.dispose();
      });

      testWidgets('Home or a pause during the fetch keeps the reopen paused, '
          'and Play makes it play (F4)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var gate = Completer<void>();
        var link = fresh;
        hooks(() async {
          await gate.future;
          await reopen(player, link);
        });
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(TvExoPlayer.refetchAutoplay(player), isTrue);
        // Home pauses (M17.2).
        await player.pause();
        expect(TvExoPlayer.refetchAutoplay(player), isFalse);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['play'], isFalse);

        gate = Completer<void>();
        link = fresher;
        await bridge.state(_ready, play: false);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        await player.play();
        expect(TvExoPlayer.refetchAutoplay(player), isTrue);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['play'], isTrue);
        await player.dispose();
      });

      testWidgets('Select on the failure screen fetches a link that plays, '
          'even after a pause (F4)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fetch = false;
        hooks(() async {
          if (!fetch) throw Exception('no network');
          await reopen(player, fresh);
        });
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready, play: false);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, isNotNull);
        fetch = true;
        await player.play();
        await tester.pump();
        expect(bridge.lastOpen['video'], fresh.uri);
        expect(bridge.lastOpen['play'], isTrue);
        expect(player.state.playing, isTrue);
        await player.dispose();
      });

      testWidgets('下集 during the fetch: the stale query gives way, and the '
          'new episode plays with a fetch of its own (F8)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        const next = Media('https://upos-sz-mirrorcos.bilivideo.com/ep2.m4s');
        var cid = 1;
        var fetched = 0;
        final stale = <bool>[];
        hooks(() async {
          fetched++;
          // The page's query for cid 1; 下集 (pausing first) moves the page
          // to cid 2 before the answer comes back.
          final queried = cid;
          if (fetched == 1) {
            await player.pause();
            cid = 2;
          }
          final isStale = TvExoPlayer.isStaleQuery(player, queried, cid);
          stale.add(isStale);
          await reopen(player, isStale ? next : fresh);
        });
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(stale, [true]);
        expect(bridge.lastOpen['video'], next.uri);
        // As upstream's episode change: it plays, the pause before it
        // notwithstanding.
        expect(bridge.lastOpen['play'], isTrue);
        expect(player.failed.value, isNull);

        // The new episode's link may be fetched afresh before it plays.
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 2);
        expect(stale, [true, false]);
        await player.dispose();
      });

      test(
        'a query is stale only on this player and for another cid (F8)',
        () async {
          _Bridge();
          final player = await TvExoPlayer.create(isLive: () => false);
          expect(TvExoPlayer.isStaleQuery(null, 1, 2), isFalse);
          expect(TvExoPlayer.isStaleQuery(player, 2, 2), isFalse);
          expect(TvExoPlayer.isStaleQuery(player, 1, 2), isTrue);
          await player.dispose();
        },
      );

      testWidgets('a fetch whose request fails keeps the page\'s player and '
          'ends on the failure screen (V21)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final during = <bool>[];
        // Upstream's error path, with the hook: the toast, then nothing.
        hooks(() async => during.add(TvExoPlayer.isRefetching(player)));
        expect(TvExoPlayer.isRefetching(null), isFalse);
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        expect(TvExoPlayer.isRefetching(player), isFalse);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(during, [true]);
        expect(TvExoPlayer.isRefetching(player), isFalse);
        expect(player.failed.value, '视频链接打开失败（HTTP 403），已停止播放');
        await player.dispose();
      });

      testWidgets('an error from the fresh link\'s open during the fetch is '
          'handled, not dropped (V23)', (tester) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fatal = true;
        hooks(() async {
          await reopen(player, fresh);
          // Upstream's playerInit goes on after the open; the new link
          // fails before the page's query returns.
          if (fatal) {
            await bridge.error('decoder', code: 'DECODING_FAILED');
          } else {
            await bridge.error('network', recoverable: true);
          }
        });
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, '解码器出错（DECODING_FAILED），已停止播放');

        fatal = false;
        await player.open(const Media(_videoUrl));
        await bridge.state(_ready);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, isNull);
        expect(player.state.buffering, isTrue);
        final opens = bridge.opens.length;
        await tester.pump(const Duration(seconds: 10));
        // The fresh link retried.
        expect(bridge.opens, hasLength(opens + 1));
        expect(bridge.lastOpen['video'], fresh.uri);
        await player.dispose();
      });

      testWidgets('a fetch spent on one media leaves the next media its own, '
          'and the fresh link\'s own 403 doesn\'t fetch again (V30)', (
        tester,
      ) async {
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fetched = 0;
        hooks(() async {
          fetched++;
          await reopen(player, fresh);
        });
        await player.open(const Media(_videoUrl));
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 1);
        // The fresh link is refused too: retries, no loop of fetches.
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 1);
        expect(player.state.buffering, isTrue);

        // Another quality or video, before anything played.
        await player.open(const Media('https://cdn/1080p.m4s'));
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 2);
        await player.dispose();
      });
    });

    test('the newest page\'s hooks apply, and the one below takes over', () {
      ({String label, VoidCallback run}) option(String label) =>
          (label: label, run: () {});
      final video = TvExoHudHooks(
        lowerQuality: () => option('1080P'),
        refetch: () => null,
      );
      final live = TvExoHudHooks(
        lowerQuality: () => option('高清'),
        refetch: () => null,
      );
      TvExoPlayer.addHooks(video);
      TvExoPlayer.addHooks(live);
      expect(TvExoView.lowerQuality?.call()?.label, '高清');
      TvExoPlayer.removeHooks(live);
      expect(TvExoView.lowerQuality?.call()?.label, '1080P');
      TvExoPlayer.removeHooks(video);
      expect(TvExoView.lowerQuality, isNull);
    });
  });

  group('the player comes back as it was left (M27.9)', () {
    late _Bridge bridge;
    late PlPlayerController pl;
    late _VideoPage page;
    late _Focus focus;
    TvExoPlayer exo() => pl.videoPlayerController! as TvExoPlayer;

    setUpAll(() async {
      GStorage.video = await Hive.openBox('video', bytes: Uint8List(0));
      GStorage.localCache = await Hive.openBox(
        'localCache',
        bytes: Uint8List(0),
      );
    });

    setUp(() {
      TvExoChoice.androidForTesting = true;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const wakelock =
          'dev.flutter.pigeon.wakelock_plus_platform_interface.'
          'WakelockPlusApi.toggle';
      messenger.setMockMessageHandler(
        wakelock,
        (_) async => const StandardMessageCodec().encodeMessage([null]),
      );
      audioSessionHandler = focus = _Focus();
      addTearDown(() {
        audioSessionHandler = null;
        messenger.setMockMessageHandler(wakelock, null);
        TvExoChoice.androidForTesting = null;
      });
    });

    /// The app's own player controller with a video open and ready at 1:00,
    /// [paused] or playing. [page] fetches its links and [TvExoRecovery]
    /// offers them, as on a phone. The test ends it with [close].
    Future<void> open(WidgetTester tester, {bool paused = false}) async {
      bridge = _Bridge();
      final controller = pl = PlPlayerController.getInstance();
      // A test that failed on the way leaves none to the next.
      addTearDown(() {
        if (PlPlayerController.instance == controller) controller.dispose();
      });
      page = _VideoPage(pl);
      PlPlayerController.setPlayCallBack(pl.play);
      final hooks = TvExoRecovery(
        player: () => pl,
        video: () => page,
        live: () => null,
        lowerHere: () => false,
      ).hooks;
      TvExoPlayer.addHooks(hooks);
      addTearDown(() => TvExoPlayer.removeHooks(hooks));
      await page.queryVideoUrl();
      pl.addPositionListener(page.positionListener);
      await bridge.state(_ready);
      await bridge.tracks();
      await bridge.send('firstFrame', {'ms': 300});
      await bridge.position(60);
      if (paused) {
        await pl.pause();
        await bridge.state(_ready, play: false);
      }
      await tester.pump();
      bridge.calls.clear();
    }

    /// Past every timer the page's player still has.
    Future<void> close(WidgetTester tester) async {
      pl.dispose();
      await tester.pump(const Duration(seconds: 11));
    }

    /// A link the CDN refuses: the page is asked for a fresh one.
    Future<void> refuse(WidgetTester tester) async {
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
    }

    /// The network gone for a moment.
    Future<void> cut(WidgetTester tester) async {
      await bridge.error('network', recoverable: true);
      await tester.pump();
    }

    /// The page's re-query answers.
    Future<void> answer(WidgetTester tester) async {
      page.answer!.complete();
      page.answer = null;
      await tester.pump();
    }

    const to = Duration(seconds: 90);

    group('a seek while 正在刷新链接… shows', () {
      testWidgets('is where the fresh link opens', (tester) async {
        for (final paused in [false, true]) {
          await open(tester, paused: paused);
          page.answer = Completer();
          await refuse(tester);
          expect(exo().recovering.value, paused ? '正在刷新链接…' : null);
          await pl.seekTo(to);
          await tester.pump();
          // The bar shows it at once, as while a retry waits.
          expect(pl.position.value, 90);
          expect(exo().state.position, to);
          await answer(tester);
          expect(bridge.lastOpen['video'], contains('link=2'));
          expect(bridge.lastOpen['startMs'], 90000);
          expect(exo().state.playing, !paused);
          await close(tester);
        }
      });

      testWidgets('is kept too when the page has already read the old '
          'position', (tester) async {
        await open(tester);
        final gate = Completer<void>();
        page.answer = Completer();
        await refuse(tester);
        // Upstream's setDataSource pauses first, and waits for it.
        bridge.hold = (call) async {
          if (call.method == 'pause') await gate.future;
        };
        await answer(tester);
        expect(bridge.opens, isEmpty);
        await pl.seekTo(to);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['startMs'], 90000);
        await close(tester);
      });

      testWidgets('counts too in the reopen\'s own round trips, as play and '
          'pause do, and in a retry\'s', (tester) async {
        await open(tester, paused: true);
        for (final retry in [false, true]) {
          final gate = Completer<void>();
          bridge.hold = (call) async {
            if (call.method == 'setNormalization') await gate.future;
          };
          bridge.calls.clear();
          if (retry) {
            await cut(tester);
            await tester.pump(const Duration(seconds: 4));
          } else {
            await refuse(tester);
          }
          expect(exo().recovering.value, isNotNull);
          expect(bridge.opens, isEmpty);
          await pl.seekTo(to);
          gate.complete();
          await tester.pump();
          expect(bridge.lastOpen['startMs'], 90000);
          expect(bridge.methods, isNot(contains('seek')));
          await bridge.state(_ready, play: false);
          await bridge.position(60);
          // The open is out: a seek is the bridge's again.
          await pl.seekTo(to);
          expect(bridge.methods.last, 'seek');
          await bridge.position(60);
        }
        await close(tester);
      });

      testWidgets('doesn\'t follow the page to another episode, whose own '
          'progress counts', (tester) async {
        await open(tester);
        page.answer = Completer();
        await refuse(tester);
        await pl.seekTo(to);
        await tester.pump();
        page
          ..progress = const Duration(seconds: 7)
          ..changeEpisode(2);
        await tester.pump();
        await answer(tester);
        expect(bridge.lastOpen['video'], contains('/2-'));
        expect(bridge.lastOpen['startMs'], 7000);
        expect(exo().state.playing, isTrue);

        // Nor one made after the page moved on.
        page.answer = Completer();
        await refuse(tester);
        page
          ..progress = Duration.zero
          ..changeEpisode(3);
        await pl.seekTo(to);
        await tester.pump();
        await answer(tester);
        expect(bridge.lastOpen['video'], contains('/3-'));
        expect(bridge.lastOpen['startMs'], 0);
        await close(tester);
      });

      testWidgets('near a Hi-Res video\'s end stays short of its last '
          'seconds, as on a retry (M17.5)', (tester) async {
        await open(tester);
        await bridge.send('audioFormat', {'mime': 'audio/flac'});
        page.answer = Completer();
        await refuse(tester);
        await pl.seekTo(const Duration(seconds: 599));
        await tester.pump();
        expect(exo().state.completed, isFalse);
        await answer(tester);
        expect(bridge.lastOpen['startMs'], 597000);
        await close(tester);
      });
    });

    group('听视频', () {
      void listen(bool on) {
        // The header's 听视频, as far as the player goes.
        pl.onlyPlayAudio.value = on;
        exo().setProperty('file-local-options/vid', on ? 'no' : 'auto');
      }

      testWidgets('stays audio only through a network retry and 重试, and '
          'turned off it brings the picture back', (tester) async {
        await open(tester);
        listen(true);
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        expect(bridge.opens, hasLength(1));
        expect(bridge.lastOpen['videoOff'], isTrue);
        // Nothing was drawn or covered meanwhile.
        expect(exo().covered.value, isFalse);

        // 重试 after a failure.
        await bridge.error('decoder', code: 'DECODING_FAILED');
        await pl.play();
        expect(bridge.opens, hasLength(2));
        expect(bridge.lastOpen['videoOff'], isTrue);

        // Upstream's own retry, or a tap on its spinner.
        await pl.refreshPlayer();
        expect(bridge.opens, hasLength(3));
        expect(bridge.lastOpen['videoOff'], isTrue);

        // Turned off while a retry waits: the retry has the picture.
        await cut(tester);
        listen(false);
        expect(exo().covered.value, isTrue);
        await tester.pump(const Duration(seconds: 4));
        expect(bridge.opens, hasLength(4));
        expect(bridge.lastOpen['videoOff'], isFalse);
        await close(tester);
      });

      test('the bridge opens with the picture as Dart asks', () {
        // `TvExoEngine.open` needs Android's own `Uri`, so its text is read.
        String kotlin(String file) => File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/$file.kt',
        ).readAsStringSync();
        expect(
          kotlin('TvExoPlayer'),
          contains(
            'videoOff = call.argument<Boolean>("videoOff") ?: false,\n',
          ),
        );
        final engine = kotlin('TvExoEngine');
        final open = engine.substring(
          engine.indexOf('    fun open(o: Open, begin: () -> Unit) {'),
          engine.indexOf('    fun play() {'),
        );
        expect(
          open.indexOf('setVideoEnabled(!o.videoOff)\n'),
          allOf(greaterThan(0), lessThan(open.indexOf('p.prepare()'))),
        );
        expect('setVideoEnabled('.allMatches(open), hasLength(1));
      });

      testWidgets('picked during an open\'s round trip counts', (
        tester,
      ) async {
        await open(tester);
        final gate = Completer<void>();
        bridge.hold = (call) async {
          if (call.method == 'setNormalization') await gate.future;
        };
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        listen(true);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['videoOff'], isTrue);
        await close(tester);
      });

      testWidgets('paused, a fresh link stops waiting for a picture that '
          'never comes', (tester) async {
        await open(tester, paused: true);
        listen(true);
        page.answer = Completer();
        await refuse(tester);
        expect(exo().recovering.value, '正在刷新链接…');
        await answer(tester);
        // The page opens the sound alone.
        expect(bridge.lastOpen['video'], contains('.m4a'));
        expect(bridge.lastOpen['play'], isFalse);
        await bridge.tracks(video: 0);
        await bridge.state(_ready, play: false);
        expect(exo().recovering.value, isNull);
        expect(exo().state.playing, isFalse);

        // And so does a retry of it.
        await cut(tester);
        expect(exo().recovering.value, '正在恢复画面…');
        await tester.pump(const Duration(seconds: 4));
        await bridge.tracks(video: 0);
        await bridge.state(_ready, play: false);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('paused, the sound alone isn\'t waited on for a picture, '
          'whichever of its tracks and its state comes first', (tester) async {
        await open(tester, paused: true);
        listen(true);
        await refuse(tester);
        await bridge.state(_ready, play: false);
        // Any picture might still come.
        expect(exo().recovering.value, '正在恢复画面…');
        await bridge.tracks(video: 0);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('paused, a retry with the picture off stops waiting for it '
          'too', (tester) async {
        await open(tester, paused: true);
        listen(true);
        await cut(tester);
        expect(exo().recovering.value, '正在恢复画面…');
        await tester.pump(const Duration(seconds: 4));
        await bridge.tracks(selected: false);
        await bridge.state(_ready, play: false);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('turned on or off while a paused picture comes back, the '
          'text follows', (tester) async {
        await open(tester, paused: true);
        await refuse(tester);
        await bridge.tracks();
        expect(exo().recovering.value, '正在恢复画面…');
        listen(true);
        expect(exo().recovering.value, isNull);
        listen(false);
        expect(exo().recovering.value, '正在恢复画面…');
        await bridge.send('firstFrame', {'ms': 200});
        expect(exo().recovering.value, isNull);
        await close(tester);
      });
    });

    group('a video paused during a fresh link', () {
      /// 重试 asks for a fresh link, and the user pauses before it's there.
      Future<void> pausedMeanwhile(WidgetTester tester) async {
        await open(tester);
        page.refused = true;
        await refuse(tester);
        expect(exo().failed.value, isNotNull);
        page
          ..refused = false
          ..answer = Completer();
        unawaited(pl.play());
        await tester.pump();
        expect(pl.playerStatus.isPlaying, isTrue);
        expect(focus.active, isTrue);
        await pl.pause();
        await tester.pump();
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
      }

      testWidgets('stays paused for the app and for other apps\' sound once '
          'the link is there', (tester) async {
        await pausedMeanwhile(tester);
        await answer(tester);
        expect(bridge.lastOpen['play'], isFalse);
        expect(exo().state.playing, isFalse);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });

      testWidgets('stays paused too when Play found the link expired (M19.4)', (
        tester,
      ) async {
        await open(tester, paused: true);
        page
          ..firstVideo = VideoItem(
            id: VideoQuality.high1080.code,
            baseUrl: 'https://cdn/1.m4s?deadline=1',
            quality: VideoQuality.high1080,
          )
          ..answer = Completer();
        unawaited(pl.play());
        await tester.pump();
        expect(TvExoPlayer.isRefetching(exo()), isTrue);
        expect(focus.active, isTrue);
        await pl.pause();
        await answer(tester);
        expect(bridge.lastOpen['play'], isFalse);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });

      testWidgets('and once it failed', (tester) async {
        await pausedMeanwhile(tester);
        page.refused = true;
        await answer(tester);
        expect(exo().failed.value, isNotNull);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });
    });

    group('the 解码格式 picked for this video', () {
      testWidgets('is a fresh link\'s first, before the setting\'s order', (
        tester,
      ) async {
        await open(tester);
        expect(page.asked, [_VideoPage.order]);
        page.currentDecodeFormats = VideoDecodeFormatType.AV1;
        await refuse(tester);
        expect(page.asked.last, const [
          VideoDecodeFormatType.AV1,
          VideoDecodeFormatType.AVC,
          VideoDecodeFormatType.HEVC,
        ]);
        expect(bridge.lastOpen['video'], contains('/1-AV1.'));
        // For that query only: what else reads the order finds the setting's.
        expect(page.preferCodecs, _VideoPage.order);
        await close(tester);
      });

      testWidgets('isn\'t the next episode\'s, nor a later reload\'s', (
        tester,
      ) async {
        await open(tester);
        page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..answer = Completer();
        await refuse(tester);
        page.changeEpisode(2);
        await tester.pump();
        await answer(tester);
        expect(page.asked, hasLength(2));
        expect(page.asked.last, _VideoPage.order);
        expect(bridge.lastOpen['video'], contains('/2-AVC.'));
        expect(page.preferCodecs, _VideoPage.order);

        page.currentDecodeFormats = VideoDecodeFormatType.AV1;
        await page.queryVideoUrl(fromReset: true);
        expect(page.asked.last, _VideoPage.order);
        await close(tester);
      });

      testWidgets('nor the next episode\'s after a fetch that failed under it, '
          'as 降低画质\'s quality isn\'t', (tester) async {
        await open(tester);
        pl.cacheVideoQa = VideoQuality.high1080.code;
        page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..currentVideoQa.value = VideoQuality.clear480
          ..answer = Completer()
          ..refused = true;
        await refuse(tester);
        expect(pl.cacheVideoQa, VideoQuality.clear480.code);
        page.changeEpisode(2);
        await tester.pump();
        await answer(tester);
        // Its own query never ran: 重试 on the failure screen asks for it.
        expect(exo().failed.value, isNotNull);
        page.refused = false;
        await pl.play();
        await tester.pump();
        expect(page.asked, hasLength(2));
        expect(page.asked.last, _VideoPage.order);
        expect(page.askedQa.last, VideoQuality.high1080.code);
        expect(bridge.lastOpen['video'], contains('/2-AVC.'));
        expect(exo().state.playing, isTrue);
        await close(tester);
      });
    });

    testWidgets('下集 while 降低画质\'s video fetches a link opens in the saved '
        '画质', (tester) async {
      await open(tester);
      pl.cacheVideoQa = VideoQuality.high1080.code;
      page
        ..currentVideoQa.value = VideoQuality.clear480
        ..answer = Completer();
      await refuse(tester);
      expect(pl.cacheVideoQa, VideoQuality.clear480.code);
      page.changeEpisode(2);
      await tester.pump();
      await answer(tester);
      expect(bridge.lastOpen['video'], contains('/2-'));
      expect(page.askedQa.last, VideoQuality.high1080.code);
      expect(pl.cacheVideoQa, VideoQuality.high1080.code);
      await close(tester);
    });

    testWidgets('缓冲时长 is the same at every speed: the bridge counts it in '
        'playing time', (tester) async {
      await open(tester);
      for (final speed in [2.0, 0.5, 1.0]) {
        await pl.setPlaybackSpeed(speed);
        await refuse(tester);
        await bridge.state(_ready);
        expect(bridge.lastOpen['bufferMs'], 180000, reason: '$speed×');
      }
      await close(tester);
    });

    testWidgets('the failure screen has no danmaku over it, and 重试 runs '
        'them again', (tester) async {
      await open(tester);
      late DanmakuController<DanmakuExtra> danmaku;
      final screen = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: screen,
            child: DanmakuScreen<DanmakuExtra>(
              createdController: (e) => danmaku = pl.danmakuController = e,
              option: const DanmakuOption(),
            ),
          ),
        ),
      );
      // Upstream's `playerListener` in `lib/pages/danmaku/view.dart`.
      pl.addStatusLister(
        (status) => status.isPlaying ? danmaku.resume() : danmaku.pause(),
      );
      // What is on screen, which a cleared canvas may still show: one that
      // stops before its next frame keeps its last.
      Future<bool> drawn() async {
        final boundary =
            screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pixels = await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData();
          image.dispose();
          return bytes!.buffer.asUint8List();
        });
        return pixels!.any((b) => b != 0);
      }

      Future<void> say(String text) async {
        expect(danmaku.addDanmaku(DanmakuContentItem(text)), isTrue);
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      expect(await drawn(), isFalse);
      await say('一');
      expect(await drawn(), isTrue);

      await bridge.error('decoder', code: 'DECODING_FAILED');
      await tester.pump();
      await tester.pump();
      expect(exo().failed.value, isNotNull);
      expect(danmaku.running, isFalse);
      expect(await drawn(), isFalse);

      await pl.play();
      await tester.pump();
      expect(exo().failed.value, isNull);
      expect(danmaku.running, isTrue);
      await say('二');
      expect(await drawn(), isTrue);
      await tester.pumpWidget(const SizedBox());
      await close(tester);
    });

    // Every command in every state: a state one command forgot is how the
    // first two bugs came about. `after` is what the bridge is asked once the
    // state has run its course: `open <ms>`, a play or a pause, or a seek.
    group('play, pause and seek, a pick and 加载中', () {
      /// Puts the player in the state, and lets it run its course.
      final states =
          <
            String,
            ({
              Future<void> Function(WidgetTester) enter,
              Future<void> Function(WidgetTester) leave,
            })
          >{
            'open': (enter: (_) async {}, leave: (_) async {}),
            'retrying': (
              enter: cut,
              leave: (tester) => tester.pump(const Duration(seconds: 4)),
            ),
            'fetching a link': (
              enter: (tester) {
                page.answer = Completer();
                return refuse(tester);
              },
              leave: answer,
            ),
            'failed': (
              enter: (tester) async {
                await bridge.error('decoder', code: 'DECODING_FAILED');
                await tester.pump();
              },
              leave: (_) async {},
            ),
            'ended': (
              enter: (tester) async {
                await bridge.position(600);
                await bridge.state(_ended);
                await tester.pump();
              },
              leave: (_) async {},
            ),
          };
      final commands = <String, Future<void> Function()>{
        'play': () => pl.play(),
        'pause': () => pl.pause(),
        'seek': () => pl.seekTo(to),
        // 解码格式, as any menu's pick that ends in `updatePlayer`.
        'a pick': () async => page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..updatePlayer(),
        // Upstream's loading sign, which its own retry reopens by too.
        'a tap on 加载中': () async => pl.refreshPlayer(),
      };

      /// The state, whether the video was paused there, the command: what the
      /// bridge is asked, whether it plays then, and where it is. Upstream
      /// plays on after a pick, also of a paused video; a fresh link keeps it
      /// as it was left.
      const table = <(String, bool, String), (List<String>, bool, int)>{
        ('open', false, 'play'): (['play'], true, 60),
        ('open', false, 'pause'): (['pause'], false, 60),
        ('open', false, 'seek'): (['seek 90000'], true, 60),
        ('open', true, 'play'): (['play'], true, 60),
        ('open', true, 'pause'): (['pause'], false, 60),
        ('open', true, 'seek'): (['seek 90000'], false, 60),
        ('open', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('open', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('open', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('retrying', false, 'play'): (['open 60000'], true, 60),
        ('retrying', false, 'pause'): (['open 60000'], false, 60),
        ('retrying', false, 'seek'): (['open 90000'], true, 90),
        ('retrying', true, 'play'): (['open 60000'], true, 60),
        ('retrying', true, 'pause'): (['open 60000'], false, 60),
        ('retrying', true, 'seek'): (['open 90000'], false, 90),
        ('retrying', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('retrying', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('retrying', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('fetching a link', false, 'play'): (['open 60000'], true, 60),
        ('fetching a link', false, 'pause'): (['open 60000'], false, 60),
        ('fetching a link', false, 'seek'): (['open 90000'], true, 90),
        ('fetching a link', true, 'play'): (['open 60000'], true, 60),
        ('fetching a link', true, 'pause'): (['open 60000'], false, 60),
        ('fetching a link', true, 'seek'): (['open 90000'], false, 90),
        ('fetching a link', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('fetching a link', true, 'a pick'): (['open 60000 AV1'], false, 60),
        ('fetching a link', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('fetching a link', true, 'a tap on 加载中'): (['open 60000'], false, 60),
        ('failed', false, 'play'): (['open 60000'], true, 60),
        ('failed', false, 'pause'): ([], false, 60),
        ('failed', false, 'seek'): ([], false, 90),
        ('failed', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('failed', true, 'play'): (['open 60000'], true, 60),
        ('failed', true, 'pause'): ([], false, 60),
        ('failed', true, 'seek'): ([], false, 90),
        ('failed', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('ended', false, 'play'): (['seek 0', 'play'], true, 600),
        ('ended', false, 'pause'): (['pause'], false, 600),
        ('ended', false, 'seek'): (['seek 90000'], false, 600),
        ('ended', false, 'a pick'): (['open 600000 AV1'], true, 600),
      };

      for (final MapEntry(key: (state, paused, command), :value)
          in table.entries) {
        testWidgets('$command, $state${paused ? ' and paused' : ''}', (
          tester,
        ) async {
          final (asked, plays, at) = value;
          await open(tester, paused: paused);
          await states[state]!.enter(tester);
          bridge.calls.clear();
          await commands[command]!();
          await tester.pump();
          await states[state]!.leave(tester);

          final opens = asked.any((e) => e.startsWith('open'));
          expect([
            for (final c in bridge.calls)
              if (c.method == 'open')
                'open ${(c.arguments as Map)['startMs']}'
                    '${'${(c.arguments as Map)['video']}'.contains('AV1') ? ' AV1' : ''}'
              else if (c.method == 'seek')
                'seek ${(c.arguments as Map)['ms']}'
              // Around a reopen, the app's own: what counts is where it ends.
              else if (!opens && {'play', 'pause'}.contains(c.method))
                if (state != 'failed') c.method,
          ], asked);
          expect(exo().state.playing, plays);
          expect(exo().state.position, Duration(seconds: at));
          expect(exo().failed.value != null, state == 'failed' && !opens);
          // The app counts it the same, and only then has the sound.
          expect(pl.playerStatus.isPlaying, plays);
          if (state != 'failed' && state != 'ended') {
            expect(focus.active, plays);
          }

          // 重试 opens where the seek left it.
          if (state == 'failed' && !opens) {
            await pl.play();
            await tester.pump();
            expect(bridge.lastOpen['startMs'], at * 1000);
            expect(exo().state.playing, isTrue);
          }
          await close(tester);
        });
      }
    });

    // The bridge has one player for every open, and its events go by the
    // open Dart is at: a refused speed isn't heard once the next has begun.
    group('倍速 after a refusal that the next open covered (M27.21)', () {
      late double plays;
      late List<String> toasts;
      Completer<void>? trip;

      /// [open], with 1.5x picked. [plays] is what the bridge plays at: what
      /// it was told last, or 1x where it refused.
      Future<void> pick(WidgetTester tester) async {
        toasts = [];
        TvExoPlayer.rateToast = toasts.add;
        TvExoPlayer.ratePage = () => pl;
        addTearDown(() {
          TvExoPlayer.rateToast = (_) {};
          TvExoPlayer.ratePage = () => null;
        });
        await open(tester);
        plays = 1;
        bridge.hold = (call) async {
          final args = call.arguments;
          if (call.method == 'setRate') plays = args['rate'];
          if (call.method == 'open') plays = args['rate'] ?? plays;
          if (call.method == 'setNormalization') await trip?.future;
        };
        await pl.setPlaybackSpeed(1.5);
      }

      /// The sound of the open [gen], or of the last one, takes no speed.
      Future<void> refuseSpeed(WidgetTester tester, {int? gen}) async {
        final asked = plays;
        plays = 1;
        await bridge.send('rateRefused', {
          'asked': asked,
          'rate': 1.0,
        }, gen: gen);
        await tester.pump();
      }

      void both(double speed) {
        expect(plays, speed);
        expect(exo().state.rate, speed);
        expect(pl.playbackSpeed, speed);
      }

      /// [next] begins, and only then comes the refusal of the last sound.
      Future<void> cover(
        WidgetTester tester,
        Future<void> Function(WidgetTester) next,
      ) async {
        final last = bridge._gen! as int;
        trip = Completer();
        await next(tester);
        await refuseSpeed(tester, gen: last);
        expect(toasts, isEmpty);
        trip!.complete();
        trip = null;
        await tester.pump();
      }

      final opens = <String, Future<void> Function(WidgetTester)>{
        '下集': (tester) async {
          page.changeEpisode(2);
          await tester.pump();
        },
        '画质 or 音质': (tester) async {
          page.updatePlayer();
          await tester.pump();
        },
        'a retry': (tester) async {
          await cut(tester);
          await tester.pump(const Duration(seconds: 4));
        },
        'a fresh link': refuse,
        'a pick that waits for the fresh link': (tester) async {
          page.answer = Completer();
          await refuse(tester);
          page.updatePlayer();
          await answer(tester);
        },
        '重试': (tester) async {
          await bridge.error('decoder', code: 'DECODING_FAILED');
          await tester.pump();
          unawaited(pl.play());
          await tester.pump();
        },
        'a tap on 加载中': (tester) async {
          unawaited(pl.refreshPlayer());
          await tester.pump();
        },
      };
      for (final MapEntry(key: way, value: next) in opens.entries) {
        testWidgets('$way: the new sound takes it, or says why not', (
          tester,
        ) async {
          await pick(tester);
          await cover(tester, next);
          both(1.5);
          expect(toasts, isEmpty);

          await refuseSpeed(tester);
          both(1);
          expect(toasts, hasLength(1));
          // The same speed again is a pick again.
          await pl.setPlaybackSpeed(1.5);
          both(1.5);
          await close(tester);
        });
      }

      testWidgets('a live room plays at 1x, and the video after it at the '
          '倍速 again', (tester) async {
        await pick(tester);
        await cover(tester, (tester) async {
          PlPlayerController.getInstance(isLive: true);
          unawaited(
            pl.setDataSource(
              NetworkSource(
                videoSource: 'https://cdn/live.flv',
                audioSource: null,
              ),
              isLive: true,
            ),
          );
          await tester.pump();
        });
        expect(plays, 1);
        expect(exo().state.rate, 1);
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        expect(plays, 1);

        pl.isLive = false;
        page.changeEpisode(2);
        await tester.pump();
        both(1.5);
        await refuseSpeed(tester);
        both(1);
        expect(toasts, hasLength(1));
        await close(tester);
      });

      testWidgets('长按倍速 goes on over the next open until it is let go, or '
          'refused', (tester) async {
        for (final refused in [false, true]) {
          await pick(tester);
          await pl.setLongPressStatus(true);
          both(3);
          await cover(tester, opens['下集']!);
          both(3);
          expect(pl.longPressStatus.value, isTrue);
          if (refused) {
            await refuseSpeed(tester);
            both(1);
            expect(pl.longPressStatus.value, isFalse);
          }
          await pl.setLongPressStatus(false);
          both(refused ? 1 : 1.5);
          expect(toasts, hasLength(refused ? 1 : 0));
          await close(tester);
        }
      });

      testWidgets('a pick during the open\'s round trips counts', (
        tester,
      ) async {
        await pick(tester);
        await cover(tester, (tester) async {
          await opens['下集']!(tester);
          await pl.setPlaybackSpeed(2);
        });
        expect(bridge.lastOpen['rate'], 2);
        both(2);
        await close(tester);
      });

      test(
        'a player that the bridge could only make for this open has it',
        () async {
          final bridge = _Bridge();
          var works = false;
          bridge.hold = (call) async {
            if (call.method == 'create' && !works) {
              throw PlatformException(code: 'exo');
            }
          };
          final player = await TvExoPlayer.create(isLive: () => false);
          await player.setRate(1.5);
          works = true;
          await player.open(const Media(_videoUrl));
          expect(bridge.lastOpen['rate'], 1.5);
          await player.dispose();
        },
      );

      // `TvExoSpeedSinkTest` has what follows from it.
      test('Kotlin asks for it once it has the new media', () {
        final engine = File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
        ).readAsStringSync();
        expect(
          engine,
          matches(
            RegExp(
              r'p\.setMediaSource\(source, o\.startMs\)\s*\}\s*'
              r'speedPick\.onOpen\(p, speedSink, o\.gen, o\.rate\)',
            ),
          ),
        );
        expect(engine, contains('speedPick.onRefused(player, open, speed)'));
      });
    });
  });

  group('the video layer (M17.11 review)', () {
    testWidgets('a live room over a video page places the layer, and Back '
        'puts it back at the video page\'s box', (tester) async {
      final rects = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            if (call.method == 'layerRect') rects.add(call.arguments);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, null),
      );
      final player = await TvExoPlayer.create(isLive: () => false);
      final liveOn = ValueNotifier(false);
      addTearDown(liveOn.dispose);
      Widget box(double w) => SizedBox(
        width: w,
        height: w * 9 / 16,
        child: TvExoView(
          player: player,
          videoFit: VideoFitType.contain,
          alignment: Alignment.center,
        ),
      );
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder<bool>(
            valueListenable: liveOn,
            builder: (_, on, _) => Stack(
              children: [
                // The video page stays mounted under the live room.
                Positioned(left: 0, top: 0, child: box(1166)),
                if (on) Positioned(left: 0, top: 0, child: box(1920)),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      const video = {'l': 0, 't': 0, 'w': 1166, 'h': 656};
      const room = {'l': 0, 't': 0, 'w': 1920, 'h': 1080};
      expect(rects.last, video);
      liveOn.value = true;
      await tester.pump();
      await tester.pump();
      expect(rects.last, room);
      // The video page's box, off screen, doesn't move the layer back.
      await tester.pump(const Duration(seconds: 2));
      expect(rects.last, room);
      liveOn.value = false;
      await tester.pump();
      await tester.pump();
      expect(rects.last, video);
      await tester.pumpWidget(const SizedBox());
      expect(rects.last, isNull);
      await player.dispose();
    });
  });

  group('the stale frame and covered pages (M20.5)', () {
    test(
      'an open of other content covers the layer until its first frame; '
      'a quality change or a fresh link for the same video doesn\'t',
      () async {
        final bridge = _Bridge();
        Object? cid = 1;
        var live = false;
        final player = await TvExoPlayer.create(
          isLive: () => live,
          content: () => cid,
        );
        expect(player.covered.value, isTrue);
        await player.open(const Media(_videoUrl));
        expect(player.covered.value, isTrue);
        await bridge.send('firstFrame', {'ms': 500});
        expect(player.covered.value, isFalse);
        // Another quality of the same video, then a fresh link: the layer's
        // frame is this video's, at this place.
        await player.open(const Media('https://cdn/v-720.m4s?e=2'));
        expect(player.covered.value, isFalse);
        await player.open(const Media('https://cdn/v-720.m4s?e=3'));
        expect(player.covered.value, isFalse);
        // Back to an earlier page, which opens its own video.
        cid = 2;
        await player.open(const Media('https://cdn/other.m4s?e=1'));
        expect(player.covered.value, isTrue);
        // The earlier open's first frame, late, doesn't uncover it.
        await bridge.send('firstFrame', {
          'ms': 900,
        }, gen: bridge.opens[2]['gen']);
        expect(player.covered.value, isTrue);
        await bridge.send('firstFrame', {'ms': 700});
        expect(player.covered.value, isFalse);
        // A live room, then the video page again.
        live = true;
        await player.open(const Media('https://live/room.m3u8?k=1'));
        expect(player.covered.value, isTrue);
        await bridge.send('firstFrame', {'ms': 600});
        // Its own reconnect keeps the picture.
        await player.open(const Media('https://live/room.m3u8?k=2'));
        expect(player.covered.value, isFalse);
        live = false;
        await player.open(const Media('https://cdn/other.m4s?e=2'));
        expect(player.covered.value, isTrue);
        await player.dispose();
      },
    );

    test('听视频\'s end covers the layer until the picture is back, and only '
        'its end', () async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(
        isLive: () => false,
        content: () => 1,
      );
      await player.open(const Media(_videoUrl));
      await bridge.send('firstFrame', {'ms': 500});
      // Video already on: Media3 draws no new first frame, so no cover.
      player.setProperty('file-local-options/vid', 'auto');
      expect(player.covered.value, isFalse);
      player.setProperty('file-local-options/vid', 'no');
      expect(player.covered.value, isFalse);
      player.setProperty('file-local-options/vid', 'auto');
      expect(player.covered.value, isTrue);
      await bridge.send('firstFrame', {'ms': 60000});
      expect(player.covered.value, isFalse);
      // The page's own open turns the track back on too (a retry's doesn't:
      // M27.9).
      player.setProperty('file-local-options/vid', 'no');
      await player.open(const Media(_videoUrl), play: false);
      expect(player.covered.value, isTrue);
      await player.dispose();
    });

    test(
      'the decoder outlives a lost surface on a phone, not on the TV',
      () async {
        addTearDown(() => TvExoChoice.androidForTesting = null);
        final bridge = _Bridge();
        final off = await TvExoPlayer.create(isLive: () => false);
        expect(bridge.argsOf('create'), {'keepDecoder': false});
        await off.dispose();
        TvExoChoice.androidForTesting = true;
        final phone = await TvExoPlayer.create(isLive: () => false);
        expect(bridge.argsOf('create'), {'keepDecoder': true});
        await phone.dispose();
        TvPlatform.setTvModeForTesting(true);
        final tv = await TvExoPlayer.create(isLive: () => false);
        expect(bridge.argsOf('create'), {'keepDecoder': false});
        await tv.dispose();
      },
    );

    /// The hole under the view: cut (`BlendMode.clear`) to show the layer,
    /// or left unpainted, in the view's black.
    Object cut(bool cut) => cut
        ? (paints..something(
            (method, arguments) =>
                method == #drawRect &&
                (arguments[1] as Paint).blendMode == BlendMode.clear,
          ))
        : paintsNothing;

    RenderObject hole(WidgetTester tester) => tester.renderObject(
      find.descendant(
        of: find.byType(TvExoView),
        matching: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_HoleBox',
        ),
      ),
    );

    testWidgets('the view leaves the hole in its black while covered, and '
        'still places the layer', (tester) async {
      final rects = <Object?>[];
      final bridge = _Bridge()
        ..hold = (call) async {
          if (call.method == 'layerRect') rects.add(call.arguments);
        };
      final player = await TvExoPlayer.create(
        isLive: () => false,
        content: () => 1,
      );
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 1600,
              height: 900,
              child: TvExoView(
                player: player,
                videoFit: VideoFitType.contain,
                alignment: Alignment.center,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(rects.last, {'l': 0, 't': 0, 'w': 1600, 'h': 900});
      expect(hole(tester), cut(false));
      await player.open(const Media(_videoUrl));
      await bridge.send('firstFrame', {'ms': 500});
      await tester.pump();
      expect(hole(tester), cut(true));
      await player.open(const Media('https://cdn/next.m4s?e=1'));
      await tester.pump();
      expect(hole(tester), cut(true), reason: 'the same video, another link');
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });

    testWidgets('a page over the player lets the layer go and turns '
        'Flutter\'s surface opaque; a dialog doesn\'t; Back brings both back '
        '(S23)', (tester) async {
      final calls = <String>[];
      _Bridge().hold = (call) async {
        if (call.method == 'layerRect' || call.method == 'setTransparent') {
          calls.add('${call.method} ${call.arguments}');
        }
      };
      final player = await TvExoPlayer.create(isLive: () => false);
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final navigator = GlobalKey<NavigatorState>();
      Route<void> page(Widget child) => PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => child,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: navigator,
            onGenerateRoute: (_) => page(
              TvExoView(
                player: player,
                videoFit: VideoFitType.contain,
                alignment: Alignment.center,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      const screen = 'layerRect {l: 0, t: 0, w: 1920, h: 1080}';
      expect(calls, ['setTransparent true', screen]);
      calls.clear();

      // A dialog leaves the player on stage.
      unawaited(
        navigator.currentState!.push(
          RawDialogRoute<void>(
            pageBuilder: (_, _, _) => const SizedBox(width: 100, height: 100),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(calls, isEmpty);

      // A page: on stage while it slides in, off stage once it's there.
      unawaited(
        navigator.currentState!.push(
          page(const ColoredBox(color: Color(0xFF123456))),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(calls, isEmpty);
      await tester.pumpAndSettle();
      expect(calls, ['layerRect null', 'setTransparent false']);
      calls.clear();
      // The 500 ms tick sends nothing while off stage.
      await tester.pump(const Duration(seconds: 1));
      expect(calls, isEmpty);

      // Back: on stage as the page starts to leave.
      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump();
      expect(calls, ['setTransparent true', screen]);
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });
  });

  group('phone words and the failure screen on touch (M20.6)', () {
    test('the hung media service names the device', () {
      expect(
        TvExoPlayer.mediaServiceHungText,
        '本机的媒体服务没有响应，重启本机后才能播放视频',
      );
      TvPlatform.setTvModeForTesting(true);
      addTearDown(() => TvPlatform.setTvModeForTesting(false));
      expect(
        TvExoPlayer.mediaServiceHungText,
        '电视的媒体服务没有响应，重启电视后才能播放视频',
      );
    });

    testWidgets('off the TV, 重试 and 降低画质 are taps on the failure screen; '
        'on the TV it names the keys', (tester) async {
      final bridge = _Bridge(failOpen: true);
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      var lowered = 0;
      final hooks = TvExoHudHooks(
        lowerQuality: () => (label: '1080P 高清', run: () => lowered++),
        refetch: () => null,
      );
      TvExoPlayer.addHooks(hooks);
      addTearDown(() => TvExoPlayer.removeHooks(hooks));
      await player.open(const Media(_videoUrl));
      expect(player.failed.value, isNotNull);
      tester.view
        ..physicalSize = const Size(1280, 720)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget view() => Directionality(
        textDirection: TextDirection.ltr,
        child: TvExoView(
          player: player,
          videoFit: VideoFitType.contain,
          alignment: Alignment.center,
        ),
      );
      await tester.pumpWidget(view());
      expect(find.text('重试'), findsOneWidget);
      expect(find.text('降低画质（1080P 高清）'), findsOneWidget);
      expect(find.textContaining('按确认键'), findsNothing);

      await tester.tap(find.text('降低画质（1080P 高清）'));
      expect(lowered, 1);
      // A swipe that starts on a button isn't a tap.
      final opens = bridge.opens.length;
      await tester.drag(find.text('重试'), const Offset(0, 60));
      await tester.pump();
      expect(bridge.opens, hasLength(opens));
      // 重试 is the player's play, which reopens after a failure.
      bridge.failOpen = false;
      await tester.tap(find.text('重试'));
      await tester.pump();
      expect(bridge.opens, hasLength(opens + 1));
      expect(player.failed.value, isNull);
      expect(find.text('重试'), findsNothing);

      // The TV's remote.
      TvPlatform.setTvModeForTesting(true);
      addTearDown(() => TvPlatform.setTvModeForTesting(false));
      bridge.failOpen = true;
      await player.open(const Media(_videoUrl));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(view());
      expect(find.text('按 OK 重试　·　按下键降低画质（1080P 高清）'), findsOneWidget);
      expect(find.text('重试'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('pinch zoom and what ExoPlayer doesn\'t do on a phone (M20.7)', () {
    List<Object?> layerRects() {
      final rects = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, (call) async {
            if (call.method == 'layerRect') rects.add(call.arguments);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, null),
      );
      return rects;
    }

    testWidgets('a zoom above the hole\'s repaint boundary moves the layer '
        'on the next frame, scaled from its own size (S8)', (tester) async {
      final rects = layerRects();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // As upstream's MouseInteractiveViewer: a Transform the pinch
      // changes, over a RepaintBoundary around the video.
      final zoom = ValueNotifier<Matrix4>(Matrix4.identity());
      addTearDown(zoom.dispose);
      var holePaints = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 960,
              height: 540,
              child: ValueListenableBuilder<Matrix4>(
                valueListenable: zoom,
                builder: (_, m, child) => Transform(transform: m, child: child),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _CountPaints(() => holePaints++),
                    child: TvExoView(
                      player: player,
                      videoFit: VideoFitType.contain,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(rects.last, {'l': 0, 't': 0, 'w': 960, 'h': 540});
      final paints = holePaints;
      final sent = rects.length;

      // 2× about the box's middle, as a pinch there does.
      zoom.value = Matrix4.identity()
        ..translateByDouble(-480, -270, 0, 1)
        ..scaleByDouble(2, 2, 1, 1);
      await tester.pump();
      expect(holePaints, paints, reason: 'the zoom repaints nothing below');
      expect(rects.length, sent + 1);
      expect(rects.last, {
        'l': -480,
        't': -270,
        'w': 1920,
        'h': 1080,
        'lw': 960,
        'lh': 540,
      });
      // Each frame of the pinch, once.
      zoom.value = Matrix4.identity()
        ..translateByDouble(-240, -135, 0, 1)
        ..scaleByDouble(1.5, 1.5, 1, 1);
      await tester.pump();
      expect(rects.length, sent + 2);
      expect(rects.last, {
        'l': -240,
        't': -135,
        'w': 1440,
        'h': 810,
        'lw': 960,
        'lh': 540,
      });
      // Frames that move nothing send nothing.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 1));
      expect(rects.length, sent + 2);
      // 还原屏幕: back to the box, with no layout size of its own.
      zoom.value = Matrix4.identity();
      await tester.pump();
      expect(rects.last, {'l': 0, 't': 0, 'w': 960, 'h': 540});
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('the inline player in portrait on a phone places the layer '
        'in physical pixels (S8)', (tester) async {
      final rects = layerRects();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      // `<phone>`: 1440×3200 at 3.5.
      tester.view
        ..physicalSize = const Size(1440, 3200)
        ..devicePixelRatio = 3.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Padding(
            // Under the status bar.
            padding: const EdgeInsets.only(top: 40),
            child: Align(
              alignment: Alignment.topCenter,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: TvExoView(
                  player: player,
                  videoFit: VideoFitType.contain,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(rects.last, {'l': 0, 't': 140, 'w': 1440, 'h': 810});
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    test('画面比例\'s touch menus offer ExoPlayer\'s fits, and name a stored '
        'one it can\'t show as 自动 (S22)', () async {
      _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      expect(TvExoView.fitsFor(player), TvExoView.supportedFits);
      expect(TvExoView.fitsFor(null), VideoFitType.values);
      expect(
        TvExoView.fitShown(player, VideoFitType.cover),
        VideoFitType.contain,
      );
      expect(
        TvExoView.fitShown(player, VideoFitType.ratio_4x3),
        VideoFitType.ratio_4x3,
      );
      expect(
        TvExoView.fitShown(null, VideoFitType.cover),
        VideoFitType.cover,
      );
    });

    test(
      'the 截图 button\'s tap says ExoPlayer can\'t take one, at once',
      () async {
        final toasts = <String>[];
        TvExoPlayer.screenshotToast = toasts.add;
        addTearDown(() => TvExoPlayer.screenshotToast = (_) {});
        _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        addTearDown(player.dispose);
        expect(TvExoPlayer.refuseScreenshot(player), isTrue);
        expect(toasts, ['ExoPlayer 的画面无法截图，长按截图按钮可动态截图']);
        expect(TvExoPlayer.refuseScreenshot(null), isFalse);
        expect(toasts, hasLength(1));
      },
    );

    test('the hooks in upstream\'s files', () {
      String read(String path) => File(path).readAsStringSync();
      expect(
        read('lib/plugin/pl_player/controller.dart'),
        contains(
          '  Future<void> takeScreenshot() async {\n'
          '    // TV: no screenshot of ExoPlayer\'s video layer (M20.7).\n'
          '    if (TvExoPlayer.refuseScreenshot(videoPlayerController)) return;',
        ),
      );
      expect(
        read('lib/plugin/pl_player/view/view.dart'),
        contains(
          'return TvExoView.fitsFor(plPlayerController.videoPlayerController)',
        ),
      );
      expect(
        read('lib/pages/live_room/widgets/bottom_control.dart'),
        contains('return TvExoView.fitsFor('),
      );
    });

    test('the bridge moves and scales the layer for a zoom, keeping its '
        'surface\'s size', () {
      // The math is TvExoLayerPlace's (TvExoLayerPlaceTest, M21.3); this
      // keeps the layer using it.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoSurfaceHost.kt',
      ).readAsStringSync();
      final layer = kotlin.substring(
        kotlin.indexOf('fun layerRect(rect: Map<*, *>?) {'),
        kotlin.indexOf('fun setTransparent(on: Boolean)'),
      );
      for (final line in [
        'TvExoLayerPlace.of(rect, transforms = Build.VERSION.SDK_INT >= '
            'Build.VERSION_CODES.N)',
        'view.layoutParams = FrameLayout.LayoutParams(place.layoutWidth, '
            'place.layoutHeight)',
        'view.translationX = place.translationX',
        'view.scaleX = place.scaleX',
        'view.scaleY = place.scaleY',
      ]) {
        expect(layer, contains(line));
      }
      final place = kotlin.substring(
        kotlin.indexOf('object TvExoLayerPlace {'),
      );
      expect(
        place,
        contains('val layoutWidth = (rect["lw"] as? Number)?.toInt() ?: width'),
      );
    });

    test('the window is black behind the hole while a player view is up, '
        'so a zoom\'s trailing edge isn\'t the theme\'s white (M20.8)', () {
      // Views need Android; the user's look on <phone-2> is the record.
      // This keeps the black from going missing.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoSurfaceHost.kt',
      ).readAsStringSync();
      final apply = kotlin.substring(
        kotlin.indexOf('private fun applyTransparent(on: Boolean): Boolean {'),
        kotlin.indexOf('private fun findFlutterSurface('),
      );
      expect(apply, contains('behindHole(content, on)'));
      expect(
        apply,
        contains('content.background = ColorDrawable(Color.BLACK)'),
      );
      expect(apply, contains('content.background = contentBackground'));
      final attach = kotlin.substring(
        kotlin.indexOf('fun attach(newActivity: Activity) {'),
        kotlin.indexOf('companion object {'),
      );
      expect(attach, contains('blackBehind = false'));
    });

    test('a phone whose decoder went with the surface seeks where it plays '
        'on the next one, from the keyframe it kept (M20.8), and a paused '
        'video on every device (M20.10)', () {
      // The rule is TvExoRules.seekOnRebind (TvExoRulesTest), the flags are
      // TvExoSurfaceState's (TvExoSurfaceStateTest), and what the engine
      // asks of the player, in its order, is TvExoPausedPictureTest's; Home
      // and back on the devices is the record. This keeps the wiring.
      final kotlin = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
      ).readAsStringSync();
      expect(kotlin, contains('load.keepKeyframe = keepDecoder'));
      expect(kotlin, contains('.also { surfaceState.detached = it }'));
      // The layer's last surface goes (TvExoSurfaceHost.surfaceDestroyed).
      final host = File(
        'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoSurfaceHost.kt',
      ).readAsStringSync();
      final destroyed = host.substring(
        host.indexOf('override fun surfaceDestroyed('),
        host.indexOf('fun layerRect('),
      );
      expect(
        destroyed,
        contains('if (sink.lose(surface, others = surfaces.isNotEmpty())) {'),
      );
      final lose = kotlin.substring(
        kotlin.indexOf('override fun lose(surface: Surface, others: Boolean)'),
        kotlin.indexOf('override fun drop()'),
      );
      expect(
        lose,
        contains(
          'player?.clearVideoSurface(surface)\n'
          '        surfaceState.onLost(others, player?.playbackState)',
        ),
      );
      // Whether a decoder that stayed is past the paused picture: a frame
      // drawn while the renderer stands still, until it plays again.
      final renderer = kotlin.substring(
        kotlin.indexOf('override fun onStarted() {'),
        kotlin.indexOf('override fun handleMessage('),
      );
      expect(
        renderer,
        allOf(
          contains(
            'super.onStarted()\n'
            '            surfaceState.drawnStill = false',
          ),
          contains(
            'if (state != Renderer.STATE_STARTED) '
            'surfaceState.drawnStill = true',
          ),
        ),
      );
      // The app's own pause for the background, from "Home with 后台播放 off".
      expect(
        File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoPlayer.kt',
        ).readAsStringSync(),
        contains(
          '"playsOnReturn" -> {\n'
          '                    engine.playsOnReturn()',
        ),
      );
      // A new media starts from its own keyframe: no extra seek.
      final open = kotlin.substring(
        kotlin.indexOf('fun open(o: Open, begin: () -> Unit) {'),
        kotlin.indexOf('val hls = o.hls'),
      );
      expect(open, contains('surfaceState.onOpen()'));
      expect(
        File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoLoadControl.kt',
        ).readAsStringSync(),
        allOf(
          contains(
            'override fun retainBackBufferFromKeyframe(playerId: PlayerId): '
            'Boolean = keepKeyframe',
          ),
          contains(
            // The sound for the step, with a playing video's own way (`M27.21`).
            'override fun getBackBufferDurationUs(playerId: PlayerId): Long = '
            '40_000',
          ),
        ),
      );
    });
  });

  group('the zoom ends with fullscreen and in 画中画 (M20.13)', () {
    final player = find.byType(PLVideoPlayer);

    /// The zoom of the player's video, from its `Transform`.
    Matrix4 zoomOf(WidgetTester tester) => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byType(MouseInteractiveViewer),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform;

    /// Upstream's player view over ExoPlayer, in a box of the screen's size
    /// in fullscreen and of the small player's otherwise, as its page lays
    /// it out.
    Future<_ZoomController> pumpView(
      WidgetTester tester, {
      bool fullScreen = true,
    }) async {
      _Bridge();
      final exo = await TvExoPlayer.create(isLive: () => true);
      addTearDown(exo.dispose);
      tester.view
        ..physicalSize = const Size(960, 540)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final pl = _ZoomController(exo)..isFullScreen.value = fullScreen;
      final toolbar = AnimationController(vsync: tester, value: 1);
      addTearDown(toolbar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: Obx(
              () => SizedBox(
                width: pl.isFullScreen.value ? 960 : 480,
                height: pl.isFullScreen.value ? 540 : 270,
                child: PLVideoPlayer(
                  plPlayerController: pl,
                  toolbarAnimCtr: toolbar,
                  headerControl: const SizedBox.shrink(),
                  bottomControl: const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(zoomOf(tester), Matrix4.identity());
      return pl;
    }

    /// Two fingers down on the video, moved apart to a zoom right of its
    /// middle. They stay down.
    Future<(TestGesture, TestGesture)> pinch(WidgetTester tester) async {
      final center = tester.getCenter(player);
      final a = await tester.startGesture(center + const Offset(20, 0));
      final b = await tester.startGesture(center + const Offset(120, 0));
      for (var i = 1; i <= 5; i++) {
        final at = Duration(milliseconds: 16 * i);
        await a.moveBy(const Offset(-4, 0), timeStamp: at);
        await b.moveBy(const Offset(4, 0), timeStamp: at);
        await tester.pump(const Duration(milliseconds: 16));
      }
      return (a, b);
    }

    /// Lets go after holding still, so that no fling follows.
    Future<void> lift(
      WidgetTester tester,
      (TestGesture, TestGesture) fingers,
    ) async {
      await tester.pump(const Duration(milliseconds: 200));
      await fingers.$1.up();
      await fingers.$2.up();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('leaving fullscreen takes the zoom and 还原屏幕 off the small '
        'player', (tester) async {
      final pl = await pumpView(tester);
      await lift(tester, await pinch(tester));
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(1.2));
      expect(zoomOf(tester).getTranslation().x, isNot(0));
      expect(find.text('还原屏幕'), findsOneWidget);

      pl.isFullScreen.value = false;
      await tester.pump();
      expect(zoomOf(tester), Matrix4.identity());
      expect(find.text('还原屏幕'), findsNothing);

      // The small player zooms as before, and so does fullscreen.
      await lift(tester, await pinch(tester));
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(1.2));
      expect(find.text('还原屏幕'), findsOneWidget);
      await close(tester);
    });

    testWidgets('entering fullscreen keeps a zoom made on the small player', (
      tester,
    ) async {
      final pl = await pumpView(tester, fullScreen: false);
      await lift(tester, await pinch(tester));
      final zoom = zoomOf(tester);
      expect(zoom.getMaxScaleOnAxis(), greaterThan(1.2));

      pl.isFullScreen.value = true;
      await tester.pump();
      expect(zoomOf(tester), zoom);
      expect(find.text('还原屏幕'), findsOneWidget);
      await close(tester);
    });

    testWidgets('还原屏幕\'s animation doesn\'t write over the reset', (
      tester,
    ) async {
      final pl = await pumpView(tester);
      await lift(tester, await pinch(tester));
      await tester.tap(find.text('还原屏幕'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(zoomOf(tester), isNot(Matrix4.identity()));

      pl.isFullScreen.value = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(zoomOf(tester), Matrix4.identity());
      }
      await close(tester);
    });

    testWidgets('nor does a pinch\'s fling, or a pinch that is still going', (
      tester,
    ) async {
      final pl = await pumpView(tester);
      // Let go while the fingers move: the zoom flings on.
      final fingers = await pinch(tester);
      await fingers.$1.up();
      await fingers.$2.up();
      await tester.pump();
      final released = zoomOf(tester).getMaxScaleOnAxis();
      await tester.pump(const Duration(milliseconds: 32));
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(released));
      pl.isFullScreen.value = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(zoomOf(tester), Matrix4.identity());
        expect(find.text('还原屏幕'), findsNothing);
      }

      // The phone turned upright under the fingers.
      pl.isFullScreen.value = true;
      await tester.pump();
      final (a, b) = await pinch(tester);
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(1.2));
      pl.isFullScreen.value = false;
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await a.moveBy(const Offset(-4, 0));
        await b.moveBy(const Offset(4, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(zoomOf(tester), Matrix4.identity());
        expect(find.text('还原屏幕'), findsNothing);
      }
      await lift(tester, (a, b));
      expect(zoomOf(tester), Matrix4.identity());
      await close(tester);
    });

    /// 画中画 starts or ends as on a phone: the flag, which tells nobody, and
    /// then the window's new size. The page lays the player out over all of it.
    void pip(WidgetTester tester, _ZoomController pl, {required bool on}) {
      pl.isPipMode = on;
      tester.view.physicalSize = on
          ? const Size(320, 180)
          : const Size(960, 540);
    }

    for (final full in [true, false]) {
      final from = full ? 'fullscreen' : 'small player';
      testWidgets('画中画 from a zoomed $from shows the whole picture, and so '
          'does coming back', (tester) async {
        final pl = await pumpView(tester, fullScreen: full);
        await lift(tester, await pinch(tester));
        final zoom = zoomOf(tester);
        expect(zoom.getMaxScaleOnAxis(), greaterThan(1.2));

        // Another size alone, as in split screen, keeps the zoom.
        tester.view.physicalSize = const Size(900, 500);
        await tester.pump();
        expect(zoomOf(tester), zoom);
        expect(find.text('还原屏幕'), findsOneWidget);

        // The small window's first frame has none.
        pip(tester, pl, on: true);
        await tester.pump();
        expect(tester.getSize(player), const Size(320, 180));
        expect(zoomOf(tester), Matrix4.identity());
        expect(find.text('还原屏幕'), findsNothing);

        pip(tester, pl, on: false);
        await tester.pump();
        expect(pl.isFullScreen.value, full);
        expect(
          tester.getSize(player),
          full ? const Size(960, 540) : const Size(480, 270),
        );
        expect(zoomOf(tester), Matrix4.identity());
        expect(find.text('还原屏幕'), findsNothing);

        // It zooms as before.
        await lift(tester, await pinch(tester));
        expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(1.2));
        expect(find.text('还原屏幕'), findsOneWidget);
        await close(tester);
      });
    }

    testWidgets('还原屏幕\'s animation or a fling from before 画中画 brings no '
        'zoom back, there or after it', (tester) async {
      final pl = await pumpView(tester);

      Future<void> thereAndBack() async {
        for (final on in [true, false]) {
          pip(tester, pl, on: on);
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(zoomOf(tester), Matrix4.identity());
            expect(find.text('还原屏幕'), findsNothing);
          }
        }
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(zoomOf(tester), Matrix4.identity());
          expect(find.text('还原屏幕'), findsNothing);
        }
      }

      await lift(tester, await pinch(tester));
      await tester.tap(find.text('还原屏幕'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(zoomOf(tester), isNot(Matrix4.identity()));
      await thereAndBack();

      final fingers = await pinch(tester);
      await fingers.$1.up();
      await fingers.$2.up();
      await tester.pump();
      final released = zoomOf(tester).getMaxScaleOnAxis();
      await tester.pump(const Duration(milliseconds: 32));
      expect(zoomOf(tester).getMaxScaleOnAxis(), greaterThan(released));
      await thereAndBack();
      await close(tester);
    });

    testWidgets('画中画 on a TV leaves the controller as it was', (tester) async {
      addTearDown(tester.view.reset);
      final zoomed = Matrix4.diagonal3Values(2, 2, 1);
      for (final tv in [true, false]) {
        TvPlatform.setTvModeForTesting(tv);
        final button = true.obs;
        final zoom = TvPlayerZoom(true.obs, button, () => true)..value = zoomed;
        tester.view.physicalSize = Size(320, tv ? 180 : 181);
        expect(zoom.value, tv ? zoomed : Matrix4.identity());
        expect(button.value, tv);
        zoom.dispose();
        // Nothing left behind after the view has gone.
        button.value = true;
        tester.view.physicalSize = const Size(960, 540);
        expect(button.value, isTrue);
      }
    });

    testWidgets('on a TV it is a plain TransformationController', (
      tester,
    ) async {
      final zoomed = Matrix4.diagonal3Values(2, 2, 1);
      for (final tv in [true, false]) {
        TvPlatform.setTvModeForTesting(tv);
        final full = true.obs;
        final button = true.obs;
        final zoom = TvPlayerZoom(full, button, () => false)..value = zoomed;
        full.value = false;
        expect(zoom.value, tv ? zoomed : Matrix4.identity());
        expect(button.value, tv);
        zoom.dispose();
        // Nothing left behind after the view has gone.
        full
          ..value = true
          ..value = false;
      }
    });
  });

  group('Home with 后台播放 off (M20.10)', () {
    /// Upstream's player view over ExoPlayer, playing. Only its lifecycle
    /// hook counts here, which the binding calls on a phone or a TV.
    Future<(_Bridge, _BackgroundController, WidgetsBindingObserver)> pumpView(
      WidgetTester tester,
    ) async {
      final bridge = _Bridge();
      final exo = await TvExoPlayer.create(isLive: () => false);
      addTearDown(exo.dispose);
      await exo.open(const Media(_videoUrl));
      await bridge.state(_ready);
      final pl = _BackgroundController(exo);
      final toolbar = AnimationController(vsync: tester, value: 1);
      addTearDown(toolbar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: PLVideoPlayer(
            plPlayerController: pl,
            toolbarAnimCtr: toolbar,
            headerControl: const SizedBox.shrink(),
            bottomControl: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      bridge.calls.clear();
      return (
        bridge,
        pl,
        tester.state(find.byType(PLVideoPlayer)) as WidgetsBindingObserver,
      );
    }

    void homeAndBack(WidgetsBindingObserver view) => const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(view.didChangeAppLifecycleState);

    testWidgets('the bridge hears that the video plays on before the app\'s '
        'own pause', (tester) async {
      // Its surface can be back before the play, and there a video the user
      // paused seeks (TvExoSurfaceStateTest, TvExoPausedPictureTest).
      final (bridge, _, view) = await pumpView(tester);
      homeAndBack(view);
      expect(bridge.methods, ['playsOnReturn', 'pause', 'play']);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a video the user paused, and one that plays on in the '
        'background, say nothing', (tester) async {
      final (bridge, pl, view) = await pumpView(tester);
      await pl.pause();
      homeAndBack(view);
      expect(bridge.methods, ['pause']);

      await pl.play();
      bridge.calls.clear();
      pl.continuePlayInBackground.value = true;
      homeAndBack(view);
      expect(bridge.methods, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    test('mpv has no such call', () {
      final bridge = _Bridge();
      TvExoPlayer.playsOnReturn(_NotExo());
      expect(bridge.methods, isEmpty);
    });
  });

  group('non-wide video on the TV\'s 图像比例 自动 (M19.1)', () {
    const screen = Rect.fromLTWH(0, 0, 1920, 1080);
    // A 9:16 video contained in a 1920 × 1080 box.
    final vertical = Rect.fromCenter(
      center: screen.center,
      width: 1080 * 1080 / 1920,
      height: 1080,
    );

    test('a source the TV doesn\'t call wide gets a layer 4/3 as wide, '
        'centred on the hole', () {
      final layer = TvExoView.layerRect(
        vertical,
        const Size(1080, 1920),
        widen: true,
      );
      expect(layer.center, vertical.center);
      expect(layer.height, vertical.height);
      expect(layer.width, closeTo(810, 1e-9));
      // The TV draws it in the middle 3/4 (`x:1250 w:7500`): the hole.
      expect(layer.width * 3 / 4, closeTo(vertical.width, 1e-9));
      // A 4:3 source contained in the screen: the layer is the screen.
      final fourThree = Rect.fromCenter(
        center: screen.center,
        width: 1440,
        height: 1080,
      );
      expect(
        TvExoView.layerRect(fourThree, const Size(1440, 1080), widen: true),
        screen,
      );
    });

    test('a wide source, an unknown size or the switch off keep the hole', () {
      for (final (video, widen) in <(Size?, bool)>[
        (const Size(1920, 1080), true),
        (const Size(1920, 800), true),
        // 16:10 is past the line measured on the TV.
        (const Size(1728, 1080), true),
        (null, true),
        (Size.zero, true),
        (const Size(1080, 1920), false),
      ]) {
        expect(
          TvExoView.layerRect(vertical, video, widen: widen),
          vertical,
          reason: '$video $widen',
        );
      }
      expect(TvExoView.tvCallsWide(const Size(1440, 1080)), isFalse);
      expect(TvExoView.tvCallsWide(const Size(1080, 1080)), isFalse);
    });

    test('the wide line is where the TV drew it (M19.1, measured)', () {
      // `<physical-tv>` on 2026-11-30, ×1080 clips: bIsWideRatio 0 up to
      // 1660 wide, 1 from 1666 (and 1080 × 1920 is 0).
      for (final w in [1440, 1620, 1650, 1660]) {
        expect(
          TvExoView.tvCallsWide(Size(w.toDouble(), 1080)),
          isFalse,
          reason: '$w',
        );
      }
      for (final w in [1666, 1674, 1700, 1728, 1800, 1920]) {
        expect(
          TvExoView.tvCallsWide(Size(w.toDouble(), 1080)),
          isTrue,
          reason: '$w',
        );
      }
      expect(TvExoView.tvCallsWide(const Size(1080, 1920)), isFalse);
      // 3:2 is widened now, so it fills its hole instead of 3/4 of it.
      const hole = Rect.fromLTWH(150, 0, 1620, 1080);
      expect(
        TvExoView.layerRect(hole, const Size(1620, 1080), widen: true).width,
        closeTo(2160, 1e-9),
      );
    });

    test('with the layer widened, a non-wide video fits in the middle 3/4 '
        'of the box, in every 画面比例 (the user\'s look, 2026-12-03)', () {
      const box = Size(1920, 1080);
      Rect fit(Size video, VideoFitType f, {bool widen = true}) =>
          TvExoView.fitRect(
            box: box,
            video: video,
            fit: f,
            alignment: Alignment.center,
            widen: widen,
          );
      void near(Rect actual, Rect expected) {
        for (final (a, e) in [
          (actual.left, expected.left),
          (actual.top, expected.top),
          (actual.width, expected.width),
          (actual.height, expected.height),
        ]) {
          expect(a, closeTo(e, 1e-6), reason: '$actual vs $expected');
        }
      }

      const v916 = Size(1080, 1920);
      // 自动 and 限制 were already inside it, and 4:3 was it.
      near(fit(v916, VideoFitType.contain), vertical);
      near(fit(v916, VideoFitType.scaleDown), vertical);
      const middle = Rect.fromLTWH(240, 0, 1440, 1080);
      near(fit(v916, VideoFitType.ratio_4x3), middle);
      near(fit(const Size(1440, 1080), VideoFitType.contain), middle);
      // 拉伸 fills the middle 3/4, the widest the TV draws it, and 16:9 keeps
      // its shape there. Before, both were 1920 wide, and the TV drew them as
      // the 4:3 box.
      near(fit(v916, VideoFitType.fill), middle);
      near(
        fit(v916, VideoFitType.ratio_16x9),
        const Rect.fromLTWH(240, 135, 1440, 810),
      );
      // A 3:2 video on 自动 isn't squeezed to 4:3.
      near(
        fit(const Size(1620, 1080), VideoFitType.contain),
        const Rect.fromLTWH(240, 60, 1440, 960),
      );
      // The widened layer stays on screen for every fit and source.
      for (final video in const [
        Size(1080, 1920),
        Size(1440, 1080),
        Size(1620, 1080),
        Size(1544, 1080),
        Size(1080, 1080),
      ]) {
        for (final f in TvExoView.supportedFits) {
          final layer = TvExoView.layerRect(
            fit(video, f),
            video,
            widen: true,
          );
          final why = '$video $f';
          expect(layer.left, greaterThanOrEqualTo(-1e-9), reason: why);
          expect(layer.right, lessThanOrEqualTo(1920 + 1e-9), reason: why);
          expect(layer.width * 3 / 4, closeTo(fit(video, f).width, 1e-9));
        }
      }
      // A wide source, or the switch off, fits the whole box as before.
      near(fit(const Size(1920, 1080), VideoFitType.fill), screen);
      near(fit(const Size(1920, 1080), VideoFitType.ratio_4x3), middle);
      near(fit(v916, VideoFitType.fill, widen: false), screen);
      near(fit(v916, VideoFitType.ratio_16x9, widen: false), screen);
    });

    Future<(TvExoPlayer, _Bridge)> mount(
      WidgetTester tester, {
      VideoFitType fit = VideoFitType.contain,
    }) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      tester.view
        ..physicalSize = const Size(1920, 1080)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TvExoView(
            player: player,
            videoFit: fit,
            alignment: Alignment.center,
          ),
        ),
      );
      await player.open(const Media('https://cdn/v.m4s'));
      await bridge.state(_ready);
      await tester.pump();
      return (player, bridge);
    }

    List<Object?> rects(_Bridge bridge) => [
      for (final c in bridge.calls)
        if (c.method == 'layerRect') c.arguments,
    ];

    testWidgets('the layer follows a new video size at once, without the '
        '500 ms tick (N4)', (tester) async {
      TvExoSettings.socMaker = null;
      final (player, bridge) = await mount(tester);
      await bridge.send('videoSize', {'w': 1920, 'h': 1080});
      await tester.pump();
      expect(rects(bridge).last, {'l': 0, 't': 0, 'w': 1920, 'h': 1080});
      await bridge.send('videoSize', {'w': 1080, 'h': 1920});
      await tester.pump();
      // The emulator and other SoCs: the layer is the hole.
      expect(rects(bridge).last, {'l': 656, 't': 0, 'w': 608, 'h': 1080});
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });

    testWidgets('on a MediaTek SoC the layer of a vertical video is made '
        'wider, and a wide one keeps its hole', (tester) async {
      TvExoSettings.socMaker = 'Mediatek';
      addTearDown(() => TvExoSettings.socMaker = null);
      final (player, bridge) = await mount(tester);
      await bridge.send('videoSize', {'w': 1080, 'h': 1920});
      await tester.pump();
      expect(rects(bridge).last, {'l': 555, 't': 0, 'w': 810, 'h': 1080});
      await bridge.send('videoSize', {'w': 3840, 'h': 2160});
      await tester.pump();
      expect(rects(bridge).last, {'l': 0, 't': 0, 'w': 1920, 'h': 1080});
      // The switch in 音视频设置 turns it off; the view reads it as it builds.
      await GStorage.setting.put(TvExoSettings.widenKey, false);
      addTearDown(() => GStorage.setting.delete(TvExoSettings.widenKey));
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TvExoView(
            key: UniqueKey(),
            player: player,
            videoFit: VideoFitType.contain,
            alignment: Alignment.center,
          ),
        ),
      );
      await bridge.send('videoSize', {'w': 1080, 'h': 1920});
      await tester.pump();
      expect(rects(bridge).last, {'l': 656, 't': 0, 'w': 608, 'h': 1080});
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });

    testWidgets('on a MediaTek SoC, 拉伸 on a vertical video keeps the '
        'layer on screen (the user\'s look, 2026-12-03)', (tester) async {
      TvExoSettings.socMaker = 'Mediatek';
      addTearDown(() => TvExoSettings.socMaker = null);
      final (player, bridge) = await mount(tester, fit: VideoFitType.fill);
      await bridge.send('videoSize', {'w': 1080, 'h': 1920});
      await tester.pump();
      // The hole is the middle 3/4 and the layer the screen, where the TV
      // draws the picture in that middle. Before, the layer was 2560 wide.
      expect(rects(bridge).last, {'l': 0, 't': 0, 'w': 1920, 'h': 1080});
      await bridge.send('videoSize', {'w': 1920, 'h': 1080});
      await tester.pump();
      expect(rects(bridge).last, {'l': 0, 't': 0, 'w': 1920, 'h': 1080});
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });

    testWidgets('pixels that aren\'t square fit at their shown width', (
      tester,
    ) async {
      TvExoSettings.socMaker = 'Mediatek';
      addTearDown(() => TvExoSettings.socMaker = null);
      final (player, bridge) = await mount(tester);
      // 1440 × 1080 anamorphic, shown as 16:9.
      await bridge.send('videoSize', {'w': 1440, 'h': 1080, 'par': 4 / 3});
      await tester.pump();
      expect(rects(bridge).last, {'l': 0, 't': 0, 'w': 1920, 'h': 1080});
      expect(player.videoSize.value, const Size(1920, 1080));
      expect(player.state.width, 1440);
      expect(player.state.videoParams.dw, 1920);
      expect(player.state.videoParams.aspect, closeTo(16 / 9, 1e-9));
      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });
  });

  group('the view after dispose (M19.16, lead 9)', () {
    testWidgets('a view still mounted when its player is disposed rebuilds '
        'without subscribing again', (tester) async {
      _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final width = ValueNotifier(400.0);
      addTearDown(width.dispose);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder<double>(
            valueListenable: width,
            builder: (_, w, _) => Center(
              child: SizedBox(
                width: w,
                height: 225,
                child: TvExoView(
                  player: player,
                  videoFit: VideoFitType.contain,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),
        ),
      );
      expect(identical(player.viewState, player.viewState), isTrue);
      // Upstream disposes the player a frame before the page goes.
      await player.dispose();
      width.value = 500;
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('live rooms', () {
    test('ExoPlayer\'s open no longer carries liveAccel or liveHosts '
        '(moved to RipperPlayer.openLive in M18.6)', () async {
      final bridge = _Bridge();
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      final errors = _errors(player);
      await player.open(const Media('https://live/room.m3u8?k=1'));
      await bridge.state(_ready);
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
      expect(errors.where(_upstreamRetries), isEmpty);
      expect(errors.where((e) => e.startsWith('Failed to open')), isEmpty);
      await player.dispose();
    });

    testWidgets('a live room that falls out of its window rejoins at once, '
        'and the budget still holds', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(_ready);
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(_ready);
      await bridge.state(_ended);
      expect(player.state.completed, isFalse);
      expect(player.state.buffering, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(bridge.opens, hasLength(2));
      // Each end that never plays again spends one try.
      for (var i = 1; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.state(_ended);
        await tester.pump(const Duration(seconds: 1));
      }
      await bridge.state(_ended);
      expect(player.failed.value, '直播已断开，重连失败');
      await player.dispose();
    });

    testWidgets('a live end reported twice still gets five reconnects '
        '(V5, M19.13)', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(_ready);
      // The bridge reports the end from both the state change and the
      // isPlaying change.
      for (var i = 0; i < TvExoPlayer.liveAttempts; i++) {
        await bridge.state(_ended);
        await bridge.state(_ended);
        expect(player.failed.value, isNull, reason: 'end ${i + 1}');
        await tester.pump(const Duration(seconds: 1));
        expect(bridge.opens, hasLength(i + 2));
      }
      await bridge.state(_ended);
      expect(player.failed.value, '直播已断开，重连失败');
      await player.dispose();
    });

    test('a live room\'s buffer is 直播缓冲大小, or twice 缓冲大小 when it\'s 0, '
        'and 直播缓冲时长 with 0 for no limit', () async {
      final bridge = _Bridge();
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await bridge.state(_ended);
      expect(player.state.completed, isTrue);
      expect(player.state.playing, isFalse);
      // As mpv's keep-open: paused at the end.
      expect(bridge.methods.last, 'pause');

      var mark = bridge.calls.length;
      await player.seek(const Duration(seconds: 30));
      expect(player.state.completed, isFalse);
      expect(player.state.playing, isFalse);
      expect(bridge.methods.sublist(mark), ['seek']);
      await bridge.state(_ready, play: false);
      expect(player.state.playing, isFalse);

      // The end again, then Play (upstream's toggle).
      await bridge.state(_ended, play: false);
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(_ready);
      final mark = bridge.calls.length;
      await bridge.state(_ended);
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final seen = <bool>[];
      final sub = player.stream.buffering.listen(seen.add);
      await player.open(const Media(_videoUrl), play: false);
      await bridge.state(_ready);
      await bridge.state(_buffering);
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var gate = Completer<void>();
      bridge.hold = (call) async {
        if (call.method == 'setNormalization') await gate.future;
      };
      final opening = player.open(const Media(_videoUrl));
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
      expect(videos, [_videoUrl, 'https://cdn/b.m4s']);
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
      final bridge = _Bridge();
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
      await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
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

  group('error wording', () {
    String text(Map args, {bool live = false, int? retried}) =>
        TvExoPlayer.failureText(args, live: live, retried: retried);

    test('each kind the bridge sends has its own words', () {
      expect(
        text({'kind': 'unsupported', 'dolbyVision': true, 'profile': 7}),
        '此设备没有可播放该杜比视界视频（Profile 7）的解码器，已停止播放',
      );
      expect(
        text({'kind': 'unsupported', 'width': 7680, 'height': 4320}),
        '此设备的解码器不支持该视频流（未知编码 7680×4320），已停止播放',
      );
      expect(
        text({'kind': 'format', 'code': 'PARSING_CONTAINER_MALFORMED'}),
        '无法解析该视频流（PARSING_CONTAINER_MALFORMED），已停止播放',
      );
      expect(text({'kind': 'decoder'}), '解码器出错（decoder），已停止播放');
      expect(
        text({'kind': 'audio', 'code': 'AUDIO_TRACK_INIT_FAILED'}),
        '音频输出出错（AUDIO_TRACK_INIT_FAILED），已停止播放',
      );
      expect(text({'kind': 'ended'}, live: true), '直播已断开，重连失败');
      expect(text({'kind': 'other'}), 'ExoPlayer 播放失败（other），已停止播放');
    });

    test('an HTTP status is named before the code, and a spent budget says '
        'how many tries', () {
      expect(
        text({'kind': 'http', 'status': 403, 'code': 'IO_BAD_HTTP_STATUS'}),
        'ExoPlayer 播放失败（HTTP 403），已停止播放',
      );
      expect(
        text({'kind': 'http', 'status': 403}, retried: 3),
        '视频链接打开失败（HTTP 403），已重试 3 次',
      );
      expect(
        text({'kind': 'behindLiveWindow'}, live: true, retried: 5),
        '直播连接失败（behindLiveWindow），已重试 5 次',
      );
      // No retry ran: a 仍要尝试, or a direct 403's fresh link (`N6`, M19.8).
      expect(
        text({'kind': 'http', 'status': 403}, retried: 0),
        '视频链接打开失败（HTTP 403），已停止播放',
      );
      expect(
        text({'kind': 'network'}, live: true, retried: 0),
        '直播连接失败（network），已停止播放',
      );
    });

    test('a permanent IO error says the link failed, with no retry (N6)', () {
      expect(
        text({'kind': 'io', 'code': 'ERROR_CODE_IO_FILE_NOT_FOUND'}),
        '视频链接打开失败（ERROR_CODE_IO_FILE_NOT_FOUND），已停止播放',
      );
      expect(
        text({'kind': 'io', 'status': 416}, live: true),
        '直播连接失败（HTTP 416），已停止播放',
      );
    });

    test('retries wait 4, 6 and 10 s for a video and 4 s for a live room, '
        'after upstream\'s own 3 s retry', () {
      expect(
        [for (var a = 1; a <= 4; a++) TvExoPlayer.retryDelay(a, live: false)],
        const [
          Duration(seconds: 4),
          Duration(seconds: 6),
          Duration(seconds: 10),
          Duration(seconds: 10),
        ],
      );
      expect(TvExoPlayer.retryDelay(5, live: true), const Duration(seconds: 4));
      expect(
        _upstreamRetries(TvExoPlayer.retryErrorText(_videoUrl)),
        isTrue,
      );
      expect(
        _upstreamRetries(
          TvExoPlayer.retryErrorText('http://127.0.0.1:41234/v.m4s'),
        ),
        isTrue,
      );
      expect(_upstreamIgnores(TvExoPlayer.failureErrorText('x')), isTrue);
    });
  });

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
        final bridge = _Bridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.open(const Media(_videoUrl));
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
      final file = File('${tempDir.path}/字幕.vtt')
        ..writeAsStringSync('WEBVTT\n');
      expect(await TvExoPlayer.loadSubtitle(file.path), 'WEBVTT\n');
      expect(await TvExoPlayer.loadSubtitle(file.uri.toString()), 'WEBVTT\n');
      expect(
        await TvExoPlayer.loadSubtitle('${tempDir.path}/none.vtt'),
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      const start = 61234;
      await player.open(
        const Media(_videoUrl, start: Duration(milliseconds: start)),
      );
      await bridge.state(_ready);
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
      _Bridge();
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
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await GStorage.setting.put(
        SettingBoxKey.audioNormalization,
        TvExoNormalization.standard,
      );
      await player.open(
        Media(
          _edl(_videoUrl, _audioUrl),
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
          .setMockMethodCallHandler(_channel, (call) async {
            if (call.method != 'audioSupport') return null;
            final codecs = call.arguments as List;
            asked.add(codecs);
            return [
              for (final c in codecs) c == 'ec-3' ? 'passthrough' : 'decode',
            ];
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, null),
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

  group('a link past its deadline (M19.4)', () {
    final deadline = DateTime.utc(2026, 11, 29, 12);
    late DateTime now;

    setUp(() {
      now = deadline.subtract(const Duration(hours: 1));
      TvExoPlayer.clock = () => now;
    });
    tearDown(() => TvExoPlayer.clock = DateTime.now);

    TvExoHudHooks hooks(Future<void> Function() fetch, {bool known = true}) {
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => fetch,
        linkDeadline: () => known ? deadline : null,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      return h;
    }

    const fresh = Media('https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=2');

    test('a play link\'s deadline is read from its query', () {
      expect(
        TvExoPlayer.deadlineOf(
          'https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=1&deadline=1764417600&gen=playurlv2',
        ),
        DateTime.fromMillisecondsSinceEpoch(1764417600 * 1000),
      );
      expect(TvExoPlayer.deadlineOf(_videoUrl), isNull);
      expect(TvExoPlayer.deadlineOf('https://x/v.m4s?deadline=soon'), isNull);
      expect(TvExoPlayer.deadlineOf('http://127.0.0.1:8080/3'), isNull);
      expect(TvExoPlayer.deadlineOf(null), isNull);
    });

    testWidgets('Play after a pause past the deadline fetches a fresh link '
        'at once, and it plays', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        // Upstream's reopen, with its `playerInit` hook (`F4`, M19.9).
        await player.open(
          fresh,
          play: TvExoPlayer.refetchAutoplay(player) ?? false,
        );
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await bridge.send('position', {'pos': 61000, 'buf': 70000, 'dur': 3e6});
      await player.pause();
      await bridge.state(_ready, play: false);

      // Ten hours later, the TV woken.
      now = deadline.add(const Duration(hours: 9));
      bridge.calls.clear();
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.methods, isNot(contains('play')));
      expect(bridge.lastOpen['video'], fresh.uri);
      // The reopen plays, as Play asked.
      expect(bridge.lastOpen['play'], isTrue);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('Play well before the deadline just plays; within the margin '
        'it fetches', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      now = deadline.subtract(
        TvExoPlayer.linkMargin + const Duration(seconds: 1),
      );
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');

      await player.pause();
      now = deadline.subtract(TvExoPlayer.linkMargin);
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      await player.dispose();
    });

    testWidgets('a timeout past the deadline fetches at once instead of '
        'three retries on the dead link', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);

      // Before the deadline a timeout retries as before.
      await bridge.error('network', recoverable: true, code: 'IO_TIMEOUT');
      expect(fetched, 0);
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.opens, hasLength(2));
      await bridge.state(_ready);

      now = deadline.add(const Duration(minutes: 1));
      await bridge.error('network', recoverable: true, code: 'IO_TIMEOUT');
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.lastOpen['video'], fresh.uri);
      await player.dispose();
    });

    testWidgets('a fresh link that can\'t be fetched ends on the failure '
        'screen, and Select tries again', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      var online = false;
      hooks(() async {
        fetched++;
        if (!online) throw Exception('no network');
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      now = deadline.add(const Duration(hours: 1));
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, '视频链接打开失败（链接已过期），已停止播放');

      online = true;
      await player.play();
      await tester.pump();
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], fresh.uri);
      await player.dispose();
    });

    testWidgets('a paused video woken past its deadline fetches a fresh link '
        'at once, and another when a host refuses it; both open paused', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      var fetched = 0;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          fetched++;
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            Media('${fresh.uri}&fresh=$fetched'),
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await bridge.send('position', {'pos': 29600, 'buf': 90000, 'dur': 3e6});
      await player.pause();
      await bridge.state(_ready, play: false);

      // Woken past the deadline, the paused player loads again: 403.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-sz-mirrorcos.bilivideo.com'},
      );
      await tester.pump();
      expect(fetched, 1);
      expect(TvExoHosts.refused, isEmpty);
      expect(bridge.lastOpen['play'], isFalse);

      // The fresh link's audio is on a host that refuses this network
      // (2026-12-02's run B): one more link, still paused.
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-hz-mirrorakam.akamaized.net'},
      );
      await tester.pump();
      expect(fetched, 2);
      expect(TvExoHosts.refused, {'upos-hz-mirrorakam.akamaized.net'});
      expect(bridge.lastOpen['play'], isFalse);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('an expired link\'s 403 doesn\'t mark its host as refusing', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      now = deadline.add(const Duration(minutes: 1));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-sz-mirrorcos.bilivideo.com'},
      );
      await tester.pump();
      expect(fetched, 1);
      expect(TvExoHosts.refused, isEmpty);
      await player.dispose();
    });

    testWidgets('no deadline known, or a live room: no early fetch', (
      tester,
    ) async {
      final bridge = _Bridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      var fetched = 0;
      hooks(() async => fetched++, known: false);
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      now = deadline.add(const Duration(hours: 5));
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');

      TvExoPlayer.removeHooks(TvExoPlayer.hooks!);
      hooks(() async => fetched++);
      live = true;
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(_ready);
      await player.pause();
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');
      await player.dispose();
    });

    testWidgets('surfaceBound(afterLoss: true) while paused past deadline '
        'refetches immediately and drives recovering state until firstFrame', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      final gate = Completer<void>();
      hooks(() async {
        fetched++;
        await gate.future;
        await player.open(
          fresh,
          play: TvExoPlayer.refetchAutoplay(player) ?? false,
        );
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      await bridge.state(_ready, play: false);
      expect(player.recovering.value, isNull);

      now = deadline.add(const Duration(minutes: 10));
      final beforeCalls = bridge.calls.length;
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.methods.sublist(beforeCalls), contains('stop'));
      expect(player.recovering.value, '正在刷新链接…');

      gate.complete();
      await tester.pump();
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(bridge.lastOpen['play'], isFalse);
      expect(player.recovering.value, '正在恢复画面…');

      await bridge.send('firstFrame', {'ms': 180});
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('surfaceBound(afterLoss: true) with fresh link and '
        'surfaceBound(afterLoss: false) with expired link do not refetch', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      await bridge.state(_ready, play: false);

      // Fresh link + afterLoss: true -> no refetch, recovering stays null.
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(fetched, 0);
      expect(player.recovering.value, isNull);

      // Expired link + afterLoss: false -> ignored, no refetch.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': false});
      await tester.pump();
      expect(fetched, 0);
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('play() and fatal failure clear recovering.value to null', (
      tester,
    ) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            fresh,
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      await bridge.state(_ready, play: false);

      // Enter '正在恢复画面…', then play() clears it immediately.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(player.recovering.value, '正在恢复画面…');
      await player.play();
      expect(player.recovering.value, isNull);

      // Enter '正在恢复画面…' again, then _fail() clears it.
      await player.pause();
      await bridge.state(_ready, play: false);
      now = linkDeadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(player.recovering.value, '正在恢复画面…');
      await bridge.error('decoder', code: 'DECODING_FAILED');
      expect(player.failed.value, isNotNull);
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('TvExoView shows recovery overlay under Directionality only '
        'and hides it on firstFrame or failure', (tester) async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      Completer<void>? gate;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          await gate?.future;
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            fresh,
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(_videoUrl));
      await bridge.state(_ready);
      await player.pause();
      await bridge.state(_ready, play: false);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 640,
            height: 360,
            child: TvExoView(
              player: player,
              videoFit: VideoFitType.contain,
              alignment: Alignment.center,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      gate = Completer<void>();
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(find.text('正在刷新链接…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await bridge.send('firstFrame', {'ms': 120});
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Failure hides the recovery overlay even if recovering was active.
      await bridge.state(_ready, play: false);
      gate = null;
      now = linkDeadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsOneWidget);
      await bridge.error('decoder', code: 'DECODING_FAILED');
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('解码器出错'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });
  });

  group('a hung media service (M19.6)', () {
    void answer(Future<Object?> Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, handler);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_channel, null),
      );
    }

    final toasts = <String>[];

    setUp(() {
      TvExoPlayer.clearAudioSupportForTesting();
      TvExoPlayer.mediaServiceHung.value = false;
      TvExoPlayer.codecQueryTimeout = const Duration(milliseconds: 50);
      toasts.clear();
      TvExoPlayer.hungToast = toasts.add;
    });

    tearDown(() {
      TvExoPlayer.mediaServiceHung.value = false;
      TvExoPlayer.codecQueryTimeout = const Duration(seconds: 8);
    });

    test('a decoder query with no answer gives up, and says the service '
        'is hung', () async {
      answer((call) => Completer<Object?>().future);
      expect(
        TvExoPlayer.codecQueryTimeout,
        lessThan(const Duration(seconds: 1)),
      );
      await expectLater(
        TvExoPlayer.codecQuery<List>('supports', const []),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            TvExoPlayer.mediaServiceHungCode,
          ),
        ),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
      expect(toasts, [TvExoPlayer.mediaServiceHungText]);
      // Said once, not on every query while it lasts.
      await expectLater(
        TvExoPlayer.codecQuery<List>('supports', const []),
        throwsA(isA<PlatformException>()),
      );
      expect(toasts, hasLength(1));
    });

    test('the default timeout leaves a slow first codec list room', () {
      TvExoPlayer.codecQueryTimeout = const Duration(seconds: 8);
      expect(
        TvExoPlayer.codecQueryTimeout,
        greaterThanOrEqualTo(const Duration(seconds: 5)),
      );
    });

    test('the bridge\'s own refusal (its query thread still waits) says '
        'the same, and a later answer clears it', () async {
      var hung = true;
      answer((call) async {
        if (hung) {
          throw PlatformException(code: TvExoPlayer.mediaServiceHungCode);
        }
        return ['decode'];
      });
      await expectLater(
        TvExoPlayer.codecQuery<List>('audioSupport', ['mp4a.40.2']),
        throwsA(isA<PlatformException>()),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
      hung = false;
      expect(await TvExoPlayer.codecQuery<List>('audioSupport', ['x']), [
        'decode',
      ]);
      expect(TvExoPlayer.mediaServiceHung.value, isFalse);
    });

    test('any other bridge error is no hang', () async {
      answer((call) async => throw PlatformException(code: 'exo'));
      await expectLater(
        TvExoPlayer.codecQuery<Map>('capabilities'),
        throwsA(isA<PlatformException>()),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isFalse);
    });

    test('音质\'s audio support with no answer reads as unknown, not a '
        'failure', () async {
      answer((call) => Completer<Object?>().future);
      expect(await TvExoPlayer.audioSupport(['ec-3', null]), [null, null]);
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
    });

    test('an open while it hangs goes to the failure screen with why, and '
        'asks the bridge to open nothing', () async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      TvExoPlayer.mediaServiceHung.value = true;
      await player.open(Media(_edl(_videoUrl, _audioUrl)));
      expect(player.failed.value, TvExoPlayer.mediaServiceHungText);
      expect(bridge.methods, isNot(contains('open')));
      expect(player.state.playing, isFalse);
      await player.dispose();
    });
  });

  group('dispose', () {
    test('a disposed player answers nothing and sends nothing', () async {
      final bridge = _Bridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(_videoUrl));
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
        () => player.open(const Media(_videoUrl)),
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
    Future<TvExoPlayer> paused(_Bridge bridge) async {
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(
        Media(
          _edl(_videoUrl, _audioUrl),
          extras: const {TvExoNormalization.loudnessKey: '-17.5'},
        ),
      );
      await bridge.state(_ready, play: false);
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
      final bridge = _Bridge();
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
      final bridge = _Bridge();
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

      final player = await paused(_Bridge());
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
      final player = await paused(_Bridge());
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
class _NotExo extends Fake implements Player {}

/// Real HTTP for the subtitle test, past the test binding's stand-in client.
class _RealHttp extends HttpOverrides {}

/// Counts the paints of the box it wraps.
class _CountPaints extends CustomPainter {
  _CountPaints(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CountPaints oldDelegate) => false;
}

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
/// view has the fewest parts beside the video and the zoom.
class _ZoomController extends Fake implements PlPlayerController {
  _ZoomController(this.videoPlayerController);

  @override
  final TvExoPlayer videoPlayerController;

  @override
  VideoController get videoController => videoPlayerController.videoController;

  @override
  final RxBool isFullScreen = false.obs;

  @override
  final RxBool showControls = true.obs;

  @override
  final RxBool controlsLock = false.obs;

  @override
  final Rx<VideoFitType> videoFit = VideoFitType.contain.obs;

  @override
  final RxDouble volume = 1.0.obs;

  @override
  final RxBool volumeIndicator = false.obs;

  @override
  final RxBool isBuffering = false.obs;

  @override
  final Rx<DataStatus> dataStatus = DataStatus.loaded.obs;

  @override
  PlayerStatus playerStatus = PlayerStatus.playing;

  @override
  bool isLive = true;

  @override
  bool isDesktopPip = false;

  @override
  bool isPipMode = false;

  @override
  bool get enableTapDm => false;

  @override
  bool get enableScrollVolume => false;

  @override
  bool get enableShrinkVideoSize => false;

  @override
  bool get enableDragSubtitle => false;

  @override
  bool get removeSafeArea => true;

  @override
  bool get showFsLockBtn => false;

  @override
  bool get showFsScreenshotBtn => false;

  @override
  int? tmpSubtitlePaddingB;

  @override
  set controls(bool visible) {}
}

/// [_ZoomController] with the real one's play and pause, as far as its player
/// goes.
class _BackgroundController extends _ZoomController {
  _BackgroundController(super.videoPlayerController);

  @override
  final RxBool continuePlayInBackground = false.obs;

  @override
  Future<void> play({bool repeat = false, bool hideControls = true}) =>
      videoPlayerController.play();

  @override
  Future<void> pause({bool notify = true, bool isInterrupt = false}) =>
      videoPlayerController.pause();
}

/// The app's audio focus, as far as who has it goes.
class _Focus extends Fake implements AudioSessionHandler {
  bool active = false;

  @override
  Future<bool> setActive(bool active) async => this.active = active;
}

/// Upstream's video page as far as its play links go (`queryVideoUrl`,
/// `playerInit`, `onReset` in `lib/pages/video/controller.dart` and
/// `positionListener` in `view.dart`), with this player's hooks where
/// upstream's file has them (`tv_exo_hooks_test.dart`), over the app's own
/// [PlPlayerController].
class _VideoPage extends Fake implements VideoDetailController {
  _VideoPage(this.plPlayerController);

  /// 首选解码格式.
  static const order = [
    VideoDecodeFormatType.AVC,
    VideoDecodeFormatType.HEVC,
    VideoDecodeFormatType.AV1,
  ];

  @override
  final PlPlayerController plPlayerController;

  @override
  final RxInt cid = 1.obs;

  @override
  bool get isClosed => false;

  @override
  final RxBool videoState = true.obs;

  @override
  bool isFileSource = false;

  @override
  final Rxn<VideoQuality> currentVideoQa = Rxn(VideoQuality.high1080);

  @override
  late PlayUrlModel data;

  @override
  VideoItem firstVideo = VideoItem(
    id: VideoQuality.high1080.code,
    quality: VideoQuality.high1080,
  );

  @override
  late VideoDecodeFormatType currentDecodeFormats;

  @override
  List<VideoDecodeFormatType> preferCodecs = order;

  @override
  Duration? defaultST;

  @override
  Duration? playedTime;

  @override
  bool isQuerying = false;

  /// Where the server says an episode was left.
  Duration progress = Duration.zero;

  /// Holds the answers until it completes.
  Completer<void>? answer;

  /// The request fails.
  bool refused = false;

  /// The codec order each answer was picked by.
  final asked = <List<VideoDecodeFormatType>>[];

  /// The 画质 each answer was picked by.
  final askedQa = <int?>[];

  /// The links handed out.
  int links = 0;

  void positionListener(Duration position) => playedTime = position;

  void changeEpisode(int next) {
    plPlayerController.pause();
    playedTime = null;
    defaultST = null;
    cid.value = next;
    queryVideoUrl();
  }

  /// Opens what was picked from the link the page has.
  @override
  void updatePlayer() {
    playedTime = plPlayerController.videoPlayerController?.state.position;
    plPlayerController.isBuffering.value = false;
    playerInit();
  }

  @override
  Future<void> queryVideoUrl({
    bool fromReset = false,
    bool autoFullScreenFlag = false,
  }) async {
    if (isQuerying) return;
    isQuerying = true;
    try {
      await _query(fromReset);
    } finally {
      isQuerying = false;
    }
  }

  Future<void> _query(bool fromReset) async {
    preferCodecs = order;
    final queriedCid = cid.value;
    await answer?.future;
    if (refused) {
      final player = plPlayerController.videoPlayerController;
      expect(TvExoPlayer.isRefetching(player), isTrue);
      return;
    }
    data = PlayUrlModel.fromJson({'quality': 80});
    if (await TvExoRecovery.isStaleAnswer(this, queriedCid)) {
      return _query(false);
    }
    asked.add(preferCodecs);
    askedQa.add(plPlayerController.cacheVideoQa);
    if (!fromReset) defaultST = progress;
    currentDecodeFormats = preferCodecs.first;
    links++;
    await playerInit();
  }

  @override
  Future<void> playerInit({
    bool? autoplay,
    bool autoFullScreenFlag = false,
  }) async {
    if (TvExoRecovery.holdsOpen(this, autoplay: autoplay)) return;
    Duration? seek = defaultST ?? playedTime;
    if (seek == Duration.zero) seek = null;
    await plPlayerController.setDataSource(
      NetworkSource(
        videoSource:
            'https://cdn/${cid.value}-${currentDecodeFormats.name}.m4s'
            '?link=$links',
        audioSource: 'https://cdn/${cid.value}.m4a?link=$links',
      ),
      seekTo: seek,
      cid: cid.value,
      autoplay: autoplay ?? TvExoRecovery.refetchAutoplay(this) ?? true,
    );
    defaultST = null;
  }
}
