// ExoPlayer HUD entries (`M17.10`) and settings values that break playback
// (`M19.7`, including `M27.13`'s fresh `音质` query) (docs/tv/PLAN.md, M27.15).

import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/codec.dart';
import 'package:PiliPlus/models_new/live/live_room_play_info/format.dart'
    as live_format;
import 'package:PiliPlus/models_new/live/live_room_play_info/stream.dart'
    as live_stream;
import 'package:PiliPlus/models_new/live/live_room_play_info/url_info.dart';
import 'package:PiliPlus/models/video/play/url.dart' as play_url;
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_qualities.dart';
import 'package:PiliPlus/tv/tv_exo_touch.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

import 'tv_path_harness.dart';

import 'tv_hud_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpHudTestEnvironment();

  group('ExoPlayer entries (M17.10)', _exoTests);

  group('settings values that break playback (M19.7)', _m197Tests);
}

/// Upstream's bottom sheet as `HeaderMixin.showBottomSheet` opens it: a
/// route on `Get.key` that builds [builder].
TvExoSheet _touchSheet() => (builder) {
  Get.key.currentState!.push(
    PageRouteBuilder<void>(
      opaque: false,
      pageBuilder: (_, _, _) => Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(height: 600, child: StatefulBuilder(builder: builder)),
      ),
    ),
  );
  return null;
};

/// Whether a touch row's title [text] is greyed.
bool _touchGrey(WidgetTester tester, String text) {
  final Text t = tester.widget<Text>(find.text(text));
  final BuildContext context = tester.element(find.text(text));
  return t.style?.color == ColorScheme.of(context).outline;
}


void _exoTests() {
  testWidgets('mpv\'s entries hide on ExoPlayer, and 画面比例 offers only the '
      'fits a SurfaceView shows', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    scene.pl.isAnim = true;
    expect(hudIds(source, TvHudActionId.superResolution), isNotEmpty);
    expect(hudIds(source, TvHudActionId.playerVolume), isNotEmpty);
    expect(hudIds(source, TvHudActionId.audioNormalization), isEmpty);

    final TvExoPlayer exo = await hudExoOn(scene);
    expect(hudIds(source, TvHudActionId.superResolution), isEmpty);
    expect(hudIds(source, TvHudActionId.playerVolume), isEmpty);
    expect(hudIds(source, TvHudActionId.audioNormalization), isNotEmpty);

    // 裁剪 isn't shown on the video plane: it's drawn, and named, as 自动.
    scene.pl.videoFit.value = VideoFitType.cover;
    final TvHudAction fit = hudOne(source, TvHudActionId.videoFit);
    expect(fit.label, '画面: ${VideoFitType.contain.desc}');
    fit.onPressed();
    await tester.pumpAndSettle();
    for (final (int i, VideoFitType f) in TvExoView.supportedFits.indexed) {
      hudExpectOption(i, f.desc);
    }
    expect(hudOptionRow(TvExoView.supportedFits.length), findsNothing);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('画质 on ExoPlayer greys a quality with its reason and a detail '
      'line, says which codecs play, and Select on a greyed row only '
      'asks first', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    // A pick isn't saved as the default (that's upstream's, unchanged).
    scene.pl.tempPlayerConf = true;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);

    // The `画质` button shows only the selected quality name, with no decoded
    // `· <res/fps>` suffix even once a frame is out (2026-12-27).
    expect(hudOne(source, TvHudActionId.quality).label, '画质: 1080P60');
    exo.facts
      ..setVideo({'width': 1920, 'height': 1080, 'frameRate': 59.94})
      ..setFirstFrame(900);
    expect(hudOne(source, TvHudActionId.quality).label, '画质: 1080P60');
    exo.facts.setMeasuredFps(30);
    expect(hudOne(source, TvHudActionId.quality).label, '画质: 1080P60');

    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    expect(scene.header.calls, isEmpty, reason: 'not upstream\'s panel');
    expect(hudRowTexts(tester, 0), [
      '8K 超高清（解码器最高 4096×2304）',
      '7680×4320@60 · HEVC Main 10 6.1 · c2.mtk.hevc 最高 4096×2304',
    ]);
    expect(hudRowTexts(tester, 1), [
      '4K 超高清（仅 AVC）',
      '3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1',
    ]);
    expect(hudRowTexts(tester, 2), ['1080P 60帧']);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(2)), isTrue);

    // Select on the greyed 8K row asks before 仍要尝试, 取消 first.
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await hudPress(tester, dpadSelect);
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await hudPress(tester, dpadSelect);
    expect(hudOptionList, findsNothing);
    expect(scene.vdc.updatePlayerCount, 0);
    expect(TvExoPlayer.tryAnywayNext, isFalse);

    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    // 4K plays as AVC: Select picks it.
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadSelect);
    expect(hudOptionList, findsNothing);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super4K);
    expect(scene.vdc.updatePlayerCount, 1);
    // Two toasts, one after the other.
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await exo.dispose();
  });

  testWidgets('仍要尝试 puts the stream back and asks the player for one '
      'try past its decoder', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadSelect);
    await hudPress(tester, dpadDown);
    hudExpectOption(1, '仍要尝试一次');
    await hudPress(tester, dpadSelect);
    expect(hudOptionList, findsNothing);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super8k);
    expect(scene.vdc.currentDecodeFormats, VideoDecodeFormatType.HEVC);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(
      scene.vdc.data.dash!.video!.map((v) => v.id),
      contains(VideoQuality.super8k.code),
    );
    TvExoPlayer.tryAnywayNext = false;
    for (int i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 3));
    }

    // The try failed and 降低画质 went back to 1080P60. The stream is back
    // in the list, but its row stays greyed: Select asks again instead of
    // picking it and saving it as the default (M17.11 review).
    scene.vdc.currentVideoQa.value = VideoQuality.high108060;
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    expect(hudRowTexts(tester, 0).first, '8K 超高清（解码器最高 4096×2304）');
    await hudPress(tester, dpadUp);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await hudPress(tester, dpadSelect);
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    await hudPress(tester, dpadSelect);
    expect(hudOptionList, findsNothing);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.high108060);
    expect(TvExoPlayer.tryAnywayNext, isFalse);
    await exo.dispose();
  });

  testWidgets('仍要尝试 offers a quality\'s second codec when its first has '
      'no decoder (M19.16, lead 7)', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    final play_url.PlayUrlModel data = play_url.PlayUrlModel.fromJson({
      'quality': 80,
      'accept_quality': [120, 80],
      'support_formats': [
        for (final (q, d, c) in [
          (120, '4K 超高清', ['av01.0.13M.08', 'hev1.1.6.L156.90']),
          (80, '1080P 高清', ['avc1.640032']),
        ])
          {
            'quality': q,
            'format': 'q$q',
            'new_description': d,
            'display_desc': d,
            'codecs': c,
          },
      ],
      'dash': {
        'duration': 300,
        'video': [
          hudExoVideo(120, 'av01.0.13M.08', 3840, 2160),
          hudExoVideo(120, 'hev1.1.6.L156.90', 3840, 2160),
          hudExoVideo(80, 'avc1.640032', 1920, 1080),
        ],
        'audio': [
          {'id': 30280, 'codecs': 'mp4a.40.2'},
        ],
      },
    });
    TvExoQualities.apply(
      data,
      const [
        {
          'support': 'no',
          'reason': {'kind': 'noDecoder'},
        },
        {
          'support': 'no',
          'reason': {
            'kind': 'level',
            'decoder': 'c2.mtk.hevc.decoder',
            'level': 0x40000,
            'maxLevel': 0x10000,
            'tryable': true,
          },
        },
        {'support': 'yes', 'decoder': 'c2.mtk.avc.decoder'},
      ],
      const {1, 2, 3, 4},
    );
    scene.vdc
      ..data = data
      ..preferCodecs = const [
        VideoDecodeFormatType.AV1,
        VideoDecodeFormatType.HEVC,
        VideoDecodeFormatType.AVC,
      ]
      ..currentVideoQa.value = VideoQuality.high1080;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.quality).onPressed();
    await tester.pumpAndSettle();
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);
    await hudPress(tester, dpadSelect);
    // HEVC's level, not AV1's missing decoder, which no try would play.
    expect(find.text('仍要尝试？HEVC 5.2 超出解码器 5.1'), findsOneWidget);
    await hudPress(tester, dpadDown);
    await hudPress(tester, dpadSelect);
    expect(scene.vdc.currentDecodeFormats, VideoDecodeFormatType.HEVC);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    TvExoPlayer.tryAnywayNext = false;
    for (int i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 3));
    }
    await exo.dispose();
  });

  testWidgets('解码格式 before the first play link is in names no codec, and '
      'says the video is loading', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    // The play link's response is in, but upstream hasn't set `firstVideo`
    // yet (it waits for the quality list's lookups first).
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    final TvHudAction decode = hudOne(source, TvHudActionId.decodeFormat);
    expect(decode.label, '解码格式');
    decode.onPressed();
    await tester.pumpAndSettle();
    expect(hudOptionList, findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('解码格式 on ExoPlayer names the codec playing and greys one '
      'past its decoder with why', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    final play_url.PlayUrlModel data = hudExoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.super4K
      ..firstVideo = data.dash!.video!.firstWhere((v) => v.id == 120);
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    final TvHudAction decode = hudOne(source, TvHudActionId.decodeFormat);
    expect(decode.label, '解码格式: AVC');
    await hudPress(tester, dpadUp);
    decode.onPressed();
    await tester.pumpAndSettle();
    expect(hudRowTexts(tester, 0), [
      'HEVC Main 5.2',
      '3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1',
    ]);
    expect(hudRowTexts(tester, 1), [
      'AVC High 5.1',
      '3840×2160@60 · c2.mtk.avc',
    ]);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音质 on ExoPlayer says which track passes through and which is '
      'decoded and balanced', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentAudioQa = AudioQuality.k192;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    hudOne(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(hudRowTexts(tester, 0)[1], 'ec-3 · 直通电视音频输出，不解码，不做音量均衡');
    expect(hudRowTexts(tester, 1)[1], 'mp4a.40.2 · 电视解码，做音量均衡');
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音质 sorts the view and selects the track under the D-pad', (
    tester,
  ) async {
    final calls = hudMockExoBridge();
    final scene = ActionScene();
    scene.pl.tempPlayerConf = true;
    scene.vdc
      ..data = hudExoData()
      ..currentAudioQa = AudioQuality.k132;
    final tracks = scene.vdc.data.dash!.audio!
      ..clear()
      ..addAll([
        for (final (id, codecs) in [
          (30280, 'mp4a.40.2'),
          (30216, 'mp4a.40.5'),
          (30232, 'mp4a.40.29'),
          (31001, null),
          (30250, 'ec-3'),
          (30255, 'ec-3.1'),
          (31000, 'other'),
        ])
          play_url.AudioItem.fromJson({'id': id, 'codecs': codecs}),
      ]);
    final original = tracks.toList();
    final source = await scene.pump(tester);
    final exo = await hudExoOn(scene);
    hudOne(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(tracks, orderedEquals(original));
    expect(calls.singleWhere((c) => c.method == 'audioSupport').arguments, [
      'ec-3',
      'ec-3.1',
      'mp4a.40.2',
      'mp4a.40.29',
      'mp4a.40.5',
      'other',
    ]);
    expect(hudRowTexts(tester, 0).last, startsWith('ec-3 · 直通'));
    expect(hudRowTexts(tester, 1).last, startsWith('ec-3.1 · 直通'));
    expect(hudRowTexts(tester, 2).first, '192K');
    expect(hudRowTexts(tester, 3), ['132K', 'mp4a.40.29 · 电视解码，做音量均衡']);
    expect(hudRowTexts(tester, 4).first, '64K');
    expect(hudRowTexts(tester, 5), ['31001', '电视解码，做音量均衡']);
    expect(hudRowTexts(tester, 6).first, '31000');
    expect(hudFocusOn(TvPlayerHud.optionItemKey(3)), isTrue);
    await hudPress(tester, dpadDown);
    expect(hudFocusOn(TvPlayerHud.optionItemKey(4)), isTrue);
    expect(scene.vdc.currentAudioQa, AudioQuality.k132);
    await hudPress(tester, dpadSelect);
    expect(scene.vdc.currentAudioQa, AudioQuality.k64);
    expect(scene.pl.cacheAudioQa, AudioQuality.k64.code);
    expect(scene.vdc.updatePlayerCount, 1);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音质 on ExoPlayer asks audioSupport afresh on each open (R33c)', (
    tester,
  ) async {
    TvExoPlayer.clearAudioSupportForTesting();
    addTearDown(TvExoPlayer.clearAudioSupportForTesting);
    var eac3 = 'passthrough';
    var audioQueries = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(hudExoChannel, (call) async {
          if (call.method == 'audioSupport') {
            audioQueries++;
            return [
              for (final c in call.arguments as List)
                c.toString().startsWith('ec-3') ? eac3 : 'decode',
            ];
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(hudExoChannel, null),
    );
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentAudioQa = AudioQuality.k192;
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    hudOne(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(audioQueries, 1);
    expect(hudRowTexts(tester, 0)[1], 'ec-3 · 直通电视音频输出，不解码，不做音量均衡');
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();

    // Output switches from passthrough to decode mid-video.
    eac3 = 'decode';
    hudOne(source, TvHudActionId.audioQuality).onPressed();
    await tester.pumpAndSettle();
    expect(audioQueries, 2);
    expect(hudRowTexts(tester, 0)[1], 'ec-3 · 电视解码，做音量均衡');
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('音量均衡 in the HUD stores the choice and applies it at once; '
      'greyed on a passthrough track', (tester) async {
    final List<MethodCall> calls = hudMockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    await exo.open(
      const Media(
        'https://cdn/v.m4s',
        extras: {
          'lavfi-complex':
              '[aid1] loudnorm=I=-16:LRA=11:TP=-1.5:measured_I=-19.4:'
              'measured_LRA=5:measured_TP=-3:measured_thresh=-30:offset=0 [ao]',
        },
      ),
      play: false,
    );
    expect(hudOne(source, TvHudActionId.audioNormalization).label, '音量均衡: 关闭');
    calls.clear();
    hudOne(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(1, '标准 (-14 LUFS)');
    await tester.tap(hudOptionRow(1));
    await tester.pumpAndSettle();
    expect(
      GStorage.setting.get(SettingBoxKey.audioNormalization),
      TvExoNormalization.standard,
    );
    final MethodCall sent = calls.singleWhere(
      (c) => c.method == 'setNormalization',
    );
    expect((sent.arguments as Map)['mode'], 'loudness');
    expect((sent.arguments as Map)['gainDb'], closeTo(5.4, 1e-9));
    expect(calls.where((c) => c.method == 'open'), isEmpty);

    exo.facts.setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    final TvHudAction greyed = hudOne(source, TvHudActionId.audioNormalization);
    expect(greyed.dimmed, isTrue);
    expect(greyed.label, '音量均衡: 直通不调整');
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('播放信息 on ExoPlayer lists Media3\'s facts instead of '
      'upstream\'s mpv panel', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    exo.facts
      ..setVideo({
        'mime': 'video/hevc',
        'codecs': 'hvc1.2.4.L153.90',
        'decoder': 'c2.mtk.hevc.decoder',
        'width': 3840,
        'height': 2160,
        'frameRate': 59.94,
        'hdr': 'hdr10',
      })
      ..setDropped(3);
    hudOne(source, TvHudActionId.playerInfo).onPressed();
    await tester.pumpAndSettle();
    expect(scene.upstream.playerInfoCount, 0);
    expect(hudRowTexts(tester, 0), ['视频编码', 'HEVC Main 10 5.1']);
    expect(hudRowTexts(tester, 3), ['HDR', 'HDR10 (PQ)']);
    expect(hudRowTexts(tester, 4), ['视频解码', 'c2.mtk.hevc.decoder']);
    expect(hudRowTexts(tester, 5), ['丢帧', '3']);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('播放信息\'s 音量均衡 says when a video has no loudness data, on '
      'the TV and on a phone alike (M20.11)', (tester) async {
    hudMockExoBridge();
    await GStorage.setting.put(
      SettingBoxKey.audioNormalization,
      TvExoNormalization.standard,
    );
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);

    // The TV's row, one line and not cut off.
    Future<void> expectOnTv(String text) async {
      TvPlatform.setTvModeForTesting(true);
      hudOne(source, TvHudActionId.playerInfo).onPressed();
      await tester.pumpAndSettle();
      for (var i = 0; i < 8; i++) {
        await hudPress(tester, dpadDown);
      }
      await tester.pumpAndSettle();
      expect(hudRowTexts(tester, 8), ['音量均衡', text]);
      expect(
        tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines,
        isFalse,
      );
      Navigator.of(tester.element(hudOptionList)).pop();
      await tester.pumpAndSettle();
    }

    Future<void> expectOnPhone(String text) async {
      TvPlatform.setTvModeForTesting(false);
      expect(
        TvExoTouch.playerInfo(tester.element(find.byType(TvPlayerHud)), exo),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, '音量均衡'),
          matching: find.text(text),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
    }

    await exo.open(const Media('https://cdn/v.m4s'), play: false);
    const String none = '标准 (-14 LUFS) · 本视频无响度数据，不调整';
    await expectOnTv(none);
    await expectOnPhone(none);

    await exo.open(
      const Media(
        'https://cdn/w.m4s',
        extras: {TvExoNormalization.loudnessKey: '-19.4'},
      ),
      play: false,
    );
    exo.facts.setAudio({'mime': 'audio/mp4a-latm'});
    const String applied = '标准 (-14 LUFS) · 调整 +5.4 dB';
    await expectOnTv(applied);
    await expectOnPhone(applied);
    await exo.dispose();
  });

  // ---- Upstream's touch panels on a phone (M20.6) ----

  testWidgets('touch 选择画质 under ExoPlayer greys a quality with its reason, '
      'and a tap on it asks before 仍要尝试 over the sheet (M20.6)', (
    tester,
  ) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    scene.pl.tempPlayerConf = true;
    await scene.pump(tester);
    TvPlatform.setTvModeForTesting(false);
    final TvExoSheet sheet = _touchSheet();
    // On mpv, upstream's own sheet opens.
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isFalse);
    expect(TvExoTouch.decodeFormats(scene.vdc, sheet), isFalse);
    expect(find.text('选择画质'), findsNothing);
    // The fullscreen bar's 画质 stays upstream's popup on mpv (M20.8).
    expect(
      TvExoTouch.qualityButton(scene.vdc, VideoQuality.high108060),
      isNull,
    );

    final TvExoPlayer exo = await hudExoOn(scene);
    // Under ExoPlayer it's a button that opens this sheet (M20.8).
    expect(
      TvExoTouch.qualityButton(scene.vdc, VideoQuality.high108060),
      isA<Tooltip>().having((t) => t.message, 'message', '画质'),
    );
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    const String eightK = '8K 超高清（解码器最高 4096×2304）';
    expect(find.text('选择画质'), findsOneWidget);
    expect(_touchGrey(tester, eightK), isTrue);
    expect(
      find.text('7680×4320@60 · HEVC Main 10 6.1 · c2.mtk.hevc 最高 4096×2304'),
      findsOneWidget,
    );
    expect(_touchGrey(tester, '4K 超高清（仅 AVC）'), isFalse);
    expect(_touchGrey(tester, '1080P 高清'), isFalse);
    // The playing one has upstream's tick instead of its format.
    expect(find.byIcon(Icons.done), findsOneWidget);
    expect(find.text('q116'), findsNothing);
    expect(find.text('q80'), findsOneWidget);

    // A tap on the greyed row asks; 取消 leaves the sheet open.
    await tester.tap(find.text(eightK));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？解码器最高 4096×2304'), findsNothing);
    expect(find.text('选择画质'), findsOneWidget);
    expect(scene.vdc.updatePlayerCount, 0);
    // 仍要尝试一次 closes both and tries once.
    await tester.tap(find.text(eightK));
    await tester.pumpAndSettle();
    await tester.tap(find.text('仍要尝试一次'));
    await tester.pumpAndSettle();
    expect(find.text('选择画质'), findsNothing);
    expect(TvExoPlayer.tryAnywayNext, isTrue);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super8k);
    expect(scene.vdc.updatePlayerCount, 1);
    TvExoPlayer.tryAnywayNext = false;
    await tester.pump(const Duration(seconds: 3));

    // 4K plays as AVC: a tap picks it.
    scene.vdc.currentVideoQa.value = VideoQuality.high108060;
    expect(TvExoTouch.videoQa(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    expect(_touchGrey(tester, eightK), isTrue, reason: 'still greyed');
    await tester.tap(find.text('4K 超高清（仅 AVC）'));
    await tester.pumpAndSettle();
    expect(find.text('选择画质'), findsNothing);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.super4K);
    expect(scene.vdc.updatePlayerCount, 2);
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('touch 选择解码格式 under ExoPlayer greys a codec past its '
      'decoder with why, and the touch 播放信息 shows Media3\'s facts '
      '(M20.6)', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    final play_url.PlayUrlModel data = hudExoData();
    scene.vdc
      ..data = data
      ..currentVideoQa.value = VideoQuality.super4K
      ..firstVideo = data.dash!.video!.firstWhere(
        (v) => v.id == 120 && v.codecs!.startsWith('avc'),
      );
    await scene.pump(tester);
    TvPlatform.setTvModeForTesting(false);
    final TvExoSheet sheet = _touchSheet();
    final TvExoPlayer exo = await hudExoOn(scene);
    expect(TvExoTouch.decodeFormats(scene.vdc, sheet), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('选择解码格式'), findsOneWidget);
    expect(_touchGrey(tester, 'HEVC Main 5.2'), isTrue);
    expect(
      find.text('3840×2160@60 · HEVC Main 5.2 · c2.mtk.hevc 最高 5.1'),
      findsOneWidget,
    );
    expect(_touchGrey(tester, 'AVC High 5.1'), isFalse);
    expect(find.text('3840×2160@60 · c2.mtk.avc'), findsOneWidget);
    expect(find.byIcon(Icons.done), findsOneWidget);
    // The playing codec: nothing to do, the sheet stays.
    await tester.tap(find.text('AVC High 5.1'));
    await tester.pumpAndSettle();
    expect(find.text('选择解码格式'), findsOneWidget);
    await tester.tap(find.text('HEVC Main 5.2'));
    await tester.pumpAndSettle();
    expect(find.text('仍要尝试？HEVC 5.2 超出解码器 5.1'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('选择解码格式'))).pop();
    await tester.pumpAndSettle();
    expect(scene.vdc.updatePlayerCount, 0);

    // 播放信息: mpv's dialog stays upstream's.
    final BuildContext context = tester.element(find.byType(TvPlayerHud));
    expect(TvExoTouch.playerInfo(context, scene.pl.fakePlayer), isFalse);
    exo.facts
      ..setVideo({
        'mime': 'video/avc',
        'codecs': 'avc1.640033',
        'decoder': 'c2.mtk.avc.decoder',
        'width': 3840,
        'height': 2160,
      })
      ..setAudio({'mime': 'audio/eac3', 'codecs': 'ec-3'});
    // A phone in landscape (<phone>: 3200×1440 at 3.5).
    tester.view
      ..physicalSize = const Size(3200, 1440)
      ..devicePixelRatio = 3.5;
    await tester.pumpAndSettle();
    expect(
      TvExoTouch.playerInfo(tester.element(find.byType(TvPlayerHud)), exo),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('播放信息 · ExoPlayer'), findsOneWidget);
    expect(find.text('c2.mtk.avc.decoder'), findsOneWidget);
    expect(find.text('3840×2160'), findsOneWidget);
    expect(find.text('直通本机音频输出（不解码）'), findsOneWidget);
    // Rows past the dialog's height scroll into view, as in upstream's
    // (the <phone> check in landscape, M20.8).
    expect(find.text('服务器').hitTestable(), findsNothing);
    await tester.drag(find.text('视频编码'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('服务器').hitTestable(), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('播放信息 · ExoPlayer'), findsNothing);
    await exo.dispose();
  });

  testWidgets('Down on ExoPlayer\'s failure screen plays the next quality '
      'down once, without saving it', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high108060;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await hudExoOn(scene);
    await scene.pump(tester);
    // Not failed: Down shows the HUD, as before.
    await hudPress(tester, dpadDown);
    expect(scene.vdc.updatePlayerCount, 0);
    await hudPress(tester, dpadBack);

    exo.failed.value = '无法播放';
    // On the page, Down moves the focus, so it isn't offered (lead 6).
    scene.pl.isFullScreen.value = false;
    expect(TvExoView.lowerQuality?.call(), isNull);
    scene.pl.isFullScreen.value = true;
    await tester.pumpAndSettle();
    expect(TvExoView.lowerQuality?.call()?.label, '1080P 高清');
    await hudPress(tester, dpadDown);
    expect(scene.vdc.updatePlayerCount, 1);
    expect(scene.vdc.currentVideoQa.value, VideoQuality.high1080);
    expect(scene.pl.cacheVideoQa, VideoQuality.high108060.code);
    await tester.pump(const Duration(seconds: 3));
    exo.failed.value = null;
    await exo.dispose();
  });

  testWidgets('a fresh play link keeps the quality 降低画质 picked, and the '
      'saved one stays saved (M19.16, lead 4)', (tester) async {
    hudMockExoBridge();
    final ActionScene scene = ActionScene();
    scene.vdc
      ..data = hudExoData()
      ..currentVideoQa.value = VideoQuality.high1080;
    scene.pl.cacheVideoQa = VideoQuality.high108060.code;
    final TvExoPlayer exo = await hudExoOn(scene);
    await scene.pump(tester);
    await TvExoPlayer.hooks!.refetch()!();
    expect(scene.vdc.reloadCount, 1);
    expect(scene.vdc.reloadQa, VideoQuality.high1080.code);
    expect(scene.pl.cacheVideoQa, VideoQuality.high108060.code);
    await exo.dispose();
  });

  testWidgets('切换路线 on ExoPlayer leads with the codec, lists no FLV with '
      'HEVC (N2, M19.13), and heads each section readably', (
    tester,
  ) async {
    hudMockExoBridge();
    final ActionScene scene = hudLiveScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => true);
    scene.pl.exoPlayer = exo;
    hudOne(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    expect(hudRowTexts(tester, 0), ['FLV（http_stream · flv）']);
    expect(hudRowTexts(tester, 1), ['AVC · 原画 · cn-a.bilivideo.com']);
    expect(hudRowTexts(tester, 2), ['AVC · 原画 · cn-b.bilivideo.com']);
    expect(hudRowTexts(tester, 3), ['HLS fMP4（http_hls · fmp4）']);
    expect(hudRowTexts(tester, 4), ['AVC · 蓝光 · cn-d.bilivideo.com']);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
    await exo.dispose();
  });

  testWidgets('a section\'s heading scrolls into view with its first row', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene();
    // Many hosts in the first section, so the list scrolls.
    hudLiveOf(scene)
      ..streams = [
        live_stream.Stream(
          protocolName: 'http_stream',
          format: [
            live_format.Format(
              formatName: 'flv',
              codec: [
                CodecItem(
                  codecName: 'avc',
                  currentQn: LiveQuality.origin,
                  acceptQn: const [LiveQuality.origin],
                  baseUrl: '/live',
                  urlInfo: [
                    for (int i = 0; i < 12; i++)
                      UrlInfo(host: 'https://cn-$i.bilivideo.com', extra: ''),
                  ],
                ),
              ],
            ),
          ],
        ),
        ...hudLiveStreams().skip(1),
      ]
      ..streamIndex = 1
      ..codecIndex = 0
      ..liveUrlIndex = 0;
    final TvHudActionSource source = await scene.pump(tester);
    await hudPress(tester, dpadUp);
    hudOne(source, TvHudActionId.liveRoute).onPressed();
    await tester.pumpAndSettle();
    // Focus starts on the second section's route, with its heading.
    expect(hudFocusOn(TvPlayerHud.optionItemKey(14)), isTrue);
    expect(hudRowInView(tester, 13), isTrue);
    expect(hudRowInView(tester, 0), isFalse);
    for (int i = 0; i < 13; i++) {
      await hudPress(tester, dpadUp);
    }
    expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);
    expect(hudRowInView(tester, 0), isTrue);
    Navigator.of(tester.element(hudOptionList)).pop();
    await tester.pumpAndSettle();
  });
}


void _m197Tests() {
  testWidgets('N16: 自定义 in the HUD opens its text box after the list '
      'closes, with focus in it; refuses what can\'t play; focus comes back '
      'as after any HUD dialog', (tester) async {
    final List<MethodCall> calls = hudMockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);
    await exo.open(const Media('https://cdn/v.m4s'), play: false);

    // A plain pick, for where focus lands after a HUD dialog.
    hudOne(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    await tester.tap(hudOptionRow(0));
    await tester.pumpAndSettle();
    final FocusNode? afterDialog = FocusManager.instance.primaryFocus;
    expect(afterDialog, isNotNull);

    hudOne(source, TvHudActionId.audioNormalization).onPressed();
    await tester.pumpAndSettle();
    hudExpectOption(4, '自定义');
    await tester.tap(hudOptionRow(4));
    await tester.pumpAndSettle();
    expect(hudOptionRow(0), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    // The D-pad has to reach the text box: focus is in its dialog.
    expect(hudFocusInsideRouteOf('确定'), isTrue);

    await tester.enterText(find.byType(TextField), 'dynaudnorm=f=NaN');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('dynaudnorm 的「f=NaN」不是数字'), findsOneWidget);
    expect(GStorage.setting.get(SettingBoxKey.audioNormalization), '0');

    calls.clear();
    await tester.enterText(
      find.byType(TextField),
      'dynaudnorm=f=250:g=5:p=0.5',
    );
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(
      GStorage.setting.get(SettingBoxKey.audioNormalization),
      'dynaudnorm=f=250:g=5:p=0.5',
    );
    final MethodCall sent = calls.singleWhere(
      (c) => c.method == 'setNormalization',
    );
    expect(sent.arguments, <String, Object>{
      'mode': 'dynamic',
      'frameMs': 250,
      'window': 5,
      'targetRms': 0.0,
      'peak': 0.5,
      'maxGain': 10.0,
    });
    expect(FocusManager.instance.primaryFocus, same(afterDialog));
    await tester.pump(const Duration(seconds: 3));
    await exo.dispose();
  });

  testWidgets('N16: when 音量均衡 does nothing, the toast says why', (
    tester,
  ) async {
    hudMockExoBridge();
    await GStorage.setting.put(SettingBoxKey.audioNormalization, '0');
    addTearDown(
      () => GStorage.setting.put(SettingBoxKey.audioNormalization, '0'),
    );
    final ActionScene scene = ActionScene();
    final TvHudActionSource source = await scene.pump(tester);
    final TvExoPlayer exo = await hudExoOn(scene);

    Future<void> pick(int row) async {
      hudOne(source, TvHudActionId.audioNormalization).onPressed();
      await tester.pumpAndSettle();
      await tester.tap(hudOptionRow(row));
      await tester.pumpAndSettle();
    }

    // Measured, but below Bilibili's -28 LUFS: not "no data".
    await exo.open(
      const Media(
        'https://cdn/v.m4s',
        extras: {TvExoNormalization.loudnessKey: '-31.2'},
      ),
      play: false,
    );
    await pick(1);
    expect(
      find.text('音量均衡：标准 (-14 LUFS)（本视频响度低于 -28 LUFS，不调整）'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await exo.open(const Media('https://cdn/v.m4s'), play: false);
    await pick(2);
    expect(
      find.text('音量均衡：高动态 (-24 LUFS)（本视频无响度数据，不调整）'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // 动态压缩 needs no data.
    await pick(3);
    expect(find.text('音量均衡：动态压缩'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await exo.dispose();
  });
}

