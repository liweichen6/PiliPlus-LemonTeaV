// ExoPlayer video layer, stale frame, phone touch words, pinch zoom
// (`M20.7`, `M20.13`), Home backgrounding (`M20.10`), non-wide aspect ratio
// (`M19.1`), and post-dispose view tests (docs/tv/PLAN.md, M27.15).
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/common/widgets/gesture/mouse_interactive_viewer.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_settings.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/plugin/pl_player/view/view.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/tv/tv_player_zoom.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

import 'tv_exo_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpExoTestEnvironment('tv_exo_view_test_');

  group('the video layer (M17.11 review)', () {
    testWidgets('a live room over a video page places the layer, and Back '
        'puts it back at the video page\'s box', (tester) async {
      final rects = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(exoChannel, (call) async {
            if (call.method == 'layerRect') rects.add(call.arguments);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(exoChannel, null),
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
        final bridge = ExoBridge();
        Object? cid = 1;
        var live = false;
        final player = await TvExoPlayer.create(
          isLive: () => live,
          content: () => cid,
        );
        expect(player.covered.value, isTrue);
        await player.open(const Media(exoVideoUrl));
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
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(
        isLive: () => false,
        content: () => 1,
      );
      await player.open(const Media(exoVideoUrl));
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
      await player.open(const Media(exoVideoUrl), play: false);
      expect(player.covered.value, isTrue);
      await player.dispose();
    });

    test(
      'the decoder outlives a lost surface on a phone, not on the TV',
      () async {
        addTearDown(() => TvExoChoice.androidForTesting = null);
        final bridge = ExoBridge();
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
      final bridge = ExoBridge()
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
      await player.open(const Media(exoVideoUrl));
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
      ExoBridge().hold = (call) async {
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
      final bridge = ExoBridge(failOpen: true);
      final player = await TvExoPlayer.create(isLive: () => false);
      addTearDown(player.dispose);
      var lowered = 0;
      final hooks = TvExoHudHooks(
        lowerQuality: () => (label: '1080P 高清', run: () => lowered++),
        refetch: () => null,
      );
      TvExoPlayer.addHooks(hooks);
      addTearDown(() => TvExoPlayer.removeHooks(hooks));
      await player.open(const Media(exoVideoUrl));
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
      await player.open(const Media(exoVideoUrl));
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
          .setMockMethodCallHandler(exoChannel, (call) async {
            if (call.method == 'layerRect') rects.add(call.arguments);
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(exoChannel, null),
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
      ExoBridge();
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

    test('the hooks in upstream\'s files', () {
      String read(String path) => File(path).readAsStringSync();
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
      ExoBridge();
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
    Future<(ExoBridge, _BackgroundController, WidgetsBindingObserver)> pumpView(
      WidgetTester tester,
    ) async {
      final bridge = ExoBridge();
      final exo = await TvExoPlayer.create(isLive: () => false);
      addTearDown(exo.dispose);
      await exo.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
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
      final bridge = ExoBridge();
      TvExoPlayer.playsOnReturn(NotExo());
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

    Future<(TvExoPlayer, ExoBridge)> mount(
      WidgetTester tester, {
      VideoFitType fit = VideoFitType.contain,
    }) async {
      final bridge = ExoBridge();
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
      await bridge.state(exoReady);
      await tester.pump();
      return (player, bridge);
    }

    List<Object?> rects(ExoBridge bridge) => [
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

  group('overlay polish (M20.24)', () {
    test('same-video reopen preserves videoSize and _pixelRatio; other '
        'content clears them', () async {
      final bridge = ExoBridge();
      Object? cid = 1;
      var live = false;
      final player = await TvExoPlayer.create(
        isLive: () => live,
        content: () => cid,
      );
      await player.open(const Media(exoVideoUrl));
      await bridge.send('firstFrame', {'ms': 300});
      await bridge.send('videoSize', {'w': 1440, 'h': 1080, 'par': 4 / 3});
      expect(player.videoSize.value, const Size(1920, 1080));
      expect(player.covered.value, isFalse);

      // Same video, another quality / codec / fresh link: keep the held
      // picture's size and pixel aspect ratio so fitRect doesn't stretch it.
      await player.open(const Media('https://cdn/v-720.m4s?e=2'));
      expect(player.videoSize.value, const Size(1920, 1080));
      expect(player.covered.value, isFalse);
      // Verify _pixelRatio stayed 4/3 via a videoFormat event (dw = w * par).
      await bridge.send('videoFormat', {
        'mime': 'video/avc',
        'width': 1440,
        'height': 1080,
      });
      expect(player.state.videoParams.dw, 1920);
      expect(player.state.videoParams.aspect, closeTo(16 / 9, 1e-9));

      // Another video clears videoSize, resets _pixelRatio to 1, and covers.
      cid = 2;
      await player.open(const Media('https://cdn/other.m4s?e=1'));
      expect(player.videoSize.value, isNull);
      expect(player.covered.value, isTrue);
      await bridge.send('videoFormat', {
        'mime': 'video/avc',
        'width': 1440,
        'height': 1080,
      });
      expect(player.state.videoParams.dw, 1440);
      expect(player.state.videoParams.aspect, closeTo(4 / 3, 1e-9));

      // Video -> live also clears videoSize and covers.
      await bridge.send('firstFrame', {'ms': 400});
      await bridge.send('videoSize', {'w': 1280, 'h': 720});
      expect(player.videoSize.value, const Size(1280, 720));
      live = true;
      await player.open(const Media('https://live/room.m3u8?k=1'));
      expect(player.videoSize.value, isNull);
      expect(player.covered.value, isTrue);
      await player.dispose();
    });

    test('helpers return inert values off ExoPlayer', () {
      final mpv = NotExo();
      expect(TvExoView.hidesSpinner(mpv), isFalse);
      expect(TvExoView.hidesControls(mpv), isFalse);
      expect(TvExoView.overlayListenable(mpv), isNull);
      expect(TvExoView.hidesSpinner(null), isFalse);
      expect(TvExoView.hidesControls(null), isFalse);
      expect(TvExoView.overlayListenable(null), isNull);
    });

    testWidgets('upstream loading spinner hides while recovering without '
        'failure and reappears otherwise', (tester) async {
      ExoBridge();
      final exo = await TvExoPlayer.create(isLive: () => false);
      addTearDown(exo.dispose);
      final pl = _OverlayController(exo)
        ..dataStatus.value = DataStatus.loading
        ..isBuffering.value = true
        ..buffered.value = 12;
      final toolbar = AnimationController(vsync: tester, value: 1);
      addTearDown(toolbar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 400,
            height: 225,
            child: PLVideoPlayer(
              plPlayerController: pl,
              toolbarAnimCtr: toolbar,
              headerControl: const SizedBox.shrink(),
              bottomControl: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();
      // Initially no recovering overlay: upstream spinner & buffered time show.
      expect(TvExoView.hidesSpinner(exo), isFalse);
      expect(find.bySemanticsLabel('加载中'), findsOneWidget);
      expect(find.text('00:12'), findsOneWidget);

      // Recovering without failure: hide upstream spinner behind 正在刷新链接….
      exo.recovering.value = '正在刷新链接…';
      await tester.pump();
      expect(TvExoView.hidesSpinner(exo), isTrue);
      expect(find.bySemanticsLabel('加载中'), findsNothing);
      expect(find.text('00:12'), findsNothing);
      expect(find.text('正在刷新链接…'), findsOneWidget);

      // Once failed, hidesSpinner is false again (and failure screen shows).
      exo.failed.value = '视频链接打开失败';
      await tester.pump();
      expect(TvExoView.hidesSpinner(exo), isFalse);
      expect(find.bySemanticsLabel('加载中'), findsOneWidget);
      expect(find.text('00:12'), findsOneWidget);

      // Clearing failure while recovering hides spinner again; clearing
      // recovering brings spinner back.
      exo.failed.value = null;
      await tester.pump();
      expect(find.bySemanticsLabel('加载中'), findsNothing);
      exo.recovering.value = null;
      await tester.pump();
      expect(find.bySemanticsLabel('加载中'), findsOneWidget);
      expect(find.text('00:12'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('touch bottom control hides on failure screen so 重试 and '
        '降低画质 tap cleanly at 400×225 while header back stays visible', (
      tester,
    ) async {
      final bridge = ExoBridge(failOpen: true);
      final exo = await TvExoPlayer.create(isLive: () => false);
      addTearDown(exo.dispose);
      var lowered = 0;
      var backTaps = 0;
      var barTaps = 0;
      final hooks = TvExoHudHooks(
        lowerQuality: () => (label: '1080P 高清', run: () => lowered++),
        refetch: () => null,
      );
      TvExoPlayer.addHooks(hooks);
      addTearDown(() => TvExoPlayer.removeHooks(hooks));

      tester.view
        ..physicalSize = const Size(400, 225)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final pl = _OverlayController(exo)
        ..isFullScreen.value = false
        ..showControls.value = true;
      final toolbar = AnimationController(vsync: tester, value: 1);
      addTearDown(toolbar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              height: 225,
              child: PLVideoPlayer(
                plPlayerController: pl,
                toolbarAnimCtr: toolbar,
                headerControl: SizedBox(
                  height: 40,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () => backTaps++,
                      child: const Text('返回'),
                    ),
                  ),
                ),
                // Tall opaque bottom bar covering where 重试/降低画质 sit.
                bottomControl: GestureDetector(
                  onTap: () => barTaps++,
                  child: const SizedBox(
                    height: 110,
                    width: 400,
                    child: ColoredBox(color: Color(0xCC000000)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(ColoredBox), findsWidgets);

      await exo.open(const Media(exoVideoUrl));
      await tester.pump();
      expect(exo.failed.value, isNotNull);
      expect(TvExoView.hidesControls(exo), isTrue);

      // Header back stays visible and clickable.
      expect(find.text('返回'), findsOneWidget);
      await tester.tap(find.text('返回'));
      expect(backTaps, 1);

      // 降低画质 and 重试 are unobstructed even though showControls is true.
      expect(find.text('降低画质（1080P 高清）'), findsOneWidget);
      await tester.tap(find.text('降低画质（1080P 高清）'));
      expect(lowered, 1);
      expect(barTaps, 0);

      final opens = bridge.opens.length;
      bridge.failOpen = false;
      await tester.tap(find.text('重试'));
      await tester.pump();
      expect(barTaps, 0);
      expect(bridge.opens, hasLength(opens + 1));
      expect(exo.failed.value, isNull);
      expect(TvExoView.hidesControls(exo), isFalse);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('fullscreen lock and screenshot buttons hide while failed '
        'and return after retry', (tester) async {
      final bridge = ExoBridge(failOpen: true);
      final exo = await TvExoPlayer.create(isLive: () => false);
      addTearDown(exo.dispose);
      tester.view
        ..physicalSize = const Size(960, 540)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final pl = _OverlayController(exo, fsLock: true, fsScreenshot: true)
        ..isFullScreen.value = true
        ..showControls.value = true;
      final toolbar = AnimationController(vsync: tester, value: 1);
      addTearDown(toolbar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 960,
            height: 540,
            child: PLVideoPlayer(
              plPlayerController: pl,
              toolbarAnimCtr: toolbar,
              headerControl: const SizedBox.shrink(),
              bottomControl: const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byTooltip('锁定'), findsOneWidget);
      expect(find.byTooltip('截图'), findsOneWidget);

      await exo.open(const Media(exoVideoUrl));
      await tester.pump();
      expect(find.byTooltip('锁定'), findsNothing);
      expect(find.byTooltip('截图'), findsNothing);

      bridge.failOpen = false;
      await exo.play();
      await tester.pump();
      expect(find.byTooltip('锁定'), findsOneWidget);
      expect(find.byTooltip('截图'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('the view after dispose (M19.16, lead 9)', () {
    testWidgets('a view still mounted when its player is disposed rebuilds '
        'without subscribing again', (tester) async {
      ExoBridge();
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

}

class _CountPaints extends CustomPainter {
  _CountPaints(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CountPaints oldDelegate) => false;
}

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

/// [_ZoomController] with the spinner and fullscreen button getters read by
/// `M20.24`'s overlay polish tests.
class _OverlayController extends _ZoomController {
  _OverlayController(
    super.videoPlayerController, {
    bool fsLock = false,
    bool fsScreenshot = false,
  }) : _fsLock = fsLock,
       _fsScreenshot = fsScreenshot;

  final bool _fsLock;
  final bool _fsScreenshot;

  @override
  final RxInt buffered = RxInt(0);

  @override
  final RxInt duration = RxInt(0);

  @override
  bool get showFsLockBtn => _fsLock;

  @override
  bool get showFsScreenshotBtn => _fsScreenshot;

  @override
  Future<void>? refreshPlayer() => null;
}

