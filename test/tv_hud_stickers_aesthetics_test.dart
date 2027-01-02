import 'dart:async';
import 'dart:ui' as ui;

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show Segment, ViewPointSegment;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/video/video_shot/data.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/extension/theme_ext.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/theme_utils.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

import 'tv_hud_test_harness.dart';

const LogicalKeyboardKey _kUp = LogicalKeyboardKey.arrowUp;
const LogicalKeyboardKey _kDown = LogicalKeyboardKey.arrowDown;
const LogicalKeyboardKey _kRight = LogicalKeyboardKey.arrowRight;

const Color _kPaper = Color(0xFFDDD6C4);
const Color _kInk = Color(0xFF10131C);
const Color _kSheet = Color(0xFF262C40);
const Color _kSheetInset = Color(0xFF1E2334);
const Color _kBuffer = Color(0xFF545E7A);
const Color _kPink = Color(0xFFFF86A8);
const Color _kYellow = Color(0xFFFFD166);
const Color _kBlue = Color(0xFF8FB0FF);

VideoShotData _makeShot() => VideoShotData(
  imgXLen: 10,
  imgYLen: 10,
  imgXSize: 480,
  imgYSize: 270,
  image: const ['https://example.com/s0.jpg', 'https://example.com/s1.jpg'],
  index: List<int>.generate(201, (int i) => i * 5),
);

Future<TvDecodedPreviewSheet> _makeSheet() async {
  final ui.PictureRecorder rec = ui.PictureRecorder();
  Canvas(rec).drawRect(
    const Rect.fromLTWH(0, 0, 480, 270),
    Paint()..color = const Color(0xFF3366CC),
  );
  final ui.Picture pic = rec.endRecording();
  final ui.Image img = await pic.toImage(480, 270);
  pic.dispose();
  return TvDecodedPreviewSheet(
    image: img,
    cellWidth: 48,
    cellHeight: 27,
    decodedWidth: 480,
    decodedHeight: 270,
  );
}

class _StickersVideoDetailController extends FakeVideoDetailController {
  _StickersVideoDetailController({required super.plPlayerController});

  @override
  String get bvid => 'BV1stickers';
}

class _FakeStickersExoPlayer extends Fake implements TvExoPlayer {
  _FakeStickersExoPlayer(this._state);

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

Future<void> _pumpStickersHud(
  WidgetTester tester, {
  required FakePlPlayerController pl,
  FakeVideoDetailController? vdc,
  FakeUgcIntroController? intro,
  FakeLiveRoomController? liveCtr,
  double textScale = 1.0,
  ThemeData? appTheme,
}) async {
  TvPlatform.setTvModeForTesting(true);
  addTearDown(() => TvPlatform.setTvModeForTesting(false));
  tester.view.physicalSize = const Size(960, 540);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    GetMaterialApp(
      theme: appTheme ?? ThemeData.dark(useMaterial3: true),
      navigatorObservers: [FlutterSmartDialog.observer],
      builder: FlutterSmartDialog.init(
        builder: (_, Widget? child) => MediaQuery(
          data: MediaQueryData(
            size: const Size(960, 540),
            textScaler: TextScaler.linear(textScale),
          ),
          child: TvNavigation(child: child!),
        ),
      ),
      home: Scaffold(
        body: TvPlayerHud(
          plPlayerController: pl,
          introController: intro,
          onSendDanmaku: () {},
          onRefresh: () {},
          debugUpstream: FakeUpstream(header: FakeHeaderPanels()),
          debugLiveRoom: liveCtr,
          debugStyle: TvHudStyle.stickers,
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectNoBlurOrBackdrop(WidgetTester tester) {
  expect(find.byType(BackdropFilter), findsNothing);
  for (final Element el in find.byType(DecoratedBox).evaluate()) {
    final Decoration dec = (el.widget as DecoratedBox).decoration;
    if (dec is BoxDecoration && dec.boxShadow != null) {
      for (final BoxShadow shadow in dec.boxShadow!) {
        expect(shadow.blurRadius, 0.0, reason: 'blur forbidden on ${el.widget}');
      }
    }
  }
}

void main() {
  setUpHudTestEnvironment();

  setUp(() async {
    TvHudSeekPreview.debugFetcher =
        ({required String bvid, required int cid}) async => const Error('stub');
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    await GStorage.setting.clear();
    TvHudColorResolver.resetCacheForTesting();
  });

  tearDown(() {
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
  });

  ({
    FakePlPlayerController pl,
    _StickersVideoDetailController vdc,
    FakeUgcIntroController intro,
  })
  makeVideoScene() {
    final FakePlPlayerController pl = FakePlPlayerController()
      ..isFullScreen.value = true
      ..duration.value = 1200
      ..position.value = 360
      ..buffered.value = 540
      ..enableBlock = true
      ..showDmChart = true
      ..showViewPoints = true;
    pl.fakePlayer.playerState
      ..position = const Duration(seconds: 360)
      ..duration = const Duration(seconds: 1200);
    final _StickersVideoDetailController vdc = _StickersVideoDetailController(
      plPlayerController: pl,
    );
    vdc.currentVideoQa.value = VideoQuality.high108060;
    vdc.dmTrend.value = const Success<List<double>>([
      0.1,
      0.5,
      0.9,
      0.4,
      0.7,
      0.2,
    ]);
    vdc.viewPointList.addAll(const [
      ViewPointSegment(end: 0.5, title: '能效测试', from: 0, to: 600),
      ViewPointSegment(end: 1.0, title: '总结', from: 600, to: 1200),
    ]);
    vdc.segmentProgressList.addAll(const [
      Segment(start: 0.0, end: 0.05, color: Color(0xFF00FFFF)),
    ]);
    final FakeUgcIntroController intro = FakeUgcIntroController(
      videoDetailCtr: vdc,
    );
    return (pl: pl, vdc: vdc, intro: intro);
  }

  testWidgets(
    '波普 fits default bottom row inside safe zone at 1.2x with calibrated scale and directional hard shadows',
    (tester) async {
      final scene = makeVideoScene();
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
        textScale: 1.2,
      );
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();

      // Verify compact bottom-row chrome (height 46, fontSize 16.5, row gap 4,
      // anti-clip slot padding) and zero overflow at 1.2x.
      final Row bottomRow = tester.widget<Row>(
        find.byKey(TvPlayerHud.bottomGroupKey),
      );
      expect(bottomRow.spacing, 4.0);
      expect(tester.takeException(), isNull);

      // Top-right compact stickers are 38x38 scaled to 0.91 at rest.
      final Finder menuBtn = find.byKey(TvPlayerHud.menuButtonKey);
      final AnimatedScale topScale = tester.widget<AnimatedScale>(
        find.descendant(of: menuBtn, matching: find.byType(AnimatedScale)),
      );
      expect(topScale.scale, closeTo(0.91, 0.001));
      final AnimatedContainer topBox = tester.widget<AnimatedContainer>(
        find.descendant(of: menuBtn, matching: find.byType(AnimatedContainer)),
      );
      expect(topBox.constraints?.maxWidth, 38.0);
      expect(topBox.constraints?.maxHeight, 38.0);

      // Bottom labeled stickers scale to 0.94 at rest with height 46, 16.5 w800
      // tabularFigures label, and Offset(3, 4) zero-blur shadow.
      final Finder qualityBtn = find.byKey(TvHudAction.keyOf('quality'));
      final AnimatedScale bottomScale = tester.widget<AnimatedScale>(
        find.descendant(of: qualityBtn, matching: find.byType(AnimatedScale)),
      );
      expect(bottomScale.scale, closeTo(0.94, 0.001));
      final AnimatedContainer qualityBox = tester.widget<AnimatedContainer>(
        find.descendant(
          of: qualityBtn,
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(qualityBox.constraints?.maxHeight, 46.0);
      final Text qualityLabel = tester.widget<Text>(
        find.descendant(of: qualityBtn, matching: find.byType(Text)),
      );
      expect(qualityLabel.style?.fontSize, 16.5);
      expect(qualityLabel.style?.fontWeight, FontWeight.w800);
      expect(
        qualityLabel.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      final BoxDecoration qDec = qualityBox.decoration! as BoxDecoration;
      expect(qDec.color, _kPaper);
      expect(qDec.boxShadow?.single.offset, const Offset(3, 4));
      expect(qDec.boxShadow?.single.blurRadius, 0.0);

      _expectNoBlurOrBackdrop(tester);
    },
  );

  testWidgets(
    '波普 time bar highlights elapsed pill and playhead on focus and drops duplicate icon at rest',
    (tester) async {
      final scene = makeVideoScene();
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
      );
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();

      // Bar focused: elapsed pill flips to pink accent and playhead (38 px)
      // shows the play/pause icon (2 pause icons in time bar: pill + badge).
      final Finder bar = find.byKey(TvPlayerHud.timeBarKey);
      final Finder elapsedPill = find
          .descendant(of: bar, matching: find.byType(AnimatedContainer))
          .first;
      expect(
        (tester.widget<AnimatedContainer>(elapsedPill).decoration!
                as BoxDecoration)
            .color,
        _kPink,
      );
      expect(
        find.descendant(of: bar, matching: find.byIcon(Icons.pause_rounded)),
        findsNWidgets(2),
      );

      // Rail frame stays 16 px high with _sheetInset fill and opaque _buffer.
      final Finder frame = find.ancestor(
        of: find.byKey(TvPlayerHud.segmentMarksKey),
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              w.constraints?.maxHeight == 16.0,
        ),
      );
      expect(frame, findsOneWidget);
      expect(
        (tester.widget<Container>(frame).decoration! as BoxDecoration).color,
        _kSheetInset,
      );
      final List<ColoredBox> railBoxes = tester
          .widgetList<ColoredBox>(
            find.descendant(of: frame, matching: find.byType(ColoredBox)),
          )
          .toList();
      expect(railBoxes.first.color, _kBuffer);
      expect(railBoxes.last.color, _kPink);

      // Curve sits behind a RepaintBoundary.
      expect(
        find.ancestor(
          of: find.byKey(TvPlayerHud.dmChartKey),
          matching: find.byType(RepaintBoundary),
        ),
        findsAtLeastNWidgets(1),
      );

      final double barHeightFocused = tester.getSize(bar).height;

      // Move focus down to bottom row: elapsed pill reverts to archival paper,
      // playhead drops duplicate icon (only 1 pause icon remains in pill), and
      // time bar height does not shift.
      await hudPress(tester, _kDown);
      await tester.pumpAndSettle();
      expect(
        (tester.widget<AnimatedContainer>(elapsedPill).decoration!
                as BoxDecoration)
            .color,
        _kPaper,
      );
      expect(
        find.descendant(of: bar, matching: find.byIcon(Icons.pause_rounded)),
        findsOneWidget,
      );
      expect(tester.getSize(bar).height, barHeightFocused);
    },
  );

  testWidgets(
    '波普 unified comic seek bubble, 0.45 bottom dim, polaroid preview mat, and failure collapse',
    (tester) async {
      final Map<String, Completer<String?>> downloads =
          <String, Completer<String?>>{};
      TvHudSeekPreview.debugFetcher =
          ({required String bvid, required int cid}) async =>
              Success<VideoShotData>(_makeShot());
      TvHudSeekPreview.debugDownloader = (String url) {
        final Completer<String?> c = Completer<String?>();
        downloads[url] = c;
        return c.future;
      };
      TvHudSeekPreview.debugDecoder =
          (
            String path, {
            required int imgXLen,
            required int imgYLen,
            required double imgXSize,
            required double imgYSize,
          }) => _makeSheet();

      final scene = makeVideoScene();
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
      );

      // Hidden-HUD seek uses tilted pop-art accent sticker pill (not white cinema pill).
      await hudPress(tester, _kRight);
      await tester.pump();
      final Finder hiddenPill = find.byKey(TvPlayerHud.seekPreviewKey);
      expect(hiddenPill, findsOneWidget);
      final BoxDecoration hiddenDec =
          tester.widget<Container>(hiddenPill).decoration! as BoxDecoration;
      expect(hiddenDec.color, _kPink);

      // Polaroid paper mat surrounds the preview while sheet0 download is pending.
      final Finder paperMat = find.byWidgetPredicate(
        (Widget w) =>
            w is Container &&
            w.padding == const EdgeInsets.all(5.0) &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color == _kPaper,
      );
      expect(paperMat, findsOneWidget);

      // Fail sheet0 -> polaroid paper mat collapses completely (Low #2).
      downloads['https://example.com/s0.jpg']!.complete(null);
      await tester.pump();
      await tester.pump();
      expect(paperMat, findsNothing);
      expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);

      // Open HUD and seek on-bar -> unified CustomPaint comic bubble renders,
      // bottom row dims to 0.45, and polaroid mat stays collapsed for failed page.
      await tester.pump(const Duration(seconds: 2));
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();
      await hudPress(tester, _kRight);
      await tester.pump(const Duration(milliseconds: 160));

      final Finder bubble = find.byKey(TvPlayerHud.seekPreviewKey);
      expect(bubble, findsOneWidget);
      expect(tester.widget(bubble), isA<CustomPaint>());
      expect(paperMat, findsNothing);
      final AnimatedOpacity bottomDim = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byKey(TvPlayerHud.bottomGroupKey),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(bottomDim.opacity, 0.45);
      _expectNoBlurOrBackdrop(tester);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    '波普 5-color menu keeps column colors on active toggles with inverted ink-stamp badge and maxHeight 468',
    (tester) async {
      final scene = makeVideoScene();
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
      );
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();

      final Rect menuRect = tester.getRect(
        find.byKey(TvPlayerHud.menuPanelKey),
      );
      expect(menuRect.height, lessThanOrEqualTo(468.0));
      expect(menuRect.top, greaterThanOrEqualTo(72.0 - 0.5));

      // `弹幕` toggle is active (ON) in column 2 (yellow #FFD166): card keeps
      // yellow fill (not blue #8FB0FF!) and shows an inverted #10131C stamp badge.
      final Finder dmEntry = find.byKey(
        TvPlayerHud.menuEntryKey('danmakuToggle'),
      );
      final AnimatedContainer dmCard = tester.widget<AnimatedContainer>(
        find.descendant(
          of: dmEntry,
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect((dmCard.decoration! as BoxDecoration).color, _kYellow);
      final Finder stampPill = find.descendant(
        of: dmEntry,
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).color == _kInk,
        ),
      );
      expect(stampPill, findsOneWidget);
      expect(
        find.descendant(of: stampPill, matching: find.text('开')),
        findsOneWidget,
      );
      _expectNoBlurOrBackdrop(tester);
    },
  );

  testWidgets(
    '波普 uses native pop-art chrome across option grids, 播放信息, focus label, editor, and reset dialog',
    (tester) async {
      final scene = makeVideoScene();
      scene.pl.exoPlayer = _FakeStickersExoPlayer(
        scene.pl.fakePlayer.playerState,
      );
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
      );
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();

      // Speed option grid uses solid #262C40 sheet (not transparent cinema scrim).
      await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
      await tester.pumpAndSettle();
      final Material optionMat = tester.widget<Material>(
        find.byKey(TvPlayerHud.optionListKey),
      );
      expect(optionMat.color, _kSheet);
      _expectNoBlurOrBackdrop(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Re-open HUD (dismissing an option dialog hides HUD), then move Up from
      // time bar to top-right icon-only button -> focus label uses archival
      // paper + 2.5 px ink border.
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();
      final Finder focusLabel = find.byKey(TvPlayerHud.focusLabelKey);
      expect(focusLabel, findsOneWidget);
      final BoxDecoration flDec =
          tester.widget<Container>(focusLabel).decoration! as BoxDecoration;
      expect(flDec.color, _kPaper);
      expect(flDec.border, Border.all(color: _kInk, width: 2.5));

      // `播放信息` rows stay level (0°, zero AnimatedRotation) on `#262C40` card.
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('playerInfo')));
      await tester.pumpAndSettle();
      final Finder infoPanel = find.byKey(TvPlayerHud.optionListKey);
      expect(infoPanel, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(TvPlayerHud.optionItemKey(0)),
          matching: find.byType(AnimatedRotation),
        ),
        findsNothing,
      );
      _expectNoBlurOrBackdrop(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Re-open HUD, open Editor + reset dialog -> `#262C40` pop-art sheet with zero blur.
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('editButtons')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Material>(find.byKey(TvPlayerHud.editorKey)).color,
        _kSheet,
      );
      await tester.tap(find.byKey(TvPlayerHud.editorResetKey));
      await tester.pumpAndSettle();
      expect(find.text('恢复默认按钮？'), findsOneWidget);
      _expectNoBlurOrBackdrop(tester);
    },
  );

  testWidgets(
    '波普 follows 播控配色 dark scheme even under app light mode and all 6 mini-drawings paint cleanly',
    (tester) async {
      final ColorScheme appDark = const Color(0xFF007A64).asColorSchemeSeed(
        FlexSchemeVariant.material,
        Brightness.dark,
      );
      ThemeUtils.darkTheme = ThemeData(
        brightness: Brightness.dark,
        colorScheme: appDark,
      );
      await GStorage.setting.put(
        TvHudColorResolver.modeKey,
        TvHudColorMode.followAppTheme.id,
      );

      final scene = makeVideoScene();
      await _pumpStickersHud(
        tester,
        pl: scene.pl,
        vdc: scene.vdc,
        intro: scene.intro,
        appTheme: ThemeData.light(useMaterial3: true),
      );
      await hudPress(tester, _kUp);
      await tester.pumpAndSettle();

      // Elapsed pill on focused bar follows dark app theme primary.
      final Finder bar = find.byKey(TvPlayerHud.timeBarKey);
      final Finder elapsedPill = find
          .descendant(of: bar, matching: find.byType(AnimatedContainer))
          .first;
      expect(
        (tester.widget<AnimatedContainer>(elapsedPill).decoration!
                as BoxDecoration)
            .color,
        appDark.primary,
      );

      // All 6 style mini-drawings paint without exceptions.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Wrap(
              children: [
                for (final TvHudStyle s in TvHudStyle.values)
                  SizedBox(
                    width: 160,
                    height: 90,
                    child: TvHudStyleMiniDrawing(
                      styleId: s.id,
                      accent: _kBlue,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TvHudStyleMiniDrawing), findsNWidgets(6));
      expect(tester.takeException(), isNull);
    },
  );
}
