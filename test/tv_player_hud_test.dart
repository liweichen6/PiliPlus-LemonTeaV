// Core TV player HUD tests: transport controls, virtual seek, PopScope
// Back, modal dialogs, 3x long-press, M10 review fixes, Back with HUD shown,
// hiding/held keys/focus (`M27.3`), HUD split/rebuild isolation (`M28.1`),
// and held seek coalescing (`M27.4`) (docs/tv/PLAN.md, M27.15).
import 'dart:async';
import 'dart:ui' show ViewFocusDirection, ViewFocusEvent, ViewFocusState;

import 'package:PiliPlus/common/widgets/progress_bar/segment_progress_bar.dart'
    show
        Segment,
        ViewPointSegment;
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models_new/live/live_superchat/item.dart';
import 'package:PiliPlus/models/common/pgc_episode_type.dart';
import 'package:PiliPlus/models_new/pgc/pgc_info_model/episode.dart' as pgc_ep;
import 'package:PiliPlus/models_new/video/video_detail/data.dart';
import 'package:PiliPlus/models_new/video/video_detail/page.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_status.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_navigation.dart';
import 'package:PiliPlus/tv/tv_player_hud.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'tv_path_harness.dart';

import 'tv_hud_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpHudTestEnvironment();

  group('无界 bottom option grids (M28.11)', () {
    Future<TvHudActionSource> pumpGrid(
      WidgetTester tester,
      ActionScene scene,
    ) async {
      await tester.binding.setSurfaceSize(const Size(960, 540));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        buildHudTestApp(
          style: TvHudStyle.cinema,
          plPlayerController: scene.pl,
          introController: scene.withIntro ? scene.intro : null,
          liveRoom: scene.liveRoom,
          upstream: scene.upstream,
        ),
      );
      await tester.pumpAndSettle();
      return tester.state(find.byType(TvPlayerHud)) as TvHudActionSource;
    }

    void visible(WidgetTester tester, int index) {
      expect(
        hudFocusOn(TvPlayerHud.optionItemKey(index)),
        isTrue,
        reason: 'focus on $index',
      );
      final viewport = tester.getRect(
        find.descendant(of: hudOptionList, matching: find.byType(ListView)),
      );
      final rect = tester.getRect(hudOptionRow(index));
      expect(rect.top, greaterThanOrEqualTo(viewport.top - 3.01));
      expect(rect.bottom, lessThanOrEqualTo(viewport.bottom + 3.01));
    }

    testWidgets('倍速 anchors one row and selects 3x with Right', (tester) async {
      final scene = ActionScene();
      scene.pl.speedList = const [0.5, .75, 1, 1.25, 1.5, 1.75, 2, 3];
      final source = await pumpGrid(tester, scene);
      hudOne(source, TvHudActionId.speed).onPressed();
      await tester.pumpAndSettle();
      visible(tester, 2);
      expect(tester.getCenter(hudOptionRow(0)).dy, greaterThan(480));
      expect(
        tester.getCenter(hudOptionRow(7)).dy,
        tester.getCenter(hudOptionRow(0)).dy,
      );
      for (int i = 3; i < 8; i++) {
        await hudPress(tester, dpadRight);
        visible(tester, i);
      }
      await hudPress(tester, dpadSelect);
      expect(scene.pl.playbackSpeed, 3);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });

    testWidgets('倍速 scrolls to the last custom speed', (tester) async {
      final scene = ActionScene();
      scene.pl.speedList = [for (int i = 0; i < 41; i++) 1 + i / 10];
      final source = await pumpGrid(tester, scene);
      hudOne(source, TvHudActionId.speed).onPressed();
      await tester.pumpAndSettle();
      visible(tester, 0);
      for (int i = 8; i <= 40; i += 8) {
        await hudPress(tester, dpadDown);
        visible(tester, i);
      }
      hudExpectOption(40, '5.0x');
    });

    testWidgets('选集 opens deep and scrolls through a partial last row', (
      tester,
    ) async {
      final scene = ActionScene();
      scene.pl.cid = scene.vdc.cid.value = 1044;
      scene.intro.videoDetail.value = VideoDetailData(
        title: '长剧集',
        pages: [
          for (var i = 1; i <= 62; i++)
            Part(cid: 1000 + i, page: i, part: '第$i集'),
        ],
      );
      final source = await pumpGrid(tester, scene);
      source
          .resolveAction(TvHudActionId.episodes)
          .singleWhere((a) => a.buttonId == 'episodes.list')
          .onPressed();
      await tester.pumpAndSettle();
      expect(hudOptionRow(0), findsNothing);
      visible(tester, 43);
      for (int i = 46; i <= 61; i += 3) {
        await hudPress(tester, dpadDown);
        visible(tester, i);
      }
      hudExpectOption(61, 'P62  第62集');
      await hudPress(tester, dpadLeft);
      visible(tester, 60);
      for (int i = 57; i >= 0; i -= 3) {
        await hudPress(tester, dpadUp);
        visible(tester, i);
      }
    });

    testWidgets('切换路线 skips headers and scrolls with the group', (tester) async {
      final scene = hudLiveScene();
      hudLiveOf(scene)
        ..codecIndex = 0
        ..liveUrlIndex = 1;
      final source = await pumpGrid(tester, scene);
      hudOne(source, TvHudActionId.liveRoute).onPressed();
      await tester.pumpAndSettle();
      visible(tester, 2);
      await hudPress(tester, dpadLeft);
      visible(tester, 1);
      await hudPress(tester, dpadDown);
      visible(tester, 5);
      await hudPress(tester, dpadUp);
      visible(tester, 1);
    });

    testWidgets('画质 keeps refused detail rows reachable above the grid', (
      tester,
    ) async {
      final scene = ActionScene();
      hudMockExoBridge();
      scene.vdc
        ..data = hudExoData()
        ..currentVideoQa.value = VideoQuality.high108060;
      final source = await pumpGrid(tester, scene);
      final exo = await hudExoOn(scene);
      addTearDown(exo.dispose);
      hudOne(source, TvHudActionId.quality).onPressed();
      await tester.pumpAndSettle();
      visible(tester, 2);
      await hudPress(tester, dpadUp);
      visible(tester, 1);
      await hudPress(tester, dpadUp);
      visible(tester, 0);
      expect(hudRowTexts(tester, 0).last, contains('HEVC'));
    });
  });

  group('TvPlayerHud Transport Controls & Focus Traversal (F15)', () {
    testWidgets(
      'fullscreen surface opens HUD via the Up key and focuses the time bar',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Initially in fullscreen, HUD overlay is not visible.
        expect(hudTimeBar, findsNothing);

        // Press Up arrow on remote -> opens HUD overlay.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        // The time bar has focus; the default bottom row is drawn (画质,
        // 字幕 and the episodes hide without a video page).
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
        expect(find.byKey(TvHudAction.keyOf('speed')), findsOneWidget);
        expect(find.byKey(TvHudAction.keyOf('videoFit')), findsOneWidget);
        expect(
          hudTextIn(TvHudAction.keyOf('speed'), '倍速: 1.0x'),
          findsOneWidget,
        );

        // Down: the bottom row's first button.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvHudAction.keyOf('speed')), isTrue);

        // Up: back to the time bar.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
      },
    );

    testWidgets(
      'split-screen mode shows the two-button quick strip; the menu key '
      'opens the HUD',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // 全屏 and 播放/暂停, icon-only; 播控 and 返回 are gone.
        expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsOneWidget);
        expect(find.byKey(TvPlayerHud.quickPlayPauseKey), findsOneWidget);
        expect(find.text('播控'), findsNothing);
        expect(find.text('返回'), findsNothing);
        expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);
        // 播放/暂停 shows the current state.
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.quickPlayPauseKey),
            matching: find.byIcon(Icons.pause_rounded),
          ),
          findsOneWidget,
        );
        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.pump();
        expect(
          find.descendant(
            of: find.byKey(TvPlayerHud.quickPlayPauseKey),
            matching: find.byIcon(Icons.play_arrow_rounded),
          ),
          findsOneWidget,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
        await tester.pumpAndSettle();
        expect(hudTimeBar, findsOneWidget);
        expect(find.byKey(TvPlayerHud.quickFullscreenKey), findsNothing);
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
      },
    );
  });

  group('TvPlayerHud Virtual Seek Target Acceleration & Clamping (F15)', () {
    testWidgets(
      'virtual seek target accelerates across repeat events (<450ms) with 1x -> 2x -> 3x multipliers',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Step 1: 1st forward seek (consecutive = 1, multiplier = 1x -> +10s)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));
        expect(hudSeekText('00:40 / 05:00'), findsOneWidget);
        // White Material icons, not the emoji Android draws as orange squares.
        expect(hudSeekIcon(Icons.fast_forward_rounded), findsOneWidget);
        expect(find.textContaining('⏩'), findsNothing);

        // Step 2: 2nd forward seek at 100ms (<450ms gap, consecutive = 2, multiplier = 1x -> +10s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 50));
        expect(hudSeekText('00:50 / 05:00'), findsOneWidget);

        // Step 3: 3rd forward seek at 100ms (<450ms gap, consecutive = 3, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 70));
        expect(hudSeekText('01:10 / 05:00'), findsOneWidget);

        // Step 4: 4th forward seek at 100ms (consecutive = 4, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 90));
        expect(hudSeekText('01:30 / 05:00'), findsOneWidget);

        // Step 5: 5th forward seek at 100ms (consecutive = 5, multiplier = 2x -> +20s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 110));
        expect(hudSeekText('01:50 / 05:00'), findsOneWidget);

        // Step 6: 6th forward seek at 100ms (consecutive = 6, multiplier = 3x -> +30s)
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 140));
        expect(hudSeekText('02:20 / 05:00'), findsOneWidget);

        // Verify all 6 targets recorded properly with progressive scaling
        expect(pl.seekTargets, [
          const Duration(seconds: 40),
          const Duration(seconds: 50),
          const Duration(seconds: 70),
          const Duration(seconds: 90),
          const Duration(seconds: 110),
          const Duration(seconds: 140),
        ]);
      },
    );

    testWidgets(
      'virtual seek target clamps to [0, totalDuration]',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 295)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Forward seek from 295s with +10s delta -> clamped to 300s (totalDuration)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 300));
        expect(hudSeekText('05:00 / 05:00'), findsOneWidget);

        // Reset and test backward seek clamping to 0
        await tester.pump(const Duration(milliseconds: 1500));
        pl
          ..fakePlayer.playerState.position = const Duration(seconds: 5)
          ..seekTargets.clear();

        // Backward seek from 5s with -10s delta -> clamped to 0s
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
        expect(pl.seekTargets.last, Duration.zero);
        expect(hudSeekText('00:00 / 05:00'), findsOneWidget);
        expect(hudSeekIcon(Icons.fast_rewind_rounded), findsOneWidget);
        expect(hudSeekIcon(Icons.fast_forward_rounded), findsNothing);
      },
    );
  });

  group('TvPlayerHud Virtual Seek Target Resets (F15)', () {
    testWidgets(
      'virtual seek target and OSD banner reset after 1400ms idle timeout',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(hudSeekText('00:40 / 05:00'), findsOneWidget);

        // Before 1400ms timer expires, OSD text is still visible
        await tester.pump(const Duration(milliseconds: 1000));
        expect(hudSeekText('00:40 / 05:00'), findsOneWidget);

        // After 1400ms timer expires (1000ms + 500ms = 1500ms), OSD banner disappears
        await tester.pump(const Duration(milliseconds: 500));
        expect(hudSeekText('00:40 / 05:00'), findsNothing);

        // Subsequent seek starts fresh from state.position (30s) + 10s = 40s (1x)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));
      },
    );

    testWidgets(
      'a held Right that starts the next episode seeks it from its own place '
      '(M19.16, lead 1)',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..dataSource = NetworkSource(videoSource: 'ep1', audioSource: null)
          ..fakePlayer.playerState.position = const Duration(seconds: 280)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(buildHudTestApp(plPlayerController: pl));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 300));
        // The end: 播放顺序 opens the next episode at its start.
        pl
          ..dataSource = NetworkSource(videoSource: 'ep2', audioSource: null)
          ..fakePlayer.playerState.position = Duration.zero;
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, lessThan(const Duration(seconds: 60)));
      },
    );

    testWidgets(
      'virtual seek target resets when key cadence gap is >=450ms',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Step 1
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(pl.seekTargets.last, const Duration(seconds: 40));

        // Let the cadence window (450 ms) pass on the binding's sampling clock.
        await tester.pump(const Duration(milliseconds: 500));

        // Step 2: cadence exceeded -> consecutive steps reset to 1 and virtual target reset
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        // Since virtual seek target was cleared, it recalculates from state.position (30s) + 10s = 40s
        expect(pl.seekTargets.last, const Duration(seconds: 40));
      },
    );

    testWidgets(
      'virtual seek target resets on play/pause toggle and hideHud',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300;

        await tester.pumpWidget(
          buildHudTestApp(plPlayerController: pl),
        );
        await tester.pumpAndSettle();

        // Seek forward
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pump();
        expect(hudSeekText('00:40 / 05:00'), findsOneWidget);

        // Play/Pause toggle resets virtual seek target
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);

        // Open HUD and close via Escape: verify hideHud resets state cleanly
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudTimeBar, findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(hudTimeBar, findsNothing);
      },
    );
  });

  group('TvPlayerHud PopScope Back Key Handling (F15)', () {
    testWidgets(
      'PopScope intercepts back key when HUD is open to dismiss HUD without popping route',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;

        late BuildContext playerContext;

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(),
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  playerContext = context;
                  return TvNavigation(
                    child: TvPlayerHud(
                      plPlayerController: pl,
                      onSendDanmaku: () {},
                      child: Container(color: Colors.black),
                    ),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // PopScope canPop is true when HUD is closed
        PopScope popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isTrue);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudTimeBar, findsOneWidget);

        // PopScope canPop is now false when HUD is open
        popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isFalse);

        // Invoke maybePop() while HUD is open
        final navigator = Navigator.of(playerContext);
        final popResult = await navigator.maybePop();

        // Pop was handled/intercepted by PopScope (canPop was false)
        expect(popResult, isTrue);
        await tester.pumpAndSettle();

        // HUD is now dismissed and canPop is restored to true
        expect(hudTimeBar, findsNothing);
        popScope = tester.widget<PopScope>(
          find.byWidgetPredicate((w) => w is PopScope),
        );
        expect(popScope.canPop, isTrue);

        // Verify player route is STILL mounted (route was not popped)
        expect(find.byType(TvPlayerHud), findsOneWidget);
      },
    );

    testWidgets(
      'PopScope allows back key to pop route when HUD is closed',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        late BuildContext playerContext;

        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [FlutterSmartDialog.observer],
            builder: FlutterSmartDialog.init(),
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute<void>(
                          builder: (pCtx) {
                            playerContext = pCtx;
                            return Scaffold(
                              body: TvPlayerHud(
                                plPlayerController: pl,
                                onSendDanmaku: () {},
                                child: Container(color: Colors.black),
                              ),
                            );
                          },
                        ),
                      );
                    },
                    child: const Text('GoToPlayer'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('GoToPlayer'));
        await tester.pumpAndSettle();
        expect(find.byType(TvPlayerHud), findsOneWidget);

        // With HUD closed (_hudVisible == false), canPop is true, maybePop() pops the route
        final navigator = Navigator.of(playerContext);
        final popResult = await navigator.maybePop();
        expect(popResult, isTrue);
        await tester.pumpAndSettle();

        // Player route is now popped, returning to home screen
        expect(find.byType(TvPlayerHud), findsNothing);
        expect(find.text('GoToPlayer'), findsOneWidget);
      },
    );
  });

  group('TvPlayerHud Modal Dialog Lifecycles & Focus Traps (F15)', () {
    testWidgets(
      'Speed dialog opens, autofocuses current speed, updates speed, dismisses cleanly',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playbackSpeed = 1.0
          ..speedList = const [0.75, 1.0, 1.25, 1.5, 2.0];

        await pumpHud(tester, plPlayerController: pl);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final speedBtnFinder = find.byKey(TvHudAction.keyOf('speed'));
        expect(speedBtnFinder, findsOneWidget);
        expect(
          find.descendant(of: speedBtnFinder, matching: find.text('倍速: 1.0x')),
          findsOneWidget,
        );
        await tester.tap(speedBtnFinder);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current speed.
        expect(hudTextIn(TvPlayerHud.optionListKey, '选择播放倍速'), findsOneWidget);
        hudExpectOption(1, '1.0x');
        hudExpectOption(2, '1.25x');
        expect(hudFocusOn(TvPlayerHud.optionItemKey(1)), isTrue);

        // Select 1.25x
        await tester.tap(hudOptionRow(2));
        await tester.pumpAndSettle();

        // Dialog dismissed and speed updated
        expect(hudOptionList, findsNothing);
        expect(pl.playbackSpeed, 1.25);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Video fit dialog opens, autofocuses current fit, updates fit, dismisses cleanly',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..videoFit.value = VideoFitType.contain;

        await pumpHud(tester, plPlayerController: pl);

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final fitBtnFinder = find.byKey(TvHudAction.keyOf('videoFit'));
        expect(fitBtnFinder, findsOneWidget);
        expect(
          find.descendant(of: fitBtnFinder, matching: find.text('画面: 自动')),
          findsOneWidget,
        );
        await tester.tap(fitBtnFinder);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current fit.
        expect(hudTextIn(TvPlayerHud.optionListKey, '选择画面比例'), findsOneWidget);
        final int containRow = VideoFitType.values.indexOf(
          VideoFitType.contain,
        );
        expect(hudFocusOn(TvPlayerHud.optionItemKey(containRow)), isTrue);

        // Select '拉伸'
        final int fillRow = VideoFitType.values.indexOf(VideoFitType.fill);
        hudExpectOption(fillRow, '拉伸');
        await tester.tap(hudOptionRow(fillRow));
        await tester.pumpAndSettle();

        // Dialog dismissed and fit updated
        expect(hudOptionList, findsNothing);
        expect(pl.videoFit.value, VideoFitType.fill);
        await tester.pump(const Duration(seconds: 3));
      },
    );

    testWidgets(
      'Episodes dialog opens, lists episodes, autofocuses current episode, selects next episode',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1001;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        );
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr);

        await pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );

        // Open HUD
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final epBtn = find.byKey(TvHudAction.keyOf('episodes.list'));
        expect(
          find.descendant(of: epBtn, matching: find.text('选集 (3)')),
          findsOneWidget,
        );
        await tester.tap(epBtn);
        await tester.pumpAndSettle();

        // Dialog opened, focus on the current episode.
        expect(hudTextIn(TvPlayerHud.optionListKey, '选集 (3)'), findsOneWidget);
        hudExpectOption(0, 'P1  第一集：初始篇');
        hudExpectOption(1, 'P2  第二集：进阶篇');
        hudExpectOption(2, 'P3  第三集：完结篇');
        expect(hudOptionRow(3), findsNothing);
        expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);

        // Select P2
        await tester.tap(hudOptionRow(1));
        await tester.pumpAndSettle();
        expect(hudOptionList, findsNothing);

        // Dialog dismissed and episode changed callback fired
        expect(introCtr.changedEpisode, isNotNull);
        expect((introCtr.changedEpisode as Part).cid, 1002);
      },
    );

    testWidgets('选集 during a 番剧\'s PV goes back to the main episodes '
        '(M19.16, lead 3)', (tester) async {
      final pl = FakePlPlayerController()
        ..isFullScreen.value = true
        ..cid = 3001;
      final intro = FakePgcIntroController(
        videoDetailCtr: FakeVideoDetailController(plPlayerController: pl),
      );
      await pumpHud(tester, plPlayerController: pl, introController: intro);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
      await tester.pumpAndSettle();
      hudExpectOption(1, '第2话');
      await tester.tap(hudOptionRow(1));
      await tester.pumpAndSettle();
      expect((intro.changedEpisode! as pgc_ep.EpisodeItem).cid, 2002);
      // Upstream's next and previous then follow the episodes, not the PV's
      // section, where the pick isn't found.
      expect(intro.changedType, PgcEpisodeType.episode);
    });
  });

  group('TvPlayerHud Long-Press D-pad Select for 3x Playback Speed (M7)', () {
    testWidgets(
      'fullscreen with HUD closed: holding Select activates 3x speed and releasing restores normal speed; short press toggles play/pause',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);

        // 1. Short-press Select (< 250ms) -> toggles play/pause without activating 3x speed.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.longPressStatus.value, isFalse);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 1);

        // 2. Hold Select (>= 250ms) -> activates 3x speed (setLongPressStatus(true))
        //    and does not toggle play/pause.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 1);

        // Repeat events while held keep 3x speed active without toggling play/pause.
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 200));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 1);

        // 3. Release Select -> restores normal speed (setLongPressStatus(false))
        //    without toggling play/pause.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'fullscreen with HUD open on the time bar: holding Select activates 3x speed and pauses HUD auto-hide timer',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);

        // Open HUD via Up arrow -> the time bar is focused.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

        // Hold Select on the time bar -> activates 3x speed and keeps HUD
        // alive past the 5-second auto-hide timeout while held.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);

        await tester.pump(const Duration(seconds: 6));
        expect(pl.longPressStatus.value, isTrue);
        expect(hudTimeBar, findsOneWidget);

        // Release Select -> restores normal speed without pausing video.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // Short-press Select on the time bar -> toggles play/pause.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        expect(pl.longPressStatus.value, isFalse);
      },
    );

    testWidgets(
      'split-screen Quick Strip: holding Select on 全屏 or 播放/暂停 activates 3x speed; short press triggers pill action',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = false
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);
        expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        // Hold Select on autofocused '全屏' pill -> activates 3x speed without entering fullscreen.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.isFullScreen.value, isFalse);

        // Release Select -> restores normal speed.
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.isFullScreen.value, isFalse);

        // Short-press Select on '全屏' pill -> enters fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pl.isFullScreen.value, isTrue);
      },
    );
  });

  group('TvPlayerHud code review fixes (M10: R8, R10, R11, R12)', () {
    testWidgets(
      'R8: the time bar keeps Hold-Select 3x speed after D-pad moves away and back',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

        // Leave the bar and come back by D-pad: traversal, not autofocus,
        // now decides which node owns primary focus.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvHudAction.keyOf('speed')), isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);

        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // A short press still toggles play/pause, once, on key up.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'R8: Quick Strip 全屏 and 播放/暂停 keep Hold-Select 3x speed after D-pad moves away and back',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = false
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);
        expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        // 全屏 -> 播放/暂停: hold Select on 播放/暂停.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.quickPlayPauseKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.doubleTapCenterCount, 0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.doubleTapCenterCount, 0);

        // 播放/暂停 -> 全屏: hold Select on 全屏 without entering fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 300));
        expect(pl.longPressStatus.value, isTrue);
        expect(pl.isFullScreen.value, isFalse);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.longPressStatus.value, isFalse);
        expect(pl.isFullScreen.value, isFalse);

        // A short press on 全屏 still enters fullscreen.
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pumpAndSettle();
        expect(pl.isFullScreen.value, isTrue);
      },
    );

    testWidgets(
      'R8: touch taps on a pill still run its action',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = false;

        await pumpHud(tester, plPlayerController: pl);

        await tester.tap(find.byKey(TvPlayerHud.quickPlayPauseKey));
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
      },
    );

    testWidgets(
      'R10: episode dialog opens on the current episode even deep in a long list',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1045;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        )..cid.value = 1045;
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr)
          ..videoDetail.value = VideoDetailData(
            title: '长剧集',
            pages: [
              for (var i = 1; i <= 60; i++)
                Part(cid: 1000 + i, page: i, part: '第$i集'),
            ],
          );

        await pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
        await tester.pumpAndSettle();

        // The list is lazy: item 0 is far outside the viewport, so the current
        // episode is only built (and its autofocus only fires) if the list
        // starts scrolled to it.
        expect(hudOptionRow(0), findsNothing);
        hudExpectOption(44, 'P45  第45集');
        expect(hudFocusOn(TvPlayerHud.optionItemKey(44)), isTrue);
        final Rect viewport = tester.getRect(find.byType(ListView));
        expect(
          viewport.contains(tester.getRect(hudOptionRow(44)).center),
          isTrue,
        );

        // D-pad stepping continues from the current episode, not from item 0.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.optionItemKey(45)), isTrue);
      },
    );

    testWidgets(
      'R10: at the largest font size, option rows grow so no label is clipped',
      (tester) async {
        // The font size setting goes up to 1.6x. A fixed 52 px row left about
        // 21.6 px inside a focused pill, less than a 14 px label at 1.6x.
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..cid = 1030;
        final videoDetailCtr = FakeVideoDetailController(
          plPlayerController: pl,
        )..cid.value = 1030;
        final introCtr = FakeUgcIntroController(videoDetailCtr: videoDetailCtr)
          ..videoDetail.value = VideoDetailData(
            title: '长剧集',
            pages: [
              for (var i = 1; i <= 40; i++)
                Part(cid: 1000 + i, page: i, part: '第$i集'),
            ],
          );

        await pumpHud(
          tester,
          plPlayerController: pl,
          introController: introCtr,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(TvHudAction.keyOf('episodes.list')));
        await tester.pumpAndSettle();

        // Still opens on the current episode, focused (the thicker border).
        hudExpectOption(29, 'P30  第30集');
        expect(hudFocusOn(TvPlayerHud.optionItemKey(29)), isTrue);

        final Iterable<RenderParagraph> labels = tester
            .renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(ListView),
                matching: find.byType(RichText),
              ),
            );
        expect(labels, isNotEmpty);
        for (final RenderParagraph label in labels) {
          expect(
            label.size.height,
            greaterThanOrEqualTo(label.textSize.height - 0.01),
            reason: 'label "${label.text.toPlainText()}" is clipped',
          );
        }

        // D-pad stepping still lands on the next episode.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(hudFocusOn(TvPlayerHud.optionItemKey(30)), isTrue);
      },
    );

    testWidgets(
      'R10: short option lists and a first-item selection still start at the top',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playbackSpeed = 0.5
          ..speedList = const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

        await pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(
          hudTextIn(TvHudAction.keyOf('speed'), '倍速: 0.5x'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(TvHudAction.keyOf('speed')));
        await tester.pumpAndSettle();

        expect(hudTextIn(TvPlayerHud.optionListKey, '选择播放倍速'), findsOneWidget);
        hudExpectOption(0, '0.5x');
        expect(hudFocusOn(TvPlayerHud.optionItemKey(0)), isTrue);
        // Six rows fit, so the last is built too: the list starts at the top.
        hudExpectOption(5, '2.0x');
      },
    );

    testWidgets(
      'R11: the time bar\'s play/pause icon follows the player status event, not the key press',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing
          ..statusFlipDelay = const Duration(milliseconds: 80);

        await pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudTimeBarIcon(Icons.pause_rounded), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        // The player has not reported the new state yet, so the icon must not
        // claim it has.
        expect(hudTimeBarIcon(Icons.pause_rounded), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 100));
        expect(hudTimeBarIcon(Icons.play_arrow_rounded), findsOneWidget);
        expect(hudTimeBarIcon(Icons.pause_rounded), findsNothing);

        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.doubleTapCenterCount, 2);
        expect(hudTimeBarIcon(Icons.pause_rounded), findsOneWidget);
        expect(hudTimeBarIcon(Icons.play_arrow_rounded), findsNothing);
      },
    );

    testWidgets(
      'R11: status changes that do not come from the HUD also update the icon',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(hudTimeBarIcon(Icons.pause_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.pump();
        expect(hudTimeBarIcon(Icons.play_arrow_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.completed);
        await tester.pump();
        expect(hudTimeBarIcon(Icons.play_arrow_rounded), findsOneWidget);

        pl.emitPlayerStatus(PlayerStatus.playing);
        await tester.pump();
        expect(hudTimeBarIcon(Icons.pause_rounded), findsOneWidget);
      },
    );

    testWidgets(
      'R11: status listener is registered once, moves with the controller, and is removed on dispose',
      (tester) async {
        final first = FakePlPlayerController()..isFullScreen.value = true;
        final second = FakePlPlayerController()..isFullScreen.value = true;

        Widget app(FakePlPlayerController pl) => MaterialApp(
          builder: FlutterSmartDialog.init(),
          home: Scaffold(
            body: TvNavigation(
              child: TvPlayerHud(
                plPlayerController: pl,
                onSendDanmaku: () {},
                child: Container(color: Colors.black),
              ),
            ),
          ),
        );

        await tester.pumpWidget(app(first));
        await tester.pumpAndSettle();
        expect(first.statusListeners, hasLength(1));

        await tester.pumpWidget(app(second));
        await tester.pumpAndSettle();
        expect(first.statusListeners, isEmpty);
        expect(second.statusListeners, hasLength(1));

        await tester.pumpWidget(const SizedBox.shrink());
        expect(second.statusListeners, isEmpty);
      },
    );

    testWidgets(
      'R18: reversing direction restarts the acceleration but keeps the virtual target',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..fakePlayer.playerState.position = const Duration(seconds: 30)
          ..fakePlayer.playerState.duration = const Duration(seconds: 300)
          ..duration.value = 300
          ..fastForBackwardDuration = const Duration(seconds: 10);

        await tester.pumpWidget(buildHudTestApp(plPlayerController: pl));
        await tester.pumpAndSettle();

        // Three quick steps forward: +10, +10, then the 2x step (+20) -> 70 s.
        for (int i = 0; i < 3; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(pl.seekTargets.last, const Duration(seconds: 70));

        // Reversing inside the burst is a 1x step from the virtual target
        // (70 - 10), not a 2x step (50) and not a jump from the decoder (20).
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 60));

        // The backward burst accelerates on its own: 1x, 1x, then 2x.
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 50));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump(const Duration(milliseconds: 100));
        expect(pl.seekTargets.last, const Duration(seconds: 30));

        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'M14.3: the top bar has the title with the viewer count under it, and '
      'no clock or 退出全屏 button',
      (tester) async {
        final pl = FakePlPlayerController()..isFullScreen.value = true;
        final vdc = FakeVideoDetailController(plPlayerController: pl);
        final intro = FakeUgcIntroController(videoDetailCtr: vdc)
          ..isShowOnlineTotal = true
          ..total.value = '123';

        await pumpHud(tester, plPlayerController: pl, introController: intro);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();

        final Rect title = tester.getRect(find.byKey(TvPlayerHud.titleKey));
        final Rect viewers = tester.getRect(find.byKey(TvPlayerHud.viewersKey));
        expect(
          tester.widget<Text>(find.byKey(TvPlayerHud.viewersKey)).data,
          '123人正在看',
        );
        expect(viewers.top, greaterThanOrEqualTo(title.bottom));
        expect(
          tester
              .widget<Text>(find.byKey(TvPlayerHud.viewersKey))
              .style!
              .fontSize,
          lessThan(
            tester
                .widget<Text>(find.byKey(TvPlayerHud.titleKey))
                .style!
                .fontSize!,
          ),
        );
        expect(
          find.byWidgetPredicate(
            (Widget w) => w.runtimeType.toString() == '_TvHudClock',
          ),
          findsNothing,
        );
        expect(find.text('退出全屏'), findsNothing);
        expect(find.text('关闭面板'), findsNothing);
        expect(find.textContaining('快退'), findsNothing);
      },
    );

    testWidgets(
      'R12: Play and Pause media keys are idempotent while PlayPause toggles',
      (tester) async {
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing;

        await pumpHud(tester, plPlayerController: pl);

        // Play and Pause go to the idempotent play() / pause(), never to the
        // toggle, whatever the reported status.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump();
        pl.emitPlayerStatus(PlayerStatus.paused);
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        expect(pl.playCount, 2);
        expect(pl.pauseCount, 2);
        expect(pl.doubleTapCenterCount, 0);

        // Completed: Play restarts playback through the toggle (which seeks to
        // the start), Pause is still a plain pause.
        pl.emitPlayerStatus(PlayerStatus.completed);
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 1);
        expect(pl.playCount, 2);

        // PlayPause always toggles.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
        await tester.pump();
        expect(pl.doubleTapCenterCount, 2);
      },
    );

    testWidgets(
      'R12: a second Pause before the player reports its state does not resume',
      (tester) async {
        // media_kit reports the new state after the command; until then
        // playerStatus still says playing.
        final pl = FakePlPlayerController()
          ..isFullScreen.value = true
          ..playerStatus = PlayerStatus.playing
          ..statusFlipDelay = const Duration(milliseconds: 80);

        await pumpHud(tester, plPlayerController: pl);

        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
        await tester.pump(const Duration(milliseconds: 200));

        expect(pl.playerStatus, PlayerStatus.paused);
        expect(pl.playCount, 0);
        expect(pl.doubleTapCenterCount, 0);

        // Same for a duplicate Play while paused.
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump(const Duration(milliseconds: 20));
        await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
        await tester.pump(const Duration(milliseconds: 200));

        expect(pl.playerStatus, PlayerStatus.playing);
        expect(pl.pauseCount, 2);
        expect(pl.doubleTapCenterCount, 0);
      },
    );
  });


  group('Back with the HUD shown', _hudBackTests);

  group('hiding, held keys and focus (M27.3)', _m273Tests);
  group('HUD split and seek rebuild isolation (M28.1)', _m281Tests);
  group('held seek coalescing (M27.4)', _m274Tests);
}

Future<bool> _sendBack(WidgetTester tester) => tester.sendKeyEvent(
  LogicalKeyboardKey.goBack,
  physicalKey: hudBackPhysical,
);

void _hudBackTests() {
  testWidgets('a refused pop with the HUD shown also reaches upstream\'s '
      'pop entry, which would leave the page in split view', (tester) async {
    final ActionScene scene = hudLiveScene(fullScreen: false);
    final UpstreamPopEntry upstream = UpstreamPopEntry(scene.pl);
    scene.child = upstream.build();
    await scene.pump(tester);
    await hudPress(tester, menuKey);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    // What Android does with a Back key that nothing in the app handled.
    await hudPress(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(upstream.calls, ['leave page']);
  });

  for (final bool live in [true, false]) {
    final String where = live ? 'a live room' : 'a video';
    testWidgets('in $where, the Back key with the HUD shown only hides it: in '
        'split view and in fullscreen, upstream\'s pop entry isn\'t reached', (
      tester,
    ) async {
      final ActionScene scene = live
          ? (hudLiveScene(fullScreen: false)..onRefresh = () {})
          : (ActionScene()..pl.isFullScreen.value = false);
      final UpstreamPopEntry upstream = UpstreamPopEntry(scene.pl);
      scene.child = upstream.build();
      await scene.pump(tester);

      // Split view.
      await hudPress(tester, menuKey);
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
      expect(await _sendBack(tester), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
      expect(find.byType(TvPlayerHud), findsOneWidget);
      expect(hudFocusOn(TvPlayerHud.quickFullscreenKey), isTrue);

      // With the HUD hidden in split view, Back goes on as before.
      expect(await _sendBack(tester), isFalse);

      // Fullscreen.
      scene.pl.isFullScreen.value = true;
      await tester.pumpAndSettle();
      await hudPress(tester, dpadUp);
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
      expect(await _sendBack(tester), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
      expect(scene.pl.isFullScreen.value, isTrue);

      // With the HUD hidden in fullscreen, Back goes on as before.
      expect(await _sendBack(tester), isFalse);
      expect(upstream.calls, isEmpty);
    });
  }

  testWidgets('a held Back that hid the HUD swallows its repeats and its '
      'release, and doesn\'t close a SuperChat card under it', (tester) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    final FakeLiveRoomController live = hudLiveOf(scene);
    await scene.pump(tester);
    live.fsSC.value = SuperChatItem.random;
    await hudPress(tester, dpadUp);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);

    expect(
      await tester.sendKeyDownEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyRepeatEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    expect(
      await tester.sendKeyUpEvent(
        LogicalKeyboardKey.goBack,
        physicalKey: hudBackPhysical,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
    expect(live.fsSC.value, isNotNull);

    // The next Back, with the HUD hidden, closes the card.
    expect(await _sendBack(tester), isTrue);
    expect(live.fsSC.value, isNull);
  });

  testWidgets('Back in a dialog over the HUD still closes only the dialog', (
    tester,
  ) async {
    final ActionScene scene = hudLiveScene()..onRefresh = () {};
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudFocusKey(tester, TvPlayerHud.menuButtonKey);
    await hudPress(tester, dpadSelect);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsOneWidget);

    // The dialog's own route takes the key; the HUD stays shown.
    expect(await _sendBack(tester), isFalse);
    await hudPress(tester, dpadBack);
    expect(find.byKey(TvPlayerHud.menuPanelKey), findsNothing);
    expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}


// ---------------------------------------------------------------------------
// M27.3: the HUD hides 5 s after the last key, a hold's release included; a
// held media key acts once; a button that goes passes its focus on.

/// Pumps [seconds] in steps, as frames and timers come on a device.
Future<void> _pumpSeconds(WidgetTester tester, double seconds) async {
  for (int i = 0; i < (seconds * 10).round(); i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Expects the open HUD to stay for 5 s from now, less what the test has
/// already [settled], and then to go.
Future<void> _expectHidesInFiveSeconds(
  WidgetTester tester, {
  double settled = 0,
}) async {
  await _pumpSeconds(tester, 4.8 - settled);
  expect(find.byKey(TvPlayerHud.bottomGroupKey), findsOneWidget);
  await _pumpSeconds(tester, 0.4 + settled);
  expect(find.byKey(TvPlayerHud.bottomGroupKey), findsNothing);
}

/// Whether the button for [buttonId] draws itself focused.
bool _highlighted(WidgetTester tester, String buttonId, String label) =>
    tester
        .widget<Text>(hudTextIn(TvHudAction.keyOf(buttonId), label).first)
        .style!
        .fontWeight ==
    FontWeight.w700;

VideoDetailData _videoOf(int parts) => VideoDetailData(
  // Two details are equal when their cids are, and a change wouldn't show.
  cid: 900 + parts,
  title: '视频',
  pages: [
    for (int i = 0; i < parts; i++)
      Part(cid: 1001 + i, page: i + 1, part: '第${i + 1}集'),
  ],
);

void _m273Tests() {
  testWidgets('a 3x hold on the time bar past 5 s: the HUD waits for it, and '
      'goes 5 s after the release', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.longPressStatus.value, isTrue);
    expect(hudTimeBar, findsOneWidget);

    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.pl.longPressStatus.value, isFalse);
    await _expectHidesInFiveSeconds(tester);
    expect(scene.pl.doubleTapCenterCount, 0);
  });

  testWidgets('a 3x hold that ends by losing focus starts the 5 s too, and '
      'one started as they run out isn\'t cut off', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await tester.sendKeyEvent(dpadUp);
    await _pumpSeconds(tester, 4.9);
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.longPressStatus.value, isTrue);
    expect(hudTimeBar, findsOneWidget);

    await hudFocusKey(tester, TvPlayerHud.menuButtonKey);
    expect(scene.pl.longPressStatus.value, isFalse);
    await _expectHidesInFiveSeconds(tester, settled: 1);
    await tester.sendKeyUpEvent(dpadSelect);
  });

  testWidgets('a key released before the HUD is drawn hidden starts no timer: '
      'one would drop the press or the held seek it ran into', (tester) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    Future<void> hideInOneFrame() async {
      await hudPress(tester, dpadUp);
      expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
      // No frame between the two: the release still goes to the time bar.
      await tester.sendKeyDownEvent(menuKey);
      await tester.sendKeyUpEvent(menuKey);
    }

    // A held Right over the 5 s mark goes on from its own last target.
    await hideInOneFrame();
    await _pumpSeconds(tester, 4);
    expect(hudTimeBar, findsNothing);
    await tester.sendKeyDownEvent(dpadRight);
    for (int i = 0; i < 4; i++) {
      await _pumpSeconds(tester, 0.4);
      await tester.sendKeyRepeatEvent(dpadRight);
    }
    await tester.sendKeyUpEvent(dpadRight);
    expect(
      [for (final Duration t in scene.pl.seekTargets) t.inSeconds],
      [40, 50, 70, 90, 110],
    );
    await _pumpSeconds(tester, 2);

    // A press of Select over it still plays or pauses.
    await hideInOneFrame();
    await _pumpSeconds(tester, 4.9);
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 0.2);
    await tester.sendKeyUpEvent(dpadSelect);
    expect(scene.pl.doubleTapCenterCount, 1);
    await _pumpSeconds(tester, 6);
  });

  testWidgets('a held fast-forward or rewind key keeps the HUD open', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    for (final LogicalKeyboardKey key in [
      LogicalKeyboardKey.mediaFastForward,
      LogicalKeyboardKey.mediaRewind,
    ]) {
      await hudPress(tester, dpadUp);
      await tester.sendKeyDownEvent(key);
      for (int i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.sendKeyRepeatEvent(key);
        expect(hudTimeBar, findsOneWidget, reason: '$key, repeat $i');
      }
      await tester.sendKeyUpEvent(key);
      await _expectHidesInFiveSeconds(tester);
    }
  });

  testWidgets('a held Play/Pause, Play or Pause key acts once, and Android '
      'gets none of its repeats', (tester) async {
    for (final bool fullScreen in [true, false]) {
      final ActionScene scene = ActionScene()
        ..pl.isFullScreen.value = fullScreen;
      await scene.pump(tester);
      for (final (LogicalKeyboardKey key, int Function() count) in [
        (
          LogicalKeyboardKey.mediaPlayPause,
          () => scene.pl.doubleTapCenterCount,
        ),
        (LogicalKeyboardKey.mediaPlay, () => scene.pl.playCount),
        (LogicalKeyboardKey.mediaPause, () => scene.pl.pauseCount),
      ]) {
        final int before = count();
        expect(await tester.sendKeyDownEvent(key), isTrue);
        for (int i = 0; i < 3; i++) {
          expect(await tester.sendKeyRepeatEvent(key), isTrue, reason: '$key');
        }
        await tester.sendKeyUpEvent(key);
        expect(count(), before + 1, reason: '$key');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a held Next or Previous key: the first press goes to Android, '
      'whose media session skips an episode; the repeats don\'t', (
    tester,
  ) async {
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    for (final bool hud in [false, true]) {
      if (hud) await hudPress(tester, dpadUp);
      for (final LogicalKeyboardKey key in [
        LogicalKeyboardKey.mediaTrackNext,
        LogicalKeyboardKey.mediaTrackPrevious,
      ]) {
        expect(await tester.sendKeyDownEvent(key), isFalse, reason: '$key');
        for (int i = 0; i < 3; i++) {
          expect(await tester.sendKeyRepeatEvent(key), isTrue, reason: '$key');
        }
        expect(await tester.sendKeyUpEvent(key), isFalse, reason: '$key');
      }
    }
    expect(scene.intro.nextPlayCount + scene.intro.prevPlayCount, 0);
    await _expectHidesInFiveSeconds(tester);
  });

  testWidgets('held media-key repeats are swallowed while a dialog covers the '
      'player HUD (M29.1)', (tester) async {
    final ActionScene scene = ActionScene()..pl.isFullScreen.value = true;
    await scene.pump(tester);

    // Open a dialog over the player so the HUD no longer receives keys.
    final BuildContext ctx = tester.element(find.byType(Scaffold).first);
    showDialog<void>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('对话框'),
        actions: [
          TextButton(onPressed: () {}, child: const Text('确定')),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final int playPauseBefore = scene.pl.doubleTapCenterCount;
    final int playBefore = scene.pl.playCount;
    final int pauseBefore = scene.pl.pauseCount;

    for (final LogicalKeyboardKey key in [
      LogicalKeyboardKey.mediaPlayPause,
      LogicalKeyboardKey.mediaPlay,
      LogicalKeyboardKey.mediaPause,
      LogicalKeyboardKey.mediaTrackNext,
      LogicalKeyboardKey.mediaTrackPrevious,
    ]) {
      // Initial press passes through normally (the dialog doesn't consume it).
      expect(await tester.sendKeyDownEvent(key), isFalse, reason: '$key down');
      // Every held repeat must be swallowed by TvNavigation so Android's media
      // session never toggles playback or skips episodes repeatedly.
      for (int i = 0; i < 3; i++) {
        expect(
          await tester.sendKeyRepeatEvent(key),
          isTrue,
          reason: '$key repeat $i',
        );
      }
      expect(await tester.sendKeyUpEvent(key), isFalse, reason: '$key up');
    }

    expect(scene.pl.doubleTapCenterCount, playPauseBefore);
    expect(scene.pl.playCount, playBefore);
    expect(scene.pl.pauseCount, pauseBefore);
    expect(scene.intro.nextPlayCount + scene.intro.prevPlayCount, 0);
    await tester.pumpWidget(const SizedBox());
  });

  // It never did leave the HUD up: the button ends its own hold on any other
  // key, which starts the 5 s.
  testWidgets('a media key during a 点赞 hold ends it, and the HUD goes 5 s '
      'later', (tester) async {
    hudSaveGroups(
      TvHudGroups.defaults.copyWith(bottom: const [TvHudActionId.like]),
    );
    final ActionScene scene = ActionScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    await hudFocusKey(tester, TvHudAction.keyOf('like'));
    await tester.sendKeyDownEvent(dpadSelect);
    await _pumpSeconds(tester, 7);
    expect(scene.pl.tripling, isTrue);
    expect(hudTimeBar, findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.mediaPlayPause);
    expect(scene.pl.tripling, isFalse);
    // The key's release and Select's never come: they'd start the 5 s again.
    await _expectHidesInFiveSeconds(tester);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.mediaPlayPause);
    await tester.sendKeyUpEvent(dpadSelect);
  });

  testWidgets('下个视频 opening a video with parts moves the focus to 下集, so '
      'a second Select goes on, and the button shows it', (tester) async {
    for (final bool topRight in [false, true]) {
      hudSaveGroups(
        TvHudGroups.defaults.copyWith(
          topRight: topRight ? const [TvHudActionId.episodes] : const [],
          bottom: topRight
              ? const [TvHudActionId.speed]
              : const [TvHudActionId.episodes, TvHudActionId.speed],
        ),
      );
      final ActionScene scene = ActionScene();
      scene.intro.videoDetail.value = _videoOf(1);
      await scene.pump(tester);
      await hudPress(tester, dpadUp);
      await hudFocusKey(tester, TvHudAction.keyOf('episodes.nextVideo'));
      await hudPress(tester, dpadSelect);
      expect(scene.intro.playRelatedCount, 1);

      scene.intro.videoDetail.value = _videoOf(3);
      await tester.pumpAndSettle();
      expect(find.byKey(TvHudAction.keyOf('episodes.prev')), findsOneWidget);
      expect(hudFocusOn(TvHudAction.keyOf('episodes.next')), isTrue);
      expect(
        ringRect(tester),
        FocusManager.instance.primaryFocus!.rect,
        reason: 'the ring is on 下集',
      );
      if (!topRight) {
        expect(_highlighted(tester, 'episodes.next', '下集'), isTrue);
        expect(_highlighted(tester, 'episodes.prev', '上集'), isFalse);
      }
      await hudPress(tester, dpadSelect);
      expect(scene.intro.nextPlayCount, 1);
      expect(scene.intro.prevPlayCount, 0);

      // A button with nothing in its place: the time bar, not 倍速, which had
      // the focus before it and where Flutter would put it back.
      await hudFocusKey(tester, TvHudAction.keyOf('speed'));
      await hudFocusKey(tester, TvHudAction.keyOf('episodes.list'));
      scene.intro.videoDetail.value = _videoOf(1);
      await tester.pumpAndSettle();
      expect(find.byKey(TvHudAction.keyOf('episodes.list')), findsNothing);
      expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

      // A button that goes without the focus moves nothing.
      scene.intro.videoDetail.value = _videoOf(3);
      await tester.pumpAndSettle();
      expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
      await _pumpSeconds(tester, 6);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a focused top-right button that changes rows still shows that '
      'it has the focus', (tester) async {
    // Six places in the first row, the last of them `⋮`'s: the sixth button
    // moves up when 高能进度条 goes, and down again when it's back.
    for (final (
          String id,
          String label,
          List<TvHudActionId> last,
        )
        in const [
          (
            'episodes.next',
            '下集',
            [TvHudActionId.speed, TvHudActionId.episodes],
          ),
          (
            'like',
            '点赞 (长按三连)',
            [TvHudActionId.speed, TvHudActionId.videoFit, TvHudActionId.like],
          ),
        ]) {
      hudSaveGroups(
        TvHudGroups.defaults.copyWith(
          topRight: [...TvHudGroups.defaults.topRight, ...last],
          bottom: const [],
        ),
      );
      final Key button = TvHudAction.keyOf(id);
      final Key chart = TvHudAction.keyOf('dmChart');
      final ActionScene scene = ActionScene();
      scene.intro.videoDetail.value = _videoOf(3);
      final trend = scene.vdc.dmTrend.value = const Success([1.0, 2.0, 1.0]);
      await scene.pump(tester);
      await hudPress(tester, dpadUp);
      await hudFocusKey(tester, button);
      expect(hudTextIn(TvPlayerHud.focusLabelKey, label), findsOneWidget);
      final double lower = tester.getCenter(find.byKey(button)).dy;

      for (final bool up in [true, false]) {
        scene.vdc.dmTrend.value = up ? null : trend;
        await tester.pumpAndSettle();
        expect(find.byKey(chart), up ? findsNothing : findsOneWidget);
        expect(
          tester.getCenter(find.byKey(button)).dy,
          up ? lessThan(lower - 20) : closeTo(lower, 1),
        );
        expect(hudFocusOn(button), isTrue);
        expect(
          hudTextIn(TvPlayerHud.focusLabelKey, label),
          findsOneWidget,
          reason: '$id, up: $up',
        );
      }

      // The focus leaving it hides the label again.
      await hudFocusKey(tester, TvPlayerHud.timeBarKey);
      expect(find.byKey(TvPlayerHud.focusLabelKey), findsNothing);
      await _pumpSeconds(tester, 6);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a live room has no time bar: the first button takes the focus '
      'when the HUD opens and when a button goes', (tester) async {
    hudSaveGroups(
      TvHudGroups.liveDefaults.copyWith(
        bottom: const [TvHudActionId.liveRoute, TvHudActionId.quality],
      ),
    );
    final ActionScene scene = hudLiveScene();
    await scene.pump(tester);
    await hudPress(tester, dpadUp);
    expect(hudFocusOn(TvHudAction.keyOf('liveRoute')), isTrue);

    hudLiveOf(scene)
      ..streams = null
      ..currentQn.value = LiveQuality.bluRay;
    await tester.pumpAndSettle();
    expect(find.byKey(TvHudAction.keyOf('liveRoute')), findsNothing);
    expect(hudFocusOn(TvHudAction.keyOf('quality')), isTrue);
    await _pumpSeconds(tester, 6);
  });

  // `R38`. Another window over the app (the TV's own settings menu) is
  // `inactive` and then `resumed`: Android's engine sends that when the
  // activity loses the window focus, stopped or not, and never a view-focus
  // event, which other platforms do. Both leave the HUD working here, before
  // `M27.3` too, so they aren't what the TV showed on 2026-11-18.
  for (final (String name, bool viewFocus) in [
    ('the window focus', false),
    ('the view\'s focus alone', true),
  ]) {
    testWidgets('R38: $name goes to another window and comes back: the next '
        'key opens the HUD on the time bar', (tester) async {
      final ActionScene scene = ActionScene()
        ..child = InkWell(onTap: () {}, child: const Text('页面'));
      await scene.pump(tester);
      addTearDown(tester.binding.resetInternalState);

      void away(bool gone) {
        if (viewFocus) {
          tester.binding.handleViewFocusChanged(
            ViewFocusEvent(
              viewId: tester.view.viewId,
              state: gone ? ViewFocusState.unfocused : ViewFocusState.focused,
              direction: gone
                  ? ViewFocusDirection.undefined
                  : ViewFocusDirection.forward,
            ),
          );
        } else {
          tester.binding.handleAppLifecycleStateChanged(
            gone ? AppLifecycleState.inactive : AppLifecycleState.resumed,
          );
        }
      }

      for (final (bool open, double seconds) in [
        (false, 1),
        (false, 7),
        // The HUD's 5 s run out while the menu is up.
        (true, 7),
      ]) {
        if (open) {
          await hudPress(tester, dpadUp);
          expect(hudTimeBar, findsOneWidget);
        }
        away(true);
        await _pumpSeconds(tester, seconds);
        away(false);
        await tester.pumpAndSettle();
        expect(hudTimeBar, findsNothing);
        expect(ringRect(tester), isNull, reason: 'no ring without the HUD');

        await hudPress(tester, dpadUp);
        expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
        await hudPress(tester, menuKey);
        expect(hudTimeBar, findsNothing);
      }
    });
  }
}

void _m281Tests() {
  test('TvHudLabelFormat joins name and value identically to classic labels', () {
    expect(TvHudLabelFormat.nameOnly.join('切换路线', null), '切换路线');
    expect(TvHudLabelFormat.nameOnly.join('切换路线', 'ignored'), '切换路线');
    expect(
      TvHudLabelFormat.colon.join('画质', '4K'),
      '画质: 4K',
    );
    expect(TvHudLabelFormat.colon.join('画面', '自动'), '画面: 自动');
    expect(TvHudLabelFormat.colon.join('解码格式', null), '解码格式');
    expect(TvHudLabelFormat.colon.join('解码格式', ''), '解码格式');
    expect(TvHudLabelFormat.parens.join('选集', '12'), '选集 (12)');
    expect(TvHudLabelFormat.parens.join('醒目留言', '3'), '醒目留言 (3)');
    expect(TvHudLabelFormat.parens.join('醒目留言', null), '醒目留言');
    expect(TvHudLabelFormat.parens.join('点赞', '长按三连'), '点赞 (长按三连)');

    final action = TvHudAction(
      id: TvHudActionId.quality,
      buttonId: 'quality',
      icon: Icons.hd_rounded,
      name: '画质',
      value: '1080P 高清',
      labelFormat: TvHudLabelFormat.colon,
      onPressed: () {},
    );
    expect(action.name, '画质');
    expect(action.value, '1080P 高清');
    expect(action.labelFormat, TvHudLabelFormat.colon);
    expect(action.label, '画质: 1080P 高清');

    expect(TvHudStyle.classic.id, 'classic');
    expect(TvHudStyle.classic.name, '经典');
    expect(TvHudStyle.classic.arrangement, TvHudArrangement.splitTopBottom);
    expect(TvHudStyle.classic.menuForm, TvHudMenuForm.rightList);
    expect(TvHudStyle.classic.showsOwnFocus, isFalse);
    expect(TvHudStyle.classic.hidesUpstreamThinBar, isFalse);

    const look = TvHudButtonLook(
      name: '选集',
      value: '12',
      labelFormat: TvHudLabelFormat.parens,
      icon: Icons.playlist_play_rounded,
    );
    expect(look.label, '选集 (12)');
  });

  testWidgets(
    'a seek step rebuilds only the time bar and seek display, not the rest '
    'of the open HUD (from M27.4)',
    (tester) async {
      final ActionScene scene = ActionScene();
      scene.pl.enableBlock = true;
      scene.pl.showViewPoints = true;
      scene.vdc
        ..dmTrend.value = const Success<List<double>>([0.1, 0.8, 0.3])
        ..showDmTrendChart.value = true
        ..segmentProgressList.add(
          const Segment(start: 0.1, end: 0.2, color: Colors.green),
        )
        ..viewPointList.addAll(const [
          ViewPointSegment(end: 0.4, title: '开场', from: 0, to: 120),
          ViewPointSegment(end: 1.0, title: '正片', from: 120, to: 300),
        ]);
      scene.intro
        ..isShowOnlineTotal = true
        ..total.value = '123'
        ..videoDetail.value = VideoDetailData(
          title: '分段测试视频',
          pages: [
            Part(cid: 101, page: 1, part: 'P1'),
            Part(cid: 102, page: 2, part: 'P2'),
          ],
        );
      await scene.pump(tester);
      await hudPress(tester, dpadUp);
      await tester.pumpAndSettle();

      expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);

      final List<Key> stationaryKeys = [
        TvPlayerHud.titleKey,
        TvPlayerHud.viewersKey,
        TvPlayerHud.topRightGroupKey,
        TvPlayerHud.bottomGroupKey,
        TvPlayerHud.menuButtonKey,
        TvPlayerHud.timeBarKey,
        TvPlayerHud.dmChartKey,
        TvPlayerHud.segmentMarksKey,
        TvPlayerHud.chapterMarksKey,
        TvHudAction.keyOf('danmakuToggle'),
        TvHudAction.keyOf('danmakuSettings'),
        TvHudAction.keyOf('dmChart'),
        TvHudAction.keyOf('episodes.prev'),
        TvHudAction.keyOf('episodes.next'),
        TvHudAction.keyOf('episodes.list'),
        TvHudAction.keyOf('quality'),
        TvHudAction.keyOf('speed'),
        TvHudAction.keyOf('videoFit'),
      ];

      final Map<Key, Widget> beforeWidgets = {};
      for (final Key key in stationaryKeys) {
        final Finder finder = find.byKey(key);
        expect(finder, findsOneWidget, reason: 'expected $key to be built');
        beforeWidgets[key] = tester.widget(finder);
      }
      final Finder barContainerFinder = find.descendant(
        of: find.byKey(TvPlayerHud.timeBarKey),
        matching: find.byType(AnimatedContainer),
      );
      final Widget barBefore = tester.widget(barContainerFinder);

      void expectUnchanged(String step) {
        for (final Key key in stationaryKeys) {
          expect(
            identical(tester.widget(find.byKey(key)), beforeWidgets[key]),
            isTrue,
            reason: '$key should not rebuild on $step',
          );
        }
      }

      String currentSeekText() => tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(TvPlayerHud.seekPreviewKey),
              matching: find.byType(Text),
            ),
          )
          .data!;

      // First seek step (+10 s).
      await hudPress(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsOneWidget);
      final String firstText = currentSeekText();
      final Widget barAfterFirst = tester.widget(barContainerFinder);
      expect(identical(barAfterFirst, barBefore), isFalse);
      expectUnchanged('first seek step');

      // Second seek step within 450 ms.
      await tester.pump(const Duration(milliseconds: 200));
      await hudPress(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump();
      final String secondText = currentSeekText();
      expect(secondText, isNot(firstText));
      final Widget barAfterSecond = tester.widget(barContainerFinder);
      expect(identical(barAfterSecond, barAfterFirst), isFalse);
      expectUnchanged('second seek step');

      // Seek preview clears after 1400 ms idle.
      await tester.pump(const Duration(milliseconds: 1450));
      expect(find.byKey(TvPlayerHud.seekPreviewKey), findsNothing);
      final Widget barAfterClear = tester.widget(barContainerFinder);
      expect(identical(barAfterClear, barAfterSecond), isFalse);
      expectUnchanged('seek preview timeout');
    },
  );
}

void _m274Tests() {
  testWidgets(
    'first seek fires immediately and rapid repeats within 280 ms coalesce '
    'while preview updates every press',
    (tester) async {
      final ActionScene scene = ActionScene();
      await scene.pump(tester);

      // t = 0: first seek dispatches immediately (+10 s -> 40 s).
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(hudSeekText('00:40 / 05:00'), findsOneWidget);

      // t = 100 ms: repeat updates preview to 50 s, does not seek yet.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(hudSeekText('00:50 / 05:00'), findsOneWidget);

      // t = 200 ms: repeat (3rd step, 2x -> +20 s -> 70 s) updates preview.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(hudSeekText('01:10 / 05:00'), findsOneWidget);

      // t = 280 ms: coalesce timer fires and dispatches only the last target.
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // Continuing to hold starts the next 280 ms window immediately after
      // the tick, so repeats at t = 300/400/500 ms coalesce until t = 560 ms.
      await tester.pump(const Duration(milliseconds: 20));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(hudSeekText('01:30 / 05:00'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(hudSeekText('01:50 / 05:00'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(hudSeekText('02:20 / 05:00'), findsOneWidget);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      await tester.pump(const Duration(milliseconds: 60));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70, 140],
      );

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70, 140],
      );
    },
  );

  testWidgets(
    'key release flushes the last target immediately with HUD hidden and open',
    (tester) async {
      final ActionScene scene = ActionScene();
      await scene.pump(tester);

      // HUD hidden: Left/Right release flushes immediately before 280 ms.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(hudSeekText('01:10 / 05:00'), findsOneWidget);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // After idle reset, open HUD and repeat on the time bar.
      await tester.pump(const Duration(seconds: 2));
      scene.pl.seekTargets.clear();
      await hudPress(tester, dpadUp);
      await tester.pumpAndSettle();
      expect(hudFocusOn(TvPlayerHud.timeBarKey), isTrue);

      await tester.sendKeyDownEvent(dpadLeft);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadLeft);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [20],
      );
      await tester.sendKeyUpEvent(dpadLeft);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [20, 10],
      );

      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Pause during a held seek flushes the last target and stays paused '
    '(never calls play)',
    (tester) async {
      final ActionScene scene = ActionScene();
      final completer = Completer<void>();
      scene.pl
        ..playerStatus = PlayerStatus.playing
        ..pendingSeekCompleter = completer;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );

      // Pause arrives while seek 40 is still in flight and 70 is pending.
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.pauseCount, 1);

      // Both in-flight seeks finish: neither may call play().
      completer.complete();
      await tester.pump();
      expect(scene.pl.playCount, 0);

      // Releasing the key after pausing sends no extra seek or play.
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.playCount, 0);
    },
  );

  testWidgets(
    'PlayPause toggle while playing flushes pending seek without playing after',
    (tester) async {
      final ActionScene scene = ActionScene();
      final completer = Completer<void>();
      scene.pl
        ..playerStatus = PlayerStatus.playing
        ..pendingSeekCompleter = completer;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 50],
      );
      expect(scene.pl.doubleTapCenterCount, 1);

      // Both in-flight seeks finish: neither may call play() and undo pause.
      completer.complete();
      await tester.pump();
      expect(scene.pl.playCount, 0);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      expect(scene.pl.playCount, 0);
    },
  );

  testWidgets(
    'Play during a held seek flushes the last target and plays',
    (tester) async {
      final ActionScene scene = ActionScene();
      scene.pl.playerStatus = PlayerStatus.paused;
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      expect(scene.pl.playCount, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );
      expect(scene.pl.playCount, 2);

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'HUD hide flushes the last pending target on Back and menu key',
    (tester) async {
      final ActionScene scene = ActionScene();
      await scene.pump(tester);

      // Hide via Back (Escape).
      await hudPress(tester, dpadUp);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(hudTimeBar, findsNothing);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 70],
      );

      // Hide via menu key.
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
      scene.pl.seekTargets.clear();
      await hudPress(tester, dpadUp);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40],
      );
      await tester.sendKeyEvent(menuKey);
      await tester.pump();
      expect(hudTimeBar, findsNothing);
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [40, 50],
      );

      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'episode/source change drops a pending seek on timer, release, and next '
    'repeat; dispose cancels pending timer cleanly',
    (tester) async {
      final ActionScene scene = ActionScene();
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep1', audioSource: null)
        ..fakePlayer.playerState.position = const Duration(seconds: 280);
      await scene.pump(tester);

      // Case 1: source changes before coalesce timer fires -> dropped on tick.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290],
      );
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep2', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290],
      );

      // Case 2: source changes before KeyUp -> dropped on release.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10],
      );
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep3', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10],
      );

      // Case 3: source changes mid-hold -> next repeat drops old pending seek
      // and seeks the new episode from its own start.
      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      scene.pl
        ..dataSource = NetworkSource(videoSource: 'ep4', audioSource: null)
        ..fakePlayer.playerState.position = Duration.zero;
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10, 10, 10],
      );

      // Case 4: dispose while a seek is pending cancels the timer cleanly.
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 10, 10, 10],
      );
    },
  );

  testWidgets(
    'Hi-Res FLAC seek to completed end (flushed on release) does not restart '
    'playback',
    (tester) async {
      final ActionScene scene = ActionScene();
      scene.pl.fakePlayer.playerState.position = const Duration(seconds: 280);
      await scene.pump(tester);

      await tester.sendKeyDownEvent(dpadRight);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.sendKeyRepeatEvent(dpadRight);
      await tester.pump();
      // First seek (290 s) did not end the video so it resumed.
      expect(scene.pl.playCount, 1);

      // Flushed seek reaches 300 s and the player marks completed = true.
      scene.pl.fakePlayer.playerState.completed = true;
      await tester.sendKeyUpEvent(dpadRight);
      await tester.pump();
      expect(
        [for (final t in scene.pl.seekTargets) t.inSeconds],
        [290, 300],
      );
      expect(scene.pl.playCount, 1);
      await tester.pump(const Duration(seconds: 2));
    },
  );
}
