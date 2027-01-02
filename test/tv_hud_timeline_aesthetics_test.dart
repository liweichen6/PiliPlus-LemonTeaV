import 'dart:ui' as ui;

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show Segment, ViewPointSegment;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/video/video_shot/data.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_hud_color_tile.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide Subtitle;

import 'tv_hud_test_harness.dart';

const Color _kDeck = Color(0xFF0D1017);
const Color _kCell = Color(0xFF151A25);
const Color _kCellBorder = Color(0xFF273042);
const Color _kDeckRule = Color(0xFF232B3B);
const Color _kInfoRule = Color(0xFF1D2433);
const Color _kMuted = Color(0xFFA3ACC0);
const Color _kSpecSilver = Color(0xFFD6DCE8);
const Color _kSepDot = Color(0xFF535E75);
const Color _kAmber = TvHudColorResolver.timelineAccent;
const Color _kOnAmber = Color(0xFF1A1403);

class _TimelineExoPlayer extends Fake implements TvExoPlayer {
  _TimelineExoPlayer(this._state);

  final FakePlayerState _state;

  @override
  PlayerState get state => _state;

  @override
  final TvExoFacts facts = TvExoFacts()
    ..setVideo(<String, Object?>{
      'mime': 'video/hevc',
      'codecs': 'dvhe.08.07',
      'decoder': 'c2.mtk.hevc.decoder',
      'width': 3840,
      'height': 2160,
      'frameRate': 59.9,
      'hdr': 'dolbyVision',
    });
}

class _TimelineVideoDetailController extends FakeVideoDetailController {
  _TimelineVideoDetailController({required super.plPlayerController});

  @override
  String get bvid => 'BV1timeline01';
}

VideoShotData _makeShot() {
  const urls = [
    'https://example.com/tl_sheet0.jpg',
    'https://example.com/tl_sheet1.jpg',
  ];
  // 10x10 = 100 frames per sheet, 5 s apart -> page 0: 0..495 s, page 1: 500..995 s.
  return VideoShotData(
    imgXLen: 10,
    imgYLen: 10,
    imgXSize: 480,
    imgYSize: 270,
    image: urls,
    index: List<int>.generate(201, (int i) => i * 5),
  );
}

Future<TvDecodedPreviewSheet> _makeSheet() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 480, 270),
    Paint()..color = const Color(0xFF2255AA),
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

void _expectNoBlurOrShadows(WidgetTester tester) {
  expect(find.byType(BackdropFilter), findsNothing);
  for (final Container c in tester.widgetList<Container>(
    find.byType(Container),
  )) {
    final Decoration? dec = c.decoration;
    if (dec is BoxDecoration && dec.boxShadow != null) {
      for (final BoxShadow s in dec.boxShadow!) {
        expect(s.blurRadius, 0.0, reason: 'Container had blurred BoxShadow');
      }
    }
  }
  for (final DecoratedBox d in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final Decoration dec = d.decoration;
    if (dec is BoxDecoration && dec.boxShadow != null) {
      for (final BoxShadow s in dec.boxShadow!) {
        expect(s.blurRadius, 0.0, reason: 'DecoratedBox had blurred BoxShadow');
      }
    }
  }
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(key);
  await tester.sendKeyUpEvent(key);
}

Future<
  ({
    FakePlPlayerController pl,
    _TimelineVideoDetailController vdc,
    FakeUgcIntroController intro,
    _TimelineExoPlayer exo,
  })
>
_pumpTimelineHud(
  WidgetTester tester, {
  double textScale = 1.0,
  Size logicalSize = const Size(960, 540),
  bool fullScreen = true,
  bool withDmTrend = true,
  bool withChapters = true,
  bool withSegments = true,
  int positionSec = 300,
  int durationSec = 1200,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = logicalSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final pl = FakePlPlayerController()
    ..isFullScreen.value = fullScreen
    ..duration.value = durationSec
    ..position.value = positionSec
    ..buffered.value = (positionSec + 120).clamp(0, durationSec)
    ..enableBlock = withSegments
    ..showDmChart = withDmTrend
    ..showViewPoints = withChapters
    ..fakePlayer.playerState.position = Duration(seconds: positionSec)
    ..fakePlayer.playerState.duration = Duration(seconds: durationSec);
  final exo = _TimelineExoPlayer(pl.fakePlayer.playerState);
  pl.exoPlayer = exo;

  final vdc = _TimelineVideoDetailController(plPlayerController: pl)
    ..currentAudioQa = AudioQuality.hiRes;
  if (withDmTrend) {
    vdc.dmTrend.value = const Success<List<double>>([
      0.1,
      0.5,
      0.9,
      0.3,
      0.8,
      0.4,
      0.7,
      0.2,
    ]);
  }
  if (withChapters) {
    vdc.viewPointList.assignAll(const [
      ViewPointSegment(end: 0.4, title: '芯片架构对比', from: 0, to: 480),
      ViewPointSegment(end: 1.0, title: '实测功耗曲线', from: 480, to: 1200),
    ]);
  }
  if (withSegments) {
    vdc.segmentProgressList.assignAll(const [
      Segment(start: 0.05, end: 0.12, color: Colors.green),
    ]);
  }

  final intro = FakeUgcIntroController(videoDetailCtr: vdc)
    ..total.value = '1.8万';
  final upstream = FakeUpstream(header: FakeHeaderPanels());

  await tester.pumpWidget(
    GetMaterialApp(
      theme: theme ?? ThemeData.dark(useMaterial3: true),
      navigatorObservers: [FlutterSmartDialog.observer],
      builder: FlutterSmartDialog.init(
        builder: (BuildContext context, Widget? child) => TvNavigation(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: Scaffold(
        body: TvPlayerHud(
          plPlayerController: pl,
          introController: intro,
          onSendDanmaku: () {},
          onRefresh: () {},
          debugUpstream: upstream,
          debugStyle: TvHudStyle.timeline,
          child: const SizedBox.expand(
            child: ColoredBox(color: Colors.black),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (pl: pl, vdc: vdc, intro: intro, exo: exo);
}

void main() {
  setUpHudTestEnvironment();

  setUp(() async {
    TvHudSeekPreview.debugFetcher = ({
      required String bvid,
      required int cid,
    }) async => const Error('stubbed');
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    await GStorage.setting.delete(TvHudStyle.styleKey);
    await GStorage.setting.delete(TvHudColorResolver.modeKey);
    await GStorage.setting.delete(TvHudColorResolver.customColorKey);
    await GStorage.setting.delete(SettingBoxKey.showSeekPreview);
    await GStorage.setting.delete('tvHudGroups');
    TvHudColorResolver.resetCacheForTesting();
  });

  tearDown(() {
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    TvHudColorResolver.resetCacheForTesting();
  });

  group('M28.13 监看 hardware deck aesthetics', () {
    test('style metrics: subtitleLiftPadding=266, typography, and tokens', () {
      const style = TvHudStyle.timeline;
      expect(style.id, 'timeline');
      expect(style.subtitleLiftPadding, 266);
      expect(style.optionColumns, 3);
      expect(style.optionFontSize(info: false), 15.8);
      expect(style.optionFontSize(info: true), 14.5);
      expect(style.optionSubtitleFontSize(info: false), 12.9);
      expect(style.optionSubtitleFontSize(info: true), 14.5);

      const colors = TvHudColors(
        primary: _kAmber,
        onPrimary: _kOnAmber,
        primaryContainer: Color(0xFF574419),
        onPrimaryContainer: Color(0xFFFFE4A5),
        surface: _kDeck,
        onSurface: Colors.white,
        onSurfaceMuted: _kMuted,
      );
      final titleStyle = style.titleStyle(colors);
      expect(titleStyle.fontSize, 22.5);
      expect(titleStyle.height, 1.24);
      expect(titleStyle.fontWeight, FontWeight.w700);
      expect(titleStyle.color, Colors.white);

      final subStyle = style.subtitleStyle(colors);
      expect(subStyle.fontSize, 13.5);
      expect(subStyle.height, 1.25);
      expect(subStyle.fontWeight, FontWeight.w500);
      expect(subStyle.color, _kMuted);
    });

    testWidgets(
      'machined deck cells have 1 px #273042 borders, radius 5, active tint, and zero blur',
      (WidgetTester tester) async {
        await _pumpTimelineHud(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        _expectNoBlurOrShadows(tester);

        // Bottom HUD cells: height 58, radius 5, 1 px uniform border, 6 px gutter.
        final bottomCells = find.descendant(
          of: find.byKey(TvPlayerHud.bottomGroupKey),
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration is BoxDecoration,
          ),
        );
        expect(bottomCells.evaluate().length, greaterThanOrEqualTo(3));
        for (int i = 0; i < bottomCells.evaluate().length; i++) {
          final Container cell = tester.widget<Container>(bottomCells.at(i));
          final BoxDecoration dec = cell.decoration! as BoxDecoration;
          expect(dec.borderRadius, const BorderRadius.all(Radius.circular(5)));
          expect(dec.border, isA<Border>());
          final Border border = dec.border! as Border;
          expect(border.isUniform, isTrue);
          expect(border.top.width, 1.0);
          expect(border.top.color, _kCellBorder);
          expect(dec.color, _kCell);
          expect(tester.getSize(bottomCells.at(i)).height, 58.0);
          if (i > 0) {
            expect(
              tester.getRect(bottomCells.at(i)).left -
                  tester.getRect(bottomCells.at(i - 1)).right,
              closeTo(6.0, 0.01),
            );
          }
        }

        // Move focus into bottom row and verify a focused bottom cell renders
        // solid primary fill + 1 px primary border.
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final List<BoxDecoration> bottomDecs = [
          for (int i = 0; i < bottomCells.evaluate().length; i++)
            tester.widget<Container>(bottomCells.at(i)).decoration!
                as BoxDecoration,
        ];
        final focusedDecs = bottomDecs
            .where((d) => d.color == _kAmber)
            .toList();
        expect(focusedDecs, hasLength(1));
        expect(
          focusedDecs.single.border,
          Border.all(color: _kAmber, width: 1.0),
        );

        // Top-right compact active icon-only button (`弹幕` on by default) has
        // active bay tint + 1 px primary@0.42 rim + centered 14x2 LED tally pip.
        final danmakuBtn = find.byKey(TvHudAction.keyOf('danmakuToggle'));
        expect(danmakuBtn, findsOneWidget);
        final Container danmakuBox = tester.widget<Container>(
          find.descendant(
            of: danmakuBtn,
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        final BoxDecoration danmakuDec =
            danmakuBox.decoration! as BoxDecoration;
        expect(
          danmakuDec.color,
          Color.alphaBlend(_kAmber.withValues(alpha: 0.08), _kCell),
        );
        expect(
          danmakuDec.border,
          Border.all(color: _kAmber.withValues(alpha: 0.42), width: 1.0),
        );
        expect(tester.getSize(danmakuBtn), const Size(46, 42));

        // Verify the 14x2 LED tally pip exists and is horizontally centered.
        final ledPip = find.descendant(
          of: danmakuBtn,
          matching: find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 14 && w.height == 2,
          ),
        );
        expect(ledPip, findsOneWidget);
        expect(
          tester.getCenter(ledPip).dx,
          closeTo(tester.getCenter(danmakuBtn).dx, 0.5),
        );
        final iconFinder = find.descendant(
          of: danmakuBtn,
          matching: find.byType(Icon),
        );
        expect(
          tester.getCenter(iconFinder).dx,
          closeTo(tester.getCenter(danmakuBtn).dx, 0.5),
        );
      },
    );

    testWidgets(
      'active-label inversion fixed in ⋮ menu: key stays muted while value and icon light up',
      (WidgetTester tester) async {
        await _pumpTimelineHud(tester, textScale: 1.2);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();

        _expectNoBlurOrShadows(tester);

        // `弹幕` is active (开) and unfocused (focus starts on first 播放 entry `画质`).
        final danmakuEntry = find.byKey(
          TvPlayerHud.menuEntryKey('danmakuToggle'),
        );
        expect(danmakuEntry, findsOneWidget);

        final Text nameText = tester.widget<Text>(
          find.descendant(of: danmakuEntry, matching: find.text('弹幕')),
        );
        final Text valueText = tester.widget<Text>(
          find.descendant(of: danmakuEntry, matching: find.text('开')),
        );
        final Icon iconWidget = tester.widget<Icon>(
          find.descendant(of: danmakuEntry, matching: find.byType(Icon)),
        );

        // Key label MUST stay muted (#A3ACC0), never yellow!
        expect(nameText.style?.color, _kMuted);
        expect(nameText.style?.fontSize, 11.5);
        expect(nameText.style?.height, 1.12);
        // Value `开` and icon light up in colors.primary!
        expect(valueText.style?.color, _kAmber);
        expect(valueText.style?.fontSize, 15.0);
        expect(valueText.style?.height, 1.12);
        expect(
          valueText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(iconWidget.color, _kAmber);
        expect(iconWidget.size, 18.0);

        // Active bay fill + 1 px primary@0.42 border.
        final Container entryContainer = tester.widget<Container>(
          find.descendant(
            of: danmakuEntry,
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        final BoxDecoration dec = entryContainer.decoration! as BoxDecoration;
        expect(
          dec.color,
          Color.alphaBlend(_kAmber.withValues(alpha: 0.08), _kCell),
        );
        expect(
          dec.border,
          Border.all(color: _kAmber.withValues(alpha: 0.42), width: 1.0),
        );
        expect(tester.getSize(danmakuEntry).height, 53.0);

        // Channel-strip column header: 2x12 primary bar + 14.0 w700 tracking 0.5 + 1 px _deckRule.
        final menuPanel = find.byKey(TvPlayerHud.menuPanelKey);
        expect(
          find.descendant(
            of: menuPanel,
            matching: find.byWidgetPredicate(
              (w) => w is SizedBox && w.width == 2 && w.height == 12,
            ),
          ),
          findsNWidgets(TvHudMenuGroup.values.length),
        );
        final Text colHeader = tester.widget<Text>(
          find.descendant(of: menuPanel, matching: find.text('播放')),
        );
        expect(colHeader.style?.fontSize, 14.0);
        expect(colHeader.style?.fontWeight, FontWeight.w700);
        expect(colHeader.style?.letterSpacing, 0.5);
        expect(colHeader.style?.color, _kAmber);

        // Panel top chassis hairline border (#232B3B).
        final topBorderBox = find.descendant(
          of: menuPanel,
          matching: find.byWidgetPredicate((w) {
            if (w is! DecoratedBox) return false;
            final dec = w.decoration;
            return dec is BoxDecoration &&
                dec.border ==
                    const Border(
                      top: BorderSide(color: _kDeckRule, width: 1.0),
                    );
          }),
        );
        expect(topBorderBox, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'telemetry Text.rich readout, symmetric / timecode, and chapter tick',
      (WidgetTester tester) async {
        final scene = await _pumpTimelineHud(
          tester,
          positionSec: 300,
          durationSec: 1200,
        );
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Exact plain string preserved for find.text(...) compatibility.
        const expectedDv = 'HEVC · 4K · 59.9 fps · DV · Hi-Res';
        final readoutFinder = find.text(expectedDv);
        expect(readoutFinder, findsOneWidget);

        final Text readoutText = tester.widget<Text>(readoutFinder);
        final TextSpan rootSpan = readoutText.textSpan! as TextSpan;
        expect(
          rootSpan.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(rootSpan.style?.fontSize, 12.5);
        expect(rootSpan.style?.letterSpacing, 0.45);

        final List<TextSpan> spans = rootSpan.children!
            .whereType<TextSpan>()
            .toList();
        TextSpan spanOf(String token) =>
            spans.firstWhere((s) => s.text == token);

        expect(spanOf('HEVC').style?.color, _kSpecSilver);
        expect(spanOf('HEVC').style?.fontWeight, FontWeight.w600);
        expect(spanOf('4K').style?.color, _kAmber);
        expect(spanOf('4K').style?.fontWeight, FontWeight.w700);
        expect(spanOf('59.9 fps').style?.color, _kSpecSilver);
        expect(spanOf('DV').style?.color, _kAmber);
        expect(spanOf('DV').style?.fontWeight, FontWeight.w700);
        expect(spanOf('Hi-Res').style?.color, _kAmber);
        expect(spanOf('Hi-Res').style?.fontWeight, FontWeight.w700);
        expect(spanOf(' · ').style?.color, _kSepDot);

        // SDR stays standard silver, not highlighted.
        scene.exo.facts.setVideo(<String, Object?>{
          'codecs': 'avc1.640032',
          'height': 1080,
          'frameRate': 55.6,
          'hdr': 'sdr',
        });
        scene.vdc.currentAudioQa = AudioQuality.k192;
        await tester.pump();
        final sdrFinder = find.text('AVC · 1080P · 55.6 fps · SDR · 192K');
        expect(sdrFinder, findsOneWidget);
        final sdrSpans = (tester.widget<Text>(sdrFinder).textSpan! as TextSpan)
            .children!
            .whereType<TextSpan>()
            .toList();
        expect(
          sdrSpans.firstWhere((s) => s.text == 'SDR').style?.color,
          _kSpecSilver,
        );
        expect(
          sdrSpans.firstWhere((s) => s.text == '192K').style?.color,
          _kSpecSilver,
        );
        expect(
          sdrSpans.firstWhere((s) => s.text == '1080P').style?.color,
          _kAmber,
        );

        // Symmetric `/` timecode spacing and tabularFigures.
        final posText = find.text('05:00');
        final slashText = find.text('/');
        final durText = find.text('20:00');
        expect(posText, findsOneWidget);
        expect(slashText, findsOneWidget);
        expect(durText, findsOneWidget);

        final double leftGap =
            tester.getRect(slashText).left - tester.getRect(posText).right;
        final double rightGap =
            tester.getRect(durText).left - tester.getRect(slashText).right;
        expect(leftGap, closeTo(5.0, 0.5));
        expect(rightGap, closeTo(5.0, 0.5));

        expect(tester.widget<Text>(posText).style?.fontSize, 16.5);
        expect(
          tester.widget<Text>(posText).style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(tester.widget<Text>(slashText).style?.color, _kSepDot);
        expect(tester.widget<Text>(durText).style?.color, _kMuted);

        // Active chapter tick (`2x10` primary) sits left of chapter text.
        expect(find.text('芯片架构对比'), findsOneWidget);
        final chapterTick = find.descendant(
          of: find.byKey(TvPlayerHud.timeBarKey),
          matching: find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 2 && w.height == 10,
          ),
        );
        expect(chapterTick, findsOneWidget);
      },
    );

    testWidgets(
      'precision playhead needle is dead-centered on progress*trackWidth with fixed 10 px width',
      (WidgetTester tester) async {
        await _pumpTimelineHud(tester, positionSec: 300, durationSec: 1200);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final trackFinder = find.byKey(TvPlayerHud.segmentMarksKey);
        final Rect trackRect = tester.getRect(trackFinder);
        // Track spans 48..912 -> width 864 px.
        expect(trackRect.width, closeTo(864.0, 0.5));

        final playheadFinder = find.descendant(
          of: find.byKey(TvPlayerHud.timeBarKey),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Positioned &&
                w.width == 10.0 &&
                w.bottom == -1.0 &&
                w.child is CustomPaint,
          ),
        );
        expect(playheadFinder, findsOneWidget);
        final Rect focusedNeedleRect = tester.getRect(playheadFinder);
        expect(focusedNeedleRect.width, 10.0);
        // progress = 300 / 1200 = 0.25 -> center = trackRect.left + 0.25 * 864.
        expect(
          focusedNeedleRect.center.dx,
          closeTo(trackRect.left + trackRect.width * 0.25, 0.5),
        );

        // Unfocus the time bar by moving down to bottom row: width stays 10 px (zero shift).
        await _press(tester, LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        final Rect unfocusedNeedleRect = tester.getRect(playheadFinder);
        expect(unfocusedNeedleRect.width, 10.0);
        expect(unfocusedNeedleRect.center.dx, focusedNeedleRect.center.dx);
      },
    );

    testWidgets(
      'M28.8 Low #2 (open HUD): seek bezel sits flush on playhead crown (gapAbove=4) and collapses 216 px width when target page fails',
      (WidgetTester tester) async {
        TvHudSeekPreview.debugFetcher = ({
          required String bvid,
          required int cid,
        }) async => Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDownloader = (String url) async {
          if (url.contains('sheet0')) return '/fake/sheet0.jpg';
          // Simulate network failure on page 1 while metadata stays valid!
          return null;
        };
        TvHudSeekPreview.debugDecoder = (
          String url, {
          required int imgXLen,
          required int imgYLen,
          required double imgXSize,
          required double imgYSize,
        }) => _makeSheet();

        await _pumpTimelineHud(tester, positionSec: 100, durationSec: 1200);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Seek right to 110 s (page 0 succeeds -> 216 px preview + flush tally flag).
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
        final flagFinder = find.byKey(TvPlayerHud.seekPreviewKey);
        final Container flag = tester.widget<Container>(flagFinder);
        expect(flag.color, _kAmber);
        expect(
          tester.getSize(flagFinder).width,
          TvHudSeekPreview.maxPreviewWidth,
        );
        // Divider (1x14) and +10 秒 delta present.
        expect(find.text('+10 秒'), findsOneWidget);
        expect(
          find.descendant(
            of: flagFinder,
            matching: find.byWidgetPredicate(
              (w) => w is SizedBox && w.width == 1 && w.height == 14,
            ),
          ),
          findsOneWidget,
        );

        // Flush seat onto top of playhead crown: curve top - 4 px == flag bottom!
        final Rect curveRect = tester.getRect(
          find.byKey(TvPlayerHud.dmChartKey),
        );
        final Rect flagRect = tester.getRect(flagFinder);
        expect(curveRect.top - flagRect.bottom, closeTo(4.0, 0.5));

        // Let seek burst expire, then jump to 600 s (page 1 -> download fails).
        await tester.pump(const Duration(seconds: 2));
        final sceneState = tester.widget<TvPlayerHud>(find.byType(TvPlayerHud));
        sceneState.plPlayerController.position.value = 600;
        (sceneState.plPlayerController as FakePlPlayerController)
            .fakePlayer
            .playerState
            .position = const Duration(
          seconds: 600,
        );
        await tester.pump();

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        // Metadata is still valid (`shouldReserveSpace == true`), yet page 1
        // failed (`shouldReserveSpaceFor(610) == false`) -> preview disappears
        // AND tally flag unlocks from 216 px back to its natural width!
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        expect(
          tester.getSize(flagFinder).width,
          isNot(TvHudSeekPreview.maxPreviewWidth),
        );
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'M28.8 Low #2 (hidden HUD): buildSeekDisplay renders 监看 amber chassis and collapses 216 px width on failed page',
      (WidgetTester tester) async {
        TvHudSeekPreview.debugFetcher = ({
          required String bvid,
          required int cid,
        }) async => Success<VideoShotData>(_makeShot());
        TvHudSeekPreview.debugDownloader = (String url) async {
          if (url.contains('sheet0')) return '/fake/sheet0.jpg';
          return null;
        };
        TvHudSeekPreview.debugDecoder = (
          String url, {
          required int imgXLen,
          required int imgYLen,
          required double imgXSize,
          required double imgYSize,
        }) => _makeSheet();

        final scene = await _pumpTimelineHud(
          tester,
          positionSec: 100,
          durationSec: 1200,
        );

        // HUD stays hidden; Right key triggers hidden-HUD `buildSeekDisplay`.
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
        final flagFinder = find.byKey(TvPlayerHud.seekPreviewKey);
        expect(tester.widget<Container>(flagFinder).color, _kAmber);
        expect(
          tester.getSize(flagFinder).width,
          TvHudSeekPreview.maxPreviewWidth,
        );
        expect(find.text('01:50 / 20:00'), findsOneWidget);
        _expectNoBlurOrShadows(tester);

        // Expire and seek into failed page 1 (600 -> 610 s).
        await tester.pump(const Duration(seconds: 2));
        scene.pl.position.value = 600;
        scene.pl.fakePlayer.playerState.position = const Duration(seconds: 600);
        await tester.pump();

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        expect(tester.widget<Container>(flagFinder).color, _kAmber);
        expect(
          tester.getSize(flagFinder).width,
          isNot(TvHudSeekPreview.maxPreviewWidth),
        );
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'option grids replace radio icons with 3x18 / 3x8 vertical hardware LED bars and keep custom icons',
      (WidgetTester tester) async {
        await _pumpTimelineHud(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Open 倍速 option grid.
        await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
        await tester.pumpAndSettle();

        _expectNoBlurOrShadows(tester);

        final panel = find.byKey(TvPlayerHud.optionListKey);
        expect(panel, findsOneWidget);

        // Zero Material radio icons in the grid!
        expect(
          find.descendant(
            of: panel,
            matching: find.byIcon(Icons.radio_button_checked_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: panel,
            matching: find.byIcon(Icons.radio_button_off_rounded),
          ),
          findsNothing,
        );

        // Active item (`1.0x`) has a 3x18 LED bar; inactive items have 3x8 pips.
        expect(
          find.descendant(
            of: panel,
            matching: find.byWidgetPredicate(
              (w) => w is SizedBox && w.width == 3 && w.height == 18,
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: panel,
            matching: find.byWidgetPredicate(
              (w) => w is SizedBox && w.width == 3 && w.height == 8,
            ),
          ),
          findsNWidgets(5),
        );

        // Move focus off `1.0x` (column 2 of row 0 -> arrowLeft lands on 0.75x):
        // active unfocused item now shows active bay tint + primary@0.42 border.
        await _press(tester, LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        final activeOption = find.byKey(TvPlayerHud.optionItemKey(2));
        final Container activeBox = tester.widget<Container>(
          find.descendant(
            of: activeOption,
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        expect(
          (activeBox.decoration! as BoxDecoration).color,
          Color.alphaBlend(_kAmber.withValues(alpha: 0.08), _kCell),
        );
        expect(
          (activeBox.decoration! as BoxDecoration).border,
          Border.all(color: _kAmber.withValues(alpha: 0.42), width: 1.0),
        );

        // Direct custom-icon preservation check on buildButton(optionList).
        const colors = TvHudColors(
          primary: _kAmber,
          onPrimary: _kOnAmber,
          primaryContainer: Color(0xFF574419),
          onPrimaryContainer: Color(0xFFFFE4A5),
          surface: _kDeck,
          onSurface: Colors.white,
          onSurfaceMuted: _kMuted,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TvHudStyle.timeline.buildButton(
                tester.element(find.byType(MaterialApp)),
                colors,
                const TvHudButtonLook(
                  name: '字幕设置',
                  icon: Icons.subtitles_outlined,
                  surface: TvHudButtonSurface.optionList,
                ),
              ),
            ),
          ),
        );
        expect(find.byIcon(Icons.subtitles_outlined), findsOneWidget);
      },
    );

    testWidgets(
      '播放信息 uses flat hairline rows with zero non-uniform border assertion and caps height at H-27',
      (WidgetTester tester) async {
        await _pumpTimelineHud(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('playerInfo')));
        await tester.pumpAndSettle();

        _expectNoBlurOrShadows(tester);

        final panel = find.byKey(TvPlayerHud.optionListKey);
        expect(panel, findsOneWidget);
        // Capped at screenHeight - 27 (540 - 27 = 513).
        expect(tester.getSize(panel).height, lessThanOrEqualTo(513.0));
        expect(tester.getTopLeft(panel).dy, greaterThanOrEqualTo(27.0));

        // Row 0 is focused (`radius: 4`, `colors.primary` fill); Row 1 is
        // unfocused (`BorderRadius.zero`, transparent fill, 1 px `#1D2433` bottom rule).
        final row0 = tester.widget<Container>(
          find.descendant(
            of: find.byKey(TvPlayerHud.optionItemKey(0)),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        final row1 = tester.widget<Container>(
          find.descendant(
            of: find.byKey(TvPlayerHud.optionItemKey(1)),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          ),
        );
        final dec0 = row0.decoration! as BoxDecoration;
        final dec1 = row1.decoration! as BoxDecoration;
        expect(dec0.color, _kAmber);
        expect(dec0.borderRadius, BorderRadius.circular(4));
        expect(dec1.color, Colors.transparent);
        expect(dec1.borderRadius, isNull);
        expect(
          dec1.border,
          const Border(bottom: BorderSide(color: _kInfoRule, width: 1)),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'inherited surface overrides: focusLabel, quickStrip, optionHeader, editorPanel/Item, resetDialog',
      (WidgetTester tester) async {
        const colors = TvHudColors(
          primary: _kAmber,
          onPrimary: _kOnAmber,
          primaryContainer: Color(0xFF574419),
          onPrimaryContainer: Color(0xFFFFE4A5),
          surface: _kDeck,
          onSurface: Colors.white,
          onSurfaceMuted: _kMuted,
        );
        const style = TvHudStyle.timeline;

        // 1. Focus label + Option header + Editor items (idle & carried) + Quick strip.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Stack(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        style.buildFocusLabel(context, colors, '弹幕'),
                        SizedBox(
                          width: 400,
                          height: 36,
                          child: style.buildOptionHeader(
                            context,
                            colors,
                            '主线路',
                          ),
                        ),
                        style.buildEditorItem(
                          context,
                          colors,
                          icon: Icons.hd_rounded,
                          title: '画质',
                          focused: false,
                          carried: false,
                        ),
                        style.buildEditorItem(
                          context,
                          colors,
                          icon: Icons.speed_rounded,
                          title: '倍速',
                          focused: true,
                          carried: true,
                        ),
                        style.buildButton(
                          context,
                          colors,
                          const TvHudButtonLook(
                            name: '播放',
                            icon: Icons.play_arrow_rounded,
                            iconOnly: true,
                            compact: true,
                            active: true,
                            surface: TvHudButtonSurface.quick,
                          ),
                        ),
                      ],
                    ),
                    style.buildQuickStrip(
                      context,
                      colors,
                      topPadding: 0,
                      children: [
                        style.buildButton(
                          context,
                          colors,
                          const TvHudButtonLook(
                            name: '全屏',
                            icon: Icons.fullscreen_rounded,
                            iconOnly: true,
                            compact: true,
                            focused: true,
                            surface: TvHudButtonSurface.quick,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        _expectNoBlurOrShadows(tester);

        // Focus label: #0D1017 fill, 1 px primary@0.75 border, radius 4.
        final focusLabel = tester.widget<Container>(
          find.byKey(TvPlayerHud.focusLabelKey),
        );
        final focusDec = focusLabel.decoration! as BoxDecoration;
        expect(focusDec.color, _kDeck);
        expect(focusDec.borderRadius, BorderRadius.circular(4));
        expect(
          focusDec.border,
          Border.all(color: _kAmber.withValues(alpha: 0.75), width: 1.0),
        );

        // Option header: 2x11 primary bar + 13.0 w700 primary text.
        expect(
          find.byWidgetPredicate(
            (w) => w is SizedBox && w.width == 2 && w.height == 11,
          ),
          findsOneWidget,
        );
        final headerText = tester.widget<Text>(find.text('主线路'));
        expect(headerText.style?.fontSize, 13.0);
        expect(headerText.style?.fontWeight, FontWeight.w700);
        expect(headerText.style?.color, _kAmber);

        // Editor item idle vs carried (2 px Colors.white border).
        final idleEditorBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('画质'),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.decoration is BoxDecoration,
                ),
              )
              .first,
        );
        expect(
          (idleEditorBox.decoration! as BoxDecoration).border,
          Border.all(color: _kCellBorder, width: 1.0),
        );
        final carriedEditorBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.text('倍速'),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.decoration is BoxDecoration,
                ),
              )
              .first,
        );
        final carriedDec = carriedEditorBox.decoration! as BoxDecoration;
        expect(carriedDec.color, _kAmber);
        expect(
          carriedDec.border,
          Border.all(color: Colors.white, width: 2.0),
        );

        // Quick cell: 36x36, radius 4.
        final quickBox = tester.widget<Container>(
          find
              .ancestor(
                of: find.byIcon(Icons.fullscreen_rounded),
                matching: find.byWidgetPredicate(
                  (w) => w is Container && w.decoration is BoxDecoration,
                ),
              )
              .first,
        );
        expect(
          tester.getSize(
            find
                .ancestor(
                  of: find.byIcon(Icons.fullscreen_rounded),
                  matching: find.byType(Container),
                )
                .first,
          ),
          const Size(36, 36),
        );
        expect(
          (quickBox.decoration! as BoxDecoration).borderRadius,
          BorderRadius.circular(4),
        );

        // 2. Editor panel (#0D1017) & Reset dialog (#0D1017, radius 8, #273042 border).
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => style.buildEditorPanel(
                context,
                colors,
                child: style.buildResetDialog(
                  context,
                  colors,
                  title: '恢复默认按钮？',
                  message: '确认恢复默认配置。',
                  actions: const [],
                ),
              ),
            ),
          ),
        );
        final editorMat = tester.widget<Material>(
          find.byKey(TvPlayerHud.editorKey),
        );
        expect(editorMat.color, _kDeck);
        final dialog = tester.widget<Dialog>(find.byType(Dialog));
        expect(dialog.backgroundColor, _kDeck);
        expect(
          dialog.shape,
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: _kCellBorder, width: 1.0),
          ),
        );
      },
    );

    testWidgets(
      'open seek omits 1x14 divider when delta is zero',
      (WidgetTester tester) async {
        const colors = TvHudColors(
          primary: _kAmber,
          onPrimary: _kOnAmber,
          primaryContainer: Color(0xFF574419),
          onPrimaryContainer: Color(0xFFFFE4A5),
          surface: _kDeck,
          onSurface: Colors.white,
          onSurfaceMuted: _kMuted,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: Builder(
                  builder: (context) => TvHudStyle.timeline.buildTimeBar(
                    context,
                    colors,
                    const TvHudBarLook(
                      position: 120,
                      duration: 600,
                      buffered: 240,
                      isPlaying: true,
                      focused: true,
                      seek: TvHudSeekState(
                        target: Duration(seconds: 120),
                        duration: Duration(seconds: 600),
                        forward: true,
                        text: '02:00 / 10:00',
                        delta: Duration.zero,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final flag = find.byKey(TvPlayerHud.seekPreviewKey);
        expect(flag, findsOneWidget);
        expect(
          find.descendant(
            of: flag,
            matching: find.byWidgetPredicate(
              (w) => w is SizedBox && w.width == 1 && w.height == 14,
            ),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'all 3 播控配色 modes keep dark deck chassis fixed while routing accents, with zero overflow at 1.6x',
      (WidgetTester tester) async {
        for (final TvHudColorMode mode in TvHudColorMode.values) {
          await GStorage.setting.put(TvHudColorResolver.modeKey, mode.id);
          if (mode == TvHudColorMode.customList) {
            await GStorage.setting.put(TvHudColorResolver.customColorKey, 2);
          }
          TvHudColorResolver.resetCacheForTesting();

          await _pumpTimelineHud(
            tester,
            textScale: 1.6,
            // Even when app theme is light, followAppTheme stays dark.
            theme: ThemeData.light(useMaterial3: true),
          );
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          // Deck background stays #0D1017 and idle cells stay #151A25 across all modes.
          final bottomCells = find.descendant(
            of: find.byKey(TvPlayerHud.bottomGroupKey),
            matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration,
            ),
          );
          final firstCellDec =
              tester.widget<Container>(bottomCells.first).decoration!
                  as BoxDecoration;
          expect(firstCellDec.color, _kCell, reason: 'mode=${mode.id}');
          expect(
            firstCellDec.border,
            Border.all(color: _kCellBorder, width: 1.0),
            reason: 'mode=${mode.id}',
          );

          // Open ⋮ menu at 1.6x text scale to verify zero overflow, then close it.
          await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
          await tester.pumpAndSettle();
          expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'mode=${mode.id}');
          await _press(tester, LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      },
    );
  });
}
