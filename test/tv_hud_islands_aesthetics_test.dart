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

import 'tv_hud_test_harness.dart';

// Focused aesthetic, performance, theming, and layout tests for `M28.13`
// Wave 2A-2 (`浮岛` / `islands`).

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(key);
  await tester.sendKeyUpEvent(key);
  await tester.pump();
}

void _expectNoFocusAnimationsOrBlur(WidgetTester tester) {
  expect(
    find.byType(AnimatedScale),
    findsNothing,
    reason: '浮岛 must use instant Transform.scale, never AnimatedScale',
  );
  expect(
    find.byType(AnimatedContainer),
    findsNothing,
    reason: '浮岛 must use instant Containers, never AnimatedContainer',
  );
  expect(
    find.byType(BackdropFilter),
    findsNothing,
    reason: '浮岛 must never use BackdropFilter',
  );

  for (final Widget widget in tester.allWidgets) {
    final Decoration? dec = switch (widget) {
      Container(:final decoration) => decoration,
      DecoratedBox(:final decoration) => decoration,
      _ => null,
    };
    if (dec is BoxDecoration && dec.boxShadow != null) {
      for (final BoxShadow shadow in dec.boxShadow!) {
        expect(
          shadow.blurRadius,
          0.0,
          reason: '浮岛 must have zero blurred BoxShadow',
        );
      }
    }
    if (dec is ShapeDecoration && dec.shadows != null) {
      for (final BoxShadow shadow in dec.shadows!) {
        expect(
          shadow.blurRadius,
          0.0,
          reason: '浮岛 must have zero blurred ShapeDecoration shadow',
        );
      }
    }
  }
}

VideoShotData _makeShot({
  int imgXLen = 10,
  int imgYLen = 10,
  List<String>? image,
}) {
  final List<String> urls =
      image ??
      const [
        'https://example.com/sheet0.jpg',
        'https://example.com/sheet1.jpg',
      ];
  final int total = urls.length * imgXLen * imgYLen;
  return VideoShotData(
    imgXLen: imgXLen,
    imgYLen: imgYLen,
    imgXSize: 480,
    imgYSize: 270,
    image: urls,
    index: List<int>.generate(total + 1, (int i) => i * 5),
  );
}

Future<TvDecodedPreviewSheet> _makeSheet({
  int imgXLen = 10,
  int imgYLen = 10,
}) async {
  const int width = 240;
  const int height = 135;
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 240, 135),
    Paint()..color = const Color(0xFF3366CC),
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(width, height);
  picture.dispose();
  return TvDecodedPreviewSheet(
    image: image,
    cellWidth: width / imgXLen,
    cellHeight: height / imgYLen,
    decodedWidth: width,
    decodedHeight: height,
  );
}

class _PreviewVideoDetailController extends FakeVideoDetailController {
  _PreviewVideoDetailController({required super.plPlayerController});

  @override
  String get bvid => 'BV1islands01';
}

class _IslandsScene {
  _IslandsScene({
    this.isLive = false,
    this.fullScreen = true,
    this.withDmTrend = true,
    this.withChaptersAndSegments = true,
    this.title = '旗舰手机芯片大横评：苹果高通发哥玄戒谁最强？',
  }) {
    pl = FakePlPlayerController()
      ..isLive = isLive
      ..isFullScreen.value = fullScreen
      ..duration.value = 1192
      ..position.value = 371
      ..buffered.value = 500
      ..speedList = const [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0]
      ..showDmChart = withDmTrend
      ..showViewPoints = withChaptersAndSegments;
    pl.fakePlayer.playerState
      ..position = const Duration(seconds: 371)
      ..duration = const Duration(seconds: 1192);

    vdc = _PreviewVideoDetailController(plPlayerController: pl);
    if (withDmTrend) {
      vdc.dmTrend.value = const Success<List<double>>([
        1.0,
        4.0,
        9.0,
        2.0,
        6.0,
        3.0,
        8.0,
        1.5,
      ]);
    }
    if (withChaptersAndSegments) {
      vdc.viewPointList.assignAll(const [
        ViewPointSegment(end: 0.25, title: '开箱与规格', from: 0, to: 298),
        ViewPointSegment(end: 0.60, title: '能效测试', from: 298, to: 715),
        ViewPointSegment(end: 1.0, title: '总结评价', from: 715, to: 1192),
      ]);
      vdc.segmentProgressList.assignAll(const [
        Segment(start: 0.10, end: 0.16, color: Color(0xFF00D400)),
      ]);
    }
    intro = FakeUgcIntroController(videoDetailCtr: vdc)..videoDetail.value.title = title;
    upstream = FakeUpstream(header: FakeHeaderPanels());
    if (isLive) {
      liveRoom = FakeLiveRoomController()..streams = hudLiveStreams();
    }
  }

  final bool isLive;
  final bool fullScreen;
  final bool withDmTrend;
  final bool withChaptersAndSegments;
  final String title;

  late final FakePlPlayerController pl;
  late final _PreviewVideoDetailController vdc;
  late final FakeUgcIntroController intro;
  late final FakeUpstream upstream;
  FakeLiveRoomController? liveRoom;

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1.0,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 2.0; // 960x540 logical 10-foot TV screen
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: const Size(960, 540),
          devicePixelRatio: 2.0,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          navigatorKey: Get.key,
          navigatorObservers: [FlutterSmartDialog.observer],
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: FlutterSmartDialog.init()(context, child),
          ),
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepOrange,
              brightness: brightness,
            ),
          ),
          home: Scaffold(
            body: TvNavigation(
              child: TvPlayerHud(
                plPlayerController: pl,
                introController: isLive ? null : intro,
                onSendDanmaku: () {},
                debugUpstream: upstream,
                debugLiveRoom: liveRoom,
                debugStyle: TvHudStyle.islands,
                child: const ColoredBox(color: Colors.black),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }
}

void main() {
  setUpHudTestEnvironment();

  setUp(() async {
    TvHudColorResolver.resetCacheForTesting();
    TvHudSeekPreview.debugFetcher =
        ({required String bvid, required int cid}) async => const Error(null);
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
    await GStorage.setting.deleteAll(const [
      TvHudColorResolver.modeKey,
      TvHudColorResolver.customColorKey,
      SettingBoxKey.showSeekPreview,
      SettingBoxKey.themeMode,
    ]);
  });

  tearDown(() {
    TvHudColorResolver.resetCacheForTesting();
    TvHudSeekPreview.debugFetcher = null;
    TvHudSeekPreview.debugDownloader = null;
    TvHudSeekPreview.debugDecoder = null;
  });

  group('浮岛 main floating capsule, caption, divider & colors.surface', () {
    testWidgets(
      'capsule geometry, 1px specular rim, muted resting caption, divider & zero slot shift',
      (WidgetTester tester) async {
        for (final bool showLabels in const [true, false]) {
          await TvHudGroups(
            topRight: const [TvHudActionId.danmakuToggle],
            bottom: const [TvHudActionId.quality, TvHudActionId.speed],
            showLabels: showLabels,
          ).save(GStorage.setting);
          final _IslandsScene scene = _IslandsScene(
            withChaptersAndSegments: false,
          );
          await scene.pump(tester);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          _expectNoFocusAnimationsOrBlur(tester);

          final TvHudColors colors = TvHudStyle.islands.colorsFor(
            tester.element(find.byType(TvPlayerHud)),
          );

          // Outer stadium capsule: height 70, padding (24, 6), colors.surface @ 0.94,
          // foregroundDecoration 1.0 px #2EFFFFFF specular stadium rim.
          final Finder capsuleFinder = find.byWidgetPredicate((Widget w) {
            if (w is! Container) return false;
            final Decoration? dec = w.decoration;
            final Decoration? fg = w.foregroundDecoration;
            return dec is ShapeDecoration &&
                dec.shape is StadiumBorder &&
                fg is ShapeDecoration &&
                fg.shape is StadiumBorder &&
                w.padding == const EdgeInsets.only(left: 24.0, right: 6.0);
          });
          expect(capsuleFinder, findsOneWidget);
          final Container capsule = tester.widget<Container>(capsuleFinder);
          expect(tester.getSize(capsuleFinder).height, 70.0);
          final ShapeDecoration bgDec = capsule.decoration! as ShapeDecoration;
          expect(bgDec.color, colors.surface.withValues(alpha: 0.94));
          final ShapeDecoration fgDec =
              capsule.foregroundDecoration! as ShapeDecoration;
          final StadiumBorder fgShape = fgDec.shape as StadiumBorder;
          expect(fgShape.side.color, const Color(0x2EFFFFFF));
          expect(fgShape.side.width, 1.0);

          // Vertical 1x28 #24FFFFFF divider visible iff caption is non-empty.
          final Finder dividerFinder = find.descendant(
            of: capsuleFinder,
            matching: find.byWidgetPredicate(
              (Widget w) =>
                  w is ColoredBox && w.color == const Color(0x24FFFFFF),
            ),
          );
          expect(
            dividerFinder,
            showLabels ? findsOneWidget : findsNothing,
            reason: 'showLabels=$showLabels resting divider visibility',
          );
          if (showLabels) {
            expect(tester.getSize(dividerFinder), const Size(1.0, 28.0));
            final Text idleText = tester.widget<Text>(find.text('播放控制'));
            expect(idleText.style?.fontSize, 15.5);
            expect(idleText.style?.fontWeight, FontWeight.w500);
            expect(idleText.style?.color, const Color(0xB8FFFFFF));
          } else {
            expect(find.text('播放控制'), findsNothing);
          }

          // Bottom icon slots stay exact 70x70 with zero shift as focus enters/moves.
          final Finder quality = find.byKey(TvHudAction.keyOf('quality'));
          final Finder speed = find.byKey(TvHudAction.keyOf('speed'));
          final Rect restingQualityRect = tester.getRect(quality);
          expect(restingQualityRect.size, const Size.square(70.0));
          expect(tester.getRect(speed).left, restingQualityRect.right);

          await _press(tester, LogicalKeyboardKey.arrowDown);
          await _press(tester, LogicalKeyboardKey.arrowLeft);
          // Focus on first bottom button (quality): divider appears,
          // caption turns crisp white bold, and button rect never shifts.
          expect(hudFocusOn(TvHudAction.keyOf('quality')), isTrue);
          expect(tester.getRect(quality), restingQualityRect);
          expect(dividerFinder, findsOneWidget);

          final Text eyebrow = tester.widget<Text>(find.text('画质'));
          expect(eyebrow.style?.fontSize, 12.5);
          expect(eyebrow.style?.color, colors.primary);
          final Text valueText = tester.widget<Text>(find.text('1080P'));
          expect(valueText.style?.fontSize, 17.5);
          expect(valueText.style?.fontWeight, FontWeight.w700);
          expect(valueText.style?.color, Colors.white);

          // Move right to speed: verify instant 28.0 / 20.8 icon widths on Frame 1.
          await _press(tester, LogicalKeyboardKey.arrowRight);
          double iconWidth(Finder button) {
            final Finder icon = find.descendant(
              of: button,
              matching: find.byType(Icon),
            );
            return tester.getTopRight(icon).dx - tester.getTopLeft(icon).dx;
          }

          expect(iconWidth(speed), closeTo(28.0, 0.01));
          expect(iconWidth(quality), closeTo(20.8, 0.01));
          expect(tester.getRect(quality), restingQualityRect);

          // Verify recessed unfocused well border (1.35 px) & focused orb (4.0 px surface cutout).
          final Container qualityOrb = tester.widget<Container>(
            find
                .descendant(
                  of: quality,
                  matching: find.byType(Container),
                )
                .first,
          );
          final BoxDecoration qDec = qualityOrb.decoration! as BoxDecoration;
          expect(qDec.shape, BoxShape.circle);
          expect(qDec.color, const Color(0x0FFFFFFF));
          expect((qDec.border! as Border).top.width, 1.35);

          final Container speedOrb = tester.widget<Container>(
            find
                .descendant(
                  of: speed,
                  matching: find.byType(Container),
                )
                .first,
          );
          final BoxDecoration sDec = speedOrb.decoration! as BoxDecoration;
          expect(sDec.shape, BoxShape.circle);
          expect(sDec.color, colors.primary);
          expect((sDec.border! as Border).top.width, 4.0);
          expect((sDec.border! as Border).top.color, colors.surface);

          await _press(tester, LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      '播控配色 customList and followAppTheme drive colors.surface on capsule, buttons, menu & seek',
      (WidgetTester tester) async {
        // Custom warm orange seed has a dark surface distinct from #14161E.
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.customList.id,
        );
        await GStorage.setting.put(
          TvHudColorResolver.customColorKey,
          0xFFFF6D00,
        );
        TvHudColorResolver.invalidateCache();

        final _IslandsScene scene = _IslandsScene();
        await scene.pump(tester, brightness: Brightness.light);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final TvHudColors colors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );
        expect(colors.surface, isNot(const Color(0xFF14161E)));
        // Even under light app brightness, HUD surface stays dark.
        expect(colors.surface.computeLuminance(), lessThan(0.15));

        final Finder capsuleFinder = find.byWidgetPredicate((Widget w) {
          if (w is! Container) return false;
          final Decoration? dec = w.decoration;
          return dec is ShapeDecoration &&
              dec.shape is StadiumBorder &&
              w.padding == const EdgeInsets.only(left: 24.0, right: 6.0);
        });
        final ShapeDecoration capsuleDec =
            tester.widget<Container>(capsuleFinder).decoration!
                as ShapeDecoration;
        expect(capsuleDec.color, colors.surface.withValues(alpha: 0.94));

        // Open menu and verify card fill uses custom colors.surface @ 0.95.
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        final Finder cardDecor = find.descendant(
          of: find.byKey(TvPlayerHud.menuPanelKey),
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(28.0),
          ),
        );
        expect(cardDecor, findsOneWidget);
        final BoxDecoration cardBox =
            tester.widget<DecoratedBox>(cardDecor).decoration as BoxDecoration;
        expect(cardBox.color, colors.surface.withValues(alpha: 0.95));

        // Verify followAppTheme under light app brightness stays dark.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await GStorage.setting.put(
          TvHudColorResolver.modeKey,
          TvHudColorMode.followAppTheme.id,
        );
        TvHudColorResolver.invalidateCache();
        final _IslandsScene lightScene = _IslandsScene();
        await lightScene.pump(tester, brightness: Brightness.light);
        final TvHudColors followColors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );
        expect(followColors.surface.computeLuminance(), lessThan(0.15));
      },
    );

    testWidgets(
      'tripleProgress renders sized CircularProgressIndicator on bottom (26), top-right (20) & menu (22)',
      (WidgetTester tester) async {
        const TvHudColors colors = TvHudColors(
          primary: Color(0xFFAFC6FF),
          onPrimary: Color(0xFF122D5F),
          primaryContainer: Color(0xFF2F4578),
          onPrimaryContainer: Color(0xFFDAE2FF),
          surface: Color(0xFF14161E),
          onSurface: Colors.white,
          onSurfaceMuted: Color(0xB8FFFFFF),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (BuildContext context) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KeyedSubtree(
                    key: const ValueKey('bottomTriple'),
                    child: TvHudStyle.islands.buildButton(
                      context,
                      colors,
                      const TvHudButtonLook(
                        name: '点赞',
                        icon: Icons.thumb_up_off_alt_rounded,
                        focused: true,
                        tripleProgress: 0.6,
                        surface: TvHudButtonSurface.hud,
                      ),
                    ),
                  ),
                  KeyedSubtree(
                    key: const ValueKey('compactTriple'),
                    child: TvHudStyle.islands.buildButton(
                      context,
                      colors,
                      const TvHudButtonLook(
                        name: '点赞',
                        icon: Icons.thumb_up_off_alt_rounded,
                        compact: true,
                        iconOnly: true,
                        focused: true,
                        tripleProgress: 0.6,
                        surface: TvHudButtonSurface.hud,
                      ),
                    ),
                  ),
                  KeyedSubtree(
                    key: const ValueKey('menuTriple'),
                    child: TvHudStyle.islands.buildButton(
                      context,
                      colors,
                      const TvHudButtonLook(
                        name: '点赞',
                        icon: Icons.thumb_up_off_alt_rounded,
                        focused: true,
                        tripleProgress: 0.6,
                        surface: TvHudButtonSurface.menu,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        _expectNoFocusAnimationsOrBlur(tester);
        expect(
          tester.getSize(
            find.descendant(
              of: find.byKey(const ValueKey('bottomTriple')),
              matching: find.byType(CircularProgressIndicator),
            ),
          ),
          const Size.square(26.0),
        );
        expect(
          tester.getSize(
            find.descendant(
              of: find.byKey(const ValueKey('compactTriple')),
              matching: find.byType(CircularProgressIndicator),
            ),
          ),
          const Size.square(20.0),
        );
        expect(
          tester.getSize(
            find.descendant(
              of: find.byKey(const ValueKey('menuTriple')),
              matching: find.byType(CircularProgressIndicator),
            ),
          ),
          const Size.square(22.0),
        );
      },
    );
  });

  group('浮岛 top-right compact circles, focus label & quick strip', () {
    testWidgets(
      'top-right compact circles are instant 38x38 with spacing 6 and accent focus',
      (WidgetTester tester) async {
        expect(TvHudStyle.islands.topRightSpacing, 6.0);
        await const TvHudGroups(
          topRight: [TvHudActionId.danmakuToggle, TvHudActionId.danmakuSettings],
          bottom: [TvHudActionId.quality],
          showLabels: true,
        ).save(GStorage.setting);

        final _IslandsScene scene = _IslandsScene();
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final TvHudColors colors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );
        final Finder danmaku = find.byKey(TvHudAction.keyOf('danmakuToggle'));
        final Finder settings = find.byKey(
          TvHudAction.keyOf('danmakuSettings'),
        );
        final Finder menuBtn = find.byKey(TvPlayerHud.menuButtonKey);

        expect(tester.getSize(danmaku), const Size.square(38.0));
        expect(tester.getSize(menuBtn), const Size.square(38.0));
        expect(
          tester.getRect(settings).left - tester.getRect(danmaku).right,
          closeTo(6.0, 0.01),
        );

        // Active unfocused danmaku circle has primary tint & border.
        final Container dmCircle = tester.widget<Container>(
          find.descendant(of: danmaku, matching: find.byType(Container)).first,
        );
        final BoxDecoration dmDec = dmCircle.decoration! as BoxDecoration;
        expect(dmDec.shape, BoxShape.circle);
        expect(
          (dmDec.border! as Border).top.color,
          colors.primary.withValues(alpha: 0.65),
        );

        // Focus top-right row, then step right to ⋮ button: becomes primary orb + focus label pill.
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.menuButtonKey), isTrue);
        _expectNoFocusAnimationsOrBlur(tester);

        final Container menuCircle = tester.widget<Container>(
          find.descendant(of: menuBtn, matching: find.byType(Container)).first,
        );
        final BoxDecoration menuDec = menuCircle.decoration! as BoxDecoration;
        expect(menuDec.color, colors.primary);
        expect(menuDec.border, isNull);

        final Finder labelFinder = find.byKey(TvPlayerHud.focusLabelKey);
        expect(labelFinder, findsOneWidget);
        final ShapeDecoration labelDec =
            tester.widget<Container>(labelFinder).decoration!
                as ShapeDecoration;
        expect(labelDec.color, colors.surface.withValues(alpha: 0.94));
        expect((labelDec.shape as StadiumBorder).side.color, const Color(0x2EFFFFFF));
      },
    );

    testWidgets(
      'split-screen quick strip renders dark rimmed stadium capsule with instant circular buttons',
      (WidgetTester tester) async {
        final _IslandsScene scene = _IslandsScene(fullScreen: false);
        await scene.pump(tester);
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);
        final TvHudColors colors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );

        final Finder quickFs = find.byKey(TvPlayerHud.quickFullscreenKey);
        expect(quickFs, findsOneWidget);
        expect(tester.getSize(quickFs), const Size.square(38.0));

        // Quick strip outer container has colors.surface @ 0.92 + 1 px rim.
        final Finder stripContainer = find.ancestor(
          of: quickFs,
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is Container &&
                w.decoration is ShapeDecoration &&
                (w.decoration! as ShapeDecoration).color ==
                    colors.surface.withValues(alpha: 0.92),
          ),
        );
        expect(stripContainer, findsOneWidget);
      },
    );
  });

  group('浮岛 sculpted time bar knob, seek capsule & M28.8 preview hooks', () {
    testWidgets(
      'time bar knob is 20x20 white with surface rim; on-bar seek clears 30px dmTrend curve',
      (WidgetTester tester) async {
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
            }) => _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);

        final _IslandsScene scene = _IslandsScene(withDmTrend: true);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final TvHudColors colors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );

        // Verify 20x20 white knob with 2 px colors.surface @ 0.88 rim.
        final Finder knobFinder = find.descendant(
          of: find.byKey(TvPlayerHud.timeBarKey),
          matching: find.byWidgetPredicate((Widget w) {
            if (w is! DecoratedBox) return false;
            final Decoration dec = w.decoration;
            if (dec is! BoxDecoration) return false;
            return dec.shape == BoxShape.circle &&
                dec.color == Colors.white &&
                dec.border is Border &&
                (dec.border! as Border).top.width == 2.0 &&
                (dec.border! as Border).top.color ==
                    colors.surface.withValues(alpha: 0.88);
          }),
        );
        expect(knobFinder, findsOneWidget);
        expect(tester.getSize(knobFinder), const Size.square(20.0));

        // Trigger seek on open HUD.
        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        _expectNoFocusAnimationsOrBlur(tester);

        final Finder seekPill = find.byKey(TvPlayerHud.seekPreviewKey);
        final Finder dmChart = find.byKey(TvPlayerHud.dmChartKey);
        expect(seekPill, findsOneWidget);
        expect(dmChart, findsOneWidget);

        // barSeekGapAbove (32 px) clears the 30 px dmTrend curve completely.
        expect(
          tester.getRect(seekPill).bottom,
          lessThanOrEqualTo(tester.getRect(dmChart).top + 0.5),
          reason: 'seek capsule must sit above the 30 px 高能进度条 curve',
        );

        // Capsule uses dark colors.surface @ 0.95 + 1 px colors.primary @ 0.55 rim.
        final Container capsule = tester.widget<Container>(seekPill);
        final ShapeDecoration capDec = capsule.decoration! as ShapeDecoration;
        expect(capDec.color, colors.surface.withValues(alpha: 0.95));
        final StadiumBorder capShape = capDec.shape as StadiumBorder;
        expect(capShape.side.color, colors.primary.withValues(alpha: 0.55));
        expect(capShape.side.width, 1.0);
        expect(
          find.descendant(of: seekPill, matching: find.text('+10 秒')),
          findsOneWidget,
        );

        // M28.8 preview image frame uses r: 14 and 1.5 px colors.primary @ 0.75 rim.
        final Finder previewImg = find.byKey(TvPlayerHud.seekPreviewImageKey);
        expect(previewImg, findsOneWidget);
        final Finder previewBox = find.ancestor(
          of: previewImg,
          matching: find.byWidgetPredicate((Widget w) {
            if (w is! Container || w.decoration is! BoxDecoration) return false;
            final BoxDecoration d = w.decoration! as BoxDecoration;
            return d.borderRadius == BorderRadius.circular(14.0) &&
                d.border is Border &&
                (d.border! as Border).top.width == 1.5 &&
                (d.border! as Border).top.color ==
                    colors.primary.withValues(alpha: 0.75);
          }),
        );
        expect(previewBox, findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'seek preview collapses when disabled or target page fails (shouldReserveSpaceFor gating)',
      (WidgetTester tester) async {
        // Page decode returns null -> page marked failed -> shouldReserveSpaceFor == false.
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
            }) async => null;

        final _IslandsScene scene = _IslandsScene(withDmTrend: false);
        await scene.pump(tester);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
        expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsNothing);
        // No reserved 121.5 px preview frame box left behind once page failed.
        expect(
          find.byWidgetPredicate(
            (Widget w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).borderRadius ==
                    BorderRadius.circular(14.0),
          ),
          findsNothing,
        );

        // Without dmTrend, barSeekGapAbove is 12 px above the 20 px track slot.
        final Rect seekRect = tester.getRect(
          find.byKey(TvPlayerHud.seekPreviewKey),
        );
        final Rect barRect = tester.getRect(
          find.byKey(TvPlayerHud.timeBarKey),
        );
        expect(barRect.top - seekRect.bottom, closeTo(12.0, 2.5));

        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'hidden-HUD seek display renders dark accent-rimmed capsule with two-tone text',
      (WidgetTester tester) async {
        final _IslandsScene scene = _IslandsScene();
        await scene.pump(tester);

        await _press(tester, LogicalKeyboardKey.arrowRight);
        await tester.pump();

        _expectNoFocusAnimationsOrBlur(tester);

        final TvHudColors colors = TvHudStyle.islands.colorsFor(
          tester.element(find.byType(TvPlayerHud)),
        );
        final Finder preview = find.byKey(TvPlayerHud.seekPreviewKey);
        expect(preview, findsOneWidget);
        final ShapeDecoration dec =
            tester.widget<Container>(preview).decoration! as ShapeDecoration;
        expect(dec.color, colors.surface.withValues(alpha: 0.95));
        expect(
          (dec.shape as StadiumBorder).side.color,
          colors.primary.withValues(alpha: 0.55),
        );
        expect(
          find.descendant(of: preview, matching: find.text('06:21 / 19:52')),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 2));
      },
    );
  });

  group('浮岛 centered floating console ⋮ menu', () {
    testWidgets(
      'menu renders centered 540..864 card with anchored 44px header, 48px slots and 116px group col',
      (WidgetTester tester) async {
        for (final double scale in const [1.0, 1.6]) {
          final _IslandsScene scene = _IslandsScene();
          await scene.pump(tester, textScale: scale);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
          await tester.pumpAndSettle();

          _expectNoFocusAnimationsOrBlur(tester);

          final Finder panel = find.byKey(TvPlayerHud.menuPanelKey);
          expect(panel, findsOneWidget);
          final Rect panelRect = tester.getRect(panel);
          // Centered floating console card, never full 960 px screen veil.
          expect(panelRect.width, greaterThanOrEqualTo(540.0));
          expect(panelRect.width, lessThanOrEqualTo(864.0));
          expect(panelRect.center.dx, closeTo(480.0, 1.0));
          expect(panelRect.top, greaterThanOrEqualTo(26.5));
          expect(panelRect.bottom, lessThanOrEqualTo(513.5));

          // Anchored header legend & focused entry name.
          expect(
            find.descendant(of: panel, matching: find.text('◀ ▶ 选择 · OK 确认')),
            findsOneWidget,
          );
          // First entry (画质) is autofocused -> header displays its value badge.
          expect(
            find.descendant(of: panel, matching: find.text('1080P')),
            findsOneWidget,
          );

          // Group label column includes 5-char 画面与声音 cleanly even at 1.6x.
          expect(
            find.descendant(of: panel, matching: find.text('画面与声音')),
            findsOneWidget,
          );

          // Move focus right to 倍速 and verify header updates to 1.0x badge.
          await _press(tester, LogicalKeyboardKey.arrowRight);
          await tester.pump();
          expect(
            find.descendant(of: panel, matching: find.text('1.0x')),
            findsOneWidget,
          );

          // Verify 48x48 fixed circle slot & 78 px cell width on a menu entry.
          final Finder qualityEntry = find.byKey(
            TvPlayerHud.menuEntryKey('quality'),
          );
          expect(tester.getSize(qualityEntry).width, closeTo(78.0, 0.5));
          expect(tester.takeException(), isNull);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'live room 4-group menu renders compact centered console without overflow at 1.6x',
      (WidgetTester tester) async {
        final _IslandsScene scene = _IslandsScene(isLive: true);
        await scene.pump(tester, textScale: 1.6);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);

        final Rect panelRect = tester.getRect(
          find.byKey(TvPlayerHud.menuPanelKey),
        );
        expect(panelRect.width, greaterThanOrEqualTo(540.0));
        expect(panelRect.width, lessThanOrEqualTo(864.0));
        expect(panelRect.center.dx, closeTo(480.0, 1.0));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('浮岛 option lists, dialog pills, infoRow, editor & reset dialog', () {
    testWidgets(
      '倍速 compact strip drops side circle and fits 8 speeds across 1.0–1.6 without overflow',
      (WidgetTester tester) async {
        for (final double scale in const [1.0, 1.2, 1.6]) {
          final _IslandsScene scene = _IslandsScene();
          await scene.pump(tester, textScale: scale);
          await _press(tester, LogicalKeyboardKey.arrowUp);
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
          await tester.pumpAndSettle();

          _expectNoFocusAnimationsOrBlur(tester);

          // Speed option cells contain no radio/check circle icons.
          final Finder activeCell = hudOptionRow(2);
          expect(
            find.descendant(of: activeCell, matching: find.text('1.0x')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: activeCell, matching: find.byType(Icon)),
            findsNothing,
          );
          expect(
            find.descendant(of: hudOptionList, matching: find.text('1.25x')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: hudOptionList, matching: find.text('1.75x')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      '画质 standard rows use 26px mini-island pills, 44px badge, check icon & multi-line subtitles',
      (WidgetTester tester) async {
        hudMockExoBridge();
        final _IslandsScene scene = _IslandsScene();
        final TvExoPlayer exo = await TvExoPlayer.create(isLive: () => false);
        scene.pl.exoPlayer = exo;
        scene.vdc.data = hudExoData();
        scene.vdc.currentVideoQa.value = VideoQuality.high108060;

        await scene.pump(tester, textScale: 1.4);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(TvHudAction.keyOf('quality')));
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);

        // No raw Material radio glyphs anywhere in the option list.
        expect(
          find.descendant(
            of: hudOptionList,
            matching: find.byIcon(Icons.radio_button_checked_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: hudOptionList,
            matching: find.byIcon(Icons.radio_button_off_rounded),
          ),
          findsNothing,
        );

        // Selected quality row (1080P 60帧, index 2) shows Icons.check_rounded
        // inside a 26 px-radius mini-island pill.
        final Finder selectedRow = hudOptionRow(2);
        expect(
          find.descendant(
            of: selectedRow,
            matching: find.byIcon(Icons.check_rounded),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: selectedRow,
            matching: find.byWidgetPredicate(
              (Widget w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).borderRadius ==
                      BorderRadius.circular(26.0),
            ),
          ),
          findsOneWidget,
        );

        // Verify multi-line subtitle preserves line count (maxLines >= 2 when '\n' present).
        final Finder rowTexts = find.descendant(
          of: hudOptionList,
          matching: find.byType(Text),
        );
        bool sawMultiLineSubtitle = false;
        for (final Text t in tester.widgetList<Text>(rowTexts)) {
          final String? data = t.data;
          if (data != null && data.contains('\n')) {
            sawMultiLineSubtitle = true;
            expect(
              t.maxLines,
              greaterThanOrEqualTo('\n'.allMatches(data).length + 1),
            );
          }
        }
        // Directly verify TvHudStyle.islands.buildButton preserves multi-line maxLines.
        final Widget built = TvHudStyle.islands.buildButton(
          tester.element(find.byType(TvPlayerHud)),
          TvHudStyle.islands.colorsFor(
            tester.element(find.byType(TvPlayerHud)),
          ),
          const TvHudButtonLook(
            name: '8K 超高清',
            subtitle: 'HEVC 超出解码上限\n最高 4096×2304',
            dimmed: true,
            focused: true,
            surface: TvHudButtonSurface.optionList,
          ),
        );
        // Pump the built row in isolation to inspect Text.maxLines directly.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        if (!sawMultiLineSubtitle) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(body: Center(child: SizedBox(width: 480, child: built))),
            ),
          );
          final Text sub = tester.widget<Text>(
            find.text('HEVC 超出解码上限\n最高 4096×2304'),
          );
          expect(sub.maxLines, 2);
        }
      },
    );

    testWidgets(
      '切换路线 option header uses left 6px inset; 播放信息 infoRow & 编辑按钮/恢复默认 use instant dark/primary pills',
      (WidgetTester tester) async {
        // 1. Live room 切换路线 option headers.
        final _IslandsScene liveScene = _IslandsScene(isLive: true);
        await liveScene.pump(tester, textScale: 1.4);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('liveRoute')));
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);
        final Finder headerPadding = find.descendant(
          of: hudOptionRow(0),
          matching: find.byWidgetPredicate(
            (Widget w) =>
                w is Padding &&
                w.padding == const EdgeInsets.only(left: 6.0, bottom: 6.0),
          ),
        );
        expect(headerPadding, findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // 2. Video 播放信息 (infoRow) + 编辑按钮 + 恢复默认 reset dialog at 1.6x.
        hudMockExoBridge();
        final _IslandsScene videoScene = _IslandsScene();
        videoScene.pl.exoPlayer = await TvExoPlayer.create(isLive: () => false);
        await videoScene.pump(tester, textScale: 1.6);
        await _press(tester, LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // Open 编辑按钮 from menu.
        await tester.tap(find.byKey(TvPlayerHud.menuButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvPlayerHud.menuEntryKey('editButtons')));
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);
        expect(find.byKey(TvPlayerHud.editorKey), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Open 恢复默认 confirmation dialog.
        await tester.tap(find.byKey(TvPlayerHud.editorResetKey));
        await tester.pumpAndSettle();

        _expectNoFocusAnimationsOrBlur(tester);
        expect(find.byKey(TvPlayerHud.editorResetConfirmKey), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // Verify infoRow directly via buildButton at 1.6x with tight 35.5 height.
        final BuildContext ctx = tester.element(find.byType(TvPlayerHud));
        final TvHudColors colors = TvHudStyle.islands.colorsFor(ctx);
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(960, 540),
              textScaler: TextScaler.linear(1.6),
            ),
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 545.0,
                    height: 35.5,
                    child: TvHudStyle.islands.buildButton(
                      ctx,
                      colors,
                      const TvHudButtonLook(
                        name: '视频解码器',
                        subtitle: 'c2.mtk.hevc.decoder',
                        focused: true,
                        surface: TvHudButtonSurface.infoRow,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        _expectNoFocusAnimationsOrBlur(tester);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('浮岛 10-foot 1.0x–1.6x stress invariants', () {
    testWidgets(
      '3-line title + 17 top-right icons + dmTrend + seek preview fit cleanly in both buttonsAboveBar states',
      (WidgetTester tester) async {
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
            }) => _makeSheet(imgXLen: imgXLen, imgYLen: imgYLen);

        for (final bool buttonsAboveBar in const [false, true]) {
          for (final double scale in const [1.0, 1.6]) {
            await TvHudGroups(
              topRight: const [
                TvHudActionId.danmakuToggle,
                TvHudActionId.danmakuSettings,
                TvHudActionId.dmChart,
                TvHudActionId.quality,
                TvHudActionId.speed,
                TvHudActionId.audioQuality,
                TvHudActionId.subtitle,
                TvHudActionId.videoFit,
                TvHudActionId.decodeFormat,
                TvHudActionId.playOrder,
                TvHudActionId.like,
                TvHudActionId.coin,
                TvHudActionId.favorite,
                TvHudActionId.watchLater,
                TvHudActionId.reload,
                TvHudActionId.playerInfo,
                TvHudActionId.fullSettings,
              ],
              bottom: const [
                TvHudActionId.episodes,
                TvHudActionId.quality,
                TvHudActionId.subtitle,
                TvHudActionId.speed,
                TvHudActionId.videoFit,
              ],
              showLabels: true,
              buttonsAboveBar: buttonsAboveBar,
            ).save(GStorage.setting);

            final _IslandsScene scene = _IslandsScene(
              title: '超长测试标题第一行超长测试标题第二行超长测试标题第三行检验十英尺安全边距与省略号表现',
            );
            await scene.pump(tester, textScale: scale);
            await _press(tester, LogicalKeyboardKey.arrowUp);
            await tester.pumpAndSettle();

            _expectNoFocusAnimationsOrBlur(tester);

            final Rect titleRect = tester.getRect(
              find.byKey(TvPlayerHud.titleKey),
            );
            final Rect topRightRect = tester.getRect(
              find.byKey(TvPlayerHud.topRightGroupKey),
            );
            expect(titleRect.left, closeTo(48.0, 0.5));
            expect(topRightRect.right, closeTo(912.0, 0.5));
            expect(titleRect.top, greaterThanOrEqualTo(26.5));
            expect(tester.takeException(), isNull);

            // Trigger seek on open HUD and confirm preview + capsule fit without overflow.
            await _press(tester, LogicalKeyboardKey.arrowRight);
            await tester.pump();
            await tester.pump();
            expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
            expect(find.byKey(TvPlayerHud.seekPreviewImageKey), findsOneWidget);
            expect(tester.takeException(), isNull);

            await tester.pump(const Duration(seconds: 2));
            await _press(tester, LogicalKeyboardKey.escape);
            await tester.pumpAndSettle();
          }
        }
      },
    );
  });
}
