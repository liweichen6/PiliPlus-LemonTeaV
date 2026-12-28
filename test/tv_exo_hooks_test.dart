// M17.9's hooks (docs/tv/PLAN.md): each is inert off TV, and on TV every
// player is ExoPlayer, a failure ends on its failure screen, the quality list
// holds only what plays, and the TV defaults and descriptions are ExoPlayer's.
// `M17.11` adds the adapter's own tests beside these.
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/http/api.dart';
import 'package:PiliPlus/http/init.dart';
import 'package:PiliPlus/models/common/audio_normalization.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/user/info.dart';
import 'package:PiliPlus/models/video/play/url.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/format.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart';
import 'package:PiliPlus/pages/main/controller.dart';
import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/setting/models/play_settings.dart';
import 'package:PiliPlus/pages/setting/models/video_settings.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/services/account_service.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_player.dart';
import 'package:PiliPlus/services/thread_ripper/ripper_settings.dart';
import 'package:PiliPlus/tv/tv_app_exit.dart';
import 'package:PiliPlus/tv/tv_exo_capabilities.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_hud_text.dart';
import 'package:PiliPlus/tv/tv_exo_live_source.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_picks.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/tv/tv_exo_support.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:PiliPlus/utils/video_utils.dart';
import 'package:dio/dio.dart' show InterceptorsWrapper, Response;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, ListTile, MaterialApp, Scaffold;
import 'package:media_kit/media_kit.dart';

CodecItem _codec(String name, int qn) => CodecItem(
  codecName: name,
  currentQn: LiveQuality(qn, '$qn'),
  acceptQn: const [],
  baseUrl: '/$name',
  urlInfo: const [],
);

/// A room offering FLV (H.264, HEVC) and HLS fMP4 (H.264, HEVC).
List<Stream> _room() => [
  Stream(
    protocolName: 'http_stream',
    format: [
      Format(
        formatName: 'flv',
        codec: [_codec('avc', 10000), _codec('hevc', 10000)],
      ),
    ],
  ),
  Stream(
    protocolName: 'http_hls',
    format: [
      Format(
        formatName: 'fmp4',
        codec: [_codec('avc', 10000), _codec('hevc', 10000)],
      ),
    ],
  ),
];

Map<String, Object?> _video(int id, String codecs, int w, int h) => {
  'id': id,
  'base_url': 'https://cdn/$id-$codecs.m4s',
  'codecs': codecs,
  'width': w,
  'height': h,
  'frame_rate': '60',
};

Map<String, Object?> _format(int q, String desc, List<String> codecs) => {
  'quality': q,
  'format': 'q$q',
  'new_description': desc,
  'display_desc': desc,
  'codecs': codecs,
};

/// 杜比视界 (P8.4 and P5), HDR 真彩, 4K (HEVC, AV1), 1080P60 (AVC), 1080P.
PlayUrlModel _model() => PlayUrlModel.fromJson({
  'quality': 116,
  'last_play_time': 0,
  'accept_quality': [126, 125, 120, 116, 80],
  'support_formats': [
    _format(126, '杜比视界', ['dvh1.08.07', 'dvh1.05.06']),
    _format(125, 'HDR 真彩', ['hev1.2.4.L156.90']),
    _format(120, '4K 超清', ['hev1.1.6.L156.90', 'av01.0.13M.08']),
    _format(116, '1080P 60帧', ['avc1.640032']),
    _format(80, '1080P 高清', ['avc1.640032']),
  ],
  'dash': {
    'video': [
      _video(126, 'dvh1.08.07', 3840, 2160),
      _video(126, 'dvh1.05.06', 3996, 2160),
      _video(125, 'hev1.2.4.L156.90', 3840, 2160),
      _video(120, 'hev1.1.6.L156.90', 3840, 2160),
      _video(120, 'av01.0.13M.08', 3840, 2160),
      _video(116, 'avc1.640032', 1920, 1080),
      _video(80, 'avc1.640032', 1920, 1080),
    ],
    'audio': <Object>[],
  },
});

/// Hi-Res (FLAC), 杜比全景声 (E-AC-3), 192K and 64K (AAC), as `Dash` lists
/// them.
List<AudioItem> _audio() => [
  for (final (id, codecs) in const [
    (30251, 'fLaC'),
    (30250, 'ec-3'),
    (30280, 'mp4a.40.2'),
    (30216, 'mp4a.40.2'),
  ])
    AudioItem.fromJson({
      'id': id,
      'base_url': 'https://cdn/$id.m4s',
      'codecs': codecs,
    }),
];

const _allHdr = {
  TvExoQualities.displayDolbyVision,
  TvExoQualities.displayHdr10,
  TvExoQualities.displayHlg,
  TvExoQualities.displayHdr10Plus,
};

String _desc(PlayUrlModel m, int q) =>
    m.supportFormats!.firstWhere((f) => f.quality == q).newDesc!;

const _channel = TvExoPlayer.channel;

/// A page whose 音质 is [quality].
TvExoPrefer _prefersAudio(int quality) =>
    () => (quality: null, codecs: const [], audio: quality);

void _mockBridge(Future<Object?> Function(MethodCall call) handler) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, handler);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('tv_exo_hooks_test_');
    Hive.init(tempDir.path);
    try {
      GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    } catch (_) {}
    try {
      GStorage.localCache = await Hive.openBox(
        'localCache',
        bytes: Uint8List(0),
      );
    } catch (_) {}
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  tearDown(() {
    TvPlatform.setTvModeForTesting(false);
    _mockBridge((_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('off TV, every hook is inert', () {
    setUp(() => TvPlatform.setTvModeForTesting(false));

    test('the live source rule keeps upstream\'s choice', () async {
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 1)),
        isNull,
      );
      // With liveAccelActive + preferLiveAccel, mpv switches FLV to HLS fMP4
      // of the same codec/quality; manual picks (preferLiveAccel: false) stay.
      RipperPlayer.kotlinForTesting = true;
      addTearDown(() => RipperPlayer.kotlinForTesting = null);
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 0)),
        isNull,
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 1),
      );
      // Already non-FLV stays unchanged.
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 1, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );
      // No matching HLS fMP4 codec returns null.
      final flvOnly = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(
          flvOnly,
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
      // Off when 直播加速 is disabled.
      await GStorage.setting.put(RipperSettings.liveAccelKey, false);
      addTearDown(() => GStorage.setting.delete(RipperSettings.liveAccelKey));
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
      // Off when 线程撕裂者 is disabled.
      await GStorage.setting.put(RipperSettings.liveAccelKey, true);
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
      addTearDown(
        () => GStorage.setting.delete(SettingBoxKey.threadRipperEnabled),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
    });

    test(
      'the quality list is left as served, with no call to the bridge',
      () async {
        final calls = <String>[];
        _mockBridge((call) async {
          calls.add(call.method);
          return null;
        });
        final model = _model()..dash!.audio = _audio();
        await TvExoQualities.onTv(model, prefer: _prefersAudio(30250));
        expect(calls, isEmpty);
        expect(model.dash!.video, hasLength(7));
        expect(model.dash!.audio, hasLength(4));
        expect(model.acceptQuality, [126, 125, 120, 116, 80]);
        expect(_desc(model, 126), '杜比视界');
      },
    );

    test('a 仍要尝试 stream marks no open (V16, M19.14)', () {
      final model = _model();
      final p5 = model.dash!.video![1];
      TvPlatform.setTvModeForTesting(true);
      TvExoQualities.restore(model, p5);
      TvPlatform.setTvModeForTesting(false);
      TvExoQualities.beforeOpen(model, p5);
      expect(TvExoPlayer.tryAnywayNext, isFalse);
    });

    test('the settings keep upstream\'s descriptions', () {
      expect(TvExoSettings.bufferSize, isNull);
      expect(TvExoSettings.bufferSec, isNull);
      expect(TvExoSettings.liveBufferSize, isNull);
      expect(TvExoSettings.liveBufferSec, isNull);
      expect(TvExoSettings.normalizationSubtitle, isNull);
      expect(
        TvExoSettings.normalizationDialog(_NoContext(), () {}),
        isNull,
      );
    });

    test('解码能力 and 图像比例 are only in the settings on TV', () {
      expect(TvExoSettings.entries, isEmpty);
      TvPlatform.setTvModeForTesting(true);
      expect(TvExoSettings.entries.map((m) => m.title), [
        '解码能力',
        TvExoSettings.widenTitle,
      ]);
    });

    test('图像比例 自动 is on by default on a MediaTek SoC only (M19.1)', () {
      addTearDown(() => TvExoSettings.socMaker = null);
      for (final (maker, on) in [
        (null, false),
        ('Mediatek', true),
        ('MediaTek', true),
        ('mt5895', true),
        ('Google', false),
        ('ranchu', false),
        ('Amlogic', false),
      ]) {
        TvExoSettings.socMaker = maker;
        expect(TvExoSettings.widenDefault, on, reason: '$maker');
        // No settings box in this test: the default stands.
        expect(TvExoSettings.widenNonWide, on, reason: '$maker');
      }
    });

    test('the loudness hook adds nothing off TV', () {
      final volume = Volume.fromJson(const {'measured_i': -19.4});
      expect(TvExoNormalization.loudnessExtras(volume), isEmpty);
      TvPlatform.setTvModeForTesting(true);
      expect(TvExoNormalization.loudnessExtras(volume), {
        TvExoNormalization.loudnessKey: '-19.4',
      });
      expect(TvExoNormalization.loudnessExtras(null), isEmpty);
    });

    test('完整设置 keeps mpv\'s entries for any player that isn\'t '
        'ExoPlayer', () {
      expect(TvExoPlayer.notExo(null), isTrue);
      expect(TvExoPlayer.notExo(_NotExo()), isTrue);
      expect(TvExoPlayer.isExo(_NotExo()), isFalse);
    });

    test('the view hook builds nothing for a player that isn\'t ExoPlayer', () {
      expect(
        TvExoView.of(null, VideoFitType.contain, Alignment.center),
        isNull,
      );
      expect(TvExoPlayer.videoControllerOf(_NotExo()), isNull);
    });

    test('the defaults are only seeded on TV', () {
      // TvPlatform.initialize seeds only when isTv; off TV the keys stay
      // unset, so upstream's own defaults (4 MB, 16 s, 0) apply.
      expect(TvPlatform.isTv, isFalse);
      expect(GStorage.setting.containsKey(SettingBoxKey.bufferSize), isFalse);
    });

    test('CI analyzes lib and test whole, runs the tests by pattern, and runs '
        'the Kotlin tests (M19.15, R34, M27.7)', () {
      final workflow = File(
        '.github/workflows/tv-checks.yml',
      ).readAsStringSync();
      expect(
        workflow,
        contains('run: flutter analyze --no-pub --no-fatal-infos lib test\n'),
      );
      expect(
        workflow,
        contains("flutter test --no-pub \$(find test -name '*_test.dart'"),
      );
      expect(
        workflow,
        contains(
          './gradlew :app:testDebugUnitTest -x compileFlutterBuildDebug',
        ),
      );
    });

    test('tv_patch.sh applies the patches CI applies for Android, to the '
        'locked material_ui (M19.15, V28)', () {
      final ps1 = File('lib/scripts/patch.ps1').readAsStringSync();
      final paths = {
        for (final m in RegExp(
          r'^\$(\w+)\s*=\s*"(lib/scripts/[^"]+\.patch)"',
          multiLine: true,
        ).allMatches(ps1))
          m[1]!: m[2]!,
      };
      // A list, then what the android branch of the switch after it adds.
      Set<String> android(String list) {
        final start = ps1.indexOf('\$$list = @(');
        final names = ps1.substring(start, ps1.indexOf(')', start));
        final branch = ps1.indexOf('"android" {', start);
        final added = ps1.substring(branch, ps1.indexOf('}', branch));
        return {
          for (final m in RegExp(r'\$(\w+)').allMatches(names).skip(1))
            paths[m[1]]!,
          for (final m in RegExp(
            '\\\$$list \\+= \\\$(\\w+)',
          ).allMatches(added))
            paths[m[1]]!,
        };
      }

      final sh = File('tool/tv_patch.sh').readAsStringSync();
      Set<String> listed(String array) {
        final start = sh.indexOf('$array=(');
        return RegExp(r'"(lib/scripts/[^"]+\.patch)"')
            .allMatches(sh.substring(start, sh.indexOf('\n)', start)))
            .map((m) => m[1]!)
            .toSet();
      }

      final flutter = android('patches');
      final material = android('patches_material');
      expect(flutter, hasLength(29));
      expect(material, hasLength(10));
      expect(listed('FLUTTER_PATCHES'), flutter);
      expect(listed('MATERIAL_PATCHES'), material);
      expect(sh, contains('"\${REPO_ROOT}/pubspec.lock"'));
      expect(sh, isNot(contains("-name 'material_ui-*'")));
    });

    // The hooks in upstream's files are inserted blocks, each behind
    // `TvPlatform.isTv`, `TvExoChoice` (M20.4) or a helper above that answers
    // null under mpv, with upstream's own lines after them unchanged (M17.6,
    // decision 6).
    test('each hook in upstream\'s files is an inserted, guarded block', () {
      String read(String path) => File(path).readAsStringSync();

      final ctl = read('lib/plugin/pl_player/controller.dart');
      final initPlayer = ctl.substring(
        ctl.indexOf('Future<Player> _initPlayer() async {'),
      );
      final block = initPlayer.substring(
        initPlayer.indexOf('if (TvExoChoice.forOpening('),
        initPlayer.indexOf('final opt = {'),
      );
      expect(block, contains('TvExoPlayer.create()'));
      expect(block, contains('return player;'));
      expect(block, isNot(contains('await Player.create(')));
      // Upstream's mpv path follows, as it was.
      expect(
        initPlayer.indexOf('await Player.create('),
        greaterThan(initPlayer.indexOf('final opt = {')),
      );
      expect(
        initPlayer.indexOf('await VideoController.create('),
        greaterThan(initPlayer.indexOf('await Player.create(')),
      );

      final view = read('lib/plugin/pl_player/view/view.dart');
      expect(
        view.indexOf('if (TvExoView.of('),
        lessThan(view.indexOf('return Transform.flip(')),
      );
      // The fullscreen bar's 画质 (M20.8): one inserted `if` ahead of
      // upstream's popup, which mpv keeps.
      final qa = view.indexOf('BottomControlType.qa => Obx(');
      final hook = view.indexOf(
        '          if (TvExoTouch.qualityButton(videoDetailController, '
        'currentVideoQa)\n'
        '              case final button?) {\n'
        '            return button;\n'
        '          }\n'
        '          return PopupMenuButton<int>(\n',
        qa,
      );
      expect(qa, greaterThan(0));
      expect(hook, greaterThan(qa));
      expect(
        hook,
        lessThan(view.indexOf('return PopupMenuButton<int>(\n', qa)),
      );
      // What only mpv does is off the phone's bars under ExoPlayer (M20.14):
      // 超分辨率 beside a 番剧's time bar, and a live room's 播放器音量 above
      // 100 %. One inserted `if` before each.
      expect(
        view,
        contains(
          '      if (!TvExoChoice.active)\n'
          '      if (plPlayerController.isAnim) .superResolution,\n',
        ),
      );
      final liveHeader = read(
        'lib/pages/live_room/widgets/header_control.dart',
      );
      final volume = liveHeader.indexOf(
        '          if (!TvExoChoice.active)\n'
        '          if (PlatformUtils.isMobile)\n'
        '            PopupMenuItem(\n',
      );
      expect(volume, greaterThan(0));
      expect(
        liveHeader.indexOf("'播放器音量: "),
        inInclusiveRange(volume, volume + 500),
      );
      final room = read('lib/pages/live_room/controller.dart');
      expect(
        room,
        allOf(
          contains('TvExoLiveSource.onTv(stream'),
          contains('preferLiveAccel: true,'),
        ),
      );
      // A pick while 重试 fetches a fresh link (M27.9): its open and its query
      // wait, and the answer for another 画质 is asked again.
      expect(
        room,
        allOf(
          contains(
            '    if (TvExoRecovery.holdsOpen(this)) return null;\n'
            '    return plPlayerController.setDataSource(\n',
          ),
          contains(
            '    if (res case Success(:final response)) {\n'
            '      // TV: 画质 picked while a fresh link was fetched asks again\n'
            '      // (docs/tv/PLAN.md, M27.9). Nothing under mpv.\n'
            '      if (TvExoRecovery.isStaleRoom(this, qn)) {\n'
            '        return queryLiveUrl(autoFullScreenFlag: autoFullScreenFlag);\n'
            '      }\n'
            '      if (response.liveStatus != 1) {\n',
          ),
          contains(
            '    if (TvExoRecovery.holdsQuery(this)) return null;\n'
            '    return queryLiveUrl();\n',
          ),
        ),
      );
      // 解码能力 (M17.10): one inserted spread at the top of 音视频设置.
      expect(
        read('lib/pages/setting/models/video_settings.dart'),
        contains(
          'List<SettingsModel> get videoSettings => TvExoSettings.shown([\n'
          '  // ExoPlayer\'s entries (docs/tv/PLAN.md, M17.10, M19.1, M20.4).\n'
          '  ...TvExoSettings.entries,\n',
        ),
      );
      // ExoPlayer's own buffer keys on a phone (M20.4, decision 4): one line
      // at the top of upstream's decimal dialog.
      expect(
        read('lib/pages/setting/models/video_settings.dart'),
        contains(
          '}) {\n'
          '  // ExoPlayer\'s own buffer on a phone (docs/tv/PLAN.md, M20.4).\n'
          '  (key, defVal) = TvExoSettings.decimalKey(key, defVal);\n'
          '  String value = (GStorage.setting.get(key) ?? defVal).toString();\n',
        ),
      );

      // 音量均衡 in the HUD (M17.10): the loudness is always asked for and
      // handed to ExoPlayer on TV.
      expect(
        read('lib/http/video.dart'),
        contains('    if (TvExoChoice.active) voiceBalance = true;\n'),
      );
      final source = read('lib/plugin/pl_player/controller.dart');
      expect(
        source.indexOf(
          'extras.addAll(TvExoNormalization.loudnessExtras(volume));',
        ),
        allOf(
          greaterThan(0),
          lessThan(source.indexOf('audioFilterExtras(volume, map: extras);')),
        ),
      );
      // ExoPlayer doesn't read mpv's filter, and upstream's parse of it
      // throws on a loudnorm option that isn't a number (M19.7, N26).
      expect(
        source,
        contains(
          '      if (!TvExoChoice.active) audioFilterExtras(volume, map: extras);\n',
        ),
      );

      // Danmaku between position ticks (M19.10): one inserted call after the
      // feeder's guards and before its rounding, which is upstream's.
      final danmaku = read('lib/pages/danmaku/view.dart');
      final feeder = danmaku.substring(
        danmaku.indexOf('void videoPositionListen(Duration position) {'),
      );
      expect(
        'TvExoPlayer.danmakuSkipped('.allMatches(feeder),
        hasLength(1),
      );
      expect(
        feeder.indexOf(
          'TvExoPlayer.danmakuSkipped(\n'
          '      playerController.videoPlayerController,\n'
          '      latestAddedPosition,\n'
          '      position,\n'
          '    ).forEach(videoPositionListen);\n'
          '\n'
          '    int currentPosition = position.inMilliseconds;\n'
          '    currentPosition -= currentPosition % 100;',
        ),
        greaterThan(
          feeder.indexOf('if (!playerController.playerStatus.isPlaying) {'),
        ),
      );

      // The fresh-link path (M19.9, M27.9): an open that waits for the link,
      // the play intent ahead of upstream's "has played", a stale query asked
      // again, and a failed fetch kept on the player, each an inserted guard
      // in upstream's code.
      final page = read('lib/pages/video/controller.dart');
      final playerInit = page.substring(
        page.indexOf('Future<void> playerInit({'),
        page.indexOf('bool isQuerying = false;'),
      );
      // Before anything of the open, so one that waits leaves nothing half
      // set (M27.9).
      expect(
        playerInit,
        contains(
          '    if (TvExoRecovery.holdsOpen(this, autoplay: autoplay)) return;\n'
          '    Duration? seek = defaultST ?? playedTime;\n',
        ),
      );
      // 仍要尝试 (M19.14, V16): checked before each open of the page.
      expect(
        playerInit.indexOf(
          '    if (!isFileSource) TvExoQualities.beforeOpen(data, firstVideo);\n'
          '    await plPlayerController.setDataSource(\n',
        ),
        greaterThan(0),
      );
      expect(
        playerInit,
        contains(
          '      autoplay:\n'
          '          autoplay ?? TvExoRecovery.refetchAutoplay(this) ?? _autoPlay.value,\n',
        ),
      );
      final query = page.substring(
        page.indexOf('Future<void> _queryVideoUrl('),
        page.indexOf('late final List<PostSegmentModel> postList'),
      );
      final asked = query.indexOf(
        '    final queriedCid = cid.value;\n'
        '    final result = await _getVideoUrl(VideoQuality.hdrVivid.code);\n',
      );
      final stale = query.indexOf(
        '      if (await TvExoRecovery.isStaleAnswer(this, queriedCid)) {\n'
        '        return _queryVideoUrl(false, autoFullScreenFlag);\n'
        '      }\n'
        '\n'
        '      languages.value = data.language?.items;\n',
      );
      // The last await of the answer, before anything from it is used: what
      // the page picks from it is what the user left (M27.9).
      expect(asked, greaterThan(0));
      expect(
        stale,
        greaterThan(query.indexOf('await _supplementVideoQualities()')),
      );
      final failedQuery = query.indexOf(
        '      if (TvExoPlayer.isRefetching(plPlayerController.videoPlayerController)) {\n'
        '        result.toast();\n'
        '        return;\n'
        '      }\n'
        '      _autoPlay.value = false;\n'
        '      videoState.value = false;\n'
        '      if (plPlayerController.isFullScreen.value) {\n'
        '        plPlayerController.triggerFullScreen(status: false);\n'
        '      }\n'
        '      result.toast();\n',
      );
      expect(failedQuery, greaterThan(stale));

      // 完整设置 (M17.10): one inserted `if` before each of mpv's entries,
      // under ExoPlayer whether or not a player exists yet (M19.5, N12;
      // M20.4).
      final header = read('lib/pages/video/widgets/header_control.dart');
      const guard = 'if (!TvExoChoice.active)';
      expect(guard.allMatches(header), hasLength(4));
      for (final next in const [
        'PopupListTile<SuperResolutionType>(',
        'if (PlatformUtils.isMobile)\n                  if (plPlayerController',
        'Obx(\n                        () => ActionRowLineItem(\n'
            '                          text: " 左右翻转 ",',
        'Obx(\n                        () => ActionRowLineItem(\n'
            '                          text: " 上下翻转 ",',
      ]) {
        final at = header.indexOf(next);
        expect(at, greaterThan(0), reason: next);
        final line = header.lastIndexOf('\n', at);
        final previous = header.lastIndexOf('\n', line - 1);
        expect(
          header.substring(previous + 1, line).trim(),
          guard,
          reason: next,
        );
      }
      final settings = read('lib/pages/setting/models/video_settings.dart');
      for (final getter in const [
        'bufferSize',
        'bufferSec',
        'liveBufferSize',
        'liveBufferSec',
      ]) {
        expect(settings, contains('TvExoSettings.$getter ??'));
      }
      expect(
        read('lib/pages/setting/models/play_settings.dart'),
        allOf(
          contains(
            'if (TvExoSettings.normalizationSubtitle case final tv?) return tv;',
          ),
          contains('TvExoSettings.normalizationDialog('),
          // mpv's entries hide on TV (M19.5): the list is wrapped once.
          contains(
            'List<SettingsModel> get playSettings => TvExoSettings.shown([\n',
          ),
          contains('TvExoSettings.playerVolume ??'),
        ),
      );
      expect(
        settings,
        allOf(
          contains(
            'List<SettingsModel> get videoSettings => TvExoSettings.shown([\n',
          ),
          contains('TvExoSettings.audioOutput ??'),
        ),
      );
      // A 超分辨率 imported into the settings never reaches ExoPlayer
      // (M19.5, N21).
      expect(
        read('lib/plugin/pl_player/controller.dart'),
        contains('(isAnim && !TvExoChoice.active\n'),
      );
    });
  });

  // 改用侧边栏 (useSideBar), which TV seeds on: upstream 2.2.1 (68fbb1ff5)
  // started `useBottomNav` at true, and only the switch's off case sets it,
  // so with the switch on the main page drew the bottom bar.
  group('the main page with 改用侧边栏', () {
    setUpAll(() async {
      try {
        GStorage.userInfo = await Hive.openBox<UserInfoData>(
          'userInfo',
          bytes: Uint8List(0),
        );
      } catch (_) {}
      Get.put(AccountService());
    });

    tearDownAll(() async {
      await GStorage.setting.delete(SettingBoxKey.useSideBar);
      Get.reset();
    });

    test('on, the sidebar, not the bottom bar', () async {
      await GStorage.setting.put(SettingBoxKey.useSideBar, true);
      final ctr = MainController();
      expect(ctr.useSideBar, isTrue);
      expect(ctr.useBottomNav, isFalse);
    });

    test('off, the bottom bar until the page reads the screen', () async {
      await GStorage.setting.put(SettingBoxKey.useSideBar, false);
      expect(MainController().useBottomNav, isTrue);
    });
  });

  group('mpv\'s settings on TV (M19.5)', () {
    List<String?> titles(List<SettingsModel> models) => [
      for (final m in models) m.title,
    ];

    test('音视频设置 on TV: every entry ExoPlayer or the 音频 page reads, '
        'and none only mpv reads', () {
      TvPlatform.setTvModeForTesting(false);
      final upstream = titles(videoSettings);
      expect(
        upstream,
        containsAll(['开启硬解', '自动同步', '视频同步', '硬解模式']),
      );
      expect(TvExoSettings.audioOutput, isNull);

      TvPlatform.setTvModeForTesting(true);
      expect(titles(videoSettings), [
        '解码能力',
        TvExoSettings.widenTitle,
        '免登录1080P',
        'B站定向流量支持',
        'CDN 设置',
        '线程撕裂者',
        '线程撕裂者：剧集加速',
        '线程撕裂者：海外节点',
        '线程撕裂者：自动并发数',
        '线程撕裂者：手动并发数',
        '线程撕裂者：自定义节点',
        RipperSettings.liveAccelTitle,
        '直播 CDN 设置',
        'CDN 测速',
        '音频不跟随 CDN 设置',
        '默认画质',
        '蜂窝网络画质',
        '默认音质',
        '蜂窝网络音质',
        '直播默认画质',
        '蜂窝网络直播默认画质',
        '首选解码格式',
        '蜂窝网络首选解码格式',
        '音频输出设备',
        '缓冲大小',
        '缓冲时长',
        '直播缓冲大小',
        '直播缓冲时长',
      ]);
      expect(TvExoSettings.audioOutput, contains('仅对音频页生效'));
    });

    test('播放器设置 on TV: 超分辨率 and the screenshot button go, the rest '
        'stays in upstream\'s order', () {
      TvPlatform.setTvModeForTesting(false);
      final upstream = titles(playSettings);
      expect(upstream, containsAll(['超分辨率', '全屏显示截图按钮']));
      expect(TvExoSettings.playerVolume, isNull);

      TvPlatform.setTvModeForTesting(true);
      final tv = titles(playSettings);
      expect(tv, [
        for (final t in upstream)
          if (t != '超分辨率' && t != '全屏显示截图按钮') t,
      ]);
      // Kept, since ExoPlayer or the page reads them.
      expect(
        tv,
        containsAll([
          '音量均衡',
          '自动播放',
          '提前初始化播放器',
          '播放器音量',
          '自动启用字幕',
          '播放顺序',
        ]),
      );
      expect(TvExoSettings.playerVolume, contains('视频和直播最高 100%'));
    });

    test('the hidden set names entries that exist', () {
      TvPlatform.setTvModeForTesting(false);
      final all = {...titles(videoSettings), ...titles(playSettings)};
      for (final t in TvExoSettings.mpvOnly) {
        expect(all, contains(t), reason: t);
      }
      // 直播加速 (M18.6) lives in RipperSettings for both players.
      expect(all, contains('线程撕裂者：自定义节点'));
      expect(all, contains(RipperSettings.liveAccelTitle));
    });
  });

  // Upstream's 628290b5c dropped `pgcType` from viewPgc. Without it isAnim is
  // false for every 番剧: no 超分辨率 under mpv, and no sub_type in the
  // heartbeat.
  testWidgets('a 番剧 hands its type on to the video page (M27.20)', (
    tester,
  ) async {
    final List<String> asked = [];
    final answer = InterceptorsWrapper(
      onRequest: (options, handler) {
        asked.add(options.path);
        handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'code': 0,
              'result': {
                'season_id': 1,
                'type': 4, // 国创
                'episodes': [
                  {'ep_id': 2, 'cid': 3, 'bvid': 'BV17x411w7KC'},
                ],
              },
            },
          ),
        );
      },
    );
    Request();
    Request.dio.interceptors.insert(0, answer);
    addTearDown(() => Request.dio.interceptors.remove(answer));
    addTearDown(Get.reset);

    Object? opened;
    await tester.pumpWidget(
      GetMaterialApp(
        navigatorObservers: [FlutterSmartDialog.observer],
        builder: FlutterSmartDialog.init(),
        home: const Scaffold(),
        getPages: [
          GetPage(
            name: '/videoV',
            page: () {
              opened = Get.arguments;
              return const Scaffold();
            },
          ),
        ],
      ),
    );
    PageUtils.viewPgc(epId: 2);
    await tester.pumpAndSettle();

    expect(asked, [Api.pgcInfo]);
    expect(opened, isA<Map>());
    expect((opened! as Map)['epId'], 2);
    expect((opened! as Map)['pgcType'], 4);
  });

  group('ExoPlayer by choice on a phone (M20.4)', () {
    List<String?> titles(List<SettingsModel> models) => [
      for (final m in models) m.title,
    ];
    final volume = Volume.fromJson(const {'measured_i': -19.4});
    const phoneKeys = [
      TvExoChoice.key,
      'tvExoBufferSize',
      'tvExoBufferSec',
      'tvExoLiveBufferSize',
      'tvExoLiveBufferSec',
    ];

    setUp(() {
      TvPlatform.setTvModeForTesting(false);
      TvExoChoice.androidForTesting = true;
    });

    tearDown(() async {
      TvExoChoice.androidForTesting = null;
      await GStorage.setting.deleteAll(phoneKeys);
    });

    test('under ExoPlayer, mpv\'s entries say they\'re mpv\'s; under mpv '
        'they\'re as upstream has them (M20.7)', () async {
      String? subtitle(List<SettingsModel> models, String title) =>
          models.firstWhere((m) => m.title == title).effectiveSubtitle;
      final video = videoSettings;
      final play = playSettings;
      for (final t in ['开启硬解', '硬解模式', '自动同步', '视频同步']) {
        expect(subtitle(video, t), endsWith(TvExoSettings.mpvNote), reason: t);
      }
      expect(subtitle(video, '开启硬解'), '以较低功耗播放视频，若异常卡死请关闭（仅 mpv 内核生效）');
      expect(subtitle(play, '超分辨率'), endsWith(TvExoSettings.mpvNote));
      // Its tap and long press work under ExoPlayer too (M20.15, M20.7).
      expect(
        subtitle(play, '全屏显示截图按钮'),
        isNot(contains(TvExoSettings.mpvNote)),
      );
      // The noted entries keep what they do.
      final hw = video.firstWhere((m) => m.title == '开启硬解') as SwitchModel;
      expect(hw.setKey, SettingBoxKey.enableHA);
      expect(hw.defaultVal, isTrue);
      final sync = video.firstWhere((m) => m.title == '自动同步') as NormalModel;
      expect(sync.onTap, isNotNull);

      await GStorage.setting.put(TvExoChoice.key, TvExoChoice.mpv);
      expect(subtitle(videoSettings, '开启硬解'), '以较低功耗播放视频，若异常卡死请关闭');
      expect(
        subtitle(videoSettings, '硬解模式'),
        isNot(contains(TvExoSettings.mpvNote)),
      );
    });

    test('off Android there is no choice, and every player is mpv', () {
      TvExoChoice.androidForTesting = false;
      expect(TvExoChoice.offered, isFalse);
      expect(TvExoChoice.setting, isFalse);
      expect(TvExoChoice.active, isFalse);
      expect(TvExoChoice.forOpening(const TvExoOpening()), isFalse);
      expect(TvExoSettings.entries, isEmpty);
    });

    test('ExoPlayer is the default (the user, 2026-12-05)', () {
      expect(GStorage.setting.containsKey(TvExoChoice.key), isFalse);
      expect(TvExoChoice.offered, isTrue);
      expect(TvExoChoice.setting, isTrue);
      expect(TvExoChoice.forOpening(const TvExoOpening()), isTrue);
      expect(TvExoChoice.forOpening(const TvExoOpening(live: true)), isTrue);
      expect(TvExoChoice.forOpening(const TvExoOpening(file: true)), isTrue);
      // No player yet: the setting answers for the next one (M20.1).
      expect(TvExoChoice.active, isTrue);
    });

    test('under ExoPlayer the hooks are ExoPlayer\'s, and mpv\'s entries '
        'stay', () {
      expect(titles(TvExoSettings.entries), [TvExoChoice.title, '解码能力']);
      // The TV's 图像比例 entry and its widening aren't a phone's.
      expect(TvExoSettings.widenNonWide, isFalse);
      final video = titles(videoSettings);
      expect(video.take(2), [TvExoChoice.title, '解码能力']);
      expect(
        video,
        containsAll(['开启硬解', '硬解模式', '自动同步', '视频同步']),
      );
      expect(
        video.indexOf(RipperSettings.liveAccelTitle),
        video.indexOf('线程撕裂者：自定义节点') + 1,
      );
      expect(titles(playSettings), containsAll(['超分辨率', '全屏显示截图按钮']));
      expect(TvExoSettings.bufferSize, startsWith('当前：100MB。'));
      expect(TvExoSettings.bufferSec, startsWith('当前：180s。'));
      expect(TvExoSettings.liveBufferSize, startsWith('当前：64MB。'));
      expect(TvExoSettings.liveBufferSec, startsWith('当前：不限制。'));
      expect(TvExoSettings.audioOutput, endsWith('跟随系统的音频输出'));
      expect(TvExoSettings.playerVolume, contains('视频和直播最高 100%'));
      expect(TvExoSettings.normalizationSubtitle, startsWith('当前:「'));
      expect(TvExoNormalization.loudnessExtras(volume), {
        TvExoNormalization.loudnessKey: '-19.4',
      });
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 1)),
        isNotNull,
      );
    });

    test('ExoPlayer\'s buffer has keys of its own, so mpv keeps upstream\'s '
        '(decision 4)', () async {
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSize, 4.0),
        ('tvExoBufferSize', 100.0),
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSec, 16.0),
        ('tvExoBufferSec', 180.0),
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.liveBufferSize, 0.0),
        ('tvExoLiveBufferSize', 64.0),
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.liveBufferSec, 0.0),
        ('tvExoLiveBufferSec', 0.0),
      );
      // Any other decimal entry keeps its own.
      expect(TvExoSettings.decimalKey('other', 1.5), ('other', 1.5));

      await GStorage.setting.put('tvExoBufferSize', 50.0);
      expect(TvExoSettings.exoBufferSize, 50.0);
      expect(TvExoSettings.bufferSize, startsWith('当前：50MB。'));
      expect(GStorage.setting.containsKey(SettingBoxKey.bufferSize), isFalse);
      expect(Pref.bufferSize, 4.0);

      // On mpv the dialog edits upstream's key again, and ExoPlayer's value
      // waits for it to be picked again.
      await GStorage.setting.put(TvExoChoice.key, TvExoChoice.mpv);
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSize, 4.0),
        (SettingBoxKey.bufferSize, 4.0),
      );
      expect(TvExoSettings.exoBufferSize, 50.0);
    });

    test('a phone\'s ExoPlayer buffer defaults follow the heap too, and the '
        'user\'s own value is never clamped (M21.7)', () async {
      TvExoSettings.normalHeap = 128 << 20;
      // With `largeHeap` (`M20.18`): the defaults don't grow with it.
      TvExoSettings.heapLimit = 512 << 20;
      addTearDown(
        () => TvExoSettings.normalHeap = TvExoSettings.heapLimit = null,
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSize, 4.0),
        ('tvExoBufferSize', 64.0),
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.liveBufferSize, 0.0),
        ('tvExoLiveBufferSize', 64.0),
      );
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSec, 16.0),
        ('tvExoBufferSec', 180.0),
      );
      expect(TvExoSettings.exoBufferSize, 64.0);
      await GStorage.setting.put('tvExoBufferSize', 120.0);
      expect(TvExoSettings.exoBufferSize, 120.0);
    });

    test('with 播放器内核 on mpv a phone is upstream\'s, but for the entry '
        'itself', () async {
      TvExoChoice.androidForTesting = false;
      final upstreamVideo = titles(videoSettings);
      final upstreamPlay = titles(playSettings);
      TvExoChoice.androidForTesting = true;

      await GStorage.setting.put(TvExoChoice.key, TvExoChoice.mpv);
      expect(TvExoChoice.offered, isTrue);
      expect(TvExoChoice.setting, isFalse);
      expect(TvExoChoice.active, isFalse);
      expect(TvExoChoice.forOpening(const TvExoOpening()), isFalse);
      expect(titles(videoSettings), [TvExoChoice.title, ...upstreamVideo]);
      expect(titles(playSettings), upstreamPlay);
      expect(TvExoSettings.bufferSize, isNull);
      expect(TvExoSettings.bufferSec, isNull);
      expect(TvExoSettings.liveBufferSize, isNull);
      expect(TvExoSettings.liveBufferSec, isNull);
      expect(TvExoSettings.audioOutput, isNull);
      expect(TvExoSettings.playerVolume, isNull);
      expect(TvExoSettings.normalizationSubtitle, isNull);
      expect(
        TvExoSettings.normalizationDialog(_NoContext(), () {}),
        isNull,
      );
      expect(TvExoNormalization.loudnessExtras(volume), isEmpty);
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 1)),
        isNull,
      );
      // With liveAccelActive + preferLiveAccel, mpv switches FLV to HLS fMP4
      // of the same codec/quality; manual picks (preferLiveAccel: false) stay.
      RipperPlayer.kotlinForTesting = true;
      addTearDown(() => RipperPlayer.kotlinForTesting = null);
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 1),
      );
      // Already non-FLV stays unchanged.
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 1, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );
      // No matching HLS fMP4 codec returns null.
      final flvOnly = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(
          flvOnly,
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
      // Off when 直播加速 is disabled.
      await GStorage.setting.put(RipperSettings.liveAccelKey, false);
      addTearDown(() => GStorage.setting.delete(RipperSettings.liveAccelKey));
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
    });

    test('the TV has no choice, and keeps upstream\'s buffer keys', () {
      TvPlatform.setTvModeForTesting(true);
      expect(TvExoChoice.offered, isFalse);
      expect(TvExoChoice.setting, isTrue);
      expect(TvExoChoice.active, isTrue);
      expect(TvExoChoice.forOpening(const TvExoOpening()), isTrue);
      expect(titles(TvExoSettings.entries), [
        '解码能力',
        TvExoSettings.widenTitle,
      ]);
      expect(
        TvExoSettings.decimalKey(SettingBoxKey.bufferSize, 4.0),
        (SettingBoxKey.bufferSize, 4.0),
      );
      expect(TvExoSettings.exoBufferSize, Pref.bufferSize);
      expect(TvExoSettings.audioOutput, endsWith('跟随电视的音频输出'));
    });

    test('ExoPlayer\'s files ask TvExoChoice, and TvPlatform.isTv only for '
        'what is the TV\'s own (S3)', () {
      // Each use left, by file. A new one here is a check that a phone
      // under ExoPlayer would skip: put it on TvExoChoice instead, or add
      // it here if it really is the TV's alone.
      const allowed = {
        'lib/tv/tv_exo_choice.dart': null, // The rule itself.
        'lib/tv/tv_exo_settings.dart': [
          // mpv's entries hide on the TV only; a phone can go back to mpv,
          // so they stay there, noted as mpv's (M20.7).
          'else if (!TvPlatform.isTv)',
          // 音频输出设备's words.
          "'跟随\${TvPlatform.isTv ? '电视' : '系统'}的音频输出'",
          // 适配电视自动比例.
          'if (TvPlatform.isTv)',
        ],
        'lib/tv/tv_exo_view.dart': [
          // The failure screen: the remote's keys, or taps (M20.6).
          'final bool remote = TvPlatform.isTv;',
        ],
      };
      final found = <String, List<String>>{};
      for (final f in Directory('lib/tv').listSync()) {
        final name = f.path.split('/').last;
        if (f is! File || !RegExp(r'^tv_exo_\w+\.dart$').hasMatch(name)) {
          continue;
        }
        for (final line in f.readAsLinesSync()) {
          if (line.contains('TvPlatform.isTv')) {
            (found['lib/tv/$name'] ??= []).add(line.trim());
          }
        }
      }
      expect(found.keys, containsAll(allowed.keys));
      for (final MapEntry(:key, :value) in found.entries) {
        expect(allowed.containsKey(key), isTrue, reason: '$key: $value');
        if (allowed[key] case final lines?) {
          expect(value, lines, reason: key);
        }
      }
      // The TV entry's guard is the one before 图像比例's switch.
      expect(
        File('lib/tv/tv_exo_settings.dart').readAsStringSync(),
        contains(
          '    if (TvPlatform.isTv)\n      SwitchModel(\n'
          '        title: widenTitle,',
        ),
      );
    });

    testWidgets('播放器内核\'s dialog stores the choice', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final entry = TvExoSettings.playerCoreEntry as NormalModel;
      expect(entry.getSubtitle!(), startsWith('当前：ExoPlayer。'));
      // The player is kept while a video page is open (S4).
      expect(entry.getSubtitle!(), endsWith('关闭所有视频和直播页后，下次打开时生效'));
      var changed = 0;
      entry.onTap!(context, () => changed++);
      await tester.pumpAndSettle();
      expect(find.text('ExoPlayer'), findsOneWidget);
      await tester.tap(find.text('mpv'));
      await tester.pumpAndSettle();
      expect(GStorage.setting.get(TvExoChoice.key), TvExoChoice.mpv);
      expect(changed, 1);
      expect(entry.getSubtitle!(), startsWith('当前：mpv。'));
    });
  });

  group('on TV', () {
    setUp(() => TvPlatform.setTvModeForTesting(true));

    test('FLV with HEVC plays as HLS fMP4 with HEVC', () {
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 1)),
        (stream: 1, format: 0, codec: 1),
      );
      expect(
        TvExoLiveSource.onTv(_room(), (stream: 0, format: 0, codec: 0)),
        (stream: 0, format: 0, codec: 0),
      );
    });

    test('FLV with HEVC falls back to playable AVC when no HLS fMP4 HEVC is '
        'offered (R33b)', () {
      RipperPlayer.kotlinForTesting = true;
      addTearDown(() => RipperPlayer.kotlinForTesting = null);
      addTearDown(
        () => GStorage.setting.deleteAll([
          RipperSettings.liveAccelKey,
          SettingBoxKey.threadRipperEnabled,
        ]),
      );

      // Same-quality FLV AVC in the same protocol/format beats another FLV
      // format or HLS fMP4 AVC when live accel is not preferred.
      final withFlvAndHlsAvc = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(
              formatName: 'flv',
              codec: [
                _codec('hevc', 10000),
                _codec('avc', 400),
                _codec('avc', 10000),
              ],
            ),
          ],
        ),
        Stream(
          protocolName: 'http_hls',
          format: [
            Format(formatName: 'fmp4', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(
          withFlvAndHlsAvc,
          (stream: 0, format: 0, codec: 0),
        ),
        (stream: 0, format: 0, codec: 2),
      );

      // With liveAccelActive + preferLiveAccel, prefers HLS fMP4 AVC over
      // FLV AVC when no HLS fMP4 HEVC is offered.
      expect(
        TvExoLiveSource.onTv(
          withFlvAndHlsAvc,
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );

      // Another FLV format's AVC is chosen before HLS fMP4 AVC when live
      // accel is not preferred.
      final otherFlvAvc = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('hevc', 10000)]),
          ],
        ),
        Stream(
          protocolName: 'http_stream_backup',
          format: [
            Format(formatName: 'flv', codec: [_codec('avc', 10000)]),
          ],
        ),
        Stream(
          protocolName: 'http_hls',
          format: [
            Format(formatName: 'fmp4', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(otherFlvAvc, (stream: 0, format: 0, codec: 0)),
        (stream: 1, format: 0, codec: 0),
      );

      // Without FLV AVC, falls back to HLS fMP4 AVC.
      final hlsFmp4Avc = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('hevc', 10000)]),
          ],
        ),
        Stream(
          protocolName: 'http_hls',
          format: [
            Format(formatName: 'fmp4', codec: [_codec('avc', 10000)]),
            Format(formatName: 'ts', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(hlsFmp4Avc, (stream: 0, format: 0, codec: 0)),
        (stream: 1, format: 0, codec: 0),
      );

      // Without FLV AVC or HLS fMP4 AVC, falls back to HLS TS AVC.
      final hlsTsAvc = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('hevc', 10000)]),
          ],
        ),
        Stream(
          protocolName: 'http_hls',
          format: [
            Format(formatName: 'ts', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(hlsTsAvc, (stream: 0, format: 0, codec: 0)),
        (stream: 1, format: 0, codec: 0),
      );

      // When only FLV HEVC is offered, still returns null (fail-closed).
      final flvHevcOnly = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('hevc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(flvHevcOnly, (stream: 0, format: 0, codec: 0)),
        isNull,
      );
      expect(
        TvExoLiveSource.onTv(
          flvHevcOnly,
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        isNull,
      );
    });

    test('ExoPlayer also prefers HLS fMP4 when live accel is active and no '
        'manual pick is saved (M18.6)', () async {
      RipperPlayer.kotlinForTesting = true;
      addTearDown(() => RipperPlayer.kotlinForTesting = null);
      addTearDown(
        () => GStorage.setting.deleteAll([
          RipperSettings.liveAccelKey,
          SettingBoxKey.threadRipperEnabled,
        ]),
      );

      // Default (liveAccelActive + preferLiveAccel: true): both AVC and HEVC
      // FLV switch to HLS fMP4.
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 1),
      );

      // Manual pick (preferLiveAccel: false): AVC stays FLV, HEVC still
      // switches to HLS fMP4 for Media3.
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: false,
        ),
        (stream: 0, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: false,
        ),
        (stream: 1, format: 0, codec: 1),
      );

      // 直播加速 off: AVC stays FLV, HEVC still switches to HLS fMP4.
      await GStorage.setting.put(RipperSettings.liveAccelKey, false);
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 0, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 1),
      );

      // 线程撕裂者 off: AVC stays FLV, HEVC still switches to HLS fMP4.
      await GStorage.setting.put(RipperSettings.liveAccelKey, true);
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, false);
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 0, format: 0, codec: 0),
      );
      expect(
        TvExoLiveSource.onTv(
          _room(),
          (stream: 0, format: 0, codec: 1),
          preferLiveAccel: true,
        ),
        (stream: 1, format: 0, codec: 1),
      );

      // FLV-only room (no HLS fMP4 AVC): falls back cleanly to (0, 0, 0).
      await GStorage.setting.put(SettingBoxKey.threadRipperEnabled, true);
      final flvOnly = [
        Stream(
          protocolName: 'http_stream',
          format: [
            Format(formatName: 'flv', codec: [_codec('avc', 10000)]),
          ],
        ),
      ];
      expect(
        TvExoLiveSource.onTv(
          flvOnly,
          (stream: 0, format: 0, codec: 0),
          preferLiveAccel: true,
        ),
        (stream: 0, format: 0, codec: 0),
      );
    });

    test('the TV defaults are ExoPlayer\'s buffer, as doubles', () {
      const d = TvPlatform.defaultTvSettings;
      expect(d[SettingBoxKey.bufferSize], 100.0);
      expect(d[SettingBoxKey.bufferSec], 180.0);
      expect(d[SettingBoxKey.liveBufferSize], 64.0);
      expect(d.containsKey(SettingBoxKey.liveBufferSec), isFalse);
      for (final k in const [
        SettingBoxKey.bufferSize,
        SettingBoxKey.bufferSec,
        SettingBoxKey.liveBufferSize,
      ]) {
        expect(d[k], isA<double>());
      }
    });

    test('the defaults fill only unset keys', () async {
      final box = await Hive.openBox<dynamic>(
        'defaults_test',
        bytes: Uint8List(0),
      );
      await box.put(SettingBoxKey.bufferSize, 32.0);
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.bufferSize), 32.0);
      expect(box.get(SettingBoxKey.bufferSec), 180.0);
      expect(box.get(SettingBoxKey.liveBufferSize), 64.0);
      await box.close();
    });

    test('the buffer\'s size defaults follow the heap, below 164 MB '
        '(M21.7)', () async {
      expect(TvExoSettings.bufferDefault(100, null), 100);
      expect(TvExoSettings.bufferDefault(100, 192 << 20), 100);
      expect(TvExoSettings.bufferDefault(64, 192 << 20), 64);
      expect(TvExoSettings.bufferDefault(100, 164 << 20), 100);
      expect(TvExoSettings.bufferDefault(100, 128 << 20), 64);
      expect(TvExoSettings.bufferDefault(64, 96 << 20), 32);
      expect(TvExoSettings.bufferDefault(100, 64 << 20), 16);
      expect(TvExoSettings.sizedDefault(SettingBoxKey.bufferSec, 180.0), 180.0);

      final box = await Hive.openBox<dynamic>(
        'heap_defaults_test',
        bytes: Uint8List(0),
      );
      TvExoSettings.normalHeap = 96 << 20;
      // With `largeHeap` (`M20.18`): the defaults don't grow with it.
      TvExoSettings.heapLimit = 512 << 20;
      await TvPlatform.seedTvDefaultsToBox(box);
      expect(box.get(SettingBoxKey.bufferSize), 32.0);
      expect(box.get(SettingBoxKey.liveBufferSize), 32.0);
      expect(box.get(SettingBoxKey.bufferSec), 180.0);
      await box.close();

      // The TV this was measured on keeps its defaults.
      final tv = await Hive.openBox<dynamic>(
        'heap_defaults_tv_test',
        bytes: Uint8List(0),
      );
      TvExoSettings.normalHeap = 192 << 20;
      await TvPlatform.seedTvDefaultsToBox(tv);
      expect(tv.get(SettingBoxKey.bufferSize), 100.0);
      expect(tv.get(SettingBoxKey.liveBufferSize), 64.0);
      await tv.close();
      TvExoSettings.normalHeap = TvExoSettings.heapLimit = null;
    });

    test('the buffer descriptions show the heap limit', () async {
      _mockBridge(
        (call) async => switch (call.method) {
          'heapLimit' => 512 << 20,
          'normalHeap' => 192 << 20,
          _ => null,
        },
      );
      await TvExoSettings.load();
      expect(TvExoSettings.normalHeap, 192 << 20);
      await GStorage.setting.putAll(<String, Object>{
        SettingBoxKey.bufferSize: 100.0,
        SettingBoxKey.bufferSec: 180.0,
        SettingBoxKey.liveBufferSize: 64.0,
        SettingBoxKey.liveBufferSec: 0.0,
      });
      expect(TvExoSettings.bufferSize, startsWith('当前：100MB。'));
      for (final text in [
        TvExoSettings.bufferSize,
        TvExoSettings.bufferSec,
        TvExoSettings.liveBufferSize,
        TvExoSettings.liveBufferSec,
      ]) {
        // The heap isn't all the buffer's (`M27.22`): over 3/4 of it in use,
        // Android closes a page that was left, and the rest of the app has
        // taken up to 81 MB of that beside a 100 MB buffer (`M20.18`).
        expect(text, contains('Java 堆，本机共 512 MB。缓冲超过约 300 MB 时，离开应用后'));
        expect(text, isNot(contains('上限 512')));
        expect(text, isNot(contains('mpv')));
      }
      expect(TvExoSettings.liveBufferSize, startsWith('当前：64MB。'));
      expect(TvExoSettings.liveBufferSec, startsWith('当前：不限制。'));
      TvExoSettings.normalHeap = TvExoSettings.heapLimit = null;
      expect(TvExoSettings.heapNote(null), isNot(contains('MB')));
      expect(TvExoSettings.heapNote(256 << 20), contains('超过约 110 MB'));
      expect(TvExoSettings.heapNote(96 << 20), contains('超过约 16 MB'));
    });

    group('音量均衡', () {
      // The filter upstream builds for mpv from the stored value and the
      // video's measurement, which the adapter reads.
      String? filter(String config, Map<String, Object>? volume) {
        final param = AudioNormalization.getParamFromConfig(config);
        final f = AudioNormalization.parse(
          volume == null ? null : Volume.fromJson(volume),
          param,
        );
        return f.isEmpty ? null : '"[aid1] $f [ao]"';
      }

      Map<String, Object> measured(num i) => {
        'measured_i': i,
        'measured_lra': 4.5,
        'measured_tp': -2.1,
        'measured_threshold': -29.7,
        'target_offset': 0.9,
        'target_i': -14,
        'target_tp': -1,
      };

      TvExoNormalization resolve(String config, Map<String, Object>? v) =>
          TvExoNormalization.resolve(
            config: config,
            fallback: '1',
            filter: filter(config, v),
          );

      test('标准 and 高动态 are one gain toward -14 and -24 LUFS', () {
        const standard = TvExoNormalization.standard;
        const high = TvExoNormalization.highDynamic;
        expect(
          resolve(standard, measured(-19.4)),
          const TvExoNormalization.loudness(-14 - -19.4, -1),
        );
        expect(
          resolve(high, measured(-16.4)),
          const TvExoNormalization.loudness(-24 - -16.4, -1),
        );
      });

      test('nothing without a usable measurement, and no fallback', () {
        for (final config in const [
          TvExoNormalization.standard,
          TvExoNormalization.highDynamic,
        ]) {
          expect(resolve(config, null).mode, 'off');
          expect(resolve(config, measured(0.001)).mode, 'off');
          expect(resolve(config, measured(-28.5)).mode, 'off');
          expect(resolve(config, measured(-28)).mode, 'loudness');
        }
      });

      test('动态压缩 is upstream\'s dynaudnorm, with or without data', () {
        expect(resolve('1', measured(-19.4)).mode, 'dynamic');
        expect(resolve('1', null).mode, 'dynamic');
        expect(resolve('0', measured(-19.4)).mode, 'off');
      });

      test(
        'a value stored before: 预设 loudnorm as before',
        () async {
          // Upstream builds its fallback into the filter from the stored one.
          await GStorage.setting.put(SettingBoxKey.fallbackNormalization, '1');
          addTearDown(
            () => GStorage.setting.delete(SettingBoxKey.fallbackNormalization),
          );
          expect(
            resolve('2', measured(-22.5)),
            const TvExoNormalization.loudness(-16 - -22.5, -1.5),
          );
          expect(resolve('2', null).mode, 'dynamic');
          expect(resolve('2', measured(0.001)).mode, 'dynamic');
        },
      );

      test('自定义 reads loudnorm\'s I and TP, or dynaudnorm\'s numbers', () {
        expect(
          resolve('loudnorm=I=-18:LRA=7:TP=-0.5', measured(-20)),
          const TvExoNormalization.loudness(2, -0.5),
        );
        // ffmpeg's defaults where the string gives none. A bare `loudnorm`
        // gets no measurement from upstream's builder, so it does nothing.
        expect(resolve('loudnorm', measured(-20)).mode, 'off');
        expect(
          resolve('loudnorm=LRA=7', measured(-20)),
          const TvExoNormalization.loudness(-4, -2),
        );
        expect(resolve('loudnorm=I=-18', null).mode, 'off');
        expect(
          resolve('dynaudnorm=f=100:g=7:p=0.8', null).toArgs(),
          <String, Object>{
            'mode': 'dynamic',
            'frameMs': 100,
            'window': 7,
            'targetRms': 0.0,
            'peak': 0.8,
            'maxGain': 10.0,
          },
        );
        expect(resolve('acompressor=threshold=0.1', measured(-20)).mode, 'off');
        expect(TvExoSettings.isCustom('loudnorm=I=-18'), isTrue);
        expect(TvExoSettings.isCustom(TvExoNormalization.standard), isFalse);
        expect(TvExoSettings.isCustom('1'), isFalse);
        expect(TvExoSettings.isCustom('2'), isFalse);
      });

      test('the setting shows the five options and what each does', () {
        expect(TvExoSettings.normalizationOptions.map((o) => o.$2), [
          '关闭',
          '标准 (-14 LUFS)',
          '高动态 (-24 LUFS)',
          '动态压缩',
          '自定义',
        ]);
        expect(TvExoSettings.normalizationSubtitleFor('0'), '当前:「关闭」');
        final standard = TvExoSettings.normalizationSubtitleFor(
          TvExoNormalization.standard,
        );
        expect(standard, startsWith('当前:「标准 (-14 LUFS)」'));
        expect(standard, contains('-28 LUFS'));
        expect(standard, contains('杜比全景声'));
        expect(
          TvExoSettings.normalizationSubtitleFor('1'),
          startsWith('当前:「动态压缩」'),
        );
        expect(
          TvExoSettings.normalizationSubtitleFor('loudnorm=I=-20'),
          allOf(startsWith('当前:「自定义」：loudnorm=I=-20'), contains('-28 LUFS')),
        );
        expect(
          TvExoSettings.normalizationSubtitleFor('dynaudnorm=f=100'),
          contains('f、g、r、p、m'),
        );
        expect(
          TvExoSettings.normalizationSubtitleFor('acompressor'),
          contains('按关闭处理'),
        );
        expect(TvExoSettings.normalizationSubtitleFor('2'), contains('旧设置'));
      });

      test('a 自定义 stored before it was checked says what plays instead, '
          'and doesn\'t throw (M19.7, N18)', () {
        expect(
          TvExoSettings.normalizationSubtitleFor('dynaudnorm=f=NaN:m=0.001'),
          allOf(
            contains('dynaudnorm 的「f=NaN」不是数字'),
            contains('播放时取范围内的值或缺省值'),
          ),
        );
        expect(
          TvExoSettings.normalizationSubtitleFor('loudnorm=I=0'),
          contains('loudnorm 的 I 应在 -70 到 -5 之间'),
        );
        expect(
          TvExoSettings.normalizationSubtitleFor('dynaudnorm=f=100'),
          isNot(contains('播放时取范围内的值')),
        );
      });
    });

    group('the quality list', () {
      test('drops what no decoder declares; upstream falls back', () {
        final model = _model();
        // P5 has no Dolby Vision decoder; AV1 4K isn't declared.
        final removed = TvExoQualities.apply(model, const [
          'dolbyVision',
          'no',
          'yes',
          'yes',
          'no',
          'yes',
          'yes',
        ], _allHdr);
        expect(removed, ['126 dvh1.05.06', '120 av01.0.13M.08']);
        expect(model.dash!.video!.map((v) => v.codecs), [
          'dvh1.08.07',
          'hev1.2.4.L156.90',
          'hev1.1.6.L156.90',
          'avc1.640032',
          'avc1.640032',
        ]);
        final f120 = model.supportFormats!.firstWhere((f) => f.quality == 120);
        expect(f120.codecs, ['hev1.1.6.L156.90']);
        // A quality where only some streams play says which (M17.10).
        expect(_desc(model, 126), '杜比视界（仅 Profile 8）');
        expect(_desc(model, 120), '4K 超清（仅 HEVC）');
        expect(model.acceptQuality, [126, 125, 120, 116, 80]);
      });

      test('a quality with nothing playable is greyed and named, and '
          'upstream picks the next one', () {
        final model = _model();
        TvExoQualities.apply(model, const [
          'no',
          'no',
          'yes',
          'yes',
          'yes',
          'yes',
          'yes',
        ], _allHdr);
        expect(
          model.dash!.video!.availableVideoQualities,
          isNot(contains(126)),
        );
        expect(model.acceptQuality, [125, 120, 116, 80]);
        expect(_desc(model, 126), '杜比视界${TvExoQualities.unsupportedSuffix}');
        final (q, _, _, video) = VideoUtils.findTargetVideo(
          model.dash!.video!,
          126,
          model.acceptQuality,
          model.supportFormats!,
          const [],
        );
        expect(q, 125);
        expect(video.codecs, 'hev1.2.4.L156.90');
      });

      test('Profile 8.4 on its base layer is labelled HLG', () {
        final model = _model();
        TvExoQualities.apply(model, const [
          'baseLayer',
          'no',
          'yes',
          'yes',
          'yes',
          'yes',
          'yes',
        ], _allHdr);
        expect(_desc(model, 126), '杜比视界${TvExoQualities.hlgSuffix}');
      });

      test('the HLG label shows when nothing is taken out too '
          '(M17.11 review)', () {
        final model = _model();
        final removed = TvExoQualities.apply(model, const [
          'baseLayer',
          'baseLayer',
          'yes',
          'yes',
          'yes',
          'yes',
          'yes',
        ], _allHdr);
        expect(removed, isEmpty);
        expect(model.dash!.video, hasLength(7));
        expect(_desc(model, 126), '杜比视界${TvExoQualities.hlgSuffix}');
        expect(_desc(model, 120), '4K 超清');
      });

      test('HDR needs a display that reports it', () {
        final model = _model();
        TvExoQualities.apply(model, const [
          'dolbyVision',
          'dolbyVision',
          'yes',
          'yes',
          'yes',
          'yes',
          'yes',
        ], const {});
        expect(model.dash!.video!.availableVideoQualities, {120, 116, 80});
        expect(_desc(model, 125), 'HDR 真彩（屏幕未报告 HDR10）');
        expect(_desc(model, 126), '杜比视界（屏幕未报告杜比视界）');
        expect(
          TvExoQualities.playable(126, 'dolbyVision', const {
            TvExoQualities.displayHdr10,
          }),
          isFalse,
        );
        expect(
          TvExoQualities.playable(126, 'baseLayer', const {
            TvExoQualities.displayHlg,
          }),
          isTrue,
        );
        expect(TvExoQualities.playable(80, 'yes', const {}), isTrue);
      });

      test('nothing playable leaves the list as served', () {
        final model = _model();
        expect(
          TvExoQualities.apply(model, List.filled(7, 'no'), _allHdr),
          isEmpty,
        );
        expect(model.dash!.video, hasLength(7));
      });

      test('a frame rate sent as a ratio is read like a decimal (N3, '
          'M19.14)', () async {
        expect(TvExoQualities.frameRate('16000/672'), closeTo(23.81, 0.01));
        expect(TvExoQualities.frameRate('30000/1001'), closeTo(29.97, 0.01));
        expect(TvExoQualities.frameRate('29.970'), 29.97);
        expect(TvExoQualities.frameRate('60'), 60);
        for (final bad in [null, '', 'abc', '1/0', '/25', '25/']) {
          expect(TvExoQualities.frameRate(bad), isNull, reason: '$bad');
        }
        final sent = <Object?>[];
        _mockBridge((call) async {
          if (call.method == 'supports') {
            for (final s in call.arguments as List) {
              sent.add((s as Map)['frameRate']);
            }
            return List.filled((call.arguments as List).length, 'yes');
          }
          return call.method == 'displayHdr' ? [1, 2, 3, 4] : null;
        });
        final model = _model();
        model.dash!.video!.last.frameRate = '16000/672';
        await TvExoQualities.onTv(model);
        expect(sent.first, 60.0);
        expect(sent.last, closeTo(23.81, 0.01));
      });

      test('a quality with no new_description keeps its name with a suffix '
          '(N22, M19.14)', () {
        final model = _model();
        model.supportFormats!.firstWhere((f) => f.quality == 120).newDesc =
            null;
        TvExoQualities.apply(model, const [
          'yes',
          'yes',
          'yes',
          'yes',
          'no',
          'yes',
          'yes',
        ], _allHdr);
        // From display_desc, as the report names it; not "120（仅 HEVC）".
        expect(_desc(model, 120), '4K 超清（仅 HEVC）');
      });

      test('a 仍要尝试 stream opens as a try each time the page opens it, '
          'and only for that play link (V16, M19.14)', () {
        final model = _model();
        TvExoQualities.apply(model, const [
          'dolbyVision',
          'no',
          'yes',
          'yes',
          'yes',
          'yes',
          'yes',
        ], _allHdr);
        final p5 = _model().dash!.video![1];
        expect(
          model.dash!.video!.map((v) => v.codecs),
          isNot(contains(p5.codecs)),
        );
        final p84 = model.dash!.video!.first;
        expect(TvExoQualities.restore(model, p5), isTrue);
        final restored = model.dash!.video!.firstWhere(
          (v) => v.codecs == p5.codecs,
        );
        // Ahead of P8.4 in 杜比视界, so upstream's pick plays the one tried
        // (M19.16, lead 5).
        expect(model.dash!.video!.firstWhere((v) => v.id == 126), restored);
        final (_, _, _, picked) = VideoUtils.findTargetVideo(
          model.dash!.video!,
          126,
          model.acceptQuality,
          model.supportFormats!,
          VideoDecodeFormatType.values,
        );
        expect(picked, restored);
        expect(model.supportFormats!.first.codecs, [
          'dvh1.08.07',
          'dvh1.05.06',
        ]);
        expect(
          TvExoQualities.restore(
            model,
            VideoItem(id: 80, baseUrl: 'x', quality: VideoQuality.high1080),
          ),
          isTrue,
          reason: 'a stream with no codecs',
        );
        // Back to the page, an 音质 change, 听视频 off: each a new open.
        for (var i = 0; i < 3; i++) {
          TvExoQualities.beforeOpen(model, restored);
          expect(TvExoPlayer.tryAnywayNext, isTrue, reason: 'open ${i + 1}');
          TvExoPlayer.tryAnywayNext = false;
        }
        TvExoQualities.beforeOpen(model, p84);
        expect(TvExoPlayer.tryAnywayNext, isFalse);
        // A fresh play link starts unmarked.
        TvExoQualities.beforeOpen(_model(), restored);
        expect(TvExoPlayer.tryAnywayNext, isFalse);
      });

      test('audio the TV can neither decode nor pass through is dropped '
          'before upstream picks (V10, M19.14)', () {
        final model = _model()..dash!.audio = _audio();
        final dolby = model.dash!.audio![1];
        expect(VideoUtils.findTargetAudio(model.dash!.audio!, 30250), dolby);
        final dropped = TvExoQualities.applyAudio(model, const [
          'decode',
          'no',
          'decode',
          'decode',
        ]);
        expect(dropped, [dolby]);
        expect(model.dash!.audio!.map((a) => a.id), [30251, 30280, 30216]);
        // A saved 杜比全景声 now gets the AAC one below it.
        final picked = VideoUtils.findTargetAudio(model.dash!.audio!, 30250);
        expect(picked.id, 30280);
        expect(
          TvExoQualities.audioFallbackText(dolby, picked),
          '杜比全景声：无法在当前音频输出上播放，本次使用 192K',
        );

        // No answer keeps a stream, and with none left the list stays.
        final unknown = _model()..dash!.audio = _audio();
        expect(
          TvExoQualities.applyAudio(unknown, const [null, null, 'no']),
          hasLength(1),
        );
        expect(unknown.dash!.audio!.map((a) => a.id), [30251, 30250, 30216]);
        final none = _model()..dash!.audio = _audio();
        expect(TvExoQualities.applyAudio(none, List.filled(4, 'no')), isEmpty);
        expect(none.dash!.audio, hasLength(4));
      });

      test(
        'the hook asks the audio output afresh each time (V10, M19.14)',
        () async {
          TvExoPlayer.clearAudioSupportForTesting();
          final asked = <List<Object?>>[];
          var eac3 = 'no';
          _mockBridge((call) async {
            if (call.method != 'audioSupport') return null;
            final codecs = call.arguments as List;
            asked.add(codecs);
            return [for (final c in codecs) c == 'ec-3' ? eac3 : 'decode'];
          });
          final model = _model()..dash!.audio = _audio();
          await TvExoQualities.onTv(model, prefer: _prefersAudio(30251));
          expect(asked.single, ['fLaC', 'ec-3', 'mp4a.40.2']);
          expect(model.dash!.audio!.map((a) => a.id), [30251, 30280, 30216]);
          // A soundbar plugged in since: 杜比全景声 passes through now.
          eac3 = 'passthrough';
          final next = _model()..dash!.audio = _audio();
          await TvExoQualities.onTv(next, prefer: _prefersAudio(30251));
          expect(asked, hasLength(2));
          expect(next.dash!.audio, hasLength(4));
          expect(
            await TvExoPlayer.audioSupport(['ec-3']),
            ['passthrough'],
            reason: '音质 reads the last answer',
          );
        },
      );

      test('the hook asks the bridge on TV', () async {
        final calls = <String>[];
        _mockBridge((call) async {
          calls.add(call.method);
          return switch (call.method) {
            'supports' => [
              for (final s in call.arguments as List)
                (s as Map)['codecs'].toString().startsWith('dvh1.05')
                    ? 'no'
                    : 'yes',
            ],
            'displayHdr' => [1, 2, 3, 4],
            _ => null,
          };
        });
        final model = _model();
        await TvExoQualities.onTv(model);
        expect(calls, contains('supports'));
        expect(model.dash!.video, hasLength(6));
      });

      test('the hook reads displayHdr afresh on each call (R33c)', () async {
        var displayHdr = [1, 2, 3, 4];
        var hdrCalls = 0;
        _mockBridge((call) async {
          return switch (call.method) {
            'supports' => [
              for (final s in call.arguments as List)
                (s as Map)['codecs'].toString().startsWith('dvh1.')
                    ? 'dolbyVision'
                    : 'yes',
            ],
            'displayHdr' => () {
              hdrCalls++;
              return displayHdr;
            }(),
            _ => null,
          };
        });
        final first = _model();
        await TvExoQualities.onTv(first);
        expect(hdrCalls, 1);
        expect(first.dash!.video, hasLength(7));

        // Display loses HDR capability before the next open.
        displayHdr = const [];
        final second = _model();
        await TvExoQualities.onTv(second);
        expect(hdrCalls, 2);
        // Both Dolby Vision (126) and HDR10 (125) are dropped.
        expect(second.dash!.video!.map((v) => v.id), isNot(contains(126)));
        expect(second.dash!.video!.map((v) => v.id), isNot(contains(125)));
      });
    });

    group('why a quality can\'t play (M17.10)', () {
      const hevc52 = TvExoStream(
        codecs: 'hev1.2.4.L156.90',
        width: 3996,
        height: 2160,
        frameRate: 24.39,
      );

      test('codec strings in words', () {
        expect(TvExoCodec.describe('avc1.640033'), 'AVC High 5.1');
        expect(TvExoCodec.describe('avc1.640032'), 'AVC High 5');
        expect(TvExoCodec.describe('hev1.1.6.L150.90'), 'HEVC Main 5');
        expect(TvExoCodec.describe('hev1.2.4.L156.90'), 'HEVC Main 10 5.2');
        expect(TvExoCodec.describe('av01.0.13M.10'), 'AV1 Main 10 5.1');
        expect(TvExoCodec.describe('av01.0.08M.08'), 'AV1 Main 4');
        expect(TvExoCodec.describe('dvhe.05.07'), '杜比视界 Profile 5');
        expect(TvExoCodec.level('hev1.2.4'), '');
        expect(TvExoCodec.decoder('c2.mtk.hevc.decoder'), 'c2.mtk.hevc');
        // Android's constants: HEVC Main tier 5.1 and 5.2, AVC 5.1, AV1 5.1.
        expect(TvExoCodec.androidLevel('hev1', 0x10000), '5.1');
        expect(TvExoCodec.androidLevel('hev1', 0x40000), '5.2');
        expect(TvExoCodec.androidLevel('hev1', 0x20000), '5.1 High');
        expect(TvExoCodec.androidLevel('avc1', 0x8000), '5.1');
        expect(TvExoCodec.androidLevel('av01', 0x2000), '5.1');
        expect(TvExoCodec.androidLevel('av01', 3), isNull);
        // Dolby Vision's, with 8K30 before 8K60 (N11, M19.14).
        expect(TvExoCodec.androidLevel('dvhe', 0x200), 'UHD120');
        expect(TvExoCodec.androidLevel('dvhe', 0x400), '8K30');
        expect(TvExoCodec.androidLevel('dvhe', 0x800), '8K60');
      });

      test('each refusal has a short reason and a detail line', () {
        TvExoRefusal r(Map<String, Object?> m, [TvExoStream s = hevc52]) =>
            TvExoRefusal.fromBridge(m, s);
        final level = r({
          'kind': 'level',
          'decoder': 'c2.mtk.hevc.decoder',
          'maxLevel': 0x10000,
        });
        expect(level.short, 'HEVC 5.2 超出解码器 5.1');
        expect(
          level.detail,
          '3996×2160@24 · HEVC Main 10 5.2 · c2.mtk.hevc 最高 5.1',
        );
        final size = r({
          'kind': 'size',
          'decoder': 'c2.mtk.hevc.decoder',
          'maxWidth': 4096,
          'maxHeight': 2304,
        });
        expect(size.short, '解码器最高 4096×2304');
        expect(size.detail, endsWith('c2.mtk.hevc 最高 4096×2304'));
        expect(
          r({'kind': 'rate', 'decoder': 'x', 'maxFps': 30}).short,
          '解码器在此分辨率最高 30 帧',
        );
        // Only a software decoder, which declares the stream (M19.16, lead
        // 19): said so, not "不支持".
        final software = r({
          'kind': 'software',
          'decoder': 'c2.android.av1.decoder',
        }, const TvExoStream(codecs: 'av01.0.13M.10'));
        expect(software.short, '仅有 AV1 软件解码器');
        expect(software.detail, endsWith('c2.android.av1 是软件解码器'));
        expect(
          r({
            'kind': 'noDecoder',
          }, const TvExoStream(codecs: 'av01.0.13M.10')).short,
          '无 AV1 解码器',
        );
        expect(
          r({
            'kind': 'dvProfile',
            'dvProfile': 7,
            'dvDecoders': 1,
          }, const TvExoStream(codecs: 'dvhe.07.06')).short,
          '无 Profile 7 解码器',
        );
        expect(
          r({
            'kind': 'dvProfile',
            'dvProfile': 5,
            'dvDecoders': 0,
          }, const TvExoStream(codecs: 'dvhe.05.06')).short,
          '无杜比视界解码器',
        );
        expect(
          r({'kind': 'profile', 'decoder': 'x', 'profile': 2}).short,
          '解码器不支持 HEVC Main 10',
        );
        expect(
          const TvExoRefusal.display(hevc52, 'HDR10').short,
          '屏幕未报告 HDR10',
        );
        expect(r({'kind': 'size'}).tryable, isFalse);
        expect(r({'kind': 'size', 'tryable': true}).tryable, isTrue);
      });

      test('仍要尝试 is offered for every refused stream but the dev cap, and '
          'says when a try is unlikely to play (M21.6)', () {
        TvExoRefusal r(Map<String, Object?> m, [TvExoStream s = hevc52]) =>
            TvExoRefusal.fromBridge(m, s);
        final noDecoder = r({
          'kind': 'noDecoder',
        }, const TvExoStream(codecs: 'av01.0.13M.10'));
        final dv = r({
          'kind': 'dvProfile',
          'dvProfile': 5,
          'dvDecoders': 0,
        }, const TvExoStream(codecs: 'dvhe.05.06'));
        const display = TvExoRefusal.display(hevc52, 'HDR10');
        final level = r({
          'kind': 'level',
          'decoder': 'c2.mtk.hevc.decoder',
          'maxLevel': 0x10000,
          'tryable': true,
        });
        for (final refusal in [noDecoder, dv, display, level]) {
          expect(refusal.canTry, isTrue, reason: refusal.kind);
        }
        expect(r({'kind': 'limit'}).canTry, isFalse);
        expect(
          TvExoPicks.tryAnywayDetail(noDecoder),
          endsWith('无解码器。没有解码器声明支持，多半无法播放。只试一次，失败时停在失败画面'),
        );
        expect(
          TvExoPicks.tryAnywayDetail(dv),
          endsWith('无杜比视界解码器。没有解码器声明支持，多半无法播放。只试一次，失败时停在失败画面'),
        );
        expect(
          TvExoPicks.tryAnywayDetail(display),
          endsWith('屏幕未报告 HDR10。画面可能不正常。只试一次，失败时停在失败画面'),
        );
        expect(
          TvExoPicks.tryAnywayDetail(level),
          endsWith('c2.mtk.hevc 最高 5.1。只试一次，失败时停在失败画面'),
        );
      });

      test('the quality list keeps each stream\'s reason, and the toast says '
          'what plays instead of the saved quality', () {
        final model = _model();
        final served = model.dash!.video!.firstWhere(
          (v) => v.id == 120 && v.codecs!.startsWith('hev1'),
        );
        TvExoQualities.apply(model, const [
          {'support': 'dolbyVision', 'decoder': 'c2.mtk.dvhe.stn.decoder'},
          {
            'support': 'no',
            'reason': {'kind': 'dvProfile', 'dvProfile': 5, 'dvDecoders': 1},
          },
          {'support': 'yes'},
          {
            'support': 'no',
            'reason': {
              'kind': 'level',
              'decoder': 'c2.mtk.hevc.decoder',
              'maxLevel': 0x10000,
              'tryable': true,
            },
          },
          {
            'support': 'no',
            'reason': {'kind': 'noDecoder'},
          },
          {'support': 'yes'},
          {'support': 'yes'},
        ], _allHdr);
        // 4K has nothing left: its reason is the preferred codec's.
        expect(_desc(model, 120), '4K 超清（HEVC 5.2 超出解码器 5.1）');
        expect(_desc(model, 126), '杜比视界（仅 Profile 8）');
        final report = TvExoQualities.reportOf(model)!;
        expect(report.refused(120), isTrue);
        expect(
          report
              .refusedOf(120, const [VideoDecodeFormatType.AV1])
              .first
              .refusal!
              .short,
          '无 AV1 解码器',
        );
        expect(report.streamOf(served)!.refusal!.tryable, isTrue);
        final picked = model.dash!.video!.firstWhere((v) => v.id == 116);
        expect(
          TvExoQualities.fallbackText(model, served, picked),
          '4K 超清 HEVC：HEVC 5.2 超出解码器 5.1，本次使用 1080P 60帧 AVC',
        );
        expect(TvExoQualities.fallbackText(model, picked, picked), isNull);
        // 仍要尝试 puts the stream back for one try.
        expect(TvExoQualities.restore(model, served), isTrue);
        expect(model.dash!.video, contains(served));
        expect(model.acceptQuality, contains(120));
      });

      test('the failure screen gives the reason in the same words', () {
        expect(
          TvExoPlayer.failureText(const {
            'kind': 'unsupported',
            'codecs': 'hev1.2.4.L156.90',
            'width': 3996,
            'height': 2160,
            'frameRate': 24.39,
            'reason': {
              'kind': 'level',
              'decoder': 'c2.mtk.hevc.decoder',
              'maxLevel': 0x10000,
            },
          }, live: false),
          '无法播放：HEVC 5.2 超出解码器 5.1\n'
          '3996×2160@24 · HEVC Main 10 5.2 · c2.mtk.hevc 最高 5.1',
        );
      });

      test('仍要尝试 opens once with the bridge told, and a failure doesn\'t '
          'retry', () async {
        final calls = <MethodCall>[];
        _mockBridge((call) async {
          calls.add(call);
          return null;
        });
        final player = await TvExoPlayer.create(isLive: () => false);
        TvExoPlayer.tryAnywayNext = true;
        await player.open(const Media('https://cdn/8k.m4s'), play: false);
        final open = calls.lastWhere((c) => c.method == 'open');
        expect((open.arguments as Map)['tryAnyway'], isTrue);
        expect(TvExoPlayer.tryAnywayNext, isFalse);
        expect(player.tryingAnyway, isTrue);
        // A decoder error, recoverable or not, ends on the failure screen.
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              _channel.name,
              _channel.codec.encodeMethodCall(
                MethodCall('error', {
                  'gen': (open.arguments as Map)['gen'],
                  'kind': 'network',
                  'recoverable': true,
                }),
              ),
              (_) {},
            );
        expect(player.failed.value, startsWith('仍要尝试失败：'));
        // The next open is a normal one.
        await player.open(const Media('https://cdn/1080.m4s'), play: false);
        expect(
          (calls.lastWhere((c) => c.method == 'open').arguments
              as Map)['tryAnyway'],
          isFalse,
        );
        await player.dispose();
      });

      test('音量均衡 works from the loudness alone, as when it was off when '
          'the player was made', () {
        TvExoNormalization r(String config, {double? measured, bool? live}) =>
            TvExoNormalization.resolve(
              config: config,
              fallback: '0',
              filter: null,
              measured: measured,
              live: live,
            );
        expect(
          r(TvExoNormalization.standard, measured: -19.4, live: false).gainDb,
          closeTo(5.4, 1e-9),
        );
        expect(
          r(TvExoNormalization.standard, live: false).mode,
          'off',
          reason: 'no measurement',
        );
        expect(r('1', live: false).mode, 'dynamic');
        expect(r('1', measured: -19.4, live: true).mode, 'off');
        expect(r('1').mode, 'off', reason: 'no filter, no live: as before');
        expect(
          r('2', measured: -20, live: false).gainDb,
          closeTo(4, 1e-9),
          reason: '预设 loudnorm\'s −16 LUFS',
        );
        expect(
          r('loudnorm=I=-18:TP=-2', measured: 0.001, live: false).mode,
          'off',
          reason: 'the placeholder',
        );
      });

      test(
        '音量均衡 reaches the bridge during playback, without reopening',
        () async {
          final calls = <MethodCall>[];
          _mockBridge((call) async {
            calls.add(call);
            return null;
          });
          final player = await TvExoPlayer.create(isLive: () => false);
          expect(await player.applyNormalization(), isNull);
          await player.open(
            const Media(
              'https://cdn/v.m4s',
              extras: {
                'lavfi-complex': '[aid1] loudnorm=I=-16:measured_I=-19.4 [ao]',
              },
            ),
            play: false,
          );
          calls.clear();
          await GStorage.setting.put(
            SettingBoxKey.audioNormalization,
            TvExoNormalization.highDynamic,
          );
          final now = await player.applyNormalization();
          expect(now!.mode, 'loudness');
          expect(now.gainDb, closeTo(-4.6, 1e-9));
          expect(calls.map((c) => c.method), ['setNormalization']);
          await GStorage.setting.delete(SettingBoxKey.audioNormalization);
          await player.dispose();
        },
      );

      test(
        'audio tracks: the bridge\'s answer, asked once per codec',
        () async {
          TvExoPlayer.clearAudioSupportForTesting();
          var asked = 0;
          _mockBridge((call) async {
            if (call.method != 'audioSupport') return null;
            asked++;
            return [
              for (final c in call.arguments as List)
                c == 'ec-3' ? 'passthrough' : 'decode',
            ];
          });
          expect(await TvExoPlayer.audioSupport(['ec-3', 'fLaC', null]), [
            'passthrough',
            'decode',
            null,
          ]);
          expect(await TvExoPlayer.audioSupport(['ec-3']), ['passthrough']);
          expect(asked, 1);
          expect(
            TvExoHudText.audioPlays('ec-3', null),
            '直通电视音频输出，不解码，不做音量均衡',
          );
          expect(TvExoHudText.audioPlays('fLaC', null), '电视解码，做音量均衡');
          expect(TvExoHudText.audioPlays('mp4a.40.2', 'no'), '此设备无法播放');
          // A phone's words (M20.6).
          TvPlatform.setTvModeForTesting(false);
          expect(
            TvExoHudText.audioPlays('ec-3', null),
            '直通本机音频输出，不解码，不做音量均衡',
          );
          expect(TvExoHudText.audioPlays('fLaC', null), '本机解码，做音量均衡');
        },
      );

      test('解码能力 in words', () {
        final caps = TvExoCapabilities.fromMap(const {
          'video': [
            {
              'name': 'c2.mtk.hevc.decoder',
              'mime': 'video/hevc',
              'hardware': true,
              'maxWidth': 4096,
              'maxHeight': 2304,
              'profiles': [
                [2, 0x20000],
                [1, 0x20000],
              ],
              'fps1080': 120.0,
              'fps2160': 64.0,
              'fps4320': null,
            },
            {
              'name': 'c2.mtk.dvhe.stn.decoder',
              'mime': 'video/dolby-vision',
              'hardware': true,
              'profiles': [
                [0x20, 0x100],
                [0x100, 0x100],
              ],
            },
          ],
          'audio': [
            {
              'name': 'c2.android.aac.decoder',
              'mime': 'audio/mp4a-latm',
              'maxChannels': 8,
              'maxSampleRate': 96000,
            },
          ],
          'passthrough': {'eac3joc': true, 'eac3': true, 'ac3': false},
          'maxChannels': 8,
          'displayHdr': [3, 1, 2, 4],
          'display': [3840, 2160, 60.0],
          'modes': [
            [3840, 2160, 60.0],
            [3840, 2160, 59.94],
            [1920, 1080, 50.000004],
          ],
        });
        final hevc = caps.video.first;
        expect(hevc.title, 'HEVC · c2.mtk.hevc.decoder（硬件）');
        expect(hevc.sizes, '最大 4096×2304 · 1080P 120 帧 · 4K 64 帧 · 8K 不支持');
        expect(hevc.profileLine, 'Main 最高 5.1 High · Main 10 最高 5.1 High');
        expect(
          caps.video.last.profileLine,
          'Profile 5 最高 UHD60 · Profile 8 最高 UHD60',
        );
        expect(caps.hdrText, '杜比视界 · HDR10 · HLG · HDR10+');
        expect(caps.passthroughText, 'E-AC-3 JOC（杜比全景声） · E-AC-3');
        expect(caps.audio.single.title, 'AAC · c2.android.aac.decoder');
        expect(caps.audio.single.detail, '最多 8 声道 · 最高 96 kHz');
        expect(caps.rows.first.detail, '3840×2160 @ 60 Hz');
        expect(
          caps.rows.firstWhere((r) => r.title == '支持的模式').detail,
          '3840×2160 @ 60 Hz\n3840×2160 @ 59.94 Hz\n1920×1080 @ 50 Hz',
        );
        expect(const TvExoCapabilities().hdrText, '未报告 HDR');
        expect(const TvExoCapabilities().passthroughText, '无（全部在电视上解码）');
        TvPlatform.setTvModeForTesting(false);
        expect(const TvExoCapabilities().passthroughText, '无（全部在本机上解码）');
      });

      testWidgets('the 解码能力 page lists every row, focusable', (
        tester,
      ) async {
        const caps = TvExoCapabilities(
          video: [
            TvExoVideoDecoder(
              name: 'c2.mtk.avc.decoder',
              mime: 'video/avc',
              hardware: true,
              maxWidth: 4096,
              maxHeight: 2304,
              fps1080: 120,
            ),
          ],
          passthrough: {'eac3': true},
          displayHdr: {2},
          display: (3840, 2160, 60.0),
        );
        await tester.pumpWidget(
          const MaterialApp(
            home: TvExoCapabilitiesPage(debugCapabilities: caps),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('解码能力（视频 1 · 音频 0）'), findsOneWidget);
        expect(find.text('屏幕'), findsOneWidget);
        expect(find.text('3840×2160 @ 60 Hz'), findsOneWidget);
        expect(find.text('HDR10'), findsOneWidget);
        expect(find.text('E-AC-3'), findsOneWidget);
        expect(find.text('视频解码器'), findsOneWidget);
        expect(find.text('AVC · c2.mtk.avc.decoder（硬件）'), findsOneWidget);
        expect(find.byType(ListTile), findsNWidgets(4));
      });

      testWidgets('解码能力 says the media service hangs instead of freezing '
          '(M19.6)', (tester) async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              TvExoPlayer.channel,
              (call) => Completer<Object?>().future,
            );
        TvExoPlayer.hungToast = (_) {};
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(TvExoPlayer.channel, null);
          TvExoPlayer.mediaServiceHung.value = false;
        });
        await tester.pumpWidget(
          const MaterialApp(home: TvExoCapabilitiesPage()),
        );
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.pump(TvExoPlayer.codecQueryTimeout);
        await tester.pump();
        expect(find.text(TvExoPlayer.mediaServiceHungText), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });

      test('the HUD\'s words', () {
        final facts = TvExoFacts()
          ..setVideo({'width': 1920, 'height': 1080, 'frameRate': -1})
          ..setMeasuredFps(59.6)
          ..setFirstFrame(1300);
        expect(
          TvExoHudText.routeHeader('http_hls', 'ts'),
          'HLS TS（http_hls · ts）',
        );
        expect(
          TvExoHudText.routeLabel(
            codecName: 'hevc',
            quality: '原画',
            host: 'cn-a',
          ),
          'HEVC · 原画 · cn-a',
        );
        facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
        expect(facts.audioPassthrough, isTrue);
        final rows = TvExoHudText.infoRows(facts);
        expect(rows.firstWhere((r) => r.$1 == '音频解码').$2, '直通电视音频输出（不解码）');
        facts.dispose();
      });

      test('closing live room clears playOwner only when it owns it (M27.10)', () {
        final source = File('lib/pages/live_room/view.dart').readAsStringSync();
        final disposeStart = source.indexOf('void dispose() {');
        expect(disposeStart, isNonNegative);
        final disposeEnd = source.indexOf('super.dispose();', disposeStart);
        expect(disposeEnd, greaterThan(disposeStart));
        final disposeBody = source.substring(disposeStart, disposeEnd);
        expect(
          disposeBody,
          contains(
            'if (PlPlayerController.playOwner == _playOwner) {\n'
            '      PlPlayerController.setPlayCallBack(null);\n'
            '    }',
          ),
        );
        expect(
          RegExp(r'PlPlayerController\.setPlayCallBack\(null\)')
              .allMatches(disposeBody)
              .length,
          1,
        );
      });

      test('播放信息\'s 音量均衡 says what is done to the sound (M20.11)', () {
        final facts = TvExoFacts();
        String row() => TvExoHudText.infoRows(
          facts,
        ).firstWhere((r) => r.$1 == '音量均衡').$2;
        // As an open does: resolved from the setting and the loudness, then
        // sent and kept.
        String sent(String setting, {double? measured, String fallback = '0'}) {
          facts.setNormalization(
            setting,
            TvExoNormalization.resolve(
              config: setting,
              fallback: fallback,
              filter: null,
              measured: measured,
              live: facts.live,
            ),
            measured,
          );
          return row();
        }

        const standard = TvExoNormalization.standard;
        const high = TvExoNormalization.highDynamic;
        expect(row(), '—', reason: 'nothing opened yet');
        facts.setAudio({'mime': 'audio/mp4a-latm', 'codecs': 'mp4a.40.2'});

        // On, and applied: the gain sent.
        expect(sent(standard, measured: -19.4), '标准 (-14 LUFS) · 调整 +5.4 dB');
        expect(sent(high, measured: -19.4), '高动态 (-24 LUFS) · 调整 -4.6 dB');
        // A video already at the target, as many are.
        expect(sent(standard, measured: -14), '标准 (-14 LUFS) · 调整 0 dB');
        expect(sent(standard, measured: -13.97), '标准 (-14 LUFS) · 调整 0 dB');
        expect(sent('1'), '动态压缩 · 随播放调整');
        expect(sent('loudnorm=I=-18', measured: -20), '自定义 · 调整 +2.0 dB');
        expect(sent('dynaudnorm=f=100'), '自定义 · 随播放调整');
        // 预设 loudnorm, stored before M17.9, and its fallback.
        expect(sent('2', measured: -22.5), '预设 loudnorm · 调整 +6.5 dB');
        expect(sent('2', fallback: '1'), '预设 loudnorm · 随播放调整');

        // On, but the video has no loudness data; 0.001 is Bilibili's word
        // for a video it never measured.
        for (final measured in [null, 0.001]) {
          expect(
            sent(standard, measured: measured),
            '标准 (-14 LUFS) · 本视频无响度数据，不调整',
          );
          expect(
            sent(high, measured: measured),
            '高动态 (-24 LUFS) · 本视频无响度数据，不调整',
          );
        }
        expect(sent('2'), '预设 loudnorm · 本视频无响度数据，不调整');

        // Nothing by design: too quiet a video, a filter Media3 can't run.
        expect(
          sent(standard, measured: -31.2),
          '标准 (-14 LUFS) · 本视频响度低于 -28 LUFS，不调整',
        );
        expect(
          sent('acompressor=threshold=0.1', measured: -20),
          '自定义 · ExoPlayer 仅支持 loudnorm 和 dynaudnorm，不调整',
        );

        // 关闭, with and without data.
        expect(sent('0', measured: -19.4), '关闭');
        expect(sent('0'), '关闭');

        // Passed through undecoded, whatever was sent.
        facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
        expect(sent(standard, measured: -19.4), '直通，不调整');

        // A live room.
        facts.setSource('https://cdn/live.flv', live: true, hls: false);
        expect(sent(standard), '直播不做均衡');

        facts.clear();
        expect(facts.normalization, isNull, reason: 'another video');
        facts.dispose();
      });

      test('播放信息\'s 音量均衡 claims no gain until the audio format is '
          'known (M20.11)', () {
        const standard = TvExoNormalization.standard;
        final facts = TvExoFacts();
        String row() => TvExoHudText.normalization(facts);
        void send(String setting, {double? measured}) => facts.setNormalization(
          setting,
          TvExoNormalization.resolve(
            config: setting,
            fallback: '0',
            filter: null,
            measured: measured,
            live: false,
          ),
          measured,
        );

        // Opened, and the sound may still be passed through undecoded.
        send('1');
        expect(row(), '动态压缩');
        send(standard, measured: -19.4);
        expect(row(), '标准 (-14 LUFS)');
        facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
        expect(row(), '直通，不调整');

        // The next video's sound is decoded.
        facts.clear();
        send(standard, measured: -19.4);
        expect(row(), '标准 (-14 LUFS)');
        facts.setAudio({'mime': 'audio/mp4a-latm', 'codecs': 'mp4a.40.2'});
        expect(row(), '标准 (-14 LUFS) · 调整 +5.4 dB');

        // Without loudness data nothing is adjusted either way.
        facts.clear();
        send(standard);
        expect(row(), '标准 (-14 LUFS) · 本视频无响度数据，不调整');
        facts.dispose();
      });

      test('播放信息\'s 音量均衡 follows what was sent, not a setting changed '
          'since (M20.11)', () async {
        _mockBridge((_) async => null);
        addTearDown(
          () => GStorage.setting.delete(SettingBoxKey.audioNormalization),
        );
        final player = await TvExoPlayer.create(isLive: () => false);
        String row() => TvExoHudText.normalization(player.facts);
        await GStorage.setting.put(
          SettingBoxKey.audioNormalization,
          TvExoNormalization.standard,
        );
        await player.open(
          const Media(
            'https://cdn/v.m4s',
            extras: {TvExoNormalization.loudnessKey: '-19.4'},
          ),
          play: false,
        );
        player.facts.setAudio({'mime': 'audio/mp4a-latm'});
        expect(row(), '标准 (-14 LUFS) · 调整 +5.4 dB');
        // 播放设置 on a phone: heard from the next open on.
        await GStorage.setting.put(
          SettingBoxKey.audioNormalization,
          TvExoNormalization.highDynamic,
        );
        expect(row(), '标准 (-14 LUFS) · 调整 +5.4 dB');
        // The TV's HUD sends a change at once.
        await player.applyNormalization();
        expect(row(), '高动态 (-24 LUFS) · 调整 -4.6 dB');
        await player.open(const Media('https://cdn/w.m4s'), play: false);
        expect(row(), '高动态 (-24 LUFS) · 本视频无响度数据，不调整');
        await player.dispose();
      });
    });

    group('fail closed', () {
      test('a bridge that can\'t make its player gives the failure screen, '
          'and Select tries ExoPlayer again', () async {
        var createOk = false;
        final calls = <String>[];
        _mockBridge((call) async {
          calls.add(call.method);
          if (call.method == 'create' && !createOk) {
            throw PlatformException(code: 'exo', message: 'no codec service');
          }
          return null;
        });
        final player = await TvExoPlayer.create(isLive: () => false);
        expect(player, isA<TvExoPlayer>());
        await player.open(const Media('https://cdn/v.m4s'), play: false);
        expect(player.failed.value, contains('ExoPlayer 启动失败'));
        expect(calls, isNot(contains('open')));
        expect(player.state.playing, isFalse);
        expect(player.state.buffering, isFalse);

        createOk = true;
        calls.clear();
        await player.play();
        expect(calls, containsAllInOrder(<String>['create', 'open']));
        expect(player.failed.value, isNull);
        await player.dispose();
      });

      test('dispose releases the bridge\'s player', () async {
        final calls = <String>[];
        _mockBridge((call) async {
          calls.add(call.method);
          return null;
        });
        final player = await TvExoPlayer.create(isLive: () => false);
        await player.dispose();
        expect(calls, ['create', 'dispose']);
      });

      test(
        'a player made over another leaves the new one\'s bridge alone',
        () async {
          final calls = <String>[];
          _mockBridge((call) async {
            calls.add(call.method);
            return null;
          });
          final old = await TvExoPlayer.create(isLive: () => false);
          final now = await TvExoPlayer.create(isLive: () => false);
          calls.clear();
          await old.dispose();
          expect(calls, isEmpty);
          await now.dispose();
          expect(calls, ['dispose']);
        },
      );
    });
  });

  group('关于 重启应用 tile (M25.3)', () {
    test(
      'lib/pages/about/view.dart places restartTile inside SliverList.list',
      () {
        final source = File('lib/pages/about/view.dart').readAsStringSync();
        final sliverListStart = source.indexOf('SliverList.list(');
        final sliverListClose = source.indexOf(
          '              ],\n            ),\n          ),\n        ],',
        );
        final restartTile = source.indexOf(
          'if (TvPlatform.isTv) TvAppExit.restartTile(context),',
        );
        expect(sliverListStart, greaterThan(-1));
        expect(sliverListClose, greaterThan(sliverListStart));
        expect(restartTile, greaterThan(sliverListStart));
        expect(restartTile, lessThan(sliverListClose));
      },
    );

    testWidgets(
      'CustomScrollView with SliverList.list renders TvAppExit.restartTile',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => CustomScrollView(
                  slivers: [
                    SliverList.list(
                      children: [TvAppExit.restartTile(context)],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(TvAppExit.restartTileKey), findsOneWidget);
        expect(find.text('重启应用'), findsOneWidget);
      },
    );
  });

  group('repo and license hygiene (M26.1)', () {
    test('Apache-2.0 text is bundled and registered for Media3 and OkHttp', () {
      final license = File('docs/licenses/apache-2.0.txt');
      expect(license.existsSync(), isTrue);
      final text = license.readAsStringSync();
      expect(text, contains('Apache License'));
      expect(text, contains('Version 2.0, January 2004'));

      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('    - docs/licenses/apache-2.0.txt'));

      final main = File('lib/main.dart').readAsStringSync();
      expect(
        main,
        contains(
          "final apache2 = await rootBundle.loadString('docs/licenses/apache-2.0.txt');",
        ),
      );
      expect(main, contains("['AndroidX Media3']"));
      expect(main, contains('Copyright The Android Open Source Project'));
      expect(main, contains("['OkHttp']"));
      expect(main, contains('Copyright Square, Inc.'));
    });

    test('release versionName omits the .lemontea suffix', () {
      expect(
        File('android/app/build.gradle.kts').readAsStringSync(),
        isNot(contains('versionNameSuffix = ".lemontea"')),
      );
      expect(
        File('lib/scripts/build.ps1').readAsStringSync(),
        isNot(contains('.lemontea')),
      );
    });
  });
}

/// The off-TV dialog hook never reads its context.
class _NoContext extends Fake implements BuildContext {}

/// Any player that isn't ExoPlayer, for the hook's null case.
class _NotExo extends Fake implements Player {}
