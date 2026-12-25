// The player's zoom once it has ended (docs/tv/PLAN.md, M27.22's F11): what
// still ran then, and a touch or a pinch after it, on upstream's own player
// view. How it ends, with fullscreen and in 画中画, is M20.13's group in
// `tv_exo_player_test.dart`.
import 'package:PiliPlus/common/widgets/gesture/mouse_interactive_viewer.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

/// What the player view asks of its controller for a live room, whose view has
/// the fewest parts beside the video and the zoom.
class _Pl extends Fake implements PlPlayerController {
  _Pl(this.videoPlayerController);

  @override
  final TvExoPlayer videoPlayerController;
  @override
  VideoController get videoController => videoPlayerController.videoController;
  @override
  final RxBool isFullScreen = true.obs;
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Finder restore = find.text('还原屏幕');

  /// On the page, under the small player: the comments, say.
  const Offset page = Offset(700, 400);

  setUp(() => TvPlatform.setTvModeForTesting(false));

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

  double scaleOf(WidgetTester tester) => zoomOf(tester).getMaxScaleOnAxis();

  /// Upstream's player view over ExoPlayer, in fullscreen, or in the small
  /// player's box as its page lays it out.
  Future<_Pl> pumpView(WidgetTester tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(TvExoPlayer.channel, (_) async => null);
    addTearDown(
      () => messenger.setMockMethodCallHandler(TvExoPlayer.channel, null),
    );
    final exo = await TvExoPlayer.create(isLive: () => true);
    addTearDown(exo.dispose);
    tester.view
      ..physicalSize = const Size(960, 540)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pl = _Pl(exo);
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
    return pl;
  }

  /// Two fingers down on the video. They stay down.
  Future<(TestGesture, TestGesture)> down(WidgetTester tester) async {
    final center = tester.getCenter(find.byType(PLVideoPlayer));
    return (
      await tester.startGesture(center + const Offset(20, 0)),
      await tester.startGesture(center + const Offset(120, 0)),
    );
  }

  /// Moves them apart, 8 px and a frame at a time.
  Future<void> apart(
    WidgetTester tester,
    (TestGesture, TestGesture) fingers,
  ) async {
    for (var i = 1; i <= 5; i++) {
      final at = Duration(milliseconds: 16 * i);
      await fingers.$1.moveBy(const Offset(-4, 0), timeStamp: at);
      await fingers.$2.moveBy(const Offset(4, 0), timeStamp: at);
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Zooms in, and lets go after holding still, so that no fling follows.
  Future<void> zoomIn(WidgetTester tester) async {
    final fingers = await down(tester);
    await apart(tester, fingers);
    await tester.pump(const Duration(milliseconds: 200));
    await fingers.$1.up();
    await fingers.$2.up();
    await tester.pump(const Duration(seconds: 1));
    expect(scaleOf(tester), greaterThan(1.2));
    expect(restore, findsOneWidget);
  }

  /// Taps 还原屏幕 and stops in the middle of its animation.
  Future<void> animate(WidgetTester tester) async {
    await zoomIn(tester);
    await tester.tap(restore);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(zoomOf(tester), isNot(Matrix4.identity()));
  }

  /// Lets go of a pinch while the fingers move, and stops in its fling.
  Future<void> fling(WidgetTester tester) async {
    final fingers = await down(tester);
    await apart(tester, fingers);
    await fingers.$1.up();
    await fingers.$2.up();
    await tester.pump();
    final double released = scaleOf(tester);
    await tester.pump(const Duration(milliseconds: 32));
    expect(scaleOf(tester), greaterThan(released));
  }

  /// The small player shows the whole picture for [frames], and no 还原屏幕.
  Future<void> staysWhole(WidgetTester tester, {int frames = 40}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(zoomOf(tester), Matrix4.identity(), reason: 'frame $i');
      expect(restore, findsNothing, reason: 'frame $i');
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  for (final (String what, Future<void> Function(WidgetTester) start) in [
    ('还原屏幕\'s animation', animate),
    ('a pinch\'s fling', fling),
  ]) {
    testWidgets('$what from fullscreen brings no zoom back at a touch: a tap '
        'on the page or on the player, or a finger that stays', (tester) async {
      for (final (Offset at, bool stays) in const [
        (page, false),
        (Offset(240, 135), false),
        (Offset(240, 135), true),
      ]) {
        final pl = await pumpView(tester);
        await start(tester);
        pl.isFullScreen.value = false;
        await staysWhole(tester, frames: 1);

        final finger = await tester.startGesture(at);
        if (!stays) await finger.up();
        await staysWhole(tester);
        if (stays) await finger.up();

        // The user's own pinch zooms, with its button.
        await zoomIn(tester);
        await close(tester);
      }
    });

    testWidgets('a pinch zooms the small player at once, with $what still '
        'going when it left fullscreen', (tester) async {
      final pl = await pumpView(tester);
      await start(tester);
      pl.isFullScreen.value = false;
      await staysWhole(tester, frames: 1);

      final fingers = await down(tester);
      await staysWhole(tester, frames: 1);
      await apart(tester, fingers);
      // 100 px apart, and then 140.
      await tester.pump(const Duration(milliseconds: 300));
      await fingers.$1.moveBy(const Offset(-1, 0));
      await tester.pump();
      expect(scaleOf(tester), closeTo(1.41, 0.02));
      expect(restore, findsOneWidget);
      await fingers.$1.up();
      await fingers.$2.up();
      await close(tester);
    });
  }

  testWidgets('a pinch on the small player flings as before', (tester) async {
    final pl = await pumpView(tester);
    await fling(tester);
    pl.isFullScreen.value = false;
    await staysWhole(tester);
    await fling(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(scaleOf(tester), greaterThan(1.4));
    expect(restore, findsOneWidget);

    // And 还原屏幕 takes it back, in steps.
    await tester.tap(restore);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(scaleOf(tester), inExclusiveRange(1, 1.4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(zoomOf(tester), Matrix4.identity());
    await close(tester);
  });

  testWidgets('a trackpad\'s pinch or a mouse\'s zooms the small player too', (
    tester,
  ) async {
    for (final trackpad in [true, false]) {
      final pl = await pumpView(tester);
      await zoomIn(tester);
      pl.isFullScreen.value = false;
      await staysWhole(tester, frames: 1);
      const at = Offset(240, 135);
      if (trackpad) {
        final pad = await tester.createGesture(
          kind: PointerDeviceKind.trackpad,
        );
        await pad.panZoomStart(at);
        await pad.panZoomUpdate(at, scale: 1.2);
        await pad.panZoomUpdate(at, scale: 1.5);
        await tester.pump(const Duration(milliseconds: 300));
        await pad.panZoomEnd();
      } else {
        await tester.sendEventToBinding(
          const PointerScaleEvent(position: at, scale: 1.5),
        );
      }
      await tester.pump();
      expect(scaleOf(tester), closeTo(1.5, 0.01), reason: '$trackpad');
      expect(restore, findsOneWidget);
      await close(tester);
    }
  });

  testWidgets('fullscreen left again under two fingers takes their pinch with '
      'it, after a tap in between', (tester) async {
    final pl = await pumpView(tester);
    await zoomIn(tester);
    pl.isFullScreen.value = false;
    await staysWhole(tester, frames: 1);
    await tester.tapAt(page);
    pl.isFullScreen.value = true;
    await tester.pump();

    final fingers = await down(tester);
    pl.isFullScreen.value = false;
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await fingers.$1.moveBy(const Offset(-4, 0));
      await fingers.$2.moveBy(const Offset(4, 0));
      await staysWhole(tester, frames: 1);
    }
    await fingers.$1.up();
    await fingers.$2.up();
    await staysWhole(tester);
    await close(tester);
  });
}
