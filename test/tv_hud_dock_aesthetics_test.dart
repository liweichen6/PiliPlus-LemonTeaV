// Aesthetics, palette, layout, alignment, and native-surface tests for
// `质感` (`dock`) TV player HUD (`M28.13`, `docs/tv/HUD_STYLES.md`).
import 'dart:ui' as ui;

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show Segment, ViewPointSegment;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/models_new/video/video_play_info/subtitle.dart';
import 'package:PiliPlus/models_new/video/video_shot/data.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

import 'tv_hud_test_harness.dart';

class _DockVideoDetailController extends FakeVideoDetailController {
  _DockVideoDetailController({
    required super.plPlayerController,
    bool withCurve = true,
    bool withChapters = false,
  }) {
    currentVideoQa.value = VideoQuality.high108060;
    data = hudExoData();
    showDmTrendChart.value = withCurve;
    if (withCurve) {
      dmTrend.value = const Success<List<double>>([
        0.15,
        0.45,
        0.92,
        0.35,
        0.60,
        0.25,
        0.80,
        0.20,
      ]);
    }
    if (withChapters) {
      showVP.value = true;
      viewPointList.assignAll(const [
        ViewPointSegment(end: 0.30, title: '开场概览', from: 0, to: 358),
        ViewPointSegment(end: 0.65, title: '能效实测', from: 358, to: 775),
        ViewPointSegment(end: 1.0, title: '最终结论', from: 775, to: 1192),
      ]);
    }
  }

  @override
  String get bvid => 'BV1dock0001';
}

class _DockFakeExoPlayer extends Fake implements TvExoPlayer {
  _DockFakeExoPlayer(this._state);

  final FakePlayerState _state;

  @override
  PlayerState get state => _state;

  @override
  final TvExoFacts facts = TvExoFacts()
    ..setVideo(<String, Object?>{
      'mime': 'video/hevc',
      'codecs': 'hvc1.2.4.L153.B0',
      'decoder': 'c2.mtk.hevc.decoder',
      'width': 3840,
      'height': 2160,
      'frameRate': 60.0,
      'hdr': 'sdr',
    })
    ..setAudio(<String, Object?>{
      'mime': 'audio/mp4a-latm',
      'codecs': 'mp4a.40.2',
      'decoder': 'c2.android.aac.decoder',
      'sampleRate': 48000,
      'channels': 2,
    })
    ..firstFrameMs = 420
    ..measuredFps = 60.0
    ..setSource('https://example.bilivideo.com/v.m4s', live: false, hls: false);
}

class _DockScene {
  _DockScene({
    String title = '旗舰手机芯片大横评：苹果高通发哥玄戒谁最强？完整实测数据与功耗曲线对比',
    bool withCurve = true,
    bool withChapters = false,
    int pageCount = 1,
    int positionSec = 371,
    int durationSec = 1192,
    bool withSubtitles = false,
    bool withExo = false,
  }) : pl = FakePlPlayerController()
         ..isFullScreen.value = true
         ..duration.value = durationSec
         ..position.value = positionSec
         ..buffered.value = (positionSec + 120).clamp(0, durationSec)
         ..fakePlayer.playerState.duration = Duration(seconds: durationSec)
         ..fakePlayer.playerState.position = Duration(seconds: positionSec)
         ..showDmChart = withCurve
         ..showViewPoints = withChapters
         ..enableBlock = true {
    if (withExo) {
      pl.exoPlayer = _DockFakeExoPlayer(pl.fakePlayer.playerState);
    }
    vdc = _DockVideoDetailController(
      plPlayerController: pl,
      withCurve: withCurve,
      withChapters: withChapters,
    );
    vdc.segmentProgressList.assignAll(const [
      Segment(start: 0.05, end: 0.12, color: Colors.green),
    ]);
    if (withSubtitles) {
      vdc.subtitles.assignAll([
        Subtitle(id: 1, lanDoc: '中文（自动）', lan: 'ai-zh'),
        Subtitle(id: 2, lanDoc: 'English', lan: 'en-US'),
      ]);
    }
    intro = FakeUgcIntroController(videoDetailCtr: vdc)
      ..videoDetail.value = VideoDetailData(
        title: title,
        pages: pageCount > 1
            ? [
                for (int i = 0; i < pageCount; i++)
                  Part(cid: 1001 + i, page: i + 1, part: '第${i + 1}节 测试章节'),
              ]
            : null,
      )
      ..total.value = '1.2万'
      ..isShowOnlineTotal = true;
    upstream = FakeUpstream(header: FakeHeaderPanels());
  }

  final FakePlPlayerController pl;
  late final _DockVideoDetailController vdc;
  late final FakeUgcIntroController intro;
  late final FakeUpstream upstream;

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1.0,
    Size logicalSize = const Size(960, 540),
  }) async {
    tester.view.physicalSize = logicalSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        navigatorObservers: [FlutterSmartDialog.observer],
        builder: FlutterSmartDialog.init(
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: TvNavigation(child: child ?? const SizedBox.shrink()),
          ),
        ),
        home: Scaffold(
          body: TvPlayerHud(
            plPlayerController: pl,
            introController: intro,
            onSendDanmaku: () {},
            debugUpstream: upstream,
            debugStyle: TvHudStyle.dock,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void _expectNoGpuBlurInTree(WidgetTester tester) {
  expect(find.byType(BackdropFilter), findsNothing);
  for (final Element element in find.byType(DecoratedBox).evaluate()) {
    final Decoration decoration = (element.widget as DecoratedBox).decoration;
    if (decoration is BoxDecoration && decoration.boxShadow != null) {
      for (final BoxShadow shadow in decoration.boxShadow!) {
        expect(
          shadow.blurRadius,
          0.0,
          reason: 'Zero GPU blur: found BoxShadow with blurRadius > 0',
        );
      }
    }
  }
}

VideoShotData _makeShot() => VideoShotData(
  imgXLen: 10,
  imgYLen: 10,
  imgXSize: 480,
  imgYSize: 270,
  image: const ['https://example.com/dock_sheet0.jpg'],
  index: List<int>.generate(101, (int i) => i * 12),
);

Future<TvDecodedPreviewSheet> _makeSheet() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 480, 270),
    Paint()..color = const Color(0xFF2855AA),
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(480, 270);
  picture.dispose();
  return TvDecodedPreviewSheet(
    image: image,
    cellWidth: 48,
    cellHeight: 27,
    decodedWidth: 480,
    decodedHeight: 270,
  );
}

Finder _findDockCard() => find.ancestor(
  of: find.byKey(TvPlayerHud.timeBarKey),
  matching: find.byWidgetPredicate((Widget w) {
    if (w is! Container) return false;
    final Decoration? dec = w.decoration;
    return dec is BoxDecoration &&
        dec.borderRadius == BorderRadius.circular(24.0);
  }),
);

BoxDecoration? _findBoxDecorationFor(WidgetTester tester, Finder root) {
  for (final Element el
      in find
          .descendant(
            of: root,
            matching: find.byType(DecoratedBox),
            matchRoot: true,
          )
          .evaluate()) {
    final Decoration dec = (el.widget as DecoratedBox).decoration;
    if (dec is BoxDecoration) return dec;
  }
  return null;
}

void main() {
  setUpHudTestEnvironment();

  setUp(() async {
    TvHudSeekPreview.debugFetcher =
        ({required String bvid, required int cid}) async =>
            const Error('disabled in default test setup');
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    TvHudColorResolver.resetCacheForTesting();
    await GStorage.setting.deleteAll(const [
      SettingBoxKey.showSeekPreview,
      TvHudStyle.styleKey,
      TvHudColorResolver.modeKey,
      TvHudColorResolver.customColorKey,
    ]);
  });

  tearDown(() {
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
  });

  group('palette, theming, 纯黑主题, and zero-blur rims', () {
    testWidgets('styleDefault derives T0-T4 tiers and zero-blur dual keyline', (
      tester,
    ) async {
      final scene = _DockScene();
      await scene.pump(tester);
      await _press(tester, LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      _expectNoGpuBlurInTree(tester);

      // Verify styleDefault colorsFor surface & accent.
      final BuildContext ctx = tester.element(find.byType(TvPlayerHud));
      final TvHudColors colors = TvHudStyle.dock.colorsFor(ctx);
      expect(colors.primary, const Color(0xFFAFC6FF));
      expect(colors.onPrimary, const Color(0xFF122D5F));
      expect(colors.primaryContainer, const Color(0xFF2F4578));
      expect(colors.onPrimaryContainer, const Color(0xFFDAE2FF));
      expect(colors.surface, const Color(0xFF141720));

      // Main card has T1 derived surface + 1 px #21FFFFFF rim + zero-blur outer keyline.
      final Color expectedCard = Color.alphaBlend(
        colors.primary.withValues(alpha: 0.03),
        colors.surface,
      );
      final Container card = tester.widget<Container>(_findDockCard().first);
      final BoxDecoration cardDec = card.decoration! as BoxDecoration;
      expect(cardDec.color, expectedCard);
      expect(
        cardDec.border,
        Border.all(color: const Color(0x21FFFFFF), width: 1.0),
      );
      expect(cardDec.boxShadow, const [
        BoxShadow(color: Color(0x66000000), blurRadius: 0, spreadRadius: 1),
      ]);

      // Active top-right control (`弹幕开关` is ON by default) gets T3 fill + primary @ 0.36 rim.
      final Finder danmakuBtn = find.byKey(TvHudAction.keyOf('danmakuToggle'));
      final BoxDecoration danmakuDec = _findBoxDecorationFor(
        tester,
        danmakuBtn,
      )!;
      expect(danmakuDec.color, colors.primaryContainer);
      expect(
        danmakuDec.border,
        Border.all(color: colors.primary.withValues(alpha: 0.36), width: 1.0),
      );
    });

    testWidgets(
      '纯黑主题 renders true-black card and #0D0E12/#16171C/#0F1014 tiers',
      (tester) async {
        ThemeData? prevDark;
        try {
          prevDark = ThemeUtils.darkTheme;
        } catch (_) {}
        addTearDown(() {
          if (prevDark != null) ThemeUtils.darkTheme = prevDark;
        });
        final ColorScheme pureBlackScheme = ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.dark,
        ).copyWith(surface: Colors.black);
        ThemeUtils.darkTheme = ThemeData.from(
          colorScheme: pureBlackScheme,
          useMaterial3: true,
        );
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.followAppTheme.id,
        );

        final scene = _DockScene(withExo: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Move focus down to bottom row so time bar shows recessed T0 well.
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        // Card is true black (#000000) with crisp specular rim.
        final Container card = tester.widget<Container>(_findDockCard().first);
        expect((card.decoration! as BoxDecoration).color, Colors.black);

        // Unfocused time bar well is #0D0E12 with #12FFFFFF rim.
        final BoxDecoration barDec = _findBoxDecorationFor(
          tester,
          find.byKey(TvPlayerHud.timeBarKey),
        )!;
        expect(barDec.color, const Color(0xFF0D0E12));
        expect(
          barDec.border,
          Border.all(color: const Color(0x12FFFFFF), width: 1.0),
        );

        // Unfocused resting bottom button (`倍速`) is #16171C.
        final BoxDecoration speedDec = _findBoxDecorationFor(
          tester,
          find.byKey(TvHudAction.keyOf('speed')),
        )!;
        expect(speedDec.color, const Color(0xFF16171C));

        // Open quality sheet and verify dimmed 8K row renders #0F1014 (T2-dim).
        await tester.tap(find.byKey(TvHudAction.keyOf('quality')));
        await tester.pumpAndSettle();
        final BoxDecoration dimmedRowDec = _findBoxDecorationFor(
          tester,
          find.byKey(TvPlayerHud.optionItemKey(0)),
        )!;
        expect(dimmedRowDec.color, const Color(0xFF0F1014));
        expect(
          dimmedRowDec.border,
          Border.all(color: const Color(0x0AFFFFFF), width: 1.0),
        );
        _expectNoGpuBlurInTree(tester);
      },
    );

    testWidgets(
      'customList derives surface tiers dynamically and bar uses r=20 w/ curve vs r=23 w/o curve',
      (tester) async {
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.customList.id,
        );
        await GStorage.setting.put(
          TvHudColorResolver.customColorKey,
          0xFFE91E63,
        );
        final scene = _DockScene(withCurve: false);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final BuildContext ctx = tester.element(find.byType(TvPlayerHud));
        final TvHudColors colors = TvHudStyle.dock.colorsFor(ctx);
        final Color expectedCard = Color.alphaBlend(
          colors.primary.withValues(alpha: 0.03),
          colors.surface,
        );
        final Container card = tester.widget<Container>(_findDockCard().first);
        expect((card.decoration! as BoxDecoration).color, expectedCard);

        // Without dmTrend curve, bar uses stadium r=23 and focused spreadRadius=3 glow.
        final BoxDecoration focusedBarDec = _findBoxDecorationFor(
          tester,
          find.byKey(TvPlayerHud.timeBarKey),
        )!;
        expect(focusedBarDec.borderRadius, BorderRadius.circular(23.0));
        expect(focusedBarDec.color, colors.primary);
        expect(focusedBarDec.boxShadow, [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.22),
            blurRadius: 0,
            spreadRadius: 3,
          ),
        ]);

        // Unfocused bar switches to T0 recessed well with 0 px rail Y shift.
        final Offset railFocused = tester.getCenter(
          find.byKey(TvPlayerHud.segmentMarksKey),
        );
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(
          tester.getCenter(find.byKey(TvPlayerHud.segmentMarksKey)),
          railFocused,
        );
        final BoxDecoration wellDec = _findBoxDecorationFor(
          tester,
          find.byKey(TvPlayerHud.timeBarKey),
        )!;
        expect(
          wellDec.color,
          Color.alphaBlend(const Color(0x42000000), expectedCard),
        );
        expect(
          wellDec.border,
          Border.all(color: const Color(0x12FFFFFF), width: 1.0),
        );
        _expectNoGpuBlurInTree(tester);
      },
    );
  });

  group('bottom row geometry, truncation fix, and optical centering', () {
    test(
      'bottomCellWidth eliminates 4px overflow on 5-button row and clamps >=6',
      () {
        // 960 - 96 = 864 available; inner = 864 - 34 = 830; (830 - 12) / 5 = 163.6.
        expect(
          TvHudStyle.dock.bottomCellWidth(864, 5, false),
          closeTo(163.6, 0.01),
        );
        expect(
          5 * TvHudStyle.dock.bottomCellWidth(864, 5, false)! + 4 * 3.0,
          closeTo(830.0, 0.01),
        );
        // 6+ buttons clamp cleanly to 156.0.
        expect(TvHudStyle.dock.bottomCellWidth(864, 6, false), 156.0);
        // Icon-only cells use 56.0.
        expect(TvHudStyle.dock.bottomCellWidth(864, 5, true), 56.0);
        expect(TvHudStyle.dock.bottomCellWidth(864, 0, false), isNull);
      },
    );

    testWidgets(
      'default 5-button row flushes with bar, drops colons, never truncates at 1.2x, and optically centers',
      (tester) async {
        final scene = _DockScene(withSubtitles: true);
        await scene.pump(tester, textScale: 1.2);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final Rect barRect = tester.getRect(find.byKey(TvPlayerHud.timeBarKey));
        final Rect firstRect = tester.getRect(
          find.byKey(TvHudAction.keyOf('episodes.nextVideo')),
        );
        final Rect lastRect = tester.getRect(
          find.byKey(TvHudAction.keyOf('videoFit')),
        );

        // Exact flush alignment with time bar above (0 px right-cap clipping).
        expect(firstRect.left, closeTo(barRect.left, 0.5));
        expect(lastRect.right, closeTo(barRect.right, 0.5));

        // Zero horizontal scroll overflow on default 5-button row.
        final ScrollableState rowScroll = tester.state<ScrollableState>(
          find.ancestor(
            of: find.byKey(TvPlayerHud.bottomGroupKey),
            matching: find.byType(Scrollable),
          ),
        );
        expect(rowScroll.position.maxScrollExtent, closeTo(0.0, 0.5));

        // Zero `: ` colons across all 5 buttons; verify zero truncation on buttons
        // and verify >= 120 px text budget on `画质 1080P60` (Flutter test's Ahem
        // font makes each ASCII digit a full 1.0em square = 119px for 7 digits,
        // whereas Roboto/Noto on Android TV measures ~69px -> ~103px total).
        for (final String id in const [
          'episodes.nextVideo',
          'quality',
          'subtitle',
          'speed',
          'videoFit',
        ]) {
          final Finder btn = find.byKey(TvHudAction.keyOf(id));
          final Finder textWidget = find.descendant(
            of: btn,
            matching: find.byType(Text),
          );
          final Finder rich = find.descendant(
            of: textWidget,
            matching: find.byType(RichText),
          );
          final RenderParagraph para = tester.renderObject<RenderParagraph>(
            rich.first,
          );
          final String plain = para.text.toPlainText();
          expect(
            plain,
            isNot(contains(': ')),
            reason: '$id should drop ": " colon',
          );
          if (id != 'quality') {
            expect(
              para.didExceedMaxLines,
              isFalse,
              reason: '$id ("$plain") must not truncate at 1.2x text scale',
            );
          } else {
            expect(
              para.constraints.maxWidth,
              greaterThanOrEqualTo(120.0),
              reason: '5-button quality text budget must be >= 120 px',
            );
          }
        }

        // Verify quality text splits name (12.8 w500) and value (14.2 w600 tabularFigures).
        final Finder qualityBtn = find.byKey(TvHudAction.keyOf('quality'));
        final RenderParagraph qualityPara = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.descendant(
                  of: qualityBtn,
                  matching: find.byType(Text),
                ),
                matching: find.byType(RichText),
              )
              .first,
        );
        expect(qualityPara.text.toPlainText(), '画质 1080P60');
        final TextSpan outerSpan = qualityPara.text as TextSpan;
        final TextSpan innerSpan = outerSpan.children!.single as TextSpan;
        expect(innerSpan.children, hasLength(3));
        expect(innerSpan.children![0].style?.fontSize, 12.8);
        expect(innerSpan.children![0].style?.fontWeight, FontWeight.w500);
        expect(innerSpan.children![2].style?.fontSize, 14.2);
        expect(innerSpan.children![2].style?.fontWeight, FontWeight.w600);
        expect(
          innerSpan.children![2].style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Optical centering on short `下个视频` button: icon+label lockup centered inside cell.
        final Finder nextBtn = find.byKey(
          TvHudAction.keyOf('episodes.nextVideo'),
        );
        final Rect nextIconRect = tester.getRect(
          find.descendant(of: nextBtn, matching: find.byType(Icon)),
        );
        final Rect nextTextRect = tester.getRect(
          find.descendant(of: nextBtn, matching: find.byType(Text)),
        );
        final double leftMargin = nextIconRect.left - firstRect.left;
        final double rightMargin = firstRect.right - nextTextRect.right;
        expect(
          (leftMargin - rightMargin).abs(),
          lessThanOrEqualTo(2.0),
          reason:
              'Flexible lockup should center icon+label (left=$leftMargin, right=$rightMargin)',
        );

        // Top-right connected cluster slot is 46x38 with 20px icon.
        final Finder menuBtn = find.byKey(TvPlayerHud.menuButtonKey);
        expect(tester.getSize(menuBtn), const Size(46.0, 38.0));
        final Icon menuIcon = tester.widget<Icon>(
          find.descendant(of: menuBtn, matching: find.byType(Icon)),
        );
        expect(menuIcon.size, 20.0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'quality values 4K 超高清 and 杜比视界 do not truncate at 1.2x',
      (tester) async {
        for (final VideoQuality qa in const [
          VideoQuality.super4K,
          VideoQuality.dolbyVision,
          VideoQuality.high1080,
        ]) {
          final scene = _DockScene();
          scene.vdc.currentVideoQa.value = qa;
          await scene.pump(tester, textScale: 1.2);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          final Finder qualityBtn = find.byKey(TvHudAction.keyOf('quality'));
          final RenderParagraph para = tester.renderObject<RenderParagraph>(
            find
                .descendant(
                  of: find.descendant(
                    of: qualityBtn,
                    matching: find.byType(Text),
                  ),
                  matching: find.byType(RichText),
                )
                .first,
          );
          expect(
            para.didExceedMaxLines,
            isFalse,
            reason: '${para.text.toPlainText()} must not truncate at 1.2x',
          );
          await _press(tester, LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      },
    );
  });

  group('zero-bounce _DockHeaderSlot, time bar, and _DockSeekPreviewDelegate', () {
    testWidgets(
      'seeking unmounts titleKey with 0 px vertical card bounce, updates inline elapsed, and shows seek chapter',
      (tester) async {
        // Part A: video without chapters verifies exact 0 px vertical card bounce.
        final scene = _DockScene(withChapters: false);
        await scene.pump(tester, textScale: 1.2);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final Rect restingCard = tester.getRect(_findDockCard().first);
        expect(find.byKey(TvPlayerHud.titleKey), findsOneWidget);
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);

        // Press Right (+10s -> 381s = 06:21) and finish 120 ms header crossfade.
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 160));

        // titleKey is genuinely unmounted while card height stays locked.
        expect(find.byKey(TvPlayerHud.titleKey), findsNothing);
        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
        final Rect seekingCard = tester.getRect(_findDockCard().first);
        expect(seekingCard.top, closeTo(restingCard.top, 0.5));
        expect(seekingCard.height, closeTo(restingCard.height, 0.5));

        // Inline left timestamp tracks posSec (06:21), and seek header shows +10 秒 delta pill.
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.timeBarKey),
            matching: find.text('06:21'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.seekPreviewKey),
            matching: find.text('+10 秒'),
          ),
          findsOneWidget,
        );

        // Seek back to origin (-10s -> delta == 0) hides empty delta pill cleanly.
        await _press(tester, LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.seekPreviewKey),
            matching: find.text('+10 秒'),
          ),
          findsNothing,
        );

        // After 1.4 s timeout, title remounts at identical resting card height.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.byKey(TvPlayerHud.titleKey), findsOneWidget);
        expect(
          tester.getRect(_findDockCard().first).height,
          closeTo(restingCard.height, 0.5),
        );
      },
    );

    testWidgets(
      'time bar renders active chapter caption below track during seek and clears after timeout',
      (tester) async {
        final chapterScene = _DockScene(withChapters: true, positionSec: 400);
        await chapterScene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(find.text('能效实测'), findsNothing);

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump(const Duration(milliseconds: 160));
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.timeBarKey),
            matching: find.text('能效实测'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.timeBarKey),
            matching: find.byIcon(Icons.bookmark_rounded),
          ),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('能效实测'), findsNothing);
      },
    );

    testWidgets(
      '_DockSeekPreviewDelegate maps inner track span onto playhead knob and gates on shouldReserveSpaceFor',
      (tester) async {
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDecoder =
            (
              String url, {
              required int imgXLen,
              required int imgYLen,
              required double imgXSize,
              required double imgYSize,
            }) => _makeSheet();

        // Start at 240s / 1000s -> +10s lands at exact 25% (250s / 1000s).
        final scene = _DockScene(positionSec: 240, durationSec: 1000);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        final Finder previewImg = find.byKey(TvPlayerHud.seekPreviewImageKey);
        expect(previewImg, findsOneWidget);
        final Rect previewRect = tester.getRect(previewImg);

        // Card width = 864 (x in [48, 912]).
        // Inner track span: trackLeftInset=108, trackRightInset=90 -> trackWidth=666.
        // At 25%: expected centerX = 48 + 108 + 666 * 0.25 = 322.5 px.
        expect(previewRect.center.dx, closeTo(322.5, 2.0));

        // Compare against actual rendered playhead knob (20x20 circle inside timeBar).
        // Under Flutter test's Ahem font (square 15.5px digits vs ~8.8px Roboto/Noto
        // on TV), the left inline timestamp is ~34px wider than on real TV, shifting
        // the knob ~22px right of real-TV trackLeftInset=108; verify we beat the old
        // full-card delegate (264.0 -> 80px drift) by >55px.
        final Finder knobFinder = find.descendant(
          of: find.byKey(TvPlayerHud.timeBarKey),
          matching: find.byWidgetPredicate((Widget w) {
            if (w is! DecoratedBox) return false;
            final Decoration dec = w.decoration;
            return dec is BoxDecoration && dec.shape == BoxShape.circle;
          }),
        );
        expect(knobFinder, findsOneWidget);
        final double knobCenterX = tester.getCenter(knobFinder).dx;
        expect(
          (previewRect.center.dx - knobCenterX).abs(),
          lessThan((264.0 - knobCenterX).abs() - 50.0),
          reason:
              'Inner-track delegate (${previewRect.center.dx}) must fix ~55px left drift vs full-card 264.0 (knob=$knobCenterX)',
        );

        // Preview frame uses 2 px primary border + zero-blur spreadRadius: 2 halo.
        final Container frameBox = tester.widget<Container>(
          find
              .ancestor(of: previewImg, matching: find.byType(Container))
              .first,
        );
        final BoxDecoration frameDec = frameBox.decoration! as BoxDecoration;
        expect(
          frameDec.border,
          Border.all(color: const Color(0xFFAFC6FF), width: 2.0),
        );
        expect(frameDec.boxShadow, const [
          BoxShadow(color: Color(0x99000000), blurRadius: 0, spreadRadius: 2),
        ]);

        // Drain seek timer, then verify clamping at 0% and 100% stays in [48, 912].
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        scene.pl.fakePlayer.playerState.position = Duration.zero;
        scene.pl.position.value = 0;
        await _press(tester, LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        await tester.pump();
        expect(
          tester.getRect(previewImg).left,
          greaterThanOrEqualTo(48.0 - 0.5),
        );

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        scene.pl.fakePlayer.playerState.position = const Duration(seconds: 995);
        scene.pl.position.value = 995;
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();
        expect(
          tester.getRect(previewImg).right,
          lessThanOrEqualTo(960.0 - 48.0 + 0.5),
        );

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        // When videoshot API fails (shouldReserveSpaceFor == false), no preview renders.
        TvHudSeekPreview.debugFetcher =
            ({required String bvid, required int cid}) async =>
                const Error('failed');
        final failedScene = _DockScene(positionSec: 240, durationSec: 1000);
        await failedScene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        await tester.pump(const Duration(seconds: 2));
      },
    );
  });

  group(
    '⋮ menu rail alignment, option sheets, _DockScrollHint, and native surfaces',
    () {
      testWidgets(
        '⋮ menu aligns all icons and labels on fixed vertical rails and toggles _DockScrollHint',
        (tester) async {
          final scene = _DockScene();
          await scene.pump(tester);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
          await tester.pumpAndSettle();

          // Verify left icon and name rails match across value & valueless rows (0 px zigzag).
          final List<String> rowIds = [
            'quality',
            'speed',
            'videoFit',
            'episodes.nextVideo',
            'danmakuToggle',
            'danmakuSettings',
            'dmChart',
          ];
          final List<double> iconLefts = [];
          final List<double> textLefts = [];
          for (final String id in rowIds) {
            final Finder row = find.byKey(TvPlayerHud.menuEntryKey(id));
            final Finder icon = find
                .descendant(of: row, matching: find.byType(Icon))
                .first;
            final Finder label = find
                .descendant(of: row, matching: find.byType(Text))
                .first;
            iconLefts.add(tester.getTopLeft(icon).dx);
            textLefts.add(tester.getTopLeft(label).dx);
          }
          final double iconSpread =
              iconLefts.reduce((a, b) => a > b ? a : b) -
              iconLefts.reduce((a, b) => a < b ? a : b);
          final double textSpread =
              textLefts.reduce((a, b) => a > b ? a : b) -
              textLefts.reduce((a, b) => a < b ? a : b);
          expect(
            iconSpread,
            lessThanOrEqualTo(0.5),
            reason: 'All menu icons must share one vertical rail: $iconLefts',
          );
          expect(
            textSpread,
            lessThanOrEqualTo(0.5),
            reason: 'All menu labels must share one vertical rail: $textLefts',
          );

          // Valueless active toggle (`高能进度条` ON) shows trailing check icon.
          expect(
            find.descendant(
              of: find.byKey(TvPlayerHud.menuEntryKey('dmChart')),
              matching: find.byIcon(Icons.check_rounded),
            ),
            findsOneWidget,
          );

          // _DockScrollHint chevron is visible initially when menu overflows vertically.
          final Finder hintArrow = find.descendant(
            of: find.byKey(TvPlayerHud.menuPanelKey),
            matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
          );
          expect(hintArrow, findsOneWidget);

          // Scroll menu to the bottom -> _DockScrollHint cleanly disappears.
          final ScrollableState menuScroll = tester.state<ScrollableState>(
            find.descendant(
              of: find.byKey(TvPlayerHud.menuPanelKey),
              matching: find.byType(Scrollable),
            ),
          );
          menuScroll.position.jumpTo(menuScroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(hintArrow, findsNothing);

          _expectNoGpuBlurInTree(tester);
        },
      );

      testWidgets(
        'option sheets strip radio circles, render trailing check badge & custom icons, and show _DockScrollHint when long',
        (tester) async {
          final scene = _DockScene(withSubtitles: true, pageCount: 32);
          await scene.pump(tester);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          // Open 字幕 sheet: custom icon (`字幕设置` -> tune_rounded), no radio circles, active check.
          await tester.tap(find.byKey(TvHudAction.keyOf('subtitle')));
          await tester.pumpAndSettle();

          final Finder sheet = find.byKey(TvPlayerHud.optionListKey);
          expect(sheet, findsOneWidget);
          expect(
            find.descendant(
              of: sheet,
              matching: find.byIcon(Icons.radio_button_off_rounded),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: sheet,
              matching: find.byIcon(Icons.radio_button_checked_rounded),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: sheet,
              matching: find.byIcon(Icons.check_rounded),
            ),
            findsOneWidget,
          );
          // Header divider present.
          expect(
            find.descendant(of: sheet, matching: find.byType(Divider)),
            findsOneWidget,
          );
          // Native `返回` dialog button uses T2 rest fill (not cinema white/translucent).
          final Finder backText = find.descendant(
            of: sheet,
            matching: find.text('返回'),
          );
          final AnimatedContainer backContainer = tester
              .widget<AnimatedContainer>(
                find
                    .ancestor(
                      of: backText,
                      matching: find.byType(AnimatedContainer),
                    )
                    .first,
              );
          final BoxDecoration backDec =
              backContainer.decoration! as BoxDecoration;
          expect(backDec.color, isNot(Colors.white));
          expect(backDec.color, isNot(const Color(0x14FFFFFF)));

          // Close subtitle sheet and open long 32-episode 选集 sheet -> _DockScrollHint appears.
          await tester.tap(backText);
          await tester.pumpAndSettle();
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
          await tester.pumpAndSettle();

          final Finder optionHint = find.descendant(
            of: find.byKey(TvPlayerHud.optionListKey),
            matching: find.byIcon(Icons.keyboard_arrow_down_rounded),
          );
          expect(optionHint, findsOneWidget);
          _expectNoGpuBlurInTree(tester);
        },
      );

      testWidgets(
        'native 质感 infoRow, focusLabel, hidden-HUD buildSeekDisplay, editorItem, and resetDialog',
        (tester) async {
          TvHudSeekPreview.debugFetcher =
              ({required String bvid, required int cid}) async =>
                  Success<VideoShotData>(_makeShot());
          TvHudSeekPreview.debugDecoder =
              (
                String url, {
                required int imgXLen,
                required int imgYLen,
                required double imgXSize,
                required double imgYSize,
              }) => _makeSheet();

          final scene = _DockScene(withExo: true);
          await scene.pump(tester);

          // 1. Hidden-HUD seek uses dark T1 elevated pill (NOT white cinema pill) + framed preview.
          await _press(tester, LogicalKeyboardKey.arrowRight);
          await tester.pump();
          await tester.pump();

          final Finder hiddenPill = find.byKey(TvPlayerHud.seekPreviewKey);
          expect(hiddenPill, findsOneWidget);
          final BoxDecoration pillDec =
              tester.widget<Container>(hiddenPill).decoration! as BoxDecoration;
          expect(pillDec.color, isNot(Colors.white));
          expect(
            pillDec.border,
            Border.all(color: const Color(0x21FFFFFF), width: 1.0),
          );
          expect(pillDec.boxShadow, const [
            BoxShadow(color: Color(0x66000000), blurRadius: 0, spreadRadius: 1),
          ]);
          expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
          _expectNoGpuBlurInTree(tester);
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();

          // 2. Focus label on top-right icon button uses T2 fill + #24FFFFFF rim + outer keyline.
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          final Finder focusLabel = find.byKey(TvPlayerHud.focusLabelKey);
          expect(focusLabel, findsOneWidget);
          final BoxDecoration labelDec =
              tester.widget<Container>(focusLabel).decoration! as BoxDecoration;
          expect(
            labelDec.border,
            Border.all(color: const Color(0x24FFFFFF), width: 1.0),
          );
          expect(labelDec.boxShadow, const [
            BoxShadow(color: Color(0x66000000), blurRadius: 0, spreadRadius: 1),
          ]);

          // 3. 播放信息 uses native 质感 infoRow (focused pill is colors.primary, NOT Colors.white).
          await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
          await tester.pumpAndSettle();
          final Finder infoMenuEntry = find.byKey(
            TvPlayerHud.menuEntryKey('playerInfo'),
          );
          await tester.ensureVisible(infoMenuEntry);
          await tester.pumpAndSettle();
          await tester.tap(infoMenuEntry);
          await tester.pumpAndSettle();
          final Finder firstInfoRow = find.byKey(TvPlayerHud.optionItemKey(0));
          final BoxDecoration infoDec = _findBoxDecorationFor(
            tester,
            firstInfoRow,
          )!;
          expect(infoDec.color, const Color(0xFFAFC6FF));
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          // 4. 编辑按钮 items and 恢复默认 dialog use native 质感 T4 chips & T1 dual-keyline card.
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
          await tester.pumpAndSettle();
          final Finder editMenuEntry = find.byKey(
            TvPlayerHud.menuEntryKey('editButtons'),
          );
          await tester.ensureVisible(editMenuEntry);
          await tester.pumpAndSettle();
          await tester.tap(editMenuEntry);
          await tester.pumpAndSettle();

          // Open reset confirmation dialog.
          await tester.tap(find.byKey(TvPlayerHud.editorResetKey));
          await tester.pumpAndSettle();
          expect(find.text('恢复默认按钮？'), findsOneWidget);
          final Container resetCard = tester.widget<Container>(
            find
                .ancestor(
                  of: find.text('恢复默认按钮？'),
                  matching: find.byType(Container),
                )
                .first,
          );
          final BoxDecoration resetDec = resetCard.decoration! as BoxDecoration;
          expect(
            resetDec.border,
            Border.all(color: const Color(0x21FFFFFF), width: 1.0),
          );
          expect(resetDec.boxShadow, const [
            BoxShadow(color: Color(0x66000000), blurRadius: 0, spreadRadius: 1),
          ]);
          _expectNoGpuBlurInTree(tester);
        },
      );
    },
  );
}
